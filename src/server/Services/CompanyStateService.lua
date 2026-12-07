--!strict
-- Serializes all authoritative company mutations behind one in-memory session per company.
--
-- Persistence model: every mutation runs to completion inside the company's critical section without yielding, then
-- marks the session dirty. flushDirty() writes the whole record atomically (at most once per
-- GameConfig.SaveFlushSeconds when driven by the server loop), and every healthy session is re-saved at least once per
-- GameConfig.AutosaveSeconds to renew its lock. Because balances, inventory, orders and request IDs live in one record,
-- a crash can only roll a company back to its last consistent save; it can never persist a debit without its matching
-- effect.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BusinessState = require(Shared:WaitForChild("BusinessState"))
local DayCycle = require(Shared:WaitForChild("DayCycle"))
local DecorPlacement = require(Shared:WaitForChild("DecorPlacement")) -- CM2-DECO3
local ElectricNetting = require(Shared:WaitForChild("ElectricNetting")) -- CM2-NET4
local EventVip = require(Shared:WaitForChild("EventVip")) -- CM2-EVENTVIP
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Progression = require(Shared:WaitForChild("Progression"))
local Protocol = require(Shared:WaitForChild("Protocol"))
local Rebirth = require(Shared:WaitForChild("Rebirth")) -- CM2-REBIRTH
local Receiving = require(Shared:WaitForChild("Receiving"))
local Reviews = require(Shared:WaitForChild("Reviews"))
local SaveProfile = require(Shared:WaitForChild("SaveProfile"))
local Staff = require(Shared:WaitForChild("Staff"))
local SupplierCatalog = require(Shared:WaitForChild("SupplierCatalog"))
local Tutorial = require(Shared:WaitForChild("Tutorial"))
local AnalyticsService = require(script.Parent:WaitForChild("AnalyticsService"))
local CompanyCocoa = require(script.Parent:WaitForChild("CompanyCocoa")) -- CM2-COCOA1
local CompanyDayCycle = require(script.Parent:WaitForChild("CompanyDayCycle"))
local CompanyDecor = require(script.Parent:WaitForChild("CompanyDecor")) -- CM2-DECO1
local CompanyDecorPlace = require(script.Parent:WaitForChild("CompanyDecorPlace")) -- CM2-DECO3
local CompanyDecorVisit = require(script.Parent:WaitForChild("CompanyDecorVisit")) -- CM2-35c
local CompanyEvents = require(script.Parent:WaitForChild("CompanyEvents"))
local CompanyHqMove = require(script.Parent:WaitForChild("CompanyHqMove")) -- CM2-32/33b
local CompanyProgression = require(script.Parent:WaitForChild("CompanyProgression"))
local CompanyPurchases = require(script.Parent:WaitForChild("CompanyPurchases"))
local CompanyQuests = require(script.Parent:WaitForChild("CompanyQuests"))
local CompanyRebirth = require(script.Parent:WaitForChild("CompanyRebirth")) -- CM2-REBIRTH
local CompanyStaff = require(script.Parent:WaitForChild("CompanyStaff"))
local CompanyMilestones = require(script.Parent:WaitForChild("CompanyMilestones"))
local CompanyNetting = require(script.Parent:WaitForChild("CompanyNetting"))
local CompanyTutorial = require(script.Parent:WaitForChild("CompanyTutorial"))
local CustomerOrderService = require(script.Parent:WaitForChild("CustomerOrderService"))
local CustomerService = require(script.Parent:WaitForChild("CustomerService"))
local CustomerSimulationService = require(script.Parent:WaitForChild("CustomerSimulationService"))
local SupplierStockService = require(script.Parent:WaitForChild("SupplierStockService"))
local EmployeeService = require(script.Parent:WaitForChild("EmployeeService"))
local PlacementService = require(script.Parent:WaitForChild("PlacementService"))
local PricingService = require(script.Parent:WaitForChild("PricingService"))

local CompanyStateService = {}
CompanyStateService.__index = CompanyStateService
-- Mixins: staff (CM2-25/26), Robux purchases (CM2-46a), tutorial (CM2-49), ladder (CM2-G9a), day (CM2-G12a),
-- quests and reward grants (CM2-G11), event shop (CM2-45), netting machine (CM2-NET1).
CompanyStaff.install(CompanyStateService)
CompanyNetting.install(CompanyStateService)
CompanyPurchases.install(CompanyStateService)
CompanyTutorial.install(CompanyStateService)
CompanyMilestones.install(CompanyStateService)
CompanyProgression.install(CompanyStateService)
CompanyDayCycle.install(CompanyStateService)
CompanyQuests.install(CompanyStateService)
CompanyEvents.install(CompanyStateService)
CompanyDecor.install(CompanyStateService) -- CM2-DECO1: cash decor shop
CompanyDecorPlace.install(CompanyStateService) -- CM2-DECO3: place decor from the crate
CompanyHqMove.install(CompanyStateService) -- CM2-32/33b: free HQ move in layout mode
CompanyCocoa.install(CompanyStateService) -- CM2-COCOA1: hot chocolate vending machine
CompanyDecorVisit.install(CompanyStateService) -- CM2-35c: decor appeal, sightseers and tips
CompanyRebirth.install(CompanyStateService) -- CM2-REBIRTH: restart the market for a cash bonus

-- Persistence results that mean this server no longer owns a valid writable session.
local FAIL_CLOSED_SAVE_ERRORS = { SessionLocked = true, NotLoaded = true }
-- A second unload caller polls the first one's retrying unload at this interval (CM2-R5).
local UNLOAD_POLL_SECONDS = 0.1
-- CM2-41CASH: snapshotForTest copies this many of the newest cash-history entries.
local HISTORY_TAIL = 12

-- CM2-CHECKOUTCARRY: a carrier must be a positive, finite integer user ID.
local function isPositiveInteger(value: unknown): boolean
	return type(value) == "number"
		and value == value
		and value ~= math.huge
		and value > 0
		and math.floor(value) == value
end

local function now(): number
	return os.time()
end

-- wait (CM2-R5) runs the final-save retry delays; tests inject it. The default is lazy
-- because Lune has no task library.
function CompanyStateService.new(persistence, clock, randomRoll, wait)
	local self = setmetatable({}, CompanyStateService)
	self._persistence = persistence
	self._clock = clock or now
	-- CM2-NET1: the netting machine's hold clock (seconds, fractional); tests replace it.
	self._holdClock = os.clock
	self._randomRoll = randomRoll or math.random
	self._wait = wait or function(seconds: number)
		task.wait(seconds)
	end
	-- One wait step of the section-lock spin (CM2-HANG41); returns the seconds waited. Lazy
	-- like _wait; tests replace it.
	self._lockWait = function(): number
		return task.wait()
	end
	-- Service-clock time at which the server began shutting down (CM2-R5).
	self._shutdownAt = nil
	self._sessions = {}
	self._loading = {}
	self._limiter = Protocol.newRateLimiter(10, 10)
	-- Caps a player's total request volume across all actions.
	self._globalLimiter = Protocol.newRateLimiter(40, 10)
	-- Lot.Like has its own tighter per-player limit (CM2-G15).
	self._likeLimiter = Protocol.newRateLimiter(GameConfig.Reviews.LikeLimit.limit, GameConfig.Reviews.LikeLimit.window)
	-- Rebirth.Confirm has its own tighter per-player limit (CM2-REBIRTH).
	self._rebirthLimiter =
		Protocol.newRateLimiter(GameConfig.Rebirth.RateLimit.limit, GameConfig.Rebirth.RateLimit.window)
	self._vipDismissLimiter =
		Protocol.newRateLimiter(GameConfig.VipGuest.DismissLimit.limit, GameConfig.VipGuest.DismissLimit.window) -- CM2-VIPDISMISS
	self._customerSequence = 0
	-- Each loaded session gets a fresh token (CM2-N1): a walking customer from an earlier
	-- session of the same company never acts on a reloaded one.
	self._nextToken = 1
	self._placementsChanged = nil
	self._ordersChanged = nil
	self._receivingChanged = nil
	self._reviewsChanged = nil
	self._saved = nil
	-- CM2-STORM: returns the snowstorm sale multiplier now (main.server sets Storm.multiplierNow).
	self._stormSource = nil
	-- CM2-EVENTVIP: returns the VIP Night price multiplier now (main.server sets EventVipClock.multiplierNow).
	self._eventVipSource = nil
	return self
end

-- CM2-EVENTVIP: trusted server code sets the VIP Night multiplier source; nil is a normal sale.
function CompanyStateService:setEventVipSource(source: (() -> number)?)
	self._eventVipSource = source
end

-- The VIP Night price multiplier now: a valid multiplier (EventVip.validMultiplier) from the source, else 1.
-- An erroring source counts as 1.
function CompanyStateService:eventVipMultiplierNow(): number
	local source = self._eventVipSource
	if source == nil then
		return 1
	end
	local ok, value = pcall(source)
	if ok and EventVip.validMultiplier(value) then
		return value
	end
	return 1
end

-- CM2-STORM: trusted server code sets the snowstorm multiplier source; nil pays once.
function CompanyStateService:setStormSource(source: (() -> number)?)
	self._stormSource = source
end

-- The snowstorm sale multiplier now: an integer 1..Storm.SaleMultiplier from the source, else 1.
function CompanyStateService:stormMultiplierNow(): number
	local source = self._stormSource
	if source == nil then
		return 1
	end
	local value = source()
	if
		type(value) == "number"
		and value >= 1
		and value <= GameConfig.Storm.SaleMultiplier
		and math.floor(value) == value
	then
		return value
	end
	return 1
end

-- Trusted server code (world visuals) subscribes to authoritative display changes.
function CompanyStateService:setPlacementsChangedHandler(handler)
	self._placementsChanged = handler
end

-- Trusted server code (cars, pickup trees, carried trees) follows customer orders.
function CompanyStateService:setCustomerOrdersChangedHandler(handler)
	self._ordersChanged = handler
end

-- Trusted server code (bays, bundles, truck, countdown; CM2-G14) follows the receiving bays.
function CompanyStateService:setReceivingChangedHandler(handler)
	self._receivingChanged = handler
end

-- Trusted server code (review toasts, lot sign; CM2-G15) learns of new customer reviews.
function CompanyStateService:setReviewsHandler(handler: (companyId: string, reviews: { any }) -> ())
	self._reviewsChanged = handler
end

-- Trusted server code (SaveSlotService wiring in main.server.lua) learns when a live
-- session stops accepting mutations, so the HUD can show why (CM2-R3).
function CompanyStateService:setSessionFailedHandler(handler)
	self._sessionFailed = handler
end

-- Trusted server code (SaveSlotService save summaries, CM2-SAVESTAT) learns of every
-- successful save: the live summary, the member user IDs and whether it was the final save.
-- The handler must not yield; it runs inside _save.
function CompanyStateService:setSavedHandler(handler: (
	companyId: string,
	summary: any,
	userIds: { number },
	final: boolean
) -> ())
	self._saved = handler
end

-- Marks the session failed and reports it once. An unloading session is never reported:
-- its owner is already leaving it.
function CompanyStateService:_failSession(companyId: string, session, code: string)
	session.healthy = false
	if session.unloading or session.failReported then
		return
	end
	session.failReported = true
	local handler = self._sessionFailed
	if handler then
		local ok, err = pcall(handler, companyId, code)
		if not ok then
			warn(
				string.format("[ChristmasMarket2] session failure handler errored for %s: %s", companyId, tostring(err))
			)
		end
	end
end

-- options (CM2-S2) pass through to PersistenceService:load ({saveSize?, requireExisting?}).
function CompanyStateService:loadCompany(companyId: string, ownerUserId: number, saveName: string?, options)
	-- A previous session may still be saving after a fast rejoin to this server.
	-- Loading now would let that unload release the lock under the new session.
	if self._sessions[companyId] or self._loading[companyId] then
		return nil, "SessionBusy"
	end
	self._loading[companyId] = true
	local called, state, errorCode =
		pcall(self._persistence.load, self._persistence, companyId, ownerUserId, saveName, options)
	self._loading[companyId] = nil
	if not called then
		return nil, "LoadFailed:" .. tostring(state)
	end
	if not state then
		return nil, errorCode
	end
	local token = self._nextToken
	self._nextToken += 1
	self._sessions[companyId] = {
		state = state,
		-- Runtime only (CM2-N1): the session token and the walking customers' parking claims
		-- { [space] = visitId }. Neither is saved.
		token = token,
		npcClaims = {},
		-- CM2-BUS: runtime only, bus passengers on the lot { [visitId] = true } (no parking claim).
		npcWalkers = {},
		busy = false,
		healthy = true,
		corrupt = false,
		unloading = false,
		saving = false,
		dirty = false,
		failReported = false,
		lastSavedAt = self._clock(),
	}
	return state, nil
end

function CompanyStateService:isAvailable(companyId: string): boolean
	local session = self._sessions[companyId]
	return session ~= nil and session.healthy and not session.unloading
end

-- CM2-SHOPAPPEAL-a (Amendment 1): the save's HQ level; nil without a healthy session.
function CompanyStateService:hqLevelOf(companyId: string): number?
	local session = self._sessions[companyId]
	if not session or not session.healthy then
		return nil
	end
	return Progression.hqLevel(session.state)
end

function CompanyStateService:isDirty(companyId: string): boolean
	local session = self._sessions[companyId]
	return session ~= nil and session.dirty
end

-- A session exists (healthy or not) or a load is in progress (CM2-S2).
function CompanyStateService:hasSession(companyId: string): boolean
	return self._sessions[companyId] ~= nil or self._loading[companyId] == true
end

-- A session that stopped accepting mutations and is not being unloaded.
function CompanyStateService:isFailed(companyId: string): boolean
	local session = self._sessions[companyId]
	return session ~= nil and not session.healthy and not session.unloading
end

-- The user's role in the live record ("Owner" or "Member"); nil without a healthy session.
function CompanyStateService:memberRole(companyId: string, userId: number): string?
	local session = self._sessions[companyId]
	if not session or not session.healthy then
		return nil
	end
	return session.state.members[SaveProfile.userIdText(userId)]
end

-- Detached team view of the live record; nil without a healthy session.
function CompanyStateService:teamInfo(companyId: string)
	local session = self._sessions[companyId]
	if not session or not session.healthy then
		return nil
	end
	local state = session.state
	return {
		ownerUserId = state.ownerUserId,
		saveName = state.saveName,
		saveSize = state.saveSize,
		inviteCode = state.inviteCode,
		members = table.clone(state.members),
	}
end

-- Applies a team change (BusinessState member/code/size helper) to the live record. mutate
-- must not yield and returns (true, result) or (false, errorCode). Success marks the session
-- dirty without a revision bump; saveNow saves once at once. A failed save keeps the session
-- dirty and still returns ok with saved = false. Returns (ok, errorCode?, result?, saved).
function CompanyStateService:changeTeam(companyId: string, mutate, saveNow: boolean?): (boolean, string?, any, boolean)
	local session = self._sessions[companyId]
	if not session then
		return false, "CompanyUnavailable", nil, false
	end
	local entered, changed, result = self:_withSession(companyId, session, function(state)
		local ok, value = mutate(state)
		if ok then
			session.dirty = true
		end
		return ok, value
	end)
	if not entered then
		return false, changed, nil, false
	end
	if not changed then
		return false, result, nil, false
	end
	local saved = false
	if saveNow then
		saved = (self:_save(companyId, session))
	end
	return true, nil, result, saved
end

function CompanyStateService:_companyIds(): { string }
	local ids = {}
	for companyId in pairs(self._sessions) do
		table.insert(ids, companyId)
	end
	table.sort(ids)
	return ids
end

-- Takes the company's critical section (CM2-HANG41). Sections never yield, so a holder past
-- GameConfig.SessionLockWaitSeconds is broken: the caller gives up (returns false) and the first
-- caller to give up warns once with the holder's traceback. It never takes over the lock.
function CompanyStateService:_enter(session, companyId: string): boolean
	local waited = 0
	while session.busy do
		if waited >= GameConfig.SessionLockWaitSeconds then
			if not session.lockWarned then
				session.lockWarned = true
				local holder = if session.busyThread ~= nil then debug.traceback(session.busyThread) else "unknown"
				warn(
					string.format(
						"[ChristmasMarket2] %s section lock held over %d s; a caller gave up. Holder: %s",
						companyId,
						GameConfig.SessionLockWaitSeconds,
						tostring(holder)
					)
				)
			end
			return false
		end
		waited += self._lockWait()
	end
	session.busy = true
	session.busySince = os.clock()
	session.busyThread = coroutine.running()
	return true
end

function CompanyStateService:_leave(session)
	session.busy = false
	session.busyThread = nil
	session.lockWarned = false
end

-- Runs fn(state) inside the company's critical section. fn must not yield. A runtime
-- error releases the section and fails the session closed (it is never saved again),
-- instead of leaving it busy forever and stalling every later caller and server loop.
function CompanyStateService:_withSession(companyId: string, session, fn)
	if not self:_enter(session, companyId) then
		return false, "CompanyUnavailable", nil
	end
	if not session.healthy or session.unloading or self._sessions[companyId] ~= session then
		self:_leave(session)
		return false, "CompanyUnavailable", nil
	end
	local gotTutorial, tutorialBefore = pcall(self.tutorialAttribute, self, companyId)
	if not gotTutorial then
		tutorialBefore = nil
	end
	local gotMark, markBefore = pcall(CompanyMilestones.mark, session.state)
	local ok, first, second = pcall(fn, session.state)
	self:_leave(session)
	if not ok then
		session.healthy = false
		session.corrupt = true
		warn(
			string.format("[ChristmasMarket2] %s failed closed after an internal error: %s", companyId, tostring(first))
		)
		self:_failSession(companyId, session, "InternalError")
		return false, "InternalError", nil
	end
	-- Milestones first: "First sale" (8) must reach the funnel before "Tutorial done" (9).
	if gotMark then
		self:_syncMilestones(companyId, session, markBefore)
	end
	self:_syncTutorial(companyId, session, tutorialBefore)
	return true, first, second
end

-- Saves the live record once. Concurrent callers wait for an in-flight save first.
function CompanyStateService:_save(companyId: string, session): (boolean, string?)
	while session.saving do
		task.wait()
	end
	session.saving = true
	session.dirty = false
	local called, saved, errorCode = pcall(self._persistence.save, self._persistence, companyId, session.state)
	session.saving = false
	if called and saved then
		session.lastSavedAt = self._clock()
		if self._saved then
			self:_notifySaved(companyId, session)
		end
		return true, nil
	end
	session.dirty = true
	local reason = if called then tostring(errorCode) else "SaveFailed:" .. tostring(saved)
	if reason == "SessionLocked" then
		self:_failSession(companyId, session, "SessionLocked")
	elseif
		FAIL_CLOSED_SAVE_ERRORS[reason] or self._clock() - session.lastSavedAt >= GameConfig.SaveFailClosedSeconds
	then
		self:_failSession(companyId, session, "SaveFailed")
	end
	return false, reason
end

-- Reports a successful save to the saved handler (CM2-SAVESTAT); never yields.
function CompanyStateService:_notifySaved(companyId: string, session)
	local summary = BusinessState.summaryOf(session.state)
	if summary == nil then
		return
	end
	local userIds = {}
	if type(session.state.members) == "table" then
		for key in pairs(session.state.members) do
			local userId = tonumber(key)
			if userId ~= nil then
				table.insert(userIds, userId)
			end
		end
	end
	table.sort(userIds)
	local ok, err = pcall(self._saved, companyId, summary, userIds, session.unloading == true)
	if not ok then
		warn(string.format("[ChristmasMarket2] saved handler errored: %s", tostring(err)))
	end
end

-- Persists dirty sessions plus any session whose lock renewal is due. force saves
-- every healthy session. Returns ok, savedCount, failureCount.
function CompanyStateService:flushDirty(force: boolean?)
	local failures = 0
	local saved = 0
	for _, companyId in ipairs(self:_companyIds()) do
		local session = self._sessions[companyId]
		if session and session.healthy and not session.unloading and not session.saving then
			local renewalDue = self._clock() - session.lastSavedAt >= GameConfig.AutosaveSeconds
			if force or session.dirty or renewalDue then
				if self:_save(companyId, session) then
					saved += 1
				else
					failures += 1
				end
			end
		end
	end
	return failures == 0, saved, failures
end

function CompanyStateService:autosaveAll()
	return self:flushDirty(true)
end

-- Shutdown began (BindToClose): retrying final saves are capped at
-- UnloadRetry.ShutdownSeconds from now, and abortOnFailure no longer calls an unload off.
function CompanyStateService:beginShutdown()
	if self._shutdownAt == nil then
		self._shutdownAt = self._clock()
	end
end

-- Sessions whose final save is in progress or being retried (BindToClose waits for them).
function CompanyStateService:unloadingCount(): number
	local count = 0
	for _, session in pairs(self._sessions) do
		if session.unloading == true then
			count += 1
		end
	end
	return count
end

-- The last moment a failed final save may be retried (CM2-R5).
function CompanyStateService:_unloadDeadline(session): number
	local deadline = session.unloadStartedAt + GameConfig.SaveFailClosedSeconds
	if self._shutdownAt ~= nil then
		deadline = math.min(deadline, self._shutdownAt + GameConfig.UnloadRetry.ShutdownSeconds)
	end
	return deadline
end

-- Saves the session a final time and releases its lock (CM2-R5). A failed final save is retried after each
-- GameConfig.UnloadRetry delay until it succeeds, the lock is lost, the delays are used up or the deadline passes. The
-- lock is released only after a successful save (or for a state that can never be saved); after giving up it expires on
-- its own. options.abortOnFailure calls the unload off after a first retryable failure of a healthy session before
-- shutdown: the session stays live and the result is "UnloadAborted". options.onRetry(attempt) runs before every retry
-- wait.
function CompanyStateService:unloadCompany(
	companyId: string,
	options: { abortOnFailure: boolean?, onRetry: ((attempt: number) -> ())? }?
): (boolean, string?)
	local session = self._sessions[companyId]
	if not session then
		return true, nil
	end
	if session.unloading then
		-- PlayerRemoving and BindToClose can both unload; the first caller owns it. The
		-- second caller waits until the first one has stored its results (Amendment R5-A2).
		while not session.unloadFinished and (self._sessions[companyId] ~= session or session.unloading) do
			self._wait(UNLOAD_POLL_SECONDS)
		end
		if session.unloadFinished ~= true then
			-- The first caller called its unload off; the session is live again.
			return false, "UnloadAborted"
		end
		return session.unloadOk == true, session.unloadError
	end
	local abortOnFailure = options ~= nil and options.abortOnFailure == true
	local onRetry = if options ~= nil then options.onRetry else nil
	session.unloading = true
	session.unloadStartedAt = self._clock()
	-- Wait for an in-flight mutation so the final save sees a complete record. A lock that
	-- stays held may guard a half-mutated record: fail closed without a save (CM2-HANG41).
	if self:_enter(session, companyId) then
		self:_leave(session)
	else
		session.healthy = false
		session.corrupt = true
	end

	local outcome = nil
	local lastError = nil
	local attempt = 0
	while outcome == nil do
		attempt += 1
		if session.corrupt then
			outcome = "Corrupt"
		else
			local saved, saveError = self:_save(companyId, session)
			if saved then
				outcome = "Saved"
			elseif saveError ~= nil and FAIL_CLOSED_SAVE_ERRORS[saveError] then
				outcome = saveError
			else
				lastError = saveError
				if abortOnFailure and session.healthy and self._shutdownAt == nil then
					session.unloading = false
					session.unloadStartedAt = nil
					warn(
						string.format(
							"[ChristmasMarket2] final save of %s failed (%s); the session stays live",
							companyId,
							tostring(lastError)
						)
					)
					return false, "UnloadAborted"
				end
				local delay = GameConfig.UnloadRetry.DelaysSeconds[attempt]
				local remaining = self:_unloadDeadline(session) - self._clock()
				if delay == nil or remaining <= 0 then
					outcome = "GaveUp"
				else
					local waitSeconds = math.min(delay, remaining)
					warn(
						string.format(
							"[ChristmasMarket2] final save of %s failed (attempt %d): %s; retrying in %ds",
							companyId,
							attempt,
							tostring(lastError),
							waitSeconds
						)
					)
					if onRetry then
						local hooked, hookError = pcall(onRetry, attempt)
						if not hooked then
							warn(
								string.format(
									"[ChristmasMarket2] unload retry hook failed for %s: %s",
									companyId,
									tostring(hookError)
								)
							)
						end
					end
					self._wait(waitSeconds)
				end
			end
		end
	end

	if self._sessions[companyId] == session then
		self._sessions[companyId] = nil
	end
	local ok, errorCode = false, nil
	if outcome == "GaveUp" then
		warn(
			string.format(
				"[ChristmasMarket2] final save of %s abandoned after %d attempts: %s; changes since the last save are lost and the lock expires on its own",
				companyId,
				attempt,
				tostring(lastError)
			)
		)
		ok, errorCode = false, "SaveFailed"
	else
		local called, released, releaseError = pcall(self._persistence.release, self._persistence, companyId)
		if outcome == "Corrupt" then
			ok, errorCode = false, "InternalError"
		elseif outcome == "Saved" then
			if attempt > 1 then
				print(string.format("[ChristmasMarket2] final save of %s succeeded on attempt %d", companyId, attempt))
			end
			if not called then
				ok, errorCode = false, "ReleaseFailed:" .. tostring(released)
			else
				ok, errorCode = released, releaseError
			end
		else
			ok, errorCode = false, outcome
		end
	end
	session.unloadOk = ok
	session.unloadError = errorCode
	session.unloadFinished = true
	return ok, errorCode
end

-- Copies the profile's save name into the live record (CM2-S1: the profile is the source).
-- Marks the session dirty without a revision bump.
function CompanyStateService:setSaveName(companyId: string, name: string): boolean
	local session = self._sessions[companyId]
	if not session or type(name) ~= "string" then
		return false
	end
	local entered = self:_withSession(companyId, session, function(state)
		state.saveName = name
		session.dirty = true
		return true
	end)
	return entered
end

function CompanyStateService:forgetUser(userId: number)
	Protocol.forgetUser(self._limiter, userId)
	Protocol.forgetUser(self._globalLimiter, userId)
	Protocol.forgetUser(self._likeLimiter, userId)
	Protocol.forgetUser(self._rebirthLimiter, userId) -- CM2-REBIRTH
	Protocol.forgetUser(self._vipDismissLimiter, userId) -- CM2-VIPDISMISS
end

function CompanyStateService:_notifyPlacements(companyId: string, session)
	local handler = self._placementsChanged
	if handler and self._sessions[companyId] == session then
		local ok, err = pcall(
			handler,
			companyId,
			session.state.layout.placements,
			session.state.mediumPrices,
			session.state.reservations
		)
		if not ok then
			warn(string.format("[ChristmasMarket2] placement visual sync failed for %s: %s", companyId, tostring(err)))
		end
	end
end

function CompanyStateService:_notifyReceiving(companyId: string, session)
	local handler = self._receivingChanged
	if handler and self._sessions[companyId] == session then
		local ok, err = pcall(handler, companyId, Receiving.view(session.state, self._clock()))
		if not ok then
			warn(string.format("[ChristmasMarket2] receiving visual sync failed for %s: %s", companyId, tostring(err)))
		end
	end
end

-- loadedNumbers lists orders just loaded into cars (they leave with the tree on the roof).
function CompanyStateService:_notifyOrders(companyId: string, session, loadedNumbers: { number }?)
	local handler = self._ordersChanged
	if handler and self._sessions[companyId] == session then
		local summary = CustomerOrderService.summary(session.state, session.npcClaims)
		summary.loadedNumbers = loadedNumbers or {}
		local ok, err = pcall(handler, companyId, summary)
		if not ok then
			warn(string.format("[ChristmasMarket2] customer order sync failed for %s: %s", companyId, tostring(err)))
		end
	end
end

function CompanyStateService:_notifyReviews(companyId: string, session, reviews: { any })
	local handler = self._reviewsChanged
	if handler and self._sessions[companyId] == session and #reviews > 0 then
		local ok, err = pcall(handler, companyId, reviews)
		if not ok then
			warn(string.format("[ChristmasMarket2] review notify failed for %s: %s", companyId, tostring(err)))
		end
	end
end

-- Runs one server-owned pass over every available session under its critical section.
-- step(state, session) returns the number of changes, whether displayed trees changed, whether
-- customer orders changed and (optionally) whether the receiving bays should be re-synced.
function CompanyStateService:_runPass(filter, step)
	local failures = 0
	local total = 0
	for _, companyId in ipairs(self:_companyIds()) do
		local session = self._sessions[companyId]
		if session and session.healthy and not session.unloading and (filter == nil or filter(session.state)) then
			local ok, changes, flags = self:_withSession(companyId, session, function(state)
				local changed, displayChanged, ordersChanged, receivingChanged = step(state, session)
				if changed > 0 then
					state.revision += 1
					session.dirty = true
				end
				return changed,
					{
						display = displayChanged == true,
						orders = ordersChanged,
						receiving = receivingChanged == true,
					}
			end)
			if ok then
				total += changes
				if flags.display then
					self:_notifyPlacements(companyId, session)
				end
				if flags.orders then
					self:_notifyOrders(companyId, session, type(flags.orders) == "table" and flags.orders.loaded or nil)
					local reviews = if type(flags.orders) == "table" then flags.orders.reviews else nil
					if type(reviews) == "table" and #reviews > 0 then
						self:_notifyReviews(companyId, session, reviews)
					end
				end
				if flags.receiving then
					self:_notifyReceiving(companyId, session)
				end
			elseif changes == "InternalError" then
				failures += 1
			end
		end
	end
	return failures == 0, total, failures
end

-- System pricing uses the same per-company critical section as player actions.
function CompanyStateService:applyAutoPricingAll()
	return self:_runPass(function(state)
		return state.autoPricing == true
	end, function(state)
		local _, updated = PricingService.applyAutomatic(state)
		return if type(updated) == "table" and next(updated) ~= nil then 1 else 0, false
	end)
end

-- Performs bounded logical NPC visits per company; a completed sale is one atomic change.
-- Customers arrive by car: with every parking space taken the next car drives past.
-- CM2-N1: a headless and test path only; live customers walk (CustomerNpcService).
function CompanyStateService:simulateCustomerVisits()
	return self:_runPass(nil, function(state, session)
		local completedSales = 0
		local freeParking = CustomerOrderService.freeParking(state, session.npcClaims)
		if freeParking < 1 then
			-- Counted for analytics only; it is saved with the next real change or lock renewal.
			if next(state.layout.placements) ~= nil then
				state.drivePastCustomers += 1
			end
			return 0, false, false
		end
		local visitsThisTick = math.min(1 + state.staff.Cashier, GameConfig.MaxCustomerVisitsPerTick, freeParking)
		for _ = 1, visitsThisTick do
			self._customerSequence += 1
			local started, visit =
				CustomerSimulationService.beginVisit(state, self._customerSequence, self._clock(), self._randomRoll())
			if
				started
				and CustomerSimulationService.completeVisit(
					state,
					visit,
					self._clock(),
					nil,
					session.npcClaims,
					nil,
					nil,
					self:stormMultiplierNow(),
					nil,
					self:eventVipMultiplierNow()
				)
			then
				completedSales += 1
			end
		end
		return completedSales, completedSales > 0, completedSales > 0
	end)
end

-- Customers whose patience ran out leave. The walking Lot Worker loads orders through
-- CompanyStaff (CM2-25/26); there is no timer load any more.
function CompanyStateService:serviceCustomerOrdersAll()
	return self:_runPass(function(state)
		return next(state.customerOrders) ~= nil
	end, function(state)
		local reviews = {}
		-- CM2-NET4: the electric machine's queue runs on server time, before patience is checked
		local advanced = ElectricNetting.advance(state, self._clock())
		local changed = CustomerOrderService.expire(state, self._clock(), reviews)
		return changed + advanced,
			false,
			if changed > 0 or advanced > 0 then { loaded = {}, reviews = reviews } else false
	end)
end

-- CM2-NET4FIX: the electric machine's queue advances every AdvanceIntervalSeconds, so a netted tree
-- reaches the output rack on time; advance is idempotent, so the orders pass may run it too.
function CompanyStateService:advanceElectricAll()
	return self:_runPass(function(state)
		for _, order in pairs(state.customerOrders) do
			if order.netStage == "queued" or order.netStage == "netting" then
				return true
			end
		end
		return false
	end, function(state)
		local n = ElectricNetting.advance(state, self._clock())
		return n, false, if n > 0 then { loaded = {}, reviews = {} } else false
	end)
end

function CompanyStateService:refreshSupplierStockAll()
	return self:_runPass(nil, function(state)
		local refreshed = SupplierStockService.refreshIfDue(state, self._clock(), self._randomRoll)
		return if refreshed then 1 else 0, false, false
	end)
end

-- Drops anything this player carries (respawn, leaving). Server-trusted callers only.
function CompanyStateService:releaseCarried(companyId: string, userId: number): number
	local session = self._sessions[companyId]
	if not session then
		return 0
	end
	local ok, released = self:_withSession(companyId, session, function(state)
		local count = CustomerOrderService.releaseCarriedBy(state, userId)
		CompanyNetting.clearLockFor(session, userId)
		if count > 0 then
			state.revision += 1
			session.dirty = true
		end
		return count
	end)
	if ok and released > 0 then
		self:_notifyOrders(companyId, session)
	end
	return if ok then released else 0
end

-- The order this player carries according to the authoritative record, if any.
function CompanyStateService:getCarriedOrderNumber(companyId: string, userId: number): number?
	local session = self._sessions[companyId]
	if not session or not session.healthy then
		return nil
	end
	return CustomerOrderService.carriedOrderNumber(session.state, userId)
end

-- Server-only projection of customer orders for world visuals and reach checks.
function CompanyStateService:getCustomerOrders(companyId: string)
	local session = self._sessions[companyId]
	if not session or not session.healthy then
		return nil
	end
	return CustomerOrderService.summary(session.state, session.npcClaims)
end

-- Due deliveries land in their bay (CM2-G14). Every company with an open order is synced each
-- pass, so the countdown over its bay refreshes every DeliveryPassSeconds.
function CompanyStateService:reconcileDeliveriesAll()
	return self:_runPass(function(state)
		return next(state.pendingOrders) ~= nil
	end, function(state)
		local reconciled, delivered = BusinessState.reconcileDeliveries(state, self._clock())
		return if reconciled then delivered else 0, false, false, true
	end)
end

-- Server-only projection of the receiving bays for world visuals; nil without a healthy session.
function CompanyStateService:getReceivingView(companyId: string)
	local session = self._sessions[companyId]
	if not session or not session.healthy then
		return nil
	end
	return Receiving.view(session.state, self._clock())
end

-- CM2-S2 (PRODUCT_SPEC, OWNER DECIDED): the owner and every member may perform every
-- gameplay action and query. Owner-only save management lives in SaveSlotService.
local MEMBER_ACTIONS = {
	[Protocol.Actions.SupplierPlaceOrder] = true,
	[Protocol.Actions.QuestClaim] = true,
	[Protocol.Actions.GoalClaim] = true,
	[Protocol.Actions.PricingSetMediumPrice] = true,
	[Protocol.Actions.PricingSetAuto] = true,
	[Protocol.Actions.EmployeeHire] = true,
	[Protocol.Actions.ProgressionBuyLotExpansion] = true,
	[Protocol.Actions.ProgressionBuyParking] = true,
	[Protocol.Actions.ProgressionBuyHQ] = true,
	[Protocol.Actions.StockPlace] = true,
	[Protocol.Actions.StockStore] = true,
	[Protocol.Actions.OrderCarry] = true,
	[Protocol.Actions.OrderLoad] = true,
	[Protocol.Actions.OrderRelease] = true,
	[Protocol.Actions.OrderNet] = true,
	[Protocol.Actions.SupplierSellBack] = true,
	[Protocol.Actions.SupplierRequestQuote] = true,
	[Protocol.Actions.CompanyGetSummary] = true,
	[Protocol.Actions.StaffMoveBreakArea] = true,
	[Protocol.Actions.TutorialSkip] = true,
	[Protocol.Actions.EventBuy] = true,
	[Protocol.Actions.DecorBuy] = true, -- CM2-DECO1
	-- CM2-DECO3
	[Protocol.Actions.DecorPlace] = true,
	[Protocol.Actions.DecorPickUp] = true,
	[Protocol.Actions.DecorMove] = true, -- CM2-32/33a
	[Protocol.Actions.HqMove] = true, -- CM2-32/33b
	[Protocol.Actions.CocoaBuy] = true, -- CM2-COCOA1
	-- CM2-NET4
	[Protocol.Actions.OrderDrop] = true,
	[Protocol.Actions.ProgressionBuyElectricNetter] = true,
	[Protocol.Actions.RebirthConfirm] = true, -- CM2-REBIRTH: the owner check is RB6 (_rebirth)
}

local function canPerformAction(state, userId: number, action: string): boolean
	local role = state.members[SaveProfile.userIdText(userId)]
	if role ~= "Owner" and role ~= "Member" then
		return false
	end
	return MEMBER_ACTIONS[action] == true
end

local STATUS_ORDER = { Delivered = 1, Pending = 2 }

local function deliverySummary(state, clockNow: number)
	local orders = {}
	for orderId, order in pairs(state.pendingOrders) do
		local quantity = if type(order.quantity) == "number" then order.quantity else 0
		table.insert(orders, {
			orderId = orderId,
			speciesId = order.speciesId,
			sizeId = order.sizeId,
			quantity = order.quantity,
			status = order.status,
			dueAt = order.dueAt,
			groupId = if type(order.requestId) == "string" then "order:" .. order.requestId else orderId,
			createdAt = if type(order.createdAt) == "number" then order.createdAt else 0,
			cost = (GameConfig.wholesaleFor(order.speciesId, order.sizeId) or 0) * quantity,
			arrivesIn = if type(order.dueAt) == "number" then math.max(0, order.dueAt - clockNow) else 0,
		})
	end
	-- Sort before truncating so ready deliveries are never hidden behind pending ones.
	table.sort(orders, function(a, b)
		local aRank, bRank = STATUS_ORDER[a.status] or 3, STATUS_ORDER[b.status] or 3
		if aRank ~= bRank then
			return aRank < bRank
		end
		if a.dueAt ~= b.dueAt and type(a.dueAt) == "number" and type(b.dueAt) == "number" then
			return a.dueAt < b.dueAt
		end
		return a.orderId < b.orderId
	end)
	-- An order never vanishes before it lands: the cap is the open-order limit.
	while #orders > GameConfig.MaxOpenOrders do
		table.remove(orders)
	end
	return orders
end

local function placementCount(state): number
	local count = 0
	for _ in pairs(state.layout.placements) do
		count += 1
	end
	return count
end

local PLACEMENT_ACTIONS = {
	[Protocol.Actions.StockPlace] = true,
	[Protocol.Actions.StockStore] = true,
	[Protocol.Actions.SupplierSellBack] = true,
	-- Price labels on displayed trees follow manual price changes.
	[Protocol.Actions.PricingSetMediumPrice] = true,
	-- CM2-NET4 Amendment 1: the purchase clears the widened Netting box
	[Protocol.Actions.ProgressionBuyElectricNetter] = true,
}

-- Bays, bundles and the countdown follow these actions (CM2-G14).
local RECEIVING_ACTIONS = {
	[Protocol.Actions.StockPlace] = true,
	[Protocol.Actions.StockStore] = true,
	[Protocol.Actions.SupplierPlaceOrder] = true,
	[Protocol.Actions.SupplierSellBack] = true,
	[Protocol.Actions.ProgressionBuyElectricNetter] = true, -- CM2-NET4 Amendment 1
}

local ORDER_ACTIONS = {
	[Protocol.Actions.OrderCarry] = true,
	[Protocol.Actions.OrderLoad] = true,
	[Protocol.Actions.OrderRelease] = true,
	[Protocol.Actions.OrderNet] = true,
	[Protocol.Actions.OrderDrop] = true, -- CM2-NET4
}

-- Applies one validated request to the live record. Must not yield.
function CompanyStateService:_dispatch(session, state, userId: number, request, companyId: string)
	if not canPerformAction(state, userId, request.action) then
		return { ok = false, errorCode = "Forbidden" }
	end
	local payload = request.payload
	if request.action == Protocol.Actions.SupplierRequestQuote then
		return {
			ok = true,
			revision = state.revision,
			data = SupplierCatalog.quote(payload.speciesId, payload.sizeId),
		}
	end
	if request.action == Protocol.Actions.CompanyGetSummary then
		return {
			ok = true,
			revision = state.revision,
			data = {
				cash = state.cash,
				reputation = state.reputation,
				plot = table.clone(state.progression),
				progression = Progression.summary(state),
				analytics = AnalyticsService.summary(state),
				deliveries = deliverySummary(state, self._clock()),
				stock = Receiving.totals(state),
				placementCount = placementCount(state),
				receiving = BusinessState.receivingSummary(state, self._clock()),
				supplier = SupplierStockService.summary(
					state,
					self._clock(),
					BusinessState.deliverySecondsFor(state, self:perksOf(companyId).instantDelivery == true)
				),
				customers = CustomerOrderService.summary(state, session.npcClaims),
				pricing = PricingService.summary(state, self:specialsOf(companyId)),
				staff = CompanyStaff.summary(session, state),
				shop = CompanyPurchases.summary(self, companyId, state),
				specials = CompanyPurchases.specialsList(self, companyId), -- CM2-V2-SPT
				day = state.dayCycle.day,
				night = DayCycle.isNight(state.dayCycle.elapsed),
				quests = self:questView(state), -- CM2-G11
				goal = self:goalView(state), -- CM2-ONB4
				event = CompanyEvents.summary(state, self:eventNow()), -- CM2-45
				decorShop = self:decorShopView(state), -- CM2-DECO1
				decorCrate = self:decorCrateView(state), -- CM2-DECO3
				cocoa = self:cocoaView(state), -- CM2-COCOA1
				rebirth = Rebirth.view(state, state.members[SaveProfile.userIdText(userId)] == "Owner"), -- CM2-REBIRTH
			},
		}
	end

	local started, record = Protocol.beginRequest(state, request.requestId, request.action, self._clock())
	if not started then
		-- previousResult lets a client that retried after a timeout learn the outcome.
		return {
			ok = false,
			errorCode = "DuplicateRequest",
			previousResult = record.result,
			revision = state.revision,
		}
	end
	local succeeded, result = false, "UnknownAction"
	local action = request.action
	if action == Protocol.Actions.SupplierPlaceOrder then
		SupplierStockService.refreshIfDue(state, self._clock(), self._randomRoll)
		-- CM2-SUP: a cart {lines} or the legacy single line; both go through placeCart.
		local lines = if payload.lines ~= nil
			then payload.lines
			else { { speciesId = payload.speciesId, sizeId = payload.sizeId, quantity = payload.quantity } }
		succeeded, result = BusinessState.placeCart(
			state,
			request.requestId,
			lines,
			self._clock(),
			BusinessState.deliverySecondsFor(state, self:perksOf(companyId).instantDelivery == true),
			self:specialsOf(companyId) -- CM2-V2-SPT: the server re-checks the unlock
		)
	elseif action == Protocol.Actions.StockPlace or action == Protocol.Actions.StockStore then
		-- OBSERVED: stocking needs empty hands.
		if CustomerOrderService.carriedOrderNumber(state, userId) ~= nil then
			succeeded, result = false, "HandsFull"
		elseif action == Protocol.Actions.StockPlace then
			succeeded, result = PlacementService.stockFromBay(
				state,
				"placement:" .. request.requestId,
				payload.bay,
				payload.speciesId,
				payload.sizeId,
				payload.x,
				payload.z,
				payload.rotation,
				payload.count,
				payload.gap
			)
		else
			succeeded, result = PlacementService.storeBack(state, payload.placementId)
		end
	elseif action == Protocol.Actions.PricingSetMediumPrice then
		succeeded, result = PricingService.setMediumPrice(state, payload.speciesId, payload.mediumPrice)
	elseif action == Protocol.Actions.PricingSetAuto then
		succeeded, result = PricingService.setAutomatic(state, payload.enabled)
	elseif action == Protocol.Actions.EmployeeHire then
		succeeded, result = EmployeeService.hire(state, payload.employeeId)
	elseif CompanyProgression.ACTIONS[action] then
		succeeded, result = CompanyProgression.buy(state, action, payload)
	elseif action == Protocol.Actions.QuestClaim then
		succeeded, result = self:_claimQuest(state, payload)
	elseif action == Protocol.Actions.GoalClaim then
		succeeded, result = self:_claimGoal(state, payload)
	elseif action == Protocol.Actions.OrderCarry then
		succeeded, result = CustomerOrderService.carry(state, userId, payload.orderNumber)
	elseif action == Protocol.Actions.OrderLoad then
		local perks = self:perksOf(companyId)
		succeeded, result =
			CustomerOrderService.load(state, userId, payload.orderNumber, payload.carNumber, self._clock(), perks)
	elseif action == Protocol.Actions.OrderRelease then
		succeeded, result = CustomerOrderService.release(state, userId, payload.orderNumber)
		if succeeded then
			CompanyNetting.clearLockFor(session, userId)
		end
	elseif action == Protocol.Actions.OrderNet then
		succeeded, result = self:_netOrder(session, state, userId, payload.orderNumber)
	elseif action == Protocol.Actions.OrderDrop then -- CM2-NET4
		succeeded, result = self:_dropOrder(session, state, userId, payload.orderNumber)
	elseif action == Protocol.Actions.SupplierSellBack then
		succeeded, result = SupplierStockService.sellBack(state, payload.speciesId, payload.sizeId, payload.quantity)
	elseif action == Protocol.Actions.StaffMoveBreakArea then
		succeeded, result = Staff.moveBreakArea(state, payload.x, payload.z, payload.rotation)
	elseif action == Protocol.Actions.TutorialSkip then
		succeeded, result = self:_skipTutorial(state)
	elseif action == Protocol.Actions.EventBuy then
		succeeded, result = CompanyEvents.buy(state, payload, self:eventNow())
	elseif action == Protocol.Actions.DecorBuy then -- CM2-DECO1
		succeeded, result = self:_buyDecor(state, payload)
	elseif action == Protocol.Actions.DecorPlace then -- CM2-DECO3
		succeeded, result = self:_placeDecor(state, payload, request.requestId)
	elseif action == Protocol.Actions.DecorPickUp then -- CM2-DECO3
		succeeded, result = self:_pickUpDecor(state, payload)
	elseif action == Protocol.Actions.DecorMove then -- CM2-32/33a
		succeeded, result = self:_moveDecor(state, payload)
	elseif action == Protocol.Actions.HqMove then -- CM2-32/33b
		succeeded, result = self:_moveHq(state, payload, companyId)
	elseif action == Protocol.Actions.CocoaBuy then -- CM2-COCOA1
		succeeded, result = self:_buyCocoa(state)
	elseif action == Protocol.Actions.RebirthConfirm then -- CM2-REBIRTH
		succeeded, result = self:_rebirth(state, userId, payload, companyId)
	end
	Protocol.finishRequest(record, succeeded and "Success" or tostring(result))
	-- The request record changed even when the action was rejected.
	session.dirty = true
	if not succeeded then
		return { ok = false, errorCode = result, revision = state.revision }
	end
	state.revision += 1
	-- CM2-REBIRTH RB9: the reset changes the whole plot, so every world flag is set.
	local rebirth = action == Protocol.Actions.RebirthConfirm
	return {
		ok = true,
		revision = state.revision,
		data = result,
		placementsChanged = PLACEMENT_ACTIONS[action] == true or rebirth,
		ordersChanged = ORDER_ACTIONS[action] == true or rebirth,
		receivingChanged = RECEIVING_ACTIONS[action] == true or rebirth,
		breakAreaChanged = action == Protocol.Actions.StaffMoveBreakArea
			or action == Protocol.Actions.ProgressionBuyElectricNetter -- CM2-NET4 Amendment 1
			or rebirth,
		progressionChanged = CompanyProgression.ACTIONS[action] == true or rebirth, -- CM2-G9a
		-- CM2-DECO3
		decorChanged = action == Protocol.Actions.DecorPlace
			or action == Protocol.Actions.DecorPickUp
			or action == Protocol.Actions.DecorMove -- CM2-32/33a
			or action == Protocol.Actions.ProgressionBuyElectricNetter -- CM2-NET4 Amendment 1
			or rebirth,
		hqMoved = action == Protocol.Actions.HqMove or rebirth, -- CM2-32/33b; CM2-REBIRTH RB9
	}
end

function CompanyStateService:handle(companyId: string, userId: number, request)
	local valid, validationError = Protocol.validateRequest(request)
	if not valid then
		return { ok = false, errorCode = validationError }
	end
	if
		not Protocol.allowRequest(self._globalLimiter, userId, "*", self._clock())
		or not Protocol.allowRequest(self._limiter, userId, request.action, self._clock())
	then
		return { ok = false, errorCode = "RateLimited" }
	end
	-- CM2-REBIRTH: Rebirth.Confirm also passes its own 2 per 60 s limit.
	if
		request.action == Protocol.Actions.RebirthConfirm
		and not Protocol.allowRequest(self._rebirthLimiter, userId, request.action, self._clock())
	then
		return { ok = false, errorCode = "RateLimited" }
	end
	local session = self._sessions[companyId]
	if not session or not session.healthy or session.unloading then
		return { ok = false, errorCode = "CompanyUnavailable" }
	end
	local entered, response = self:_withSession(companyId, session, function(state)
		return self:_dispatch(session, state, userId, request, companyId)
	end)
	if not entered then
		return { ok = false, errorCode = response }
	end
	if response.placementsChanged then
		self:_notifyPlacements(companyId, session)
	end
	if response.ordersChanged then
		local loaded = if request.action == Protocol.Actions.OrderLoad and type(response.data) == "table"
			then { response.data.orderNumber }
			else nil
		self:_notifyOrders(companyId, session, loaded)
	end
	if request.action == Protocol.Actions.OrderLoad and type(response.data) == "table" then
		self:_notifyReviews(companyId, session, { response.data })
	end
	if response.receivingChanged then
		self:_notifyReceiving(companyId, session)
	end
	if response.breakAreaChanged then
		self:_notifyBreakArea(companyId, session)
	end
	if response.decorChanged then -- CM2-DECO3
		self:_notifyDecor(companyId, session)
	end
	if response.hqMoved then -- CM2-32/33b
		self:_notifyHqMoved(companyId, session)
	end
	self:_syncProgression(companyId, session, response)
	response.placementsChanged = nil
	response.ordersChanged = nil
	response.receivingChanged = nil
	response.breakAreaChanged = nil
	response.decorChanged = nil -- CM2-DECO3
	response.hqMoved = nil -- CM2-32/33b
	return response
end

-- Shared request limits plus the Lot.Like limit (CM2-G15); same clock as handle.
function CompanyStateService:allowLike(userId: number): boolean
	local action = Protocol.Actions.LotLike
	return Protocol.allowRequest(self._globalLimiter, userId, "*", self._clock())
		and Protocol.allowRequest(self._limiter, userId, action, self._clock())
		and Protocol.allowRequest(self._likeLimiter, userId, action, self._clock())
end

-- Shared request limits plus the Vip.Dismiss limit (CM2-VIPDISMISS); same clock as handle.
function CompanyStateService:allowVipDismiss(userId: number): boolean
	local action = Protocol.Actions.VipDismiss
	return Protocol.allowRequest(self._globalLimiter, userId, "*", self._clock())
		and Protocol.allowRequest(self._limiter, userId, action, self._clock())
		and Protocol.allowRequest(self._vipDismissLimiter, userId, action, self._clock())
end

-- A player of another save likes this lot (CM2-G15). The liked save's record changes; the
-- per-day liker set makes a replay return AlreadyLikedToday, so nothing changes twice.
function CompanyStateService:likeLot(companyId: string, likerUserId: number)
	local session = self._sessions[companyId]
	if not session or not session.healthy or session.unloading then
		return { ok = false, errorCode = "LotUnavailable" }
	end
	local entered, response = self:_withSession(companyId, session, function(state)
		local liked, result = Reviews.like(state, likerUserId, Reviews.utcDay(self._clock()))
		if not liked then
			return { ok = false, errorCode = result, revision = state.revision }
		end
		state.revision += 1
		session.dirty = true
		return { ok = true, revision = state.revision, data = { likes = result } }
	end)
	if not entered then
		return { ok = false, errorCode = response }
	end
	return response
end

-- Server-only lot sign view (CM2-G15); nil without a healthy session.
function CompanyStateService:getLotSignView(companyId: string)
	local session = self._sessions[companyId]
	if not session or not session.healthy then
		return nil
	end
	local view = Reviews.signView(session.state)
	view.hqLevel = Progression.hqLevel(session.state)
	return view
end

-- Read-only leaderboard figures of an available save (CM2-G12b): revenue (sales and tips) and
-- reputation; nil unless the session accepts mutations.
function CompanyStateService:leaderboardFigures(companyId: string): { revenue: number, reputation: number }?
	if not self:isAvailable(companyId) then
		return nil
	end
	local state = self._sessions[companyId].state
	return { revenue = state.revenue, reputation = state.reputation }
end

-- Walking customer NPCs (CM2-N1). Server-trusted callers only (CustomerNpcService); no
-- client request reaches these methods. Each runs inside the company's critical section.

-- The parking space a visit claims, or nil.
local function claimOf(session, visitId: string): number?
	for space, claimant in pairs(session.npcClaims) do
		if claimant == visitId then
			return space
		end
	end
	return nil
end

-- CM2-COCOA1: the claim lookup for the CompanyCocoa mixin.
function CompanyStateService:_npcClaimOf(session, visitId: string): number?
	return claimOf(session, visitId)
end

-- CM2-BUS: a visit is on the lot by car (a parking claim) or as a bus passenger (a walker).
local function hasClaim(session, visitId: string): boolean
	return claimOf(session, visitId) ~= nil or session.npcWalkers[visitId] == true
end

function CompanyStateService:_npcHasClaim(session, visitId: string): boolean
	return hasClaim(session, visitId)
end

-- CM2-BUS: bus passengers come only to an available company whose tutorial is done.
function CompanyStateService:npcWalkerEligible(companyId: string): boolean
	if not self:isAvailable(companyId) then
		return false
	end
	local state = self._sessions[companyId].state
	return type(state.tutorial) == "table" and state.tutorial.step == "Done"
end

-- Sorted IDs of the sessions that accept mutations.
function CompanyStateService:liveCompanyIds(): { string }
	local ids = {}
	for _, companyId in ipairs(self:_companyIds()) do
		if self:isAvailable(companyId) then
			table.insert(ids, companyId)
		end
	end
	return ids
end

-- The token of the live session, or nil when it is not available.
function CompanyStateService:sessionToken(companyId: string): number?
	if not self:isAvailable(companyId) then
		return nil
	end
	return self._sessions[companyId].token
end

-- A customer car arrives: needs an unreserved displayed tree and a free parking space, then
-- claims the lowest free space. A full car park refuses with NoParking and counts no drive-past:
-- the car is held until a space frees (CM2-PARK). No revision.
function CompanyStateService:npcArrive(companyId: string, visitId: string, forcedNumber: number?)
	local session = self._sessions[companyId]
	if not session or type(visitId) ~= "string" then
		return false, "CompanyUnavailable"
	end
	local entered, ok, result = self:_withSession(companyId, session, function(state)
		local unreserved = false
		for placementId in pairs(state.layout.placements) do
			if state.reservations[placementId] == nil then
				unreserved = true
				break
			end
		end
		-- CM2-ONB3: the held first customer arrives before a tree is displayed.
		if not unreserved and not BusinessState.holdsFirstCustomer(state) then
			return false, "NoStock"
		end
		if CustomerOrderService.freeParking(state, session.npcClaims) < 1 then
			-- No drive-past: the car is held (CustomerNpcService) and retries next pass (CM2-PARK).
			return false, "NoParking"
		end
		local space = CustomerOrderService.freeParkingSpace(state, session.npcClaims)
		session.npcClaims[space] = visitId
		local customerNumber = forcedNumber
		if customerNumber == nil then
			self._customerSequence += 1
			customerNumber = self._customerSequence
		end
		return true,
			{
				space = space,
				customerNumber = customerNumber,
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

-- CM2-BUS: a bus passenger arrives on foot: npcArrive without parking. Refuses TutorialActive before
-- the tutorial is done and NoStock without an unreserved displayed tree; registers the walker and
-- returns npcArrive's info with `space = nil`. No revision.
function CompanyStateService:npcWalkerArrive(companyId: string, visitId: string, forcedNumber: number?)
	local session = self._sessions[companyId]
	if not session or type(visitId) ~= "string" then
		return false, "CompanyUnavailable"
	end
	if not self:npcWalkerEligible(companyId) then
		return false, "TutorialActive"
	end
	local entered, ok, result = self:_withSession(companyId, session, function(state)
		local unreserved = false
		for placementId in pairs(state.layout.placements) do
			if state.reservations[placementId] == nil then
				unreserved = true
				break
			end
		end
		if not unreserved then
			return false, "NoStock"
		end
		session.npcWalkers[visitId] = true
		local customerNumber = forcedNumber
		if customerNumber == nil then
			self._customerSequence += 1
			customerNumber = self._customerSequence
		end
		return true,
			{
				space = nil,
				customerNumber = customerNumber,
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

-- The browsing customer picks a tree: it is reserved for Npc.ReservationSeconds under the
-- visit ID. On the tutorial's Checkout step the pick is guaranteed (CM2-SALE1). A failed pick
-- only changes beginVisit's visit and abandonment counters; `NoStock` means every displayed
-- tree was reserved. guaranteed (CM2-VIP) also guarantees the pick (a paid VIP guest).
function CompanyStateService:npcDecide(
	companyId: string,
	visitId: string,
	customerNumber: number,
	roll: number?,
	guaranteed: boolean?
)
	local session = self._sessions[companyId]
	if not session then
		return false, "CompanyUnavailable"
	end
	local tolerance = self:priceTolerance(companyId)
	local entered, ok, result = self:_withSession(companyId, session, function(state)
		if not hasClaim(session, visitId) then
			return false, "NoClaim"
		end
		local available = false
		for placementId in pairs(state.layout.placements) do
			if state.reservations[placementId] == nil then
				available = true
				break
			end
		end
		local started, visit = CustomerSimulationService.beginVisit(
			state,
			customerNumber,
			self._clock(),
			if roll ~= nil then roll else self._randomRoll(),
			{
				duration = GameConfig.Customers.Npc.ReservationSeconds,
				customerId = visitId,
				priceTolerance = tolerance,
				guaranteed = Tutorial.guaranteesSale(state) or guaranteed == true,
			}
		)
		if not started then
			if visit == "NoEligibleStock" and not available then
				return false, "NoStock"
			end
			return false, visit
		end
		state.revision += 1
		session.dirty = true
		local placement = state.layout.placements[visit.placementId]
		local transform = if type(placement) == "table" and type(placement.transform) == "table"
			then placement.transform
			else {}
		return true,
			{
				placementId = visit.placementId,
				salePrice = visit.salePrice,
				sizeId = if type(placement) == "table" then placement.sizeId else nil,
				speciesId = if type(placement) == "table" then placement.speciesId else nil,
				x = transform.x,
				z = transform.z,
			}
	end)
	if not entered then
		return false, ok
	end
	if ok then
		self:_notifyPlacements(companyId, session)
	end
	return ok, result
end

-- The trees a browsing customer may look at (CM2-BROWSE): every displayed placement with a
-- numeric position that is unreserved or reserved by this visit, sorted by placementId.
-- Read-only: no section, no revision bump; {} without a session.
type BrowseTree = { placementId: string, x: number, z: number, sizeId: string? }

function CompanyStateService:npcBrowseTrees(companyId: string, visitId: string): { BrowseTree }
	local session = self._sessions[companyId]
	if not session or type(session.state) ~= "table" then
		return {}
	end
	local state = session.state
	local reservations = if type(state.reservations) == "table" then state.reservations else {}
	local trees: { BrowseTree } = {}
	for placementId, placement in pairs(state.layout.placements) do
		local reservation = reservations[placementId]
		local free = reservation == nil or (type(reservation) == "table" and reservation.customerId == visitId)
		local transform = if type(placement) == "table" then placement.transform else nil
		if
			free
			and type(placementId) == "string"
			and type(transform) == "table"
			and type(transform.x) == "number"
			and type(transform.z) == "number"
		then
			table.insert(trees, {
				placementId = placementId,
				x = transform.x,
				z = transform.z,
				sizeId = placement.sizeId,
			})
		end
	end
	table.sort(trees, function(a, b)
		return a.placementId < b.placementId
	end)
	return trees
end

-- CM2-G9d-b Amendment 1 (A3): the checkout stations the HQ level has built; 1 without a session.
-- Read-only: no section, no revision bump, no yield.
function CompanyStateService:npcCheckoutStations(companyId: string): number
	local session = self._sessions[companyId]
	if not session or type(session.state) ~= "table" then
		return 1
	end
	return Progression.checkoutStations(session.state)
end

-- CM2-G9d-b (D5): the open checkout stations, ascending; {1} without a session. Read-only: no
-- section, no revision bump, no yield.
function CompanyStateService:npcOpenStations(companyId: string): { number }
	local session = self._sessions[companyId]
	if not session or type(session.state) ~= "table" then
		return { 1 }
	end
	return Progression.openCheckoutStations(session.state)
end

-- A customer gives up: its reservation is released and the visit counts as abandoned. A
-- customer whose queue patience ran out (walkedOut, CM2-N2) also counts as walked out.
function CompanyStateService:npcCancel(
	companyId: string,
	visitId: string,
	placementId: string,
	walkedOut: boolean?
): boolean
	local session = self._sessions[companyId]
	if not session then
		return false
	end
	local entered, cancelled = self:_withSession(companyId, session, function(state)
		local released = CustomerService.cancelReservation(state, placementId, visitId)
		if released then
			state.abandonedCustomers += 1
			if walkedOut == true then
				state.walkedOutCustomers += 1
			end
			state.revision += 1
			session.dirty = true
		end
		return released
	end)
	if not entered or not cancelled then
		return false
	end
	self:_notifyPlacements(companyId, session)
	return true
end

-- The customer pays at the counter: the reservation settles exactly once and the order waits
-- in the visit's parking space. onSold(sale) runs after the section and before the orders
-- notification (it adopts the visit car). A failed settle counts the visit as abandoned.
-- vip (CM2-VIP): a paid VIP guest pays 10x through completeVisit.
-- carrierUserId (CM2-CHECKOUTCARRY): the checking-out player, who holds the new order at once when their hands are empty.
function CompanyStateService:npcSettle(
	companyId: string,
	visitId: string,
	placementId: string,
	onSold,
	queueSeconds: number?,
	vip: boolean?,
	carrierUserId: number?
)
	local session = self._sessions[companyId]
	if not session then
		return false, "CompanyUnavailable"
	end
	local entered, ok, result = self:_withSession(companyId, session, function(state)
		local space = claimOf(session, visitId)
		-- CM2-BUS: a bus passenger buys without a car: no order, the review at once.
		local carless = session.npcWalkers[visitId] == true
		-- The sold spot, copied before the sale removes the placement (CM2-25/26 restock).
		local placement = state.layout.placements[placementId]
		local transform = if type(placement) == "table" then placement.transform else nil
		local vacated = nil
		if type(transform) == "table" and type(transform.x) == "number" and type(transform.z) == "number" then
			vacated = {
				x = transform.x,
				z = transform.z,
				rotation = if type(transform.rotation) == "number" then transform.rotation else 0,
				sizeId = placement.sizeId,
				speciesId = placement.speciesId,
			}
		end
		local sold, sale = CustomerSimulationService.completeVisit(
			state,
			{
				placementId = placementId,
				customerId = visitId,
				carless = carless,
				perks = if carless then self:perksOf(companyId) else nil,
			},
			self._clock(),
			space,
			session.npcClaims,
			queueSeconds,
			self:cashMultiplierOf(companyId, state),
			self:stormMultiplierNow(),
			vip,
			self:eventVipMultiplierNow()
		)
		state.revision += 1
		session.dirty = true
		if not sold then
			state.abandonedCustomers += 1
			return false, sale
		end
		if space ~= nil then
			session.npcClaims[space] = nil
		end
		if vacated ~= nil then
			CompanyStaff.noteVacated(session, vacated)
		end
		-- CM2-CHECKOUTCARRY: the checking-out player holds the tree at once (same write as the sale)
		if
			sale.order ~= nil
			and isPositiveInteger(carrierUserId)
			and CustomerOrderService.carriedOrderNumber(state, carrierUserId :: number) == nil
		then
			CustomerOrderService.carry(state, carrierUserId :: number, sale.order.orderNumber)
		end
		return true, sale
	end)
	if not entered then
		return false, ok
	end
	if ok then
		if onSold then
			local called, err = pcall(onSold, result)
			if not called then
				warn(string.format("[ChristmasMarket2] NPC sale hook failed for %s: %s", companyId, tostring(err)))
			end
		end
		self:_notifyPlacements(companyId, session)
		self:_notifyOrders(companyId, session)
	else
		self:_notifyPlacements(companyId, session)
	end
	return ok, result
end

-- The customer's car has left: its parking claim, if any, is dropped.
function CompanyStateService:npcDepart(companyId: string, visitId: string)
	local session = self._sessions[companyId]
	if not session then
		return
	end
	self:_withSession(companyId, session, function()
		local space = claimOf(session, visitId)
		if space ~= nil then
			session.npcClaims[space] = nil
		end
		session.npcWalkers[visitId] = nil -- CM2-BUS
		return true
	end)
end

-- Removes reservations of walking customers (customer ID "visit:...") and parking claims
-- whose visit is no longer live. Returns the number removed.
function CompanyStateService:npcSweep(companyId: string, live: { [string]: boolean }): number
	local session = self._sessions[companyId]
	if not session or type(live) ~= "table" then
		return 0
	end
	local entered, removed, reservationsRemoved = self:_withSession(companyId, session, function(state)
		local count, released = 0, 0
		for placementId, reservation in pairs(state.reservations) do
			local customerId = if type(reservation) == "table" then reservation.customerId else nil
			if
				type(customerId) == "string"
				and string.sub(customerId, 1, 6) == "visit:"
				and live[customerId] ~= true
			then
				state.reservations[placementId] = nil
				released += 1
			end
		end
		for space, claimant in pairs(session.npcClaims) do
			if live[claimant] ~= true then
				session.npcClaims[space] = nil
				count += 1
			end
		end
		for walker in pairs(session.npcWalkers) do -- CM2-BUS
			if live[walker] ~= true then
				session.npcWalkers[walker] = nil
				count += 1
			end
		end
		if released > 0 then
			state.revision += 1
			session.dirty = true
		end
		return count + released, released
	end)
	if not entered then
		return 0
	end
	if reservationsRemoved > 0 then
		self:_notifyPlacements(companyId, session)
	end
	return removed
end

-- Re-syncs displayed trees (a walking customer picked up or put down its tree).
function CompanyStateService:refreshPlacements(companyId: string)
	local session = self._sessions[companyId]
	if session then
		self:_notifyPlacements(companyId, session)
	end
end

-- Studio test instruments only (StudioTestService); never called by gameplay code.

-- Copy of the walking customers' parking claims; nil without a session.
function CompanyStateService:npcClaimsForTest(companyId: string): { [number]: string }?
	local session = self._sessions[companyId]
	if not session then
		return nil
	end
	return table.clone(session.npcClaims)
end

-- One forced, converting customer visit (roll 0) for the given profile number.
-- Returns true plus the new order number, or false plus the reason.
function CompanyStateService:visitForTest(companyId: string, customerNumber: number): (boolean, number | string)
	if type(customerNumber) ~= "number" or customerNumber < 1 or customerNumber ~= math.floor(customerNumber) then
		return false, "InvalidCustomer"
	end
	local session = self._sessions[companyId]
	if not session or not session.healthy then
		return false, "CompanyUnavailable"
	end
	local entered, success, result = self:_withSession(companyId, session, function(state)
		if CustomerOrderService.freeParking(state, session.npcClaims) < 1 then
			return false, "NoParking"
		end
		local timestamp = self._clock()
		local started, visit = CustomerSimulationService.beginVisit(state, customerNumber, timestamp, 0)
		-- beginVisit counted the visit (and an abandonment) in the record.
		state.revision += 1
		session.dirty = true
		if not started then
			return false, visit
		end
		local multiplier = self:cashMultiplierOf(companyId, state)
		local sold, sale = CustomerSimulationService.completeVisit(
			state,
			visit,
			timestamp,
			nil,
			session.npcClaims,
			nil,
			multiplier,
			self:stormMultiplierNow(),
			nil,
			self:eventVipMultiplierNow()
		)
		if not sold then
			return false, sale
		end
		if type(sale.order) ~= "table" then
			return false, "NoOrderCreated"
		end
		return true, sale.order.orderNumber
	end)
	if not entered then
		return false, success
	end
	if success then
		self:_notifyPlacements(companyId, session)
		self:_notifyOrders(companyId, session)
	end
	return success, result
end

-- Clears today's likers so a playtest can like the lot again.
function CompanyStateService:resetLikesForTest(companyId: string): boolean
	local session = self._sessions[companyId]
	if not session or not session.healthy then
		return false
	end
	local entered = self:_withSession(companyId, session, function(state)
		state.likes.today = {}
		session.dirty = true
		return true
	end)
	return entered
end

-- Deep copy of eventPurchases { [eventId]: { [itemKey]: count } } (CM2-45).
local function eventPurchasesCopy(purchases): { [string]: { [string]: number } }
	local copy = {}
	for eventId, items in pairs(purchases) do
		copy[eventId] = table.clone(items)
	end
	return copy
end

-- CM2-ONB3: the first customer waits at the lot (CustomerNpcService). Read-only.
function CompanyStateService:npcHoldsForStock(companyId: string): boolean
	local session = self._sessions[companyId]
	if not session then
		return false
	end
	return BusinessState.holdsFirstCustomer(session.state)
end

-- Detached copy of the figures a playtest compares; nil without a healthy session.
-- CM2-NET4 Amendment 3 (Studio test helper): a saved refreshAt written under an advanced test
-- clock lies in the future of a new Play session; this rolls the supplier stock now.
function CompanyStateService:restockSupplierForTest(companyId: string): boolean
	local session = self._sessions[companyId]
	if not session or not session.healthy then
		return false
	end
	local entered = self:_withSession(companyId, session, function(state)
		state.supplier.refreshAt = self._clock()
		SupplierStockService.refreshIfDue(state, self._clock(), self._randomRoll)
		state.revision += 1
		session.dirty = true
		return true
	end)
	return entered == true
end

function CompanyStateService:snapshotForTest(companyId: string): {}?
	local session = self._sessions[companyId]
	if not session or not session.healthy then
		return nil
	end
	local state = session.state
	local pending = {}
	for orderId, order in pairs(state.pendingOrders) do
		table.insert(pending, {
			orderId = orderId,
			status = order.status,
			quantity = order.quantity,
			createdAt = order.createdAt, -- CM2-ONB3
			dueAt = order.dueAt,
			requestId = order.requestId, -- CM2-50FIX
		})
	end
	table.sort(pending, function(a, b)
		return a.orderId < b.orderId
	end)
	local placements = {}
	for placementId, placement in pairs(state.layout.placements) do
		local transform = if type(placement.transform) == "table" then placement.transform else {}
		table.insert(placements, {
			placementId = placementId,
			speciesId = placement.speciesId,
			sizeId = placement.sizeId,
			x = transform.x,
			z = transform.z,
			reserved = state.reservations[placementId] ~= nil,
		})
	end
	table.sort(placements, function(a, b)
		return a.placementId < b.placementId
	end)
	-- CM2-25/26 Amendment 2: the sold spots the Lot Worker may restock, oldest first.
	local vacatedSpots = {}
	for _, spot in ipairs(session.vacatedSpots or {}) do
		table.insert(vacatedSpots, { x = spot.x, z = spot.z, sizeId = spot.sizeId })
	end
	-- CM2-35a A2: step 97 compares saved sales stats across a rejoin.
	local statDays = {}
	for _, entry in ipairs(state.salesStats.days) do
		table.insert(statDays, {
			day = entry.day,
			sold = entry.sold,
			saleValue = entry.saleValue,
			revenue = entry.revenue,
		})
	end
	local clock = self._clock()
	-- CM2-NET4FIX: step 94 checks the exact server cycle (rackOutAt - cycleStart)
	local orderRows = CustomerOrderService.summary(state, session.npcClaims).orders
	for _, row in ipairs(orderRows) do
		local order = state.customerOrders[tostring(row.orderNumber)]
		row.rackOutAt = if order then order.rackOutAt else nil
		row.carriedBy = if order then order.carriedBy else nil -- CM2-50FIX: who holds the tree
	end
	-- CM2-41CASH: the newest cash-history entries (oldest first), each a fresh table.
	local historyTail = {}
	for index = math.max(1, #state.history - HISTORY_TAIL + 1), #state.history do
		local e = state.history[index]
		table.insert(historyTail, { kind = e.kind, amount = e.amount, at = e.at })
	end
	return {
		saveName = state.saveName,
		cash = state.cash,
		reputation = state.reputation,
		revision = state.revision,
		revenue = state.revenue,
		sales = state.sales,
		stock = Receiving.totals(state),
		bays = Receiving.view(state, clock),
		placements = placements,
		mediumPrices = table.clone(state.mediumPrices),
		staff = table.clone(state.staff),
		staffEnergy = table.clone(state.staffEnergy),
		breakArea = table.clone(state.breakArea),
		vacatedSpots = vacatedSpots,
		loadedOrders = state.loadedOrders,
		missedPickups = state.missedPickups,
		drivePastCustomers = state.drivePastCustomers,
		customerVisits = state.customerVisits,
		abandonedCustomers = state.abandonedCustomers,
		walkedOutCustomers = state.walkedOutCustomers,
		reviewCount = state.reviews.count,
		ratingTenths = Reviews.ratingTenths(state),
		reviewsRecent = table.clone(state.reviews.recent), -- CM2-G15 A2: step 42 checks the window
		likes = state.likes.total,
		placementCount = placementCount(state),
		receiving = BusinessState.receivingSummary(state, clock),
		pendingOrders = pending,
		customerOrders = orderRows,
		clock = clock, -- Fix round 1 (F7): lets a playtest expire orders from the server's clock
		purchases = CompanyPurchases.snapshot(state), -- CM2-46a
		tutorial = table.clone(state.tutorial), -- CM2-49
		onboarding = table.clone(state.onboarding), -- CM2-ONB3
		storedTotal = Receiving.storedTotal(state),
		progression = table.clone(state.progression), -- CM2-G9a
		dayCycle = table.clone(state.dayCycle), -- CM2-G12a
		quests = { -- CM2-G11
			period = state.quests.period,
			progress = table.clone(state.quests.progress),
			claimed = table.clone(state.quests.claimed),
		},
		decorInventory = table.clone(state.decorInventory), -- CM2-A1
		eventPurchases = eventPurchasesCopy(state.eventPurchases), -- CM2-45
		decorPlacements = DecorPlacement.copy(state.decorPlacements), -- CM2-DECO3
		cocoaMachine = state.cocoaMachine, -- CM2-COCOA1
		-- CM2-35a A2: step 97
		schemaVersion = state.schemaVersion,
		appeal = { lot = state.appeal.lot },
		salesStats = {
			days = statDays,
			soldBySpecies = table.clone(state.salesStats.soldBySpecies),
			treesBought = state.salesStats.treesBought,
			supplierSpent = state.salesStats.supplierSpent,
		},
		historyTail = historyTail, -- CM2-41CASH
		rebirth = table.clone(state.rebirth), -- CM2-REBIRTH
	}
end

return CompanyStateService
