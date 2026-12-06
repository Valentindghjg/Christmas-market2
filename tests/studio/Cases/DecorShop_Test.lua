--!strict
-- CM2-DECO1: the cash decor catalog, its gate (switch AND model) and the crate whitelist.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local AdventCalendar = require(Shared:WaitForChild("AdventCalendar"))
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local DecorAppeal = require(Shared:WaitForChild("DecorAppeal"))
	local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))
	local DecorShop = require(Shared:WaitForChild("DecorShop"))
	local EventConfig = require(Shared:WaitForChild("EventConfig"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Localization = require(Shared:WaitForChild("Localization"))
	local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
	local expect = t.expect

	local IDS = {
		"MarketGiftPile",
		"MarketSnowyBench",
		"MarketFirewoodStack",
		"MarketSkateSign",
		"MarketSantaMailbox",
		"MarketLanternRow",
		"MarketLightArch",
		"MarketCarouselHorse",
		"MarketChristmasPyramid",
		-- CM2-SEASON2-c: + 4 Winter
		"WinterSnowLantern",
		"WinterIceSculpture",
		"WinterCountdownClock",
		"WinterSnowCastle",
	}
	-- CM2-DECORECON-a; CM2-SEASON2-c: + 4 Winter
	local PRICES = { 2000, 3500, 6000, 10000, 15000, 25000, 40000, 60000, 90000, 2000, 15000, 60000, 90000 }

	-- A fake instance with the members ArtLibrary reads (as ArtLibrary_Test).
	local function node(className: string): any
		local value: any = { children = {} }
		function value:FindFirstChild(name)
			return self.children[name]
		end
		function value:IsA(name)
			return name == className
		end
		function value:GetAttribute(_name)
			return nil
		end
		return value
	end

	local function artRoot(id: string?): any
		local root = node("Folder")
		local folder = node("Folder")
		if id then
			folder.children[id] = node("Model")
		end
		root.children.Decor = folder
		return root
	end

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

	local function deepEqual(a: any, b: any): boolean
		if type(a) ~= "table" or type(b) ~= "table" then
			return a == b
		end
		for key, value in pairs(a) do
			if not deepEqual(value, b[key]) then
				return false
			end
		end
		for key in pairs(b) do
			if a[key] == nil then
				return false
			end
		end
		return true
	end

	t.test("catalog matches the decision", function()
		local items = GameConfig.DecorShop.Items
		expect.equal(#items, 13) -- CM2-SEASON2-c: + 4 Winter
		for index, id in ipairs(IDS) do
			local item = items[index]
			expect.equal(item.id, id)
			expect.equal(item.price, PRICES[index])
			expect.truthy(item.sizeX > 0 and item.sizeZ > 0 and item.height > 0)
			expect.equal(DecorShop.item(id), item)
			expect.equal(DecorShop.artPath(id), "Decor/" .. id)
			expect.equal(table.find(GameConfig.Advent.DecorItems, id), nil)
			expect.truthy(EventConfig.isDecorItem(id))
			expect.equal(ShopConfig.byKey(id), nil)
			expect.truthy(Localization.Strings.en[DecorShop.nameKey(id)], id)
			expect.truthy(Localization.Strings.de[DecorShop.nameKey(id)], id)
		end
		expect.equal(DecorShop.nameKey("MarketGiftPile"), "decorNameMarketGiftPile")
		expect.falsy(DecorShop.isItem("Nope"))
		expect.falsy(DecorShop.isItem(5))
	end)

	-- CM2-DECORECON-a: dearer decor always brings more customers.
	-- CM2-SEASON2-c: per season list.
	t.test("ladder rises", function()
		for _, season in ipairs({ "Christmas", "Winter" }) do
			local items = DecorShop.seasonItems(season)
			for index = 2, #items do
				local before, item = items[index - 1], items[index]
				expect.truthy(item.price > before.price, season .. " " .. item.id)
				expect.truthy(
					DecorAppeal.itemPoints(item.id) > DecorAppeal.itemPoints(before.id),
					season .. " " .. item.id
				)
			end
		end
	end)

	t.test("gate needs switch and model", function()
		local config = GameConfig.DecorShop :: any
		local enabled = config.Enabled
		local id = "MarketGiftPile"
		local ok, err = pcall(function()
			config.Enabled = false
			expect.falsy(DecorShop.isOnSale(id, artRoot(id)))
			config.Enabled = true
			expect.truthy(DecorShop.isOnSale(id, artRoot(id)))
			expect.falsy(DecorShop.isOnSale(id, artRoot(nil)))
			expect.falsy(DecorShop.isOnSale(id, nil))
			expect.truthy(DecorShop.isOnSale(id, nil, true))
			expect.falsy(DecorShop.isOnSale(id, artRoot(id), false))
			expect.falsy(DecorShop.isOnSale("Nope", artRoot("Nope"), true))
			expect.falsy(DecorShop.isOnSale("Nope", artRoot("Nope")))
		end)
		config.Enabled = enabled
		expect.truthy(ok, err)
	end)

	-- CM2-DECORECON-b: the Robux decor ids are crate ids, never cash shop items.
	t.test("premium ids", function()
		local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
		expect.equal(#GameConfig.PremiumDecor.Ids, 9)
		for _, id in ipairs(GameConfig.PremiumDecor.Ids) do
			expect.truthy(DecorShop.isPremium(id), id)
			expect.falsy(DecorShop.isItem(id), id)
			expect.truthy(DecorFootprint.size(id), id)
		end
		for _, id in ipairs(IDS) do
			expect.falsy(DecorShop.isPremium(id), id)
		end
		expect.falsy(DecorShop.isPremium("Nope"))
		expect.falsy(DecorShop.isPremium(5))
		expect.equal(DecorShop.nameKey("DecorToyTrain"), "shopNameDecorToyTrain")
	end)

	t.test("crate takes shop ids, old save unchanged", function()
		local crate = {}
		for _, id in ipairs(IDS) do
			crate[id] = 1
		end
		expect.truthy(AdventCalendar.isDecorInventory(crate))
		expect.falsy(AdventCalendar.isDecorInventory({ Nope = 1 }))
		expect.equal(BusinessState.SCHEMA_VERSION, 34)
		local fresh = BusinessState.new("personal:42", 42)
		local copy = BusinessState.migrate(deepCopy(fresh), "personal:42", 42)
		expect.truthy(copy)
		expect.truthy(deepEqual(copy, fresh))
		expect.equal(copy.schemaVersion, fresh.schemaVersion)
	end)

	-- CM2-DECORECON-b A3: every client site names decor through DecorShop.nameKey.
	t.test("premium names localize", function()
		for _, id in ipairs(GameConfig.PremiumDecor.Ids) do
			for _, lang in ipairs({ "en", "de" }) do
				local key = DecorShop.nameKey(id)
				local text = Localization.get(lang, key)
				expect.truthy(text ~= key, lang .. " " .. id)
				expect.truthy(text ~= "", lang .. " " .. id)
			end
		end
		expect.equal(DecorShop.nameKey("AdventWreath"), "decorNameAdventWreath")
		expect.equal(DecorShop.nameKey("CocoaMachine"), "decorNameCocoaMachine")
	end)

	-- CM2-DECORECON-b A3: the decor shop reads its crate counts from the summary's decorCrate.
	t.test("crate counts come from decorCrate", function()
		local state = BusinessState.new("personal:42", 42)
		state.decorInventory.DecorSnowGlobe = 999
		state.decorInventory.MarketGiftPile = 2
		local counts = DecorShop.crateCounts(DecorPlacement.crateView(state, function()
			return true
		end))
		expect.equal(counts.DecorSnowGlobe, 999)
		expect.equal(counts.MarketGiftPile, 2)
		expect.equal(next(DecorShop.crateCounts(nil)), nil)
		expect.equal(
			next(DecorShop.crateCounts({
				items = { { id = 5, count = 1 }, { id = "X", count = -1 }, { id = "Y", count = 0 / 0 } },
			})),
			nil
		)
	end)
end
