--!nonstrict
-- UI v2 asset pipeline (CM2-VIBE4b): manifest check, idempotent Open Cloud Decal upload and the
-- generated src/shared/UiAssets.lua. The CLI is tools/ui/ui_assets.luau. HTTP and sleeping are
-- injected as deps = { request, sleep } (see tools/art/lib/OpenCloud.luau) so tests can fake them.
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local Config = require("../../art/lib/Config")
local OpenCloud = require("../../art/lib/OpenCloud")

local Pipeline = {}

Pipeline.SCALE = 4

local FIXED_NAMES = {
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

-- The 34 keys of ICONS in assets/ui/src/ui_v2_svgs.js.
local ICON_KEYS = {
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

-- The illustrated icons cut by tools/ui/cut_raw.py (CM2-UIREF-ICONS).
local ART_NAMES = {
	"art_arrow_left",
	"art_arrow_right",
	"art_emblem_save",
	"art_icon_cash",
	"art_icon_reputation",
	"art_tab_analytics",
	"art_tab_catalog",
	"art_tab_employees",
	"art_tab_land",
	"art_tab_pricing",
	"art_tab_supplier",
	"art_tile_decorate",
	"art_tile_gamepass",
	"art_tile_layout",
	"art_tile_quests",
	"art_tile_shop",
	"art_barn",
	"art_btn_cream",
	"art_btn_gold",
	"art_btn_green",
	"art_btn_red",
	"art_btn_x",
	"art_card_small",
	"art_garland_strip",
	"art_pill_card",
	"art_snow_strip",
	"art_tab_gold",
	"art_tab_green",
	"art_title_plaque",
	"art_window_frame",
	"art_status_done",
	"art_status_no",
	"art_status_open",
	"art_status_locked",
	"art_btn_close",
	"art_btn_trash",
	"art_btn_rename",
	"art_tree_douglas",
	"art_tree_fraser",
	"art_tree_noble",
	"art_tree_spruce",
	"art_icon_timer",
	"art_icon_hot",
	"art_icon_order",
	"art_team_1",
	"art_team_2",
	"art_team_3",
	"art_team_4",
	"art_icon_storm",
	"art_icon_netting",
	"art_icon_cocoa",
	"art_icon_radio",
	"art_icon_track_jolly",
	"art_icon_track_calm",
	"art_icon_track_dreamy",
	"art_icon_track_merry",
	"art_icon_decor_shop",
	"art_staff_cashier",
	"art_staff_worker",
	"art_staff_manager",
	"art_mood_bargain",
	"art_mood_fair",
	"art_mood_pricey",
	"art_mood_toohigh",
	"art_advent_door",
	"art_advent_special",
	"art_btn_rotate",
	"art_btn_row",
	"art_btn_return",
	"art_btn_place",
	"art_btn_gap_less",
	"art_btn_gap_more",
	"art_tile_advent",
	"art_tile_event",
	"art_tile_lotmanager",
	"art_tile_settings",
	"art_advent_wreath",
	"art_advent_door_closed",
	"art_advent_door_ready",
	"art_advent_door_opened",
	"art_snow_cap",
	"art_advent_backdrop",
	"art_pass_cash_x2",
	"art_pass_rep_x2",
	"art_pass_instant",
	"art_pass_vip",
	"art_shop_starter",
	"art_cash_pinecone",
	"art_cash_sleigh",
	"art_cash_cabin",
	"art_cash_village",
	"art_cash_mountain",
	"art_boost_cash",
	"art_boost_rested",
	"art_settings_find_players",
	"art_settings_sound",
	"art_btn_owned",
	"art_badge_owned",
	-- CM2-LIVEFIX1 Batch 21: the HQ radio window.
	"art_radio_jolly",
	"art_radio_calm",
	"art_radio_dreamy",
	"art_radio_merry",
	"art_radio_off",
	"art_radio_header",
	-- CM2-ART22 Batches 22 and 23: big buttons, daily-reward tiles, VIP window.
	"art_btn_big_green",
	"art_btn_big_wood",
	"art_day_tile",
	"art_day_tile_today",
	"art_day_tile_claimed",
	"art_day_tile_big",
	"art_vip_portrait",
	"art_vip_shop",
	"art_vip_send_away",
	-- CM2-TREEICONS Batches 24 and 25: supplier tree icons.
	"art_tree_balsam",
	"art_tree_norway",
	"art_tree_whitepine",
	"art_tree_concolor",
	"art_tree_serbian",
	"art_tree_nordmann",
	"art_tree_korean",
	"art_tree_spanish",
	"art_tree_golden",
	"art_tree_cypress",
	"art_tree_cedar",
	"art_tree_giantnoble",
}

function Pipeline.requiredNames(): { string }
	local names = table.clone(FIXED_NAMES)
	for _, key in ipairs(ICON_KEYS) do
		table.insert(names, "icon_" .. key)
	end
	for _, name in ipairs(ART_NAMES) do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

function Pipeline.loadManifest(dir: string): any
	return serde.decode("json", fs.readFile(dir .. "/manifest.json"))
end

-- Width and height from the PNG header: bytes 17-24, big-endian.
local function pngSize(bytes: string): (number?, number?)
	if #bytes < 24 or string.sub(bytes, 2, 4) ~= "PNG" then
		return nil, nil
	end
	local function u32(first: number): number
		local a, b, c, d = string.byte(bytes, first, first + 3)
		return ((a * 256 + b) * 256 + c) * 256 + d
	end
	return u32(17), u32(21)
end

-- Returns a list of "UI_ASSET_MISSING <name>" / "UI_ASSET_BAD <name> <why>" lines; empty means ok.
function Pipeline.check(dir: string): { string }
	local problems = {}
	local manifest = Pipeline.loadManifest(dir)
	local byName = {}
	for _, piece in ipairs(manifest.pieces or {}) do
		byName[piece.name] = piece
	end
	if manifest.scale ~= Pipeline.SCALE then
		table.insert(problems, "UI_ASSET_BAD manifest scale is not " .. tostring(Pipeline.SCALE))
	end
	for _, name in ipairs(Pipeline.requiredNames()) do
		local piece = byName[name]
		if piece == nil then
			table.insert(problems, "UI_ASSET_MISSING " .. name)
			continue
		end
		local path = dir .. "/png/" .. tostring(piece.file)
		if not fs.isFile(path) then
			table.insert(problems, "UI_ASSET_MISSING " .. name)
			continue
		end
		local function bad(why: string)
			table.insert(problems, string.format("UI_ASSET_BAD %s %s", name, why))
		end
		local width, height = pngSize(fs.readFile(path))
		local pixel, logical = piece.pixelSize, piece.logicalSize
		if width == nil then
			bad("not a PNG")
		elseif pixel == nil or width ~= pixel[1] or height ~= pixel[2] then
			bad(string.format("PNG header %dx%d differs from pixelSize", width, height))
		end
		if pixel == nil or logical == nil then
			bad("pixelSize or logicalSize missing")
		else
			if pixel[1] ~= logical[1] * Pipeline.SCALE or pixel[2] ~= logical[2] * Pipeline.SCALE then
				bad("pixelSize is not logicalSize x scale")
			end
			local slice = piece.sliceCenterPx
			if slice ~= nil then
				if
					#slice ~= 4
					or slice[1] < 0
					or slice[2] < 0
					or slice[1] > slice[3]
					or slice[2] > slice[4]
					or slice[3] > pixel[1]
					or slice[4] > pixel[2]
				then
					bad("slice rect outside the image")
				end
			end
		end
	end
	return problems
end

-- Upload records ---------------------------------------------------------------------------------
local function recordsPath(dir: string): string
	return dir .. "/uploads.json"
end

function Pipeline.loadRecords(dir: string): any
	if not fs.isFile(recordsPath(dir)) then
		return {}
	end
	local ok, value = pcall(serde.decode, "json", fs.readFile(recordsPath(dir)))
	return if ok and type(value) == "table" then value else {}
end

local function quote(text: string): string
	return serde.encode("json", text)
end

-- Deterministic text: keys sorted, one record per line.
function Pipeline.encodeRecords(records: any): string
	local names = {}
	for name in pairs(records) do
		table.insert(names, name)
	end
	table.sort(names)
	local lines = {}
	for index, name in ipairs(names) do
		local record = records[name]
		table.insert(
			lines,
			string.format(
				'\t%s: { "sha256": %s, "decalId": %s, "imageId": %s, "uploadedAt": %s }%s',
				quote(name),
				quote(record.sha256),
				quote(record.decalId),
				if record.imageId == nil then "null" else quote(record.imageId),
				quote(record.uploadedAt),
				if index < #names then "," else ""
			)
		)
	end
	if #lines == 0 then
		return "{}\n"
	end
	return "{\n" .. table.concat(lines, "\n") .. "\n}\n"
end

local function saveRecords(dir: string, records: any)
	fs.writeFile(recordsPath(dir), Pipeline.encodeRecords(records))
end

local function now(): string
	return os.date("!%Y-%m-%dT%H:%M:%SZ")
end

-- ctx = { dir, deps, session, log: (string) -> () }; options = { force: boolean? }
-- Returns the counts { uploaded, resolved, skipped } and, on a failure, the error code and detail.
-- The records file is saved after every piece, so a stopped run resumes.
function Pipeline.upload(ctx: any, options: any): (any, string?, string?)
	local manifest = Pipeline.loadManifest(ctx.dir)
	local records = Pipeline.loadRecords(ctx.dir)
	local pieces = table.clone(manifest.pieces)
	table.sort(pieces, function(a, b)
		return a.name < b.name
	end)
	local counts = { uploaded = 0, resolved = 0, skipped = 0 }
	local force = options ~= nil and options.force == true

	-- Finds the Image ID inside the downloaded Decal; null stays null when it is not available yet.
	local function resolve(name: string, record: any)
		local body = OpenCloud.download(ctx.deps, ctx.session, record.decalId)
		if body ~= nil then
			record.imageId = OpenCloud.imageIdFromDecal(body)
		end
		saveRecords(ctx.dir, records)
		if record.imageId == nil then
			ctx.log(string.format("[UI] %s: decal %s, image id not resolved yet", name, record.decalId))
		end
	end

	for _, piece in ipairs(pieces) do
		local name = piece.name
		local bytes = fs.readFile(ctx.dir .. "/png/" .. piece.file)
		local sha = serde.hash("sha256", bytes)
		local record = records[name]
		if not force and record ~= nil and record.sha256 == sha then
			if record.imageId == nil then
				-- Uploaded earlier but the Image ID was not known yet: resolve only, never upload again.
				resolve(name, record)
				counts.resolved += 1
			else
				counts.skipped += 1
			end
			continue
		end
		if counts.uploaded > 0 then
			ctx.deps.sleep(Config.RATE_LIMIT_WAIT)
		end
		local decalId, code, detail = OpenCloud.upload(
			ctx.deps,
			ctx.session,
			"UI v2 " .. name,
			"CM2 UI " .. name,
			bytes,
			{ assetType = "Decal", fileName = string.match(piece.file, "[^/]+$"), contentType = "image/png" }
		)
		if decalId == nil then
			return counts, code, string.format("%s: %s", name, tostring(detail))
		end
		counts.uploaded += 1
		record = { sha256 = sha, decalId = decalId, imageId = nil, uploadedAt = now() }
		records[name] = record
		saveRecords(ctx.dir, records)
		ctx.log(string.format("[UI] uploaded %s decal %s", name, decalId))
		resolve(name, record)
	end
	return counts, nil, nil
end

-- Generated module ---------------------------------------------------------------------------------
local function list(values: { number }): string
	local parts = {}
	for _, value in ipairs(values) do
		table.insert(parts, string.format("%d", value))
	end
	return "{ " .. table.concat(parts, ", ") .. " }"
end

local MAX_COLUMNS = 120

local function pieceText(piece: any, imageId: number): string
	local fields = {
		string.format("id = %d", imageId),
		"size = " .. list(piece.logicalSize),
	}
	if piece.sliceCenterPx ~= nil then
		table.insert(fields, "slice = " .. list(piece.sliceCenterPx))
	end
	if piece.tileSizeLogical ~= nil then
		table.insert(fields, "tile = " .. list(piece.tileSizeLogical))
	end
	table.insert(fields, "tint = " .. tostring(piece.tint == true))
	local oneLine = string.format("\t%s = { %s },", piece.name, table.concat(fields, ", "))
	-- stylua counts a tab as 4 columns and expands a table that does not fit.
	if #oneLine + 3 <= MAX_COLUMNS then
		return oneLine
	end
	local lines = { string.format("\t%s = {", piece.name) }
	for _, field in ipairs(fields) do
		table.insert(lines, "\t\t" .. field .. ",")
	end
	table.insert(lines, "\t},")
	return table.concat(lines, "\n")
end

function Pipeline.generate(manifest: any, records: any): string
	local pieces = table.clone(manifest.pieces)
	table.sort(pieces, function(a, b)
		return a.name < b.name
	end)
	local body = {}
	for _, piece in ipairs(pieces) do
		local record = records[piece.name]
		local imageId = if record ~= nil and record.imageId ~= nil then tonumber(record.imageId) or 0 else 0
		table.insert(body, pieceText(piece, imageId))
	end
	return table.concat({
		"--!strict",
		"-- GENERATED by tools/ui/ui_assets.luau generate; do not edit.",
		'-- Image IDs of the UI v2 pieces (CM2-VIBE4b). Id 0 means "not uploaded or not approved yet":',
		"-- content() then returns nil and every screen keeps its flat code look.",
		string.format(
			"-- size is the logical size; slice is the 9-slice centre in pixels of the %dx image.",
			manifest.scale
		),
		"",
		"export type Piece = { id: number, size: { number }, slice: { number }?, tile: { number }?, tint: boolean }",
		"",
		"local UiAssets = {}",
		"",
		string.format("UiAssets.Scale = %d", manifest.scale),
		"-- Kill switch: false makes every screen use the flat look.",
		"UiAssets.Enabled = true",
		"",
		"UiAssets.Pieces = {",
		table.concat(body, "\n"),
		"} :: { [string]: Piece }",
		"",
		"function UiAssets.content(name: string): string?",
		"\tif not UiAssets.Enabled then",
		"\t\treturn nil",
		"\tend",
		"\tlocal piece = UiAssets.Pieces[name]",
		"\tif piece == nil or piece.id == 0 then",
		"\t\treturn nil",
		"\tend",
		'\treturn "rbxassetid://" .. string.format("%d", piece.id)',
		"end",
		"",
		"return UiAssets",
		"",
	}, "\n")
end

return Pipeline
