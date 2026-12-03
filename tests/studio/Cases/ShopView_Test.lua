--!strict
-- CM2-SHOPVIS: the pure view logic of the Robux shop (tabs, items, honest value maths, ribbons, pictures, layout).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
	local ShopView = require(Shared:WaitForChild("ShopView"))
	local expect = t.expect
	local products = ShopConfig.Products

	local function keysOf(list: { ShopConfig.Product }): { string }
		local keys = {}
		for _, entry in ipairs(list) do
			table.insert(keys, entry.key)
		end
		return keys
	end

	local function find(key: string): ShopConfig.Product
		return ShopConfig.byKey(key) :: ShopConfig.Product
	end

	t.test("tabs: ready categories in order, then Soon", function()
		expect.equal(table.concat(ShopView.tabs(products), ","), "Starter,Passes,Cash,Boosts,Soon")
	end)

	t.test("soon items: the not-ready products, Cash in order", function()
		local soon = ShopView.items(products, ShopView.SOON)
		expect.equal(#soon, 15)
		expect.equal(soon[1].key, "TreeFrostcrown")
		expect.equal(
			table.concat(keysOf(ShopView.items(products, "Cash")), ","),
			"CashPinecone,CashSleigh,CashCabin,CashVillage,CashMountain"
		)
	end)

	t.test("base rate: the cheapest Cash product", function()
		local base = ShopView.baseRate(products) :: number
		expect.truthy(math.abs(base - 1200 / 29) < 1e-9)
	end)

	t.test("bonus percents are computed, not typed", function()
		expect.equal(ShopView.bonusPercent(find("CashPinecone"), products), nil)
		expect.equal(ShopView.bonusPercent(find("CashSleigh"), products), 22)
		expect.equal(ShopView.bonusPercent(find("CashCabin"), products), 26)
		expect.equal(ShopView.bonusPercent(find("CashVillage"), products), 37)
		expect.equal(ShopView.bonusPercent(find("CashMountain"), products), 45)
		expect.equal(ShopView.bonusPercent(find("PassCashX2"), products), nil)
	end)

	t.test("best value follows the numbers", function()
		expect.equal(ShopView.bestValueKey(products), "CashMountain")
		local copy: { ShopConfig.Product } = {}
		for _, entry in ipairs(products) do
			local clone = table.clone(entry)
			if entry.key == "CashSleigh" then
				clone.grant = { cash = 999999 }
			end
			table.insert(copy, clone)
		end
		expect.equal(ShopView.bestValueKey(copy), "CashSleigh")
	end)

	t.test("starter multiple", function()
		expect.equal(ShopView.starterMultiple(products), 6)
	end)

	t.test("badges", function()
		expect.equal(ShopView.badge(find("StarterPack"), products), "OneTime")
		expect.equal(ShopView.badge(find("CashMountain"), products), "BestValue")
		expect.equal(ShopView.badge(find("PassCashX2"), products), "OurPick")
		expect.equal(ShopView.badge(find("CashSleigh"), products), nil)
	end)

	t.test("pictures: every product has an icon, Cash scales rise", function()
		local count = 0
		for _, entry in ipairs(products) do
			count += 1
			expect.equal(type(ShopView.picture(entry.key).icon), "string")
		end
		expect.equal(count, 27)
		local last = 0
		for _, key in ipairs({ "CashPinecone", "CashSleigh", "CashCabin", "CashVillage", "CashMountain" }) do
			local scale = ShopView.picture(key).scale :: number
			expect.truthy(scale > last)
			last = scale
		end
		expect.equal(ShopView.picture("DecorToyTrain").icon, "decorshop")
		expect.equal(ShopView.picture("EventTreeStarlight").icon, "adventspecial")
		expect.equal(ShopView.picture("TreeFrostcrown").model, "Trees/FrostcrownFir/Large")
	end)

	t.test("layout: columns and card height", function()
		expect.equal(ShopView.columns(504, false), 3)
		expect.equal(ShopView.columns(100, true), 1)
		expect.equal(ShopView.cardHeight(false), 192)
		expect.equal(ShopView.cardHeight(true), 130)
	end)
end
