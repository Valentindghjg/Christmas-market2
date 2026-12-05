--!strict
-- Background music and the Sound panel (CM2-MUSIC, CM2-G18; docs/plans/CM2-MUSIC.md,
-- docs/plans/CM2-G18.md, docs/AUDIO.md). Plays GameConfig.Music.TrackIds in a loop through the
-- SoundGroup "Music" under SoundService; the group's volume is the player's saved music volume
-- (attribute MusicVolume, set by the server). The Effects row drives the "Effects" group of
-- Effects.lua (attribute EffectsVolume). The panel only sends Settings.SetMusicVolume or
-- Settings.SetEffectsVolume {volume}; the server validates, clamps, stores and answers with the
-- stored value. Only the local volume is optimistic. An empty TrackIds list means no music.
-- CM2-RADIO1 (docs/plans/CM2-RADIO1.md): the attribute MusicTrack (nil = rotation, 0 = Off,
-- 1-4 = that TrackIds index looped) picks what plays; Radio.client.lua sends the choice.
-- CM2-SEASON2-c: in Winter the loop plays GameConfig.Music.WinterTrackIds (MusicSettings.listFor);
-- an empty or unloaded Winter list falls back to TrackIds. A season change switches like a radio pick.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MarketSeason = require(Shared:WaitForChild("MarketSeason"))
local MusicSettings = require(Shared:WaitForChild("MusicSettings"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local Effects = require(script.Parent:WaitForChild("Effects") :: ModuleScript)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local businessAction = remotes:WaitForChild("BusinessAction") :: RemoteFunction

local Config = GameConfig.Music
local TRACK_IDS = Config.TrackIds
local WINTER_TRACK_IDS = Config.WinterTrackIds
local MODAL_ID = "Music"
local MUSIC_ACTION = "Settings.SetMusicVolume"
local EFFECTS_ACTION = "Settings.SetEffectsVolume"
local BUTTON_HEIGHT = UiTheme.MinTouch
local CLOSE_WIDTH = 120
local POLL_SECONDS = 0.5
local INSET = UiTheme.ClipInset -- room for strokes and hover growth inside Controls

local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat
local textLabel = UiKit.label
local textButton = UiKit.button

local PANEL = UiKit.Colors.Panel
local SAND = UiKit.Colors.Sand

local BUSY_CODES: { [string]: boolean } = {
	RateLimited = true,
	SettingBusy = true,
}

-- Playback objects ---------------------------------------------------------------------------

local group = Instance.new("SoundGroup")
group.Name = "Music"
group.Volume = 0
group.Parent = SoundService

local function makeSounds(ids: { number }, prefix: string): { Sound }
	local list: { Sound } = {}
	for index, id in ipairs(ids) do
		local sound = Instance.new("Sound")
		sound.Name = prefix .. index
		sound.SoundId = MusicSettings.soundId(id)
		sound.Volume = 0
		sound.Looped = false
		sound.SoundGroup = group
		sound.Parent = group
		table.insert(list, sound)
	end
	return list
end

local sounds = makeSounds(TRACK_IDS, "Track_")
local winterSounds = makeSounds(WINTER_TRACK_IDS, "WinterTrack_") -- CM2-SEASON2-c

local function tween(target: Instance, seconds: number, goal: { [string]: any }): Tween
	local created = TweenService:Create(target, TweenInfo.new(seconds, Enum.EasingStyle.Sine), goal)
	created:Play()
	return created
end

-- Panel layout -------------------------------------------------------------------------------

local gui = UiKit.screenGui("MusicUI", 15)
local railButton = UiKit.addRailButton("MusicButton", "musicButton", 80, "music")

local panel = Instance.new("Frame")
panel.Name = "MusicPanel"
panel.BackgroundColor3 = PANEL
panel.BorderSizePixel = 0
panel.Active = true
panel.Visible = false
panel.Parent = gui
UiKit.window(panel)
UiKit.padding(panel, 12)

local title = textLabel(panel, "Title", localized("musicTitle"), 22)
UiKit.headerBand(title, "music", "center")
title.Size = UDim2.new(1, 0, 0, 30)

local controls = Instance.new("Frame")
controls.Name = "Controls"
controls.BackgroundTransparency = 1
controls.BorderSizePixel = 0
controls.Parent = panel

-- One row: the value line at `top`, the buttons 24 px below it (bottom of the second row = minList).
local function makeRow(prefix: string, top: number): (TextLabel, TextButton, TextButton, TextButton)
	local value = textLabel(controls, prefix .. "Value", "", UiTheme.TextSize.Body)
	value.Position = UDim2.fromOffset(INSET, top)
	value.Size = UDim2.new(1, -2 * INSET, 0, 22)

	local down = textButton(controls, prefix .. "Down", localized("musicDown"), SAND)
	down.Position = UDim2.fromOffset(INSET, top + 24)
	down.Size = UDim2.fromOffset(48, BUTTON_HEIGHT)

	local up = textButton(controls, prefix .. "Up", localized("musicUp"), SAND)
	up.Position = UDim2.fromOffset(INSET + 54, top + 24)
	up.Size = UDim2.fromOffset(48, BUTTON_HEIGHT)

	local mute = textButton(controls, prefix .. "Mute", localized("musicMute"), SAND)
	mute.Position = UDim2.fromOffset(INSET + 108, top + 24)
	mute.Size = UDim2.new(1, -(2 * INSET + 108), 0, BUTTON_HEIGHT)
	return value, down, up, mute
end

local valueLabel, downButton, upButton, muteButton = makeRow("", INSET)
local fxValueLabel, fxDownButton, fxUpButton, fxMuteButton = makeRow("Fx", INSET + 74)

local footer = Instance.new("Frame")
footer.Name = "Footer"
footer.BackgroundTransparency = 1
footer.BorderSizePixel = 0
footer.Parent = panel

local status = textLabel(footer, "Status", "", UiTheme.TextSize.Small)
status.Size = UDim2.new(1, -(CLOSE_WIDTH + 8), 1, 0)
status.TextWrapped = true

local closeButton = textButton(footer, "CloseButton", localized("musicClose"), SAND)
closeButton.AnchorPoint = Vector2.new(1, 1)
closeButton.Position = UDim2.fromScale(1, 1)
closeButton.Size = UDim2.fromOffset(CLOSE_WIDTH, BUTTON_HEIGHT)
UiKit.setButtonKind(closeButton, "close")
UiKit.setIcon(closeButton, "close", "left")
UiKit.cornerClose(closeButton)

UiKit.bindDialog(gui, { frame = panel, list = controls, footer = footer, rightHeader = title }, UiTheme.Dialogs.Music)
-- Desktop: the Close sits on the window corner, so the status line takes the whole footer.
UiKit.onLayout(gui, function(m)
	status.Size = if m.compact then UDim2.new(1, -(CLOSE_WIDTH + 8), 1, 0) else UDim2.fromScale(1, 1)
end)

-- Volume state -------------------------------------------------------------------------------

type ChannelSpec = {
	action: string,
	attribute: string,
	field: string,
	default: number,
	onKey: string,
	offKey: string,
	value: TextLabel,
	down: TextButton,
	up: TextButton,
	mute: TextButton,
	apply: (number) -> (),
}

type Channel = {
	render: () -> (),
	setVolume: (number) -> (),
	applyServer: (number) -> (),
	attributeVolume: () -> number?,
	current: () -> number,
}

-- One volume channel (CM2-G18): the shown/heard value, the server round trip, the attribute
-- handler and the row's buttons. The status label is shared.
local function makeChannel(spec: ChannelSpec): Channel
	local volume = spec.default -- shown and heard
	local confirmed = spec.default -- last server value
	local lastAudible = spec.default -- last non-zero value, for Unmute
	local inFlight = false
	local token = 0

	local function render()
		if volume <= 0 then
			spec.value.Text = localized(spec.offKey)
			spec.mute.Text = localized("musicUnmute")
		else
			spec.value.Text = localizedFormat(spec.onKey, MusicSettings.percent(volume))
			spec.mute.Text = localized("musicMute")
		end
		UiKit.setEnabled(spec.down, volume > 0, SAND)
		UiKit.setEnabled(spec.up, volume < 1, SAND)
	end

	local function setVolume(value: number)
		volume = value
		spec.apply(value)
		render()
		if value > 0 then
			lastAudible = value
		end
	end

	local flush: () -> ()

	local function schedule()
		token += 1
		local mine = token
		task.delay(Config.SendDebounceSeconds, function()
			if token == mine then
				flush()
			end
		end)
	end

	flush = function()
		if inFlight or volume == confirmed then
			return
		end
		inFlight = true
		local sent = volume
		local response = UiKit.request(businessAction, spec.action, { volume = sent })
		inFlight = false
		local data = response.data
		local stored = if type(data) == "table" then data[spec.field] else nil
		if response.ok == true and type(stored) == "number" and MusicSettings.isValid(stored) then
			confirmed = stored
			status.Text = ""
			if volume ~= confirmed then
				schedule()
			end
			return
		end
		local code = response.errorCode
		status.Text =
			localized(if type(code) == "string" and BUSY_CODES[code] then "shopErrorBusy" else "rewardErrorFailed")
		if volume == sent then
			setVolume(confirmed)
		end
	end

	local function change(value: number)
		if value == volume then
			return
		end
		setVolume(value)
		schedule()
	end

	local function attributeVolume(): number?
		local value = player:GetAttribute(spec.attribute)
		if type(value) == "number" and MusicSettings.isValid(value) then
			return value
		end
		return nil
	end

	-- A server value moves the slider only while the player has no unsent or in-flight change.
	local function applyServer(value: number)
		if not inFlight and volume == confirmed then
			setVolume(value)
		end
		confirmed = value
	end

	player:GetAttributeChangedSignal(spec.attribute):Connect(function()
		local value = attributeVolume()
		if value ~= nil then
			applyServer(value)
		end
	end)

	UiKit.onActivated(spec.down, function()
		change(MusicSettings.step(volume, -1))
	end)
	UiKit.onActivated(spec.up, function()
		change(MusicSettings.step(volume, 1))
	end)
	UiKit.onActivated(spec.mute, function()
		change(if volume <= 0 then lastAudible else 0)
	end)

	return {
		render = render,
		setVolume = setVolume,
		applyServer = applyServer,
		attributeVolume = attributeVolume,
		current = function(): number
			return volume
		end,
	}
end

local music = makeChannel({
	action = MUSIC_ACTION,
	attribute = "MusicVolume",
	field = "musicVolume",
	default = MusicSettings.DEFAULT,
	onKey = "musicVolume",
	offKey = "musicMuted",
	value = valueLabel,
	down = downButton,
	up = upButton,
	mute = muteButton,
	apply = function(value: number)
		-- CM2-RADIO1 A1: set directly, as Effects (a frozen tween left the group at 0)
		group.Volume = value
	end,
})

local effects = makeChannel({
	action = EFFECTS_ACTION,
	attribute = "EffectsVolume",
	field = "effectsVolume",
	default = MusicSettings.EFFECTS_DEFAULT,
	onKey = "effectsVolume",
	offKey = "effectsMuted",
	value = fxValueLabel,
	down = fxDownButton,
	up = fxUpButton,
	mute = fxMuteButton,
	apply = Effects.setVolume,
})

-- Panel --------------------------------------------------------------------------------------

local close: () -> ()

local function open()
	UiKit.claimModal(MODAL_ID, close)
	panel.Visible = true
	status.Text = ""
	music.render()
	effects.render()
end

close = function()
	UiKit.releaseModal(MODAL_ID)
	panel.Visible = false
end

UiKit.onActivated(closeButton, close)
UiKit.onActivated(railButton, function()
	if panel.Visible then
		close()
	else
		open()
	end
end)

local function updateReady()
	local ready = player:GetAttribute("CompanyReady") == true
	railButton.Visible = ready
	if not ready and panel.Visible then
		close()
	end
end
player:GetAttributeChangedSignal("CompanyReady"):Connect(updateReady)
updateReady()
music.render()
effects.render()

-- Playback -----------------------------------------------------------------------------------

-- CM2-RADIO1: the radio choice (nil = rotation, 0 = Off, else a TrackIds index).
local function attributeTrack(): number?
	local value = player:GetAttribute("MusicTrack")
	if value ~= nil and MusicSettings.isValidTrack(value) then
		return value :: number
	end
	return nil
end

local trackMode: number? = nil
local modeGeneration = 0
local playingList = "Christmas"
player:GetAttributeChangedSignal("MusicTrack"):Connect(function()
	local value = attributeTrack()
	if value ~= trackMode then
		trackMode = value
		modeGeneration += 1
	end
end)
-- CM2-SEASON2-c: a season change switches the list at once.
ReplicatedStorage:GetAttributeChangedSignal("MarketSeason"):Connect(function()
	modeGeneration += 1
end)

-- One track list: loaded = list index -> loaded Sound; rotation = the loaded indexes in order.
type TrackSet = { loaded: { [number]: Sound }, rotation: { number } }

-- sets.Christmas (TrackIds) and sets.Winter (WinterTrackIds); one rotation position per list.
local function playLoop(sets: { [string]: TrackSet })
	local positions: { [string]: number } = {}
	for name, set in sets do
		if #set.rotation > 0 then
			positions[name] = math.random(1, #set.rotation)
		end
	end
	while true do
		local generation = modeGeneration
		local mode = trackMode
		local listName = MusicSettings.listFor(MarketSeason.current())
		local set = sets[listName]
		if set == nil or #set.rotation == 0 then
			listName = "Christmas"
			set = sets.Christmas
		end
		playingList = listName
		local position = positions[listName]
		local index: number? = if mode ~= nil then mode elseif position ~= nil then set.rotation[position] else nil
		local sound = if mode == 0 or index == nil then nil else set.loaded[index]
		if sound == nil then
			-- Off, or the chosen track did not load: wait for another choice.
			while modeGeneration == generation do
				task.wait(POLL_SECONDS)
			end
			continue
		end
		sound.TimePosition = 0
		sound.Volume = 0
		sound:Play()
		tween(sound, Config.FadeInSeconds, { Volume = Config.TrackVolume })
		while
			sound.IsPlaying
			and modeGeneration == generation
			and sound.TimePosition < sound.TimeLength - Config.FadeOutSeconds
		do
			task.wait(POLL_SECONDS)
		end
		local switching = modeGeneration ~= generation
		local fade = if switching then Config.SwitchFadeSeconds else Config.FadeOutSeconds
		tween(sound, fade, { Volume = 0 })
		task.wait(fade)
		sound:Stop()
		if not switching then
			task.wait(Config.GapSeconds)
			if mode == nil and position ~= nil then
				positions[listName] = position % #set.rotation + 1
			end
		end
	end
end

-- Studio hook (CM2-RADIO1): the radio mode, the playing track and the group volume.
UiKit.setStudioAction("musicstate", function(_: string)
	local playing = ""
	local trackVolume = -1
	for _, child in group:GetChildren() do
		if child:IsA("Sound") and child.IsPlaying then
			playing = child.Name
			trackVolume = child.Volume
			break
		end
	end
	local musicVolume = player:GetAttribute("MusicVolume")
	return {
		ok = true,
		track = trackMode or -1,
		playing = playing,
		volume = group.Volume,
		musicVolume = if type(musicVolume) == "number" then musicVolume else -1,
		channel = music.current(),
		trackVolume = trackVolume,
		list = playingList,
	}
end)

task.spawn(function()
	local deadline = os.clock() + Config.SettingWaitSeconds
	local initial = music.attributeVolume()
	while initial == nil and os.clock() < deadline do
		task.wait(POLL_SECONDS)
		initial = music.attributeVolume()
	end
	if initial ~= nil then
		music.applyServer(initial)
	else
		music.setVolume(music.current())
	end
	local initialEffects = effects.attributeVolume()
	if initialEffects ~= nil then
		effects.applyServer(initialEffects)
	else
		effects.setVolume(MusicSettings.EFFECTS_DEFAULT)
	end
	trackMode = attributeTrack()
	if #sounds == 0 and #winterSounds == 0 then
		return
	end
	local all: { Sound } = table.clone(sounds)
	table.move(winterSounds, 1, #winterSounds, #all + 1, all)
	pcall(ContentProvider.PreloadAsync, ContentProvider, all)
	local function loadSet(list: { Sound }, ids: { number }): TrackSet
		local set: TrackSet = { loaded = {}, rotation = {} }
		for index, sound in ipairs(list) do
			if sound.IsLoaded == false or sound.TimeLength <= 0 then
				warn(string.format("[ChristmasMarket2] music track %d did not load", ids[index]))
			else
				set.loaded[index] = sound
				table.insert(set.rotation, index)
			end
		end
		return set
	end
	local sets = {
		Christmas = loadSet(sounds, TRACK_IDS),
		Winter = loadSet(winterSounds, WINTER_TRACK_IDS),
	}
	if #sets.Christmas.rotation == 0 and #sets.Winter.rotation == 0 then
		return
	end
	playLoop(sets)
end)
