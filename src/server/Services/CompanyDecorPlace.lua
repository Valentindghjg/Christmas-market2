--!strict
-- Placing decor from the crate (CM2-DECO3, docs/plans/CM2-DECO3.md): a mixin that
-- CompanyStateService installs. Decor.Place and Decor.PickUp run inside _dispatch (idempotency,
-- members and limits come from handle); the spot, crate and limit checks live in
-- shared/DecorPlacement.lua. The placement id is "decor:" .. requestId (R4). Trusted server code
-- (the plot's Decor folder, main.server.lua) follows every change through the handler.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary"))
local CocoaMachine = require(Shared:WaitForChild("CocoaMachine")) -- CM2-COCOA1
local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))

local CompanyDecorPlace = {}

local function artRoot(): Instance?
	if typeof(ReplicatedStorage) ~= "Instance" then
		return nil -- headless fake
	end
	return ArtLibrary.root(ReplicatedStorage)
end

local function isCount(value: unknown): boolean
	return type(value) == "number" and value == math.floor(value) and value >= 0 and value <= 999
end

function CompanyDecorPlace.install(CompanyStateService)
	-- R1: footprint AND (model or the DECO1 Studio override true); override false blocks.
	function CompanyStateService:decorPlaceable(id: unknown): boolean
		return DecorPlacement.isPlaceable(id, artRoot(), self._decorGateOverride)
	end

	function CompanyStateService:_placeDecor(state, payload, requestId: string): (boolean, any)
		return DecorPlacement.place(state, payload, "decor:" .. requestId, self:decorPlaceable(payload.itemId))
	end

	function CompanyStateService:_pickUpDecor(state, payload): (boolean, any)
		return DecorPlacement.pickUp(state, payload.placementId)
	end

	-- CM2-32/33a R1: Decor.Move changes x/z/yaw of one placement (spot checked on the saved state).
	function CompanyStateService:_moveDecor(state, payload): (boolean, any)
		return DecorPlacement.move(state, payload)
	end

	function CompanyStateService:decorCrateView(state)
		return DecorPlacement.crateView(state, function(id: string): boolean
			return self:decorPlaceable(id)
		end)
	end

	function CompanyStateService:setDecorChangedHandler(handler: (companyId: string, placements: any) -> ())
		self._decorChanged = handler
	end

	function CompanyStateService:_notifyDecor(companyId: string, session)
		local handler = self._decorChanged
		if handler and self._sessions[companyId] == session then
			local ok, err = pcall(handler, companyId, DecorPlacement.copy(session.state.decorPlacements))
			if not ok then
				warn(string.format("[ChristmasMarket2] decor sync failed for %s: %s", companyId, tostring(err)))
			end
		end
	end

	-- Studio test instrument only (StudioTestService decorCrate): sets one crate count, 0 removes.
	function CompanyStateService:setDecorCrateForTest(companyId: string, itemId: unknown, count: unknown): boolean
		-- CM2-COCOA1: the machine's crate is the save flag (cocoaOwned), never a count.
		if DecorFootprint.size(itemId) == nil or not isCount(count) or CocoaMachine.isMachine(itemId) then
			return false
		end
		local session = self._sessions[companyId]
		if not session or not session.healthy then
			return false
		end
		local entered = self:_withSession(companyId, session, function(state)
			state.decorInventory[itemId :: string] = if (count :: number) > 0 then count else nil
			state.revision += 1
			session.dirty = true
			return true
		end)
		return entered
	end

	-- Studio test instrument only (StudioTestService decorClear): removes every placement; the
	-- crate is not refilled.
	function CompanyStateService:clearDecorForTest(companyId: string): boolean
		local session = self._sessions[companyId]
		if not session or not session.healthy then
			return false
		end
		local entered = self:_withSession(companyId, session, function(state)
			state.decorPlacements = {}
			state.revision += 1
			session.dirty = true
			return true
		end)
		if entered then
			self:_notifyDecor(companyId, session)
		end
		return entered
	end
end

return CompanyDecorPlace
