--!strict
-- CM2-46a: the schema-17 purchases record of a company save.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Purchases = require(Shared:WaitForChild("Purchases"))
	local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
	local expect = t.expect

	local function fresh()
		return BusinessState.new("save:42_" .. string.rep("0a", 8), 42)
	end

	t.test("validates the purchases record", function()
		local state = fresh()
		expect.truthy(Purchases.isValid(state))
		expect.truthy(BusinessState.validate(state))
		local mutations = {
			function(s)
				s.purchases.receipts = { "" }
			end,
			function(s)
				s.purchases.receipts = { 7 }
			end,
			function(s)
				s.purchases.receipts = { string.rep("x", 65) }
			end,
			function(s)
				for index = 1, ShopConfig.MaxSaveReceipts + 1 do
					s.purchases.receipts[index] = "receipt-" .. index
				end
			end,
			function(s)
				s.purchases.owned.CashPinecone = 0
			end,
			function(s)
				s.purchases.owned["bad key"] = 1
			end,
			function(s)
				s.purchases.boosts.CashX2 = ShopConfig.BoostHardCapSeconds + 1
			end,
			function(s)
				s.purchases.boosts.Other = 0
			end,
			function(s)
				s.purchases = nil
			end,
		}
		for _, mutate in ipairs(mutations) do
			local broken = fresh()
			mutate(broken)
			expect.falsy(Purchases.isValid(broken))
			expect.falsy(BusinessState.validate(broken))
		end
	end)

	t.test("applies a grant once per purchase id", function()
		local state = fresh()
		local cash, reputation = state.cash, state.reputation
		local starter = ShopConfig.byKey("StarterPack") :: any
		expect.falsy(Purchases.hasReceipt(state, "receipt-1"))
		local applied = Purchases.apply(state, starter, "receipt-1")
		expect.equal(applied.cash, 20000)
		expect.equal(applied.reputation, 750)
		expect.equal(state.cash, cash + 20000)
		expect.equal(state.reputation, reputation + 750)
		expect.equal(state.purchases.owned.StarterPack, 1)
		expect.truthy(Purchases.hasReceipt(state, "receipt-1"))
		expect.falsy(Purchases.hasReceipt(state, "receipt-2"))
		expect.truthy(BusinessState.validate(state))
	end)

	-- CM2-RECEIPTCAP: a receipt never cuts the boost; the save bound is BoostHardCapSeconds.
	t.test("grants boost over the soft cap and trims receipts", function()
		local state = fresh()
		local boost = ShopConfig.byKey("BoostCashX2") :: any
		for index = 1, 13 do
			local applied = Purchases.apply(state, boost, "boost-" .. index)
			expect.equal(applied.boostSeconds, 1800)
		end
		expect.equal(state.purchases.boosts.CashX2, 23400)
		expect.truthy(Purchases.isValid(state))
		for index = 1, ShopConfig.MaxSaveReceipts + 5 do
			table.insert(state.purchases.receipts, "extra-" .. index)
		end
		state.purchases.boosts.CashX2 = 99999
		Purchases.normalize(state)
		expect.equal(#state.purchases.receipts, 100)
		expect.equal(state.purchases.receipts[100], "extra-" .. (ShopConfig.MaxSaveReceipts + 5))
		-- 13 boost receipts + 105 extra: the 18 oldest (boost-1..13, extra-1..5) are dropped.
		expect.equal(state.purchases.receipts[1], "extra-6")
		expect.equal(state.purchases.boosts.CashX2, 57600)
		expect.truthy(Purchases.isValid(state))
	end)

	-- CM2-RECEIPTCAP: fits refuses a grant only where the full value would break a save bound.
	t.test("fits refuses only what breaks the save", function()
		expect.equal(ShopConfig.BoostHardCapSeconds, 57600)
		local boost = ShopConfig.byKey("BoostCashX2") :: ShopConfig.Product
		local vipProduct = ShopConfig.byKey("VipGuest") :: ShopConfig.Product
		local state = fresh()
		state.purchases.boosts.CashX2 = 55800
		expect.equal(Purchases.fits(state, boost), true)
		state.purchases.boosts.CashX2 = 55801
		local fits, code = Purchases.fits(state, boost)
		expect.equal(fits, false)
		expect.equal(code, "BoostFull")
		state.purchases.vipGuests = 19
		expect.equal(Purchases.fits(state, vipProduct), true)
		state.purchases.vipGuests = 20
		local vipFits, vipCode = Purchases.fits(state, vipProduct)
		expect.equal(vipFits, false)
		expect.equal(vipCode, "VipFull")
		for _, key in ipairs({ "StarterPack", "CashMountain", "BoostRested" }) do
			local product = ShopConfig.byKey(key) :: ShopConfig.Product
			for _, full in ipairs({ { 0, 0 }, { 57600, 20 } }) do
				local other = fresh()
				other.purchases.boosts.CashX2 = full[1]
				other.purchases.vipGuests = full[2]
				expect.equal(Purchases.fits(other, product), true)
			end
		end
	end)

	t.test("fully rests every role", function()
		local state = fresh()
		for _, role in ipairs(GameConfig.Staff.Roles) do
			state.staffEnergy[role] = 10
		end
		local applied = Purchases.apply(state, ShopConfig.byKey("BoostRested") :: any, "rest-1")
		expect.truthy(applied.rested)
		for _, role in ipairs(GameConfig.Staff.Roles) do
			expect.equal(state.staffEnergy[role], 100)
		end
	end)

	t.test("stores products without an effect as owned only", function()
		local state = fresh()
		local cash, reputation = state.cash, state.reputation
		-- CM2-EVENTROBUX: no catalog product keeps grant {}; a local product without an effect.
		local unknown = {
			key = "Unknown1",
			category = "Starter",
			kind = "Product",
			id = 0,
			price = 1,
			ready = false,
			perPlayer = false,
			grant = {},
		}
		local applied = Purchases.apply(state, unknown :: any, "pack-1")
		expect.equal(applied.cash, 0)
		expect.equal(applied.reputation, 0)
		expect.equal(applied.decor, 0)
		expect.equal(state.cash, cash)
		expect.equal(state.reputation, reputation)
		expect.equal(state.purchases.owned.Unknown1, 1)
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("multiplies sale cash by pass and boost", function()
		local state = fresh()
		local pass = { cashX2 = true, reputationX2 = false, instantDelivery = false, vip = false }
		expect.equal(Purchases.cashMultiplier(state, Purchases.NO_PERKS), 1)
		expect.equal(Purchases.cashMultiplier(state, pass), 2)
		state.purchases.boosts.CashX2 = 7
		expect.equal(Purchases.cashMultiplier(state, Purchases.NO_PERKS), 2)
		expect.equal(Purchases.cashMultiplier(state, pass), 4)
		Purchases.tick(state, 5)
		expect.equal(state.purchases.boosts.CashX2, 2)
		Purchases.tick(state, 5)
		expect.equal(state.purchases.boosts.CashX2, 0)
		expect.equal(Purchases.cashMultiplier(state, Purchases.NO_PERKS), 1)
	end)
	-- CM2-VIP: the pending paid VIP guests (purchases.vipGuests).
	t.test("a VIP grant adds one pending VIP", function()
		local state = fresh()
		local product = ShopConfig.byKey("VipGuest") :: ShopConfig.Product
		expect.equal(Purchases.vipPending(state), 0)
		expect.falsy(Purchases.hasReceipt(state, "vip-1"))
		local applied = Purchases.apply(state, product, "vip-1")
		expect.equal(applied.vipGuest, 1)
		expect.equal(applied.cash, 0)
		expect.equal(Purchases.vipPending(state), 1)
		expect.truthy(Purchases.hasReceipt(state, "vip-1"))
		local cap = GameConfig.VipGuest.PendingCap
		expect.equal(cap, 20)
		for index = 2, cap do
			Purchases.apply(state, product, "vip-" .. index)
		end
		expect.equal(Purchases.vipPending(state), cap)
		expect.truthy(Purchases.isValid(state))
		-- CM2-RECEIPTCAP: at the cap the grant does not fit; apply is never called to cut it.
		local fits, code = Purchases.fits(state, product)
		expect.equal(fits, false)
		expect.equal(code, "VipFull")
	end)

	t.test("vipGuests validates and loads without it", function()
		local state = fresh()
		expect.equal(state.purchases.vipGuests, nil)
		expect.truthy(Purchases.isValid(state))
		for _, bad in ipairs({ -1, 21, 1.5, "2" :: any }) do
			local broken = fresh()
			broken.purchases.vipGuests = bad
			expect.falsy(Purchases.isValid(broken))
		end
		local ok = fresh()
		ok.purchases.vipGuests = 20
		expect.truthy(Purchases.isValid(ok))
		local high = fresh()
		high.purchases.vipGuests = 25
		Purchases.normalize(high)
		expect.equal(high.purchases.vipGuests, 20)
		local low = fresh()
		low.purchases.vipGuests = -3
		Purchases.normalize(low)
		expect.equal(low.purchases.vipGuests, 0)
	end)

	-- CM2-DECORECON-b: a premium decor receipt puts one item into the save's decor crate.
	t.test("premium decor grant", function()
		local state = fresh()
		local cash = state.cash
		local product = ShopConfig.byKey("DecorToyTrain") :: ShopConfig.Product
		local applied = Purchases.apply(state, product, "decor-train-1")
		expect.equal(state.decorInventory.DecorToyTrain, 1)
		expect.equal(applied.decor, 1)
		expect.equal(Purchases.fits(state, product), true)
		expect.equal(state.cash, cash)
		expect.truthy(Purchases.hasReceipt(state, "decor-train-1"))
		expect.truthy(BusinessState.validate(state))
		state.decorInventory.DecorToyTrain = GameConfig.Advent.DecorMaxCount
		local fitsFull, fullCode = Purchases.fits(state, product)
		expect.equal(fitsFull, false)
		expect.equal(fullCode, "DecorFull")
		local full = Purchases.apply(state, product, "decor-train-2")
		expect.equal(state.decorInventory.DecorToyTrain, 999)
		expect.equal(full.decor, 0)
		local plain = fresh()
		local stray: ShopConfig.Product = table.clone(product)
		stray.grant = { decor = "MarketGiftPile" }
		expect.equal(Purchases.fits(plain, stray), true)
		local none = Purchases.apply(plain, stray, "decor-stray-1")
		expect.equal(plain.decorInventory.MarketGiftPile, nil)
		expect.equal(none.decor, 0)
	end)

	t.test("consumeVip uses one pending", function()
		local state = fresh()
		state.purchases.vipGuests = 1
		expect.truthy(Purchases.consumeVip(state))
		expect.equal(Purchases.vipPending(state), 0)
		expect.falsy(Purchases.consumeVip(state))
		expect.equal(Purchases.vipPending(state), 0)
	end)

	-- CM2-REBIRTH RB8: the rebirth bonus is one more factor of the sale multiplier.
	t.test("multiplier stacks", function()
		local state = fresh()
		local pass = { cashX2 = true, reputationX2 = false, instantDelivery = false, vip = false }
		state.rebirth.count = 1
		expect.equal(Purchases.cashMultiplier(state, Purchases.NO_PERKS), 1.5)
		state.purchases.boosts.CashX2 = 60
		expect.equal(Purchases.cashMultiplier(state, pass), 6)
		state.rebirth.count = 10
		expect.equal(Purchases.cashMultiplier(state, pass), 24)
	end)

	-- CM2-REBIRTH RB4: cash from a receipt counts as paid cash; a product without cash adds nothing.
	t.test("apply notes paid cash", function()
		local state = fresh()
		local cash = state.cash
		Purchases.apply(state, ShopConfig.byKey("CashPinecone") :: ShopConfig.Product, "rb-1")
		expect.equal(state.cash, cash + 1200)
		expect.equal(state.rebirth.paidCash, 1200)
		Purchases.apply(state, ShopConfig.byKey("BoostCashX2") :: ShopConfig.Product, "rb-2")
		expect.equal(state.rebirth.paidCash, 1200)
		expect.equal(state.cash, cash + 1200)
	end)

	-- CM2-EVENTROBUX E4, E5: the event decor pack adds its set whole or not at all.
	t.test("event decor pack grant and fit", function()
		local state = fresh()
		local cash = state.cash
		local product = ShopConfig.byKey("EventDecorPack") :: ShopConfig.Product
		local ids = { "CandleArch", "CandleLanternPost", "CandleWreathStand", "CandleMiniFir", "CandleStarSled" }
		expect.equal(Purchases.fits(state, product), true)
		local applied = Purchases.apply(state, product, "pack-1")
		for _, id in ipairs(ids) do
			expect.equal(state.decorInventory[id], 3)
		end
		expect.equal(applied.decor, 15)
		expect.equal(state.cash, cash)
		expect.truthy(BusinessState.validate(state))
		local edge = fresh()
		edge.decorInventory.CandleArch = 996
		expect.equal(Purchases.fits(edge, product), true)
		edge.decorInventory.CandleArch = 997
		local fitsFull, fullCode = Purchases.fits(edge, product)
		expect.equal(fitsFull, false)
		expect.equal(fullCode, "DecorFull")
		for _, bad in ipairs({ { id = "NotADecor", count = 3 }, { id = "CandleArch", count = 0 } }) do
			local plain = fresh()
			local stray: ShopConfig.Product = table.clone(product)
			stray.grant = { decorSet = { bad } }
			expect.equal(Purchases.fits(plain, stray), true)
			local none = Purchases.apply(plain, stray, "pack-stray")
			expect.equal(plain.decorInventory.NotADecor, nil)
			expect.equal(plain.decorInventory.CandleArch, nil)
			expect.equal(none.decor, 0)
		end
	end)
end
