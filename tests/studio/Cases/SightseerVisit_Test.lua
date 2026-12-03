--!strict
-- CM2-35c: the sightseer visit of CustomerNpcService (R4, R5) and its arrival credit (R3), headless.
-- The harness is copied from CocoaVisit_Test: the fake world records every call and its moveTo puts
-- the avatar on the target at once; ticks run in 0.2-s steps of a fake clock. Fake companies drive
-- the credit and boost tests.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local DecorAppeal = require(Shared:WaitForChild("DecorAppeal"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local NpcPath = require(Shared:WaitForChild("NpcPath"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local CustomerNpcService = require(Services:WaitForChild("CustomerNpcService"))
	local expect = t.expect

	local A = "save:a"
	local PLOT_1 = "Plot_01"
	local FACING = 1
	local ARCH = "MarketLightArch"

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

	local function fakeWorld()
		local world = { calls = {}, positions = {} }
		local function log(name: string, ...)
			table.insert(world.calls, { name = name, args = { ... } })
		end
		local function copy(p)
			return { x = p.x, z = p.z }
		end
		function world:spawnCar(plotId, visitId, space, seq)
			log("spawnCar", plotId, visitId, space, seq)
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
		function world:spawnAvatar(plotId, visitId, seq, door)
			log("spawnAvatar", plotId, visitId, seq, copy(door))
			self.positions[visitId] = copy(door)
			return true
		end
		function world:moveTo(visitId, p)
			log("moveTo", visitId, copy(p))
			if self.positions[visitId] then
				self.positions[visitId] = copy(p)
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
		-- CM2-COCOA1
		function world:plotFacing(plotId)
			log("plotFacing", plotId)
			return FACING
		end
		function world:holdCup(visitId)
			log("holdCup", visitId, self.positions[visitId] and copy(self.positions[visitId]))
		end
		function world:dropCup(visitId)
			log("dropCup", visitId)
		end
		return world
	end

	local function harness()
		local h = { ticks = 0, clock = 1000 }
		h.world = fakeWorld()
		h.service = CompanyStateService.new(fakePersistence(), function()
			return h.clock
		end, function()
			return h.roll or 0
		end)
		h.plots = {}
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
			arrivalRate = function()
				return h.rate or 1
			end,
		})
		h.service:setCustomerOrdersChangedHandler(function(companyId, summary)
			h.npc:onOrdersChanged(companyId, summary)
		end)
		return h
	end

	-- A company with `arches` LightArches at z -30 (x 0, 20, ...) and no trees.
	local function addCompany(h, companyId: string, plotId: string, arches: number)
		local state = h.service:loadCompany(companyId, 42)
		state.progression.parkingTier = 4
		for index = 1, arches do
			table.insert(
				state.decorPlacements,
				{ id = "decor:arch" .. index, itemId = ARCH, x = 20 * (index - 1), z = -30, yaw = 0 }
			)
		end
		h.plots[companyId] = plotId
		return state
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

	-- Ticks until the visit is gone; returns the last snapshot of it.
	local function runToEnd(h, visitId: string, maxSeconds: number)
		local last = visitOf(h, visitId)
		for _ = 1, math.floor(maxSeconds * 5) do
			local visit = visitOf(h, visitId)
			if visit == nil then
				break
			end
			last = visit
			h.ticks += 1
			h.npc:tick()
		end
		expect.equal(visitOf(h, visitId), nil)
		return last
	end

	-- Counts calls of the named company methods on the service instance.
	local function countCalls(h, names: { string }): { [string]: number }
		local counts: { [string]: number } = {}
		for _, name in ipairs(names) do
			counts[name] = 0
			local original = h.service[name]
			h.service[name] = function(...)
				counts[name] += 1
				return original(...)
			end
		end
		return counts
	end

	local function tipCount(state): number
		local count = 0
		for _, entry in ipairs(state.history) do
			if entry.kind == "DecorTip" then
				count += 1
			end
		end
		return count
	end

	local function spawnSightseer(h, companyId: string): string
		local ok, visitId = h.npc:spawnSightseerForTest(companyId)
		expect.truthy(ok)
		return visitId
	end

	t.test("flow", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 1)
		h.service:setDecorTipRollForTest(0)
		local calls = countCalls(h, { "npcDecide" })
		local cash = state.cash
		local sales, visits, walkedOut = state.sales, state.customerVisits, state.walkedOutCustomers
		local visitId = spawnSightseer(h, A)
		local viewing = runUntil(h, visitId, "ViewingDecor", 60)
		expect.equal(viewing.sightseer, true)
		expect.equal(viewing.customerNumber, 0)
		local stand = DecorAppeal.stops(state.decorPlacements, FACING, 0)[1].stand
		local position = h.world:position(visitId)
		expect.truthy(NpcPath.distance(position, stand) <= GameConfig.Customers.Npc.ArriveRadius)
		local last = runToEnd(h, visitId, 200)
		local history = table.concat(last.history, ">")
		expect.truthy(
			string.find(
				history,
				"Arriving>WalkingIn>Browsing>WalkingToDecor>ViewingDecor>WalkingOut>Departing",
				1,
				true
			) ~= nil
		)
		expect.equal(calls.npcDecide, 0)
		expect.equal(state.sales, sales)
		expect.equal(state.customerVisits, visits)
		expect.equal(state.walkedOutCustomers, walkedOut)
		expect.equal(last.decorLooks, 1)
		expect.equal(last.decorTip, DecorAppeal.tipFor(16))
		expect.equal(state.cash, cash + DecorAppeal.tipFor(16))
		expect.equal(tipCount(state), 1)
	end)

	t.test("two items", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 2)
		h.service:setDecorTipRollForTest(0)
		local visitId = spawnSightseer(h, A)
		local last = runToEnd(h, visitId, 200)
		expect.equal(#last.decorStops, 2)
		expect.equal(last.decorLooks, 2)
		expect.equal(tipCount(state), 1)
		expect.equal(DecorAppeal.view(state).visitsToday, 2)
		local history = table.concat(last.history, ">")
		expect.truthy(
			string.find(history, "WalkingToDecor>ViewingDecor>WalkingToDecor>ViewingDecor>WalkingOut", 1, true) ~= nil
		)
	end)

	t.test("no decor at start", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 1)
		local calls = countCalls(h, { "npcDecorLook" })
		local visitId = spawnSightseer(h, A)
		state.decorPlacements = {}
		local last = runToEnd(h, visitId, 200)
		expect.truthy(string.find(table.concat(last.history, ">"), "Browsing>WalkingOut", 1, true) ~= nil)
		expect.equal(table.find(last.history, "ViewingDecor"), nil)
		expect.equal(last.decorLooks, 0)
		expect.equal(calls.npcDecorLook, 0)
		expect.equal(tipCount(state), 0)
	end)

	-- Fake companies: shoppers are refused (`refuse`), sightseers accepted.
	local function creditHarness(rate: number, sightseerRate: number, decorBoost: number?)
		local f = { shoppers = 0, sightseers = 0, refuse = "NoStock" }
		local companies: any = {}
		function companies:liveCompanyIds()
			return { A }
		end
		function companies:npcSweep()
			return 0
		end
		function companies:npcArrive()
			if f.refuse ~= nil then
				return false, f.refuse
			end
			f.shoppers += 1
			return true, { space = 1, customerNumber = 1, lotExpansion = 0, token = 1 }
		end
		function companies:npcSightseerArrive()
			f.sightseers += 1
			return true, { space = 2, customerNumber = 0, lotExpansion = 0, token = 1 }
		end
		function companies:sightseerRate()
			return sightseerRate
		end
		function companies:cocoaArrivalBoost()
			return 0.1
		end
		if decorBoost ~= nil then
			function companies:decorArrivalBoost()
				return decorBoost
			end
		end
		f.npc = CustomerNpcService.new({
			companies = companies,
			plotOf = function()
				return PLOT_1
			end,
			world = fakeWorld(),
			now = function()
				return 0
			end,
			arrivalRate = function()
				return rate
			end,
		}, { maxPerPlot = 1000, maxPerServer = 1000 })
		return f
	end

	t.test("credit", function()
		local f = creditHarness(1, 0.5)
		for _ = 1, 4 do
			f.npc:arrivalPass(false)
		end
		expect.equal(f.sightseers, 2)
		expect.equal(f.shoppers, 0)

		local none = creditHarness(1, 0)
		for _ = 1, 4 do
			none.npc:arrivalPass(false)
		end
		expect.equal(none.sightseers, 0)

		local paused = creditHarness(1, 1)
		for _ = 1, 4 do
			expect.equal(paused.npc:arrivalPass(true), 0)
		end
		expect.equal(paused.sightseers, 0)

		local held = creditHarness(1, 1)
		held.refuse = "NoParking"
		for _ = 1, 4 do
			held.npc:arrivalPass(false)
		end
		expect.equal(held.sightseers, 0)
		expect.truthy(held.npc:heldSince(A) ~= nil)
	end)

	t.test("boosts add", function()
		local function shoppers(decorBoost: number?): number
			local f = creditHarness(1, 0, decorBoost)
			f.refuse = nil
			local total = 0
			for _ = 1, 100 do
				total += f.npc:arrivalPass(false)
			end
			return total
		end
		expect.equal(shoppers(0.15), 125)
		expect.equal(shoppers(nil), 110)
	end)

	t.test("hard remove", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 2)
		h.service:setDecorTipRollForTest(0)
		local visitId = spawnSightseer(h, A)
		runUntil(h, visitId, "ViewingDecor", 60)
		local calls = countCalls(h, { "npcDecorLook", "npcDecorStops", "npcDecide", "npcSightseerArrive" })
		h.service._sessions[A].token += 1
		for _ = 1, 100 do
			h.ticks += 1
			h.npc:tick()
		end
		expect.equal(visitOf(h, visitId), nil)
		expect.equal(calls.npcDecorLook, 0)
		expect.equal(calls.npcDecorStops, 0)
		expect.equal(calls.npcDecide, 0)
		expect.equal(calls.npcSightseerArrive, 0)
	end)
end
