--!strict
-- CM2-46a: the Robux shop products of the reference, all with empty IDs.
return function(t)
	local ShopConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ShopConfig"))
	local expect = t.expect

	local ORDER = {
		"StarterPack",
		"PassCashX2",
		"PassReputationX2",
		"PassInstantDelivery",
		"PassVip",
		"CashPinecone",
		"CashSleigh",
		"CashCabin",
		"CashVillage",
		"CashMountain",
		"BoostCashX2",
		"BoostRested",
		"TreeFrostcrown",
		"TreeHollyberry",
		"EventTreeCandlelight",
		"EventTreeStarlight",
		"EventTreeSnowberry",
		"EventDecorPack",
		"DecorLanternBoardwalk",
		"DecorFarmTruck",
		"DecorSnowGlobe",
		"DecorWorkshopElf",
		"DecorToyTrain",
		"DecorSnowMaker",
		"DecorFatherChristmas",
		"DecorPhotoCorner",
		"DecorVillageExpress",
		"VipGuest", -- CM2-VIP
	}

	local PRICES = {
		StarterPack = 49, -- CM2-PRICES (OWNER DECIDED 2026-12-04)
		PassCashX2 = 99,
		PassReputationX2 = 79,
		PassInstantDelivery = 149,
		PassVip = 199,
		CashPinecone = 19,
		CashSleigh = 79,
		CashCabin = 199,
		CashVillage = 499,
		CashMountain = 699,
		BoostCashX2 = 9,
		BoostRested = 5,
		TreeFrostcrown = 149,
		TreeHollyberry = 149,
		EventTreeCandlelight = 199,
		EventTreeStarlight = 199,
		EventTreeSnowberry = 199,
		EventDecorPack = 29,
		DecorLanternBoardwalk = 49,
		DecorFarmTruck = 75,
		DecorSnowGlobe = 79,
		DecorWorkshopElf = 79,
		DecorToyTrain = 99,
		DecorSnowMaker = 99,
		DecorFatherChristmas = 99,
		DecorPhotoCorner = 129,
		DecorVillageExpress = 149,
		VipGuest = 5, -- CM2-VIP (OWNER DECIDED 2026-12-03)
	}

	t.test("lists every product once with a known category and kind", function()
		expect.equal(#ShopConfig.Products, 28)
		local seen = {}
		for index, product in ipairs(ShopConfig.Products) do
			expect.equal(product.key, ORDER[index])
			expect.falsy(seen[product.key])
			seen[product.key] = true
			expect.truthy(ShopConfig.isKey(product.key))
			-- CM2-VIP: category VipGuest is in no shop tab (bought at the VIP's prompt only).
			expect.truthy(product.category == "VipGuest" or table.find(ShopConfig.Categories, product.category) ~= nil)
			expect.truthy(product.kind == "Pass" or product.kind == "Product")
			expect.equal(ShopConfig.byKey(product.key), product)
			if product.kind == "Pass" then
				expect.truthy(table.find(ShopConfig.PerkFields, product.perk) ~= nil)
				expect.equal(product.grant, nil)
				expect.equal(product.category, "Passes")
			else
				expect.equal(product.perk, nil)
				expect.equal(type(product.grant), "table")
			end
		end
		expect.falsy(ShopConfig.isKey("1Bad"))
		expect.falsy(ShopConfig.isKey("Bad-Key"))
		expect.falsy(ShopConfig.isKey(string.rep("a", 33)))
		expect.falsy(ShopConfig.isKey(7))
		expect.equal(ShopConfig.byKey("Nope"), nil)
	end)

	t.test("carries the created IDs and leaves the other products at 0", function()
		local IDS = {
			StarterPack = 3735805319,
			PassCashX2 = 2101828296,
			PassReputationX2 = 2099729097,
			PassInstantDelivery = 2099165138,
			PassVip = 2098973055,
			CashPinecone = 3735805373,
			CashSleigh = 3735805396,
			CashCabin = 3735805416,
			CashVillage = 3735805452,
			CashMountain = 3735805469,
			BoostCashX2 = 3735805526,
			BoostRested = 3735805549,
			VipGuest = 3739643915, -- CM2-VIPID
			TreeFrostcrown = 3740076988, -- CM2-ROBUXID (owner 2026-12-05)
			TreeHollyberry = 3740077120,
			EventTreeCandlelight = 3740077239,
			EventTreeStarlight = 3740077353,
			EventTreeSnowberry = 3740077450,
			EventDecorPack = 3740077550,
			DecorLanternBoardwalk = 3740064093, -- CM2-DECORECON-ID
			DecorFarmTruck = 3740064279,
			DecorSnowGlobe = 3740064413,
			DecorWorkshopElf = 3740064519,
			DecorToyTrain = 3740064611,
			DecorSnowMaker = 3740064789,
			DecorFatherChristmas = 3740064877,
			DecorPhotoCorner = 3740064984,
			DecorVillageExpress = 3740065083,
		}
		for _, product in ipairs(ShopConfig.Products) do
			expect.equal(product.id, IDS[product.key] or 0)
			local found = if product.kind == "Pass"
				then ShopConfig.byPassId(product.id)
				else ShopConfig.byProductId(product.id)
			if IDS[product.key] then
				expect.equal(found, product)
			end
		end
		expect.equal(ShopConfig.byProductId(0), nil)
		expect.equal(ShopConfig.byPassId(0), nil)
	end)

	t.test("marks only products with a working effect as ready", function()
		for index, product in ipairs(ShopConfig.Products) do
			expect.equal(
				product.ready,
				index <= 12
					or product.key == "VipGuest"
					or product.category == "PremiumDecor"
					or product.category == "SpecialTrees"
					or product.category == "Event"
			)
		end
	end)

	-- CM2-DECORECON-b: a premium decor grants its own crate id and is ready exactly with an ID.
	t.test("premium decor ready follows id", function()
		local count = 0
		for _, product in ipairs(ShopConfig.Products) do
			if product.category == "PremiumDecor" then
				count += 1
				local grant = product.grant :: ShopConfig.Grant
				expect.equal(grant.decor, product.key)
				expect.equal(product.perPlayer, false)
				expect.equal(product.ready, product.id > 0)
			end
		end
		expect.equal(count, 9)
		for _, product in ipairs(ShopConfig.Products) do
			if product.category == "PremiumDecor" then
				expect.truthy(product.ready, product.key) -- CM2-DECORECON-ID: all 9 have their PC-44 ID
			end
		end
	end)

	t.test("names and describes every product", function()
		local Localization =
			require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Localization"))
		for _, product in ipairs(ShopConfig.Products) do
			local nameKey, descKey = ShopConfig.textKeys(product)
			expect.equal(type(Localization.Strings.en[nameKey]), "string")
			expect.equal(type(Localization.Strings.en[descKey]), "string")
		end
		local cash = ShopConfig.byKey("CashPinecone") :: ShopConfig.Product
		local _, cashDesc = ShopConfig.textKeys(cash)
		expect.equal(cashDesc, "shopDescCash")
		local event = ShopConfig.byKey("EventTreeStarlight") :: ShopConfig.Product
		local _, eventDesc = ShopConfig.textKeys(event)
		expect.equal(eventDesc, "shopDescEventTree")
		local pack = ShopConfig.byKey("EventDecorPack") :: ShopConfig.Product
		local _, packDesc = ShopConfig.textKeys(pack)
		expect.equal(packDesc, "shopDescEventDecorPack")
	end)

	t.test("keeps the set prices", function()
		for _, product in ipairs(ShopConfig.Products) do
			expect.equal(product.price, PRICES[product.key])
		end
	end)

	-- CM2-V2-SPT: each special tree product unlocks one special species per player.
	t.test("special tree products grant their species", function()
		local GameConfig =
			require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameConfig"))
		local seen: { [string]: number } = {}
		local products = 0
		for _, product in ipairs(ShopConfig.Products) do
			if product.category == "SpecialTrees" then
				products += 1
				local grant = product.grant :: ShopConfig.Grant
				expect.equal(type(grant.species), "string")
				expect.truthy(GameConfig.isSpecial(grant.species))
				expect.equal(product.perPlayer, true)
				expect.equal(product.kind, "Product")
				expect.equal(product.price, 149)
				expect.equal(product.ready, product.id > 0)
				local species = grant.species :: string
				seen[species] = (seen[species] or 0) + 1
			elseif product.category == "Event" and product.grant ~= nil and product.grant.species ~= nil then
				-- CM2-EVENTROBUX: the event trees sell the other special species.
				local species = product.grant.species :: string
				seen[species] = (seen[species] or 0) + 1
			end
		end
		expect.equal(products, 2)
		expect.equal(ShopConfig.byKey("TreeFrostcrown").grant.species, "FrostcrownFir")
		expect.equal(ShopConfig.byKey("TreeHollyberry").grant.species, "HollyberrySpruce")
		for speciesId, tree in pairs(GameConfig.Trees) do
			if (tree :: any).special == true then
				expect.equal(seen[speciesId], 1)
			end
		end
	end)

	-- CM2-EVENTROBUX E1, E4: the event trees unlock a special; the pack fills the crate.
	t.test("event products grant their items", function()
		local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
		local EventConfig = require(Shared:WaitForChild("EventConfig"))
		local GameConfig = require(Shared:WaitForChild("GameConfig"))
		local trees = {
			EventTreeCandlelight = "CandlelightFir",
			EventTreeStarlight = "StarlightSpruce",
			EventTreeSnowberry = "SnowberryPine",
		}
		for key, speciesId in pairs(trees) do
			local product = ShopConfig.byKey(key) :: ShopConfig.Product
			local grant = product.grant :: ShopConfig.Grant
			expect.equal(product.category, "Event")
			expect.equal(grant.species, speciesId)
			expect.truthy(GameConfig.isSpecial(grant.species))
			expect.equal(product.perPlayer, true)
			expect.equal(product.price, 199)
			expect.equal(product.ready, product.id > 0)
		end
		local pack = ShopConfig.byKey("EventDecorPack") :: ShopConfig.Product
		local grant = pack.grant :: ShopConfig.Grant
		expect.equal(pack.price, 29)
		expect.equal(pack.perPlayer, false)
		expect.equal(pack.ready, pack.id > 0)
		local set = grant.decorSet :: { { id: string, count: number } }
		expect.equal(#set, 5)
		local expected = { "CandleArch", "CandleLanternPost", "CandleWreathStand", "CandleMiniFir", "CandleStarSled" }
		for index, entry in ipairs(set) do
			expect.equal(entry.id, expected[index])
			expect.equal(entry.count, 3)
			expect.truthy(EventConfig.isDecorItem(entry.id), entry.id)
		end
	end)
end
