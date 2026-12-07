--!strict
-- Pure player-profile schema (CM2-S1): the saves a player can choose from. The profile is
-- lock-free; SaveSlotService applies every change as one UpdateAsync transform.
local AdventCalendar = require(script.Parent.AdventCalendar)
local CommunityBoost = require(script.Parent.CommunityBoost)
local DailyRewards = require(script.Parent.DailyRewards)
local GameConfig = require(script.Parent.GameConfig)
local MusicSettings = require(script.Parent.MusicSettings)
local SaveSummary = require(script.Parent.SaveSummary)
local WelcomeGift = require(script.Parent.WelcomeGift)

local SaveProfile = {}
-- v2 (CM2-SAVESTAT): entry `summary` and profile `summaryBackfill`; see SaveProfile.migrate.
SaveProfile.VERSION = 2

local SAVES = GameConfig.Saves
local ROLES = { Owner = true, Member = true }
local SIZES = { Solo = true, Duo = true, Trio = true, Quad = true }
local LEGACY_STATES = { Pending = true, Done = true, None = true }

local function isFiniteInteger(value: unknown): boolean
	return type(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and value == math.floor(value)
end

local function isTimestamp(value: unknown): boolean
	return isFiniteInteger(value) and (value :: number) >= 0
end

function SaveProfile.new(userId: number, now: number)
	return {
		profileVersion = SaveProfile.VERSION,
		userId = userId,
		createdAt = now,
		updatedAt = now,
		saves = {},
		nextSaveNumber = 1,
		lastSaveId = nil,
		legacyState = "Pending",
		legacySaveId = nil,
		recentCreates = {},
		-- CM2-49: the player was already offered the guided tutorial (no version bump).
		tutorialOffered = false,
	}
end

SaveProfile.KEY_MAX_LENGTH = 50 -- Roblox DataStore key limit (KeyNameLimit)
SaveProfile.SAVE_ID_MAX_LENGTH = 36

-- Decimal text of a user ID. Luau `tostring` writes 19-digit numbers in exponent form, so
-- every key or ID that contains a user ID uses this instead.
function SaveProfile.userIdText(userId: number): string
	return string.format("%d", userId)
end

-- `<ownerUserId>_<16 lowercase hex>` from GUID chars 17-32; at most 36 chars, so
-- `company:save:<saveId>` stays within the 50-char key limit for a 19-digit user ID.
function SaveProfile.newSaveId(userId: number, guid: string): string
	local hex = string.lower((string.gsub(guid, "-", "")))
	return SaveProfile.userIdText(userId) .. "_" .. string.sub(hex, 17, 32)
end

-- `<ownerUserId>_<16 lowercase hex>`: 1-19 digits, at most 36 bytes.
function SaveProfile.isSaveId(value: unknown): boolean
	if type(value) ~= "string" or #value > SaveProfile.SAVE_ID_MAX_LENGTH then
		return false
	end
	local digits, hex = string.match(value, "^(%d+)_(%x+)$")
	return digits ~= nil
		and hex ~= nil
		and #digits >= 1
		and #digits <= 19
		and #hex == 16
		and string.find(hex, "%u") == nil
end

-- The owner's user ID from the digits before the underscore of a save ID (CM2-S2).
function SaveProfile.ownerUserIdOf(saveId: unknown): number?
	if not SaveProfile.isSaveId(saveId) then
		return nil
	end
	local digits = string.match(saveId :: string, "^(%d+)_")
	return tonumber(digits)
end

-- Returns the trimmed name with single spaces, or nil plus "NameInvalid".
function SaveProfile.normalizeName(raw: unknown): (string?, string?)
	if type(raw) ~= "string" or #raw > SAVES.NamePayloadMaxBytes or utf8.len(raw) == nil then
		return nil, "NameInvalid"
	end
	if string.find(raw, "%c") or string.find(raw, "#", 1, true) then
		return nil, "NameInvalid"
	end
	local trimmed = string.match(raw, "^%s*(.-)%s*$") or ""
	local collapsed = string.gsub(trimmed, "%s+", " ")
	local length = utf8.len(collapsed)
	if length == nil or length < 1 or length > SAVES.NameMaxLength then
		return nil, "NameInvalid"
	end
	return collapsed, nil
end

-- The typed confirmation matches the save name, ignoring case and extra spaces.
function SaveProfile.confirmMatches(name: unknown, typed: unknown): boolean
	local normalized = SaveProfile.normalizeName(typed)
	return normalized ~= nil and type(name) == "string" and string.lower(normalized) == string.lower(name)
end

function SaveProfile.find(profile, saveId: unknown)
	if type(profile) ~= "table" or type(profile.saves) ~= "table" then
		return nil, nil
	end
	for index, entry in ipairs(profile.saves) do
		if entry.saveId == saveId then
			return entry, index
		end
	end
	return nil, nil
end

-- Case-insensitive; exceptSaveId skips the save that is being renamed. Only the player's own
-- saves count: Member entries all carry the shared placeholder name (CM2-S2).
function SaveProfile.nameTaken(profile, name: string, exceptSaveId: string?): boolean
	local lowered = string.lower(name)
	for _, entry in ipairs(profile.saves) do
		if
			entry.role == "Owner"
			and entry.saveId ~= exceptSaveId
			and type(entry.name) == "string"
			and string.lower(entry.name) == lowered
		then
			return true
		end
	end
	return false
end

local function validEntry(entry): boolean
	return type(entry) == "table"
		and SaveProfile.isSaveId(entry.saveId)
		and type(entry.name) == "string"
		and SaveProfile.normalizeName(entry.name) == entry.name
		and ROLES[entry.role] == true
		and SIZES[entry.size] == true
		and isTimestamp(entry.createdAt)
		and isTimestamp(entry.lastPlayedAt)
		-- CM2-PP: the last plot this player played the save on (no version bump).
		and (entry.lastPlotId == nil or (type(entry.lastPlotId) == "string" and #entry.lastPlotId >= 1 and #entry.lastPlotId <= 32))
		-- CM2-SAVESTAT (v2): the save-card summary; nil = unknown.
		and (entry.summary == nil or SaveSummary.isValid(entry.summary))
end

local function isArray(value): boolean
	if type(value) ~= "table" then
		return false
	end
	local count = 0
	for _ in pairs(value) do
		count += 1
	end
	return count == #value
end

function SaveProfile.validate(profile): boolean
	if type(profile) ~= "table" or profile.profileVersion ~= SaveProfile.VERSION then
		return false
	end
	if not isFiniteInteger(profile.userId) or profile.userId < 0 then
		return false
	end
	if not isTimestamp(profile.createdAt) or not isTimestamp(profile.updatedAt) then
		return false
	end
	if not isArray(profile.saves) or #profile.saves > SAVES.MaxSavesPerPlayer then
		return false
	end
	local seen = {}
	for _, entry in ipairs(profile.saves) do
		if not validEntry(entry) or seen[entry.saveId] then
			return false
		end
		seen[entry.saveId] = true
	end
	if not isFiniteInteger(profile.nextSaveNumber) or profile.nextSaveNumber < 1 then
		return false
	end
	if profile.lastSaveId ~= nil and not SaveProfile.isSaveId(profile.lastSaveId) then
		return false
	end
	if not LEGACY_STATES[profile.legacyState] then
		return false
	end
	if profile.legacySaveId ~= nil and not SaveProfile.isSaveId(profile.legacySaveId) then
		return false
	end
	if not isArray(profile.recentCreates) or #profile.recentCreates > SAVES.RecentCreates then
		return false
	end
	for _, created in ipairs(profile.recentCreates) do
		if
			type(created) ~= "table"
			or type(created.requestId) ~= "string"
			or not SaveProfile.isSaveId(created.saveId)
		then
			return false
		end
	end
	if profile.tutorialOffered ~= nil and type(profile.tutorialOffered) ~= "boolean" then
		return false
	end
	-- CM2-G11: optional daily reward streak; nil = never claimed.
	if not DailyRewards.isValid(profile.daily) then
		return false
	end
	-- CM2-A1: optional Advent calendar doors; nil = none opened yet.
	if not AdventCalendar.isValid(profile.advent) then
		return false
	end
	-- CM2-MUSIC: nil = default
	if not MusicSettings.isValid(profile.musicVolume) then
		return false
	end
	-- CM2-G18: nil = default
	if not MusicSettings.isValid(profile.effectsVolume) then
		return false
	end
	-- CM2-RADIO1: nil = rotation
	if not MusicSettings.isValidTrack(profile.musicTrack) then
		return false
	end
	-- CM2-SAVESTAT (v2): nil = backfill done.
	if profile.summaryBackfill ~= nil and profile.summaryBackfill ~= "Pending" then
		return false
	end
	-- CM2-ONB6: nil = not granted (no version bump)
	if not WelcomeGift.isGuard(profile.welcomeGiftAt) then
		return false
	end
	-- CM2-COMMBOOST: nil = not claimed (no version bump)
	if not CommunityBoost.isGuard(profile.communityBoostAt) then
		return false
	end
	-- CM2-STARTERBOOST: nil = not granted (no version bump)
	if not WelcomeGift.isGuard(profile.starterBoostAt) then
		return false
	end
	-- CM2-STARTERBOOST B: nil = not a newcomer (no version bump)
	local newcomerSeconds = profile.newcomerSeconds
	if
		not (
			WelcomeGift.isGuard(newcomerSeconds)
			and (newcomerSeconds == nil or newcomerSeconds <= GameConfig.NewcomerBoost.Seconds)
		)
	then
		return false
	end
	return true
end

-- Brings a stored profile to VERSION inside an UpdateAsync transform (pure, never yields).
-- Returns (profile, changed); (nil, false) for a non-table or an unknown version, which stays
-- untouched. v1 -> v2 marks the summary backfill pending when the profile has saves; the
-- backfill itself reads the saves later, outside the transform (SaveSlotService).
function SaveProfile.migrate(stored: any): (any?, boolean)
	if type(stored) ~= "table" then
		return nil, false
	end
	if stored.profileVersion == 2 then
		return stored, false
	end
	if stored.profileVersion ~= 1 then
		return nil, false
	end
	stored.profileVersion = 2
	if type(stored.saves) == "table" and #stored.saves > 0 then
		stored.summaryBackfill = "Pending"
	end
	return stored, true
end

-- Entries for the save picker: last played first, then newest, then by ID.
function SaveProfile.listView(profile, activeSaveId: string?)
	local view = {}
	for _, entry in ipairs(profile.saves) do
		table.insert(view, {
			saveId = entry.saveId,
			name = entry.name,
			role = entry.role,
			size = entry.size,
			createdAt = entry.createdAt,
			lastPlayedAt = entry.lastPlayedAt,
			active = entry.saveId == activeSaveId,
			lastPlayed = profile.lastSaveId ~= nil and entry.saveId == profile.lastSaveId,
			summary = if entry.summary ~= nil then SaveSummary.copy(entry.summary) else nil,
		})
	end
	table.sort(view, function(a, b)
		if a.lastPlayedAt ~= b.lastPlayedAt then
			return a.lastPlayedAt > b.lastPlayedAt
		end
		if a.createdAt ~= b.createdAt then
			return a.createdAt > b.createdAt
		end
		return a.saveId < b.saveId
	end)
	return view
end

return SaveProfile
