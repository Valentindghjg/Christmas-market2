--!strict
-- CM2-SEASON2-c (docs/plans/CM2-SEASON2-c.md): the Winter decor, the season lists and gate, the
-- crate and save tolerance of the new ids, the New Year events, the Winter music list and the
-- winter picture fallbacks.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local AdventCalendar = require(Shared:WaitForChild("AdventCalendar"))
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local DecorAppeal = require(Shared:WaitForChild("DecorAppeal"))
	local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
	local DecorShop = require(Shared:WaitForChild("DecorShop"))
	local EventCalendar = require(Shared:WaitForChild("EventCalendar"))
	local EventConfig = require(Shared:WaitForChild("EventConfig"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Localization = require(Shared:WaitForChild("Localization"))
	local MarketGoods = require(Shared:WaitForChild("MarketGoods"))
	local MarketSeason = require(Shared:WaitForChild("MarketSeason"))
	local MusicSettings = require(Shared:WaitForChild("MusicSettings"))
	local SaveTolerance = require(Shared:WaitForChild("SaveTolerance"))
	local UiAssets = require(Shared:WaitForChild("UiAssets"))
	local UiTheme = require(Shared:WaitForChild("UiTheme"))
	local expect = t.expect

	-- The Data table of the plan: id, price, sizeX, sizeZ, height, appeal points.
	local WINTER = {
		{ "WinterSnowLantern", 2000, 4, 4, 4, 2 },
		{ "WinterIceSculpture", 15000, 4, 4, 7, 6 },
		{ "WinterCountdownClock", 60000, 4, 4, 12, 12 },
		{ "WinterSnowCastle", 90000, 8, 8, 10, 15 },
	}
	local CHRISTMAS_ONLY = { "MarketGiftPile", "MarketSantaMailbox", "MarketCarouselHorse", "MarketChristmasPyramid" }
	local ALL_YEAR =
		{ "MarketSnowyBench", "MarketFirewoodStack", "MarketSkateSign", "MarketLanternRow", "MarketLightArch" }
	local WINTER_LIST = {
		"WinterSnowLantern",
		"MarketSnowyBench",
		"MarketFirewoodStack",
		"MarketSkateSign",
		"WinterIceSculpture",
		"MarketLanternRow",
		"MarketLightArch",
		"WinterCountdownClock",
		"WinterSnowCastle",
	}
	local CHRISTMAS_LIST = {
		"MarketGiftPile",
		"MarketSnowyBench",
		"MarketFirewoodStack",
		"MarketSkateSign",
		"MarketSantaMailbox",
		"MarketLanternRow",
		"MarketLightArch",
		"MarketCarouselHorse",
		"MarketChristmasPyramid",
	}
	local NEW_EVENTS = {
		{ id = "NewYear", key = "CountdownPack", price = 33000 },
		{ id = "IceFestival", key = "IceFestivalPack", price = 32000 },
		{ id = "SnowGames", key = "SnowGamesPack", price = 50000 },
	}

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

	local function idsOf(items: { DecorShop.Item }): { string }
		local ids = {}
		for _, item in ipairs(items) do
			table.insert(ids, item.id)
		end
		return ids
	end

	local function eventById(id: string): EventConfig.Event?
		for _, event in ipairs(EventConfig.Events) do
			if event.id == id then
				return event
			end
		end
		return nil
	end

	local function never(_piece: string): boolean
		return false
	end

	test("winter catalog", function()
		for _, row in ipairs(WINTER) do
			local id = row[1]
			local item = DecorShop.item(id) :: DecorShop.Item
			expect.truthy(item, id)
			expect.equal(item.price, row[2])
			expect.equal(item.sizeX, row[3])
			expect.equal(item.sizeZ, row[4])
			expect.equal(item.height, row[5])
			expect.equal(item.season, "Winter")
			expect.equal(DecorAppeal.itemPoints(id), row[6])
			expect.equal(GameConfig.DecorAppeal.Overrides[id], row[6])
			expect.equal(DecorShop.artPath(id), "Decor/" .. id)
			expect.truthy(Localization.Strings.en["decorName" .. id], id)
			expect.truthy(Localization.Strings.de["decorName" .. id], id)
		end
		for _, id in ipairs(CHRISTMAS_ONLY) do
			expect.equal((DecorShop.item(id) :: DecorShop.Item).season, "Christmas")
		end
		for _, id in ipairs(ALL_YEAR) do
			expect.equal((DecorShop.item(id) :: DecorShop.Item).season, nil)
		end
	end)

	test("season lists", function()
		expect.truthy(deepEqual(idsOf(DecorShop.seasonItems("Winter")), WINTER_LIST))
		expect.truthy(deepEqual(idsOf(DecorShop.seasonItems("Christmas")), CHRISTMAS_LIST))
		for _, season in ipairs({ "Winter", "Christmas" }) do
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

	test("gate filters season first", function()
		expect.falsy(DecorShop.isOnSale("WinterSnowCastle", nil, true, "Christmas"))
		expect.falsy(DecorShop.isOnSale("MarketGiftPile", nil, true, "Winter"))
		expect.truthy(DecorShop.isOnSale("MarketSnowyBench", nil, true, "Christmas"))
		expect.truthy(DecorShop.isOnSale("MarketSnowyBench", nil, true, "Winter"))
		expect.truthy(DecorShop.isItem("WinterSnowCastle"))
		MarketSeason.setCurrent("Winter")
		expect.truthy(DecorShop.isOnSale("WinterSnowLantern", nil, true))
	end)

	test("crate ids known (c7)", function()
		local items = GameConfig.DecorShop.Items
		expect.equal(#items, 13)
		for _, item in ipairs(items) do
			expect.truthy(AdventCalendar.isDecorItem(item.id), item.id)
			expect.truthy(AdventCalendar.isDecorInventory({ [item.id] = 1 }), item.id)
			expect.truthy(DecorFootprint.size(item.id) ~= nil, item.id)
		end
	end)

	test("save keeps winter decor (c7)", function()
		local state = BusinessState.new("personal:42", 42)
		local placements = {}
		for index, row in ipairs(WINTER) do
			state.decorInventory[row[1]] = 1
			table.insert(placements, {
				id = "decor:w_00000" .. index,
				itemId = row[1],
				x = -30 + 12 * (index - 1),
				z = 0,
				yaw = 0,
			})
		end
		state.decorPlacements = placements
		local crateBefore = deepCopy(state.decorInventory)
		local placementsBefore = deepCopy(state.decorPlacements)
		expect.equal(SaveTolerance.hold(state), 0)
		expect.equal(state.unknownHeld, nil)
		expect.truthy(deepEqual(state.decorInventory, crateBefore))
		expect.truthy(deepEqual(state.decorPlacements, placementsBefore))
		local control = BusinessState.new("personal:42", 42)
		control.decorInventory.WinterFuture = 1
		expect.equal(SaveTolerance.hold(control), 1)
	end)

	test("new year calendar (c2)", function()
		expect.equal((EventCalendar.active(1798243199) :: EventConfig.Event).id, "Advent4")
		expect.equal((EventCalendar.active(1798243200) :: EventConfig.Event).id, "NewYear")
		expect.equal((EventCalendar.active(1798934400) :: EventConfig.Event).id, "IceFestival")
		expect.equal((EventCalendar.active(1800144000) :: EventConfig.Event).id, "SnowGames")
		expect.equal(EventCalendar.active(1801353600), nil)
		local previousEnd = -math.huge
		for _, event in ipairs(EventConfig.Events) do
			expect.truthy(event.startsAt >= previousEnd, event.id)
			previousEnd = event.endsAt
		end
		for _, spec in ipairs(NEW_EVENTS) do
			local event = eventById(spec.id) :: EventConfig.Event
			expect.truthy(event, spec.id)
			expect.equal(#event.robuxItems, 0)
			expect.equal(#event.items, 1)
			expect.equal(event.items[1].key, spec.key)
			expect.equal(event.items[1].limit, 1)
			for _, key in ipairs({ event.titleKey, "eventItem" .. spec.key, "eventDesc" .. spec.key }) do
				expect.truthy(Localization.Strings.en[key], key)
			end
		end
	end)

	test("pack decor known (c2)", function()
		for _, event in ipairs(EventConfig.Events) do
			for _, item in ipairs(event.items) do
				for _, decor in ipairs(item.decor) do
					expect.truthy(AdventCalendar.isDecorItem(decor.id), decor.id)
					expect.truthy(DecorFootprint.size(decor.id) ~= nil, decor.id)
				end
			end
		end
		for _, spec in ipairs(NEW_EVENTS) do
			local event = eventById(spec.id) :: EventConfig.Event
			expect.equal(event.items[1].price, spec.price)
		end
	end)

	test("winter music (c3)", function()
		local music = GameConfig.Music :: any
		local original = music.WinterTrackIds
		local count = #original
		expect.truthy(count == 0 or count == MusicSettings.RADIO_SLOTS)
		local ok, err = pcall(function()
			music.WinterTrackIds = {}
			expect.equal(MusicSettings.trackIdsFor("Winter"), GameConfig.Music.TrackIds)
			expect.equal(MusicSettings.listFor("Winter"), "Christmas")
			music.WinterTrackIds = { 11, 12, 13, 14 }
			local winter = MusicSettings.trackIdsFor("Winter")
			for index = 1, 4 do
				expect.equal(winter[index], 10 + index)
			end
			expect.equal(MusicSettings.listFor("Winter"), "Winter")
			expect.equal(MusicSettings.listFor("Christmas"), "Christmas")
			expect.equal(MusicSettings.trackIdsFor("Christmas"), GameConfig.Music.TrackIds)
		end)
		music.WinterTrackIds = original
		expect.truthy(ok, err)
	end)

	test("pictures fall back (c4)", function()
		expect.truthy(UiAssets.Pieces["icon_gift"])
		for _, good in pairs(MarketGoods.Goods) do
			local name = "good_" .. good.snake
			local art, tinted = UiTheme.iconPieces(name)
			expect.equal(art, "art_good_" .. good.snake)
			expect.equal(tinted, "icon_gift")
			local shown, isArt = UiTheme.iconShown(name, function(piece: string): boolean
				return piece == "icon_gift"
			end)
			expect.equal(shown, "icon_gift")
			expect.falsy(isArt)
		end
		expect.equal(UiTheme.eventHeaderIcon("NewYear", never), "event")
		expect.equal(
			UiTheme.eventHeaderIcon("NewYear", function(piece: string): boolean
				return piece == "art_event_newyear"
			end),
			"eventnewyear"
		)
		expect.equal(UiTheme.eventPackArt("CountdownPack", never), nil)
		expect.falsy(MarketSeason.showsAdvent("Winter"))
		expect.truthy(MarketSeason.showsAdvent("Christmas"))
		expect.truthy(MarketSeason.shouldToast("Winter", false, true))
		expect.falsy(MarketSeason.shouldToast("Winter", true, true))
		expect.falsy(MarketSeason.shouldToast("Winter", false, false))
		expect.falsy(MarketSeason.shouldToast("Christmas", false, true))
	end)
end
