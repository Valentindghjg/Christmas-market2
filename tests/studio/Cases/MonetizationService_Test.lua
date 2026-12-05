--!strict
-- CM2-46a: Robux receipts, passes, perks and Shop.* actions over the real company, persistence
-- and ledger services with fake DataStores. No test touches a real store or MarketplaceService.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Purchases = require(Shared:WaitForChild("Purchases"))
	local SupplierStockService = require(
		game:GetService("ServerScriptService")
			:WaitForChild("Server")
			:WaitForChild("Services")
			:WaitForChild("SupplierStockService")
	)
	local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local MonetizationService = require(Services:WaitForChild("MonetizationService"))
	local PersistenceService = require(Services:WaitForChild("PersistenceService"))
	local PurchaseLedgerService = require(Services:WaitForChild("PurchaseLedgerService"))
	local expect = t.expect

	local USER = 42
	local OTHER_USER = 43
	local SAVE_A = "42_" .. string.rep("0a", 8)
	local SAVE_B = "42_" .. string.rep("0b", 8)
	local COMPANY_A = "save:" .. SAVE_A
	local COMPANY_B = "save:" .. SAVE_B
	local NOW = 1000

	-- Test-only IDs, in place of the shipped ones.
	local IDS = {
		CashPinecone = 1001,
		StarterPack = 1002,
		BoostCashX2 = 1003,
		DecorSnowGlobe = 1009, -- has an ID but is not ready
		PassCashX2 = 2001,
		PassVip = 2002,
		VipGuest = 1010, -- CM2-VIP
		TreeFrostcrown = 1011, -- CM2-V2-SPT
		TreeHollyberry = 1012, -- CM2-V2-SPT
		DecorToyTrain = 1013, -- CM2-DECORECON-b: made ready per test
		EventTreeCandlelight = 1021, -- CM2-EVENTROBUX
		EventTreeStarlight = 1022,
		EventTreeSnowberry = 1023,
		EventDecorPack = 1024,
	}

	local function configWithIds()
		local config = table.clone(ShopConfig)
		local products = {}
		for _, product in ipairs(ShopConfig.Products) do
			local copy = table.clone(product)
			copy.id = IDS[product.key] or 0
			-- Test copies of SpecialTrees, Event and PremiumDecor start not ready (CM2-ROBUXID: the shipped
			-- special trees and event pack are ready); the tests that need them ready opt in.
			if copy.category == "SpecialTrees" or copy.category == "PremiumDecor" or copy.category == "Event" then
				copy.ready = false
			end
			table.insert(products, copy)
		end
		config.Products = products
		config.byKey = function(key)
			for _, product in ipairs(products) do
				if product.key == key then
					return product
				end
			end
			return nil
		end
		local function byId(kind: string)
			return function(id)
				if type(id) ~= "number" or id <= 0 then
					return nil
				end
				for _, product in ipairs(products) do
					if product.kind == kind and product.id == id then
						return product
					end
				end
				return nil
			end
		end
		config.byProductId = byId("Product")
		config.byPassId = byId("Pass")
		return config
	end

	local function deepCopy(value)
		if type(value) ~= "table" then
			return value
		end
		local copy = {}
		for key, inner in pairs(value) do
			copy[key] = deepCopy(inner)
		end
		return copy
	end

	local function fakeStore()
		local store: any = { records = {}, writes = 0, failCount = 0 }
		function store.UpdateAsync(_, key: string, transform)
			if store.failCount > 0 then
				store.failCount -= 1
				error("Throttled")
			end
			local nextValue = transform(deepCopy(store.records[key]))
			if nextValue ~= nil then
				store.records[key] = deepCopy(nextValue)
				store.writes += 1
			end
			return deepCopy(store.records[key])
		end
		return store
	end

	local function noWait() end

	local function setup()
		local env: any = {
			active = {},
			present = {},
			owns = {},
			prompts = 0,
			promptFails = false,
			waits = 0,
			onWait = nil,
			applied = {},
			refused = {}, -- CM2-RECEIPTCAP
			granted = {}, -- CM2-SHOPAPPEAL-c
			attributes = {},
			companyStore = fakeStore(),
			ledgerStore = fakeStore(),
			vipPromptable = false, -- CM2-VIP
		}
		local function clock()
			return NOW
		end
		env.persistence = PersistenceService.new(env.companyStore, "job-a", clock, noWait)
		env.companies = CompanyStateService.new(env.persistence, clock, function()
			return 0
		end, noWait)
		env.ledger = PurchaseLedgerService.new(env.ledgerStore, noWait)
		env.config = configWithIds()
		env.monetization = MonetizationService.new({
			companies = env.companies,
			ledger = env.ledger,
			persistence = env.persistence,
			activeCompanyId = function(userId)
				return env.active[userId]
			end,
			playersOn = function(companyId)
				local list = {}
				for userId, active in pairs(env.active) do
					if active == companyId then
						table.insert(list, userId)
					end
				end
				table.sort(list)
				return list
			end,
			isPresent = function(userId)
				return env.present[userId] == true
			end,
			ownsPass = function(userId, passId)
				return env.owns[userId .. ":" .. passId] == true
			end,
			prompt = function()
				env.prompts += 1
				if env.promptFails then
					error("prompt down")
				end
			end,
			productPrice = function()
				return nil
			end,
			onApplied = function(_, _, product)
				table.insert(env.applied, product.key)
			end,
			onRefused = function(_, _, product, code)
				table.insert(env.refused, product.key .. ":" .. code)
			end,
			onGranted = function(_, product)
				table.insert(env.granted, product.key)
			end,
			setAttribute = function(userId, name, value)
				env.attributes[userId .. ":" .. name] = value
			end,
			wait = function()
				env.waits += 1
				if env.onWait then
					env.onWait(env.waits)
				end
			end,
			clock = clock,
			shopConfig = env.config,
			vipPromptable = function()
				return env.vipPromptable
			end,
		})
		return env
	end

	-- Loads a save for USER and makes it the active one.
	local function play(env, companyId: string, userId: number?)
		local owner = userId or USER
		local state = nil
		if not env.companies:hasSession(companyId) then
			state = env.companies:loadCompany(companyId, USER)
			expect.truthy(state)
		end
		env.active[owner] = companyId
		env.present[owner] = true
		return state
	end

	local function receipt(purchaseId: string, productId: number?, robux: number?)
		return {
			PlayerId = USER,
			ProductId = productId or IDS.CashPinecone,
			PurchaseId = purchaseId,
			CurrencySpent = robux or 29,
		}
	end

	local function ledgerOf(env, userId: number?)
		return env.ledgerStore.records[PurchaseLedgerService.keyFor(userId or USER)]
	end

	local function stored(env, companyId: string)
		return env.companyStore.records[PersistenceService.keyFor(companyId)]
	end

	local requestCount = 0
	local function shop(env, userId: number, action: string, payload)
		requestCount += 1
		return env.monetization:handle(userId, {
			version = 1,
			requestId = string.format("shop_%06d", requestCount),
			action = action,
			payload = payload,
		})
	end

	t.test("grants a receipt once when it is replayed", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		local cash = state.cash
		expect.equal(env.monetization:processReceipt(receipt("r1")), "PurchaseGranted")
		expect.equal(env.monetization:processReceipt(receipt("r1")), "PurchaseGranted")
		expect.equal(state.cash, cash + 1200)
		expect.equal(state.purchases.owned.CashPinecone, 1)
		expect.equal(stored(env, COMPANY_A).cash, cash + 1200)
		expect.equal(stored(env, COMPANY_A).purchases.receipts[1], "r1")
		local record = ledgerOf(env)
		expect.equal(record.robuxSpent, 29)
		expect.equal(#record.done, 1)
		expect.equal(record.pending.r1, nil)
		expect.equal(env.monetization:robuxSpent(USER), 29)
		expect.equal(env.attributes[USER .. ":RobuxSpent"], 29)
		-- The effect hook runs once over both calls.
		expect.equal(#env.applied, 1)
	end)

	t.test("returns NotProcessedYet without an active save", function()
		local env = setup()
		env.present[USER] = true
		expect.equal(env.monetization:processReceipt(receipt("r1")), "NotProcessedYet")
		expect.equal(env.waits, 30)
		expect.equal(env.ledgerStore.writes, 0)
		expect.equal(env.companyStore.writes, 0)
	end)

	t.test("grants on the next load after the player left mid-purchase", function()
		local env = setup()
		expect.equal(env.monetization:processReceipt(receipt("r1")), "NotProcessedYet")
		expect.equal(env.waits, 0)
		expect.equal(env.ledgerStore.writes, 0)
		local state = play(env, COMPANY_A)
		local cash = state.cash
		expect.equal(env.monetization:processReceipt(receipt("r1")), "PurchaseGranted")
		expect.equal(env.monetization:processReceipt(receipt("r1")), "PurchaseGranted")
		expect.equal(state.cash, cash + 1200)
	end)

	t.test("returns NotProcessedYet when the save fails and grants once on retry", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		local cash = state.cash
		env.companyStore.failCount = 3
		expect.equal(env.monetization:processReceipt(receipt("r1")), "NotProcessedYet")
		expect.equal(ledgerOf(env).pending.r1.saveId, SAVE_A)
		expect.equal(#ledgerOf(env).done, 0)
		-- Amendment 1: the effect follows the live record, so it ran once despite the failed save.
		expect.equal(#env.applied, 1)
		expect.equal(env.applied[1], "CashPinecone")
		expect.equal(env.monetization:processReceipt(receipt("r1")), "PurchaseGranted")
		expect.equal(#env.applied, 1)
		expect.equal(state.cash, cash + 1200)
		expect.equal(stored(env, COMPANY_A).cash, cash + 1200)
		expect.equal(ledgerOf(env).robuxSpent, 29)
		expect.equal(stored(env, COMPANY_A).purchases.owned.CashPinecone, 1)
	end)

	t.test("finishes a purchase already saved in another save", function()
		local env = setup()
		play(env, COMPANY_A)
		local product = configWithIds().byKey("CashPinecone")
		-- An earlier server bound the purchase to A, granted and saved it, then stopped.
		expect.equal(
			env.ledger:bind(
				USER,
				{ purchaseId = "r1", productKey = "CashPinecone", saveId = SAVE_A, robux = 29, at = 1 }
			),
			"Bound"
		)
		expect.truthy(env.companies:grantPurchase(COMPANY_A, "r1", product))
		expect.truthy(env.companies:unloadCompany(COMPANY_A))
		local stateB = play(env, COMPANY_B)
		local cashB = stateB.cash
		expect.equal(env.monetization:processReceipt(receipt("r1")), "PurchaseGranted")
		expect.equal(stateB.cash, cashB)
		local record = ledgerOf(env)
		expect.equal(#record.done, 1)
		expect.equal(record.done[1].saveId, SAVE_A)
		expect.equal(record.robuxSpent, 29)
	end)

	t.test("moves a purchase to the current save when the bound save never got it", function()
		local env = setup()
		play(env, COMPANY_A)
		expect.truthy(env.companies:unloadCompany(COMPANY_A))
		expect.equal(
			env.ledger:bind(
				USER,
				{ purchaseId = "r1", productKey = "CashPinecone", saveId = SAVE_A, robux = 29, at = 1 }
			),
			"Bound"
		)
		local stateB = play(env, COMPANY_B)
		local cashB = stateB.cash
		expect.equal(env.monetization:processReceipt(receipt("r1")), "PurchaseGranted")
		expect.equal(stateB.cash, cashB + 1200)
		expect.equal(ledgerOf(env).done[1].saveId, SAVE_B)
		expect.equal(stored(env, COMPANY_A).purchases.receipts[1], nil)
	end)

	t.test("waits while the bound save is held", function()
		local env = setup()
		play(env, COMPANY_A)
		expect.truthy(env.companies:unloadCompany(COMPANY_A))
		expect.equal(
			env.ledger:bind(
				USER,
				{ purchaseId = "r1", productKey = "CashPinecone", saveId = SAVE_A, robux = 29, at = 1 }
			),
			"Bound"
		)
		-- Another server holds A's lock.
		stored(env, COMPANY_A)._session = { jobId = "job-b", expiresAt = NOW + 60 }
		local stateB = play(env, COMPANY_B)
		local cashB = stateB.cash
		expect.equal(env.monetization:processReceipt(receipt("r1")), "NotProcessedYet")
		expect.equal(stateB.cash, cashB)
		expect.equal(ledgerOf(env).pending.r1.saveId, SAVE_A)
		expect.equal(#ledgerOf(env).done, 0)
	end)

	t.test("refuses unknown products and parallel duplicates", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		local cash = state.cash
		expect.equal(env.monetization:processReceipt(receipt("r0", 9999)), "NotProcessedYet")
		expect.equal(env.monetization:processReceipt(receipt("r0", 0)), "NotProcessedYet")
		expect.equal(env.ledgerStore.writes, 0)
		-- The first call waits for its save; a second call for the same ID is refused meanwhile.
		env.active[USER] = nil
		local nested = nil
		env.onWait = function()
			if nested == nil then
				nested = env.monetization:processReceipt(receipt("r1"))
				env.active[USER] = COMPANY_A
			end
		end
		expect.equal(env.monetization:processReceipt(receipt("r1")), "PurchaseGranted")
		expect.equal(nested, "NotProcessedYet")
		expect.equal(state.cash, cash + 1200)
	end)

	t.test("validates Shop.Prompt and never prompts without an ID", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		env.owns[USER .. ":" .. IDS.PassVip] = true
		env.monetization:onPlayerJoined(USER)
		local function code(userId: number, productKey: string): string?
			return shop(env, userId, "Shop.Prompt", { productKey = productKey }).errorCode
		end
		expect.equal(code(USER, "Nope"), "UnknownProduct")
		expect.equal(code(USER, "TreeFrostcrown"), "ComingSoon")
		expect.equal(code(USER, "DecorSnowGlobe"), "ComingSoon")
		expect.equal(env.prompts, 0)
		expect.equal(code(USER, "PassVip"), "AlreadyOwned")
		-- OTHER_USER never joined: no cached ledger, no active save.
		expect.equal(code(OTHER_USER, "StarterPack"), "ShopUnavailable")
		expect.equal(code(OTHER_USER, "CashPinecone"), "NoActiveSave")
		state.purchases.boosts.CashX2 = ShopConfig.BoostCapSeconds - 100
		expect.equal(code(USER, "BoostCashX2"), "BoostFull")
		expect.equal(env.prompts, 0)
		env.promptFails = true
		expect.equal(code(USER, "CashPinecone"), "PromptFailed")
		env.promptFails = false
		local ok = shop(env, USER, "Shop.Prompt", { productKey = "CashPinecone" })
		expect.truthy(ok.ok)
		expect.equal(env.prompts, 2)
		expect.equal(env.monetization:promptCountForTest(), 2)
		expect.equal(shop(env, USER, "Shop.Prompt", { productKey = "bad key" }).errorCode, "InvalidProduct")
		-- ShopLimit: 10 requests per 10 s per player.
		for _ = 1, 10 do
			expect.truthy(shop(env, OTHER_USER + 1, "Shop.Catalog", {}).ok)
		end
		expect.equal(shop(env, OTHER_USER + 1, "Shop.Catalog", {}).errorCode, "RateLimited")
	end)

	-- CM2-SHOPAPPEAL-a: an offer shows only what Shop.Prompt would prompt (and never the VIP guest).
	t.test("offerable mirrors prompt", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		env.owns[USER .. ":" .. IDS.PassVip] = true
		env.monetization:onPlayerJoined(USER)
		local function code(productKey: string): string?
			return shop(env, USER, "Shop.Prompt", { productKey = productKey }).errorCode
		end
		expect.falsy(env.monetization:offerable(USER, "Nope"))
		expect.falsy(env.monetization:offerable(USER, "TreeFrostcrown"))
		expect.equal(code("TreeFrostcrown"), "ComingSoon")
		expect.falsy(env.monetization:offerable(USER, "PassVip"))
		expect.equal(code("PassVip"), "AlreadyOwned")
		state.purchases.boosts.CashX2 = ShopConfig.BoostCapSeconds - 100
		expect.falsy(env.monetization:offerable(USER, "BoostCashX2"))
		expect.equal(code("BoostCashX2"), "BoostFull")
		env.vipPromptable = true
		expect.falsy(env.monetization:offerable(USER, "VipGuest"))
		expect.equal(env.prompts, 0)
		expect.truthy(env.monetization:offerable(USER, "CashPinecone"))
		expect.truthy(env.monetization:offerable(USER, "PassCashX2"))
		expect.truthy(env.monetization:offerable(USER, "StarterPack"))
		expect.falsy(env.monetization:offerable(OTHER_USER, "CashPinecone"))
		expect.equal(shop(env, OTHER_USER, "Shop.Prompt", { productKey = "CashPinecone" }).errorCode, "NoActiveSave")
		expect.equal(code("Nope"), "UnknownProduct")
		-- offerable never prompts.
		expect.equal(env.prompts, 0)
		expect.equal(env.monetization:promptCountForTest(), 0)
	end)

	t.test("handle rejects offer actions", function()
		local env = setup()
		play(env, COMPANY_A)
		expect.equal(shop(env, USER, "Shop.OfferAsk", { trigger = "Busy" }).errorCode, "UnknownAction")
		expect.equal(
			shop(env, USER, "Shop.OfferAnswer", { trigger = "Busy", answer = "Tapped" }).errorCode,
			"UnknownAction"
		)
		expect.equal(env.prompts, 0)
	end)

	t.test("applies pass perks while a holder plays the save", function()
		local env = setup()
		play(env, COMPANY_A)
		play(env, COMPANY_A, OTHER_USER)
		env.owns[USER .. ":" .. IDS.PassCashX2] = true
		expect.falsy(env.companies:perksOf(COMPANY_A).cashX2)
		env.monetization:onPlayerJoined(USER)
		expect.truthy(env.companies:perksOf(COMPANY_A).cashX2)
		expect.falsy(env.companies:perksOf(COMPANY_A).vip)
		expect.equal(env.attributes[USER .. ":ShopPassCashX2"], true)
		expect.equal(env.attributes[USER .. ":ShopPassVip"], false)
		expect.equal(env.monetization:robuxSpent(USER), 99)
		-- The holder leaves the save: the other player has no pass.
		env.monetization:refreshPerks(COMPANY_A, USER)
		expect.falsy(env.companies:perksOf(COMPANY_A).cashX2)
		env.monetization:refreshPerks(COMPANY_A)
		expect.truthy(env.companies:perksOf(COMPANY_A).cashX2)
		-- The pass's Robux are counted once, however often it is seen.
		env.monetization:refreshPasses(USER)
		env.monetization:onPassPurchaseFinished(USER, IDS.PassCashX2, true)
		expect.equal(env.monetization:robuxSpent(USER), 99)
		expect.equal(ledgerOf(env).robuxSpent, 99)
		-- A pass bought in this session counts at once.
		env.monetization:onPassPurchaseFinished(USER, IDS.PassVip, true)
		expect.truthy(env.companies:perksOf(COMPANY_A).vip)
		expect.equal(env.monetization:robuxSpent(USER), 99 + 199)
	end)

	t.test("lists catalog states", function()
		local env = setup()
		play(env, COMPANY_A)
		env.owns[USER .. ":" .. IDS.PassVip] = true
		env.monetization:onPlayerJoined(USER)
		expect.equal(env.monetization:processReceipt(receipt("r1", IDS.StarterPack, 79)), "PurchaseGranted")
		local response = shop(env, USER, "Shop.Catalog", {})
		expect.truthy(response.ok)
		local products = response.data.products
		expect.equal(#products, 28)
		local states = {}
		for index, entry in ipairs(products) do
			expect.equal(entry.key, ShopConfig.Products[index].key)
			states[entry.key] = entry.state
		end
		expect.equal(states.TreeFrostcrown, "ComingSoon")
		expect.equal(states.DecorSnowGlobe, "ComingSoon")
		expect.equal(states.PassCashX2, "Buy")
		expect.equal(states.CashPinecone, "Buy")
		expect.equal(states.PassVip, "Owned")
		expect.equal(states.StarterPack, "Owned")
		expect.equal(products[6].grant.cash, 1200)
		expect.equal(response.data.robuxSpent, 199 + 79)
		expect.equal(shop(env, USER, "Shop.Prompt", { productKey = "StarterPack" }).errorCode, "AlreadyOwned")
	end)
	-- CM2-SHOPAPPEAL-b: the catalog carries the active save's session stats read only, nil without the dep.
	t.test("catalog stats", function()
		local env = setup()
		play(env, COMPANY_A)
		local stats =
			{ sessionSeconds = 300, windowSeconds = 300, windowCash = 900, sessionCash = 900, waitSeconds = 0 }
		local asked: string? = nil
		env.monetization._deps.sessionStatsOf = function(companyId)
			asked = companyId
			return stats
		end
		local response = shop(env, USER, "Shop.Catalog", {})
		expect.truthy(response.ok)
		expect.equal(type(response.data.stats), "table")
		expect.equal(response.data.stats.windowCash, 900)
		expect.equal(response.data.stats.sessionSeconds, 300)
		expect.equal(asked, COMPANY_A)
		env.monetization._deps.sessionStatsOf = function()
			return "bad"
		end
		expect.equal(shop(env, USER, "Shop.Catalog", {}).data.stats, nil)
		env.monetization._deps.sessionStatsOf = nil
		local plain = shop(env, USER, "Shop.Catalog", {})
		expect.truthy(plain.ok)
		expect.equal(plain.data.stats, nil)
		expect.equal(#plain.data.products, 28)
	end)

	-- CM2-VIP: the VIP guest product (test ID; the shipped ID is the PC-39 one, CM2-VIPID).
	t.test("the VIP prompt needs a waiting VIP", function()
		local env = setup()
		play(env, COMPANY_A)
		env.vipPromptable = false
		expect.equal(env.monetization:promptKey(USER, "VipGuest").errorCode, "VipGone")
		expect.equal(shop(env, USER, "Shop.Prompt", { productKey = "VipGuest" }).errorCode, "VipGone")
		expect.equal(env.prompts, 0)
		env.vipPromptable = true
		expect.truthy(env.monetization:promptKey(USER, "VipGuest").ok)
		expect.equal(env.prompts, 1)
		env.config.byKey("VipGuest").id = 0
		expect.equal(env.monetization:promptKey(USER, "VipGuest").errorCode, "ComingSoon")
		expect.equal(env.prompts, 1)
		expect.equal(ShopConfig.byKey("VipGuest").id, 3739643915)
	end)

	-- CM2-DECORECON-b: a premium decor is never prompted into a full crate or without an ID.
	t.test("DecorFull and ComingSoon", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		local train = env.config.byKey("DecorToyTrain")
		train.ready = true
		state.decorInventory.DecorToyTrain = 999
		expect.equal(env.companies:decorCrateCount(COMPANY_A, "DecorToyTrain"), 999)
		expect.equal(shop(env, USER, "Shop.Prompt", { productKey = "DecorToyTrain" }).errorCode, "DecorFull")
		expect.equal(env.prompts, 0)
		train.id = 0
		train.ready = false
		expect.equal(shop(env, USER, "Shop.Prompt", { productKey = "DecorToyTrain" }).errorCode, "ComingSoon")
		expect.equal(env.prompts, 0)
		expect.equal(ShopConfig.byKey("DecorToyTrain").id, 3740064611)
	end)

	-- CM2-DECORECON-b Amendment 2: a full crate leaves a premium decor receipt unprocessed.
	t.test("a full crate keeps a premium decor receipt unprocessed", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		env.config.byKey("DecorToyTrain").ready = true
		state.decorInventory.DecorToyTrain = 999
		local writes = env.companyStore.writes
		local info = receipt("deco-1", IDS.DecorToyTrain, 99)
		expect.equal(env.monetization:processReceipt(info), "NotProcessedYet")
		expect.equal(state.decorInventory.DecorToyTrain, 999)
		expect.equal(state.purchases.owned.DecorToyTrain, nil)
		expect.equal(#env.applied, 0)
		expect.equal(env.companyStore.writes, writes)
		local record = ledgerOf(env)
		expect.equal(record.pending["deco-1"].saveId, SAVE_A)
		expect.equal(#record.done, 0)
		expect.equal(record.robuxSpent, 0)
		expect.equal(#env.refused, 1)
		expect.equal(env.refused[1], "DecorToyTrain:DecorFull")
	end)

	t.test("a refused premium decor receipt grants once after space is made", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		env.config.byKey("DecorToyTrain").ready = true
		state.decorInventory.DecorToyTrain = 999
		local info = receipt("deco-1", IDS.DecorToyTrain, 99)
		expect.equal(env.monetization:processReceipt(info), "NotProcessedYet")
		expect.equal(env.refused[1], "DecorToyTrain:DecorFull")
		state.decorInventory.DecorToyTrain = 998
		expect.equal(env.monetization:processReceipt(info), "PurchaseGranted")
		expect.equal(state.decorInventory.DecorToyTrain, 999)
		expect.equal(state.purchases.owned.DecorToyTrain, 1)
		expect.equal(#env.applied, 1)
		-- A replay at a full crate stays granted: the receipt check comes before the refusal.
		expect.equal(env.monetization:processReceipt(info), "PurchaseGranted")
		expect.equal(state.decorInventory.DecorToyTrain, 999)
		expect.equal(state.purchases.owned.DecorToyTrain, 1)
		expect.equal(#env.applied, 1)
		expect.equal(env.monetization:robuxSpent(USER), 99)
		expect.equal(#ledgerOf(env).done, 1)
		expect.equal(stored(env, COMPANY_A).decorInventory.DecorToyTrain, 999)
		expect.equal(#env.refused, 1)
	end)

	t.test("a VIP receipt grants once into the save", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		local cash = state.cash
		local info = { PlayerId = USER, ProductId = IDS.VipGuest, PurchaseId = "vip-1", CurrencySpent = 5 }
		expect.equal(env.monetization:processReceipt(info), "PurchaseGranted")
		expect.equal(env.monetization:processReceipt(info), "PurchaseGranted")
		expect.equal(state.purchases.vipGuests, 1)
		expect.equal(stored(env, COMPANY_A).purchases.vipGuests, 1)
		expect.equal(state.cash, cash)
		expect.equal(#env.applied, 1)
		expect.equal(env.companies:vipStatus(COMPANY_A).pending, 1)
	end)
	-- CM2-RECEIPTCAP: every granted receipt carries its full value; a receipt whose full value
	-- does not fit the save waits (NotProcessedYet) and toasts.
	local function keyReceipt(env, productKey: string, purchaseId: string, robux: number?): string
		return env.monetization:processReceiptByKey(
			productKey,
			{ PlayerId = USER, ProductId = 0, PurchaseId = purchaseId, CurrencySpent = robux or 9 }
		)
	end

	t.test("two Cash Rush receipts in a race both grant in full", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		state.purchases.boosts.CashX2 = 19800
		expect.truthy(shop(env, USER, "Shop.Prompt", { productKey = "BoostCashX2" }).ok)
		expect.truthy(shop(env, USER, "Shop.Prompt", { productKey = "BoostCashX2" }).ok)
		expect.equal(env.prompts, 2)
		expect.equal(keyReceipt(env, "BoostCashX2", "rush-1"), "PurchaseGranted")
		expect.equal(keyReceipt(env, "BoostCashX2", "rush-2"), "PurchaseGranted")
		expect.equal(state.purchases.boosts.CashX2, 23400)
		expect.equal(stored(env, COMPANY_A).purchases.boosts.CashX2, 23400)
		expect.truthy(BusinessState.validate(state))
		expect.equal(shop(env, USER, "Shop.Prompt", { productKey = "BoostCashX2" }).errorCode, "BoostFull")
		expect.truthy(env.companies:unloadCompany(COMPANY_A))
		local reloaded = env.companies:loadCompany(COMPANY_A, USER)
		expect.truthy(reloaded)
		expect.equal(reloaded.purchases.boosts.CashX2, 23400)
	end)

	t.test("a Cash Rush receipt over the save bound waits and toasts", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		state.purchases.boosts.CashX2 = 56000
		local revision = state.revision
		local writes = env.companyStore.writes
		expect.equal(keyReceipt(env, "BoostCashX2", "rush-x"), "NotProcessedYet")
		expect.equal(state.purchases.boosts.CashX2, 56000)
		expect.falsy(Purchases.hasReceipt(state, "rush-x"))
		expect.truthy(ledgerOf(env).pending["rush-x"])
		expect.equal(#env.refused, 1)
		expect.equal(env.refused[1], "BoostCashX2:BoostFull")
		expect.equal(#env.applied, 0)
		expect.equal(state.revision, revision)
		expect.equal(env.companyStore.writes, writes)
		state.purchases.boosts.CashX2 = 0
		expect.equal(keyReceipt(env, "BoostCashX2", "rush-x"), "PurchaseGranted")
		expect.equal(state.purchases.boosts.CashX2, 1800)
		expect.equal(#env.refused, 1)
		expect.equal(#env.applied, 1)
		expect.equal(ledgerOf(env).pending["rush-x"], nil)
		expect.equal(#ledgerOf(env).done, 1)
		expect.equal(keyReceipt(env, "BoostCashX2", "rush-x"), "PurchaseGranted")
		expect.equal(state.purchases.boosts.CashX2, 1800)
	end)

	t.test("a VIP receipt at PendingCap waits and toasts", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		state.purchases.vipGuests = 20
		expect.equal(keyReceipt(env, "VipGuest", "vip-full", 5), "NotProcessedYet")
		expect.equal(Purchases.vipPending(state), 20)
		expect.equal(#env.refused, 1)
		expect.equal(env.refused[1], "VipGuest:VipFull")
		expect.equal(table.find(env.applied, "VipGuest"), nil)
		expect.truthy(Purchases.consumeVip(state))
		expect.equal(keyReceipt(env, "VipGuest", "vip-full", 5), "PurchaseGranted")
		expect.equal(Purchases.vipPending(state), 20)
		expect.equal(stored(env, COMPANY_A).purchases.vipGuests, 20)
	end)

	t.test("two VIP receipts in a race both count", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		expect.equal(Purchases.vipPending(state), 0)
		expect.equal(keyReceipt(env, "VipGuest", "vip-a", 5), "PurchaseGranted")
		expect.equal(keyReceipt(env, "VipGuest", "vip-b", 5), "PurchaseGranted")
		expect.equal(Purchases.vipPending(state), 2)
		expect.equal(stored(env, COMPANY_A).purchases.vipGuests, 2)
		expect.equal(#env.applied, 2)
	end)

	t.test("cash, Starter and Rested receipts in a race grant in full", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		local cash, reputation = state.cash, state.reputation
		expect.equal(keyReceipt(env, "CashMountain", "mountain-1", 699), "PurchaseGranted")
		expect.equal(keyReceipt(env, "CashMountain", "mountain-2", 699), "PurchaseGranted")
		expect.equal(state.cash, cash + 180000)
		expect.equal(keyReceipt(env, "StarterPack", "starter-1", 49), "PurchaseGranted")
		expect.truthy(env.monetization:_unlocked(USER, "StarterPack"))
		expect.equal(keyReceipt(env, "StarterPack", "starter-2", 49), "PurchaseGranted")
		expect.equal(state.cash, cash + 180000 + 40000)
		expect.equal(state.reputation, reputation + 1500)
		for _, role in ipairs(GameConfig.Staff.Roles) do
			state.staffEnergy[role] = 10
		end
		expect.equal(keyReceipt(env, "BoostRested", "rested-1", 5), "PurchaseGranted")
		expect.equal(keyReceipt(env, "BoostRested", "rested-2", 5), "PurchaseGranted")
		for _, role in ipairs(GameConfig.Staff.Roles) do
			expect.equal(state.staffEnergy[role], GameConfig.Staff.Energy.Max)
		end
		expect.equal(stored(env, COMPANY_A).cash, state.cash)
		expect.equal(#env.refused, 0)
	end)

	-- CM2-REBIRTH A1: the rebirth reload unloads the save for a moment; a receipt waits for it and
	-- its cash counts as paid cash.
	t.test("a receipt during a rebirth reload waits and counts", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		state.rebirth = { count = 1, paidCash = 0 }
		local cash = state.cash
		expect.truthy(env.companies:unloadCompany(COMPANY_A))
		local reloaded = nil
		env.onWait = function(waits: number)
			if waits == 2 then
				reloaded = play(env, COMPANY_A)
			end
		end
		expect.equal(env.monetization:processReceipt(receipt("rb1")), "PurchaseGranted")
		expect.truthy(reloaded)
		expect.equal(reloaded.cash, cash + 1200)
		expect.equal(reloaded.rebirth.count, 1)
		expect.equal(reloaded.rebirth.paidCash, 1200)
		expect.equal(stored(env, COMPANY_A).rebirth.paidCash, 1200)
	end)

	t.test("a receipt with no save after a rebirth retries", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		state.rebirth = { count = 1, paidCash = 0 }
		local cash = state.cash
		expect.truthy(env.companies:unloadCompany(COMPANY_A))
		expect.equal(env.monetization:processReceipt(receipt("rb2")), "NotProcessedYet")
		expect.equal(env.waits, 30)
		local reloaded = play(env, COMPANY_A)
		expect.equal(env.monetization:processReceipt(receipt("rb2")), "PurchaseGranted")
		expect.equal(env.monetization:processReceipt(receipt("rb2")), "PurchaseGranted")
		expect.equal(reloaded.cash, cash + 1200)
		expect.equal(reloaded.rebirth.paidCash, 1200)
		expect.equal(reloaded.purchases.owned.CashPinecone, 1)
	end)

	-- CM2-V2-SPT: special tree receipts unlock the species per player (R1, R2, R6).
	local function treeReceipt(purchaseId: string, robux: number?)
		return receipt(purchaseId, IDS.TreeFrostcrown, robux or 149)
	end

	t.test("a special tree receipt unlocks the species", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		local cash = state.cash
		expect.equal(env.monetization:processReceipt(treeReceipt("st1")), "PurchaseGranted")
		local record = ledgerOf(env)
		expect.equal(record.unlocks.TreeFrostcrown, true)
		expect.equal(record.robuxSpent, 149)
		expect.equal(state.purchases.owned.TreeFrostcrown, 1)
		expect.equal(stored(env, COMPANY_A).purchases.owned.TreeFrostcrown, 1)
		expect.equal(state.cash, cash)
		expect.equal(env.companies:specialsOf(COMPANY_A).FrostcrownFir, true)
		expect.equal(env.companies:specialsOf(COMPANY_A).HollyberrySpruce, nil)
		expect.equal(#env.applied, 1)
	end)

	t.test("a replayed special tree receipt grants nothing more", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		expect.equal(env.monetization:processReceipt(treeReceipt("st1")), "PurchaseGranted")
		expect.equal(env.monetization:processReceipt(treeReceipt("st1")), "PurchaseGranted")
		expect.equal(state.purchases.owned.TreeFrostcrown, 1)
		expect.equal(ledgerOf(env).robuxSpent, 149)
		expect.equal(#ledgerOf(env).done, 1)
		expect.equal(#env.applied, 1)
	end)

	t.test("a failed ledger finish grants the unlock once on retry", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		local original = env.ledger.finish
		env.ledger.finish = function()
			env.ledger.finish = original
			return nil, "LoadFailed"
		end
		expect.equal(env.monetization:processReceipt(treeReceipt("st1")), "NotProcessedYet")
		expect.equal(state.purchases.owned.TreeFrostcrown, 1)
		expect.equal(ledgerOf(env).unlocks.TreeFrostcrown, nil)
		expect.equal(next(env.companies:specialsOf(COMPANY_A)), nil)
		expect.equal(env.monetization:processReceipt(treeReceipt("st1")), "PurchaseGranted")
		expect.equal(state.purchases.owned.TreeFrostcrown, 1)
		expect.equal(ledgerOf(env).unlocks.TreeFrostcrown, true)
		expect.equal(ledgerOf(env).robuxSpent, 149)
		expect.equal(env.companies:specialsOf(COMPANY_A).FrostcrownFir, true)
	end)

	t.test("a special receipt already saved in another save finishes there", function()
		local env = setup()
		play(env, COMPANY_A)
		local product = configWithIds().byKey("TreeFrostcrown")
		-- An earlier server bound the purchase to A, granted and saved it, then stopped.
		expect.equal(
			env.ledger:bind(
				USER,
				{ purchaseId = "st1", productKey = "TreeFrostcrown", saveId = SAVE_A, robux = 149, at = 1 }
			),
			"Bound"
		)
		expect.truthy(env.companies:grantPurchase(COMPANY_A, "st1", product))
		expect.truthy(env.companies:unloadCompany(COMPANY_A))
		local stateB = play(env, COMPANY_B)
		expect.equal(env.monetization:processReceipt(treeReceipt("st1")), "PurchaseGranted")
		expect.equal(stateB.purchases.owned.TreeFrostcrown, nil)
		local record = ledgerOf(env)
		expect.equal(record.unlocks.TreeFrostcrown, true)
		expect.equal(record.done[1].saveId, SAVE_A)
		expect.equal(env.companies:specialsOf(COMPANY_B).FrostcrownFir, true)
	end)

	t.test("two special receipts in a race both grant", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		expect.equal(env.monetization:processReceipt(treeReceipt("st1")), "PurchaseGranted")
		expect.equal(env.monetization:processReceipt(treeReceipt("st2")), "PurchaseGranted")
		expect.equal(state.purchases.owned.TreeFrostcrown, 2)
		local record = ledgerOf(env)
		expect.equal(record.robuxSpent, 298)
		expect.equal(record.unlocks.TreeFrostcrown, true)
		local flags = 0
		for _ in pairs(record.unlocks) do
			flags += 1
		end
		expect.equal(flags, 1)
	end)

	t.test("a teammate's unlock applies while he plays", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		play(env, COMPANY_A, OTHER_USER)
		env.ledgerStore.records[PurchaseLedgerService.keyFor(OTHER_USER)] = (function()
			local record = PurchaseLedgerService.newRecord(OTHER_USER)
			record.unlocks.TreeFrostcrown = true
			return record
		end)()
		env.monetization:onPlayerJoined(USER)
		expect.equal(next(env.companies:specialsOf(COMPANY_A)), nil)
		env.monetization:onPlayerJoined(OTHER_USER)
		expect.equal(env.companies:specialsOf(COMPANY_A).FrostcrownFir, true)
		state.layout.placements.special = { speciesId = "FrostcrownFir", sizeId = "Medium" }
		-- The holder leaves the save: the card hides, displayed stock stays and sells.
		env.monetization:refreshPerks(COMPANY_A, OTHER_USER)
		expect.equal(next(env.companies:specialsOf(COMPANY_A)), nil)
		expect.equal(SupplierStockService.sellableCounts(state)["FrostcrownFir:Medium"], 1)
	end)

	t.test("special prompts: ComingSoon at ID 0, AlreadyOwned once unlocked", function()
		local env = setup()
		play(env, COMPANY_A)
		env.monetization:onPlayerJoined(USER)
		local function code(): string?
			return shop(env, USER, "Shop.Prompt", { productKey = "TreeFrostcrown" }).errorCode
		end
		-- The shipped ID 0: never prompted.
		env.config.byKey("TreeFrostcrown").id = 0
		expect.equal(code(), "ComingSoon")
		expect.equal(env.prompts, 0)
		env.config.byKey("TreeFrostcrown").id = IDS.TreeFrostcrown
		env.config.byKey("TreeFrostcrown").ready = true
		expect.equal(code(), nil)
		expect.equal(env.prompts, 1)
		expect.equal(env.monetization:processReceipt(treeReceipt("st1")), "PurchaseGranted")
		expect.equal(code(), "AlreadyOwned")
		expect.equal(env.prompts, 1)
		local states = {}
		for _, entry in ipairs(shop(env, USER, "Shop.Catalog", {}).data.products) do
			states[entry.key] = entry.state
		end
		expect.equal(states.TreeFrostcrown, "Owned")
	end)

	-- CM2-EVENTROBUX: the event trees (per-player unlocks) and the event decor pack (crate set).
	local CANDLE_IDS = { "CandleArch", "CandleLanternPost", "CandleWreathStand", "CandleMiniFir", "CandleStarSled" }

	local function packReceipt(purchaseId: string)
		return receipt(purchaseId, IDS.EventDecorPack, 29)
	end

	local function expectCrate(state, count: number)
		for _, id in ipairs(CANDLE_IDS) do
			expect.equal(state.decorInventory[id], count)
		end
	end

	t.test("an event tree receipt unlocks its species", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		local cash = state.cash
		local info = receipt("et1", IDS.EventTreeStarlight, 199)
		expect.equal(env.monetization:processReceipt(info), "PurchaseGranted")
		local record = ledgerOf(env)
		expect.equal(record.unlocks.EventTreeStarlight, true)
		expect.equal(record.robuxSpent, 199)
		expect.equal(state.purchases.owned.EventTreeStarlight, 1)
		expect.equal(state.cash, cash)
		expect.equal(env.companies:specialsOf(COMPANY_A).StarlightSpruce, true)
		expect.equal(env.monetization:processReceipt(info), "PurchaseGranted")
		expect.equal(ledgerOf(env).robuxSpent, 199)
		expect.equal(#ledgerOf(env).done, 1)
		expect.equal(state.purchases.owned.EventTreeStarlight, 1)
		expect.equal(state.cash, cash)
		expect.equal(#env.applied, 1)
	end)

	t.test("an event tree unlock applies to a teammate's save", function()
		local env = setup()
		play(env, COMPANY_A)
		play(env, COMPANY_A, OTHER_USER)
		local info =
			{ PlayerId = OTHER_USER, ProductId = IDS.EventTreeStarlight, PurchaseId = "et1", CurrencySpent = 199 }
		expect.equal(env.monetization:processReceipt(info), "PurchaseGranted")
		expect.equal(ledgerOf(env, OTHER_USER).unlocks.EventTreeStarlight, true)
		expect.equal(env.companies:specialsOf(COMPANY_A).StarlightSpruce, true)
		env.monetization:refreshPerks(COMPANY_A, OTHER_USER)
		expect.equal(env.companies:specialsOf(COMPANY_A).StarlightSpruce, nil)
		play(env, COMPANY_B)
		env.monetization:onPlayerJoined(USER)
		env.monetization:refreshPerks(COMPANY_B)
		expect.equal(env.companies:specialsOf(COMPANY_B).StarlightSpruce, nil)
		local own = ledgerOf(env)
		expect.equal(own == nil or own.unlocks.EventTreeStarlight == nil, true)
	end)

	t.test("an event decor pack receipt fills the crate once", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		expect.equal(env.monetization:processReceipt(packReceipt("pk1")), "PurchaseGranted")
		expectCrate(state, 3)
		expect.equal(state.purchases.owned.EventDecorPack, 1)
		expect.equal(env.monetization:processReceipt(packReceipt("pk1")), "PurchaseGranted")
		expectCrate(state, 3)
		expect.equal(stored(env, COMPANY_A).decorInventory.CandleArch, 3)
		expect.equal(#env.applied, 1)
		expect.equal(#ledgerOf(env).done, 1)
	end)

	t.test("a failed save keeps the pack receipt unprocessed", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		env.companyStore.failCount = 3
		expect.equal(env.monetization:processReceipt(packReceipt("pk1")), "NotProcessedYet")
		expect.equal(#ledgerOf(env).done, 0)
		expect.equal(env.monetization:processReceipt(packReceipt("pk1")), "PurchaseGranted")
		expectCrate(state, 3)
		expect.equal(stored(env, COMPANY_A).decorInventory.CandleStarSled, 3)
		expect.equal(state.purchases.owned.EventDecorPack, 1)
	end)

	t.test("a full crate keeps the pack receipt unprocessed", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		state.decorInventory.CandleArch = 998
		local writes = env.companyStore.writes
		expect.equal(env.monetization:processReceipt(packReceipt("pk1")), "NotProcessedYet")
		expect.equal(state.decorInventory.CandleArch, 998)
		expect.equal(state.decorInventory.CandleMiniFir, nil)
		expect.equal(state.purchases.owned.EventDecorPack, nil)
		expect.equal(env.companyStore.writes, writes)
		expect.equal(ledgerOf(env).pending.pk1.saveId, SAVE_A)
		expect.equal(#env.refused, 1)
		expect.equal(env.refused[1], "EventDecorPack:DecorFull")
		state.decorInventory.CandleArch = 996
		expect.equal(env.monetization:processReceipt(packReceipt("pk1")), "PurchaseGranted")
		expect.equal(state.decorInventory.CandleArch, 999)
		for index = 2, #CANDLE_IDS do
			expect.equal(state.decorInventory[CANDLE_IDS[index]], 3)
		end
		expect.equal(state.purchases.owned.EventDecorPack, 1)
	end)

	t.test("two pack receipts in a race both grant", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		expect.equal(env.monetization:processReceipt(packReceipt("pk1")), "PurchaseGranted")
		expect.equal(env.monetization:processReceipt(packReceipt("pk2")), "PurchaseGranted")
		expectCrate(state, 6)
		expect.equal(state.purchases.owned.EventDecorPack, 2)
		expect.equal(ledgerOf(env).robuxSpent, 58)
	end)

	t.test("event prompts: ComingSoon at ID 0, DecorFull, AlreadyOwned", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		env.monetization:onPlayerJoined(USER)
		local function code(key: string): string?
			return shop(env, USER, "Shop.Prompt", { productKey = key }).errorCode
		end
		-- The shipped ID 0: never prompted.
		local pack = env.config.byKey("EventDecorPack")
		local tree = env.config.byKey("EventTreeCandlelight")
		pack.id = 0
		tree.id = 0
		expect.equal(code("EventDecorPack"), "ComingSoon")
		expect.equal(code("EventTreeCandlelight"), "ComingSoon")
		expect.equal(env.prompts, 0)
		pack.id = IDS.EventDecorPack
		pack.ready = true
		state.decorInventory.CandleMiniFir = 997
		expect.equal(code("EventDecorPack"), "DecorFull")
		expect.equal(env.prompts, 0)
		tree.id = IDS.EventTreeCandlelight
		tree.ready = true
		expect.equal(code("EventTreeCandlelight"), nil)
		expect.equal(env.prompts, 1)
		local info = receipt("et1", IDS.EventTreeCandlelight, 199)
		expect.equal(env.monetization:processReceipt(info), "PurchaseGranted")
		expect.equal(code("EventTreeCandlelight"), "AlreadyOwned")
		expect.equal(env.prompts, 1)
	end)

	-- CM2-SHOPAPPEAL-c: onGranted runs once per real grant, after the ledger finished it.
	t.test("announce once per receipt", function()
		local env = setup()
		play(env, COMPANY_A)
		env.config.byKey("DecorToyTrain").ready = true
		local info = receipt("toast-1", IDS.DecorToyTrain, 99)
		expect.equal(env.monetization:processReceipt(info), "PurchaseGranted")
		expect.equal(#env.granted, 1)
		expect.equal(env.granted[1], "DecorToyTrain")
		-- The Done replay announces nothing.
		expect.equal(env.monetization:processReceipt(info), "PurchaseGranted")
		expect.equal(#env.granted, 1)
	end)

	t.test("announce after a retry", function()
		local env = setup()
		play(env, COMPANY_A)
		env.config.byKey("DecorToyTrain").ready = true
		local info = receipt("toast-1", IDS.DecorToyTrain, 99)
		env.companyStore.failCount = 3
		expect.equal(env.monetization:processReceipt(info), "NotProcessedYet")
		expect.equal(#env.granted, 0)
		expect.equal(env.monetization:processReceipt(info), "PurchaseGranted")
		expect.equal(#env.granted, 1)
		expect.equal(env.granted[1], "DecorToyTrain")
	end)

	t.test("no announce when refused or by hook", function()
		local env = setup()
		local state = play(env, COMPANY_A)
		env.config.byKey("DecorToyTrain").ready = true
		-- A full crate refuses the receipt: no announce until it is granted.
		state.decorInventory.DecorToyTrain = 999
		local info = receipt("deco-1", IDS.DecorToyTrain, 99)
		expect.equal(env.monetization:processReceipt(info), "NotProcessedYet")
		expect.equal(#env.granted, 0)
		state.decorInventory.DecorToyTrain = 998
		expect.equal(env.monetization:processReceipt(info), "PurchaseGranted")
		expect.equal(#env.granted, 1)
		-- The Studio hook path (options set) never announces.
		expect.equal(
			env.monetization:processReceiptByKey(
				"CashPinecone",
				{ PlayerId = USER, ProductId = 0, PurchaseId = "hook-1", CurrencySpent = 19 },
				{ present = true }
			),
			"PurchaseGranted"
		)
		expect.equal(#env.granted, 1)
		-- Filtering is the toast service's job: a cash receipt still calls the hook once.
		expect.equal(env.monetization:processReceipt(receipt("cash-1")), "PurchaseGranted")
		expect.equal(#env.granted, 2)
		expect.equal(env.granted[2], "CashPinecone")

		-- The Other/Applied branch (finished in another save) stays silent.
		local other = setup()
		play(other, COMPANY_A)
		local product = other.config.byKey("CashPinecone")
		expect.equal(
			other.ledger:bind(
				USER,
				{ purchaseId = "r1", productKey = "CashPinecone", saveId = SAVE_A, robux = 29, at = 1 }
			),
			"Bound"
		)
		expect.truthy(other.companies:grantPurchase(COMPANY_A, "r1", product))
		expect.truthy(other.companies:unloadCompany(COMPANY_A))
		play(other, COMPANY_B)
		expect.equal(other.monetization:processReceipt(receipt("r1")), "PurchaseGranted")
		expect.equal(#other.granted, 0)
	end)

	t.test("pass announce once", function()
		local env = setup()
		play(env, COMPANY_A)
		env.monetization:onPassPurchaseFinished(USER, IDS.PassVip, true)
		expect.equal(#env.granted, 1)
		expect.equal(env.granted[1], "PassVip")
		env.monetization:onPassPurchaseFinished(USER, IDS.PassVip, true)
		expect.equal(#env.granted, 1)
		env.monetization:onPassPurchaseFinished(USER, IDS.PassCashX2, false)
		env.monetization:onPassPurchaseFinished(USER, 9999, true)
		expect.equal(#env.granted, 1)
		-- Owned already (join-time check): buying again announces nothing.
		local owner = setup()
		play(owner, COMPANY_A)
		owner.owns[USER .. ":" .. IDS.PassCashX2] = true
		owner.monetization:refreshPasses(USER)
		expect.equal(#owner.granted, 0)
		owner.monetization:onPassPurchaseFinished(USER, IDS.PassCashX2, true)
		expect.equal(#owner.granted, 0)
	end)
end
