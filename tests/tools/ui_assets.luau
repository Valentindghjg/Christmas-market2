--!nonstrict
-- Headless tests of the UI v2 asset pipeline (CM2-VIBE4b): Decal multipart, Image ID extraction,
-- idempotent upload, ambiguous uploads, deterministic generation, and the real manifest check.
-- Run: lune run tests/tools/ui_assets.luau
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Config = require("../../tools/art/lib/Config")
local OpenCloud = require("../../tools/art/lib/OpenCloud")
local Pipeline = require("../../tools/ui/lib/Pipeline")

local run, passed, failed = 0, 0, 0
local function test(name: string, fn: () -> ())
	run += 1
	local ok, err = pcall(fn)
	if ok then
		passed += 1
		print(string.format("[UI-TEST] PASS %s", name))
	else
		failed += 1
		print(string.format("[UI-TEST] FAIL %s | %s", name, tostring(err)))
	end
end
local function eq(actual: any, expected: any, label: string?)
	if actual ~= expected then
		error(
			string.format(
				"%sexpected %s, got %s",
				if label then label .. ": " else "",
				tostring(expected),
				tostring(actual)
			),
			2
		)
	end
end
local function truthy(value: any, label: string?)
	if not value then
		error((label or "expected truthy") .. ", got " .. tostring(value), 2)
	end
end

local KEY = "TEST-KEY-do-not-print-123"
local session = { apiKey = KEY, creator = { userId = "42" } }
local TMP = "tests/fixtures/ui_assets_tmp"

local function fakeDeps(handler: (any, number) -> (any, string?))
	local log, sleeps = {}, {}
	local deps = {
		request = function(req: any)
			table.insert(log, req)
			return handler(req, #log)
		end,
		sleep = function(seconds: number)
			table.insert(sleeps, seconds)
		end,
	}
	return deps, log, sleeps
end

local function json(status: number, value: any): any
	return { status = status, body = serde.encode("json", value), headers = {} }
end

-- A Decal that uploads at once as asset 900 and delivers an XML body naming image 555.
local function happyHandler(req: any)
	if req.method == "POST" then
		return json(200, { done = true, response = { assetId = "900" } })
	end
	if req.url == Config.DELIVERY_URL .. "900" then
		return json(200, { location = "https://cdn.example/decal" })
	end
	return { status = 200, body = "<url>http://www.roblox.com/asset/?id=555</url>", headers = {} }
end

local function makeFixture()
	if fs.isDir(TMP) then
		fs.removeDir(TMP)
	end
	fs.writeDir(TMP .. "/png")
	fs.writeFile(TMP .. "/png/btn_primary.png", "PNGBYTES-A")
	fs.writeFile(TMP .. "/png/icon_cash.png", "PNGBYTES-B")
	fs.writeFile(
		TMP .. "/manifest.json",
		serde.encode("json", {
			source = "test",
			scale = 4,
			pieces = {
				{
					name = "icon_cash",
					file = "icon_cash.png",
					logicalSize = { 32, 32 },
					pixelSize = { 128, 128 },
					tint = true,
				},
				{
					name = "btn_primary",
					file = "btn_primary.png",
					logicalSize = { 64, 56 },
					pixelSize = { 256, 224 },
					tint = false,
					sliceCenterPx = { 64, 56, 192, 152 },
					sliceScale = 0.25,
				},
			},
		})
	)
end

test("decal multipart", function()
	local deps, log = fakeDeps(function()
		return json(200, { done = true, response = { assetId = "900" } })
	end)
	local decalId = OpenCloud.upload(deps, session, "UI v2 btn_primary", "CM2 UI btn_primary", "PNGBYTES", {
		assetType = "Decal",
		fileName = "btn_primary.png",
		contentType = "image/png",
	})
	eq(decalId, "900")
	truthy(string.find(log[1].body, '"assetType":"Decal"', 1, true), "assetType")
	truthy(string.find(log[1].body, 'filename="btn_primary.png"', 1, true), "filename")
	truthy(string.find(log[1].body, "Content-Type: image/png", 1, true), "content type")
	truthy(string.find(log[1].body, "CM2 UI btn_primary", 1, true), "display name")
	eq(log[1].headers["x-api-key"], KEY)
end)

test("image id from decal", function()
	eq(OpenCloud.imageIdFromDecal("<url>http://www.roblox.com/asset/?id=123</url>"), "123")
	eq(OpenCloud.imageIdFromDecal("Texture rbxassetid://45 end"), "45")
	eq(OpenCloud.imageIdFromDecal("asset/?id=7 and rbxassetid://8"), "7")
	eq(OpenCloud.imageIdFromDecal("nothing here"), nil)
end)

test("upload is idempotent", function()
	makeFixture()
	local deps, log, sleeps = fakeDeps(happyHandler)
	local ctx = { dir = TMP, deps = deps, session = session, log = function() end }
	local counts, code = Pipeline.upload(ctx, {})
	eq(code, nil)
	eq(counts.uploaded, 2)
	eq(#sleeps, 1, "one wait between two uploads")
	eq(sleeps[1], Config.RATE_LIMIT_WAIT)
	local records = Pipeline.loadRecords(TMP)
	eq(records.btn_primary.decalId, "900")
	eq(records.btn_primary.imageId, "555")
	eq(records.btn_primary.sha256, serde.hash("sha256", "PNGBYTES-A"))

	local before = #log
	local again = Pipeline.upload(ctx, {})
	eq(again.skipped, 2)
	eq(again.uploaded, 0)
	eq(#log, before, "second run makes 0 requests")

	-- --force uploads again; a changed file uploads again.
	local forced = Pipeline.upload(ctx, { force = true })
	eq(forced.uploaded, 2)
	fs.writeFile(TMP .. "/png/icon_cash.png", "PNGBYTES-CHANGED")
	local changed = Pipeline.upload(ctx, {})
	eq(changed.uploaded, 1)
	eq(changed.skipped, 1)
	fs.removeDir(TMP)
end)

test("unresolved image id is resolved later without a new upload", function()
	makeFixture()
	local decalReady = false
	local deps, log = fakeDeps(function(req)
		if req.method == "POST" then
			return json(200, { done = true, response = { assetId = "900" } })
		end
		if not decalReady then
			return { status = 404, body = "not yet", headers = {} }
		end
		return happyHandler(req)
	end)
	local ctx = { dir = TMP, deps = deps, session = session, log = function() end }
	Pipeline.upload(ctx, {})
	eq(Pipeline.loadRecords(TMP).btn_primary.imageId, nil)
	decalReady = true
	local posts = 0
	for _, req in ipairs(log) do
		if req.method == "POST" then
			posts += 1
		end
	end
	local counts = Pipeline.upload(ctx, {})
	eq(counts.uploaded, 0)
	eq(counts.resolved, 2)
	eq(Pipeline.loadRecords(TMP).btn_primary.imageId, "555")
	local postsAfter = 0
	for _, req in ipairs(log) do
		if req.method == "POST" then
			postsAfter += 1
		end
	end
	eq(postsAfter, posts, "no new upload")
	fs.removeDir(TMP)
end)

test("ambiguous upload is not recorded", function()
	makeFixture()
	local deps, log = fakeDeps(function()
		return nil, "connection reset " .. KEY
	end)
	local ctx = { dir = TMP, deps = deps, session = session, log = function() end }
	local counts, code, detail = Pipeline.upload(ctx, {})
	eq(code, "ART_UPLOAD_AMBIGUOUS")
	eq(counts.uploaded, 0)
	eq(#log, 1, "never retried")
	eq(next(Pipeline.loadRecords(TMP)), nil, "nothing recorded")
	truthy(not string.find(detail, KEY, 1, true), "key scrubbed")
	fs.removeDir(TMP)
end)

test("generate is deterministic", function()
	makeFixture()
	local manifest = Pipeline.loadManifest(TMP)
	local records = {
		btn_primary = { sha256 = "x", decalId = "900", imageId = "555", uploadedAt = "2026-11-28T00:00:00Z" },
		icon_cash = { sha256 = "y", decalId = "901", imageId = nil, uploadedAt = "2026-11-28T00:00:00Z" },
	}
	local first = Pipeline.generate(manifest, records)
	local second = Pipeline.generate(manifest, records)
	eq(first, second)
	truthy(
		string.find(
			first,
			"btn_primary = { id = 555, size = { 64, 56 }, slice = { 64, 56, 192, 152 }, tint = false },",
			1,
			true
		)
	)
	truthy(
		string.find(first, "icon_cash = { id = 0, size = { 32, 32 }, tint = true },", 1, true),
		"null imageId is id 0"
	)
	truthy(string.find(first, "btn_primary") < string.find(first, "icon_cash"), "sorted by name")
	eq(Pipeline.generate(manifest, {}), Pipeline.generate(manifest, {}))
	-- records encode deterministically with sorted keys
	eq(Pipeline.encodeRecords(records), Pipeline.encodeRecords(records))
	truthy(string.find(Pipeline.encodeRecords(records), '"imageId": null', 1, true))
	fs.removeDir(TMP)
end)

test("art pieces are required", function()
	local names = Pipeline.requiredNames()
	eq(#names, 179) -- CM2-TREEICONS: + 12 Batch 24/25 pieces (was 167 after CM2-ART22)
	local have = {}
	for _, name in ipairs(names) do
		have[name] = true
	end
	for _, name in ipairs({
		"art_tile_shop",
		"art_tile_quests",
		"art_tile_gamepass",
		"art_tile_layout",
		"art_tile_decorate",
		"art_tab_supplier",
		"art_tab_catalog",
		"art_tab_pricing",
		"art_tab_employees",
		"art_tab_land",
		"art_tab_analytics",
		"art_emblem_save",
		"art_icon_cash",
		"art_icon_reputation",
		"art_arrow_left",
		"art_arrow_right",
		"art_window_frame",
		"art_card_small",
		"art_btn_green",
		"art_btn_gold",
		"art_btn_red",
		"art_btn_cream",
		"art_tab_green",
		"art_tab_gold",
		"art_pill_card",
		"art_btn_x",
		"art_garland_strip",
		"art_snow_strip",
		"art_title_plaque",
		"art_barn",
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
	}) do
		truthy(have[name], name)
	end
end)

test("the committed manifest passes check", function()
	local problems = Pipeline.check("assets/ui")
	eq(#problems, 0, table.concat(problems, "; "))
end)

-- CM2-TREEICONS: the optional Batch 24/25 cut rows (owner files evergreen_tree_icons.png and
-- special_tree_icons.png, docs name them icon_sheet_24/25) are cut; their pieces are in ART_NAMES.
test("batch 24/25 cut rows are ready", function()
	local source = fs.readFile("tools/ui/cut_raw.py")
	truthy(string.find(source, '"evergreen_tree_icons.png"', 1, true), "evergreen_tree_icons.png")
	truthy(string.find(source, '"special_tree_icons.png"', 1, true), "special_tree_icons.png")
	truthy(string.find(source, '"optional": True', 1, true), "optional")
	local stems = {
		"balsam",
		"norway",
		"whitepine",
		"concolor",
		"serbian",
		"nordmann",
		"korean",
		"spanish",
		"golden",
		"cypress",
		"cedar",
		"giantnoble",
	}
	local names = Pipeline.requiredNames()
	eq(#names, 179)
	local have = {}
	for _, name in ipairs(names) do
		have[name] = true
	end
	for _, stem in ipairs(stems) do
		truthy(string.find(source, '"tree_' .. stem .. '"', 1, true), "tree_" .. stem)
		eq(have["art_tree_" .. stem], true, "art_tree_" .. stem)
	end
end)

print(string.format("[UI-TEST] SUMMARY %d run, %d passed, %d failed", run, passed, failed))
if failed > 0 then
	process.exit(1)
end
