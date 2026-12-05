-- The season's goods per species slot (CM2-SEASON2-a, docs/plans/CM2-SEASON2-a.md): names, paths,
-- icons and art choice in Winter; Christmas and the catalog exactly as today. Uses fake finds, so
-- it runs in Studio and headless.
return function(t)
	local Shared = game:GetService("ReplicatedStorage").Shared
	local ArtLibrary = require(Shared.ArtLibrary)
	local GameConfig = require(Shared.GameConfig)
	local Localization = require(Shared.Localization)
	local MarketGoods = require(Shared.MarketGoods)
	local MarketSeason = require(Shared.MarketSeason)
	local TreeArt = require(Shared.TreeArt)
	local UiTheme = require(Shared.UiTheme)
	local expect = t.expect

	-- Every case leaves the module season cleared, also on failure.
	local function test(name: string, fn: () -> ())
		t.test(name, function()
			local ok, err = pcall(fn)
			MarketSeason.setCurrent(nil)
			if not ok then
				error(err, 0)
			end
		end)
	end

	local function snake(id: string): string
		local text = string.gsub(id, "(%l)(%u)", "%1_%2")
		return string.lower(text)
	end

	-- A find that returns a template for the listed paths, else MissingArtAsset.
	local function findWith(paths: { string })
		local present = {}
		for _, artPath in paths do
			present[artPath] = { Name = artPath }
		end
		return function(_root: any, artPath: string): (any, string?)
			local template = present[artPath]
			if template ~= nil then
				return template, nil
			end
			return nil, "MissingArtAsset"
		end
	end

	local function allGoodPaths(): { string }
		local paths = {}
		for _, speciesId in GameConfig.SpeciesOrder do
			local good = MarketGoods.Goods[speciesId]
			if good ~= nil then -- Robux special trees are not slots (S3)
				table.insert(paths, "Goods/" .. good.id)
			end
		end
		return paths
	end

	local function snapshot(value: any): string
		if type(value) ~= "table" then
			return tostring(value)
		end
		local keys = {}
		for key in pairs(value) do
			table.insert(keys, tostring(key))
		end
		table.sort(keys)
		local parts = {}
		for _, key in keys do
			local entry = value[key]
			if entry == nil then
				entry = value[tonumber(key)]
			end
			table.insert(parts, key .. "=" .. snapshot(entry))
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end

	test("every slot has a distinct good", function()
		-- The slots are the SpeciesOrder entries without the Robux special trees (S3, CM2-V2-SPT).
		local slots = {}
		local slotCount = 0
		for _, speciesId in GameConfig.SpeciesOrder do
			if not GameConfig.isSpecial(speciesId) then
				slots[speciesId] = true
				slotCount += 1
			else
				expect.equal(MarketGoods.Goods[speciesId], nil)
			end
		end
		local count = 0
		local ids = {}
		for speciesId, good in pairs(MarketGoods.Goods) do
			count += 1
			expect.truthy(slots[speciesId])
			expect.equal(ids[good.id], nil)
			ids[good.id] = true
			expect.truthy(ArtLibrary.isValidPath("Goods/" .. good.id))
			expect.equal(good.snake, snake(good.id))
		end
		expect.equal(count, slotCount)
		expect.equal(count, 16)
		expect.equal(MarketGoods.Goods.FireworkBattery, nil)
		expect.equal(MarketGoods.Goods.DouglasFir.snake, "firewood_bundle")
		expect.equal(MarketGoods.Goods.KoreanFir.snake, "ski_set")
	end)

	test("Winter keeps the catalog", function()
		local trees = snapshot(GameConfig.Trees)
		local order = snapshot(GameConfig.SpeciesOrder)
		local christmasUnlocks = {}
		for level = 1, 4 do
			christmasUnlocks[level] = snapshot(GameConfig.unlockedSpecies(level))
		end
		MarketSeason.setCurrent("Winter")
		local find = findWith(allGoodPaths())
		for _, speciesId in GameConfig.SpeciesOrder do
			for _, sizeId in TreeArt.SIZES do
				MarketGoods.goodId(speciesId)
				MarketGoods.name(speciesId)
				MarketGoods.shortName(speciesId)
				MarketGoods.artPath(speciesId, sizeId)
				MarketGoods.icon(speciesId)
				local choice = MarketGoods.choose(nil, find, "Display", speciesId, sizeId)
				MarketGoods.artScale("Display", sizeId, 10, choice.path)
				MarketGoods.isGoodPath(choice.path)
			end
		end
		MarketGoods.firstMissing(nil, find)
		expect.equal(snapshot(GameConfig.Trees), trees)
		expect.equal(snapshot(GameConfig.SpeciesOrder), order)
		for level = 1, 4 do
			expect.equal(snapshot(GameConfig.unlockedSpecies(level)), christmasUnlocks[level])
		end
	end)

	test("Winter names, short names and paths", function()
		expect.equal(MarketGoods.name("DouglasFir", "Winter"), "Firewood Bundle")
		expect.equal(MarketGoods.shortName("GiantNobleFir", "Winter"), "Fireworks XL")
		expect.equal(MarketGoods.shortName("FrasierFir", "Winter"), "Wool Scarf")
		expect.equal(MarketGoods.artPath("DouglasFir", "Large", "Winter"), "Goods/FirewoodBundle")
		expect.equal(MarketGoods.icon("DouglasFir", "Winter"), "good_firewood_bundle")
		for _, good in pairs(MarketGoods.Goods) do
			local key = "goodName" .. good.id
			expect.equal(type(Localization.Strings.en[key]), "string")
			expect.equal(type(Localization.Strings.de[key]), "string")
		end
	end)

	test("Christmas equals today", function()
		for _, speciesId in GameConfig.SpeciesOrder do
			expect.equal(MarketGoods.goodId(speciesId, "Christmas"), nil)
			expect.equal(MarketGoods.name(speciesId, "Christmas"), GameConfig.Trees[speciesId].displayName)
			expect.equal(MarketGoods.shortName(speciesId, "Christmas"), GameConfig.speciesShortName(speciesId))
			expect.equal(MarketGoods.icon(speciesId, "Christmas"), UiTheme.SpeciesIcons[speciesId] or "tree")
			for _, sizeId in TreeArt.SIZES do
				expect.equal(MarketGoods.artPath(speciesId, sizeId, "Christmas"), TreeArt.path(speciesId, sizeId))
			end
		end
	end)

	test("special trees stay trees", function()
		expect.equal(MarketGoods.goodId("FrostcrownFir", "Winter"), nil)
		expect.equal(MarketGoods.artPath("FrostcrownFir", "Large", "Winter"), TreeArt.path("FrostcrownFir", "Large"))
		expect.equal(MarketGoods.isGoodPath(MarketGoods.artPath("FrostcrownFir", "Large", "Winter")), false)
	end)

	test("choose and artScale for goods", function()
		local find = findWith({ "Goods/FirewoodBundle" })
		local art = MarketGoods.choose(nil, find, "Display", "DouglasFir", "Small", "Winter")
		expect.equal(art.mode, "Art")
		expect.equal(art.path, "Goods/FirewoodBundle")
		expect.equal(art.template ~= nil, true)
		expect.equal(art.primitiveScale, TreeArt.primitiveScale("Display", "Small"))
		local missing = MarketGoods.choose(nil, find, "Pickup", "FrasierFir", "Large", "Winter")
		expect.equal(missing.mode, "Primitive")
		expect.equal(missing.path, "Goods/WoolScarf")
		expect.equal(missing.code, "MissingArtAsset")
		expect.equal(missing.template, nil)
		expect.equal(missing.primitiveScale, TreeArt.primitiveScale("Pickup", "Large"))
		local tree = MarketGoods.choose(nil, find, "Display", "DouglasFir", "Small", "Christmas")
		expect.equal(tree.path, "Trees/DouglasFir/Small")
		expect.equal(tree.mode, "Primitive")
		local goodPath = "Goods/FirewoodBundle"
		expect.equal(MarketGoods.artScale("Display", "Small", 10, goodPath), 0.8)
		expect.equal(MarketGoods.artScale("Display", "Medium", 10, goodPath), 1.0)
		expect.equal(MarketGoods.artScale("Display", "Large", 10, goodPath), 1.25)
		expect.equal(MarketGoods.artScale("Pickup", "Large", 10, goodPath), 1.25)
		expect.equal(MarketGoods.artScale("Carried", "Large", 10, goodPath), TreeArt.artScale("Carried", "Large", 10))
		expect.equal(
			MarketGoods.artScale("Display", "Large", 10, "Trees/DouglasFir/Large"),
			TreeArt.artScale("Display", "Large", 10)
		)
	end)

	test("default season follows current", function()
		MarketSeason.setCurrent("Winter")
		expect.equal(MarketGoods.name("DouglasFir"), "Firewood Bundle")
		expect.equal(MarketGoods.artPath("DouglasFir", "Medium"), "Goods/FirewoodBundle")
		expect.equal(MarketGoods.icon("DouglasFir"), "good_firewood_bundle")
		MarketSeason.setCurrent(nil)
		expect.equal(MarketGoods.name("DouglasFir"), "Douglas Fir")
		expect.equal(MarketGoods.artPath("DouglasFir", "Medium"), "Trees/DouglasFir/Medium")
	end)

	test("firstMissing names the first gap", function()
		local all = allGoodPaths()
		expect.equal(MarketGoods.firstMissing(nil, findWith(all)), nil)
		local withoutBoots = {}
		for _, artPath in all do
			if artPath ~= "Goods/SnowBoots" then
				table.insert(withoutBoots, artPath)
			end
		end
		expect.equal(MarketGoods.firstMissing(nil, findWith(withoutBoots)), "Goods/SnowBoots")
		expect.equal(MarketGoods.firstMissing(nil, findWith({})), "Goods/FirewoodBundle")
	end)

	test("isGoodPath", function()
		expect.equal(MarketGoods.isGoodPath("Goods/SkiSet"), true)
		expect.equal(MarketGoods.isGoodPath("Trees/DouglasFir/Medium"), false)
		expect.equal(MarketGoods.isGoodPath("Good/SkiSet"), false)
		expect.equal(MarketGoods.isGoodPath(nil), false)
		expect.equal(MarketGoods.isGoodPath(5), false)
		expect.equal(MarketGoods.isGoodModel(nil), false)
	end)

	-- CM2-PLACEGHOST at the chain merge: the stocking ghost follows the season.
	test("ghostTemplate picks the good in Winter and the tree in Christmas", function()
		local find = findWith({ "Goods/FirewoodBundle", "Trees/DouglasFir/Medium" })
		local function parts(n: number)
			return function(_template: any): number
				return n
			end
		end
		MarketSeason.setCurrent("Winter")
		local good = MarketGoods.ghostTemplate(nil, find, "DouglasFir", "Medium", parts(8))
		expect.equal(good and good.Name, "Goods/FirewoodBundle")
		expect.equal(MarketGoods.ghostTemplate(nil, find, "DouglasFir", "Medium", parts(0)), nil)
		expect.equal(MarketGoods.ghostTemplate(nil, find, "DouglasFir", "Medium", parts(17)), nil)
		expect.equal(MarketGoods.ghostTemplate(nil, find, "FrasierFir", "Medium", parts(8)), nil)
		MarketSeason.setCurrent("Christmas")
		local tree = MarketGoods.ghostTemplate(nil, find, "DouglasFir", "Medium", parts(8))
		expect.equal(tree and tree.Name, "Trees/DouglasFir/Medium")
	end)

	test("ghostScale matches the placed good", function()
		local scales = GameConfig.MarketSeason.GoodsScale
		MarketSeason.setCurrent("Winter")
		expect.equal(MarketGoods.ghostScale("DouglasFir", "Small", 10), scales.Small)
		expect.equal(MarketGoods.ghostScale("DouglasFir", "Medium", 10), scales.Medium)
		expect.equal(MarketGoods.ghostScale("DouglasFir", "Large", 10), scales.Large)
		expect.equal(MarketGoods.ghostScale("FrostcrownFir", "Medium", 10), TreeArt.ghostScale("Medium", 10))
		MarketSeason.setCurrent("Christmas")
		expect.equal(MarketGoods.ghostScale("DouglasFir", "Medium", 10), TreeArt.ghostScale("Medium", 10))
	end)
end
