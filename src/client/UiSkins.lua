--!strict
-- CM2-VIBE4c, CM2-UISKIN: preloads the UI v2 skin images and tells which ones are usable. Each piece is
-- preloaded through its own unparented ImageLabel; a piece is ready only after ContentProvider:PreloadAsync
-- reported Success for it. A round waits at most attemptTimeout seconds; pieces still not ready are retried
-- up to maxAttempts rounds (SkinPreload.Defaults), then the preload settles. Until a piece is ready (or for
-- ever, if it failed, its id is 0 or UiAssets.Enabled is false) every control keeps its flat code look.
-- CM2-UIREF-ICONSb: a skin name that UiTheme.ArtSkins maps shows the owner's illustrated art piece once the art
-- is ready, the v2 piece until then, the flat code look until either is (content, piece, isArt, ready).
-- Live state only through report() in this client instance (StudioUiHook "skins"); a require from another
-- VM is a fresh copy and reports round 0.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SkinPreload = require(Shared:WaitForChild("SkinPreload"))
local UiAssets = require(Shared:WaitForChild("UiAssets"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))

local UiSkins = {}

local WARN_LIST_LIMIT = 8

local function listedNames(): { string }
	local names: { string } = {}
	for name in pairs(UiAssets.Pieces) do
		if UiAssets.content(name) ~= nil then
			table.insert(names, name)
		end
	end
	return names
end

local state = SkinPreload.new(listedNames())
local started = false
local warned = false
local listeners: { () -> () } = {}

local function fire(clear: boolean)
	local current = listeners
	if clear then
		listeners = {}
	end
	for _, listener in ipairs(current) do
		task.spawn(listener)
	end
end

local function warnFailures()
	if warned or not RunService:IsStudio() then
		return
	end
	local summary = SkinPreload.report(state)
	if #summary.failed == 0 then
		return
	end
	warned = true
	local pairsList: { string } = {}
	for index, name in ipairs(summary.failed) do
		if index > WARN_LIST_LIMIT then
			break
		end
		local reason = summary.reasons[name]
		table.insert(pairsList, name .. "=" .. (if reason ~= nil then reason else "NoStatus"))
	end
	local list = table.concat(pairsList, ", ")
	if #summary.failed > WARN_LIST_LIMIT then
		list ..= string.format(", +%d more", #summary.failed - WARN_LIST_LIMIT)
	end
	warn(
		string.format(
			"[UiSkins] %d of %d skin pieces failed after %d attempts, flat look: %s",
			#summary.failed,
			summary.total,
			summary.round,
			list
		)
	)
end

local function settle()
	fire(true)
	warnFailures()
end

local function preloadOne(name: string, content: string, round: number)
	task.spawn(function()
		local label = Instance.new("ImageLabel")
		label.Image = content
		local result = "NoStatus"
		local ok = pcall(
			ContentProvider.PreloadAsync,
			ContentProvider,
			{ label },
			function(_: string, status: Enum.AssetFetchStatus)
				result = status.Name
			end
		)
		if not ok then
			result = "Error"
		end
		label:Destroy()
		SkinPreload.record(state, name, round, result)
	end)
end

-- Starts the preload once; later calls do nothing.
function UiSkins.start()
	if started then
		return
	end
	started = true
	if state.settled then
		settle()
		return
	end
	task.spawn(function()
		while true do
			local names = SkinPreload.beginRound(state)
			if #names == 0 then
				return
			end
			local round = state.round
			for _, name in ipairs(names) do
				local content = UiAssets.content(name)
				if content ~= nil then
					preloadOne(name, content, round)
				end
			end
			local deadline = os.clock() + state.config.attemptTimeout
			while not SkinPreload.roundComplete(state) and os.clock() < deadline do
				task.wait(0.1)
			end
			local delay = SkinPreload.endRound(state)
			if delay == nil then
				settle()
				return
			end
			fire(false)
			task.wait(delay)
		end
	end)
end

local MAX_CHAIN = 4

-- The piece that shows for a skin name: its art when mapped and ready, else the next name of the fallback
-- chain (UiTheme.SkinFallback, at most MAX_CHAIN steps), ending at the v2 piece (the name itself).
local function resolved(name: string): string
	local current = name
	for _ = 1, MAX_CHAIN do
		local art, nextName = UiTheme.skinPieces(current)
		if art ~= nil and SkinPreload.isReady(state, art) then
			return art
		end
		if nextName == current then
			return current
		end
		current = nextName
	end
	return current
end

-- CM2-UIREF-ICONS2: the piece name that shows for a skin name (an art piece, or the v2 piece it falls back to).
function UiSkins.resolve(name: string): string
	return resolved(name)
end

-- Ready of the art when the name is mapped, else of the name itself.
function UiSkins.ready(name: string): boolean
	local art = UiTheme.skinPieces(name)
	return SkinPreload.isReady(state, if art ~= nil then art else name)
end

-- The image content of the resolved piece if that is ready, else nil.
function UiSkins.content(name: string): string?
	local piece = resolved(name)
	if not SkinPreload.isReady(state, piece) then
		return nil
	end
	return UiAssets.content(piece)
end

-- The UiAssets piece (size, slice, tile) of the resolved skin, else nil.
function UiSkins.piece(name: string): UiAssets.Piece?
	return UiAssets.Pieces[resolved(name)]
end

-- True while the art shows for this skin name.
function UiSkins.isArt(name: string): boolean
	return resolved(name) ~= name
end

-- fn runs after every preload round (at most maxAttempts times) until the preload settles; at once if it
-- already has.
function UiSkins.onReady(fn: () -> ())
	if state.settled then
		task.spawn(fn)
		return
	end
	table.insert(listeners, fn)
end

function UiSkins.isSettled(): boolean
	return state.settled
end

-- Round 0 means the preload has not started in this module instance.
function UiSkins.report(): SkinPreload.Report
	return SkinPreload.report(state)
end

return UiSkins
