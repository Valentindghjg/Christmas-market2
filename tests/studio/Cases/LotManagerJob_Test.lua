--!strict
-- CM2-G9c: the Lot Manager's computer job, headless (docs/plans/CM2-G9c.md). Harness as
-- StaffNpcService_Test: a real CompanyStateService with a fake persistence and an integer
-- clock, a fake world that puts the avatar on each moveTo target at once, and a fake staff
-- clock in 0.25-s ticks.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Inventory = require(Shared:WaitForChild("Inventory"))
	local NpcPath = require(Shared:WaitForChild("NpcPath"))
	local Receiving = require(Shared:WaitForChild("Receiving"))
	local Staff = require(Shared:WaitForChild("Staff"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStaff = require(Services:WaitForChild("CompanyStaff"))
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local LotManagerJob = require(Services:WaitForChild("LotManagerJob"))
	local StaffNpcService = require(Services:WaitForChild("StaffNpcService"))
	local SupplierStockService = require(Services:WaitForChild("SupplierStockService"))
	local expect = t.expect

	local Job = GameConfig.LotManagerJob
	local A = "save:a"
	local PLOT_1 = "Plot_01"
	local LM = A .. "|LotManager"
	local PREFIX = Job.RequestPrefix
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

	local function fakeWorld()
		local world = { calls = {}, positions = {}, anchored = {}, states = {} }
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
		return world
	end

	-- The fake world with an HQ computer: door, desk and the ComputerSpot to face.
	local function withComputer(world)
		function world:computerStand()
			return { door = { x = -8, z = 9 }, desk = { x = -9.5, z = -6 }, face = { x = -9.5, z = -7.5 } }
		end
		return world
	end

	local function harness(world)
		local h = { ticks = 0, clock = 1000 }
		h.world = world or fakeWorld()
		h.service = CompanyStateService.new(fakePersistence(), function()
			return h.clock
		end, function()
			return 0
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
		})
		return h
	end

	local function addCompany(h)
		local state = h.service:loadCompany(A, 42)
		state.progression.parkingTier = 4
		h.plots[A] = PLOT_1
		return state
	end

	local function hire(h, role: string, count: number?)
		expect.truthy(h.service:setStaffForTest(A, role, count or 1))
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

	local function samePoint(actual, x: number, z: number)
		expect.truthy(actual ~= nil)
		assert(
			math.abs(actual.x - x) < 1e-6 and math.abs(actual.z - z) < 1e-6,
			string.format("expected (%s, %s), got (%s, %s)", x, z, actual.x, actual.z)
		)
	end

	-- Fixture: no supplier refresh; every species x Small/Medium in stock `count` (default 5).
	local function stock(state, count: number?)
		state.supplier.refreshAt = 10 ^ 9
		for _, speciesId in ipairs(GameConfig.SpeciesOrder) do
			for _, sizeId in ipairs({ "Small", "Medium" }) do
				state.supplier.stock[Inventory.key(speciesId, sizeId)] = count or 5
			end
		end
	end

	local function freshState(hired: number)
		local state = BusinessState.new("save:cart", 7)
		state.staff.LotManager = hired
		state.cash = 100000
		stock(state)
		return state
	end

	local function pendingCount(state): number
		local count = 0
		for _ in pairs(state.pendingOrders) do
			count += 1
		end
		return count
	end

	-- Distinct Lot Manager request IDs among the open orders.
	local function lotManagerRequests(state): { string }
		local seen, list = {}, {}
		for _, order in pairs(state.pendingOrders) do
			local requestId = order.requestId
			if type(requestId) == "string" and string.sub(requestId, 1, #PREFIX) == PREFIX and not seen[requestId] then
				seen[requestId] = true
				table.insert(list, requestId)
			end
		end
		return list
	end

	local function lotManagerRow(h, state)
		local session = (h.service :: any)._sessions[A]
		for _, row in ipairs(CompanyStaff.summary(session, state).roles) do
			if row.id == "LotManager" then
				return row
			end
		end
		return nil
	end

	local function sameLines(actual, wanted)
		expect.truthy(actual ~= nil)
		expect.equal(#actual, #wanted)
		for index, line in ipairs(wanted) do
			expect.equal(actual[index].speciesId, line.speciesId)
			expect.equal(actual[index].sizeId, line.sizeId)
			expect.equal(actual[index].quantity, line.quantity)
		end
	end

	t.test("lot manager job config is sane", function()
		expect.truthy(table.find(GameConfig.Staff.WorkingRoles, "LotManager") ~= nil)
		local post = Job.FallbackPost
		for _, box in ipairs(NpcPath.obstacles()) do
			local inside = post.x >= box.minX and post.x <= box.maxX and post.z >= box.minZ and post.z <= box.maxZ
			expect.falsy(inside)
		end
		expect.truthy(Job.OrderIntervalSeconds > 0)
		expect.truthy(Job.ReorderBelowTrees > 0)
		expect.truthy(Job.ReorderBelowTrees <= GameConfig.Receiving.BayCapacity)
	end)

	t.test("the cart rule names why it does not order", function()
		local _, code = LotManagerJob.cart(freshState(0))
		expect.equal(code, "NotHired")

		local hired = freshState(1)
		local lines, none = LotManagerJob.cart(hired)
		expect.equal(none, nil)
		sameLines(lines, SupplierStockService.recommend(hired).lines)

		local stocked = freshState(1)
		stocked.bays[1] = { speciesId = "DouglasFir", counts = { Medium = 6 } }
		_, code = LotManagerJob.cart(stocked)
		expect.equal(code, "Stocked")

		local full = freshState(1)
		for index = 1, Receiving.BayCount do
			full.bays[index] = { speciesId = GameConfig.SpeciesOrder[index], counts = { Medium = 1 } }
		end
		_, code = LotManagerJob.cart(full)
		expect.equal(code, "NoFreeBay")

		local broke = freshState(1)
		broke.cash = 0
		_, code = LotManagerJob.cart(broke)
		expect.equal(code, "InsufficientFunds")

		local empty = freshState(1)
		stock(empty, 0)
		_, code = LotManagerJob.cart(empty)
		expect.equal(code, "OutOfStock")

		local busy = freshState(1)
		for index = 1, GameConfig.MaxOpenOrders do
			busy.pendingOrders["order:busy" .. index] = {
				orderId = "order:busy" .. index,
				requestId = "busy" .. index,
				speciesId = "DouglasFir",
				sizeId = "Medium",
				quantity = 0,
				createdAt = 0,
				dueAt = 10 ^ 9,
				status = "Pending",
			}
		end
		_, code = LotManagerJob.cart(busy)
		expect.equal(code, "TooManyOpenOrders")
	end)

	t.test("staffOrderTrees debits once per order", function()
		local h = harness()
		local state = addCompany(h)
		hire(h, "LotManager")
		stock(state)
		state.cash = 100000
		local spentBefore = state.spent
		local expected = SupplierStockService.recommend(state)
		local ok, result = h.service:staffOrderTrees(A)
		expect.truthy(ok)
		expect.equal(string.sub(result.orderId, 1, #("order:" .. PREFIX)), "order:" .. PREFIX)
		expect.equal(result.cost, expected.cost)
		expect.equal(state.cash, 100000 - expected.cost)
		expect.equal(state.spent, spentBefore + expected.cost)
		expect.equal(state.history[#state.history].kind, "OrderPlaced")
		local requests = lotManagerRequests(state)
		expect.equal(#requests, 1)
		for _, order in pairs(state.pendingOrders) do
			expect.equal(string.sub(order.requestId, 1, #PREFIX), PREFIX)
		end
		local cash, revision, pending = state.cash, state.revision, pendingCount(state)
		local again, code = h.service:staffOrderTrees(A)
		expect.falsy(again)
		expect.equal(code, "Stocked")
		expect.equal(state.cash, cash)
		expect.equal(state.revision, revision)
		expect.equal(pendingCount(state), pending)
		local replayed, replayCode = BusinessState.placeCart(state, requests[1], expected.lines, h.clock, 0)
		expect.falsy(replayed)
		expect.equal(replayCode, "DuplicateOrder")
		expect.equal(state.cash, cash)
	end)

	t.test("staffOrderTrees stops when cash, storage or bays are short", function()
		local h = harness()
		local state = addCompany(h)
		hire(h, "LotManager")
		stock(state)
		local function refused(wanted: string, companyId: string?)
			local cash, revision = state.cash, state.revision
			local ok, code = h.service:staffOrderTrees(companyId or A)
			expect.falsy(ok)
			expect.equal(code, wanted)
			expect.equal(pendingCount(state), 0)
			expect.equal(state.cash, cash)
			expect.equal(state.revision, revision)
		end
		state.cash = 0
		refused("InsufficientFunds")
		state.cash = 100000
		for index = 1, Receiving.BayCount do
			state.bays[index] = { speciesId = GameConfig.SpeciesOrder[index], counts = { Medium = 1 } }
		end
		refused("NoFreeBay")
		state.bays[1] = { speciesId = "DouglasFir", counts = { Medium = 6 } }
		refused("Stocked")
		state.bays = Receiving.newBays()
		hire(h, "LotManager", 0)
		refused("NotHired")
		hire(h, "LotManager")
		refused("CompanyUnavailable", "save:unknown")
	end)

	t.test("its orders stay inside the player's limits", function()
		local h = harness()
		local state = addCompany(h)
		hire(h, "LotManager")
		stock(state, 99)
		state.cash = 10 ^ 7
		local freeBays = Receiving.BayCount - Receiving.usedCount(state)
		local ok, result = h.service:staffOrderTrees(A)
		expect.truthy(ok)
		expect.truthy(result.quantity <= GameConfig.Receiving.BayCapacity)
		expect.truthy(result.quantity <= GameConfig.MaxOrderQuantity)
		local bays = {}
		local bayCount = 0
		for _, order in pairs(state.pendingOrders) do
			expect.truthy(order.quantity <= 99)
			if not bays[order.bay] then
				bays[order.bay] = true
				bayCount += 1
			end
		end
		expect.truthy(bayCount <= freeBays)
		expect.truthy(BusinessState.storageUsed(state) <= BusinessState.storageCapacity(state))
		expect.truthy(BusinessState.openOrderCount(state) <= GameConfig.MaxOpenOrders)
	end)

	t.test("the lot manager walks into the HQ and orders", function()
		local h = harness(withComputer(fakeWorld()))
		local state = addCompany(h)
		hire(h, "LotManager")
		stock(state)
		state.cash = 100000
		expect.equal((lotManagerRow(h, state) :: any).status, "Arriving")
		runUntil(h, LM, "AtComputer", 60)
		samePoint(h.world.positions[LM], -9.5, -6)
		local faced = lastCall(h, "face", LM) :: any
		samePoint(faced.args[2], -9.5, -7.5)
		expect.equal(h.world.anchored[LM], true)
		expect.equal((lotManagerRow(h, state) :: any).status, "Working")
		run(h, 3)
		expect.equal(#lotManagerRequests(state), 1)
		expect.equal((entryOf(h, LM) :: any).lastOrder, "Ok")
		run(h, Job.OrderIntervalSeconds)
		expect.equal(#lotManagerRequests(state), 1)
		expect.equal((entryOf(h, LM) :: any).lastOrder, "Stocked")
	end)

	t.test("a tired lot manager leaves the HQ to rest and returns", function()
		local h = harness(withComputer(fakeWorld()))
		local state = addCompany(h)
		hire(h, "LotManager")
		stock(state)
		state.cash = 100000
		runUntil(h, LM, "AtComputer", 60)
		expect.truthy(h.staff:setEnergyForTest(A, "LotManager", 10))
		runUntil(h, LM, "LeavingHQ", 1)
		runUntil(h, LM, "Resting", 60)
		local seat = Staff.restPoint(state.breakArea, "LotManager")
		samePoint(h.world.positions[LM], seat.x, seat.z)
		expect.truthy(h.staff:setEnergyForTest(A, "LotManager", 100))
		runUntil(h, LM, "AtComputer", 60)
		samePoint(h.world.positions[LM], -9.5, -6)
	end)

	t.test("without an HQ computer it works at the fallback post", function()
		local world = fakeWorld()
		function world:computerStand()
			return nil
		end
		local h = harness(world)
		local state = addCompany(h)
		hire(h, "LotManager")
		stock(state)
		state.cash = 100000
		runUntil(h, LM, "AtComputer", 60)
		samePoint(h.world.positions[LM], Job.FallbackPost.x, Job.FallbackPost.z)
		run(h, 3)
		expect.equal((entryOf(h, LM) :: any).lastOrder, "Ok")
		expect.equal(#lotManagerRequests(state), 1)
	end)
end
