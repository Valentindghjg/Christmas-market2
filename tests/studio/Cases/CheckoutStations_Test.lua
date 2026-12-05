--!strict
-- CM2-G9d-b: checkout stations 2 and 3, headless. Each open station has its own queue; a customer
-- picks the open station with the fewest queued visits when it walks to the queue; Cashier k
-- serves only station k (a fake staff director answers cashierReady(companyId, station)); the
-- player checks out per station. Harness copied from CustomerCheckout_Test.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local NpcPath = require(Shared:WaitForChild("NpcPath"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local CustomerNpcService = require(Services:WaitForChild("CustomerNpcService"))
	local expect = t.expect

	local A = "save:a"
	local PLOT_1 = "Plot_01"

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
		function world:showCheckout(plotId, info, station)
			log("showCheckout", plotId, info, station)
		end
		function world:face(visitId, p)
			log("face", visitId, copy(p))
		end
		return world
	end

	local function harness()
		local h = { ticks = 0, clock = 1000 }
		h.world = fakeWorld()
		h.service = CompanyStateService.new(fakePersistence(), function()
			return h.clock
		end, function()
			return 0
		end)
		h.plots = {}
		-- CM2-25/26: the staff director's answer per company (true = a Cashier on duty).
		h.cashierReady = {}
		h.npc = CustomerNpcService.new({
			companies = h.service,
			plotOf = function(companyId)
				return h.plots[companyId]
			end,
			world = h.world,
			now = function()
				return h.ticks / 5
			end,
			staff = {
				-- CM2-G9d-b: keyed companyId .. "|" .. station
				cashierReady = function(_, companyId, station)
					return h.cashierReady[companyId .. "|" .. tostring(station)] == true
				end,
			},
		})
		h.service:setCustomerOrdersChangedHandler(function(companyId, summary)
			table.insert(h.world.calls, { name = "ordersChanged", args = { companyId } })
			h.npc:onOrdersChanged(companyId, summary)
		end)
		return h
	end

	local function addCompany(h, companyId: string, plotId: string, trees: number, hqLevel: number, staff)
		local state = h.service:loadCompany(companyId, 42)
		state.progression.parkingTier = 4
		state.progression.hqLevel = hqLevel
		for role, count in pairs(staff) do
			state.staff[role] = count
		end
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

	local function lastCall(h, name: string)
		for index = #h.world.calls, 1, -1 do
			local call = h.world.calls[index]
			if call.name == name then
				return call
			end
		end
		return nil
	end

	-- Runs until the visit has picked its station (it entered WalkingToQueue).
	local function stationOf(h, visitId: string): number?
		for _ = 1, 500 do
			local visit = visitOf(h, visitId)
			if visit ~= nil and visit.station ~= nil then
				return visit.station
			end
			h.ticks += 1
			h.npc:tick()
		end
		return nil
	end

	-- Two visits one after the other: the first stands at station 1's counter when the second picks.
	local function twoVisits(h): (string, string)
		local first = spawn(h, A, 8)
		runUntil(h, first, "CheckingOut", 100)
		local second = spawn(h, A, 20)
		return first, second
	end

	t.test("picks the shortest open queue", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 2, 2, { Cashier2 = 1 })
		local first, second = twoVisits(h)
		expect.equal(stationOf(h, first), 1)
		expect.equal(stationOf(h, second), 2)
		expect.equal(#h.npc:queue(PLOT_1, 1), 1)
		expect.equal(#h.npc:queue(PLOT_1, 2), 1)
		-- Without Cashier2 station 2 stays closed: both queue at station 1.
		local closed = harness()
		addCompany(closed, A, PLOT_1, 2, 2, {})
		local one, two = twoVisits(closed)
		expect.equal(stationOf(closed, one), 1)
		expect.equal(stationOf(closed, two), 1)
		expect.equal(#closed.npc:queue(PLOT_1, 1), 2)
		expect.equal(#closed.npc:queue(PLOT_1, 2), 0)
	end)

	t.test("HQ 4 opens station 3 only with Cashier3", function()
		local function open(hqLevel: number, staff): string
			local h = harness()
			addCompany(h, A, PLOT_1, 0, hqLevel, staff)
			return table.concat(h.service:npcOpenStations(A), ",")
		end
		expect.equal(open(4, { Cashier2 = 1, Cashier3 = 1 }), "1,2,3")
		expect.equal(open(4, { Cashier2 = 1 }), "1,2")
		expect.equal(open(4, {}), "1")
		expect.equal(open(3, { Cashier2 = 1, Cashier3 = 1 }), "1,2")
		expect.equal(open(1, { Cashier2 = 1, Cashier3 = 1 }), "1")
		local h = harness()
		expect.equal(table.concat(h.service:npcOpenStations("save:none"), ","), "1")
	end)

	t.test("each station serves its own queue", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 2, 2, { Cashier2 = 1 })
		h.cashierReady[A .. "|2"] = true
		local first, second = twoVisits(h)
		expect.equal(stationOf(h, second), 2)
		local sales = state.sales
		runUntil(h, second, "CheckingOut", 100)
		run(h, GameConfig.Customers.Npc.CashierCheckoutSeconds + 0.4)
		expect.truthy((visitOf(h, second) :: any).sold)
		expect.equal(stateOf(h, first), "CheckingOut")
		expect.equal(state.sales, sales + 1)
	end)

	t.test("manual checkout per station", function()
		local h = harness()
		local state = addCompany(h, A, PLOT_1, 2, 2, { Cashier2 = 1 })
		local first, second = twoVisits(h)
		runUntil(h, second, "CheckingOut", 100)
		for _, bad in ipairs({ 0, 4, 1.5 }) do
			local ok, code = h.npc:checkout(A, PLOT_1, bad)
			expect.falsy(ok)
			expect.equal(code, "NoCustomer")
		end
		local cash, sales = state.cash, state.sales
		local price = (visitOf(h, second) :: any).salePrice
		expect.truthy(h.npc:checkout(A, PLOT_1, 2))
		expect.truthy((visitOf(h, second) :: any).sold)
		expect.equal(stateOf(h, first), "CheckingOut")
		local again, code = h.npc:checkout(A, PLOT_1, 2)
		expect.falsy(again)
		expect.equal(code, "NoCustomer")
		expect.equal(state.sales, sales + 1)
		expect.equal(state.cash, cash + price)
		-- Station 1 (nil = 1) still serves its own customer once.
		local price1 = (visitOf(h, first) :: any).salePrice
		expect.truthy(h.npc:checkout(A, PLOT_1))
		expect.equal(state.sales, sales + 2)
		expect.equal(state.cash, cash + price + price1)
	end)

	t.test("prompt per station", function()
		local h = harness()
		addCompany(h, A, PLOT_1, 2, 2, { Cashier2 = 1 })
		local _, second = twoVisits(h)
		runUntil(h, second, "CheckingOut", 100)
		local shown = lastCall(h, "showCheckout") :: any
		expect.truthy(shown ~= nil)
		expect.truthy(shown.args[2] ~= nil)
		expect.equal(shown.args[3], 2)
		local faced = lastCall(h, "face") :: any
		local staff = NpcPath.staffPoint(2)
		expect.equal(faced.args[1], second)
		expect.equal(faced.args[2].x, staff.x)
		expect.equal(faced.args[2].z, staff.z)
		expect.truthy(h.npc:checkout(A, PLOT_1, 2))
		local hidden = lastCall(h, "showCheckout") :: any
		expect.equal(hidden.args[2], nil)
		expect.equal(hidden.args[3], 2)
	end)
end
