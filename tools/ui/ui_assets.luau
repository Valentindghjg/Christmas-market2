--!nonstrict
-- UI v2 asset CLI (CM2-VIBE4b). Run from the repository root:
--   lune run tools/ui/ui_assets.luau check             manifest, files, PNG headers, slices
--   lune run tools/ui/ui_assets.luau upload [--force]  check, then upload changed PNGs as Decals
--   lune run tools/ui/ui_assets.luau generate          write src/shared/UiAssets.lua
--   lune run tools/ui/ui_assets.luau status            Asset Delivery state per resolved image
--   lune run tools/ui/ui_assets.luau moderation        Open Cloud moderation state per resolved image
-- Exit codes: 0 ok, 1 error, 2 missing API key or creator.
local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")
local serde = require("@lune/serde")
local stdio = require("@lune/stdio")
local task = require("@lune/task")

local Config = require("../art/lib/Config")
local OpenCloud = require("../art/lib/OpenCloud")
local Pipeline = require("./lib/Pipeline")

local DIR = "assets/ui"
local OUTPUT = "src/shared/UiAssets.lua"
local NO_KEY_MESSAGE = "ART_NO_API_KEY: set ROBLOX_OPEN_CLOUD_API_KEY and CM2_ART_CREATOR (CLAUDE_BACKLOG PC-2)"

local function die(message: string, code: number?)
	stdio.ewrite(message .. "\n")
	process.exit(code or 1)
end

local command = process.args[1]
local force = false
for _, value in ipairs(process.args) do
	if value == "--force" then
		force = true
	end
end

local function readSession(): any
	local key = process.env.ROBLOX_OPEN_CLOUD_API_KEY
	local creator = OpenCloud.parseCreator(process.env.CM2_ART_CREATOR)
	if key == nil or key == "" or creator == nil then
		return nil
	end
	return { apiKey = key, creator = creator }
end

local deps = {
	request = function(req: any): (any, string?)
		local ok, response = pcall(net.request, {
			url = req.url,
			method = req.method,
			headers = req.headers,
			body = req.body,
		})
		if not ok then
			return nil, tostring(response)
		end
		return { status = response.statusCode, body = response.body, headers = response.headers }, nil
	end,
	sleep = function(seconds: number)
		task.wait(seconds)
	end,
}

local function runCheck(): boolean
	local problems = Pipeline.check(DIR)
	for _, line in ipairs(problems) do
		stdio.ewrite(line .. "\n")
	end
	if #problems == 0 then
		print(string.format("[UI] check ok: %d required pieces", #Pipeline.requiredNames()))
	end
	return #problems == 0
end

if command == "check" then
	process.exit(if runCheck() then 0 else 1)
elseif command == "upload" then
	if not runCheck() then
		process.exit(1)
	end
	local session = readSession()
	if session == nil then
		die(NO_KEY_MESSAGE, 2)
	end
	local counts, code, detail = Pipeline.upload(
		{ dir = DIR, deps = deps, session = session, log = print },
		{ force = force }
	)
	print(string.format("[UI] uploaded %d, resolved %d, skipped %d", counts.uploaded, counts.resolved, counts.skipped))
	if code ~= nil then
		die(string.format("%s %s", code, tostring(detail)))
	end
elseif command == "generate" then
	fs.writeFile(OUTPUT, Pipeline.generate(Pipeline.loadManifest(DIR), Pipeline.loadRecords(DIR)))
	print("[UI] wrote " .. OUTPUT)
elseif command == "status" then
	local session = readSession()
	if session == nil then
		die(NO_KEY_MESSAGE, 2)
	end
	local records = Pipeline.loadRecords(DIR)
	local names = {}
	for name in pairs(records) do
		table.insert(names, name)
	end
	table.sort(names)
	local okCount, pending, unresolved = 0, 0, 0
	for _, name in ipairs(names) do
		local imageId = records[name].imageId
		if imageId == nil then
			unresolved += 1
			print(string.format("%s: unresolved (decal %s)", name, records[name].decalId))
		else
			local response = deps.request({
				url = Config.DELIVERY_URL .. imageId,
				method = "GET",
				headers = { ["x-api-key"] = session.apiKey },
			})
			local status = if response ~= nil then response.status else "no response"
			if status == 200 then
				okCount += 1
				print(string.format("%s: ok", name))
			else
				pending += 1
				print(string.format("%s: pending %s", name, tostring(status)))
			end
		end
	end
	print(
		string.format(
			"[UI] status: %d ok, %d pending, %d unresolved, %d recorded",
			okCount,
			pending,
			unresolved,
			#names
		)
	)
elseif command == "moderation" then
	local session = readSession()
	if session == nil then
		die(NO_KEY_MESSAGE, 2)
	end
	local function moderationState(assetId: any): (string?, any)
		local response = deps.request({
			url = Config.ASSETS_URL .. "/" .. tostring(assetId) .. "?readMask=moderationResult",
			method = "GET",
			headers = { ["x-api-key"] = session.apiKey },
		})
		if response == nil then
			return nil, "no response"
		end
		if response.status ~= 200 then
			return nil, response.status
		end
		local ok, decoded = pcall(serde.decode, "json", response.body)
		local result = if ok and type(decoded) == "table" then decoded.moderationResult else nil
		local state = if type(result) == "table" then result.moderationState else nil
		return tostring(state), response.status
	end
	local records = Pipeline.loadRecords(DIR)
	local names = {}
	for name in pairs(records) do
		if records[name].imageId ~= nil then
			table.insert(names, name)
		end
	end
	table.sort(names)
	local approved, reviewing, rejected, errors = 0, 0, 0, 0
	for _, name in ipairs(names) do
		local record = records[name]
		local state, status = moderationState(record.imageId)
		local suffix = ""
		if state == nil and record.decalId ~= nil then
			local decalState, decalStatus = moderationState(record.decalId)
			if decalState ~= nil then
				state, suffix = decalState, " (decal)"
			else
				status = decalStatus
			end
		end
		if state == nil then
			errors += 1
			print(string.format("%s: http %s", name, tostring(status)))
		else
			local lower = string.lower(state)
			if string.find(lower, "approved", 1, true) then
				approved += 1
			elseif string.find(lower, "reviewing", 1, true) then
				reviewing += 1
			elseif string.find(lower, "rejected", 1, true) then
				rejected += 1
			else
				errors += 1
			end
			print(string.format("%s: %s%s", name, state, suffix))
		end
	end
	print(
		string.format(
			"[UI] moderation: %d approved, %d reviewing, %d rejected, %d errors",
			approved,
			reviewing,
			rejected,
			errors
		)
	)
else
	die("usage: lune run tools/ui/ui_assets.luau check|upload [--force]|generate|status|moderation")
end
