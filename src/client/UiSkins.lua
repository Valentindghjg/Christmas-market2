--!strict
-- CM2-VIBE4c, CM2-UISKIN: preloads the UI v2 skin images and tells which ones are usable. Each piece is
-- preloaded through its own unparented ImageLabel; a piece is ready only after ContentProvider:PreloadAsync
-- reported Success for it. A round waits at most attemptTimeout seconds; pieces still not ready are retried
-- up to maxAttempts rounds (SkinPreload.Defaults), then the fast phase is over (settled). CM2-SKINRETRY: failed
-- pieces keep being retried in the background (capped backoff, slow rounds) until they load, and the open UI
-- swaps to the art through the listeners. Until a piece is ready (or for ever, if its id is 0 or
-- UiAssets.Enabled is false) every control keeps its flat code look.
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
local listeners: { [number]: () -> () } = {}
local nextListenerId = 0
local roundActive = false
local pendingThread: thread? = nil
local forceSoon = false

local FORCE_DELAY = 5

local function fire()
	for _, listener in pairs(listeners) do
		task.spawn(listener)
	end
end

local function warnFailures()
	local summary = SkinPreload.report(state)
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
			"[UiSkins] %d of %d skin pieces failed after %d attempts, flat look, retrying in the background: %s",
			#summary.failed,
			summary.total,
			summary.round,
			list
		)
	)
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

local runRound: () -> ()

local function schedule(delay: number)
	if pendingThread ~= nil then
		task.cancel(pendingThread)
	end
	pendingThread = task.delay(delay, runRound)
end

-- One preload round: requests the pieces not ready yet, waits for the answers (at most the phase timeout),
-- closes the round and schedules the next one while pieces are missing.
function runRound()
	pendingThread = nil
	local names = SkinPreload.beginRound(state)
	if #names == 0 then
		return
	end
	roundActive = true
	local round = state.round
	for _, name in ipairs(names) do
		local content = UiAssets.content(name)
		if content ~= nil then
			preloadOne(name, content, round)
		end
	end
	local deadline = os.clock() + SkinPreload.roundTimeout(state)
	while not SkinPreload.roundComplete(state) and os.clock() < deadline do
		task.wait(0.1)
	end
	local wasSlow = state.round > state.config.maxAttempts
	local delay = SkinPreload.endRound(state)
	local newly = SkinPreload.takeNewlyReady(state)
	roundActive = false
	local studio = RunService:IsStudio()
	if studio and SkinPreload.shouldWarn(state) then
		warnFailures()
	end
	if not wasSlow or newly > 0 then
		fire()
	end
	if delay == nil then
		if studio and wasSlow then
			print(
				string.format(
					"[UiSkins] all %d skin pieces loaded after %d rounds (background retry)",
					#state.names,
					state.round
				)
			)
		end
		return
	end
	schedule(if forceSoon then FORCE_DELAY else delay)
	forceSoon = false
end

-- Starts the preload once; later calls do nothing.
function UiSkins.start()
	if started then
		return
	end
	started = true
	if state.settled then
		fire()
		return
	end
	task.spawn(runRound)
end

-- Studio test hook (StudioUiHook "skinsretry"): marks every loaded piece failed, fires the listeners (flat
-- look) and retries after FORCE_DELAY seconds.
function UiSkins.studioForceRetry(): { [string]: any }
	if not RunService:IsStudio() then
		return { ok = false, errorCode = "NotStudio" }
	end
	if not started then
		return { ok = false, errorCode = "NotReady" }
	end
	local count = SkinPreload.forceFail(state, "Forced")
	fire()
	if roundActive then
		forceSoon = true
	else
		schedule(FORCE_DELAY)
	end
	return { ok = true, failed = count }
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

-- fn runs after every fast-phase round, after every slow-phase round in which a piece loaded, and when the
-- Studio force hook fires; at once if the fast phase is already over. It stays registered until owner is
-- destroyed.
function UiSkins.onReady(fn: () -> (), owner: Instance)
	nextListenerId += 1
	local id = nextListenerId
	listeners[id] = fn
	owner.Destroying:Once(function()
		listeners[id] = nil
	end)
	if state.settled then
		task.spawn(fn)
	end
end

function UiSkins.isSettled(): boolean
	return state.settled
end

-- Round 0 means the preload has not started in this module instance.
function UiSkins.report(): SkinPreload.Report
	return SkinPreload.report(state)
end

return UiSkins
