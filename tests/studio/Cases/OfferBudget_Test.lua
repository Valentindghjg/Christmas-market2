--!strict
-- CM2-SHOPAPPEAL-a: the pure offer budget (allow, note, markShown, mute, notePurchase) and the product pick.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local OfferBudget = require(Shared:WaitForChild("OfferBudget"))
	local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
	local ShopView = require(Shared:WaitForChild("ShopView"))
	local expect = t.expect

	local cfg = ShopConfig.Offer
	local T = 10000

	local function all(_key: string): boolean
		return true
	end

	local function only(keys: { string }): (string) -> boolean
		return function(key: string): boolean
			return table.find(keys, key) ~= nil
		end
	end

	local function except(keys: { string }): (string) -> boolean
		return function(key: string): boolean
			return table.find(keys, key) == nil
		end
	end

	t.test("allow order", function()
		-- Each reason alone.
		local muted = OfferBudget.new()
		OfferBudget.mute(muted, "Rotation")
		expect.equal(OfferBudget.allow(muted, "Rotation", T, cfg), "OfferMuted")
		local once = OfferBudget.new()
		once.once.OrderList = true
		expect.equal(OfferBudget.allow(once, "OrderList", T, cfg), "OfferOnce")
		expect.equal(OfferBudget.allow(OfferBudget.new(), "Tired", T, cfg), "OfferNoMoment")
		local bought = OfferBudget.new()
		OfferBudget.notePurchase(bought, T)
		expect.equal(OfferBudget.allow(bought, "Rotation", T + 1, cfg), "OfferAfterPurchase")
		local shown = OfferBudget.new()
		OfferBudget.markShown(shown, "Rotation", "CashPinecone", T)
		expect.equal(OfferBudget.allow(shown, "Rotation", T + 1, cfg), "OfferBudget")
		-- Clear: nil.
		expect.equal(OfferBudget.allow(OfferBudget.new(), "Rotation", T, cfg), nil)
		expect.equal(OfferBudget.allow(OfferBudget.new(), "OrderList", T, cfg), nil)
		-- The first failing reason wins.
		local every = OfferBudget.new()
		OfferBudget.notePurchase(every, T)
		every.lastShownAt = T
		every.once.Starter = true
		expect.equal(OfferBudget.allow(every, "Starter", T, cfg), "OfferOnce")
		OfferBudget.mute(every, "Starter")
		expect.equal(OfferBudget.allow(every, "Starter", T, cfg), "OfferMuted")
		expect.equal(OfferBudget.allow(every, "Busy", T, cfg), "OfferNoMoment")
		every.pending.Busy = T
		expect.equal(OfferBudget.allow(every, "Busy", T, cfg), "OfferAfterPurchase")
		expect.equal(OfferBudget.allow(every, "Busy", T + 60, cfg), "OfferNoMoment")
		every.pending.Busy = T + 60
		expect.equal(OfferBudget.allow(every, "Busy", T + 60, cfg), "OfferBudget")
		expect.equal(OfferBudget.allow(every, "Busy", T + 240, cfg), "OfferNoMoment")
		every.pending.Busy = T + 240
		expect.equal(OfferBudget.allow(every, "Busy", T + 240, cfg), nil)
		-- Trigger sets.
		expect.truthy(OfferBudget.isServerTrigger("Shortfall"))
		expect.truthy(OfferBudget.isServerTrigger("Starter"))
		expect.falsy(OfferBudget.isServerTrigger("OrderList"))
		expect.falsy(OfferBudget.isServerTrigger("Rotation"))
		expect.truthy(OfferBudget.isTrigger("Rotation"))
		expect.falsy(OfferBudget.isTrigger("Grant"))
		expect.falsy(OfferBudget.isTrigger(nil))
	end)

	t.test("windows", function()
		local s = OfferBudget.new()
		OfferBudget.markShown(s, "OrderList", "TreeFrostcrown", T)
		expect.equal(OfferBudget.allow(s, "Shortfall", T + 239, cfg), "OfferNoMoment")
		s.pending.Shortfall = T + 239
		expect.equal(OfferBudget.allow(s, "Shortfall", T + 239, cfg), "OfferBudget")
		s.pending.Shortfall = T + 240
		expect.equal(OfferBudget.allow(s, "Shortfall", T + 240, cfg), nil)
		expect.equal(OfferBudget.allow(s, "Rotation", T + 240, cfg), "OfferBudget")
		expect.equal(OfferBudget.allow(s, "Rotation", T + 299, cfg), "OfferBudget")
		expect.equal(OfferBudget.allow(s, "Rotation", T + 300, cfg), nil)
		expect.equal(cfg.budgetSeconds, 240)
		expect.equal(cfg.rotationSeconds, 300)
	end)

	t.test("two triggers", function()
		local s = OfferBudget.new()
		expect.truthy(OfferBudget.note(s, "Tired", T, cfg))
		expect.equal(OfferBudget.allow(s, "Tired", T, cfg), nil)
		OfferBudget.markShown(s, "Tired", "BoostRested", T)
		expect.equal(s.pending.Tired, nil)
		expect.truthy(OfferBudget.note(s, "Busy", T + 60, cfg))
		expect.equal(OfferBudget.allow(s, "Busy", T + 60, cfg), "OfferBudget")
	end)

	t.test("purchase", function()
		local s = OfferBudget.new()
		OfferBudget.notePurchase(s, T)
		expect.equal(OfferBudget.allow(s, "Rotation", T + 59, cfg), "OfferAfterPurchase")
		expect.equal(OfferBudget.allow(s, "Rotation", T + 60, cfg), nil)
		expect.equal(cfg.afterPurchaseSeconds, 60)
	end)

	t.test("mute and once", function()
		local s = OfferBudget.new()
		expect.truthy(OfferBudget.note(s, "Starter", T, cfg))
		expect.equal(OfferBudget.allow(s, "Starter", T, cfg), nil)
		OfferBudget.markShown(s, "Starter", "StarterPack", T)
		expect.truthy(s.once.Starter)
		-- A second Starter moment: never noted again this session.
		expect.falsy(OfferBudget.note(s, "Starter", T + 1000, cfg))
		expect.equal(OfferBudget.allow(s, "Starter", T + 1000, cfg), "OfferOnce")
		-- Not now mutes; a muted trigger is never noted.
		OfferBudget.mute(s, "Tired")
		expect.equal(OfferBudget.allow(s, "Tired", T + 1000, cfg), "OfferMuted")
		expect.falsy(OfferBudget.note(s, "Tired", T + 1000, cfg))
		expect.equal(s.pending.Tired, nil)
		-- Rotation is not once.
		OfferBudget.markShown(s, "Rotation", "CashPinecone", T + 1000)
		expect.falsy(s.once.Rotation)
		expect.equal(s.rotationKey, "CashPinecone")
	end)

	t.test("pending", function()
		local s = OfferBudget.new()
		expect.equal(OfferBudget.allow(s, "Busy", T, cfg), "OfferNoMoment")
		expect.truthy(OfferBudget.note(s, "Busy", T, cfg))
		expect.equal(s.pending.Busy, T)
		-- Debounced while the moment is younger than pendingSeconds.
		expect.falsy(OfferBudget.note(s, "Busy", T + 1, cfg))
		expect.falsy(OfferBudget.note(s, "Busy", T + 29, cfg))
		expect.equal(s.pending.Busy, T)
		expect.equal(OfferBudget.allow(s, "Busy", T + 30, cfg), nil)
		-- The moment lapses after 30 s.
		expect.equal(OfferBudget.allow(s, "Busy", T + 31, cfg), "OfferNoMoment")
		expect.truthy(OfferBudget.note(s, "Busy", T + 31, cfg))
		expect.equal(s.pending.Busy, T + 31)
		expect.equal(cfg.pendingSeconds, 30)
		-- A client trigger needs no moment, so the server never notes one.
		expect.falsy(OfferBudget.note(s, "Rotation", T, cfg))
	end)

	-- Amendment 1: the pack follows the save's HQ level.
	t.test("pick Shortfall", function()
		local products = ShopConfig.Products
		local function pick(hq: number, offerable: ((string) -> boolean)?): string?
			return OfferBudget.pick("Shortfall", products, offerable or all, hq, nil)
		end
		expect.equal(pick(1), "CashPinecone")
		expect.equal(pick(2), "CashSleigh")
		expect.equal(pick(3), "CashCabin")
		local best = ShopView.bestValueKey(products)
		expect.equal(best, "CashMountain")
		expect.equal(pick(4), best)
		expect.equal(pick(6), best)
		expect.equal(pick(0), "CashPinecone")
		local missing: number? = nil
		expect.equal(pick(missing or 1), "CashPinecone")
		expect.equal(pick(2, except({ "CashSleigh" })), "CashPinecone")
		expect.equal(pick(4, except({ "CashMountain" })), "CashPinecone")
		expect.equal(pick(1, except({ "CashPinecone", "CashSleigh" })), "CashCabin")
		expect.equal(pick(2, only({ "StarterPack", "BoostCashX2" })), nil)
	end)

	t.test("pick fixed", function()
		local products = ShopConfig.Products
		expect.equal(OfferBudget.pick("Busy", products, all, 1, nil), "BoostCashX2")
		expect.equal(OfferBudget.pick("Tired", products, all, 1, nil), "BoostRested")
		expect.equal(OfferBudget.pick("Starter", products, all, 1, nil), "StarterPack")
		expect.equal(OfferBudget.pick("OrderList", products, all, 1, nil), "TreeFrostcrown")
		expect.equal(
			OfferBudget.pick("OrderList", products, except({ "TreeFrostcrown", "TreeHollyberry" }), 1, nil),
			"EventTreeCandlelight"
		)
		local none = only({})
		expect.equal(OfferBudget.pick("Busy", products, none, 1, nil), nil)
		expect.equal(OfferBudget.pick("Tired", products, none, 1, nil), nil)
		expect.equal(OfferBudget.pick("Starter", products, none, 1, nil), nil)
		expect.equal(OfferBudget.pick("OrderList", products, none, 1, nil), nil)
		expect.equal(OfferBudget.pick("Grant", products, all, 1, nil), nil)
	end)

	t.test("pick Rotation", function()
		local products = ShopConfig.Products
		expect.equal(OfferBudget.pick("Rotation", products, all, 1, nil), products[1].key)
		local last = products[#products]
		expect.equal(last.key, "VipGuest")
		local beforeLast = products[#products - 1].key
		-- Wraps after the last non-VIP key; the VIP guest is never offered.
		expect.equal(OfferBudget.pick("Rotation", products, all, 1, beforeLast), products[1].key)
		local key: string? = nil
		for _ = 1, #products + 2 do
			key = OfferBudget.pick("Rotation", products, all, 1, key)
			expect.truthy(key ~= nil and key ~= "VipGuest")
		end
		-- Only offerable keys take turns.
		local cash = only({ "CashPinecone", "CashSleigh", "VipGuest" })
		expect.equal(OfferBudget.pick("Rotation", products, cash, 1, "CashPinecone"), "CashSleigh")
		expect.equal(OfferBudget.pick("Rotation", products, cash, 1, "CashSleigh"), "CashPinecone")
		expect.equal(OfferBudget.pick("Rotation", products, only({ "VipGuest" }), 1, nil), nil)
	end)
end
