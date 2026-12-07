--!strict
-- Robux purchases of the company service (CM2-46a, docs/archive/plans/CM2-46a.md): a mixin that
-- CompanyStateService installs. Server-trusted callers only (MonetizationService and the
-- server loop); no client request reaches these methods.
-- Pass perks are runtime only (never saved): MonetizationService sets them per company from
-- the passes of the players on the save. A grant writes the receipt into the same record and
-- saves it at once, so a replayed receipt never grants twice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BusinessState = require(Shared:WaitForChild("BusinessState"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Purchases = require(Shared:WaitForChild("Purchases"))
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))

local CompanyPurchases = {}

-- CM2-V2-SPT: the unlock set of a save without unlocked special trees.
local NO_SPECIALS: { [string]: boolean } = table.freeze({})

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in pairs(value) do
		copy[deepCopy(key)] = deepCopy(inner)
	end
	return copy
end

-- The Shop panel's summary: Cash Rush seconds left and the save's active pass perks.
function CompanyPurchases.summary(service, companyId: string, state)
	return {
		cashBoostSeconds = state.purchases.boosts.CashX2,
		perks = table.clone(service:perksOf(companyId)),
	}
end

-- CM2-V2-SPT: the save's unlocked special tree species in SpeciesOrder order (runtime, never saved).
function CompanyPurchases.specialsList(service, companyId: string): { string }
	local specials = service:specialsOf(companyId)
	local list = {}
	for _, speciesId in ipairs(GameConfig.SpeciesOrder) do
		if specials[speciesId] == true then
			table.insert(list, speciesId)
		end
	end
	return list
end

-- Detached copy of the record's purchases (Studio playtests).
function CompanyPurchases.snapshot(state)
	return deepCopy(state.purchases)
end

function CompanyPurchases.install(CompanyStateService)
	-- Stores a copy of the save's pass perks (ShopConfig.PerkFields, booleans).
	function CompanyStateService:setPerks(companyId: string, perks)
		if self._perks == nil then
			self._perks = {}
		end
		local copy = {}
		for _, field in ipairs(ShopConfig.PerkFields) do
			copy[field] = type(perks) == "table" and perks[field] == true
		end
		self._perks[companyId] = copy
	end

	function CompanyStateService:perksOf(companyId: string)
		local stored = if self._perks ~= nil then self._perks[companyId] else nil
		return stored or Purchases.NO_PERKS
	end

	-- CM2-V2-SPT R2: stores a copy of the special tree species unlocked by a player on the save
	-- (runtime only, like the perks); only true keys of special species count.
	function CompanyStateService:setSpecials(companyId: string, specials)
		if self._specials == nil then
			self._specials = {}
		end
		local copy = {}
		if type(specials) == "table" then
			for speciesId, value in pairs(specials) do
				if value == true and GameConfig.isSpecial(speciesId) then
					copy[speciesId] = true
				end
			end
		end
		self._specials[companyId] = copy
	end

	function CompanyStateService:specialsOf(companyId: string): { [string]: boolean }
		local stored = if self._specials ~= nil then self._specials[companyId] else nil
		return stored or NO_SPECIALS
	end

	-- Evergreen VIP customers pay up to 15 % over their budget; nil without the perk.
	function CompanyStateService:priceTolerance(companyId: string): number?
		return if self:perksOf(companyId).vip then ShopConfig.VipPriceTolerance else nil
	end

	function CompanyStateService:cashMultiplierOf(companyId: string, state): number
		return Purchases.cashMultiplier(state, self:perksOf(companyId))
			* (
				if self._newcomer ~= nil and self._newcomer[companyId]
					then GameConfig.NewcomerBoost.CashMultiplier
					else 1
			)
	end

	-- CM2-STARTERBOOST B: the hidden newcomer x2 of a save (runtime only, never saved);
	-- NewcomerBoostService switches it.
	function CompanyStateService:setNewcomer(companyId: string, on: boolean)
		if on then
			if self._newcomer == nil then
				self._newcomer = {}
			end
			self._newcomer[companyId] = true
		elseif self._newcomer ~= nil then
			self._newcomer[companyId] = nil
		end
	end

	function CompanyStateService:newcomerOn(companyId: string): boolean
		return self._newcomer ~= nil and self._newcomer[companyId] == true
	end

	-- Cash Rush seconds left in a healthy live session; nil without one.
	function CompanyStateService:boostSeconds(companyId: string): number?
		local session = self._sessions[companyId]
		if not session or not session.healthy then
			return nil
		end
		return session.state.purchases.boosts.CashX2
	end

	-- CM2-VIP: pending paid VIP guests and whether the tutorial is done; nil without a healthy session.
	function CompanyStateService:vipStatus(companyId: string): { pending: number, tutorialDone: boolean }?
		local session = self._sessions[companyId]
		if not session or not session.healthy then
			return nil
		end
		local state = session.state
		return {
			pending = Purchases.vipPending(state),
			tutorialDone = type(state.tutorial) == "table" and state.tutorial.step == "Done",
		}
	end

	-- CM2-VIP Amendment 3, Studio test instrument only: clears the save's pending VIP guests (dirty,
	-- saved with the next save). False without a healthy session.
	function CompanyStateService:clearVipForTest(companyId: string): boolean
		local session = self._sessions[companyId]
		if not session or not session.healthy then
			return false
		end
		local entered = self:_withSession(companyId, session, function(state)
			state.purchases.vipGuests = 0
			session.dirty = true
			return true
		end)
		return entered == true
	end

	-- CM2-RECEIPTCAP, Studio test instrument only: sets the save's Cash Rush seconds (dirty, saved
	-- with the next save). False without a healthy session.
	function CompanyStateService:setBoostForTest(companyId: string, seconds: number): boolean
		local session = self._sessions[companyId]
		if not session or not session.healthy then
			return false
		end
		local entered = self:_withSession(companyId, session, function(state)
			state.purchases.boosts.CashX2 = seconds
			session.dirty = true
			return true
		end)
		return entered == true
	end

	-- CM2-RECEIPTCAP, Studio test instrument only: sets the save's pending VIP guests (dirty, saved
	-- with the next save). False without a healthy session.
	function CompanyStateService:setVipPendingForTest(companyId: string, count: number): boolean
		local session = self._sessions[companyId]
		if not session or not session.healthy then
			return false
		end
		local entered = self:_withSession(companyId, session, function(state)
			state.purchases.vipGuests = count
			session.dirty = true
			return true
		end)
		return entered == true
	end

	-- Grants one product into the live record exactly once and saves it at once. Returns
	-- (true, nil, applied) after a successful save. applied is true when this call wrote the
	-- receipt into the live record, also when the save failed, and false when the record
	-- already held it (Amendment 1: the effect follows the live record). (false, "SaveFailed",
	-- applied) when the save failed, (false, code) when the section was not entered.
	-- (false, "BoostFull" | "VipFull" | "DecorFull", false) when the full grant does not fit the save
	-- (Purchases.fits, checked after hasReceipt so a granted receipt stays granted); nothing is
	-- written or saved and the receipt stays unprocessed (CM2-RECEIPTCAP, CM2-DECORECON-b).
	function CompanyStateService:grantPurchase(
		companyId: string,
		purchaseId: string,
		product
	): (boolean, string?, boolean?)
		local session = self._sessions[companyId]
		if not session then
			return false, "CompanyUnavailable", nil
		end
		local entered, applied, refused = self:_withSession(companyId, session, function(state)
			if Purchases.hasReceipt(state, purchaseId) then
				return false
			end
			local fits, refuse = Purchases.fits(state, product)
			if not fits then
				return false, refuse
			end
			local result = Purchases.apply(state, product, purchaseId)
			if result.cash > 0 then
				BusinessState.record(state, "RobuxPurchase", result.cash)
			end
			state.revision += 1
			session.dirty = true
			return true
		end)
		if not entered then
			return false, applied, nil
		end
		if refused ~= nil then
			return false, refused, false
		end
		local saved = self:_save(companyId, session)
		if not saved then
			return false, "SaveFailed", applied
		end
		return true, nil, applied
	end

	-- Counts Cash Rush down in every healthy session. Boost time rides along with the next
	-- save: no dirty flag, no revision. Returns (true, ticked, 0) for the server loop.
	function CompanyStateService:tickBoostsAll(seconds: number): (boolean, number, number)
		local ticked = 0
		for _, companyId in ipairs(self:_companyIds()) do
			local session = self._sessions[companyId]
			if session and session.healthy and not session.unloading then
				local entered, changed = self:_withSession(companyId, session, function(state)
					local before = state.purchases.boosts.CashX2
					Purchases.tick(state, seconds)
					return state.purchases.boosts.CashX2 ~= before
				end)
				if entered and changed then
					ticked += 1
				end
			end
		end
		return true, ticked, 0
	end

	-- CM2-SHOPAPPEAL-b, read only: the save's revenue and the wait (dueAt - createdAt, at least 0)
	-- of each pending supplier order by requestId, for SessionStatsService. nil without a
	-- healthy session.
	function CompanyStateService:valueProbe(companyId: string): { revenue: number, waits: { [string]: number } }?
		local session = self._sessions[companyId]
		if not session or not session.healthy then
			return nil
		end
		local state = session.state
		local waits: { [string]: number } = {}
		if type(state.pendingOrders) == "table" then
			for _, order in pairs(state.pendingOrders) do
				if
					type(order) == "table"
					and type(order.requestId) == "string"
					and type(order.dueAt) == "number"
					and type(order.createdAt) == "number"
				then
					local wait = math.max(0, order.dueAt - order.createdAt)
					local known = waits[order.requestId]
					waits[order.requestId] = if known == nil then wait else math.max(known, wait)
				end
			end
		end
		return { revenue = state.revenue, waits = waits }
	end
end

return CompanyPurchases
