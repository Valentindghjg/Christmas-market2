--!strict
-- CM2-SHOPVIS: the pure view logic of the Robux shop (tabs, items, honest value maths, ribbons, pictures, layout).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
	local ShopView = require(Shared:WaitForChild("ShopView"))
	local Localization = require(Shared:WaitForChild("Localization"))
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
		expect.equal(
			table.concat(ShopView.tabs(products), ","),
			"Starter,Passes,Cash,Boosts,SpecialTrees,Event,PremiumDecor"
		)
		-- CM2-VIP: the VIP guest is in no tab, section or Soon card.
		for _, section in ipairs(ShopView.sections(products)) do
			for _, entry in ipairs(section.items) do
				expect.truthy(entry.key ~= "VipGuest")
			end
		end
	end)

	t.test("soon items: the not-ready products, Cash in order", function()
		local soon = ShopView.items(products, ShopView.SOON)
		expect.equal(#soon, 0) -- CM2-ROBUXID part B: every listed product has its ID
		expect.equal(
			table.concat(keysOf(ShopView.items(products, "Cash")), ","),
			"CashPinecone,CashSleigh,CashCabin,CashVillage,CashMountain"
		)
	end)

	t.test("base rate: the cheapest Cash product", function()
		local base = ShopView.baseRate(products) :: number
		expect.truthy(math.abs(base - 1200 / 19) < 1e-9)
	end)

	t.test("bonus percents are computed, not typed", function()
		expect.equal(ShopView.bonusPercent(find("CashPinecone"), products), nil)
		expect.equal(ShopView.bonusPercent(find("CashSleigh"), products), nil)
		expect.equal(ShopView.bonusPercent(find("CashCabin"), products), 3)
		expect.equal(ShopView.bonusPercent(find("CashVillage"), products), 7)
		expect.equal(ShopView.bonusPercent(find("CashMountain"), products), 103)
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
		expect.equal(count, 28) -- CM2-VIP: + VipGuest
		local last = 0
		for _, key in ipairs({ "CashPinecone", "CashSleigh", "CashCabin", "CashVillage", "CashMountain" }) do
			local scale = ShopView.picture(key).scale :: number
			expect.truthy(scale > last)
			last = scale
		end
		expect.equal(ShopView.picture("DecorToyTrain").icon, "decorshop")
		expect.equal(ShopView.picture("EventTreeStarlight").icon, "treespruce") -- CM2-EVENTROBUX
		expect.equal(ShopView.picture("EventTreeStarlight").model, "Trees/StarlightSpruce/Large")
		expect.equal(ShopView.picture("EventDecorPack").icon, "adventspecial")
		expect.equal(ShopView.picture("TreeFrostcrown").model, "Trees/FrostcrownFir/Large")
	end)

	t.test("layout: columns and card height", function()
		expect.equal(ShopView.columns(504, false), 3)
		expect.equal(ShopView.columns(100, true), 1)
		expect.equal(ShopView.cardHeight(false), 212) -- CM2-SHOPAPPEAL-b: + the value line
		expect.equal(ShopView.cardHeight(true), 146)
	end)

	-- CM2-SHOPAPPEAL-b A4: the PremiumDecor "+X% customers" badge sits in the empty perk row, clear of the picture.
	t.test("decor badge in the perk row", function()
		local L = ShopView.Layout
		for _, c in ipairs({ false, true }) do
			local picture = if c then L.compactPicture else L.picture
			local name = if c then L.compactName else L.name
			local perk = if c then L.compactPerk else L.perk
			local bottom, h = ShopView.decorBadgeRow(c, 30)
			local top = bottom - h
			expect.truthy(top >= picture + name)
			expect.truthy(bottom <= picture + name + perk)
			if c then
				expect.equal(bottom, 74)
				expect.equal(h, 14)
			else
				expect.equal(bottom, 135)
				expect.equal(h, 30)
			end
		end
	end)

	-- CM2-SHOPAPPEAL-b: the 15 Batch 17 products get art_product_<Key>, icon and model kept.
	t.test("product art: the 15 Batch 17 keys", function()
		expect.equal(#ShopView.ProductArt, 15)
		for _, key in ipairs(ShopView.ProductArt) do
			expect.truthy(find(key) ~= nil)
			local info = ShopView.picture(key)
			expect.equal(info.art, "art_product_" .. key)
			expect.equal(type(info.icon), "string")
		end
		expect.equal(ShopView.picture("TreeFrostcrown").model, "Trees/FrostcrownFir/Large")
		expect.equal(ShopView.picture("CashPinecone").art, "art_cash_pinecone")
		expect.equal(ShopView.picture("VipGuest").art, nil)
	end)

	t.test("sections: order and contents", function()
		local sections = ShopView.sections(products)
		local ids = {}
		for _, section in ipairs(sections) do
			table.insert(ids, section.id)
			expect.equal(
				table.concat(keysOf(section.items), ","),
				table.concat(keysOf(ShopView.items(products, section.id)), ",")
			)
			expect.truthy(Localization.get("en", "shopCategory" .. section.id) ~= "shopCategory" .. section.id)
		end
		expect.equal(table.concat(ids, ","), "Starter,Passes,Cash,Boosts,SpecialTrees,Event,PremiumDecor")
		expect.equal(table.concat(keysOf(sections[1].items), ","), "StarterPack")
		expect.equal(#sections[#sections].items, 9) -- PremiumDecor last, no Soon section (CM2-ROBUXID part B)
	end)

	t.test("activeSection: the header in view, the last at the end", function()
		local tops = { 0, 200, 600, 900, 1100 }
		expect.equal(ShopView.activeSection(tops, 0, 1500, 30), 1)
		expect.equal(ShopView.activeSection(tops, 171, 1500, 30), 2)
		expect.equal(ShopView.activeSection(tops, 169, 1500, 30), 1)
		expect.equal(ShopView.activeSection(tops, 950, 1500, 30), 4)
		expect.equal(ShopView.activeSection(tops, 1499, 1500, 30), 5)
		expect.equal(ShopView.activeSection({}, 0, 0, 30), 1)
		expect.equal(ShopView.activeSection(tops, 0, 0, 30), 1)
	end)

	t.test("jumpTarget: whole pixels inside the canvas", function()
		expect.equal(ShopView.jumpTarget(600.7, 1500), 600)
		expect.equal(ShopView.jumpTarget(-4, 1500), 0)
		expect.equal(ShopView.jumpTarget(1600, 1500), 1500)
		expect.equal(ShopView.jumpTarget(50, -10), 0)
	end)
end
