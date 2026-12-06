--!strict
-- CM2-VIBE4b: the generated UiAssets module (pieces, slices, content lookup).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local UiAssets = require(Shared:WaitForChild("UiAssets"))
	local expect = t.expect

	local required = {
		"btn_primary",
		"btn_primary_pressed",
		"btn_secondary",
		"btn_secondary_pressed",
		"btn_close",
		"btn_disabled",
		"card_lip",
		"card_lip_active",
		"card_sand_lip",
		"well_sand",
		"pill_lip",
		"badge_white",
		"badge_round_white",
		"plaque",
		"window_frame",
		"window_shadow",
		"snow_tile",
		"snow_end_left",
		"snow_end_right",
		"garland_tile",
	}
	local iconKeys = {
		"cash",
		"reputation",
		"day",
		"night",
		"clock",
		"store",
		"lotmanager",
		"shop",
		"quests",
		"saves",
		"team",
		"findplayers",
		"music",
		"hide",
		"settings",
		"close",
		"tree",
		"supplier",
		"pricing",
		"employees",
		"land",
		"analytics",
		"decor",
		"calendar",
		"event",
		"gift",
		"rotate",
		"row",
		"place",
		"returnbay",
		"plus",
		"minus",
		"chevronleft",
		"info",
	}

	t.test("required pieces", function()
		local names = table.clone(required)
		for _, key in ipairs(iconKeys) do
			table.insert(names, "icon_" .. key)
		end
		expect.equal(#names, 54)
		for _, name in ipairs(names) do
			local piece = UiAssets.Pieces[name]
			expect.truthy(piece)
			expect.equal(piece.id >= 0 and piece.id == math.floor(piece.id), true)
		end
		for _, key in ipairs(iconKeys) do
			local piece = UiAssets.Pieces["icon_" .. key]
			expect.equal(piece.tint, true)
			expect.equal(piece.size[1], 32)
			expect.equal(piece.size[2], 32)
		end
	end)

	-- CM2-UIREF-ICONS: the owner's illustrated icons.
	t.test("art pieces", function()
		local UiTheme = require(Shared:WaitForChild("UiTheme"))
		local count = 0
		for name, art in pairs(UiTheme.ArtIcons) do
			local piece = UiAssets.Pieces[art]
			expect.truthy(piece, name)
			expect.equal(piece.tint, false)
			expect.equal(piece.size[1], 64)
			expect.equal(piece.size[2], 64)
			count += 1
		end
		expect.equal(count, 59) -- CM2-STORM: + storm; CM2-PLACEICONS: + 7 bar icons; CM2-ADVTILE: + 2 HUD tiles; CM2-ADVART: + wreath; CM2-DECO1: + decorshop; CM2-EVENTART: + 4 event headers
	end)

	-- CM2-EVENTART: the six Batch-13 pictures are generated into UiAssets.
	t.test("Batch 13 keys (CM2-EVENTART)", function()
		for _, key in ipairs({
			"art_event_candlelight",
			"art_event_frost",
			"art_event_fair",
			"art_event_christmaseve",
			"art_community_boost",
			"art_vip_guest",
		}) do
			expect.truthy(UiAssets.Pieces[key], key)
		end
	end)

	-- CM2-SHOPART15: the 14 SHOPAPPEAL pictures (Batches 15-16, first 4 Batch-17 products) are generated into UiAssets.
	t.test("Batch 15-17 keys (CM2-SHOPART15)", function()
		for _, key in ipairs({
			"art_btn_cash_plus",
			"art_offer_cash",
			"art_chip_clock",
			"art_chip_trend",
			"art_chip_multiplier",
			"art_toast_star",
			"art_toast_plate",
			"art_fx_confetti",
			"art_fx_sparkle",
			"art_fx_burst",
			"art_product_DecorLanternBoardwalk",
			"art_product_DecorFarmTruck",
			"art_product_DecorSnowGlobe",
			"art_product_DecorWorkshopElf",
			-- CM2-SHOPART17B: the first four of the eleven remaining product pictures.
			"art_product_DecorToyTrain",
			"art_product_DecorSnowMaker",
			"art_product_DecorFatherChristmas",
			"art_product_DecorPhotoCorner",
			-- CM2-SHOPART17B: the last seven product pictures (PC-57).
			"art_product_DecorVillageExpress",
			"art_product_TreeFrostcrown",
			"art_product_TreeHollyberry",
			"art_product_EventTreeCandlelight",
			"art_product_EventTreeStarlight",
			"art_product_EventTreeSnowberry",
			"art_product_EventDecorPack",
			-- CM2-LIVEFIX1 Batch 21: the radio window (PC-57).
			"art_radio_jolly",
			"art_radio_calm",
			"art_radio_dreamy",
			"art_radio_merry",
			"art_radio_off",
			"art_radio_header",
			-- CM2-ART22 Batches 22 and 23 (PC-58).
			"art_btn_big_green",
			"art_btn_big_wood",
			"art_day_tile",
			"art_day_tile_today",
			"art_day_tile_claimed",
			"art_day_tile_big",
			"art_vip_portrait",
			"art_vip_shop",
			"art_vip_send_away",
		}) do
			expect.truthy(UiAssets.Pieces[key], key)
		end
	end)

	-- CM2-UIREF-ICONS3: the nine later-feature icons are uploaded but not wired (no ArtIcons entry).
	t.test("later feature art", function()
		for _, stem in ipairs({
			"icon_storm",
			"icon_netting",
			"icon_cocoa",
			"icon_radio",
			"icon_track_jolly",
			"icon_track_calm",
			"icon_track_dreamy",
			"icon_track_merry",
			"icon_decor_shop",
		}) do
			local piece = UiAssets.Pieces["art_" .. stem]
			expect.truthy(piece, stem)
			expect.equal(piece.tint, false)
			expect.equal(piece.size[1], 64)
			expect.equal(piece.size[2], 64)
		end
	end)

	-- CM2-UIREF-ICONSb: the illustrated UI skins.
	t.test("art skins", function()
		local UiTheme = require(Shared:WaitForChild("UiTheme"))
		local count = 0
		local NO_V2_FALLBACK: { [string]: boolean } = { btn_owned = true, btn_go = true, btn_wood = true } -- CM2-HOTFIX1-B: btn_go likewise; CM2-ART22: btn_wood likewise; CM2-OWNEDART: art-only skin; missing art keeps today's piece via state.ownedArt, not a chain
		for name in pairs(NO_V2_FALLBACK) do
			expect.equal(UiTheme.SkinFallback[name], nil, name)
			expect.truthy(UiAssets.Pieces[UiTheme.ArtSkins[name]], name)
		end
		for name, art in pairs(UiTheme.ArtSkins) do
			local piece = UiAssets.Pieces[art]
			expect.truthy(piece, name)
			expect.equal(piece.tint, false)
			local v2 = UiAssets.Pieces[name]
			if v2 ~= nil then
				if v2.slice ~= nil then
					expect.truthy(piece.slice, name)
				end
				if v2.tile ~= nil then
					expect.truthy(piece.tile, name)
				end
			else
				-- CM2-UIREF-ICONS2: a skin name without its own v2 piece falls back along the chain (at most 4 steps).
				local current = name
				local reached = false
				for _ = 1, 4 do
					local chainArt, nextName = UiTheme.skinPieces(current)
					if chainArt ~= nil then
						expect.truthy(UiAssets.Pieces[chainArt], current)
					end
					if nextName == current then
						reached = UiAssets.Pieces[current] ~= nil
						break
					end
					current = nextName
				end
				expect.equal(reached or NO_V2_FALLBACK[name] == true, true, name)
			end
			count += 1
		end
		expect.truthy(count > 0)
	end)

	-- CM2-OWNEDART: the green owned button and the check badge (both pass with id 0 before the upload).
	t.test("owned art pieces", function()
		local button = UiAssets.Pieces.art_btn_owned
		expect.truthy(button)
		expect.equal(button.size[1], 150)
		expect.equal(button.size[2], 50)
		expect.equal(button.tint, false)
		local slice = button.slice
		expect.truthy(slice)
		expect.equal(slice[1], 100)
		expect.equal(slice[2], 60)
		expect.equal(slice[3], 500)
		expect.equal(slice[4], 140)
		local badge = UiAssets.Pieces.art_badge_owned
		expect.truthy(badge)
		expect.equal(badge.size[1], 64)
		expect.equal(badge.size[2], 64)
		expect.equal(badge.tint, false)
		expect.equal(badge.slice, nil)
	end)

	t.test("slice borders fit", function()
		for name, piece in pairs(UiAssets.Pieces) do
			local slice = piece.slice
			if string.sub(name, 1, 4) == "art_" and slice ~= nil then
				local width, height = piece.size[1] * UiAssets.Scale, piece.size[2] * UiAssets.Scale
				expect.equal(0 <= slice[1] and slice[1] <= slice[3] and slice[3] <= width, true)
				expect.equal(0 <= slice[2] and slice[2] <= slice[4] and slice[4] <= height, true)
				expect.equal(slice[1] + (width - slice[3]) < width, true)
				expect.equal(slice[2] + (height - slice[4]) < height, true)
			end
		end
	end)

	t.test("slices fit", function()
		for name, piece in pairs(UiAssets.Pieces) do
			local slice = piece.slice
			if slice ~= nil then
				local width, height = piece.size[1] * UiAssets.Scale, piece.size[2] * UiAssets.Scale
				expect.equal(slice[1] <= slice[3] and slice[2] <= slice[4], true)
				expect.equal(slice[1] >= 0 and slice[2] >= 0 and slice[3] <= width and slice[4] <= height, true)
			end
			expect.truthy(name)
		end
	end)

	-- CM2-DECOPICS: every decor id has the owner's picture key.
	t.test("decor pictures", function()
		local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
		local DecorShop = require(Shared:WaitForChild("DecorShop"))
		-- The 9 premium decor ids (CM2-DECORECON-b) and the Cocoa Machine come last and have no picture.
		-- CM2-SEASON2-c: + 4 Winter, no picture until c2 cuts sheets 18-20 (c2 drops the skip)
		local ids = DecorFootprint.ids()
		expect.equal(#ids, 39)
		for index = 1, 29 do
			local id = ids[index]
			local item = DecorShop.item(id)
			if not (item ~= nil and item.season == "Winter") then
				expect.truthy(UiAssets.Pieces["art_decor_" .. id], id)
			end
		end
	end)

	t.test("content", function()
		local pieces = UiAssets.Pieces :: { [string]: UiAssets.Piece }
		local enabled = UiAssets.Enabled
		pieces.zz_test = { id = 7, size = { 1, 1 }, tint = false }
		pieces.zz_zero = { id = 0, size = { 1, 1 }, tint = false }
		local ok, err = pcall(function()
			expect.equal(UiAssets.content("zz_zero"), nil)
			expect.equal(UiAssets.content("zz_unknown"), nil)
			expect.equal(UiAssets.content("zz_test"), "rbxassetid://7")
			UiAssets.Enabled = false
			expect.equal(UiAssets.content("zz_test"), nil)
		end)
		UiAssets.Enabled = enabled
		pieces.zz_test = nil
		pieces.zz_zero = nil
		assert(ok, err)
	end)
end
