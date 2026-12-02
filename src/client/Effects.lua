--!strict
-- Sound effects (CM2-G18, docs/plans/CM2-G18.md, docs/AUDIO.md): one reusable Sound per key in
-- the client-only SoundGroup "Effects" under SoundService. Click is the built-in UI click
-- (UiTheme.ClickSound); Cash, Notice and Error come from GameConfig.SoundEffects.SoundIds (Roblox's
-- licensed audio library) when present. The group's volume is the player's saved effects volume
-- (Music.client.lua calls setVolume). Never requires UiKit (UiKit requires this module).
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MusicSettings = require(Shared:WaitForChild("MusicSettings"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))

local Config = GameConfig.SoundEffects

local Effects = {}

local group = Instance.new("SoundGroup")
group.Name = "Effects"
group.Volume = MusicSettings.EFFECTS_DEFAULT
group.Parent = SoundService

-- Playable sounds by key; a SoundIds sound that fails to load is removed.
local sounds: { [string]: Sound } = {}
local lastPlayed: { [string]: number } = {}

local function addSound(key: string, soundId: string, volume: number): Sound
	local sound = Instance.new("Sound")
	sound.Name = key
	sound.SoundId = soundId
	sound.Volume = volume
	sound.SoundGroup = group
	sound.Parent = group
	sounds[key] = sound
	return sound
end

local preload: { Instance } = { addSound("Click", UiTheme.ClickSound.id, UiTheme.ClickSound.volume) }
local libraryKeys: { string } = {}
for key, id in pairs(Config.SoundIds) do
	table.insert(preload, addSound(key, MusicSettings.soundId(id), Config.Volumes[key]))
	table.insert(libraryKeys, key)
end
-- CM2-STORM: the looped snowstorm wind (StormBanner.client.lua switches it with setLoop).
local stormConfig = GameConfig.Storm
local windSoundId = stormConfig.WindSoundId
if type(windSoundId) == "number" then
	local wind = addSound("StormWind", MusicSettings.soundId(windSoundId), stormConfig.WindVolume)
	wind.Looped = true
	table.insert(preload, wind)
	table.insert(libraryKeys, "StormWind")
end

task.spawn(function()
	pcall(ContentProvider.PreloadAsync, ContentProvider, preload)
	for _, key in ipairs(libraryKeys) do
		local sound = sounds[key]
		if sound ~= nil and (sound.IsLoaded == false or sound.TimeLength <= 0) then
			warn(string.format("[ChristmasMarket2] effect %s did not load", key))
			sounds[key] = nil
		end
	end
end)

-- Plays the effect `key` from the start; unknown or removed keys and repeats within
-- MinGapSeconds are ignored.
function Effects.play(key: string)
	local sound = sounds[key]
	if sound == nil then
		return
	end
	local now = os.clock()
	local last = lastPlayed[key]
	if last ~= nil and now - last < Config.MinGapSeconds then
		return
	end
	lastPlayed[key] = now
	sound.TimePosition = 0
	sound:Play()
end

-- Starts or stops the looped sound `key`; unknown or removed keys are ignored.
function Effects.setLoop(key: string, on: boolean)
	local sound = sounds[key]
	if sound == nil then
		return
	end
	if on and not sound.IsPlaying then
		sound:Play()
	elseif not on and sound.IsPlaying then
		sound:Stop()
	end
end

function Effects.setVolume(volume: number)
	group.Volume = volume
end

return Effects
