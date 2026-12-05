--!strict
-- CM2-DECO1: Decor.Buy pure checks and through CompanyStateService:handle (server prices, gate,
-- replay, exact payload, members, rate limit), the summary rows, a reload and the test override.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local DecorShop = require(Shared:WaitForChild("DecorShop"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local MarketSeason = require(Shared:WaitForChild("MarketSeason"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyDecor = require(Services:WaitForChild("CompanyDecor"))
	local Service = require(Services:WaitForChild("CompanyStateService"))
	local expect = t.expect

	local COMPANY = "personal:42"
	local GIFT = "MarketGiftPile"
	local PYRAMID = "MarketChristmasPyramid"

	local function deepCopy(value: any): any
		if type(value) ~= "table" then
			return value
		end
		local copy = {}
		for key, inner in pairs(value) do
			copy[key] = deepCopy(inner)
		end
		return copy
	end

	-- Stores detached copies, so a reload reads only what was saved.
	local function fakePersistence()
		local records = {}
		return {
			load = function(_, companyId, ownerUserId)
				local stored = records[companyId]
				if stored == nil then
					return BusinessState.new(companyId, ownerUserId), nil
				end
				return BusinessState.migrate(deepCopy(stored), companyId, ownerUserId)
			end,
			save = function(_, companyId, state)
				records[companyId] = deepCopy(state)
				return true, nil
			end,
			release = function()
				return true, nil
			end,
		}
	end

	local function setup(cash: number)
		local service = Service.new(fakePersistence(), function()
			return 1000
		end, function()
			return 0.5
		end, function() end)
		local state = service:loadCompany(COMPANY, 42)
		state.cash = cash
		return service, state
	end

	local sequence = 0
	local function buy(service, userId: number, payload, requestId: string?)
		sequence += 1
		return service:handle(COMPANY, userId, {
			version = 1,
			requestId = requestId or string.format("decor_%04d", sequence),
			action = "Decor.Buy",
			payload = payload,
		})
	end

	local function summaryItems(service)
		local response = service:handle(COMPANY, 42, {
			version = 1,
			requestId = "summary_0001",
			action = "Company.GetSummary",
			payload = {},
		})
		expect.truthy(response.ok)
		return response.data.decorShop.items
	end

	t.test("buy debits once and fills the crate", function()
		local state = BusinessState.new(COMPANY, 42)
		state.cash = 10000 -- CM2-DECORECON-a prices: GiftPile 2000, Pyramid 90000
		local spent = state.spent
		local ok, result = CompanyDecor.buy(state, GIFT, true)
		expect.truthy(ok)
		expect.equal(state.cash, 8000)
		expect.equal(state.spent, spent + 2000)
		local last = state.history[#state.history]
		expect.equal(last.kind, "DecorPurchase")
		expect.equal(last.amount, -2000)
		expect.equal(state.decorInventory[GIFT], 1)
		expect.equal(result.itemId, GIFT)
		expect.equal(result.price, 2000)
		expect.equal(result.count, 1)
		expect.equal(result.cash, 8000)
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("buy refuses without a change", function()
		local function refused(state, id: unknown, onSale: boolean, code: string)
			local cash, history = state.cash, #state.history
			local crate = deepCopy(state.decorInventory)
			local ok, result = CompanyDecor.buy(state, id, onSale)
			expect.falsy(ok)
			expect.equal(result, code)
			expect.equal(state.cash, cash)
			expect.equal(#state.history, history)
			for key, count in pairs(crate) do
				expect.equal(state.decorInventory[key], count)
			end
			expect.equal(state.decorInventory[GIFT], crate[GIFT])
		end
		local state = BusinessState.new(COMPANY, 42)
		state.cash = 1999
		refused(state, GIFT, true, "InsufficientFunds")
		state.cash = 100000
		state.decorInventory[GIFT] = GameConfig.Advent.DecorMaxCount
		refused(state, GIFT, true, "DecorFull")
		state.decorInventory[GIFT] = nil
		refused(state, GIFT, false, "UnknownItem")
		refused(state, "Nope", true, "UnknownItem")
	end)

	t.test("view lists on-sale items in order", function()
		local state = BusinessState.new(COMPANY, 42)
		state.decorInventory[PYRAMID] = 2
		local view = CompanyDecor.view(state, function(id: string): boolean
			return id == PYRAMID or id == GIFT
		end)
		expect.equal(#view.items, 2)
		expect.equal(view.items[1].id, GIFT)
		expect.equal(view.items[1].price, 2000)
		expect.equal(view.items[1].count, 0)
		expect.equal(view.items[2].id, PYRAMID)
		expect.equal(view.items[2].price, 90000)
		expect.equal(view.items[2].count, 2)
	end)

	t.test("buys through handle when open", function()
		local service, state = setup(100000)
		service:setDecorGateForTest(true)
		local revision = state.revision
		local response = buy(service, 42, { itemId = PYRAMID })
		expect.truthy(response.ok)
		expect.equal(state.cash, 10000)
		expect.equal(state.decorInventory[PYRAMID], 1)
		expect.equal(state.revision, revision + 1)
		expect.equal(response.data.count, 1)
	end)

	t.test("replay is not a second debit", function()
		local service, state = setup(100000)
		service:setDecorGateForTest(true)
		expect.truthy(buy(service, 42, { itemId = GIFT }, "decor_replay_1").ok)
		local replay = buy(service, 42, { itemId = GIFT }, "decor_replay_1")
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(state.cash, 98000)
		expect.equal(state.decorInventory[GIFT], 1)
	end)

	t.test("closed gate sells nothing", function()
		local service, state = setup(100000)
		service:setDecorGateForTest(false) -- CM2-DECO3 Amendment 1: in Studio nil means open
		local response = buy(service, 42, { itemId = GIFT })
		expect.falsy(response.ok)
		expect.equal(response.errorCode, "UnknownItem")
		expect.equal(state.cash, 100000)
		expect.equal(state.decorInventory[GIFT], nil)
		expect.equal(#summaryItems(service), 0)
	end)

	t.test("payload is exact", function()
		local service, state = setup(100000)
		service:setDecorGateForTest(true)
		expect.equal(buy(service, 42, { itemId = GIFT, price = 1 }).errorCode, "UnexpectedField")
		expect.equal(buy(service, 42, { itemId = 5 }).errorCode, "UnknownItem")
		expect.equal(state.cash, 100000)
		expect.equal(state.decorInventory[GIFT], nil)
	end)

	t.test("members only and rate limited", function()
		local service, state = setup(100000)
		service:setDecorGateForTest(true)
		state.members["77"] = "Member"
		expect.truthy(buy(service, 77, { itemId = GIFT }).ok)
		expect.equal(state.cash, 98000)
		expect.equal(buy(service, 99, { itemId = GIFT }).errorCode, "Forbidden")
		state.cash = 0
		for _ = 2, 10 do
			expect.equal(buy(service, 77, { itemId = GIFT }).errorCode, "InsufficientFunds")
		end
		expect.equal(buy(service, 77, { itemId = GIFT }).errorCode, "RateLimited")
		expect.equal(state.decorInventory[GIFT], 1)
	end)

	t.test("summary rows when open", function()
		local service = setup(100000)
		service:setDecorGateForTest(true)
		local items = summaryItems(service)
		expect.equal(#items, 9)
		for index, item in ipairs(DecorShop.seasonItems("Christmas")) do -- CM2-SEASON2-c
			expect.equal(items[index].id, item.id)
			expect.equal(items[index].price, item.price)
			expect.equal(items[index].count, 0)
		end
		expect.truthy(buy(service, 42, { itemId = GIFT }).ok)
		expect.equal(summaryItems(service)[1].count, 1)
		expect.equal(summaryItems(service)[2].count, 0)
	end)

	-- CM2-SEASON2-c: in Winter the summary lists the Winter shop and an off-season id is UnknownItem.
	t.test("winter summary rows", function()
		local ok, err = pcall(function()
			local service, state = setup(100000)
			service:setDecorGateForTest(true)
			MarketSeason.setCurrent("Winter")
			local items = summaryItems(service)
			expect.equal(#items, 9)
			for index, item in ipairs(DecorShop.seasonItems("Winter")) do
				expect.equal(items[index].id, item.id)
				expect.equal(items[index].price, item.price)
			end
			expect.equal(items[1].id, "WinterSnowLantern")
			expect.equal(buy(service, 42, { itemId = GIFT }).errorCode, "UnknownItem")
			expect.equal(state.cash, 100000)
			expect.equal(state.decorInventory[GIFT], nil)
			expect.truthy(buy(service, 42, { itemId = "WinterSnowLantern" }).ok)
			expect.equal(state.cash, 98000)
			expect.equal(state.decorInventory.WinterSnowLantern, 1)
		end)
		MarketSeason.setCurrent(nil)
		expect.truthy(ok, err)
	end)

	t.test("reload keeps the purchase", function()
		local service, state = setup(100000)
		service:setDecorGateForTest(true)
		expect.truthy(buy(service, 42, { itemId = GIFT }).ok)
		expect.truthy(buy(service, 42, { itemId = PYRAMID }).ok)
		expect.equal(state.cash, 8000)
		expect.truthy(service:unloadCompany(COMPANY))
		local reloaded = service:loadCompany(COMPANY, 42)
		expect.truthy(reloaded)
		expect.equal(reloaded.cash, 8000)
		expect.equal(reloaded.decorInventory[GIFT], 1)
		expect.equal(reloaded.decorInventory[PYRAMID], 1)
	end)

	t.test("test override clears", function()
		local service, state = setup(100000)
		service:setDecorGateForTest(true)
		expect.truthy(service:decorOnSale(GIFT))
		service:setDecorGateForTest(nil)
		expect.equal(service._decorGateOverride, nil) -- CM2-DECO3 Amendment 1
		service:setDecorGateForTest(false)
		expect.falsy(service:decorOnSale(GIFT))
		expect.equal(buy(service, 42, { itemId = GIFT }).errorCode, "UnknownItem")
		expect.equal(state.cash, 100000)
	end)
end
