--!strict
-- The manual netting machine of the company service (CM2-NET1, docs/plans/CM2-NET1.md): a mixin
-- that CompanyStateService installs. A player (or the Lot Worker or Netter) holds the machine's prompt for
-- ManualPushSeconds; the hold sets a runtime lock { userId, orderNumber, since } on the session,
-- and Order.Net nets the carried order only for the lock holder after a completed hold. The lock
-- is never saved; hold events never touch the save. Every method runs inside the company's
-- critical section and never yields.
-- CM2-NETSELF: with Netting.SelfNetElectric players also hold the prompt on the electric machine.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Staff = require(Shared:WaitForChild("Staff")) -- CM2-NET3: carrierOf
local ElectricNetting = require(Shared:WaitForChild("ElectricNetting")) -- CM2-NET4
local CustomerOrderService = require(script.Parent:WaitForChild("CustomerOrderService"))

local Netting = GameConfig.Netting

local CompanyNetting = {}
-- The foreign holder of netLockForTest: never a Studio local player (-1..-8) nor the staff carrier (0).
CompanyNetting.TEST_HOLDER = -999999

local function isPositiveInteger(value: unknown): boolean
	return type(value) == "number" and value == value and value == math.floor(value) and value >= 1 and value < 2 ^ 31
end

local function findOrder(state, orderNumber: unknown)
	if not isPositiveInteger(orderNumber) then
		return nil
	end
	return state.customerOrders[tostring(orderNumber)]
end

local function carriedOrder(state, userId: number)
	for _, order in pairs(state.customerOrders) do
		if order.carriedBy == userId then
			return order
		end
	end
	return nil
end

local function isStale(lock, holdNow: number): boolean
	return holdNow - lock.since > Netting.ManualPushSeconds + Netting.LockGraceSeconds
end

local function holdDone(lock, holdNow: number): boolean
	return holdNow - lock.since >= Netting.ManualPushSeconds - Netting.HoldToleranceSeconds
end

-- Drops the machine lock when this user holds it (release, respawn, staff release).
function CompanyNetting.clearLockFor(session, userId: number)
	local lock = if type(session) == "table" then session.netLock else nil
	if lock ~= nil and lock.userId == userId then
		session.netLock = nil
	end
end

-- Starts a hold for the order the user carries; refuses while another user holds a live lock.
local function beginHold(
	self,
	session,
	state,
	userId: number,
	orderNumber: number?,
	byStaff: boolean
): (boolean, string?)
	-- CM2-NET4: the electric machine replaces the manual one (CM2-NETSELF: for staff, or with the switch off)
	if ElectricNetting.owned(state) and (byStaff or not Netting.SelfNetElectric) then
		return false, "UseRack"
	end
	local order = carriedOrder(state, userId)
	if order == nil or (orderNumber ~= nil and order.orderNumber ~= orderNumber) then
		return false, "NotCarrying"
	end
	if order.netStage == "netted" then
		return false, "AlreadyNetted"
	end
	local holdNow = self._holdClock()
	local lock = session.netLock
	if lock ~= nil and lock.userId ~= userId and not isStale(lock, holdNow) then
		return false, "MachineBusy"
	end
	session.netLock = { userId = userId, orderNumber = order.orderNumber, since = holdNow }
	return true, nil
end

function CompanyNetting.install(CompanyStateService)
	-- Runs fn(state, session) in the critical section of an available session (CompanyStaff's pattern).
	local function withLive(self, companyId: string, fn): (boolean, any, any)
		local session = self._sessions[companyId]
		if session == nil or not self:isAvailable(companyId) then
			return false, nil, nil
		end
		local entered, first, second = self:_withSession(companyId, session, function(state)
			return fn(state, session)
		end)
		if not entered then
			return false, nil, nil
		end
		return true, first, second
	end

	-- The prompt's hold began (main.server, after plot and reach checks). No revision change.
	function CompanyStateService:netHoldBegin(companyId: string, userId: number): (boolean, string?)
		local entered, ok, code = withLive(self, companyId, function(state, session)
			return beginHold(self, session, state, userId, nil, false)
		end)
		if not entered then
			return false, "CompanyUnavailable"
		end
		return ok, code
	end

	-- The prompt's hold ended: an early release frees the machine; a completed hold stays for Triggered.
	function CompanyStateService:netHoldEnd(companyId: string, userId: number)
		withLive(self, companyId, function(_state, session)
			local lock = session.netLock
			if lock ~= nil and lock.userId == userId and not holdDone(lock, self._holdClock()) then
				session.netLock = nil
			end
			return true
		end)
	end

	-- Order.Net (no yield): nets the carried order for the holder of a completed hold.
	function CompanyStateService:_netOrder(
		session,
		state,
		userId: number,
		orderNumber: number,
		byStaff: boolean?
	): (boolean, any)
		-- CM2-NET4: the electric machine replaces the manual one (CM2-NETSELF: for staff, or with the switch off)
		if ElectricNetting.owned(state) and (byStaff == true or not Netting.SelfNetElectric) then
			return false, "UseRack"
		end
		local order = findOrder(state, orderNumber)
		if order == nil then
			return false, "UnknownOrder"
		end
		if order.carriedBy ~= userId then
			return false, "NotCarrying"
		end
		if order.netStage == "netted" then
			return true, order.orderNumber
		end
		local holdNow = self._holdClock()
		local lock = session.netLock
		if lock == nil or isStale(lock, holdNow) then
			return false, "HoldRequired"
		end
		if lock.userId ~= userId then
			return false, "MachineBusy"
		end
		if lock.orderNumber ~= order.orderNumber or not holdDone(lock, holdNow) then
			return false, "HoldRequired"
		end
		local ok, result = CustomerOrderService.net(
			state,
			userId,
			order.orderNumber,
			if ElectricNetting.owned(state) then "electric" else "manual"
		)
		if not ok then
			return false, result
		end
		session.netLock = nil
		if type(state.onboarding) == "table" then
			state.onboarding.netHintDone = true
		end
		return true, result
	end

	-- The Lot Worker or Netter starts netting the order it carries (StaffNpcService); CM2-NET3: `role`.
	function CompanyStateService:staffNetBegin(
		companyId: string,
		orderNumber: number,
		role: string?
	): (boolean, string?)
		local entered, ok, code = withLive(self, companyId, function(state, session)
			return beginHold(self, session, state, Staff.carrierOf(role), orderNumber, true)
		end)
		if not entered then
			return false, "CompanyUnavailable"
		end
		return ok, code
	end

	-- The Lot Worker's or Netter's hold is done: nets the order exactly once; CM2-NET3: `role`.
	function CompanyStateService:staffNetFinish(companyId: string, orderNumber: number, role: string?): (boolean, any)
		local entered, ok, result = withLive(self, companyId, function(state, session)
			local netted, value = self:_netOrder(session, state, Staff.carrierOf(role), orderNumber, true)
			if not netted then
				return false, value
			end
			state.revision += 1
			session.dirty = true
			return true, value
		end)
		if not entered then
			return false, "CompanyUnavailable"
		end
		if ok then
			self:_notifyOrders(companyId, self._sessions[companyId])
		end
		return ok, result
	end

	-- CM2-NET4: Order.Drop (no yield) puts the carried tree into the electric machine's input rack.
	function CompanyStateService:_dropOrder(session, state, userId: number, orderNumber: number): (boolean, any)
		local ok, result = ElectricNetting.drop(state, userId, orderNumber, self._clock())
		if ok then
			CompanyNetting.clearLockFor(session, userId)
		end
		return ok, result
	end

	-- CM2-NET4: the Lot Worker or Netter drops the order it carries into the input rack.
	function CompanyStateService:staffDropOrder(companyId: string, orderNumber: number, role: string?): (boolean, any)
		local entered, ok, result = withLive(self, companyId, function(state, session)
			local dropped, value = self:_dropOrder(session, state, Staff.carrierOf(role), orderNumber)
			if not dropped then
				return false, value
			end
			state.revision += 1
			session.dirty = true
			return true, value
		end)
		if not entered then
			return false, "CompanyUnavailable"
		end
		if ok then
			self:_notifyOrders(companyId, self._sessions[companyId])
		end
		return ok, result
	end

	-- CM2-LAYOUTFREE-b: true while the machine is held or a tree waits in its input rack, runs in it
	-- or waits in its output rack (Fixture.Move of the Netting answers NetBusy). No session: false.
	-- Read-only; runs inside the company's critical section (the move guard).
	function CompanyStateService:nettingBusy(companyId: string): boolean
		local session = self._sessions[companyId]
		if not session then
			return false
		end
		if session.netLock ~= nil then
			return true
		end
		local lists = ElectricNetting.lists(session.state)
		return #lists.input > 0 or lists.machine ~= nil or #lists.output > 0
	end

	-- Studio test instrument only (StudioTestService `netBusy`): a foreign holder (TEST_HOLDER) takes or frees the machine.
	function CompanyStateService:netLockForTest(companyId: string, held: boolean): boolean
		local entered = withLive(self, companyId, function(_state, session)
			session.netLock = if held
				then { userId = CompanyNetting.TEST_HOLDER, orderNumber = 0, since = self._holdClock() }
				else nil
			return true
		end)
		return entered
	end
end

return CompanyNetting
