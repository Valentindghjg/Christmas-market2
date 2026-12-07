--!strict
-- VIP guest (CM2-VIP, docs/plans/CM2-VIP.md): schedules the VIP offers and brings the paid VIPs.
-- After the tutorial (FirstDelaySeconds after Done in this session or after a Done save loads),
-- then IntervalSeconds after each offer spawn, an unpaid VIP ("Offer") drives up and waits at the
-- lot entrance. A granted VipGuest receipt adds a pending VIP to the save (Purchases); this
-- service turns the waiting VIP into a paid one, or spawns a paid VIP when none waits (retried
-- every PaidRetrySeconds), so a late receipt is never lost. Only while the save is loaded; no
-- offline catch-up. Money moves only in completeVisit with a pending VIP.
-- Send away (CM2-VIPDISMISS): dismiss walks the waiting unpaid VIP out; refused while one is paid.
--
-- deps: companies (liveCompanyIds, vipStatus), npc (spawnVip, payVip, vipVisit, dismissVip),
-- plotOf(companyId), clock(), productReady(), notify(companyId, key). Headless-testable.
-- Studio runs hold offers off (setOffersForTest, CM2-VIPID).
-- VIP Night (CM2-EVENTVIP): while the optional dep eventActive() is true no offer spawns, a waiting
-- offer is sent away and nothing is promptable; pending paid VIPs are still served.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local VipGuestService = {}
VipGuestService.__index = VipGuestService

type Active = { visitId: string, kind: string }
type Runtime = { active: Active?, nextOfferAt: number?, retryAt: number }

function VipGuestService.new(deps)
	local self = setmetatable({}, VipGuestService)
	self._companies = deps.companies
	self._npc = deps.npc
	self._plotOf = deps.plotOf
	self._clock = deps.clock
	self._productReady = deps.productReady
	self._notify = deps.notify
	self._runtime = {} :: { [string]: Runtime }
	self._offersOn = true
	self._eventActive = deps.eventActive -- CM2-EVENTVIP, optional
	return self
end

-- CM2-EVENTVIP: true while VIP Night runs.
function VipGuestService:_eventOn(): boolean
	return self._eventActive ~= nil and self._eventActive() == true
end

function VipGuestService:_runtimeOf(companyId: string): Runtime
	local runtime = self._runtime[companyId]
	if runtime == nil then
		runtime = { active = nil, nextOfferAt = nil, retryAt = 0 }
		self._runtime[companyId] = runtime
	end
	return runtime
end

-- Step 1: a gone visit or a paid VIP that bought clears the active VIP.
function VipGuestService:_clearDone(runtime: Runtime)
	local active = runtime.active
	if active == nil then
		return
	end
	local info = self._npc:vipVisit(active.visitId)
	if info == nil or (active.kind == "Paid" and info.sold == true) then
		runtime.active = nil
	end
end

-- Step 2: a pending paid VIP turns the waiting VIP into a paid one, or a paid VIP drives up.
-- Returns true when the company has a pending VIP (step 3 is skipped then).
function VipGuestService:_servePending(companyId: string, runtime: Runtime, pending: number, now: number): boolean
	if pending < 1 then
		return false
	end
	local active = runtime.active
	if active ~= nil and active.kind == "Offer" then
		if self._npc:payVip(active.visitId) then
			active.kind = "Paid"
		else
			runtime.active = nil
		end
	end
	if runtime.active == nil and now >= runtime.retryAt then
		local plotId = self._plotOf(companyId)
		if plotId ~= nil then
			local ok, visitId = self._npc:spawnVip(companyId, plotId, true)
			if ok then
				runtime.active = { visitId = visitId, kind = "Paid" }
			end
		end
		runtime.retryAt = now + GameConfig.VipGuest.PaidRetrySeconds
	end
	return true
end

-- Step 3: the offer schedule.
function VipGuestService:_offer(companyId: string, runtime: Runtime, tutorialDone: boolean, now: number)
	if not self._offersOn then
		return
	end
	if self:_eventOn() then
		return
	end
	if not (self._productReady() == true and tutorialDone) then
		return
	end
	local config = GameConfig.VipGuest
	if runtime.nextOfferAt == nil then
		runtime.nextOfferAt = now + config.FirstDelaySeconds
	end
	if runtime.active ~= nil or now < (runtime.nextOfferAt :: number) then
		return
	end
	local plotId = self._plotOf(companyId)
	local ok, visitId = false, ""
	if plotId ~= nil then
		ok, visitId = self._npc:spawnVip(companyId, plotId, false)
	end
	if ok then
		runtime.active = { visitId = visitId, kind = "Offer" }
		self._notify(companyId, "vipArrived")
		runtime.nextOfferAt = now + config.IntervalSeconds
	else
		runtime.nextOfferAt = now + config.PaidRetrySeconds
	end
end

function VipGuestService:_tickCompany(companyId: string, now: number)
	local status = self._companies:vipStatus(companyId)
	if status == nil then
		return
	end
	local runtime = self:_runtimeOf(companyId)
	self:_clearDone(runtime)
	if self:_servePending(companyId, runtime, status.pending, now) then
		return
	end
	if self:_eventOn() then
		-- CM2-EVENTVIP: send a waiting offer away (false until he waits; retried each tick; step 1
		-- clears it once gone) and skip the offer schedule.
		local active = runtime.active
		if active ~= nil and active.kind == "Offer" then
			self._npc:dismissVip(active.visitId)
		end
		return
	end
	self:_offer(companyId, runtime, status.tutorialDone, now)
end

-- One pass over the live companies, sorted by ID; companies no longer live are forgotten.
function VipGuestService:tick()
	if not GameConfig.VipGuest.Enabled then
		return
	end
	local now = self._clock()
	local ids = table.clone(self._companies:liveCompanyIds())
	table.sort(ids)
	local live: { [string]: boolean } = {}
	for _, companyId in ipairs(ids) do
		live[companyId] = true
	end
	for companyId in pairs(self._runtime) do
		if not live[companyId] then
			self._runtime[companyId] = nil
		end
	end
	for _, companyId in ipairs(ids) do
		self:_tickCompany(companyId, now)
	end
end

-- True while the company's unpaid VIP waits at the entrance (VipWaiting) and nothing is pending.
function VipGuestService:promptable(companyId: string): boolean
	if self:_eventOn() then
		return false
	end
	local runtime = self._runtime[companyId]
	local active = if runtime ~= nil then runtime.active else nil
	if active == nil or active.kind ~= "Offer" then
		return false
	end
	local info = self._npc:vipVisit(active.visitId)
	if info == nil or info.state ~= "VipWaiting" then
		return false
	end
	local status = self._companies:vipStatus(companyId)
	return status ~= nil and status.pending == 0
end

-- A VIP was just paid for: runs step 2 for the company at once.
function VipGuestService:wake(companyId: string)
	if not GameConfig.VipGuest.Enabled then
		return
	end
	local status = self._companies:vipStatus(companyId)
	if status == nil then
		return
	end
	self:_servePending(companyId, self:_runtimeOf(companyId), status.pending, self._clock())
end

-- CM2-VIPDISMISS: the lot team sends the waiting unpaid VIP away. The pending check runs before the
-- visit check, so a granted receipt always wins. runtime.active and nextOfferAt stay as they are
-- (step 1 clears active once the visit is gone).
function VipGuestService:dismiss(companyId: string): (boolean, string?)
	if not GameConfig.VipGuest.Enabled then
		return false, "VipGone"
	end
	local status = self._companies:vipStatus(companyId)
	if status == nil then
		return false, "CompanyUnavailable"
	end
	if status.pending > 0 then
		return false, "VipPaid"
	end
	local runtime = self._runtime[companyId]
	local active = if runtime ~= nil then runtime.active else nil
	if active == nil or active.kind ~= "Offer" then
		return false, "VipGone"
	end
	if not self._npc:dismissVip(active.visitId) then
		return false, "VipGone"
	end
	return true, nil
end

-- Studio test instrument only (StudioTestService, Amendment 2): a hook-spawned VIP becomes the
-- company's active VIP, so a grant pays the waiting one instead of spawning a second.
function VipGuestService:adoptForTest(companyId: string, visitId: string, kind: string)
	self:_runtimeOf(companyId).active = { visitId = visitId, kind = kind }
end

-- Studio test instrument only (StudioTestService, Amendment 3): forgets the company's active VIP
-- and its offer and retry times.
function VipGuestService:resetForTest(companyId: string)
	self._runtime[companyId] = nil
end

-- Studio test instrument only (CM2-VIPID): false holds the offer schedule (step 3) off; paid VIPs are still served.
function VipGuestService:setOffersForTest(on: boolean)
	self._offersOn = on == true
end

-- Studio test instrument only (StudioTestService): pending count, active VIP, promptable flag.
function VipGuestService:stateForTest(companyId: string)
	local runtime = self._runtime[companyId]
	local active = if runtime ~= nil and runtime.active ~= nil then table.clone(runtime.active) else nil
	local status = self._companies:vipStatus(companyId)
	return {
		pending = if status ~= nil then status.pending else 0,
		active = active,
		promptable = self:promptable(companyId),
	}
end

return VipGuestService
