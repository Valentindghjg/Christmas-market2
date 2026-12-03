--!strict
-- Hot chocolate vending machine of the company service (CM2-COCOA1, docs/plans/CM2-COCOA1.md): a
-- mixin that CompanyStateService installs after CompanyDecorPlace. Cocoa.Buy runs inside
-- _dispatch (idempotency, members and limits come from handle); price and odds come only from
-- GameConfig.CocoaMachine. The NPC credits (npcCocoaRoll, npcCocoaBuy) are server-trusted
-- callers only (CustomerNpcService); the cup is paid once per visit id (session-only map, R5).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary"))
local BusinessState = require(Shared:WaitForChild("BusinessState"))
local CocoaMachine = require(Shared:WaitForChild("CocoaMachine"))
local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local SalesStats = require(Shared:WaitForChild("SalesStats")) -- CM2-35a

local CompanyCocoa = {}

local function config()
	return GameConfig.CocoaMachine
end

local function artRoot(): Instance?
	if typeof(ReplicatedStorage) ~= "Instance" then
		return nil -- headless fake
	end
	return ArtLibrary.root(ReplicatedStorage)
end

-- The session-only roll/pay status per visit id ("skip" | "buyer" | "paid"), created lazily.
local function visitsOf(session): { [string]: string }
	local visits = session.cocoaVisits
	if visits == nil then
		visits = {}
		session.cocoaVisits = visits
	end
	return visits
end

function CompanyCocoa.install(CompanyStateService)
	-- R2: Enabled AND the model Decor/CocoaMachine; the DECO1 Studio override true/false wins.
	function CompanyStateService:cocoaOnSale(): boolean
		local force = self._decorGateOverride
		if force == true then
			return true
		end
		if force == false then
			return false
		end
		return config().Enabled == true and ArtLibrary.find(artRoot(), DecorFootprint.artPath(config().Id)) ~= nil
	end

	-- Cocoa.Buy {}: every check runs before the first change.
	function CompanyStateService:_buyCocoa(state): (boolean, any)
		if not self:cocoaOnSale() then
			return false, "UnknownItem"
		end
		if state.cocoaMachine == true then
			return false, "AlreadyOwned"
		end
		local price = config().Price
		if state.cash < price then
			return false, "InsufficientFunds"
		end
		state.cash -= price
		state.spent += price
		BusinessState.record(state, "CocoaPurchase", -price)
		state.cocoaMachine = true
		return true, { price = price, cash = state.cash }
	end

	function CompanyStateService:cocoaView(state)
		return {
			onSale = self:cocoaOnSale(),
			price = config().Price,
			owned = state.cocoaMachine == true,
			placed = CocoaMachine.placed(state) ~= nil,
		}
	end

	-- R6: the arrival boost while the machine is available and placed, else 0.
	function CompanyStateService:cocoaArrivalBoost(companyId: string): number
		if not self:isAvailable(companyId) then
			return 0
		end
		local session = self._sessions[companyId]
		if not session or CocoaMachine.placed(session.state) == nil then
			return 0
		end
		return config().ArrivalBoost
	end

	-- R4: one roll per visit. Returns true, {stand, face} (lot frame) for a buyer. No revision.
	function CompanyStateService:npcCocoaRoll(companyId: string, visitId: string, facing: number)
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
			local visits = visitsOf(session)
			if visits[visitId] ~= nil then
				return false, "AlreadyRolled"
			end
			for key in pairs(visits) do
				if self:_npcClaimOf(session, key) == nil then
					visits[key] = nil
				end
			end
			local entry = CocoaMachine.placed(state)
			if entry == nil then
				visits[visitId] = "skip"
				return false, "NoMachine"
			end
			local roll = self._cocoaRollOverride
			if roll == nil then
				roll = self._randomRoll()
			end
			if CocoaMachine.isBuyer(roll :: number) then
				visits[visitId] = "buyer"
				local stand, face = CocoaMachine.spots(entry, facing)
				return true, { stand = stand, face = face }
			end
			visits[visitId] = "skip"
			return false, "NoBuy"
		end)
		if not entered then
			return false, ok
		end
		return ok, result
	end

	-- R5: the cup is paid at the machine once per visit id; flat CupPrice, never multiplied.
	function CompanyStateService:npcCocoaBuy(companyId: string, visitId: string)
		local session = self._sessions[companyId]
		if not session then
			return false, "CompanyUnavailable"
		end
		local cupPrice = config().CupPrice
		local entered, ok, result = self:_withSession(companyId, session, function(state)
			if self:_npcClaimOf(session, visitId) == nil then
				return false, "NoClaim"
			end
			local visits = visitsOf(session)
			local status = visits[visitId]
			if status == "paid" then
				return false, "AlreadyPaid"
			end
			if status ~= "buyer" then
				return false, "NotBuyer"
			end
			if CocoaMachine.placed(state) == nil then
				visits[visitId] = "skip"
				return false, "NoMachine"
			end
			state.cash += cupPrice
			state.revenue += cupPrice
			SalesStats.noteRevenue(state, cupPrice) -- CM2-35a: revenue only, no sale
			BusinessState.record(state, "CocoaCup", cupPrice)
			visits[visitId] = "paid"
			state.revision += 1
			session.dirty = true
			return true, { cupPrice = cupPrice, cash = state.cash }
		end)
		if not entered then
			return false, ok
		end
		if ok then
			local handler = self._cocoaSold
			if handler then
				local called, err = pcall(handler, companyId, cupPrice)
				if not called then
					warn(
						string.format("[ChristmasMarket2] cocoa sale hook failed for %s: %s", companyId, tostring(err))
					)
				end
			end
		end
		return ok, result
	end

	function CompanyStateService:setCocoaSoldHandler(handler: (companyId: string, amount: number) -> ())
		self._cocoaSold = handler
	end

	-- Studio test instrument only (StudioTestService cocoaRoll): 0 buys, 1 skips, nil rolls.
	function CompanyStateService:setCocoaRollForTest(roll: number?)
		self._cocoaRollOverride = roll
	end

	-- Studio test instrument only (StudioTestService cocoaOwned): false also removes the placement.
	function CompanyStateService:setCocoaOwnedForTest(companyId: string, owned: boolean): boolean
		local session = self._sessions[companyId]
		if not session or not session.healthy or type(owned) ~= "boolean" then
			return false
		end
		local entered = self:_withSession(companyId, session, function(state)
			state.cocoaMachine = owned
			if not owned then
				local kept = {}
				for _, entry in ipairs(state.decorPlacements) do
					if not CocoaMachine.isMachine(entry.itemId) then
						table.insert(kept, entry)
					end
				end
				state.decorPlacements = kept
			end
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

return CompanyCocoa
