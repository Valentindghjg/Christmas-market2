--!strict
-- CM2-35c: the server-trusted sightseer credits npcSightseerArrive / npcDecorStops / npcDecorLook
-- (one tip roll per visit, a flat tip from GameConfig, at most MaxTipsPerMinute per company per
-- 60 s), the decor arrival boost and the sightseer rate. Harness copied from CompanyCocoa_Test.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local DecorAppeal = require(Shared:WaitForChild("DecorAppeal"))
	local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local Service = require(Services:WaitForChild("CompanyStateService"))
	local expect = t.expect

	local COMPANY = "personal:42"
	local ARCH = "MarketLightArch"
	local TIP_12 = DecorAppeal.tipFor(12)

	local function fakePersistence()
		return {
			load = function(_, companyId, ownerUserId)
				return BusinessState.new(companyId, ownerUserId), nil
			end,
			save = function()
				return true, nil
			end,
			release = function()
				return true, nil
			end,
		}
	end

	local function setup()
		local h = { clock = 1000 }
		local service = Service.new(fakePersistence(), function()
			return h.clock
		end, function()
			return 0.5
		end, function() end)
		local state = service:loadCompany(COMPANY, 42)
		state.progression.parkingTier = 4
		return service, state, h
	end

	-- One LightArch (12 %) at (0, -30), yaw 0.
	local function placeArch(state, id: string?, x: number?)
		table.insert(state.decorPlacements, { id = id or "decor:arch", itemId = ARCH, x = x or 0, z = -30, yaw = 0 })
	end

	local function tips(state): number
		local count = 0
		for _, entry in ipairs(state.history) do
			if entry.kind == "DecorTip" then
				count += 1
			end
		end
		return count
	end

	-- A sightseer that arrived and planned its stops; returns the stops.
	local function arriveAndPlan(service, visitId: string)
		local ok, info = service:npcSightseerArrive(COMPANY, visitId)
		expect.truthy(ok)
		expect.equal(info.customerNumber, 0)
		local planned, stops = service:npcDecorStops(COMPANY, visitId, 1, 0)
		expect.truthy(planned)
		return stops
	end

	t.test("sightseer arrival", function()
		local service, state = setup()
		local ok, code = service:npcSightseerArrive(COMPANY, "visit:1")
		expect.falsy(ok)
		expect.equal(code, "NoDecor")
		placeArch(state)
		local sequence = service._customerSequence
		local revision = state.revision
		local arrived, info = service:npcSightseerArrive(COMPANY, "visit:1")
		expect.truthy(arrived)
		expect.equal(info.customerNumber, 0)
		expect.equal(type(info.space), "number")
		expect.equal(service._sessions[COMPANY].npcClaims[info.space], "visit:1")
		expect.equal(service._customerSequence, sequence)
		expect.equal(state.revision, revision)
		expect.equal(DecorAppeal.view(state).sightseersToday, 1)
		expect.equal(state.customerVisits, 0)
		expect.truthy(service:isDirty(COMPANY))
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("tip once", function()
		local service, state = setup()
		placeArch(state)
		placeArch(state, "decor:arch2", 20)
		service:setDecorTipRollForTest(0)
		local stops = arriveAndPlan(service, "visit:1")
		expect.equal(#stops, 2)
		local cash, revenue, revision = state.cash, state.revenue, state.revision
		local ok, result = service:npcDecorLook(COMPANY, "visit:1", stops[1].placementId)
		expect.truthy(ok)
		local tip = DecorAppeal.tipFor(DecorAppeal.percent(state))
		expect.equal(result.tip, tip)
		expect.equal(result.cash, cash + tip)
		expect.equal(state.cash, cash + tip)
		expect.equal(state.revenue, revenue + tip)
		expect.equal(state.revision, revision + 1)
		expect.equal(state.history[#state.history].kind, "DecorTip")
		expect.equal(state.history[#state.history].amount, tip)
		local view = DecorAppeal.view(state)
		expect.equal(view.tipsToday, tip)
		expect.equal(view.tipsTotal, tip)
		expect.equal(view.visitsToday, 1)
		local replay, code = service:npcDecorLook(COMPANY, "visit:1", stops[1].placementId)
		expect.falsy(replay)
		expect.equal(code, "AlreadyLooked")
		local second, secondResult = service:npcDecorLook(COMPANY, "visit:1", stops[2].placementId)
		expect.truthy(second)
		expect.equal(secondResult.tip, 0)
		expect.equal(state.cash, cash + tip)
		expect.equal(tips(state), 1)
		expect.equal(DecorAppeal.view(state).visitsToday, 2)
		expect.equal(state.sales, 0)
	end)

	t.test("refusals", function()
		local service, state = setup()
		placeArch(state)
		service:setDecorTipRollForTest(0)
		local stops = arriveAndPlan(service, "visit:1")
		local cash = state.cash
		expect.equal(select(2, service:npcDecorLook(COMPANY, "visit:1", "decor:other")), "NotPlanned")
		service._sessions[COMPANY].npcClaims[3] = "visit:shopper"
		expect.equal(select(2, service:npcDecorLook(COMPANY, "visit:shopper", stops[1].placementId)), "NotSightseer")
		expect.equal(select(2, service:npcDecorStops(COMPANY, "visit:shopper", 1, 0)), "NotSightseer")
		expect.equal(select(2, service:npcDecorStops(COMPANY, "visit:1", 0, 0)), "BadFacing")
		service:npcDepart(COMPANY, "visit:1")
		expect.equal(select(2, service:npcDecorLook(COMPANY, "visit:1", stops[1].placementId)), "NoClaim")
		expect.equal(select(2, service:npcDecorStops(COMPANY, "visit:1", 1, 0)), "NoClaim")
		expect.equal(state.cash, cash)
		expect.equal(tips(state), 0)
	end)

	t.test("per-minute cap", function()
		local service, state, h = setup()
		placeArch(state)
		service:setDecorTipRollForTest(0)
		local cash = state.cash
		local paid = 0
		for index = 1, 7 do
			local visitId = "visit:" .. index
			local stops = arriveAndPlan(service, visitId)
			local ok, result = service:npcDecorLook(COMPANY, visitId, stops[1].placementId)
			expect.truthy(ok)
			if result.tip > 0 then
				paid += 1
			end
			service:npcDepart(COMPANY, visitId)
		end
		expect.equal(paid, GameConfig.DecorAppeal.MaxTipsPerMinute)
		expect.equal(state.cash, cash + 6 * TIP_12)
		h.clock += 61
		local stops = arriveAndPlan(service, "visit:8")
		local ok, result = service:npcDecorLook(COMPANY, "visit:8", stops[1].placementId)
		expect.truthy(ok)
		expect.equal(result.tip, TIP_12)
		expect.equal(tips(state), 7)
	end)

	t.test("moved, gone", function()
		local service, state = setup()
		placeArch(state)
		service:setDecorTipRollForTest(0)
		local moved = DecorPlacement.move(state, { placementId = "decor:arch", x = 10, z = -22, yaw = 0 })
		expect.truthy(moved)
		local stops = arriveAndPlan(service, "visit:1")
		expect.equal(stops[1].stand.x, 10)
		expect.equal(stops[1].stand.z, -15)
		expect.truthy(DecorPlacement.pickUp(state, "decor:arch"))
		local cash = state.cash
		local ok, code = service:npcDecorLook(COMPANY, "visit:1", "decor:arch")
		expect.falsy(ok)
		expect.equal(code, "DecorGone")
		expect.equal(DecorAppeal.view(state).visitsToday, 0)
		expect.equal(state.cash, cash)
	end)

	t.test("unloaded", function()
		local service, state = setup()
		placeArch(state)
		service:setDecorTipRollForTest(0)
		local stops = arriveAndPlan(service, "visit:1")
		local cash = state.cash
		service._sessions[COMPANY].unloading = true
		expect.equal(select(2, service:npcSightseerArrive(COMPANY, "visit:2")), "CompanyUnavailable")
		expect.equal(select(2, service:npcDecorLook(COMPANY, "visit:1", stops[1].placementId)), "CompanyUnavailable")
		expect.equal(service:decorArrivalBoost(COMPANY), 0)
		expect.equal(service:sightseerRate(COMPANY), 0)
		expect.equal(service:decorArrivalBoost("personal:7"), 0)
		expect.equal(state.cash, cash)
	end)

	t.test("boost and rate", function()
		local service, state = setup()
		expect.equal(service:decorArrivalBoost(COMPANY), 0)
		expect.equal(service:sightseerRate(COMPANY), 0)
		for index = 1, 3 do
			placeArch(state, "decor:" .. index, -20 + 12 * index)
		end
		expect.truthy(math.abs(service:decorArrivalBoost(COMPANY) - 0.30) < 1e-9)
		expect.truthy(math.abs(service:sightseerRate(COMPANY) - 0.0925) < 1e-9)
	end)

	t.test("tip hook", function()
		local service, state = setup()
		placeArch(state)
		service:setDecorTipRollForTest(0)
		local seen = {}
		service:setDecorTipHandler(function(companyId: string, amount: number)
			table.insert(seen, { companyId, amount })
		end)
		local stops = arriveAndPlan(service, "visit:1")
		expect.truthy(service:npcDecorLook(COMPANY, "visit:1", stops[1].placementId))
		expect.equal(#seen, 1)
		expect.equal(seen[1][1], COMPANY)
		expect.equal(seen[1][2], TIP_12)
		service:setDecorTipHandler(function()
			error("hook broke")
		end)
		local cash = state.cash
		local more = arriveAndPlan(service, "visit:2")
		local ok, result = service:npcDecorLook(COMPANY, "visit:2", more[1].placementId)
		expect.truthy(ok)
		expect.equal(result.tip, TIP_12)
		expect.equal(state.cash, cash + TIP_12)
		expect.equal(#seen, 1)
	end)
end
