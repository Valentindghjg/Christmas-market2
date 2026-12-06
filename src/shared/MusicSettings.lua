--!strict
-- Music volume rules (CM2-MUSIC, docs/plans/CM2-MUSIC.md): the optional profile field
-- `musicVolume` (nil = default, finite in [0, 1], two decimals). Pure; shared by
-- SaveProfile, SaveSlotService, PlayerSettingsService and Music.client.lua.
local GameConfig = require(script.Parent.GameConfig)

local Config = GameConfig.Music
local STEP = Config.VolumeStep

local MusicSettings = {}
MusicSettings.DEFAULT = Config.DefaultVolume
-- CM2-G18: the optional profile field `effectsVolume` follows the same rules.
MusicSettings.EFFECTS_DEFAULT = GameConfig.SoundEffects.DefaultVolume

local function isFiniteNumber(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Clamps to [0, 1] and rounds to two decimals; nil plus "InvalidVolume" for anything else.
function MusicSettings.normalize(raw: unknown): (number?, string?)
	if not isFiniteNumber(raw) then
		return nil, "InvalidVolume"
	end
	local value = math.clamp(raw :: number, 0, 1)
	return math.floor(value * 100 + 0.5) / 100, nil
end

-- nil (default) or a finite number in [0, 1].
function MusicSettings.isValid(value: unknown): boolean
	if value == nil then
		return true
	end
	return isFiniteNumber(value) and (value :: number) >= 0 and (value :: number) <= 1
end

function MusicSettings.volumeOf(profile): number
	if type(profile) == "table" and type(profile.musicVolume) == "number" then
		return profile.musicVolume
	end
	return MusicSettings.DEFAULT
end

-- CM2-G18: the effects volume of a profile (nil = EFFECTS_DEFAULT).
function MusicSettings.effectsVolumeOf(profile): number
	if type(profile) == "table" and type(profile.effectsVolume) == "number" then
		return profile.effectsVolume
	end
	return MusicSettings.EFFECTS_DEFAULT
end

-- One VolumeStep up (direction 1) or down (direction -1), clamped and rounded.
function MusicSettings.step(volume: number, direction: number): number
	local stepped = MusicSettings.normalize(math.floor(volume / STEP + direction + 0.5) * STEP)
	return stepped :: number
end

function MusicSettings.percent(volume: number): number
	return math.floor(volume * 100 + 0.5)
end

-- CM2-RADIO1: profile field `musicTrack` (nil = rotation, 0 = Off, 1-4 = a TrackIds index looped).
-- Literal on purpose: save validity, never derived from config, so a config change never
-- invalidates a stored profile.
MusicSettings.RADIO_SLOTS = 4

-- nil (rotation) or an integer in [0, RADIO_SLOTS].
function MusicSettings.isValidTrack(value: unknown): boolean
	if value == nil then
		return true
	end
	if type(value) ~= "number" or value ~= value or value ~= math.floor(value) then
		return false
	end
	return value >= 0 and value <= MusicSettings.RADIO_SLOTS
end

-- A requested track (nil is not a request); nil plus "InvalidTrack" for anything else.
function MusicSettings.normalizeTrack(raw: unknown): (number?, string?)
	if raw ~= nil and MusicSettings.isValidTrack(raw) then
		return raw :: number, nil
	end
	return nil, "InvalidTrack"
end

-- The stored track of a profile, nil when it never picked one.
function MusicSettings.trackOf(profile): number?
	if type(profile) == "table" and type(profile.musicTrack) == "number" then
		return profile.musicTrack
	end
	return nil
end

-- CM2-SEASON2-c: the track list a season plays: "Winter" in Winter once WinterTrackIds has ids,
-- else "Christmas" (TrackIds).
function MusicSettings.listFor(season: unknown): string
	if season == "Winter" and #GameConfig.Music.WinterTrackIds > 0 then
		return "Winter"
	end
	return "Christmas"
end

-- CM2-SEASON2-c: the track ids of the season's list.
function MusicSettings.trackIdsFor(season: unknown): { number }
	if MusicSettings.listFor(season) == "Winter" then
		return GameConfig.Music.WinterTrackIds
	end
	return GameConfig.Music.TrackIds
end

-- The Sound.SoundId of a GameConfig.Music.TrackIds entry (asset IDs stay out of client files).
function MusicSettings.soundId(id: number): string
	return "rbxassetid://" .. string.format("%d", id)
end

return MusicSettings
