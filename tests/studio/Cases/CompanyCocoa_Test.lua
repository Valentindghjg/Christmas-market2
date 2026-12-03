--!strict
-- CM2-COCOA1: Cocoa.Buy through CompanyStateService:handle (gate, replay, ownership, members), the
-- views, and the server-trusted NPC credits npcCocoaRoll / npcCocoaBuy (one roll and one cup per
-- visit, flat price, never multiplied) and the arrival boost.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local Service = require(Services:WaitForChild("CompanyStateService"))
	local expect = t.expect

	local COMPANY = "personal:42"
	local ID = "CocoaMachine"
	local PRICE = GameConfig.CocoaMachine.Price
	local CUP = GameConfig.CocoaMachine.CupPrice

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

	local function setup(roll: (() -> number)?)
		local service = Service.new(fakePersistence(), function()
			return 1000
		end, roll or function()
			return 0.5
		end, function() end)
		local state = service:loadCompany(COMPANY, 42)
		service:setDecorGateForTest(true)
		return service, state
	end

	local sequence = 0
	local function send(service, userId: number, action: string, payload, requestId: string?)
		sequence += 1
		return service:handle(COMPANY, userId, {
			version = 1,
			requestId = requestId or string.format("cocoa_%05d", sequence),
			action = action,
			payload = payload,
		})
	end

	local function claim(service, visitId: string, space: number?)
		service._sessions[COMPANY].npcClaims[space or 1] = visitId
	end

	-- Owned and placed at (-30, 0), yaw 0.
	local function placeMachine(state)
		state.cocoaMachine = true
		table.insert(state.decorPlacements, { id = "decor:cocoa", itemId = ID, x = -30, z = 0, yaw = 0 })
	end

	t.test("buy", function()
		local service, state = setup()
		state.cash = 3000
		local response = send(service, 42, "Cocoa.Buy", {})
		expect.truthy(response.ok)
		expect.equal(response.data.price, PRICE)
		expect.equal(response.data.cash, 3000 - PRICE)
		expect.equal(state.cash, 3000 - PRICE)
		expect.equal(state.cocoaMachine, true)
		expect.equal(state.history[#state.history].kind, "CocoaPurchase")
		expect.equal(state.history[#state.history].amount, -PRICE)
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("replay", function()
		local service, state = setup()
		state.cash = 6000
		expect.truthy(send(service, 42, "Cocoa.Buy", {}, "cocoa_replay_01").ok)
		local replay = send(service, 42, "Cocoa.Buy", {}, "cocoa_replay_01")
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(state.cash, 6000 - PRICE)
	end)

	t.test("owned", function()
		local service, state = setup()
		state.cash = 6000
		expect.truthy(send(service, 42, "Cocoa.Buy", {}).ok)
		local again = send(service, 42, "Cocoa.Buy", {})
		expect.equal(again.errorCode, "AlreadyOwned")
		expect.equal(state.cash, 6000 - PRICE)
	end)

	t.test("refusals", function()
		local service, state = setup()
		state.cash = PRICE - 1
		expect.equal(send(service, 42, "Cocoa.Buy", {}).errorCode, "InsufficientFunds")
		expect.equal(state.cocoaMachine, false)
		state.cash = 10000
		service:setDecorGateForTest(false)
		expect.equal(send(service, 42, "Cocoa.Buy", {}).errorCode, "UnknownItem")
		service:setDecorGateForTest(true)
		expect.equal(send(service, 99, "Cocoa.Buy", {}).errorCode, "Forbidden")
		expect.equal(send(service, 42, "Cocoa.Buy", { x = 1 }).errorCode, "UnexpectedField")
		expect.equal(state.cash, 10000)
		expect.equal(state.cocoaMachine, false)
	end)

	t.test("views", function()
		local service, state = setup()
		local summary = send(service, 42, "Company.GetSummary", {}).data
		expect.equal(summary.cocoa.onSale, true)
		expect.equal(summary.cocoa.price, PRICE)
		expect.equal(summary.cocoa.owned, false)
		expect.equal(summary.cocoa.placed, false)
		state.cocoaMachine = true
		summary = send(service, 42, "Company.GetSummary", {}).data
		expect.equal(summary.cocoa.owned, true)
		local found = nil
		for _, item in ipairs(summary.decorCrate.items) do
			if item.id == ID then
				found = item
			end
		end
		expect.truthy(found ~= nil)
		expect.equal(found.count, 1)
		expect.falsy(service:setDecorCrateForTest(COMPANY, ID, 1))
		expect.equal(state.decorInventory[ID], nil)
		expect.equal(service:snapshotForTest(COMPANY).cocoaMachine, true)
	end)

	t.test("seeded rate", function()
		-- Random is a Roblox type; the headless runner falls back to a fixed sequence seeded 7.
		local rng = if Random ~= nil then Random.new(7) else nil
		local fallbackIndex = 0
		local service, state = setup(function()
			if rng ~= nil then
				return rng:NextNumber()
			end
			fallbackIndex += 1
			return (7 * 0.1 + fallbackIndex * 0.61803398875) % 1
		end)
		placeMachine(state)
		local buyers = 0
		for index = 1, 2000 do
			local visitId = "visit:" .. index
			claim(service, visitId)
			local ok = service:npcCocoaRoll(COMPANY, visitId, 1)
			if ok then
				buyers += 1
			end
			service:npcDepart(COMPANY, visitId)
		end
		local rate = buyers / 2000
		expect.truthy(rate >= 0.22 and rate <= 0.28)
	end)

	t.test("once per visit", function()
		local service, state = setup()
		service:setCocoaRollForTest(0)
		local ok, code = service:npcCocoaRoll(COMPANY, "visit:1", 1)
		expect.falsy(ok)
		expect.equal(code, "NoClaim")
		claim(service, "visit:1")
		ok, code = service:npcCocoaRoll(COMPANY, "visit:1", 1)
		expect.falsy(ok)
		expect.equal(code, "NoMachine")
		placeMachine(state)
		ok, code = service:npcCocoaRoll(COMPANY, "visit:1", 1)
		expect.falsy(ok)
		expect.equal(code, "AlreadyRolled")
		claim(service, "visit:2", 2)
		expect.equal(select(2, service:npcCocoaRoll(COMPANY, "visit:2", 0)), "BadFacing")
		local rolled, spots = service:npcCocoaRoll(COMPANY, "visit:2", -1)
		expect.truthy(rolled)
		expect.equal(spots.stand.x, -30)
		expect.equal(spots.stand.z, 1.5)
		expect.equal(select(2, service:npcCocoaRoll(COMPANY, "visit:2", -1)), "AlreadyRolled")
	end)

	t.test("cup once", function()
		local service, state = setup()
		placeMachine(state)
		service:setStormSource(function()
			return 2
		end)
		local sold = {}
		service:setCocoaSoldHandler(function(companyId: string, amount: number)
			table.insert(sold, { companyId, amount })
		end)
		service:setCocoaRollForTest(0)
		claim(service, "visit:1")
		expect.truthy(service:npcCocoaRoll(COMPANY, "visit:1", 1))
		local cash, revenue, revision = state.cash, state.revenue, state.revision
		local ok, result = service:npcCocoaBuy(COMPANY, "visit:1")
		expect.truthy(ok)
		expect.equal(result.cupPrice, CUP)
		expect.equal(state.cash, cash + CUP)
		expect.equal(state.revenue, revenue + CUP)
		expect.equal(state.revision, revision + 1)
		expect.equal(state.history[#state.history].kind, "CocoaCup")
		expect.equal(#sold, 1)
		expect.equal(sold[1][2], CUP)
		local again, code = service:npcCocoaBuy(COMPANY, "visit:1")
		expect.falsy(again)
		expect.equal(code, "AlreadyPaid")
		expect.equal(state.cash, cash + CUP)
		claim(service, "visit:2", 2)
		expect.equal(select(2, service:npcCocoaBuy(COMPANY, "visit:2")), "NotBuyer")
		expect.equal(#sold, 1)
	end)

	t.test("machine removed", function()
		local service, state = setup()
		placeMachine(state)
		service:setCocoaRollForTest(0)
		claim(service, "visit:1")
		expect.truthy(service:npcCocoaRoll(COMPANY, "visit:1", 1))
		expect.truthy(send(service, 42, "Decor.PickUp", { placementId = "decor:cocoa" }).ok)
		local cash = state.cash
		local ok, code = service:npcCocoaBuy(COMPANY, "visit:1")
		expect.falsy(ok)
		expect.equal(code, "NoMachine")
		expect.equal(state.cash, cash)
		expect.equal(state.cocoaMachine, true)
	end)

	t.test("boost", function()
		local service, state = setup()
		expect.equal(service:cocoaArrivalBoost(COMPANY), 0)
		state.cocoaMachine = true
		expect.equal(service:cocoaArrivalBoost(COMPANY), 0)
		placeMachine(state)
		expect.equal(service:cocoaArrivalBoost(COMPANY), 0.10)
		expect.equal(service:cocoaArrivalBoost("personal:7"), 0)
	end)

	-- CM2-35a: a cocoa cup is revenue of the day, never a sold tree.
	t.test("cocoa cup counts as revenue, not as a sale", function()
		local service, state = setup()
		placeMachine(state)
		service:setCocoaRollForTest(0)
		claim(service, "visit:1")
		expect.truthy(service:npcCocoaRoll(COMPANY, "visit:1", 1))
		expect.truthy(service:npcCocoaBuy(COMPANY, "visit:1"))
		local today = state.salesStats.days[#state.salesStats.days]
		expect.equal(today.revenue, CUP)
		expect.equal(today.sold, 0)
		expect.equal(today.saleValue, 0)
		expect.equal(next(state.salesStats.soldBySpecies), nil)
		expect.equal(state.sales, 0)
	end)
end
