--!strict
-- SaveSlotJoin: join from the air (CM2-SPAWN): lot list, lot hold, save start. A browsing
-- player holds one lot (PlotService holds); Save.Start loads a save on the held lot, creating
-- one Solo save for a player without saves (once, through _ensureStartSave).
-- Methods of SaveSlotService, merged by SaveSlotService.lua (CM2-RF).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local LotChoice = require(Shared:WaitForChild("LotChoice"))
local MapLayout = require(Shared:WaitForChild("MapLayout"))
local SaveProfile = require(Shared:WaitForChild("SaveProfile"))
local SaveSlotShared = require(script.Parent:WaitForChild("SaveSlotShared"))

local SaveSlotService: any = {}

local SAVES = GameConfig.Saves
local START = GameConfig.Start
local failure = SaveSlotShared.failure
local companyIdOf = SaveSlotShared.companyIdOf
local saveIdOf = SaveSlotShared.saveIdOf

-- A first visit: no saves, or only one Owner save that was never played.
function SaveSlotService:_firstVisit(profile): boolean
	local saves = profile.saves
	return #saves == 0 or (#saves == 1 and saves[1].role == "Owner" and saves[1].lastPlayedAt == 0)
end

-- Save.Lots: every plot with whether the caller can hold it, and the list's start index.
function SaveSlotService:_lots(userId: number)
	local ids = self._plots:plotIds()
	local heldPlotId = self._plots:heldPlot(userId)
	local rows = {}
	local heldIndex = nil
	for index, plotId in ipairs(ids) do
		local spot = MapLayout.PLOTS[index]
		local holdUser = self._plots:holdUserOf(plotId)
		local mine = holdUser == userId
		table.insert(rows, {
			plotId = plotId,
			number = index,
			side = if spot and spot.z < 0 then "South" else "North",
			free = self._plots:holderOf(plotId) == nil and (holdUser == nil or mine),
			mine = mine,
		})
		if plotId == heldPlotId then
			heldIndex = index
		end
	end
	local startIndex = heldIndex
	if startIndex == nil then
		local nearestId = LotChoice.nearestToCentre(rows)
		if nearestId ~= nil then
			startIndex = table.find(ids, nearestId)
		end
	end
	return {
		ok = true,
		data = { total = #ids, plots = rows, heldPlotId = heldPlotId, startIndex = startIndex or 1 },
	}
end

-- Save.Hold: holds one lot for the browsing player and returns the save panel's data.
function SaveSlotService:_hold(userId: number, profile, payload)
	if self._active[userId] ~= nil then
		return failure("AlreadyPlaying")
	end
	local plotId, holdError = self._plots:hold(userId, payload.plotId, START.HoldSeconds)
	if plotId == nil then
		return failure(holdError)
	end
	return {
		ok = true,
		data = {
			plotId = plotId,
			seconds = START.HoldSeconds,
			firstVisit = self:_firstVisit(profile),
			saves = self:_listView(profile, nil, true),
			maxSaves = SAVES.MaxSavesPerPlayer,
		},
	}
end

-- Save.Release: the player went back; the held lot is free again.
function SaveSlotService:_release(userId: number)
	return { ok = true, data = { released = self._plots:releaseHold(userId) } }
end

-- Save.Start: loads the chosen save (nil: the start save, created once for a player without
-- saves) on the held lot. A second Start after success returns the same result.
function SaveSlotService:_start(userId: number, profile, payload)
	local active = self._active[userId]
	if active ~= nil then
		if payload.saveId == nil or companyIdOf(payload.saveId) == active then
			return {
				ok = true,
				data = { saveId = saveIdOf(active), plotId = self._plots:getPlot(active), created = false },
			}
		end
		return failure("AlreadyPlaying")
	end
	local created = false
	local entry = nil
	if payload.saveId == nil then
		entry = self:_startEntry(profile)
		if entry == nil then
			local ensured, wasCreated, ensureError = self:_ensureStartSave(userId)
			if not ensured then
				return failure(ensureError)
			end
			created = wasCreated
			entry = self:_startEntry(ensured)
			if entry == nil then
				return failure("ProfileCorrupt")
			end
		end
	else
		entry = SaveProfile.find(profile, payload.saveId)
		if entry == nil then
			return failure("SaveNotFound")
		end
	end
	local saveId = entry.saveId
	local companyId = companyIdOf(saveId)
	local needsPick = self:_needsPick(companyId)
	local useHold = self._plots:hasHold(userId) and needsPick
	if not self._plots:hasHold(userId) and needsPick and self._plots:freeCount() > 0 then
		return failure("NoHold")
	end
	local arrival = self._arrivals[userId]
	local played, playError, data = self:_play(userId, saveId, {
		holdUserId = if useHold then userId else nil,
		attempt = if arrival and arrival.saveId == saveId then arrival.attempt else nil,
	})
	if not played then
		return { ok = false, errorCode = playError or "InternalError", data = data }
	end
	self._arrivals[userId] = nil
	self._plots:releaseHold(userId)
	return { ok = true, data = { saveId = saveId, plotId = data and data.plotId, created = created } }
end

-- The first of the player's saves that is live on this server (played here or holding a plot
-- here); nil without a cached profile.
function SaveSlotService:liveSaveFor(userId: number): string?
	local profile = self._profiles[userId]
	if profile == nil then
		return nil
	end
	for _, row in ipairs(self:_listView(profile)) do
		if not self:_needsPick(companyIdOf(row.saveId)) then
			return row.saveId
		end
	end
	return nil
end

return SaveSlotService
