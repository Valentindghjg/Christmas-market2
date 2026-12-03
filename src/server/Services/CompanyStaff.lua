--!strict
-- Staff transactions of the company service (CM2-25/26, docs/archive/plans/CM2-25-26a.md): a mixin
-- that CompanyStateService installs. Server-trusted callers only (StaffNpcService); no client
-- request reaches these methods. Each runs inside the company's critical section, never
-- yields and returns false/nil when the session is not available. Staff never cost money
-- after the one-time hire: nothing here debits cash. Part b (docs/archive/plans/CM2-25-26b.md) adds
-- the runtime staff status (noteStaff), the Employees tab summary and the break-area notify.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Progression = require(Shared:WaitForChild("Progression"))
local Receiving = require(Shared:WaitForChild("Receiving"))
local Stocking = require(Shared:WaitForChild("Stocking"))
local Staff = require(Shared:WaitForChild("Staff")) -- CM2-NET3: carrierOf
local ElectricNetting = require(Shared:WaitForChild("ElectricNetting")) -- CM2-NET4
local CompanyNetting = require(script.Parent:WaitForChild("CompanyNetting"))
local CustomerOrderService = require(script.Parent:WaitForChild("CustomerOrderService"))
local EmployeeService = require(script.Parent:WaitForChild("EmployeeService"))
local PlacementService = require(script.Parent:WaitForChild("PlacementService"))
local BusinessState = require(Shared:WaitForChild("BusinessState")) -- CM2-G9c
local SupplierStockService = require(script.Parent:WaitForChild("SupplierStockService")) -- CM2-G9c
local LotManagerJob = require(script.Parent:WaitForChild("LotManagerJob")) -- CM2-G9c

local StaffConfig = GameConfig.Staff

local CompanyStaff = {}

-- A sold spot the Lot Worker restocks: { x, z, rotation, sizeId, speciesId }.
export type Spot = { x: number, z: number, rotation: number, sizeId: string, speciesId: string? }

local function finite(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local KEEP_SPOT_CODES = { NotEnoughTrees = true, BayChanged = true }

-- Runtime list of sold spots (newest last, at most VacatedSpotCap); never saved.
function CompanyStaff.noteVacated(session, spot)
	local spots = session.vacatedSpots
	if spots == nil then
		spots = {}
		session.vacatedSpots = spots
	end
	table.insert(spots, spot)
	while #spots > StaffConfig.VacatedSpotCap do
		table.remove(spots, 1)
	end
end

-- The bay to restock from: the lowest index holding the size and the sold species, else the
-- lowest index holding the size.
local function chooseBay(state, sizeId: string, speciesId: string?): number?
	local fallback: number? = nil
	for index = 1, Receiving.BayCount do
		local bay = state.bays[index]
		local stored = if type(bay) == "table" and type(bay.counts) == "table" then bay.counts[sizeId] else nil
		if type(stored) == "number" and stored >= 1 then
			if speciesId ~= nil and bay.speciesId == speciesId then
				return index
			end
			if fallback == nil then
				fallback = index
			end
		end
	end
	return fallback
end

local function findSpot(spots, spot): number?
	if type(spots) ~= "table" or type(spot) ~= "table" then
		return nil
	end
	for index, entry in ipairs(spots) do
		if entry.x == spot.x and entry.z == spot.z and entry.sizeId == spot.sizeId then
			return index
		end
	end
	return nil
end

-- The Employees tab's summary (CM2-25/26 part b): capacity, the break area and one row per role
-- in Staff.Roles order (5 rows since CM2-STAFF2). status is nil when not hired, "Standby" for a hired role outside
-- Staff.WorkingRoles (the Lot Manager until CM2-G9c), "Arriving" when hired without a live
-- record, else the director's status; energy comes from the live record, else the save.
function CompanyStaff.summary(session, state)
	local live = if type(session) == "table" and type(session.staffLive) == "table" then session.staffLive else {}
	local roles = {}
	for _, role in ipairs(StaffConfig.Roles) do
		local definition = GameConfig.Employees[role]
		local count = state.staff[role]
		local hired = type(count) == "number" and count >= 1
		local record = live[role]
		local energy = if type(record) == "table" then record.energy else state.staffEnergy[role]
		local status: string? = nil
		if hired and table.find(StaffConfig.WorkingRoles, role) == nil then
			status = "Standby"
		elseif hired then
			status = if type(record) == "table" then record.status else "Arriving"
		end
		table.insert(roles, {
			id = role,
			hired = hired,
			hireCost = definition.hireCost,
			locked = definition.requiredHqTier ~= nil and Progression.hqLevel(state) < definition.requiredHqTier,
			energy = math.floor(if finite(energy) then energy else StaffConfig.Energy.Max),
			status = status,
		})
	end
	return {
		hiredCount = EmployeeService.hiredCount(state),
		capacity = EmployeeService.capacity(state),
		breakArea = table.clone(state.breakArea),
		roles = roles,
	}
end

function CompanyStaff.install(CompanyStateService)
	-- Trusted server code (the break-area model, main.server.lua) follows Staff.MoveBreakArea.
	function CompanyStateService:setBreakAreaChangedHandler(handler: (companyId: string, area: any) -> ())
		self._breakAreaChanged = handler
	end

	function CompanyStateService:_notifyBreakArea(companyId: string, session)
		local handler = self._breakAreaChanged
		if handler and self._sessions[companyId] == session then
			local ok, err = pcall(handler, companyId, table.clone(session.state.breakArea))
			if not ok then
				warn(string.format("[ChristmasMarket2] break area sync failed for %s: %s", companyId, tostring(err)))
			end
		end
	end

	-- The director's live status and energy of one role (runtime only: never saved, no dirty
	-- flag, no section). A nil status removes the role's live record.
	function CompanyStateService:noteStaff(companyId: string, role: string, status: string?, energy: number?)
		local session = self._sessions[companyId]
		if session == nil or table.find(StaffConfig.Roles, role) == nil then
			return
		end
		local live = session.staffLive
		if live == nil then
			live = {}
			session.staffLive = live
		end
		if type(status) == "string" and finite(energy) then
			live[role] =
				{ status = status, energy = math.floor(math.clamp(energy :: number, 0, StaffConfig.Energy.Max)) }
		else
			live[role] = nil
		end
	end

	-- Runs fn(state, session) in the critical section of an available session.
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

	-- What the staff director needs of a live company; nil unless it is available.
	function CompanyStateService:getStaffView(companyId: string)
		local entered, view = withLive(self, companyId, function(state, session)
			local hired = {}
			for _, role in ipairs(StaffConfig.WorkingRoles) do
				hired[role] = type(state.staff[role]) == "number" and state.staff[role] >= 1
			end
			return {
				token = session.token,
				hired = hired,
				energy = table.clone(state.staffEnergy),
				breakArea = table.clone(state.breakArea),
				lotExpansion = state.progression.lotExpansion,
				electric = ElectricNetting.owned(state), -- CM2-NET4
			}
		end)
		return if entered then view else nil
	end

	-- Copies whole-number energy into the record. It rides along with the next save: no dirty
	-- flag, no revision.
	function CompanyStateService:setStaffEnergy(companyId: string, energies: { [string]: number }): boolean
		if type(energies) ~= "table" then
			return false
		end
		local entered = withLive(self, companyId, function(state)
			for _, role in ipairs(StaffConfig.Roles) do
				local value = energies[role]
				if finite(value) then
					state.staffEnergy[role] = math.floor(math.clamp(value, 0, StaffConfig.Energy.Max))
				end
			end
			return true
		end)
		return entered
	end

	-- The oldest order nobody carries, or nil. CM2-NET3: filter "netted" keeps only netted orders,
	-- "unnetted" only un-netted ones; nil or "any" keeps all. CM2-STAFF2: orders whose number is in
	-- `skip` (another staff record's target) are passed over.
	function CompanyStateService:staffPeekOrder(companyId: string, filter: string?, skip: { [number]: boolean }?)
		local _, peeked = withLive(self, companyId, function(state)
			local best = nil
			for _, order in pairs(state.customerOrders) do
				local isNetted = order.netStage == "netted"
				local pass = (filter == "netted" and not isNetted) or (filter == "unnetted" and isNetted)
				-- CM2-NET4: a tree in the input rack or the machine is not for staff
				pass = pass or order.netStage == "queued" or order.netStage == "netting"
				pass = pass or (skip ~= nil and skip[order.orderNumber] == true) -- CM2-STAFF2
				if not pass and order.carriedBy == nil and (best == nil or order.orderNumber < best.orderNumber) then
					best = order
				end
			end
			if best == nil then
				return nil
			end
			return {
				orderNumber = best.orderNumber,
				parkingSpace = best.parkingSpace,
				sizeId = best.sizeId,
				speciesId = best.speciesId,
				netted = best.netStage == "netted", -- CM2-NET1
				rackOut = best.rackOutAt ~= nil, -- CM2-NET4
			}
		end)
		return peeked
	end

	-- CM2-NET3: `role` picks the carrier ID (Staff.carrierOf); the Netter never claims a netted order.
	function CompanyStateService:staffClaimOrder(
		companyId: string,
		orderNumber: number,
		role: string?
	): (boolean, string?)
		local entered, ok, code = withLive(self, companyId, function(state, session)
			if role == "Netter" then
				local existing = if type(orderNumber) == "number"
					then state.customerOrders[tostring(orderNumber)]
					else nil
				if existing ~= nil and existing.netStage == "netted" then
					return false, "AlreadyNetted"
				end
			end
			local carried, result = CustomerOrderService.carry(state, Staff.carrierOf(role), orderNumber)
			if not carried then
				return false, result
			end
			state.revision += 1
			session.dirty = true
			return true, nil
		end)
		if not entered then
			return false, "CompanyUnavailable"
		end
		if ok then
			self:_notifyOrders(companyId, self._sessions[companyId])
		end
		return ok, code
	end

	-- Loads the carried order into its car exactly once; the customer leaves a review.
	-- CM2-STAFF2: `role` picks the carrier ID (Staff.carrierOf; nil = the Lot Worker's 0).
	function CompanyStateService:staffLoadOrder(companyId: string, orderNumber: number, role: string?): (boolean, any)
		local entered, ok, result = withLive(self, companyId, function(state, session)
			-- CM2-46a: Shining Star and Evergreen VIP apply to staff loads too.
			local loaded, review = CustomerOrderService.load(
				state,
				Staff.carrierOf(role),
				orderNumber,
				orderNumber,
				self._clock(),
				self:perksOf(companyId)
			)
			if not loaded then
				return false, review
			end
			state.revision += 1
			session.dirty = true
			return true, review
		end)
		if not entered then
			return false, "CompanyUnavailable"
		end
		if ok then
			local session = self._sessions[companyId]
			self:_notifyOrders(companyId, session, { orderNumber })
			self:_notifyReviews(companyId, session, { result })
		end
		return ok, result
	end

	function CompanyStateService:staffReleaseOrder(companyId: string, orderNumber: number, role: string?): boolean
		local entered, ok = withLive(self, companyId, function(state, session)
			local carrier = Staff.carrierOf(role) -- CM2-NET3
			local released = CustomerOrderService.release(state, carrier, orderNumber)
			CompanyNetting.clearLockFor(session, carrier)
			if released then
				state.revision += 1
				session.dirty = true
			end
			return released
		end)
		if entered and ok then
			self:_notifyOrders(companyId, self._sessions[companyId])
		end
		return entered and ok == true
	end

	-- The oldest sold spot that can be restocked. A spot that no longer fits is dropped; a spot
	-- without a bay holding its size waits (kept). CM2-STAFF2: a spot in `skip` (another staff
	-- record's target) is passed over and kept.
	function CompanyStateService:staffPeekRestock(companyId: string, skip: { any }?)
		local _, peeked = withLive(self, companyId, function(state, session)
			local spots = session.vacatedSpots
			if spots == nil then
				return nil
			end
			local input = Stocking.layoutInput(state)
			local index = 1
			while index <= #spots do
				local spot = spots[index]
				if skip ~= nil and findSpot(skip, spot) ~= nil then
					index += 1
				elseif not Stocking.check(input, spot.x, spot.z, spot.sizeId) then
					table.remove(spots, index)
				else
					local bay = chooseBay(state, spot.sizeId, spot.speciesId)
					if bay ~= nil then
						return {
							x = spot.x,
							z = spot.z,
							rotation = spot.rotation,
							sizeId = spot.sizeId,
							bay = bay,
							speciesId = state.bays[bay].speciesId,
						}
					end
					index += 1
				end
			end
			return nil
		end)
		return peeked
	end

	-- Places one tree from a bay on the sold spot in one atomic step; the bay count drops only
	-- here. NotEnoughTrees, BayChanged or no bay keep the spot; other refusals drop it.
	function CompanyStateService:staffRestock(companyId: string, spot): (boolean, string?)
		local entered, ok, code = withLive(self, companyId, function(state, session)
			local spots = session.vacatedSpots
			local index = findSpot(spots, spot)
			if index == nil then
				return false, "NoSpot"
			end
			local entry = spots[index]
			local bay = chooseBay(state, entry.sizeId, entry.speciesId)
			if bay == nil then
				return false, "NotEnoughTrees"
			end
			local prefix = "staff:" .. state.revision .. ":" .. math.floor(self._clock())
			local placed, result = PlacementService.stockFromBay(
				state,
				prefix,
				bay,
				state.bays[bay].speciesId,
				entry.sizeId,
				entry.x,
				entry.z,
				entry.rotation,
				1,
				GameConfig.Placement.Gap.Default
			)
			if not placed then
				if not KEEP_SPOT_CODES[result] then
					table.remove(spots, index)
				end
				return false, result
			end
			table.remove(spots, index)
			state.revision += 1
			session.dirty = true
			return true, nil
		end)
		if not entered then
			return false, "CompanyUnavailable"
		end
		if ok then
			local session = self._sessions[companyId]
			self:_notifyPlacements(companyId, session)
			self:_notifyReceiving(companyId, session)
		end
		return ok, code
	end

	-- CM2-G9c: the Lot Manager orders the supplier's recommended cart with company cash through
	-- the player's order path (placeCart: one debit per order ID). Server-trusted, StaffNpcService
	-- only; no client input reaches it. A refusal changes nothing but a due supplier refresh.
	function CompanyStateService:staffOrderTrees(companyId: string): (boolean, any)
		local entered, ok, result = withLive(self, companyId, function(state, session)
			local now = self._clock()
			if SupplierStockService.refreshIfDue(state, now, self._randomRoll) then
				session.dirty = true
			end
			local lines, code = LotManagerJob.cart(state)
			if lines == nil then
				return false, code
			end
			local requestId = GameConfig.LotManagerJob.RequestPrefix .. state.revision .. ":" .. math.floor(now)
			local placed, placeResult = BusinessState.placeCart(
				state,
				requestId,
				lines,
				now,
				BusinessState.deliverySecondsFor(state, self:perksOf(companyId).instantDelivery == true)
			)
			if not placed then
				return false, placeResult
			end
			state.revision += 1
			session.dirty = true
			return true, placeResult
		end)
		if not entered then
			return false, "CompanyUnavailable"
		end
		if ok then
			self:_notifyReceiving(companyId, self._sessions[companyId])
		end
		return ok, result
	end

	-- Studio test instrument only (StudioTestService; moved from CompanyStateService in CM2-G12a):
	-- sets the hired count of one employee type (GameConfig.Employees, Lot Manager included) without touching cash.
	function CompanyStateService:setStaffForTest(companyId: string, employeeId: string, count: number): boolean
		local employee = GameConfig.Employees[employeeId]
		if
			type(employee) ~= "table"
			or type(count) ~= "number"
			or count ~= math.floor(count)
			or count < 0
			or count > employee.maxCount
		then
			return false
		end
		local session = self._sessions[companyId]
		if not session or not session.healthy then
			return false
		end
		local entered = self:_withSession(companyId, session, function(state)
			state.staff[employeeId] = count
			state.revision += 1
			session.dirty = true
			return true
		end)
		return entered
	end
end

return CompanyStaff
