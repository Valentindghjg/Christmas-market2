--!strict
-- CM2-SHOPAPPEAL-c: which granted products the server-wide toast announces and the celebration's action.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
	local SocialToast = require(Shared:WaitForChild("SocialToast"))
	local expect = t.expect

	t.test("toastable set", function()
		local toasted = { PremiumDecor = true, SpecialTrees = true, Event = true, Passes = true }
		local checked = 0
		for _, product in ipairs(ShopConfig.Products) do
			if toasted[product.category] then
				checked += 1
				if not SocialToast.toastable(product) then
					error(product.key .. " should be toastable")
				end
			end
		end
		expect.truthy(checked > 0)
		local excluded = { "StarterPack", "BoostCashX2", "BoostRested", "VipGuest" }
		for _, product in ipairs(ShopConfig.Products) do
			if product.category == "Cash" then
				table.insert(excluded, product.key)
			end
		end
		expect.equal(#excluded, 9)
		for _, key in ipairs(excluded) do
			if SocialToast.toastable(ShopConfig.byKey(key)) then
				error(key .. " should not be toastable")
			end
		end
		expect.falsy(SocialToast.toastable(nil))
	end)

	t.test("action", function()
		local function action(key: string): (string?, string?)
			return SocialToast.action(assert(ShopConfig.byKey(key), key))
		end
		local kind, item = action("DecorToyTrain")
		expect.equal(kind, "Place")
		expect.equal(item, "DecorToyTrain")
		kind, item = action("EventDecorPack")
		expect.equal(kind, "Place")
		expect.equal(item, nil)
		kind, item = action("TreeFrostcrown")
		expect.equal(kind, "Order")
		expect.equal(item, "FrostcrownFir")
		kind, item = action("EventTreeStarlight")
		expect.equal(kind, "Order")
		expect.equal(item, "StarlightSpruce")
		kind, item = action("PassVip")
		expect.equal(kind, nil)
		expect.equal(item, nil)
	end)

	t.test("place choice", function()
		local crate = { items = { { id = "DecorToyTrain", count = 1 } }, placed = 0, max = 40 }
		expect.equal(SocialToast.placeChoice(crate, "DecorToyTrain", false), "Place")
		expect.equal(SocialToast.placeChoice(crate, "DecorVillageExpress", false), "Refresh")
		expect.equal(SocialToast.placeChoice(crate, "DecorVillageExpress", true), "Open")
		expect.equal(SocialToast.placeChoice(crate, nil, false), "Open")
		local full = { items = { { id = "DecorToyTrain", count = 1 } }, placed = 40, max = 40 }
		expect.equal(SocialToast.placeChoice(full, "DecorToyTrain", true), "Open")
		local spent = { items = { { id = "DecorToyTrain", count = 0 } }, placed = 0, max = 40 }
		expect.equal(SocialToast.placeChoice(spent, "DecorToyTrain", false), "Refresh")
		expect.equal(SocialToast.placeChoice(nil, "DecorToyTrain", false), "Refresh")
	end)
end
