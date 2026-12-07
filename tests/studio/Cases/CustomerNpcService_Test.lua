--!strict
-- CM2-N1: the walking customer director, headless. The fake world records every call; its
-- moveTo puts the avatar on the target at once (or never, for a stuck world). Ticks run in
-- 0.2-s steps of a fake clock; the company service has its own (integer) clock.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local NpcPath = require(Shared:WaitForChild("NpcPath"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local CustomerNpcService = require(Services:WaitForChild("CustomerNpcService"))
	local expect = t.expect

	local A, B = "save:a", "save:b"
	local PLOT_1, PLOT_2 = "Plot_01", "Plot_02"
	local FULL_PATH = {
		"Arriving",
		"WalkingIn",
		"Browsing",
		"WalkingToTree",
		"PickingUp",
		"WalkingToQueue",
		"Queued",
		"CheckingOut",
		"WalkingToCar",
		"WaitingAtCar",
	}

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

	-- shortBy: moveTo stops that many studs short of its target (Fix round 1 corner test).
	local function fakeWorld(stuck: boolean?, shortBy: number?)
		-- CM2-EVENTVIP: vipLooks[visitId] is the vip (look) argument of spawnCar and spawnAvatar.
		local world = { calls = {}, positions = {}, vipLooks = {} }
		local function log(name: string, ...)
			table.insert(world.calls, { name = name, args = { ... } })
		end
		local function copy(p)
			return { x = p.x, z = p.z }
		end
		function world:spawnCar(plotId, visitId, space, seq, vip)
			log("spawnCar", plotId, visitId, space, seq)
			self.vipLooks[visitId] = vip
			return true
		end
		function world:adoptCar(plotId, visitId, orderNumber)
			log("adoptCar", plotId, visitId, orderNumber)
		end
		function world:dismissCar(plotId, visitId)
			log("dismissCar", plotId, visitId)
		end
		function world:destroyCar(plotId, visitId)
			log("destroyCar", plotId, visitId)
		end
		function world:spawnAvatar(plotId, visitId, seq, door, vip)
			log("spawnAvatar", plotId, visitId, seq, copy(door))
			self.vipLooks[visitId] = vip
			self.positions[visitId] = copy(door)
			return true
		end
		function world:moveTo(visitId, p)
			log("moveTo", visitId, copy(p))
			local current = self.positions[visitId]
			if not stuck and current then
				if shortBy ~= nil then
					local dx, dz = p.x - current.x, p.z - current.z
					local length = math.sqrt(dx * dx + dz * dz)
					if length > shortBy then
						local scale = (length - shortBy) / length
						self.positions[visitId] = { x = current.x + dx * scale, z = current.z + dz * scale }
					end
				else
					self.positions[visitId] = copy(p)
				end
			end
		end
		function world:snapTo(visitId, p)
			log("snapTo", visitId, copy(p))
			if self.positions[visitId] then
				self.positions[visitId] = copy(p)
			end
		end
		function world:position(visitId)
			local p = self.positions[visitId]
			return if p then copy(p) else nil
		end
		function world:holdTree(visitId, sizeId)
			log("holdTree", visitId, sizeId)
		end
		function world:dropTree(visitId)
			log("dropTree", visitId)
		end
		function world:say(visitId)
			log("say", visitId)
		end
		function world:despawn(visitId)
			log("despawn", visitId)
			self.positions[visitId] = nil
		end
		function world:showCheckout(plotId, info)
			log("showCheckout", plotId, info)
		end
		function world:face(visitId, p)
			log("face", visitId, copy(p))
		end
		function world:showVipPrompt(plotId, visitId, on) -- CM2-VIP
			log("showVipPrompt", plotId, visitId, on)
		end
		return world
	end

	local function harness(options, stuck: boolean?, shortBy: number?, eventVip: (() -> boolean)?)
		local h = { ticks = 0, clock = 1000 }
		h.world = fakeWorld(stuck, shortBy)
		-- CM2-SALE1: h.roll is the company service's random roll (0 when nil).
		h.service = CompanyStateService.new(fakePersistence(), function()
			return h.clock
		end, function()
			return h.roll or 0
		end)
		h.plots = {}
		-- CM2-25/26: a stand-in for the visible Cashier, on duty whenever one is hired.
		h.staff = {
			cashierReady = function(_, companyId)
				local view = h.service:getStaffView(companyId)
				return view ~= nil and view.hired.Cashier == true
			end,
		}
		h.npc = CustomerNpcService.new({
			companies = h.service,
			plotOf = function(companyId)
				return h.plots[companyId]
			end,
			world = h.world,
			now = function()
				return h.ticks / 5
			end,
			staff = h.staff,
			-- CM2-G12a: the save's arrival rate; existing tests leave h.rate nil (day, 1).
			arrivalRate = function()
				return h.rate or 1
			end,
			eventVip = eventVip, -- CM2-EVENTVIP
		}, options)
		h.service:setCustomerOrdersChangedHandler(function(companyId, summary)
			table.insert(h.world.calls, { name = "ordersChanged", args = { companyId } })
			h.npc:onOrdersChanged(companyId, summary)
		end)
		return h
	end

	local function addCompany(h, companyId: string, plotId: string, trees: number)
		local state = h.service:loadCompany(companyId, 42)
		state.progression.parkingTier = 4
		-- CM2-N2: a hired Cashier serves the counter after 3 s.
		state.staff.Cashier = 1
		for index = 1, trees do
			state.layout.placements["douglas_" .. index] = {
				speciesId = "DouglasFir",
				sizeId = "Medium",
				transform = { x = -35 + 7 * index, y = 0, z = -20, rotation = 0 },
			}
		end
		h.plots[companyId] = plotId
		return state
	end

	local function run(h, seconds: number)
		for _ = 1, math.floor(seconds * 5 + 0.5) do
			h.ticks += 1
			h.npc:tick()
		end
	end

	local function visitOf(h, visitId: string)
		for _, visit in ipairs(h.npc:snapshot().visits) do
			if visit.visitId == visitId then
				return visit
			end
		end
		return nil
	end

	local function stateOf(h, visitId: string): string?
		local visit = visitOf(h, visitId)
		return if visit then visit.state else nil
	end

	local function runUntil(h, visitId: string, wanted: string, maxSeconds: number)
		for _ = 1, math.floor(maxSeconds * 5) do
			if stateOf(h, visitId) == wanted then
				break
			end
			h.ticks += 1
			h.npc:tick()
		end
		expect.equal(stateOf(h, visitId), wanted)
		return visitOf(h, visitId)
	end

	local function spawn(h, companyId: string, profile: number): string
		local ok, visitId = h.npc:spawnForTest(companyId, profile)
		expect.truthy(ok)
		return visitId
	end

	local function callIndex(h, name: string, value: any): number?
		for index, call in ipairs(h.world.calls) do
			if call.name == name and (value == nil or table.find(call.args, value) ~= nil) then
				return index
			end
		end
		return nil
	end

	local function claimCount(h, companyId: string): number
		local count = 0
		for _ in pairs(h.service:npcClaimsForTest(companyId)) do
			count += 1
		end
		return count
	end

	t.test("every state has a positive timeout and a known exit", function()
		local Fsm = CustomerNpcService.Fsm
		local count = 0
		for _, entry in pairs(Fsm) do
			count += 1
			expect.truthy(type(entry.timeout) == "number" and entry.timeout > 0)
			expect.truthy(entry.onTimeout == "Done" or Fsm[entry.onTimeout] ~= nil)
		end
		-- CM2-COCOA1: WalkingToCocoa, DrinkingCocoa; CM2-35c: WalkingToDecor, ViewingDecor; CM2-BUS:
		-- WalkingFromStop, WalkingToStop, WaitingForBus, Boarding; CM2-VIP: VipWaiting
		expect.equal(count, 23)
	end)

	t.test("a customer walks the full path", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 1)
		local visitId = spawn(h, A, 8)
		local visit = runUntil(h, visitId, "WaitingAtCar", 200)
		expect.equal(#visit.history, #FULL_PATH)
		for index, state in ipairs(FULL_PATH) do
			expect.equal(visit.history[index], state)
		end
		local orders = h.service:getCustomerOrders(A).orders
		expect.equal(#orders, 1)
		expect.equal(orders[1].parkingSpace, visit.space)
		expect.equal(visit.orderNumber, orders[1].orderNumber)
		local adopted = callIndex(h, "adoptCar", visitId) :: number
		local synced = callIndex(h, "ordersChanged") :: number
		expect.truthy(adopted ~= nil and synced ~= nil and adopted < synced)
		expect.equal(visit.snaps, 0)
		expect.truthy(callIndex(h, "say", visitId))
	end)

	t.test("the carried tree is hidden while carried", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 1)
		local visitId = spawn(h, A, 8)
		runUntil(h, visitId, "PickingUp", 100)
		expect.truthy(h.npc:carriedPlacements(A).douglas_1)
		expect.truthy(callIndex(h, "holdTree", visitId))
		runUntil(h, visitId, "WaitingAtCar", 100)
		expect.equal(next(h.npc:carriedPlacements(A)), nil)
	end)

	t.test("a stuck leg snaps after LegTimeout", function()
		local h = harness(nil, true)
		addCompany(h, A, PLOT_1, 1)
		local visitId = spawn(h, A, 8)
		runUntil(h, visitId, "WalkingIn", 10)
		run(h, 20.2)
		local visit = visitOf(h, visitId)
		expect.equal(visit.state, "Browsing")
		expect.equal(visit.snaps, 1)
		expect.truthy(callIndex(h, "snapTo", visitId))
		local snapshot = h.npc:snapshot()
		local last = snapshot.snapLog[#snapshot.snapLog]
		expect.truthy(last ~= nil)
		expect.equal(last.visitId, visitId)
		expect.equal(last.state, "WalkingIn")
		expect.equal(snapshot.customerSnaps, 1)
	end)

	t.test("queue patience runs out and releases the tree", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 1)
		state.staff.Cashier = 0
		local visitId = spawn(h, A, 8)
		runUntil(h, visitId, "Queued", 100)
		expect.truthy(state.reservations.douglas_1)
		local abandoned = state.abandonedCustomers
		local walkedOut = state.walkedOutCustomers
		run(h, 89.8)
		expect.equal(stateOf(h, visitId), "CheckingOut")
		run(h, 0.4)
		local visit = visitOf(h, visitId)
		expect.equal(visit.history[8], "CheckingOut")
		expect.equal(visit.history[9], "WalkingOut")
		expect.equal(state.reservations.douglas_1, nil)
		expect.equal(state.abandonedCustomers, abandoned + 1)
		expect.equal(state.walkedOutCustomers, walkedOut + 1)
		expect.equal(next(h.npc:carriedPlacements(A)), nil)
	end)

	-- CM2-G9a: the HQ's patience bonus reaches the visit through npcArrive (HQ 4: 117 s).
	t.test("queue patience follows the HQ tier", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 1)
		state.staff.Cashier = 0
		state.progression.hqLevel = 4
		local visitId = spawn(h, A, 8)
		runUntil(h, visitId, "Queued", 100)
		local walkedOut = state.walkedOutCustomers
		run(h, 100)
		expect.truthy(stateOf(h, visitId) == "Queued" or stateOf(h, visitId) == "CheckingOut")
		expect.equal(state.walkedOutCustomers, walkedOut)
		run(h, 18)
		local visit = visitOf(h, visitId)
		expect.truthy(table.find(visit.history, "WalkingOut") ~= nil)
		expect.equal(state.walkedOutCustomers, walkedOut + 1)
	end)

	t.test("giving up on the way to the tree releases it", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 1)
		local visitId = spawn(h, A, 8)
		runUntil(h, visitId, "WalkingToTree", 100)
		expect.truthy(state.reservations.douglas_1)
		expect.truthy(h.npc:giveUpForTest(visitId))
		expect.equal(state.reservations.douglas_1, nil)
		expect.equal(stateOf(h, visitId), "WalkingOut")
		expect.falsy(h.npc:giveUpForTest(visitId))
	end)

	t.test("the customer leaves when the order is loaded", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 1)
		local visitId = spawn(h, A, 8)
		local visit = runUntil(h, visitId, "WaitingAtCar", 200)
		local number = visit.orderNumber
		-- CM2-NET1: loading needs a netted tree.
		state.customerOrders[tostring(number)].netStage = "netted"
		state.customerOrders[tostring(number)].netMethod = "manual"
		local carried = h.service:handle(A, 42, {
			version = 1,
			requestId = "npc_carry_1",
			action = "Order.Carry",
			payload = { orderNumber = number },
		})
		expect.truthy(carried.ok)
		local loaded = h.service:handle(A, 42, {
			version = 1,
			requestId = "npc_load_1",
			action = "Order.Load",
			payload = { orderNumber = number, carNumber = number },
		})
		expect.truthy(loaded.ok)
		expect.equal(stateOf(h, visitId), "Departing")
		expect.truthy(callIndex(h, "despawn", visitId))
		expect.equal(callIndex(h, "dismissCar", visitId), nil)
		run(h, 2.4)
		expect.equal(stateOf(h, visitId), "Departing")
		run(h, 0.2)
		expect.equal(visitOf(h, visitId), nil)
		expect.equal(claimCount(h, A), 0)
	end)

	t.test("a waiting customer leaves after 130 s", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 1)
		local visitId = spawn(h, A, 8)
		runUntil(h, visitId, "WaitingAtCar", 200)
		run(h, 129.8)
		expect.equal(stateOf(h, visitId), "WaitingAtCar")
		run(h, 0.4)
		expect.equal(stateOf(h, visitId), "Departing")
	end)

	t.test("no matching stock sends the customer home", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 1)
		local visitId = spawn(h, A, 5)
		local abandoned = state.abandonedCustomers
		local visit = runUntil(h, visitId, "Departing", 100)
		local n = #visit.history
		expect.equal(visit.history[n - 2], "Browsing")
		expect.equal(visit.history[n - 1], "WalkingOut")
		expect.truthy(callIndex(h, "dismissCar", visitId))
		expect.equal(state.abandonedCustomers, abandoned + 1)
		expect.equal(next(state.reservations), nil)
	end)

	t.test("the budget caps NPCs per plot and server", function()
		local h = harness()
		for index = 1, 6 do
			addCompany(h, "save:" .. index, "Plot_0" .. index, 1)
		end
		for _ = 1, 4 do
			expect.equal(h.npc:arrivalPass(false), 6)
		end
		expect.equal(h.npc:count(), 24)
		expect.equal(h.npc:arrivalPass(false), 0)
		expect.equal(h.npc:count(), 24)
		for index = 1, 6 do
			expect.equal(h.npc:countOnPlot("Plot_0" .. index), 4)
		end

		local small = harness({ maxPerServer = 3 })
		for index = 1, 6 do
			addCompany(small, "save:" .. index, "Plot_0" .. index, 1)
		end
		expect.equal(small.npc:arrivalPass(false), 3)
		expect.equal(small.npc:arrivalPass(false), 0)
		expect.equal(small.npc:count(), 3)
	end)

	t.test("clearPlot removes only that plot", function()
		local h = harness()
		local stateA = addCompany(h, A, PLOT_1, 1)
		addCompany(h, B, PLOT_2, 1)
		local visitA = spawn(h, A, 8)
		local visitB = spawn(h, B, 8)
		runUntil(h, visitA, "WalkingToTree", 100)
		expect.truthy(stateA.reservations.douglas_1)
		expect.equal(claimCount(h, A), 1)
		h.npc:clearPlot(PLOT_1)
		expect.equal(visitOf(h, visitA), nil)
		expect.truthy(callIndex(h, "despawn", visitA))
		expect.truthy(callIndex(h, "destroyCar", visitA))
		expect.equal(claimCount(h, A), 0)
		expect.truthy(visitOf(h, visitB))
		expect.equal(callIndex(h, "despawn", visitB), nil)
		expect.equal(claimCount(h, B), 1)
		-- The reservation stays until the next sweep.
		expect.truthy(stateA.reservations.douglas_1)
		h.npc:arrivalPass(true)
		expect.equal(stateA.reservations.douglas_1, nil)
		expect.truthy(visitOf(h, visitB))
	end)

	t.test("an unloaded or reloaded session removes its NPCs", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 1)
		local first = spawn(h, A, 8)
		runUntil(h, first, "Browsing", 10)
		local abandoned = state.abandonedCustomers
		expect.truthy(h.service:unloadCompany(A))
		run(h, 0.2)
		expect.equal(h.npc:count(), 0)
		expect.equal(state.abandonedCustomers, abandoned)

		local reloaded = h.service:loadCompany(A, 42)
		-- CM2-BROWSE: the first visit reserved its tree on entering Browsing; the arrival pass
		-- sweeps that orphaned reservation before the next customer arrives.
		h.npc:arrivalPass(true)
		local second = spawn(h, A, 8)
		runUntil(h, second, "Browsing", 10)
		local before = reloaded.abandonedCustomers
		expect.truthy(h.service:unloadCompany(A))
		expect.truthy(h.service:loadCompany(A, 42))
		run(h, 0.2)
		expect.equal(h.npc:count(), 0)
		expect.equal(reloaded.abandonedCustomers, before)
	end)

	t.test("shutdown stops arrivals and removes all", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 2)
		spawn(h, A, 8)
		h.npc:arrivalPass(false)
		expect.equal(h.npc:count(), 2)
		state.reservations.douglas_2 = { customerId = "visit:99", expiresAt = 2000, salePrice = 100 }
		h.npc:shutdown()
		expect.equal(h.npc:count(), 0)
		expect.equal(h.npc:arrivalPass(false), 0)
		expect.equal(state.reservations.douglas_2.customerId, "visit:99")
		local ok, code = h.npc:spawnForTest(A, 8)
		expect.falsy(ok)
		expect.equal(code, "NpcBudget")
		expect.equal(h.npc:spawnLoad(PLOT_1, 2), 0)
		run(h, 1)
		expect.equal(h.npc:count(), 0)
	end)

	t.test("a lost avatar counts as giving up", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 1)
		local visitId = spawn(h, A, 8)
		runUntil(h, visitId, "WalkingToTree", 100)
		expect.truthy(state.reservations.douglas_1)
		local abandoned = state.abandonedCustomers
		h.world.positions[visitId] = nil
		run(h, 0.2)
		expect.equal(stateOf(h, visitId), "Departing")
		expect.equal(state.reservations.douglas_1, nil)
		expect.equal(state.abandonedCustomers, abandoned + 1)
	end)

	t.test("the visit cap ends a long visit", function()
		local h = harness({ maxVisitSeconds = 5 })
		addCompany(h, A, PLOT_1, 1)
		local visitId = spawn(h, A, 8)
		run(h, 4.8)
		local state = stateOf(h, visitId)
		expect.truthy(state ~= nil and state ~= "Departing")
		run(h, 0.6)
		expect.equal(stateOf(h, visitId), "Departing")
	end)

	t.test("the queue serves in join order", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 2)
		local one = spawn(h, A, 8)
		local two = spawn(h, A, 20)
		local queue = {}
		for _ = 1, 500 do
			queue = h.npc:queue(PLOT_1)
			if #queue == 2 then
				break
			end
			run(h, 0.2)
		end
		expect.equal(#queue, 2)
		local firstJoiner, secondJoiner = queue[1], queue[2]
		expect.truthy((firstJoiner == one and secondJoiner == two) or (firstJoiner == two and secondJoiner == one))
		runUntil(h, firstJoiner, "WaitingAtCar", 100)
		runUntil(h, secondJoiner, "WaitingAtCar", 100)
		local first, second = visitOf(h, firstJoiner), visitOf(h, secondJoiner)
		expect.truthy(first.orderNumber < second.orderNumber)
		local slot1, slot2 = NpcPath.queueSlot(1), NpcPath.queueSlot(2)
		local sawSlot2, sawSlot1After = false, false
		for _, call in ipairs(h.world.calls) do
			if call.name == "moveTo" and call.args[1] == secondJoiner then
				local p = call.args[2]
				if p.x == slot2.x and p.z == slot2.z then
					sawSlot2 = true
				elseif sawSlot2 and p.x == slot1.x and p.z == slot1.z then
					sawSlot1After = true
				end
			end
		end
		expect.truthy(sawSlot2)
		expect.truthy(sawSlot1After)
	end)

	t.test("a load NPC loops without company state", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 1)
		local revision = state.revision
		expect.equal(h.npc:spawnLoad(PLOT_1, 2, 10), 2)
		local snapshot = h.npc:snapshot()
		expect.equal(snapshot.count, 2)
		for index, visit in ipairs(snapshot.visits) do
			expect.equal(visit.state, "LoadLoop")
			expect.truthy(visit.loadTest)
			expect.equal(string.sub(visit.visitId, 1, 5), "load:")
			local spawned = h.world.calls[callIndex(h, "spawnAvatar", visit.visitId) :: number]
			local door = NpcPath.door(index)
			expect.equal(spawned.args[4].x, door.x)
			expect.equal(spawned.args[4].z, door.z)
		end
		expect.equal(callIndex(h, "spawnCar"), nil)
		run(h, 9.8)
		expect.equal(h.npc:snapshot().visits[1].state, "LoadLoop")
		run(h, 0.2)
		expect.equal(h.npc:snapshot().visits[1].state, "Departing")
		run(h, 2.4)
		expect.equal(h.npc:count(), 2)
		run(h, 0.2)
		expect.equal(h.npc:count(), 0)
		expect.equal(h.npc:clearLoad(), 0)
		expect.equal(state.revision, revision)
		expect.equal(claimCount(h, A), 0)
	end)

	t.test("a plot that no longer maps to the company removes its NPCs", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 1)
		local visitId = spawn(h, A, 8)
		runUntil(h, visitId, "Browsing", 10)
		h.plots[A] = PLOT_2
		run(h, 0.2)
		expect.equal(h.npc:count(), 0)
		expect.truthy(callIndex(h, "despawn", visitId))
		expect.truthy(callIndex(h, "destroyCar", visitId))
		h.plots[A] = nil
		local ok, code = h.npc:spawnForTest(A, 8)
		expect.falsy(ok)
		expect.equal(code, "CompanyUnavailable")
	end)

	t.test("load NPCs use the budget and clearLoad removes them", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 1)
		local customer = spawn(h, A, 8)
		expect.equal(h.npc:spawnLoad(PLOT_1, 4), 3)
		local doors = {}
		for _, call in ipairs(h.world.calls) do
			if call.name == "spawnAvatar" then
				table.insert(doors, call.args[4])
			end
		end
		expect.equal(#doors, 3)
		for index, door in ipairs(doors) do
			expect.equal(door.x, NpcPath.door(index).x)
		end
		expect.equal(h.npc:clearLoad(), 3)
		expect.equal(h.npc:count(), 1)
		expect.truthy(visitOf(h, customer))
	end)

	t.test("a failed checkout counts one abandonment", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 1)
		local visitId = spawn(h, A, 8)
		runUntil(h, visitId, "CheckingOut", 100)
		local abandoned = state.abandonedCustomers
		h.clock += GameConfig.Customers.Npc.ReservationSeconds + 1
		local visit = runUntil(h, visitId, "WalkingOut", 10)
		expect.equal(visit.history[#visit.history - 1], "CheckingOut")
		expect.equal(state.abandonedCustomers, abandoned + 1)
		expect.equal(next(state.reservations), nil)
		expect.equal(#h.service:getCustomerOrders(A).orders, 0)
		run(h, 10)
		expect.equal(visitOf(h, visitId), nil)
		expect.equal(state.abandonedCustomers, abandoned + 1)
		expect.equal(state.walkedOutCustomers, 0)
		expect.equal(state.sales, 0)
	end)

	-- Fix round 1 (F5): corners do not get cut, and a stopped avatar still moves on.
	-- CM2-LOTLAY: the corner is the gate fence's inner edge on the way from the last queue slot to the car.
	t.test("corners advance within CornerRadius or once stopped", function()
		local h = harness(nil, false, 1.2)
		expect.equal(h.npc:spawnLoad(PLOT_1, 1), 1)
		local visitId = h.npc:snapshot().visits[1].visitId
		local visit = (h.npc :: any)._visits[visitId]
		for _ = 1, 50 do
			if visit.loadLeg == 3 then
				break
			end
			run(h, 0.2)
		end
		expect.equal(visit.loadLeg, 3)
		-- CM2-PARK Amendment 1: door 1 at (-10, 33) adds the fence corner (-5.15, 31.75).
		expect.equal(#visit.waypoints, 3)
		expect.truthy(math.abs(visit.waypoints[1].x + 5.15) < 1e-6)
		expect.truthy(math.abs(visit.waypoints[1].z - 24) < 1e-6)
		expect.equal(visit.waypointIndex, 1)
		run(h, 0.2)
		expect.equal(visit.waypointIndex, 1)
		run(h, 0.2)
		expect.equal(visit.waypointIndex, 2)
		run(h, 10)
		expect.equal(visit.snaps, 0)
		expect.equal(h.npc:snapshot().loadSnaps, 0)
	end)

	t.test("an arrival override applies to the next real arrival only", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 2)
		h.npc:setArrivalOverrideForTest(A, 8)
		expect.equal(h.npc:arrivalPass(false), 1)
		local first = h.npc:snapshot().visits[1]
		expect.equal(first.customerNumber, 8)
		runUntil(h, first.visitId, "WalkingToTree", 100)
		expect.equal(h.npc:arrivalPass(false), 1)
		local snapshot = h.npc:snapshot()
		expect.equal(snapshot.count, 2)
		expect.equal(snapshot.visits[2].customerNumber, 1)
	end)

	t.test("a paused arrival pass never spawns, even with an override", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 2)
		h.npc:setArrivalOverrideForTest(A, 8)
		for _ = 1, 3 do
			expect.equal(h.npc:arrivalPass(true), 0)
		end
		expect.equal(h.npc:snapshot().count, 0)
		h.npc:resetForTest(nil)
		expect.equal(h.npc:arrivalPass(false), 1)
		expect.equal(h.npc:snapshot().visits[1].customerNumber, 1)
	end)

	t.test("resetForTest removes a company's visits at once", function()
		local h = harness()
		local stateA = addCompany(h, A, PLOT_1, 2)
		addCompany(h, B, PLOT_2, 1)
		local reservedVisit = spawn(h, A, 8)
		local visitB = spawn(h, B, 8)
		runUntil(h, reservedVisit, "WalkingToTree", 100)
		local otherVisit = spawn(h, A, 20)
		expect.truthy(next(stateA.reservations) ~= nil)
		expect.equal(claimCount(h, A), 2)
		expect.equal(h.npc:resetForTest(A), 2)
		for _, visitId in ipairs({ reservedVisit, otherVisit }) do
			expect.equal(visitOf(h, visitId), nil)
			expect.truthy(callIndex(h, "despawn", visitId))
			expect.truthy(callIndex(h, "destroyCar", visitId))
		end
		expect.equal(next(stateA.reservations), nil)
		expect.equal(claimCount(h, A), 0)
		expect.truthy(visitOf(h, visitB))
		expect.equal(callIndex(h, "despawn", visitB), nil)
		expect.equal(claimCount(h, B), 1)
		expect.equal(h.npc:resetForTest(), 1)
		expect.equal(h.npc:count(), 0)
	end)

	-- CM2-G12a: arrival credit per company; each pass adds the rate and an arrival needs 1.
	t.test("night arrival rate halves arrivals", function()
		local h = harness()
		h.rate = 0.5
		addCompany(h, A, PLOT_1, 4)
		expect.equal(h.npc:arrivalPass(false), 1)
		expect.equal(h.npc:arrivalPass(false), 0)
		expect.equal(h.npc:arrivalPass(false), 1)
		expect.equal(h.npc:arrivalPass(false), 0)
		expect.equal(h.npc:count(), 2)
	end)

	t.test("a refused arrival keeps its credit", function()
		local h = harness()
		h.rate = 0.5
		local state = addCompany(h, A, PLOT_1, 0)
		expect.equal(h.npc:arrivalPass(false), 0)
		expect.equal(h.npc:arrivalPass(false), 0)
		for index = 1, 2 do
			state.layout.placements["douglas_" .. index] = {
				speciesId = "DouglasFir",
				sizeId = "Medium",
				transform = { x = -35 + 7 * index, y = 0, z = -20, rotation = 0 },
			}
		end
		expect.equal(h.npc:arrivalPass(false), 1)
		expect.equal(h.npc:count(), 1)
	end)

	-- CM2-PARK: with every space taken the next car is held (no drive-past) and enters once the
	-- space frees.
	t.test("a 1-space plot serves 3 customers in sequence", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 3)
		state.progression.parkingTier = 1
		for n, profile in ipairs({ 8, 20, 32 }) do
			h.npc:setArrivalOverrideForTest(A, profile)
			expect.equal(h.npc:arrivalPass(false), 1)
			local visit = nil
			for _, entry in ipairs(h.npc:snapshot().visits) do
				if entry.customerNumber == profile then
					visit = entry
				end
			end
			expect.truthy(visit)
			expect.equal(visit.space, 1)
			expect.equal(h.npc:heldSince(A), nil)
			expect.equal(h.npc:arrivalPass(false), 0)
			expect.truthy(h.npc:heldSince(A) ~= nil)
			expect.equal(claimCount(h, A), 1)
			local waiting = runUntil(h, visit.visitId, "WaitingAtCar", 200)
			local number = waiting.orderNumber
			-- CM2-NET1: loading needs a netted tree.
			state.customerOrders[tostring(number)].netStage = "netted"
			state.customerOrders[tostring(number)].netMethod = "manual"
			expect.truthy(h.service:handle(A, 42, {
				version = 1,
				requestId = "one_space_carry_" .. n,
				action = "Order.Carry",
				payload = { orderNumber = number },
			}).ok)
			expect.truthy(h.service:handle(A, 42, {
				version = 1,
				requestId = "one_space_load_" .. n,
				action = "Order.Load",
				payload = { orderNumber = number, carNumber = number },
			}).ok)
			run(h, 2.6)
			expect.equal(visitOf(h, visit.visitId), nil)
		end
		expect.equal(state.sales, 3)
		expect.equal(state.drivePastCustomers, 0)
	end)

	-- CM2-SALE1: on the tutorial's Checkout step a live arrival buys even with a high roll.
	t.test("a live tutorial arrival buys with a random roll (CM2-SALE1)", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 1)
		state.tutorial = { step = "Checkout", skipped = false }
		h.roll = 0.99
		local cash0 = state.cash
		expect.equal(h.npc:arrivalPass(false), 1)
		local first = h.npc:snapshot().visits[1]
		expect.equal(first.customerNumber, 1)
		runUntil(h, first.visitId, "WaitingAtCar", 200)
		expect.equal(state.sales, 1)
		expect.equal(state.cash, cash0 + 140)
		expect.equal(state.tutorial.step, "Net") -- CM2-TUT5: the sale leads to netting
		local entry = h.npc:snapshot().decisionLog[1]
		expect.equal(entry.decision, "Reserved")
		expect.equal(entry.visitId, first.visitId)
	end)

	-- CM2-TUT5: the tutorial customer browses GameConfig.Tutorial.CustomerBrowseStops trees.
	t.test("browseStopCount shortens the tutorial customer's browse (CM2-TUT5)", function()
		local npc = GameConfig.Customers.Npc
		for seq = 0, 5 do
			expect.equal(CustomerNpcService.browseStopCount(seq, true), GameConfig.Tutorial.CustomerBrowseStops)
			expect.equal(
				CustomerNpcService.browseStopCount(seq, false),
				npc.BrowseStopsMin + (seq % (npc.BrowseStopsMax - npc.BrowseStopsMin + 1))
			)
		end
		expect.equal(GameConfig.Tutorial.CustomerBrowseStops, 1)
	end)

	t.test("the decision log records each pick and resetForTest clears it (CM2-SALE1)", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 1)
		-- profile 5's budget (99 %) is below every benchmark price (CM2-SALE2 soft preferences)
		local first = spawn(h, A, 5)
		runUntil(h, first, "Departing", 100)
		local second = spawn(h, A, 8)
		runUntil(h, second, "WalkingToTree", 100)
		local log = h.npc:snapshot().decisionLog
		expect.equal(#log, 2)
		expect.equal(log[1].visitId, first)
		expect.equal(log[1].customerNumber, 5)
		expect.equal(log[1].decision, "NoEligibleStock")
		expect.equal(log[1].placementId, nil)
		expect.equal(log[2].visitId, second)
		expect.equal(log[2].customerNumber, 8)
		expect.equal(log[2].decision, "Reserved")
		expect.equal(log[2].placementId, "douglas_1")
		expect.equal(log[2].salePrice, 140)
		expect.equal(visitOf(h, second).decision, "Reserved")
		h.npc:resetForTest(A)
		expect.equal(#h.npc:snapshot().decisionLog, 0)
	end)

	-- CM2-BROWSE ------------------------------------------------------------------------------

	local Npc = GameConfig.Customers.Npc

	local function internal(h, visitId: string)
		return (h.npc :: any)._visits[visitId]
	end

	-- Ticks until the visit is in one of `wanted`; returns its snapshot entry.
	local function runUntilAny(h, visitId: string, wanted: { string }, maxSeconds: number)
		for _ = 1, math.floor(maxSeconds * 5) do
			if table.find(wanted, stateOf(h, visitId) :: string) ~= nil then
				break
			end
			h.ticks += 1
			h.npc:tick()
		end
		local visit = visitOf(h, visitId)
		expect.truthy(visit ~= nil and table.find(wanted, visit.state) ~= nil)
		return visit
	end

	local function expectDistinctLooks(visit)
		local seen = {}
		for _, look in ipairs(visit.browse.looks) do
			expect.falsy(seen[look.placementId])
			seen[look.placementId] = true
		end
	end

	t.test("browse visits 2-4 trees, none twice, chosen last", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 6)
		for _, planned in ipairs({ 3, 4, 2 }) do
			local visitId = spawn(h, A, 8)
			local visit = runUntil(h, visitId, "WalkingToTree", 100)
			expect.equal(visit.browse.planned, planned)
			expect.equal(#visit.browse.looks, planned)
			expectDistinctLooks(visit)
			expect.equal(visit.browse.looks[#visit.browse.looks].placementId, visit.placementId)
			expect.equal(visit.browse.stops[#visit.browse.stops], visit.placementId)
			for index, state in ipairs(visit.history) do
				expect.equal(state, FULL_PATH[index])
			end
		end
	end)

	t.test("decide runs once when browsing starts, same roll", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 1)
		local calls = {}
		local original = h.service.npcDecide;
		(h.service :: any).npcDecide = function(self, ...)
			table.insert(calls, { tick = h.ticks, args = table.pack(...) })
			return original(self, ...)
		end
		local ok, visitId = (h.npc :: any):_arrive(A, PLOT_1, 8, nil)
		expect.truthy(ok)
		local enteredTick = nil
		for _ = 1, 100 do
			h.ticks += 1
			h.npc:tick()
			if stateOf(h, visitId) == "Browsing" then
				enteredTick = h.ticks
				expect.truthy(state.reservations.douglas_1 ~= nil)
				expect.equal(state.reservations.douglas_1.customerId, visitId)
				break
			end
		end
		expect.truthy(enteredTick ~= nil)
		runUntil(h, visitId, "WaitingAtCar", 200)
		expect.equal(#calls, 1)
		expect.equal(calls[1].tick, enteredTick)
		local args = calls[1].args
		expect.equal(args[1], A)
		expect.equal(args[2], visitId)
		expect.equal(args[3], 8)
		expect.equal(args[4], nil)
	end)

	t.test("seeded picks and prices match direct decisions", function()
		-- Random is a Roblox type; the headless runner falls back to a fixed sequence seeded 2026.
		local rng = if Random ~= nil then Random.new(2026) else nil
		local fallbackIndex = 0
		local function nextRoll(): number
			if rng ~= nil then
				return rng:NextNumber()
			end
			fallbackIndex += 1
			return (2026 * 0.1 + fallbackIndex * 0.61803398875) % 1
		end
		local h = harness()
		addCompany(h, A, PLOT_1, 4)
		local h2 = harness()
		addCompany(h2, A, PLOT_1, 4)
		local seen, expected = {}, {}
		for n = 1, 12 do
			local roll = nextRoll()
			h.roll = roll
			local ok, visitId = (h.npc :: any):_arrive(A, PLOT_1, n, nil)
			expect.truthy(ok)
			local visit = runUntilAny(h, visitId, { "WalkingToTree", "Departing" }, 100)
			table.insert(seen, { visit.decision, visit.salePrice })
			h.npc:resetForTest(A)

			local refId = "ref:" .. n
			expect.truthy(h2.service:npcArrive(A, refId, n))
			local picked, result = h2.service:npcDecide(A, refId, n, roll)
			if picked then
				table.insert(expected, { "Reserved", result.salePrice })
				h2.service:npcCancel(A, refId, result.placementId)
			else
				table.insert(expected, { tostring(result), nil })
			end
			h2.service:npcDepart(A, refId)
		end
		for index = 1, 12 do
			expect.equal(seen[index][1], expected[index][1])
			expect.equal(seen[index][2], expected[index][2])
		end
	end)

	t.test("browse time leaves review and patience clocks alone", function()
		-- (a) A hired Cashier serves 3 s after the customer reaches the counter.
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 3)
		local visitId = spawn(h, A, 8)
		local visit = runUntil(h, visitId, "WaitingAtCar", 200)
		local order = state.customerOrders[tostring(visit.orderNumber)]
		expect.truthy(order ~= nil)
		expect.truthy(order.queueSeconds <= Npc.CashierCheckoutSeconds + 1)

		-- (b) Without a Cashier the walk-out comes exactly at queuedAt + queuePatience.
		local h2 = harness()
		local state2 = addCompany(h2, A, PLOT_1, 3)
		state2.staff.Cashier = 0
		local second = spawn(h2, A, 8)
		runUntil(h2, second, "Queued", 200)
		local record = internal(h2, second)
		local deadline = record.queuedAt + record.queuePatience
		local walkedOutAt = nil
		for _ = 1, 1000 do
			h2.ticks += 1
			h2.npc:tick()
			if stateOf(h2, second) == "WalkingOut" then
				walkedOutAt = h2.ticks / 5
				break
			end
		end
		expect.truthy(walkedOutAt ~= nil)
		expect.truthy(walkedOutAt >= deadline - 1e-6)
		expect.truthy(walkedOutAt <= deadline + 0.2 + 1e-6)
	end)

	t.test("no pick browses then walks out", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 3)
		local visitId = spawn(h, A, 5)
		local visit = nil
		for _ = 1, 500 do
			h.ticks += 1
			h.npc:tick()
			expect.equal(next(state.reservations), nil)
			visit = visitOf(h, visitId)
			if visit == nil or visit.state == "Departing" then
				break
			end
		end
		expect.truthy(visit ~= nil and visit.state == "Departing")
		expect.equal(visit.browse.planned, 3)
		expect.equal(#visit.browse.looks, 3)
		local n = #visit.history
		expect.equal(visit.history[n - 2], "Browsing")
		expect.equal(visit.history[n - 1], "WalkingOut")
		expect.equal(visit.history[n], "Departing")
	end)

	t.test("one tree is one stop, a vanished tree none", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 1)
		local visitId = spawn(h, A, 8)
		local visit = runUntil(h, visitId, "WalkingToTree", 100)
		expect.equal(visit.browse.planned, 1)
		expect.equal(#visit.browse.looks, 1)
		expect.equal(visit.browse.looks[1].placementId, "douglas_1")

		local h2 = harness()
		local state2 = addCompany(h2, A, PLOT_1, 1)
		local second = spawn(h2, A, 8)
		runUntil(h2, second, "WalkingIn", 10)
		state2.layout.placements.douglas_1 = nil
		local gone = runUntilAny(h2, second, { "WalkingOut", "Departing" }, 30)
		expect.equal(gone.browse.planned, 0)
		local index = table.find(gone.history, "Browsing") :: number
		expect.truthy(index ~= nil)
		expect.equal(gone.history[index + 1], "WalkingOut")
	end)

	t.test("a stuck browse leg snaps and goes on", function()
		local h = harness(nil, true)
		addCompany(h, A, PLOT_1, 3)
		local visitId = spawn(h, A, 8)
		local entered = runUntil(h, visitId, "Browsing", 30)
		local snapsBefore = entered.snaps
		expect.equal(snapsBefore, 1)
		expect.equal(#entered.browse.looks, 0)
		run(h, Npc.BrowseLegTimeoutSeconds + 0.2)
		local visit = visitOf(h, visitId)
		expect.equal(visit.state, "Browsing")
		expect.truthy(#visit.browse.looks >= 1)
		expect.equal(visit.browse.looks[1].snapped, true)
		expect.equal(visit.snaps, snapsBefore + 1)
		local left = false
		for _ = 1, math.floor((Npc.BrowseMaxSeconds - Npc.BrowseLegTimeoutSeconds - 0.2) * 5) do
			h.ticks += 1
			h.npc:tick()
			if stateOf(h, visitId) ~= "Browsing" then
				left = true
				break
			end
		end
		expect.truthy(left)
	end)

	-- CM2-TRAFFIC: the world reports whether the visit car is parked yet.
	t.test("a customer walks in only once its car is parked", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 1)
		local parked = false
		function h.world:carParked(_visitId)
			return parked
		end
		local visitId = spawn(h, A, 8)
		run(h, Npc.CarArriveSeconds)
		expect.equal(stateOf(h, visitId), "Arriving")
		run(h, 10 - Npc.CarArriveSeconds)
		expect.equal(stateOf(h, visitId), "Arriving")
		parked = true
		run(h, 0.2)
		expect.equal(stateOf(h, visitId), "WalkingIn")
	end)

	t.test("the arrival cap force-parks the car", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 1)
		local forced = 0
		function h.world:carParked(_visitId)
			return false
		end
		function h.world:forceParkCar(_plotId, _visitId)
			forced += 1
		end
		local visitId = spawn(h, A, 8)
		run(h, Npc.CarArriveCapSeconds - 0.2)
		expect.equal(stateOf(h, visitId), "Arriving")
		run(h, 0.2)
		expect.equal(stateOf(h, visitId), "WalkingIn")
		run(h, 1)
		expect.equal(forced, 1)
	end)

	-- CM2-BUS -----------------------------------------------------------------------------------
	local TrafficPath = require(Shared:WaitForChild("TrafficPath"))
	local Bus = GameConfig.Traffic.Bus

	local function busStopNamed(id: string): any
		for _, stop in TrafficPath.busStops() do
			if stop.id == id then
				return stop
			end
		end
		error("no bus stop " .. id)
	end

	-- A harness whose world knows plot facings (PLOT_1 -1, PLOT_2 1) and maps a world point to the lot.
	local function busHarness()
		local h = harness()
		function h.world:plotFacing(plotId)
			return if plotId == PLOT_1 then -1 else 1
		end
		function h.world:toLot(_plotId, x, z)
			return { x = x - 110, z = 75 - z }
		end
		function h.world:setPassenger(visitId)
			table.insert(self.calls, { name = "setPassenger", args = { visitId } })
		end
		return h
	end

	local function busCompany(h, companyId: string, plotId: string, trees: number)
		local state = addCompany(h, companyId, plotId, trees)
		state.tutorial.step = "Done"
		return state
	end

	-- Counts calls of a company service method (and records the company IDs).
	local function countCalls(h, method: string): { count: number, companies: { string } }
		local counter = { count = 0, companies = {} }
		local original = (h.service :: any)[method];
		(h.service :: any)[method] = function(service, companyId, ...)
			counter.count += 1
			table.insert(counter.companies, companyId)
			return original(service, companyId, ...)
		end
		return counter
	end

	local function countCallsNamed(h, name: string, visitId: string?): number
		local count = 0
		for _, call in ipairs(h.world.calls) do
			if call.name == name and (visitId == nil or table.find(call.args, visitId) ~= nil) then
				count += 1
			end
		end
		return count
	end

	-- One passenger of `companyId` off the bus at stop E, walked to `wanted`.
	local function passengerTo(h, companyId: string, wanted: string, maxSeconds: number): (string, any)
		h.npc:setArrivalOverrideForTest(companyId, 8)
		h.npc:busForceForTest(companyId)
		local result = h.npc:busStop(busStopNamed("E"))
		expect.equal(result.alighted, 1)
		local visitId = h.npc:snapshot().visits[1].visitId
		return visitId, runUntil(h, visitId, wanted, maxSeconds)
	end

	t.test("one due arrival in three rides the bus", function()
		local h = busHarness()
		busCompany(h, A, PLOT_1, 3)
		local arrive = countCalls(h, "npcArrive")
		h.npc:setBus(true)
		for _ = 1, Bus.ShareEvery do
			h.npc:arrivalPass(false)
		end
		expect.equal(arrive.count, Bus.ShareEvery - 1)
		expect.equal(h.npc:busStats().pending, 1)
		expect.equal(h.npc:busStats().active, true)
	end)

	t.test("a bus stop lets passengers off on its side only", function()
		local h = busHarness()
		busCompany(h, A, PLOT_1, 2)
		busCompany(h, B, PLOT_2, 2)
		local walker = countCalls(h, "npcWalkerArrive")
		h.npc:busForceForTest(A)
		h.npc:busForceForTest(B)
		local stop = busStopNamed("E")
		expect.equal(stop.facing, -1)
		local result = h.npc:busStop(stop)
		expect.equal(result.alighted, 1)
		expect.equal(result.boarded, 0)
		expect.equal(walker.count, 1)
		expect.equal(walker.companies[1], A)
		expect.equal(h.npc:busStats().pending, 1)
		local visit = h.npc:snapshot().visits[1]
		expect.equal(visit.passenger, "E")
		expect.equal(visit.state, "WalkingFromStop")
		local spawned = h.world.calls[callIndex(h, "spawnAvatar", visit.visitId) :: number]
		local door = h.world:toLot(PLOT_1, stop.door.x, stop.door.z)
		expect.truthy(math.abs(spawned.args[4].x - door.x) < 1e-6 and math.abs(spawned.args[4].z - door.z) < 1e-6)
		expect.equal(callIndex(h, "spawnCar"), nil)
		expect.equal(countCallsNamed(h, "setPassenger", visit.visitId), 1)
		runUntil(h, visit.visitId, "WalkingIn", Bus.WalkLegSeconds)
		expect.equal(h.service:npcClaimsForTest(A)[1], nil)
	end)

	t.test("a passenger buys without an order and rides home", function()
		local h = busHarness()
		busCompany(h, A, PLOT_1, 1)
		local depart = countCalls(h, "npcDepart")
		local visitId, visit = passengerTo(h, A, "WalkingToStop", 300)
		expect.equal(visit.sold, true)
		expect.equal(visit.carrying, true)
		expect.equal(visit.orderNumber, nil)
		expect.equal(#h.service:getCustomerOrders(A).orders, 0)
		local waiting = runUntil(h, visitId, "WaitingForBus", Bus.WalkLegSeconds)
		expect.equal(waiting.carrying, true)
		expect.equal(countCallsNamed(h, "dropTree", visitId), 0)
		local result = h.npc:busStop(busStopNamed("E"))
		expect.equal(result.boarded, 1)
		expect.equal(stateOf(h, visitId), "Boarding")
		runUntil(h, visitId, "Departing", Bus.BoardSeconds + 1)
		expect.equal(countCallsNamed(h, "dropTree", visitId), 1)
		run(h, Npc.DepartSeconds + 1)
		expect.equal(visitOf(h, visitId), nil)
		expect.equal(depart.count, 1)
		expect.equal(countCallsNamed(h, "dismissCar"), 0)
		expect.equal(h.npc:busStats().boarded, 1)
	end)

	t.test("no bus: pending comes by car, a waiter leaves", function()
		local h = busHarness()
		busCompany(h, A, PLOT_1, 2)
		local arrive = countCalls(h, "npcArrive")
		h.npc:busForceForTest(A)
		h.ticks += (Bus.PendingSeconds + 1) * 5
		h.npc:arrivalPass(false)
		expect.equal(arrive.count, 1)
		expect.equal(h.npc:busStats().returned, 1)
		expect.equal(h.npc:busStats().pending, 0)

		local w = busHarness()
		busCompany(w, A, PLOT_1, 1)
		local visitId = passengerTo(w, A, "WaitingForBus", 300)
		run(w, Bus.WaitSeconds)
		expect.equal(stateOf(w, visitId), "Departing")
		expect.equal(w.npc:busStats().stranded, 1)
	end)

	t.test("the bus off changes nothing", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 3)
		local arrive = countCalls(h, "npcArrive")
		for _ = 1, Bus.ShareEvery do
			h.npc:arrivalPass(false)
		end
		expect.equal(arrive.count, Bus.ShareEvery)
		local result = h.npc:busStop(busStopNamed("E"))
		expect.equal(result.boarded, 0)
		expect.equal(result.alighted, 0)
		expect.equal(h.npc:busStats().active, false)
	end)
	-- CM2-VIP: the VIP guest waits at the entrance for the payment.
	t.test("an unpaid VIP waits WaitSeconds, then walks out", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 3)
		local ok, visitId = h.npc:spawnVip(A, PLOT_1, false)
		expect.truthy(ok)
		local visit = runUntil(h, visitId, "VipWaiting", 60)
		expect.equal(visit.vip, "Offer")
		expect.equal(visit.history[#visit.history - 1], "Browsing")
		expect.equal(visit.decision, nil)
		expect.equal(h.world.calls[callIndex(h, "showVipPrompt", visitId) :: number].args[3], true)
		local waited = 0
		while stateOf(h, visitId) == "VipWaiting" and waited < 100 * 5 do
			h.ticks += 1
			waited += 1
			h.npc:tick()
		end
		expect.equal(stateOf(h, visitId), "WalkingOut")
		expect.truthy(math.abs(waited / 5 - GameConfig.VipGuest.WaitSeconds) <= 0.4)
		local last = nil
		for _, call in ipairs(h.world.calls) do
			if call.name == "showVipPrompt" and call.args[2] == visitId then
				last = call.args[3]
			end
		end
		expect.equal(last, false)
		expect.falsy(h.npc:payVip(visitId))

		local paidOk, paidId = h.npc:spawnVip(A, PLOT_1, false)
		expect.truthy(paidOk)
		runUntil(h, paidId, "VipWaiting", 60)
		run(h, 30)
		expect.equal(stateOf(h, paidId), "VipWaiting")
		expect.truthy(h.npc:payVip(paidId))
		expect.falsy(h.npc:payVip(paidId))
		h.ticks += 1
		h.npc:tick()
		local paid = visitOf(h, paidId)
		expect.equal(paid.state, "Browsing")
		expect.equal(paid.vip, "Paid")
		expect.equal(paid.decision, "Reserved")
		expect.equal(h.npc:vipVisit(paidId).vip, "Paid")
		expect.equal(h.npc:vipVisit("visit:none"), nil)
	end)

	-- CM2-EVENTVIP: during VIP Night a normal customer arrives in the VIP look and settles as a normal sale.
	t.test("VIP look in the window", function()
		local function eventArrival(eventVip: (() -> boolean)?)
			local h = harness(nil, nil, nil, eventVip)
			addCompany(h, A, PLOT_1, 1)
			local settled: { [string]: any } = {}
			local service: any = h.service
			local settle = service.npcSettle
			service.npcSettle = function(
				self,
				companyId,
				visitId,
				placementId,
				onSold,
				queueSeconds,
				vip,
				carrierUserId
			)
				settled[visitId] = vip
				return settle(self, companyId, visitId, placementId, onSold, queueSeconds, vip, carrierUserId)
			end
			local visitId = spawn(h, A, 8)
			local visit = runUntil(h, visitId, "WaitingAtCar", 200)
			return h, visitId, visit, settled
		end
		local h, visitId, visit, settled = eventArrival(function()
			return true
		end)
		expect.equal(h.world.vipLooks[visitId], true)
		expect.equal(visit.vip, nil)
		expect.equal(visit.eventVip, true)
		expect.equal(settled[visitId], false)
		local plain, plainId = eventArrival(nil)
		expect.equal(plain.world.vipLooks[plainId], false)
	end)

	-- CM2-VIPDISMISS: "Send away" walks the waiting unpaid VIP out at once.
	t.test("dismissVip sends the waiting VIP out", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 3)
		local ok, visitId = h.npc:spawnVip(A, PLOT_1, false)
		expect.truthy(ok)
		runUntil(h, visitId, "VipWaiting", 60)
		local cancels = countCalls(h, "npcCancel")
		expect.truthy(h.npc:dismissVip(visitId))
		expect.equal(stateOf(h, visitId), "WalkingOut")
		local last = nil
		for _, call in ipairs(h.world.calls) do
			if call.name == "showVipPrompt" and call.args[2] == visitId then
				last = call.args[3]
			end
		end
		expect.equal(last, false)
		expect.equal(cancels.count, 0)
		expect.falsy(h.npc:dismissVip(visitId))
		expect.falsy(h.npc:dismissVip("visit:none"))
		for _ = 1, 600 * 5 do
			if stateOf(h, visitId) == nil then
				break
			end
			h.ticks += 1
			h.npc:tick()
		end
		expect.equal(stateOf(h, visitId), nil)
		expect.equal(h.npc:vipVisit(visitId), nil)
		expect.equal(state.sales, 0)

		local paidOk, paidId = h.npc:spawnVip(A, PLOT_1, true)
		expect.truthy(paidOk)
		run(h, 1)
		expect.falsy(h.npc:dismissVip(paidId))
		expect.equal(h.npc:vipVisit(paidId).vip, "Paid")
	end)

	-- CM2-G9d-b Amendment 1 (A3): at HQ 1 counter 3 is not built, so the queue route from the back
	-- left does not bend round it (no corner on x = -18 between z 14 and 19); at HQ 4 it does.
	t.test("HQ 1 route ignores station 3", function()
		local function seamPoints(hqLevel: number): (number, number)
			local h = harness()
			local state = addCompany(h, A, PLOT_1, 1) -- the tree stands at (-28, -20), back left
			state.progression.hqLevel = hqLevel
			local visitId = spawn(h, A, 8)
			runUntil(h, visitId, "WalkingToQueue", 120)
			local from = #h.world.calls
			runUntil(h, visitId, "CheckingOut", 60)
			local seam, moves = 0, 0
			for index = from, #h.world.calls do
				local call = h.world.calls[index]
				if call.name == "moveTo" and call.args[1] == visitId then
					moves += 1
					local p = call.args[2]
					-- z 14 inclusive: Counter3's corner (-18, 14) is the seam's first point at HQ 4.
					if math.abs(p.x - -18) < 1e-6 and p.z >= 14 and p.z < 19 then
						seam += 1
					end
				end
			end
			return seam, moves
		end
		local seam, moves = seamPoints(1)
		expect.truthy(moves > 0)
		expect.equal(seam, 0)
		local built = seamPoints(4)
		expect.truthy(built >= 1)
	end)

	-- CM2-32/33b: the visit queues in the save's HQ frame; checkoutBusy covers the queue states.
	t.test("frame, busy", function()
		local V0 = { x = -8, z = -12, yaw = 0 }
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 1)
		state.hqPlacement = { x = V0.x, z = V0.z, yaw = V0.yaw }
		expect.falsy(h.npc:checkoutBusy(PLOT_1))
		local visitId = spawn(h, A, 8)
		runUntil(h, visitId, "Queued", 120)
		expect.truthy(h.npc:checkoutBusy(PLOT_1))
		expect.falsy(h.npc:checkoutBusy(PLOT_2))
		runUntil(h, visitId, "CheckingOut", 30)
		expect.truthy(h.npc:checkoutBusy(PLOT_1))
		local slot = NpcPath.queueSlot(1, 1, V0)
		local at = h.world:position(visitId)
		expect.truthy(at ~= nil and math.abs(at.x - slot.x) < 1e-6 and math.abs(at.z - slot.z) < 1e-6)
		local sales = state.sales
		runUntil(h, visitId, "WalkingToCar", 30)
		expect.equal(state.sales, sales + 1)
		expect.falsy(h.npc:checkoutBusy(PLOT_1))
	end)
end
