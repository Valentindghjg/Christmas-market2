--!strict
-- SaveSlotStart: the server-side start of a joining player (CM2-KID1). Picks the save to start
-- (the last-played one, else the most recently played Owner save, else the first), creates one
-- Solo save for a player without saves, and says whether the player taps a lot first.
-- Methods of SaveSlotService, merged by SaveSlotService.lua (CM2-RF).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local SaveProfile = require(Shared:WaitForChild("SaveProfile"))
local SaveSlotShared = require(script.Parent:WaitForChild("SaveSlotShared"))

local SaveSlotService: any = {}

local SAVES = GameConfig.Saves
local newEntry = SaveSlotShared.newEntry
local storedProfile = SaveSlotShared.storedProfile

-- The save a joining player starts: lastSaveId, else the Owner save played last (a tie keeps
-- the lower index), else the first Owner save, else the first save; nil without saves.
function SaveSlotService:_startEntry(profile): any?
	local last = SaveProfile.find(profile, profile.lastSaveId)
	if last ~= nil then
		return last
	end
	local latest = nil
	for _, entry in ipairs(profile.saves) do
		if entry.role == "Owner" and entry.lastPlayedAt > 0 then
			if latest == nil or entry.lastPlayedAt > latest.lastPlayedAt then
				latest = entry
			end
		end
	end
	if latest ~= nil then
		return latest
	end
	for _, entry in ipairs(profile.saves) do
		if entry.role == "Owner" then
			return entry
		end
	end
	return profile.saves[1]
end

-- Creates one Solo save with the default name when the stored profile has none. "No saves" is
-- re-checked inside the transform, so two servers or a rejoin create at most one save.
-- Returns (profile, created, errorCode).
function SaveSlotService:_ensureStartSave(userId: number): (any?, boolean, string?)
	local saveId = self._newSaveId(userId)
	local now = self._clock()
	local created = false
	local profile, ensureError = self:_updateProfile(userId, function(stored)
		created = false
		local current, storedError = storedProfile(stored)
		if not current then
			return nil, false, storedError
		end
		if #current.saves > 0 then
			return current, false
		end
		table.insert(
			current.saves,
			newEntry(saveId, string.format(SAVES.DefaultNameFormat, current.nextSaveNumber), now, "Solo")
		)
		current.nextSaveNumber += 1
		created = true
		return current, true
	end)
	if not profile then
		return nil, false, ensureError
	end
	return profile, created, nil
end

function SaveSlotService:_startChoice(userId: number): (any?, string?)
	local profile, profileError = self:_openProfile(userId)
	if not profile then
		return nil, profileError
	end
	if self._active[userId] ~= nil then
		return nil, "AlreadyPlaying"
	end
	local created = false
	local entry = self:_startEntry(profile)
	if entry == nil then
		local ensured, wasCreated, ensureError = self:_ensureStartSave(userId)
		if not ensured then
			return nil, ensureError
		end
		created = wasCreated
		entry = self:_startEntry(ensured)
		if entry == nil then
			return nil, "ProfileCorrupt"
		end
	end
	local lastPlotId = entry.lastPlotId
	return {
		saveId = entry.saveId,
		created = created,
		pick = entry.role == "Owner" and entry.lastPlayedAt == 0,
		preferPlotId = if type(lastPlotId) == "string" then lastPlotId else nil,
	},
		nil
end

-- The start of a joining player, serialized with the player's save actions.
function SaveSlotService:startChoice(userId: number): (any?, string?)
	if self._closing then
		return nil, "ServerShuttingDown"
	end
	if self._busy[userId] then
		return nil, "SaveActionBusy"
	end
	self._busy[userId] = true
	local called, choice, choiceError = pcall(self._startChoice, self, userId)
	self._busy[userId] = nil
	self:_runPendingKick(userId)
	if not called then
		warn(string.format("[ChristmasMarket2] startChoice failed for %d: %s", userId, tostring(choice)))
		return nil, "InternalError"
	end
	return choice, choiceError
end

return SaveSlotService
