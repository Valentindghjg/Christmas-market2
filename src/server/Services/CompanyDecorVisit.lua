--!strict
-- Decor appeal, sightseers and tips of the company service (CM2-35c, docs/plans/CM2-35c.md): a
-- mixin that CompanyStateService installs after CompanyCocoa. The NPC credits (npcSightseerArrive,
-- npcDecorStops, npcDecorLook) are server-trusted callers only (CustomerNpcService); amounts come
-- only from GameConfig.DecorAppeal. One tip roll per sightseer visit id (session-only map, R5),
-- at most MaxTipsPerMinute tips per company in a 60-s session window.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BusinessState = require(Shared:WaitForChild("BusinessState"))
local DecorAppeal = require(Shared:WaitForChild("DecorAppeal"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Progression = require(Shared:WaitForChild("Progression"))
local SalesStats = require(Shared:WaitForChild("SalesStats"))
local CustomerOrderService = require(script.Parent:WaitForChild("CustomerOrderService"))

local CompanyDecorVisit = {}

local TIP_WINDOW_SECONDS = 60

local function config()
	return GameConfig.DecorAppeal
end

type Sightseer = { planned: { [string]: boolean }, looked: { [string]: boolean }, rolled: boolean }

-- The session-only sightseer records per visit id, created lazily.
local function sightseersOf(session): { [string]: Sightseer }
	local map = session.sightseers
	if map == nil then
		map = {}
		session.sightseers = map
	end
	return map
end

local function tipTimesOf(session): { number }
	local times = session.decorTipTimes
	if times == nil then
		times = {}
		session.decorTipTimes = times
	end
	return times
end

local function hasPlacement(state, placementId: string): boolean
	local list = state.decorPlacements
	if type(list) ~= "table" then
		return false
	end
	for _, entry in ipairs(list) do
		if type(entry) == "table" and entry.id == placementId then
			return true
		end
	end
	return false
end

function CompanyDecorVisit.install(CompanyStateService)
	-- R3: the extra customer arrivals per pass while the save is available, else 0.
	function CompanyStateService:decorArrivalBoost(companyId: string): number
		if not self:isAvailable(companyId) then
			return 0
		end
		return DecorAppeal.extraStopping(self._sessions[companyId].state)
	end

	-- R3, R7: the sightseer arrivals per pass while the save is available, else 0.
	function CompanyStateService:sightseerRate(companyId: string): number
		if not self:isAvailable(companyId) then
			return 0
		end
		return DecorAppeal.sightseerRate(self._sessions[companyId].state)
	end

	-- R4: a sightseer claims a parking space with customer number 0 (no sequence step). No revision.
	function CompanyStateService:npcSightseerArrive(companyId: string, visitId: string)
		local session = self._sessions[companyId]
		if not session or type(visitId) ~= "string" then
			return false, "CompanyUnavailable"
		end
		local entered, ok, result = self:_withSession(companyId, session, function(state)
			if DecorAppeal.percent(state) <= 0 then
				return false, "NoDecor"
			end
			if CustomerOrderService.freeParking(state, session.npcClaims) < 1 then
				return false, "NoParking"
			end
			local space = CustomerOrderService.freeParkingSpace(state, session.npcClaims)
			session.npcClaims[space] = visitId
			local map = sightseersOf(session)
			for key in pairs(map) do
				if self:_npcClaimOf(session, key) == nil then
					map[key] = nil
				end
			end
			map[visitId] = { planned = {}, looked = {}, rolled = false }
			SalesStats.noteSightseer(state)
			session.dirty = true
			return true,
				{
					space = space,
					customerNumber = 0,
					lotExpansion = state.progression.lotExpansion,
					queuePatience = Progression.queuePatienceSeconds(state),
					token = session.token,
				}
		end)
		if not entered then
			return false, ok
		end
		return ok, result
	end

	-- The look stops of a sightseer at the current placements; each is marked planned.
	function CompanyStateService:npcDecorStops(companyId: string, visitId: string, facing: number, offset: number)
		local session = self._sessions[companyId]
		if not session then
			return false, "CompanyUnavailable"
		end
		local entered, ok, result = self:_withSession(companyId, session, function(state)
			if facing ~= 1 and facing ~= -1 then
				return false, "BadFacing"
			end
			if self:_npcClaimOf(session, visitId) == nil then
				return false, "NoClaim"
			end
			local record = sightseersOf(session)[visitId]
			if record == nil then
				return false, "NotSightseer"
			end
			local stops =
				DecorAppeal.stops(state.decorPlacements, facing, if type(offset) == "number" then offset else 0)
			for _, stop in ipairs(stops) do
				record.planned[stop.placementId] = true
			end
			return true, stops
		end)
		if not entered then
			return false, ok
		end
		return ok, result
	end

	-- R5: one counted look per planned item; the first look rolls the visit's one tip.
	function CompanyStateService:npcDecorLook(companyId: string, visitId: string, placementId: string)
		local session = self._sessions[companyId]
		if not session then
			return false, "CompanyUnavailable"
		end
		local tip = 0
		local entered, ok, result = self:_withSession(companyId, session, function(state)
			if self:_npcClaimOf(session, visitId) == nil then
				return false, "NoClaim"
			end
			local record = sightseersOf(session)[visitId]
			if record == nil then
				return false, "NotSightseer"
			end
			if type(placementId) ~= "string" or not record.planned[placementId] then
				return false, "NotPlanned"
			end
			if record.looked[placementId] then
				return false, "AlreadyLooked"
			end
			if not hasPlacement(state, placementId) then
				return false, "DecorGone"
			end
			record.looked[placementId] = true
			SalesStats.noteDecorVisit(state)
			session.dirty = true
			if not record.rolled then
				record.rolled = true
				local roll = self._decorTipRollOverride
				if roll == nil then
					roll = self._randomRoll()
				end
				local times = tipTimesOf(session)
				local cutoff = self._clock() - TIP_WINDOW_SECONDS
				for index = #times, 1, -1 do
					if times[index] < cutoff then
						table.remove(times, index)
					end
				end
				if (roll :: number) < config().TipChance and #times < config().MaxTipsPerMinute then
					tip = DecorAppeal.tipFor(DecorAppeal.percent(state))
					state.cash += tip
					state.revenue += tip
					SalesStats.noteTip(state, tip)
					BusinessState.record(state, "DecorTip", tip)
					table.insert(times, self._clock())
					state.revision += 1
				end
			end
			return true, { tip = tip, cash = state.cash }
		end)
		if not entered then
			return false, ok
		end
		if ok and tip > 0 then
			local handler = self._decorTipped
			if handler then
				local called, err = pcall(handler, companyId, tip)
				if not called then
					warn(string.format("[ChristmasMarket2] decor tip hook failed for %s: %s", companyId, tostring(err)))
				end
			end
		end
		return ok, result
	end

	function CompanyStateService:setDecorTipHandler(handler: (companyId: string, amount: number) -> ())
		self._decorTipped = handler
	end

	-- Studio test instrument only (StudioTestService decorTipRoll): 0 tips, 1 never, nil rolls.
	function CompanyStateService:setDecorTipRollForTest(roll: number?)
		self._decorTipRollOverride = roll
	end
end

return CompanyDecorVisit
