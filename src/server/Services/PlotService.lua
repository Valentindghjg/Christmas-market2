--!strict
-- Allocates plots to holders (company IDs, CM2-S1) without trusting any client-selected
-- plot identifier. Plots are claimed in the configured order.
-- CM2-SPAWN: a browsing player can hold one plot for a while (per user, never transferable);
-- a plot with a live hold is not free for anyone else. Nothing here yields.
local PlotService = {}
PlotService.__index = PlotService

function PlotService.new(plotIds, clock: (() -> number)?)
	local self = setmetatable({}, PlotService)
	self._plots = {}
	self._order = {}
	self._byHolder = {}
	self._clock = clock or os.clock
	-- plotId -> { userId, expiresAt }; userId -> plotId.
	self._holds = {}
	self._holdOf = {}
	for _, plotId in ipairs(plotIds) do
		assert(type(plotId) == "string" and #plotId > 0, "invalid plot ID")
		assert(self._plots[plotId] == nil, "duplicate plot ID")
		self._plots[plotId] = false
		table.insert(self._order, plotId)
	end
	return self
end

local function isHolder(holderId: unknown): boolean
	return type(holderId) == "string" and #holderId > 0
end

-- The live hold record of a plot; nil when there is none or it expired.
function PlotService:_liveHold(plotId: string): { userId: number, expiresAt: number }?
	local record = self._holds[plotId]
	if record ~= nil and self._clock() < record.expiresAt then
		return record
	end
	return nil
end

-- Free for a claim: nobody claimed it and nobody holds it.
function PlotService:_free(plotId: string): boolean
	return self._plots[plotId] == false and self:_liveHold(plotId) == nil
end

-- An existing claim keeps its plot; otherwise the preferred plot when free, else the first free one.
function PlotService:claim(holderId: string, preferredPlotId: string?): (string?, string?)
	if not isHolder(holderId) then
		return nil, "InvalidHolder"
	end
	local existing = self._byHolder[holderId]
	if existing then
		return existing, nil
	end
	local chosen = nil
	if type(preferredPlotId) == "string" and self:_free(preferredPlotId) then
		chosen = preferredPlotId
	else
		for _, plotId in ipairs(self._order) do
			if self:_free(plotId) then
				chosen = plotId
				break
			end
		end
	end
	if chosen == nil then
		return nil, "NoPlotsAvailable"
	end
	self._plots[chosen] = holderId
	self._byHolder[holderId] = chosen
	return chosen, nil
end

-- CM2-PP: claims exactly the requested plot. The client-chosen id is only honoured when free; an
-- existing claim of the holder keeps its plot and the requested id is ignored.
function PlotService:claimExact(holderId: string, plotId: string): (string?, string?)
	if not isHolder(holderId) then
		return nil, "InvalidHolder"
	end
	local existing = self._byHolder[holderId]
	if existing then
		return existing, nil
	end
	if not self:has(plotId) then
		return nil, "UnknownPlot"
	end
	if not self:_free(plotId) then
		return nil, "PlotTaken"
	end
	self._plots[plotId] = holderId
	self._byHolder[holderId] = plotId
	return plotId, nil
end

function PlotService:release(holderId: string): boolean
	local plotId = self._byHolder[holderId]
	if not plotId then
		return false
	end
	self._plots[plotId] = false
	self._byHolder[holderId] = nil
	return true
end

function PlotService:owns(holderId: string, plotId: string): boolean
	return self._byHolder[holderId] == plotId and self._plots[plotId] == holderId
end

function PlotService:getPlot(holderId: string): string?
	return self._byHolder[holderId]
end

-- The holder (company ID) that claimed this plot; nil for a free, unknown or non-string plot.
function PlotService:holderOf(plotId: unknown): string?
	if type(plotId) ~= "string" then
		return nil
	end
	local holder = self._plots[plotId]
	if type(holder) == "string" then
		return holder
	end
	return nil
end

-- CM2-PP: true for a plot id this service manages.
function PlotService:has(plotId: unknown): boolean
	return type(plotId) == "string" and self._plots[plotId] ~= nil
end

-- CM2-PP: the configured plot ids in claim order (a copy).
function PlotService:plotIds(): { string }
	return table.clone(self._order)
end

function PlotService:freeCount(): number
	local count = 0
	for _, plotId in ipairs(self._order) do
		if self:_free(plotId) then
			count += 1
		end
	end
	return count
end

-- Lot holds (CM2-SPAWN) -----------------------------------------------------------------------

-- Holds plotId for userId for `seconds`; the user's hold on any other plot is released and the
-- same plot again renews it.
function PlotService:hold(userId: number, plotId: string, seconds: number): (string?, string?)
	if not self:has(plotId) then
		return nil, "UnknownPlot"
	end
	if self._plots[plotId] ~= false then
		return nil, "PlotTaken"
	end
	local live = self:_liveHold(plotId)
	if live ~= nil and live.userId ~= userId then
		return nil, "PlotTaken"
	end
	local previous = self._holdOf[userId]
	if previous ~= nil and previous ~= plotId then
		self:releaseHold(userId)
	end
	self._holds[plotId] = { userId = userId, expiresAt = self._clock() + seconds }
	self._holdOf[userId] = plotId
	return plotId, nil
end

function PlotService:releaseHold(userId: number): boolean
	local plotId = self._holdOf[userId]
	if plotId == nil then
		return false
	end
	self._holdOf[userId] = nil
	local record = self._holds[plotId]
	if record ~= nil and record.userId == userId then
		self._holds[plotId] = nil
	end
	return true
end

-- The user's plot while the hold is live.
function PlotService:heldPlot(userId: number): string?
	local plotId = self._holdOf[userId]
	if plotId == nil then
		return nil
	end
	local live = self:_liveHold(plotId)
	if live ~= nil and live.userId == userId then
		return plotId
	end
	return nil
end

-- A hold record of the user exists (live or expired).
function PlotService:hasHold(userId: number): boolean
	return self._holdOf[userId] ~= nil
end

-- The live holder of a plot.
function PlotService:holdUserOf(plotId: string): number?
	if not self:has(plotId) then
		return nil
	end
	local live = self:_liveHold(plotId)
	return if live ~= nil then live.userId else nil
end

-- Converts the user's hold into a claim for holderId. An expired own hold still claims when
-- nobody else took the plot meanwhile.
function PlotService:claimHeld(holderId: string, userId: number): (string?, string?)
	if not isHolder(holderId) then
		return nil, "InvalidHolder"
	end
	local existing = self._byHolder[holderId]
	if existing then
		self:releaseHold(userId)
		return existing, nil
	end
	local plotId = self._holdOf[userId]
	if plotId == nil then
		return nil, "NoHold"
	end
	if self._plots[plotId] ~= false then
		return nil, "PlotTaken"
	end
	local live = self:_liveHold(plotId)
	if live ~= nil and live.userId ~= userId then
		return nil, "PlotTaken"
	end
	self._plots[plotId] = holderId
	self._byHolder[holderId] = plotId
	self:releaseHold(userId)
	return plotId, nil
end

return PlotService
