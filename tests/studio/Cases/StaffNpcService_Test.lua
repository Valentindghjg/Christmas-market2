--!strict
-- CM2-25/26: the staff director, headless. Same harness as CustomerCheckout_Test: a real
-- CompanyStateService with a fake persistence, a fake world that records every call and puts
-- the avatar on each moveTo target at once, and a fake clock in 0.25-s ticks; the company
-- service has its own (integer) clock.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local NpcPath = require(Shared:WaitForChild("NpcPath"))
	local Staff = require(Shared:WaitForChild("Staff"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local CustomerOrderService = require(Services:WaitForChild("CustomerOrderService"))
	local StaffNpcService = require(Services:WaitForChild("StaffNpcService"))
	local expect = t.expect

	local A = "save:a"
	local PLOT_1 = "Plot_01"
	local CASHIER = A .. "|Cashier"
	local WORKER = A .. "|LotWorker"
	local TICKS_PER_SECOND = 4

	local function fakePersistence()
		local records = {}
		return {
			load = function(_, companyId, ownerUserId)
				records[companyId] = records[companyId] or BusinessState.new(companyId, ownerUserId)
				return records[companyId], nil
			end,
			save = function(_, companyId, state)
				records[companyId] = state
				return true, nil
			end,
			release = function()
				return true, nil
			end,
		}
	end

	local function copy(p)
		return { x = p.x, z = p.z }
	end

	-- CM2-HOTFIX4: withAlive adds `alive` (false for IDs in world.lost); default off.
	local function fakeWorld(withAlive: boolean?)
		local world = { calls = {}, positions = {}, anchored = {}, states = {}, lost = {} }
		local function log(name: string, ...)
			table.insert(world.calls, { name = name, args = { ... } })
		end
		function world:spawnAvatar(plotId, staffId, role, at, faceTo)
			log("spawnAvatar", plotId, staffId, role, copy(at), copy(faceTo))
			self.positions[staffId] = copy(at)
			self.anchored[staffId] = false
			return true
		end
		function world:moveTo(staffId, p)
			log("moveTo", staffId, copy(p))
			if self.positions[staffId] then
				self.positions[staffId] = copy(p)
			end
		end
		function world:snapTo(staffId, p)
			log("snapTo", staffId, copy(p))
			if self.positions[staffId] then
				self.positions[staffId] = copy(p)
			end
		end
		function world:position(staffId)
			local p = self.positions[staffId]
			return if p then copy(p) else nil
		end
		function world:face(staffId, p)
			log("face", staffId, copy(p))
		end
		function world:holdTree(staffId, sizeId)
			log("holdTree", staffId, sizeId)
		end
		function world:dropTree(staffId)
			log("dropTree", staffId)
		end
		function world:setAnchored(staffId, on)
			log("setAnchored", staffId, on)
			self.anchored[staffId] = on
		end
		function world:setState(staffId, state)
			self.states[staffId] = state
		end
		function world:despawn(staffId)
			log("despawn", staffId)
			self.positions[staffId] = nil
		end
		if withAlive then
			function world:alive(staffId)
				return self.lost[staffId] ~= true
			end
		end
		return world
	end

	local function harness(options, withAlive: boolean?)
		local h = { ticks = 0, clock = 1000, reviews = {} }
		h.world = fakeWorld(withAlive)
		h.service = CompanyStateService.new(fakePersistence(), function()
			return h.clock
		end, function()
			return 0
		end)
		-- CM2-NET1: the machine hold runs on the staff tick clock, so the Lot Worker really nets.
		local service: any = h.service
		service._holdClock = function()
			return h.ticks / TICKS_PER_SECOND
		end
		h.service:setReviewsHandler(function(_companyId, reviews)
			for _, review in ipairs(reviews) do
				table.insert(h.reviews, review)
			end
		end)
		h.plots = {}
		h.staff = StaffNpcService.new({
			companies = h.service,
			plotOf = function(companyId)
				return h.plots[companyId]
			end,
			world = h.world,
			now = function()
				return h.ticks / TICKS_PER_SECOND
			end,
		}, options)
		return h
	end

	local function addCompany(h)
		local state = h.service:loadCompany(A, 42)
		state.progression.parkingTier = 4
		h.plots[A] = PLOT_1
		return state
	end

	local function hire(h, role: string)
		expect.truthy(h.service:setStaffForTest(A, role, 1))
	end

	local function tick(h)
		h.ticks += 1
		h.staff:tick()
	end

	local function run(h, seconds: number)
		for _ = 1, math.floor(seconds * TICKS_PER_SECOND + 0.5) do
			tick(h)
		end
	end

	local function entryOf(h, staffId: string)
		for _, entry in ipairs(h.staff:snapshot().staff) do
			if entry.staffId == staffId then
				return entry
			end
		end
		return nil
	end

	local function stateOf(h, staffId: string): string?
		local entry = entryOf(h, staffId)
		return if entry then entry.state else nil
	end

	local function runUntil(h, staffId: string, wanted: string, maxSeconds: number)
		for _ = 1, math.floor(maxSeconds * TICKS_PER_SECOND) do
			if stateOf(h, staffId) == wanted then
				break
			end
			tick(h)
		end
		expect.equal(stateOf(h, staffId), wanted)
		return entryOf(h, staffId)
	end

	local function lastCall(h, name: string, staffId: string?)
		for index = #h.world.calls, 1, -1 do
			local call = h.world.calls[index]
			if call.name == name and (staffId == nil or call.args[1] == staffId or call.args[2] == staffId) then
				return call
			end
		end
		return nil
	end

	local function countCalls(h, name: string, staffId: string): number
		local count = 0
		for _, call in ipairs(h.world.calls) do
			if call.name == name and call.args[1] == staffId then
				count += 1
			end
		end
		return count
	end

	local function samePoint(actual, x: number, z: number)
		expect.truthy(actual ~= nil)
		assert(
			math.abs(actual.x - x) < 1e-6 and math.abs(actual.z - z) < 1e-6,
			string.format("expected (%s, %s), got (%s, %s)", x, z, actual.x, actual.z)
		)
	end

	-- An open customer order waiting at parking space `space`; netted unless `netted` is false (CM2-NET1).
	local function addOrder(h, state, space: number, netted: boolean?)
		local created, order = CustomerOrderService.createFromSale(state, {
			placementId = "sold_" .. state.nextOrderNumber,
			speciesId = "DouglasFir",
			sizeId = "Medium",
			salePrice = 140,
		}, h.clock, space)
		expect.truthy(created)
		if netted ~= false then
			order.netStage = "netted"
			order.netMethod = "manual"
		end
		return order
	end

	-- CM2-NET1: marks an open order of the live session netted (restock tests).
	local function markNetted(h, orderNumber: number)
		local session = (h.service :: any)._sessions[A]
		local order = session.state.customerOrders[tostring(orderNumber)]
		expect.truthy(order ~= nil)
		order.netStage = "netted"
		order.netMethod = "manual"
	end

	-- A walking customer buys the only displayed tree (-28, -6), so its spot is sold; bay 1
	-- holds Fraser Fir and bay 2 Douglas Fir, both Medium.
	local function sellSpot(h, state)
		state.bays[1] = { speciesId = "FrasierFir", counts = { Medium = 2 } }
		state.bays[2] = { speciesId = "DouglasFir", counts = { Medium = 2 } }
		state.layout.placements.sold = {
			speciesId = "DouglasFir",
			sizeId = "Medium",
			transform = { x = -28, y = 0, z = -6, rotation = 0 },
		}
		expect.truthy(h.service:npcArrive(A, "visit:1"))
		local decided, decision = h.service:npcDecide(A, "visit:1", 8, 0)
		expect.truthy(decided)
		expect.equal(decision.placementId, "sold")
		expect.truthy(h.service:npcSettle(A, "visit:1", "sold", nil, 0))
		markNetted(h, state.nextOrderNumber - 1)
		expect.equal(state.layout.placements.sold, nil)
	end

	local function staffPlacement(state)
		for placementId, placement in pairs(state.layout.placements) do
			if string.sub(placementId, 1, 6) == "staff:" then
				return placementId, placement
			end
		end
		return nil, nil
	end

	local function vacated(h): number
		local session = (h.service :: any)._sessions[A]
		local spots = session and session.vacatedSpots
		return if spots then #spots else 0
	end

	t.test("a hired Cashier walks from its seat to the counter post", function()
		local h = harness()
		local state = addCompany(h)
		hire(h, "Cashier")
		tick(h)
		local spawned = lastCall(h, "spawnAvatar") :: any
		expect.truthy(spawned ~= nil)
		expect.equal(spawned.args[1], PLOT_1)
		expect.equal(spawned.args[2], CASHIER)
		expect.equal(spawned.args[3], "Cashier")
		local seat = Staff.restPoint(state.breakArea, "Cashier")
		samePoint(spawned.args[4], seat.x, seat.z)
		expect.equal(stateOf(h, CASHIER), "WalkingToPost")
		runUntil(h, CASHIER, "OnDuty", 30)
		samePoint(h.world.positions[CASHIER], -14, 14)
		expect.equal(h.world.anchored[CASHIER], true)
		local faced = lastCall(h, "face", CASHIER) :: any
		local slot = NpcPath.queueSlot(1)
		samePoint(faced.args[2], slot.x, slot.z)
		expect.equal(h.world.states[CASHIER], "OnDuty")
		expect.equal(entryOf(h, WORKER), nil)
	end)

	t.test("cashierReady only while on duty", function()
		local h = harness()
		addCompany(h)
		expect.falsy(h.staff:cashierReady(A))
		hire(h, "Cashier")
		tick(h)
		expect.equal(stateOf(h, CASHIER), "WalkingToPost")
		expect.falsy(h.staff:cashierReady(A))
		runUntil(h, CASHIER, "OnDuty", 30)
		expect.truthy(h.staff:cashierReady(A))
		expect.truthy(h.staff:setEnergyForTest(A, "Cashier", 20))
		tick(h)
		expect.equal(stateOf(h, CASHIER), "WalkingToBreak")
		expect.falsy(h.staff:cashierReady(A))
		runUntil(h, CASHIER, "Resting", 30)
		expect.falsy(h.staff:cashierReady(A))
		expect.falsy(h.staff:cashierReady("save:other"))
	end)

	-- CM2-G16 acceptance: a tired worker walks to the break area and resumes.
	t.test("a tired Cashier rests at the break area and resumes", function()
		local h = harness()
		local state = addCompany(h)
		hire(h, "Cashier")
		runUntil(h, CASHIER, "OnDuty", 30)
		expect.truthy(h.staff:setEnergyForTest(A, "Cashier", 21))
		run(h, 4)
		expect.equal(stateOf(h, CASHIER), "OnDuty")
		runUntil(h, CASHIER, "WalkingToBreak", 3)
		runUntil(h, CASHIER, "Resting", 30)
		local seat = Staff.restPoint(state.breakArea, "Cashier")
		samePoint(h.world.positions[CASHIER], seat.x, seat.z)
		expect.equal(h.world.anchored[CASHIER], true)
		local faced = lastCall(h, "face", CASHIER) :: any
		samePoint(faced.args[2], state.breakArea.x, state.breakArea.z)
		local rested = runUntil(h, CASHIER, "WalkingToPost", 60) :: any
		expect.equal(rested.energy, 100)
		local back = runUntil(h, CASHIER, "OnDuty", 30) :: any
		expect.truthy(back.energy >= 99)
		samePoint(h.world.positions[CASHIER], -14, 14)
	end)

	t.test("a tired Lot Worker finishes its job, rests and resumes", function()
		local h = harness()
		local state = addCompany(h)
		addOrder(h, state, 1)
		hire(h, "LotWorker")
		runUntil(h, WORKER, "CarryingToCar", 60)
		local loaded = state.loadedOrders
		expect.truthy(h.staff:setEnergyForTest(A, "LotWorker", 20))
		local seen: { string } = {}
		local loadedAtBreak = nil
		for _ = 1, 120 * TICKS_PER_SECOND do
			tick(h)
			local current = stateOf(h, WORKER) :: string
			if seen[#seen] ~= current then
				table.insert(seen, current)
				if current == "WalkingToBreak" then
					loadedAtBreak = state.loadedOrders
				end
			end
			if current == "Idle" then
				break
			end
		end
		expect.equal(loadedAtBreak, loaded + 1)
		-- CM2-LOTLAY: the way to the car bends around the gate fence, so the first tick still carries.
		expect.equal(table.concat(seen, ","), "CarryingToCar,WalkingToBreak,Resting,WalkingToPost,Idle")
		expect.equal(state.loadedOrders, loaded + 1)
	end)

	-- CM2-CHECKOUTCARRY A1-3: the Lot Worker takes the order at Staff.orderApproach (switch on: counter spot).
	-- CM2-32/33b Amendment 2 B3: `hq` (optional) is the save's HQ frame, set before the orders.
	local function loadsOldestOnce(carryOn: boolean, hq: { x: number, z: number, yaw: number }?)
		local original = GameConfig.Customers.CheckoutCarry
		GameConfig.Customers.CheckoutCarry = carryOn
		local ok, err = pcall(function()
			local h = harness()
			local state = addCompany(h)
			if hq ~= nil then
				state.hqPlacement = { x = hq.x, z = hq.z, yaw = hq.yaw }
			end
			local first = addOrder(h, state, 2)
			local second = addOrder(h, state, 1)
			expect.truthy(first.orderNumber < second.orderNumber)
			hire(h, "LotWorker")
			local revision, loaded = state.revision, state.loadedOrders
			runUntil(h, WORKER, "CarryingToCar", 60)
			local approach = Staff.orderApproach(2, hq)
			local expected = if carryOn then NpcPath.counterApproach(2, hq) else Staff.pickupApproach(2)
			expect.equal(approach.x, expected.x)
			expect.equal(approach.z, expected.z)
			local claimedAt = lastCall(h, "holdTree", WORKER) :: any
			expect.equal(claimedAt.args[2], "Medium")
			-- The fake world puts the avatar on the first waypoint (a corner of the gate fence since CM2-LOTLAY).
			local firstStop = NpcPath.route(approach, NpcPath.door(2), 0, nil, hq)[1] or approach
			samePoint(h.world.positions[WORKER], firstStop.x, firstStop.z)
			expect.equal(state.customerOrders[tostring(first.orderNumber)].carriedBy, GameConfig.Staff.CarrierUserId)
			expect.equal(state.customerOrders[tostring(second.orderNumber)].carriedBy, nil)
			expect.equal(state.revision, revision + 1)
			local walkedToPickup = false
			for _, call in ipairs(h.world.calls) do
				if call.name == "moveTo" and call.args[2].x == approach.x and call.args[2].z == approach.z then
					walkedToPickup = true
				end
			end
			expect.truthy(walkedToPickup)
			for _ = 1, 60 * TICKS_PER_SECOND do
				if state.loadedOrders > loaded then
					break
				end
				tick(h)
			end
			expect.equal(state.loadedOrders, loaded + 1)
			expect.equal(state.revision, revision + 2)
			expect.equal(#h.reviews, 1)
			expect.equal(h.reviews[1].orderNumber, first.orderNumber)
			expect.equal(state.customerOrders[tostring(first.orderNumber)], nil)
			expect.truthy(state.customerOrders[tostring(second.orderNumber)] ~= nil)
			expect.equal(h.staff:snapshot().staff[1].orderNumber, second.orderNumber)
		end)
		GameConfig.Customers.CheckoutCarry = original
		if not ok then
			error(err, 0)
		end
	end

	t.test("the Lot Worker loads the oldest order exactly once", function()
		loadsOldestOnce(true)
	end)

	t.test("the Lot Worker loads the oldest order exactly once (switch off)", function()
		loadsOldestOnce(false)
	end)

	-- CM2-32/33b Amendment 2 B3: with the HQ at V0 the Lot Worker takes the tree at the moved counter.
	t.test("pickup at the moved counter (A2)", function()
		loadsOldestOnce(true, { x = -8, z = -12, yaw = 0 })
	end)

	t.test("a player cannot take an order the Lot Worker carries", function()
		local h = harness()
		local state = addCompany(h)
		local order = addOrder(h, state, 1)
		hire(h, "LotWorker")
		runUntil(h, WORKER, "CarryingToCar", 60)
		local refused = h.service:handle(A, 42, {
			version = 1,
			requestId = "staff_carry_1",
			action = "Order.Carry",
			payload = { orderNumber = order.orderNumber },
		})
		expect.falsy(refused.ok)
		expect.equal(refused.errorCode, "AlreadyCarried")
		expect.truthy(h.service:staffReleaseOrder(A, order.orderNumber))
		expect.equal(state.customerOrders[tostring(order.orderNumber)].carriedBy, nil)
		local carried = h.service:handle(A, 42, {
			version = 1,
			requestId = "staff_carry_2",
			action = "Order.Carry",
			payload = { orderNumber = order.orderNumber },
		})
		expect.truthy(carried.ok)
		expect.equal(state.customerOrders[tostring(order.orderNumber)].carriedBy, 42)
	end)

	t.test("the Lot Worker restocks a sold spot from a bay", function()
		local h = harness()
		local state = addCompany(h)
		sellSpot(h, state)
		expect.equal(vacated(h), 1)
		hire(h, "LotWorker")
		for _ = 1, 180 * TICKS_PER_SECOND do
			if staffPlacement(state) ~= nil then
				break
			end
			tick(h)
		end
		local placementId, placement = staffPlacement(state)
		expect.truthy(placementId ~= nil)
		expect.equal(placement.transform.x, -28)
		expect.equal(placement.transform.z, -6)
		expect.equal(placement.speciesId, "DouglasFir")
		expect.equal(placement.sizeId, "Medium")
		expect.equal(state.bays[2].counts.Medium, 1)
		expect.equal(state.bays[1].counts.Medium, 2)
		expect.equal(vacated(h), 0)
		expect.equal(state.loadedOrders, 1)
		expect.truthy(BusinessState.validate(state))
	end)

	-- Amendment 2: every sold spot is restocked while a bay holds the size; the rest waits.
	t.test("the Lot Worker restocks every sold spot while a bay holds the size", function()
		local h = harness()
		local state = addCompany(h)
		state.bays[1] = { speciesId = "DouglasFir", counts = { Medium = 2 } }
		for index, spot in ipairs({ { -28, -6 }, { -28, 1 }, { -35, 8 } }) do
			state.layout.placements["tree_" .. index] = {
				speciesId = "DouglasFir",
				sizeId = "Medium",
				transform = { x = spot[1], y = 0, z = spot[2], rotation = 0 },
			}
		end
		local soldOrder = {}
		for index = 1, 3 do
			local visitId = "visit:" .. index
			expect.truthy(h.service:npcArrive(A, visitId))
			local decided, decision = h.service:npcDecide(A, visitId, 8, 0)
			expect.truthy(decided)
			local placement = state.layout.placements[decision.placementId]
			table.insert(soldOrder, { x = placement.transform.x, z = placement.transform.z })
			expect.truthy(h.service:npcSettle(A, visitId, decision.placementId, nil, 0))
			markNetted(h, state.nextOrderNumber - 1)
		end
		expect.equal(vacated(h), 3)
		hire(h, "LotWorker")
		local function staffCount(): number
			local count = 0
			for placementId in pairs(state.layout.placements) do
				if string.sub(placementId, 1, 6) == "staff:" then
					count += 1
				end
			end
			return count
		end
		for _ = 1, 300 * TICKS_PER_SECOND do
			if staffCount() == 2 and stateOf(h, WORKER) == "Idle" then
				break
			end
			tick(h)
		end
		expect.equal(staffCount(), 2)
		expect.equal(stateOf(h, WORKER), "Idle")
		for index = 1, 2 do
			local found = false
			for placementId, placement in pairs(state.layout.placements) do
				if
					string.sub(placementId, 1, 6) == "staff:"
					and placement.transform.x == soldOrder[index].x
					and placement.transform.z == soldOrder[index].z
				then
					found = true
				end
			end
			expect.truthy(found)
		end
		expect.equal(state.bays[1].counts.Medium, nil)
		expect.equal(state.loadedOrders, 3)
		local spots = (h.service:snapshotForTest(A) :: any).vacatedSpots
		expect.equal(#spots, 1)
		expect.equal(spots[1].x, soldOrder[3].x)
		expect.equal(spots[1].z, soldOrder[3].z)
		expect.equal(spots[1].sizeId, "Medium")
		expect.equal((entryOf(h, WORKER) :: any).job, nil)
	end)

	t.test("a taken restock spot is dropped without changes", function()
		local h = harness()
		local state = addCompany(h)
		sellSpot(h, state)
		hire(h, "LotWorker")
		runUntil(h, WORKER, "CarryingToSpot", 180)
		-- A player stocks the sold spot first.
		state.layout.placements.player = {
			speciesId = "FrasierFir",
			sizeId = "Medium",
			transform = { x = -28, y = 0, z = -6, rotation = 0 },
		}
		local revision = state.revision
		for _ = 1, 60 * TICKS_PER_SECOND do
			if stateOf(h, WORKER) ~= "CarryingToSpot" then
				break
			end
			tick(h)
		end
		expect.truthy(stateOf(h, WORKER) ~= "CarryingToSpot")
		expect.equal(staffPlacement(state), nil)
		expect.equal(state.bays[2].counts.Medium, 2)
		expect.equal(state.bays[1].counts.Medium, 2)
		expect.equal(vacated(h), 0)
		expect.equal(state.revision, revision)
		expect.truthy(lastCall(h, "dropTree", WORKER) ~= nil)
	end)

	t.test("no wages: staff never change cash", function()
		local h = harness()
		local state = addCompany(h)
		hire(h, "Cashier")
		hire(h, "LotWorker")
		local cash, spent, history = state.cash, state.spent, #state.history
		local lastEntry = state.history[#state.history]
		local rested = false
		for _ = 1, 30 * 60 * TICKS_PER_SECOND do
			tick(h)
			if stateOf(h, CASHIER) == "Resting" then
				rested = true
			end
		end
		expect.truthy(rested)
		expect.equal(h.staff:count(), 2)
		expect.equal(state.cash, cash)
		expect.equal(state.spent, spent)
		expect.equal(#state.history, history)
		expect.equal(state.history[#state.history], lastEntry)
	end)

	t.test("energy is written to the save and restored on reload", function()
		local h = harness()
		local state = addCompany(h)
		hire(h, "Cashier")
		expect.truthy(h.service:flushDirty(true))
		expect.falsy(h.service:isDirty(A))
		local revision = state.revision
		run(h, GameConfig.Staff.EnergySaveSeconds + 1)
		local saved = state.staffEnergy.Cashier
		expect.equal(saved, math.floor(saved))
		expect.truthy(saved < 100 and saved >= 96)
		expect.equal(state.staffEnergy.LotWorker, 100)
		expect.falsy(h.service:isDirty(A))
		expect.equal(state.revision, revision)
		expect.truthy(h.service:unloadCompany(A))
		local reloaded = h.service:loadCompany(A, 42)
		expect.equal(reloaded.staffEnergy.Cashier, saved)
		tick(h)
		expect.equal(countCalls(h, "despawn", CASHIER), 1)
		local respawned = entryOf(h, CASHIER) :: any
		expect.truthy(respawned ~= nil)
		expect.equal(respawned.energy, saved)
	end)

	t.test("letting staff go mid-carry releases the order", function()
		local h = harness()
		local state = addCompany(h)
		local order = addOrder(h, state, 1)
		hire(h, "LotWorker")
		runUntil(h, WORKER, "CarryingToCar", 60)
		expect.equal(state.customerOrders[tostring(order.orderNumber)].carriedBy, GameConfig.Staff.CarrierUserId)
		expect.truthy(h.service:setStaffForTest(A, "LotWorker", 0))
		tick(h)
		expect.equal(state.customerOrders[tostring(order.orderNumber)].carriedBy, nil)
		expect.equal(countCalls(h, "despawn", WORKER), 1)
		expect.equal(entryOf(h, WORKER), nil)
		expect.equal(h.world.positions[WORKER], nil)
		run(h, 2)
		expect.equal(h.staff:count(), 0)
	end)

	t.test("a reload or plot release removes staff without transactions", function()
		local h = harness()
		local state = addCompany(h)
		hire(h, "Cashier")
		hire(h, "LotWorker")
		runUntil(h, CASHIER, "OnDuty", 30)
		runUntil(h, WORKER, "Idle", 30)
		local revision, cash = state.revision, state.cash
		expect.truthy(h.service:unloadCompany(A))
		h.service:loadCompany(A, 42)
		tick(h)
		expect.equal(countCalls(h, "despawn", CASHIER), 1)
		expect.equal(countCalls(h, "despawn", WORKER), 1)
		expect.equal(h.staff:count(), 2)
		expect.equal(stateOf(h, CASHIER), "WalkingToPost")
		h.staff:clearPlot(PLOT_1)
		expect.equal(h.staff:count(), 0)
		expect.equal(countCalls(h, "despawn", CASHIER), 2)
		h.plots[A] = nil
		run(h, 2)
		expect.equal(h.staff:count(), 0)
		expect.equal(state.revision, revision)
		expect.equal(state.cash, cash)
	end)

	t.test("the server budget caps staff", function()
		local h = harness({ maxPerServer = 1 })
		addCompany(h)
		hire(h, "Cashier")
		hire(h, "LotWorker")
		run(h, 2)
		expect.equal(h.staff:count(), 1)
		expect.equal(h.staff:spawnLoad(PLOT_1, 3, 10), 0)
		expect.equal(GameConfig.Staff.MaxPerPlot, 7) -- CM2-NET3, CM2-STAFF2, CM2-G9d-b
	end)

	t.test("every walking state has a timeout and a lost avatar releases its claim", function()
		local legs = 0
		for _, entry in pairs(StaffNpcService.Fsm) do
			if entry.leg then
				legs += 1
				expect.truthy(entry.timeout ~= nil and entry.timeout > 0)
			end
		end
		expect.equal(legs, 11) -- CM2-NET1: CarryingToMachine; CM2-NET3: CarryingToPickup; CM2-NET4: CarryingToRack; CM2-G9c: EnteringHQ, LeavingHQ
		expect.truthy((StaffNpcService.Fsm.Resting.timeout :: number) > 0)
		expect.truthy((StaffNpcService.Fsm.LoadLoop.timeout :: number) > 0)
		local h = harness()
		local state = addCompany(h)
		local order = addOrder(h, state, 1)
		hire(h, "LotWorker")
		runUntil(h, WORKER, "CarryingToCar", 60)
		h.world.positions[WORKER] = nil
		tick(h)
		expect.equal(state.customerOrders[tostring(order.orderNumber)].carriedBy, nil)
		expect.equal(entryOf(h, WORKER), nil)
		tick(h)
		expect.equal(stateOf(h, WORKER), "WalkingToPost")
	end)

	t.test("load staff loop and clear", function()
		local h = harness()
		expect.equal(h.staff:spawnLoad(PLOT_1, 3, 30), 3)
		expect.equal(h.staff:count(), 3)
		run(h, 5)
		local snapshot = h.staff:snapshot()
		expect.equal(snapshot.count, 3)
		for _, entry in ipairs(snapshot.staff) do
			expect.equal(entry.state, "LoadLoop")
			expect.equal(entry.companyId, nil)
		end
		expect.equal(h.staff:clearLoad(), 3)
		expect.equal(h.staff:count(), 0)
		expect.equal(h.staff:spawnLoad(PLOT_1, 2, 10), 2)
		run(h, 10.5)
		expect.equal(h.staff:count(), 0)
		expect.equal(h.staff:snapshot().loadSnaps, 0)
	end)

	-- CM2-25/26 part b: one request of the owner (user 42) of save A.
	local function ownerAct(h, requestId: string, action: string, payload)
		return h.service:handle(A, 42, { version = 1, requestId = requestId, action = action, payload = payload })
	end

	t.test("resting staff walk to the moved break area", function()
		local h = harness()
		local state = addCompany(h)
		hire(h, "Cashier")
		runUntil(h, CASHIER, "OnDuty", 30)
		expect.truthy(h.staff:setEnergyForTest(A, "Cashier", 20))
		runUntil(h, CASHIER, "Resting", 30)
		local oldSeat = Staff.restPoint(state.breakArea, "Cashier")
		samePoint(h.world.positions[CASHIER], oldSeat.x, oldSeat.z)
		-- The fake world arrives at once, so the states are recorded as they are entered.
		local seen: { string } = {}
		local setState = h.world.setState
		h.world.setState = function(world, staffId, value)
			if staffId == CASHIER then
				table.insert(seen, value)
			end
			setState(world, staffId, value)
		end
		local moved = ownerAct(h, "move_break_1", "Staff.MoveBreakArea", { x = -32, z = -4, rotation = 90 })
		expect.truthy(moved.ok)
		tick(h)
		expect.equal(seen[1], "WalkingToBreak")
		runUntil(h, CASHIER, "Resting", 30)
		expect.equal(table.concat(seen, ","), "WalkingToBreak,Resting")
		local newSeat = Staff.restPoint({ x = -32, z = -4, rotation = 90 }, "Cashier")
		samePoint(h.world.positions[CASHIER], newSeat.x, newSeat.z)
		local faced = lastCall(h, "face", CASHIER) :: any
		samePoint(faced.args[2], -32, -4)
		-- An unchanged area does not send resting staff walking again.
		tick(h)
		expect.equal(stateOf(h, CASHIER), "Resting")
	end)

	t.test("noteStaff reports status and energy", function()
		local h = harness()
		addCompany(h)
		local count = 0
		local function cashierRow()
			count += 1
			local response = ownerAct(h, "staff_summary_" .. count, "Company.GetSummary", {})
			expect.truthy(response.ok)
			return response.data.staff.roles[1]
		end
		expect.equal(cashierRow().status, nil)
		hire(h, "Cashier")
		expect.equal(cashierRow().status, "Arriving")
		tick(h)
		expect.equal(cashierRow().status, "OnTheWay")
		runUntil(h, CASHIER, "OnDuty", 30)
		local working = cashierRow()
		expect.equal(working.status, "Working")
		-- The row floors the energy at the last step, the snapshot rounds to 0.1: at most 1 apart.
		expect.truthy(math.abs(working.energy - math.floor((entryOf(h, CASHIER) :: any).energy)) <= 1)
		expect.truthy(h.staff:setEnergyForTest(A, "Cashier", 20))
		runUntil(h, CASHIER, "Resting", 30)
		local resting = cashierRow()
		expect.equal(resting.status, "Resting")
		expect.truthy(resting.energy <= 21)
		h.world.positions[CASHIER] = nil
		tick(h)
		expect.equal(entryOf(h, CASHIER), nil)
		expect.equal(cashierRow().status, "Arriving")
	end)

	-- CM2-NET1: an un-netted order goes through the netting machine first.
	t.test("Lot Worker nets on the way to the car", function()
		local h = harness()
		local state = addCompany(h)
		local order = addOrder(h, state, 1, false)
		local service: any = h.service
		local finishes = 0
		local finish = service.staffNetFinish
		service.staffNetFinish = function(self, ...)
			finishes += 1
			return finish(self, ...)
		end
		hire(h, "LotWorker")
		local seen: { string } = {}
		for _ = 1, 120 * TICKS_PER_SECOND do
			tick(h)
			local current = stateOf(h, WORKER)
			if current ~= nil and seen[#seen] ~= current then
				table.insert(seen, current)
			end
			if state.loadedOrders >= 1 then
				break
			end
		end
		local path = table.concat(seen, ",")
		expect.truthy(string.find(path, "WalkingToPickup,CarryingToMachine,Netting,CarryingToCar", 1, true) ~= nil)
		expect.equal(finishes, 1)
		expect.equal(state.loadedOrders, 1)
		expect.equal(state.customerOrders[tostring(order.orderNumber)], nil)
	end)

	t.test("Lot Worker releases when the machine stays busy", function()
		local h = harness()
		local state = addCompany(h)
		local order = addOrder(h, state, 1, false)
		local service: any = h.service
		local releases = 0
		local release = service.staffReleaseOrder
		service.staffReleaseOrder = function(self, ...)
			releases += 1
			return release(self, ...)
		end
		expect.truthy(h.service:netLockForTest(A, true))
		hire(h, "LotWorker")
		runUntil(h, WORKER, "Netting", 60)
		for _ = 1, (GameConfig.Customers.Npc.LegTimeoutSeconds + 2) * TICKS_PER_SECOND do
			-- The foreign holder keeps the machine (a fresh lock never goes stale).
			expect.truthy(h.service:netLockForTest(A, true))
			tick(h)
			if stateOf(h, WORKER) ~= "Netting" then
				break
			end
		end
		expect.truthy(stateOf(h, WORKER) ~= "Netting")
		expect.equal(releases, 1)
		local open = state.customerOrders[tostring(order.orderNumber)]
		expect.truthy(open ~= nil)
		expect.equal(open.netStage, nil)
		expect.equal(state.loadedOrders, 0)
	end)

	-- CM2-NET3: the Netter nets sold, un-netted trees and puts them back on their pickup spot.
	local NETTER = A .. "|Netter"
	local NETTER_ID = GameConfig.Staff.NetterCarrierUserId

	local function netLockOf(h)
		return (h.service :: any)._sessions[A].netLock
	end

	local function countFinishes(h)
		local service: any = h.service
		local counter = { finishes = 0 }
		local finish = service.staffNetFinish
		service.staffNetFinish = function(self, ...)
			counter.finishes += 1
			return finish(self, ...)
		end
		return counter
	end

	t.test("netter nets a sold tree and puts it back", function()
		local h = harness()
		local state = addCompany(h)
		local order = addOrder(h, state, 1, false)
		local expiresAt = order.expiresAt
		local counter = countFinishes(h)
		hire(h, "Netter")
		local seen: { string } = {}
		local afterPickup = nil
		for _ = 1, 120 * TICKS_PER_SECOND do
			tick(h)
			local current = stateOf(h, NETTER)
			if current ~= nil and seen[#seen] ~= current then
				if seen[#seen] == "CarryingToPickup" then
					afterPickup = current
				end
				table.insert(seen, current)
			end
			if afterPickup ~= nil then
				break
			end
		end
		local path = table.concat(seen, ",")
		expect.truthy(string.find(path, "WalkingToPickup,CarryingToMachine,Netting,CarryingToPickup", 1, true) ~= nil)
		expect.truthy(afterPickup == "Idle" or afterPickup == "WalkingToPost")
		local open = state.customerOrders[tostring(order.orderNumber)]
		expect.equal(open.netStage, "netted")
		expect.equal(open.netMethod, "manual")
		expect.equal(open.carriedBy, nil)
		expect.equal(open.expiresAt, expiresAt + GameConfig.Netting.ReviewAllowanceSeconds)
		expect.equal(counter.finishes, 1)
		expect.equal(state.loadedOrders, 0)
	end)

	t.test("lot worker waits for the netter", function()
		local h = harness()
		local state = addCompany(h)
		local order = addOrder(h, state, 1, false)
		local key = tostring(order.orderNumber)
		hire(h, "Netter")
		hire(h, "LotWorker")
		local workerAtMachine = false
		local workerHeldUnnetted = false
		for _ = 1, 180 * TICKS_PER_SECOND do
			tick(h)
			local open = state.customerOrders[key]
			if open ~= nil and open.netStage ~= "netted" then
				if open.carriedBy == GameConfig.Staff.CarrierUserId then
					workerHeldUnnetted = true
				end
				local worker = entryOf(h, WORKER)
				if worker ~= nil and worker.orderNumber == order.orderNumber then
					workerHeldUnnetted = true
				end
			end
			if stateOf(h, WORKER) == "CarryingToMachine" then
				workerAtMachine = true
			end
			if state.loadedOrders >= 1 then
				break
			end
		end
		expect.falsy(workerHeldUnnetted)
		expect.falsy(workerAtMachine)
		expect.equal(state.loadedOrders, 1)
		expect.equal(#h.reviews, 1)
		expect.equal(h.reviews[1].orderNumber, order.orderNumber)
		expect.equal(state.customerOrders[key], nil)
	end)

	t.test("netter claim is atomic", function()
		local h = harness()
		local state = addCompany(h)
		local order = addOrder(h, state, 1, false)
		hire(h, "Netter")
		runUntil(h, NETTER, "CarryingToMachine", 60)
		local refused = ownerAct(h, "net3_carry_1", "Order.Carry", { orderNumber = order.orderNumber })
		expect.falsy(refused.ok)
		expect.equal(refused.errorCode, "AlreadyCarried")
		local ok, code = h.service:staffClaimOrder(A, order.orderNumber)
		expect.falsy(ok)
		expect.equal(code, "AlreadyCarried")
		expect.equal(state.customerOrders[tostring(order.orderNumber)].carriedBy, NETTER_ID)
	end)

	t.test("netter skips netted and carried orders", function()
		local h = harness()
		local state = addCompany(h)
		local netted = addOrder(h, state, 1)
		local carried = addOrder(h, state, 2, false)
		local free = addOrder(h, state, 3, false)
		local carry = ownerAct(h, "net3_carry_2", "Order.Carry", { orderNumber = carried.orderNumber })
		expect.truthy(carry.ok)
		local peeked = h.service:staffPeekOrder(A, "unnetted")
		expect.equal(peeked.orderNumber, free.orderNumber)
		expect.equal(h.service:staffPeekOrder(A, "netted").orderNumber, netted.orderNumber)
		expect.equal(h.service:staffPeekOrder(A).orderNumber, netted.orderNumber)
		local revision = state.revision
		local ok, code = h.service:staffClaimOrder(A, netted.orderNumber, "Netter")
		expect.falsy(ok)
		expect.equal(code, "AlreadyNetted")
		expect.equal(state.customerOrders[tostring(netted.orderNumber)].carriedBy, nil)
		expect.equal(state.revision, revision)
	end)

	t.test("netter releases on despawn", function()
		local h = harness()
		local state = addCompany(h)
		local order = addOrder(h, state, 1, false)
		hire(h, "Netter")
		runUntil(h, NETTER, "Netting", 60)
		tick(h)
		expect.equal(netLockOf(h).userId, NETTER_ID)
		expect.equal(state.customerOrders[tostring(order.orderNumber)].carriedBy, NETTER_ID)
		expect.truthy(h.service:setStaffForTest(A, "Netter", 0))
		tick(h)
		expect.equal(entryOf(h, NETTER), nil)
		expect.equal(state.customerOrders[tostring(order.orderNumber)].carriedBy, nil)
		expect.equal(netLockOf(h), nil)
		expect.equal(state.customerOrders[tostring(order.orderNumber)].netStage, nil)
	end)

	t.test("netter releases when tired before the machine", function()
		local h = harness()
		local state = addCompany(h)
		local order = addOrder(h, state, 1, false)
		hire(h, "Netter")
		runUntil(h, NETTER, "CarryingToMachine", 60)
		expect.truthy(h.staff:setEnergyForTest(A, "Netter", GameConfig.Staff.Energy.TiredAt))
		tick(h)
		expect.equal(stateOf(h, NETTER), "WalkingToBreak")
		expect.equal(state.customerOrders[tostring(order.orderNumber)].carriedBy, nil)
		expect.equal(netLockOf(h), nil)
		expect.equal(state.customerOrders[tostring(order.orderNumber)].netStage, nil)
	end)

	t.test("no double netting", function()
		local h = harness()
		local state = addCompany(h)
		local order = addOrder(h, state, 1, false)
		local other = addOrder(h, state, 2, false)
		local expiresAt = order.expiresAt
		local counter = countFinishes(h)
		hire(h, "Netter")
		runUntil(h, NETTER, "Netting", 60)
		tick(h)
		expect.equal(netLockOf(h).userId, NETTER_ID)
		local carry = ownerAct(h, "net3_carry_3", "Order.Carry", { orderNumber = other.orderNumber })
		expect.truthy(carry.ok)
		local begun, code = h.service:netHoldBegin(A, 42)
		expect.falsy(begun)
		expect.equal(code, "MachineBusy")
		runUntil(h, NETTER, "CarryingToPickup", 30)
		local open = state.customerOrders[tostring(order.orderNumber)]
		expect.equal(open.netStage, "netted")
		expect.equal(open.expiresAt, expiresAt + GameConfig.Netting.ReviewAllowanceSeconds)
		expect.truthy(h.service:staffNetFinish(A, order.orderNumber, "Netter"))
		expect.equal(open.netStage, "netted")
		expect.equal(open.expiresAt, expiresAt + GameConfig.Netting.ReviewAllowanceSeconds)
		expect.equal(counter.finishes, 2)
		expect.equal(state.customerOrders[tostring(other.orderNumber)].netStage, nil)
		expect.equal(state.customerOrders[tostring(other.orderNumber)].carriedBy, 42)
	end)

	t.test("netter rests at seat 4", function()
		local h = harness()
		local state = addCompany(h)
		hire(h, "Netter")
		runUntil(h, NETTER, "Idle", 30)
		local post = GameConfig.Staff.NettingApproach
		samePoint(h.world.positions[NETTER], post.x, post.z)
		expect.truthy(h.staff:setEnergyForTest(A, "Netter", GameConfig.Staff.Energy.TiredAt))
		runUntil(h, NETTER, "Resting", 30)
		local seat = Staff.restPoint(state.breakArea, "Netter")
		local fourth = Staff.toLot(state.breakArea, GameConfig.Staff.BreakArea.RestPoints[4])
		samePoint(seat, fourth.x, fourth.z)
		samePoint(h.world.positions[NETTER], seat.x, seat.z)
	end)

	t.test("netter round trip of staff state", function()
		local h = harness()
		local state = addCompany(h)
		state.staff.Netter = nil
		state.staffEnergy.Netter = nil
		expect.truthy(BusinessState.validate(state))
		expect.equal(h.service:getStaffView(A).hired.Netter, false)
		hire(h, "Netter")
		expect.equal(h.service:getStaffView(A).hired.Netter, true)
		expect.truthy(h.service:setStaffEnergy(A, { Netter = 40.7 }))
		expect.equal(state.staffEnergy.Netter, 40)
		expect.equal(state.staffEnergy.Netter, math.floor(state.staffEnergy.Netter))
		expect.truthy(BusinessState.validate(state))
	end)

	-- CM2-STAFF2: two all-round Lot Workers never take the same job.
	local WORKER2 = A .. "|LotWorker2"

	local function jobOf(h, staffId: string)
		local record = (h.staff :: any)._records[staffId]
		return if record then record.job else nil
	end

	t.test("two Lot Workers never take the same order", function()
		local h = harness()
		local state = addCompany(h)
		addOrder(h, state, 1)
		addOrder(h, state, 2)
		local loaded = state.loadedOrders
		hire(h, "LotWorker")
		hire(h, "LotWorker2")
		local held = { [WORKER] = false, [WORKER2] = false }
		for _ = 1, 60 * TICKS_PER_SECOND do
			tick(h)
			local first, second = entryOf(h, WORKER), entryOf(h, WORKER2)
			local a = if first then first.orderNumber else nil
			local b = if second then second.orderNumber else nil
			if a ~= nil and b ~= nil then
				expect.truthy(a ~= b)
			end
			held[WORKER] = held[WORKER] or a ~= nil
			held[WORKER2] = held[WORKER2] or b ~= nil
			if state.loadedOrders >= loaded + 2 then
				break
			end
		end
		expect.truthy(held[WORKER])
		expect.truthy(held[WORKER2])
		expect.equal(state.loadedOrders, loaded + 2)
	end)

	t.test("two Lot Workers never take the same sold spot", function()
		local h = harness()
		local state = addCompany(h)
		sellSpot(h, state)
		state.layout.placements.sold2 = {
			speciesId = "DouglasFir",
			sizeId = "Medium",
			transform = { x = -28, y = 0, z = 0, rotation = 0 },
		}
		expect.truthy(h.service:npcArrive(A, "visit:2"))
		local decided, decision = h.service:npcDecide(A, "visit:2", 8, 0)
		expect.truthy(decided)
		expect.equal(decision.placementId, "sold2")
		expect.truthy(h.service:npcSettle(A, "visit:2", "sold2", nil, 0))
		markNetted(h, state.nextOrderNumber - 1)
		expect.equal(vacated(h), 2)
		hire(h, "LotWorker")
		hire(h, "LotWorker2")
		for _ = 1, 60 * TICKS_PER_SECOND do
			tick(h)
			local first, second = jobOf(h, WORKER), jobOf(h, WORKER2)
			if
				type(first) == "table"
				and type(second) == "table"
				and first.kind == "Restock"
				and second.kind == "Restock"
			then
				expect.truthy(first.spot.x ~= second.spot.x or first.spot.z ~= second.spot.z)
			end
			if vacated(h) == 0 then
				break
			end
		end
		expect.equal(vacated(h), 0)
		local seen = {}
		for placementId, placement in pairs(state.layout.placements) do
			if string.sub(placementId, 1, 6) == "staff:" then
				local key = placement.transform.x .. "," .. placement.transform.z
				expect.equal(seen[key], nil)
				seen[key] = true
			end
		end
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("the second Lot Worker nets and loads alone", function()
		local h = harness()
		local state = addCompany(h)
		local order = addOrder(h, state, 1, false)
		local key = tostring(order.orderNumber)
		hire(h, "LotWorker2")
		local heldLock, netted = false, false
		for _ = 1, 60 * TICKS_PER_SECOND do
			tick(h)
			local lock = netLockOf(h)
			if lock ~= nil and lock.userId == GameConfig.Staff.LotWorker2CarrierUserId then
				heldLock = true
			end
			local open = state.customerOrders[key]
			if open ~= nil and open.netStage == "netted" then
				netted = true
			end
			if state.loadedOrders >= 1 then
				break
			end
		end
		expect.truthy(heldLock)
		expect.truthy(netted)
		expect.equal(state.loadedOrders, 1)
		expect.equal(state.customerOrders[key], nil)
	end)

	t.test("the second Lot Worker rests at rest point 5", function()
		local h = harness()
		local state = addCompany(h)
		hire(h, "LotWorker2")
		runUntil(h, WORKER2, "Idle", 30)
		local post = GameConfig.Staff.LotWorker2Post
		samePoint(h.world.positions[WORKER2], post.x, post.z)
		expect.truthy(h.staff:setEnergyForTest(A, "LotWorker2", 10))
		runUntil(h, WORKER2, "Resting", 30)
		local seat = Staff.restPoint(state.breakArea, "LotWorker2")
		local fifth = Staff.toLot(state.breakArea, GameConfig.Staff.BreakArea.RestPoints[5])
		samePoint(seat, fifth.x, fifth.z)
		samePoint(h.world.positions[WORKER2], seat.x, seat.z)
		run(h, GameConfig.Staff.EnergySaveSeconds + 1)
		local saved = state.staffEnergy.LotWorker2
		expect.equal(saved, math.floor(saved))
		expect.truthy(saved >= 10 and saved < 100)
	end)

	-- CM2-NET4: with the electric machine staff drop un-netted trees into the input rack and take
	-- netted ones from the output rack.
	local ElectricNetting = require(Shared:WaitForChild("ElectricNetting"))

	local function movedTo(h, staffId: string, point): boolean
		for _, call in ipairs(h.world.calls) do
			if
				(call.name == "moveTo" or call.name == "snapTo")
				and call.args[1] == staffId
				and math.abs(call.args[2].x - point.x) < 1e-6
				and math.abs(call.args[2].z - point.z) < 1e-6
			then
				return true
			end
		end
		return false
	end

	t.test("netter drops into the input rack", function()
		local h = harness()
		local state = addCompany(h)
		state.progression.electricNetter = 1
		local order = addOrder(h, state, 1, false)
		hire(h, "Netter")
		local seen: { string } = {}
		local afterRack = nil
		for _ = 1, 120 * TICKS_PER_SECOND do
			tick(h)
			local current = stateOf(h, NETTER)
			if current ~= nil and seen[#seen] ~= current then
				if seen[#seen] == "CarryingToRack" then
					afterRack = current
				end
				table.insert(seen, current)
			end
			if afterRack ~= nil then
				break
			end
		end
		local path = table.concat(seen, ",")
		expect.truthy(string.find(path, "WalkingToPickup,CarryingToRack", 1, true) ~= nil)
		expect.falsy(string.find(path, "Netting", 1, true) ~= nil)
		expect.truthy(afterRack == "Idle" or afterRack == "WalkingToPost")
		expect.truthy(movedTo(h, NETTER, GameConfig.Staff.InputRackApproach))
		local open = state.customerOrders[tostring(order.orderNumber)]
		expect.equal(ElectricNetting.stageOf(open), "machine")
		expect.equal(open.carriedBy, nil)
		expect.equal(open.netMethod, "electric")
		expect.equal(lastCall(h, "dropTree", NETTER) ~= nil, true)
	end)

	t.test("lot worker takes from the output rack", function()
		local h = harness()
		local state = addCompany(h)
		state.progression.electricNetter = 1
		local order = addOrder(h, state, 1, false)
		local key = tostring(order.orderNumber)
		local cash = state.cash
		hire(h, "LotWorker")
		local advanced = false
		for _ = 1, 180 * TICKS_PER_SECOND do
			tick(h)
			local open = state.customerOrders[key]
			if not advanced and open ~= nil and ElectricNetting.stageOf(open) == "machine" then
				advanced = true
				h.clock += GameConfig.Netting.ElectricCycleSeconds
				h.service:serviceCustomerOrdersAll()
				expect.equal(ElectricNetting.stageOf(open), "output")
			end
			if state.loadedOrders >= 1 then
				break
			end
		end
		expect.truthy(advanced)
		expect.equal(state.loadedOrders, 1)
		expect.equal(state.customerOrders[key], nil)
		expect.truthy(movedTo(h, WORKER, GameConfig.Staff.InputRackApproach))
		expect.truthy(movedTo(h, WORKER, GameConfig.Staff.OutputRackApproach))
		expect.equal(#h.reviews, 1)
		expect.equal(h.reviews[1].netBonus, math.floor(140 * GameConfig.Netting.ElectricSaleBonus))
		expect.equal(state.cash, cash + math.floor(140 * GameConfig.Netting.ElectricSaleBonus))
	end)

	-- CM2-G9d-b (D8): Cashier2 stands at station 2's counter and serves only station 2.
	t.test("station cashier posts", function()
		local h = harness()
		local state = addCompany(h)
		state.progression.hqLevel = 2
		local second = A .. "|Cashier2"
		expect.falsy(h.staff:cashierReady(A, 2))
		hire(h, "Cashier2")
		tick(h)
		expect.equal(stateOf(h, second), "WalkingToPost")
		expect.falsy(h.staff:cashierReady(A, 2))
		runUntil(h, second, "OnDuty", 30)
		local post = NpcPath.staffPoint(2)
		samePoint(h.world.positions[second], post.x, post.z)
		local faced = lastCall(h, "face", second) :: any
		local slot = NpcPath.queueSlot(1, 2)
		samePoint(faced.args[2], slot.x, slot.z)
		expect.truthy(h.staff:cashierReady(A, 2))
		expect.falsy(h.staff:cashierReady(A, 1))
		expect.falsy(h.staff:cashierReady(A))
		expect.falsy(h.staff:cashierReady(A, 3))
		expect.falsy(h.staff:cashierReady(A, 4))
		expect.truthy(h.staff:setEnergyForTest(A, "Cashier2", 20))
		tick(h)
		expect.equal(stateOf(h, second), "WalkingToBreak")
		expect.falsy(h.staff:cashierReady(A, 2))
	end)

	-- CM2-32/33b (H8): after an HQ move the on-duty Cashier walks to its post in the new frame.
	t.test("repost", function()
		local V0 = { x = -8, z = -12, yaw = 0 }
		local h = harness()
		local state = addCompany(h)
		hire(h, "Cashier")
		tick(h)
		runUntil(h, CASHIER, "OnDuty", 30)
		expect.equal(h.staff:repost("save:other"), 0)
		state.hqPlacement = { x = V0.x, z = V0.z, yaw = V0.yaw }
		expect.equal(h.staff:repost(A), 1)
		expect.equal(stateOf(h, CASHIER), "WalkingToPost")
		runUntil(h, CASHIER, "OnDuty", 30)
		local post = NpcPath.staffPoint(1, V0)
		samePoint(h.world.positions[CASHIER], post.x, post.z)
		local faced = lastCall(h, "face", CASHIER) :: any
		local slot = NpcPath.queueSlot(1, 1, V0)
		samePoint(faced.args[2], slot.x, slot.z)
	end)

	-- CM2-HOTFIX4: lost avatars are replaced; staff wait for the gated plot; re-entry respawns.
	local function spawnCount(h, staffId: string): number
		local count = 0
		for _, call in ipairs(h.world.calls) do
			if call.name == "spawnAvatar" and call.args[2] == staffId then
				count += 1
			end
		end
		return count
	end

	t.test("a lost avatar is replaced", function()
		local h = harness(nil, true)
		addCompany(h)
		hire(h, "Cashier")
		tick(h)
		expect.equal(spawnCount(h, CASHIER), 1)
		h.world.lost[CASHIER] = true
		tick(h)
		h.world.lost[CASHIER] = nil
		expect.equal(countCalls(h, "despawn", CASHIER), 1)
		expect.equal(entryOf(h, CASHIER), nil)
		expect.equal(h.staff:snapshot().lost, 1)
		for _ = 1, GameConfig.Staff.RespawnSeconds * TICKS_PER_SECOND - 1 do
			tick(h)
		end
		expect.equal(spawnCount(h, CASHIER), 1)
		expect.equal(entryOf(h, CASHIER), nil)
		tick(h)
		expect.equal(spawnCount(h, CASHIER), 2)
		expect.truthy(entryOf(h, CASHIER) ~= nil)
		run(h, 2)
		expect.equal(h.staff:snapshot().lost, 1)
	end)

	t.test("a world without alive never loses an avatar", function()
		local h = harness()
		addCompany(h)
		hire(h, "Cashier")
		hire(h, "LotWorker")
		for _ = 1, 40 do
			tick(h)
		end
		expect.equal(countCalls(h, "despawn", CASHIER), 0)
		expect.equal(countCalls(h, "despawn", WORKER), 0)
		expect.equal(h.staff:snapshot().lost, 0)
	end)

	t.test("load staff are never checked", function()
		local h = harness(nil, true)
		expect.equal(h.staff:spawnLoad(PLOT_1, 1, 30), 1)
		local loadId = h.staff:snapshot().staff[1].staffId
		h.world.lost[loadId] = true
		run(h, 2)
		expect.equal(h.staff:count(), 1)
		expect.equal(countCalls(h, "despawn", loadId), 0)
		expect.equal(h.staff:snapshot().lost, 0)
	end)

	t.test("no staff while plotOf is closed", function()
		local h = harness()
		addCompany(h)
		hire(h, "Cashier")
		h.plots[A] = nil
		for _ = 1, 8 do
			tick(h)
		end
		expect.equal(spawnCount(h, CASHIER), 0)
		expect.equal(h.staff:count(), 0)
		h.plots[A] = PLOT_1
		tick(h)
		expect.equal(spawnCount(h, CASHIER), 1)
		expect.truthy(entryOf(h, CASHIER) ~= nil)
	end)

	t.test("re-entry respawns every hire", function()
		local h = harness()
		addCompany(h)
		hire(h, "Cashier")
		hire(h, "LotWorker")
		tick(h)
		expect.equal(h.staff:count(), 2)
		expect.truthy(h.service:unloadCompany(A))
		tick(h)
		expect.equal(h.staff:count(), 0)
		local state = h.service:loadCompany(A, 42)
		tick(h)
		local token = h.service:sessionToken(A)
		expect.truthy(token ~= nil)
		local records = (h.staff :: any)._records
		expect.truthy(records[CASHIER] ~= nil)
		expect.truthy(records[WORKER] ~= nil)
		expect.equal(records[CASHIER].token, token)
		expect.equal(records[WORKER].token, token)
		expect.equal(state.staff.Cashier, 1)
		expect.equal(state.staff.LotWorker, 1)
	end)
end
