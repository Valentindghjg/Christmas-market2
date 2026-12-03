--!strict
-- Player settings (CM2-MUSIC, CM2-G18; docs/plans/CM2-MUSIC.md, docs/plans/CM2-G18.md): the
-- validated, rate-limited Settings.SetMusicVolume and Settings.SetEffectsVolume actions and the
-- MusicVolume / EffectsVolume player attributes; CM2-RADIO1 adds Settings.SetMusicTrack and the
-- MusicTrack attribute (profile field `musicTrack`). The volumes live in the player profile
-- (`musicVolume`, `effectsVolume`, nil = default, no SaveProfile.VERSION bump). Headless: every
-- engine call comes in through injected deps (main.server.lua wires Players).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MusicSettings = require(Shared:WaitForChild("MusicSettings"))
local Protocol = require(Shared:WaitForChild("Protocol"))

local Config = GameConfig.Music

-- One channel per settings action (CM2-G18); the limiter buckets per user and `bucket` (CM2-RADIO1:
-- the radio track shares the music-volume bucket).
local CHANNELS = {
	[Protocol.Actions.SettingsSetMusicVolume] = {
		setter = "setMusicVolume",
		attribute = "MusicVolume",
		field = "musicVolume",
		label = "music volume",
		payloadKey = "volume",
		normalize = MusicSettings.normalize,
		bucket = Protocol.Actions.SettingsSetMusicVolume,
	},
	[Protocol.Actions.SettingsSetEffectsVolume] = {
		setter = "setEffectsVolume",
		attribute = "EffectsVolume",
		field = "effectsVolume",
		label = "effects volume",
		payloadKey = "volume",
		normalize = MusicSettings.normalize,
		bucket = Protocol.Actions.SettingsSetEffectsVolume,
	},
	[Protocol.Actions.SettingsSetMusicTrack] = {
		setter = "setMusicTrack",
		attribute = "MusicTrack",
		field = "musicTrack",
		label = "music track",
		payloadKey = "track",
		normalize = MusicSettings.normalizeTrack,
		bucket = Protocol.Actions.SettingsSetMusicVolume,
	},
}

local PlayerSettingsService = {}
PlayerSettingsService.__index = PlayerSettingsService

-- deps: saveSlots, clock(), setAttribute(userId, name, value).
function PlayerSettingsService.new(deps)
	local self = setmetatable({}, PlayerSettingsService)
	self._saveSlots = deps.saveSlots
	self._clock = deps.clock
	self._setAttribute = deps.setAttribute
	self._limiter = Protocol.newRateLimiter(Config.SetLimit.limit, Config.SetLimit.window)
	-- Users whose change is in flight on this server.
	self._busy = {}
	return self
end

local function failure(code: string)
	return { ok = false, errorCode = code }
end

function PlayerSettingsService:handle(userId: number, request)
	local valid, validationError = Protocol.validateRequest(request)
	if not valid then
		return failure(validationError :: string)
	end
	local channel = CHANNELS[request.action]
	if channel == nil then
		return failure("UnknownAction")
	end
	if not Protocol.allowRequest(self._limiter, userId, channel.bucket, self._clock()) then
		return failure("RateLimited")
	end
	local value, valueError = channel.normalize(request.payload[channel.payloadKey])
	if value == nil then
		return failure(valueError or "InvalidRequest")
	end
	if self._busy[userId] then
		return failure("SettingBusy")
	end
	self._busy[userId] = true
	local called, stored, setError = pcall(self._saveSlots[channel.setter], self._saveSlots, userId, value)
	self._busy[userId] = nil
	if not called then
		warn(string.format("[ChristmasMarket2] %s failed for %d: %s", channel.label, userId, tostring(stored)))
		return failure("InternalError")
	end
	if stored == nil then
		return failure(setError or "ProfileUnavailable")
	end
	self._setAttribute(userId, channel.attribute, stored)
	return { ok = true, data = { [channel.field] = stored } }
end

-- Sets MusicVolume, EffectsVolume and MusicTrack for a user with an open profile; does nothing otherwise.
function PlayerSettingsService:refresh(userId: number)
	local open, volume = self._saveSlots:musicVolumeOf(userId)
	if not open then
		return
	end
	self._setAttribute(userId, "MusicVolume", volume)
	local _, effectsVolume = self._saveSlots:effectsVolumeOf(userId)
	self._setAttribute(userId, "EffectsVolume", effectsVolume)
	-- CM2-RADIO1: nil (rotation) clears the attribute.
	local _, track = self._saveSlots:musicTrackOf(userId)
	self._setAttribute(userId, "MusicTrack", track)
end

function PlayerSettingsService:onPlayerJoined(userId: number)
	self:refresh(userId)
end

function PlayerSettingsService:forgetUser(userId: number)
	Protocol.forgetUser(self._limiter, userId)
	self._busy[userId] = nil
end

return PlayerSettingsService
