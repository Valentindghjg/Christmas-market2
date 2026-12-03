--!strict
-- CM2-COCOA1: the cocoa detour of a walking customer (R4, R5) and the arrival boost (R6),
-- headless. The harness is copied from CustomerNpcService_Test: the fake world records every
-- call and its moveTo puts the avatar on the target at once; ticks run in 0.2-s steps of a fake
-- clock. Fake companies drive the arrival-boost tests.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local CocoaMachine = require(Shared:WaitForChild("CocoaMachine"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local NpcPath = require(Shared:WaitForChild("NpcPath"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local CustomerNpcService = require(Services:WaitForChild("CustomerNpcService"))
	local expect = t.expect

	local A = "save:a"
	local PLOT_1 = "Plot_01"
	local FACING = 1
	local CUP = GameConfig.CocoaMachine.CupPrice
	local MACHINE = { id = "decor:cocoa", itemId = "CocoaMachine", x = -30, z = 0, yaw = 0 }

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

	local function addCompany(h, companyId: string, plotId: string, trees: number)
		local state = h.service:loadCompany(companyId, 42)
		state.progression.parkingTier = 4
		state.staff.Cashier = 1
		for index = 1, trees do
			state.layout.placements["douglas_" .. index] = {
				speciesId = "DouglasFir",
				sizeId = "Medium",
				transform = { x = -35 + 7 * index, y = 0, z = -20, rotation = 0 },
			}
		end
		state.cocoaMachine = true
		table.insert(state.decorPlacements, table.clone(MACHINE))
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

	local function spawn(h, companyId: string, profile: number): string
		local ok, visitId = h.npc:spawnForTest(companyId, profile)
		expect.truthy(ok)
		return visitId
	end

	local function callsOf(h, name: string): { any }
		local found = {}
		for _, call in ipairs(h.world.calls) do
			if call.name == name then
				table.insert(found, call)
			end
		end
		return found
	end

	local function cocoaCups(state): number
		local count = 0
		for _, entry in ipairs(state.history) do
			if entry.kind == "CocoaCup" then
				count += 1
			end
		end
		return count
	end

	t.test("buyer detour", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 2)
		h.service:setCocoaRollForTest(0)
		local cash = state.cash
		local visitId = spawn(h, A, 8)
		runUntil(h, visitId, "DrinkingCocoa", 60)
		local stand = CocoaMachine.spots(MACHINE, FACING)
		local held = callsOf(h, "holdCup")
		expect.equal(#held, 1)
		expect.truthy(NpcPath.distance(held[1].args[2], stand) <= GameConfig.Customers.Npc.ArriveRadius)
		expect.equal(state.cash, cash + CUP)
		expect.equal(cocoaCups(state), 1)
		expect.equal(visitOf(h, visitId).cocoaPaid, true)
		local visit = runUntil(h, visitId, "WaitingAtCar", 200)
		expect.equal(#callsOf(h, "dropCup"), 1)
		local history = table.concat(visit.history, ">")
		expect.truthy(string.find(history, "Browsing>WalkingToCocoa>DrinkingCocoa>Browsing", 1, true) ~= nil)
		expect.equal(cocoaCups(state), 1)
		expect.equal(state.sales, 1)
		expect.equal(#callsOf(h, "holdCup"), 1)
	end)

	t.test("giving up while drinking drops the cup", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 2)
		h.service:setCocoaRollForTest(0)
		local visitId = spawn(h, A, 8)
		runUntil(h, visitId, "DrinkingCocoa", 60)
		expect.truthy(h.npc:giveUpForTest(visitId))
		runUntil(h, visitId, "Departing", 60)
		local hold, drops, despawn = nil, {}, nil
		for index, call in ipairs(h.world.calls) do
			if call.args[1] == visitId then
				if call.name == "holdCup" then
					hold = index
				elseif call.name == "dropCup" then
					table.insert(drops, index)
				elseif call.name == "despawn" then
					despawn = index
				end
			end
		end
		expect.equal(#drops, 1)
		expect.truthy(hold ~= nil and despawn ~= nil)
		expect.truthy(hold < drops[1] and drops[1] < despawn)
	end)

	t.test("no buyer", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 2)
		h.service:setCocoaRollForTest(1)
		local visitId = spawn(h, A, 8)
		local visit = runUntil(h, visitId, "WaitingAtCar", 200)
		for _, name in ipairs(visit.history) do
			expect.truthy(name ~= "WalkingToCocoa" and name ~= "DrinkingCocoa")
		end
		expect.equal(#callsOf(h, "holdCup"), 0)
		expect.equal(cocoaCups(state), 0)
		expect.equal(state.sales, 1)
	end)

	t.test("removed mid-walk", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 2)
		h.service:setCocoaRollForTest(0)
		local visitId = spawn(h, A, 8)
		runUntil(h, visitId, "WalkingToCocoa", 60)
		state.decorPlacements = {}
		local cash = state.cash
		local visit = runUntil(h, visitId, "WaitingAtCar", 200)
		expect.equal(#callsOf(h, "holdCup"), 0)
		expect.equal(cocoaCups(state), 0)
		expect.equal(visit.cocoaPaid, false)
		expect.truthy(table.find(visit.history, "WalkingToTree") ~= nil)
		expect.equal(state.sales, 1)
		expect.truthy(state.cash >= cash)
	end)

	-- Fake companies for the arrival boost: every arrival is accepted unless `refuse` is set.
	local function boostHarness(rate: number, boost: number, maxPerPlot: number?)
		local f = { arrivals = 0, boost = boost, refuse = nil :: string? }
		local companies = {}
		function companies:liveCompanyIds()
			return { A }
		end
		function companies:npcSweep()
			return 0
		end
		function companies:npcArrive(_companyId, _visitId)
			f.arrivals += 1
			if f.refuse ~= nil then
				return false, f.refuse
			end
			return true, { space = 1, customerNumber = 1, lotExpansion = 0, token = 1 }
		end
		function companies:cocoaArrivalBoost()
			return f.boost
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
		}, { maxPerPlot = maxPerPlot or 1000, maxPerServer = 1000 })
		return f
	end

	local function spawned(rate: number, boost: number): number
		local f = boostHarness(rate, boost)
		local total = 0
		for _ = 1, 100 do
			total += f.npc:arrivalPass(false)
		end
		return total
	end

	t.test("day boost", function()
		expect.equal(spawned(1, 0), 100)
		expect.equal(spawned(1, GameConfig.CocoaMachine.ArrivalBoost), 110)
	end)

	t.test("night boost", function()
		local base = spawned(0.5, 0)
		local boosted = spawned(0.5, GameConfig.CocoaMachine.ArrivalBoost)
		local ratio = boosted / base
		expect.truthy(ratio >= 1.08 and ratio <= 1.12)
	end)

	t.test("caps", function()
		local f = boostHarness(1, 1, 3)
		for _ = 1, 10 do
			f.npc:arrivalPass(false)
			expect.truthy(f.npc:countOnPlot(PLOT_1) <= 3)
		end
		expect.equal(f.npc:countOnPlot(PLOT_1), 3)

		local held = boostHarness(1, 1)
		held.refuse = "NoParking"
		for pass = 1, 5 do
			expect.equal(held.npc:arrivalPass(false), 0)
			expect.equal(held.arrivals, pass)
		end
		expect.truthy(held.npc:heldSince(A) ~= nil)
	end)
end
