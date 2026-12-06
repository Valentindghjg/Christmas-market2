--!strict
-- Visible staff at work (CM2-25/26, docs/archive/plans/CM2-25-26a.md): the director. A hired Cashier
-- walks to the counter and serves the queue; a hired Lot Worker loads customer cars and
-- restocks sold spots from the bays. Both get gently tired, rest at the break area and go back
-- to work. CM2-NET3: a hired Netter carries each sold, un-netted tree to the netting machine,
-- nets it and puts it back on its pickup spot; the Lot Worker then loads only netted trees.
-- CM2-STAFF2: two Lot Workers (LotWorker, LotWorker2) each do every lot job; without a Netter each nets itself.
-- CM2-STAFF2: they never take the same job: distinct carrier IDs, and the director skips another record's target. It requires only GameConfig, NpcPath and Staff and calls no game service itself:
-- the company service (transactions), the plot lookup, the world adapter (avatar, carried
-- tree) and the clock are injected, so it runs headless like CustomerNpcService.
--
-- Orders and stock change only in the company service's staff* methods (server-trusted,
-- inside the company's critical section); no client input reaches this module. A record that
-- loses its session (unload, reload, save switch), its plot or its hire is removed; a claimed
-- order is released (a harmless no-op on a reloaded session, which clears carried orders).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local HqFrame = require(Shared:WaitForChild("HqFrame")) -- CM2-32/33b
local NpcPath = require(Shared:WaitForChild("NpcPath"))
local Staff = require(Shared:WaitForChild("Staff"))

local Config = GameConfig.Staff
-- CM2-G9c
local Job = GameConfig.LotManagerJob
local Npc = GameConfig.Customers.Npc

-- Float slack for timers driven by fractional tick clocks.
local EPSILON = 1e-6
-- An intermediate corner counts as reached within ArriveRadius once the avatar has stopped.
local STOPPED_STUDS = 0.05
-- The Lot Worker at its post faces the lot.
local LOT_WORKER_FACING = { x = 0, z = 5 }

local StaffNpcService = {}
StaffNpcService.__index = StaffNpcService

type Point = NpcPath.Point
type FsmEntry = { timeout: number?, leg: boolean }

-- Leg states end on arrival or after their timeout (with a snap to the goal). OnDuty and Idle
-- are stationary and leave only by their conditions; Resting ends rested or after
-- RestMaxSeconds; LoadLoop (load staff only) ends after its own seconds.
StaffNpcService.Fsm = {
	WalkingToPost = { timeout = Npc.LegTimeoutSeconds, leg = true },
	OnDuty = { timeout = nil, leg = false },
	Idle = { timeout = nil, leg = false },
	WalkingToPickup = { timeout = Npc.LegTimeoutSeconds, leg = true },
	CarryingToCar = { timeout = Npc.LegTimeoutSeconds, leg = true },
	-- CM2-NET1: an un-netted order goes through the netting machine first.
	CarryingToMachine = { timeout = Npc.LegTimeoutSeconds, leg = true },
	Netting = { timeout = Npc.LegTimeoutSeconds, leg = false },
	-- CM2-NET3: the Netter carries the netted tree back to its pickup spot.
	CarryingToPickup = { timeout = Npc.LegTimeoutSeconds, leg = true },
	-- CM2-NET4: an un-netted tree goes into the electric machine's input rack.
	CarryingToRack = { timeout = Npc.LegTimeoutSeconds, leg = true },
	WalkingToBay = { timeout = Npc.LegTimeoutSeconds, leg = true },
	CarryingToSpot = { timeout = Npc.LegTimeoutSeconds, leg = true },
	WalkingToBreak = { timeout = Npc.LegTimeoutSeconds, leg = true },
	Resting = { timeout = Config.RestMaxSeconds, leg = false },
	LoadLoop = { timeout = Npc.LoadSeconds, leg = false },
	-- CM2-G9c: the Lot Manager walks into the HQ, orders at the computer and walks out to rest.
	EnteringHQ = { timeout = Npc.LegTimeoutSeconds, leg = true },
	AtComputer = { timeout = nil, leg = false },
	LeavingHQ = { timeout = Npc.LegTimeoutSeconds, leg = true },
} :: { [string]: FsmEntry }
local Fsm = StaffNpcService.Fsm

-- The Employees tab's status of each state (CM2-25/26 part b); load-test states have none.
local UI_STATUS: { [string]: string } = {
	OnDuty = "Working",
	Idle = "Working",
	WalkingToPickup = "Working",
	CarryingToCar = "Working",
	CarryingToMachine = "Working",
	Netting = "Working",
	CarryingToPickup = "Working", -- CM2-NET3
	CarryingToRack = "Working", -- CM2-NET4
	WalkingToBay = "Working",
	CarryingToSpot = "Working",
	WalkingToPost = "OnTheWay",
	WalkingToBreak = "Resting",
	Resting = "Resting",
	-- CM2-G9c
	EnteringHQ = "OnTheWay",
	AtComputer = "Working",
	LeavingHQ = "Resting",
}

local function validPoint(value: any): Point?
	if type(value) == "table" and type(value.x) == "number" and type(value.z) == "number" then
		return { x = value.x, z = value.z }
	end
	return nil
end

local function elapsed(now: number, since: number, seconds: number): boolean
	return now - since >= seconds - EPSILON
end

-- CM2-LAYOUTFREE-b: a lot point of the netting config in the Netting frame of the layout `hq`.
local function nettingFramed(hq: HqFrame.Layout?, p: { x: number, z: number }): Point
	local x, z = HqFrame.memberPoint(hq, "Netting", p.x, p.z)
	return { x = x, z = z }
end

local function nettingApproach(hq: HqFrame.Layout?): Point
	return nettingFramed(hq, Config.NettingApproach)
end

-- CM2-NET4: where staff stand at the electric machine's racks.
local function inputRackApproach(hq: HqFrame.Layout?): Point
	return nettingFramed(hq, Config.InputRackApproach)
end

local function outputRackApproach(hq: HqFrame.Layout?): Point
	return nettingFramed(hq, Config.OutputRackApproach)
end

-- CM2-G9d-b: the checkout station a role serves (index in Staff.StationCashiers), or nil.
local function stationOf(role: string): number?
	return table.find(Config.StationCashiers, role)
end

-- CM2-32/33b: the station posts stand in the HQ frame `hq` (nil = the default frame).
-- CM2-LAYOUTFREE-b: `hq` is the fixture layout; the Netter's post follows the Netting.
local function postOf(role: string, hq: HqFrame.Layout?): Point
	local station = stationOf(role)
	if station ~= nil then
		return NpcPath.staffPoint(station, hq)
	end
	-- CM2-NET3: the Netter waits at the machine.
	if role == "Netter" then
		return nettingApproach(hq)
	end
	-- CM2-STAFF2
	if role == "LotWorker2" then
		return { x = Config.LotWorker2Post.x, z = Config.LotWorker2Post.z }
	end
	return { x = Config.LotWorkerPost.x, z = Config.LotWorkerPost.z }
end

local function postFacing(role: string, hq: HqFrame.Layout?): Point
	local station = stationOf(role)
	if station ~= nil then
		return NpcPath.queueSlot(1, station, hq)
	end
	-- CM2-NET3
	if role == "Netter" then
		return nettingFramed(hq, GameConfig.Netting.Machine)
	end
	return LOT_WORKER_FACING
end

local function areaCentre(area): Point
	return { x = area.x, z = area.z }
end

-- Identifies a break-area spot; a changed key means the area was moved.
local function breakKey(area): string
	return tostring(area.x) .. ":" .. tostring(area.z) .. ":" .. tostring(area.rotation)
end

-- The break area every load-test record uses: candidate 1, rotation 0.
local function loadArea()
	local first = Config.BreakArea.Candidates[1]
	return { x = first.x, z = first.z, rotation = 0 }
end

-- deps = {companies, plotOf(companyId) -> plotId?, world, now() -> seconds}
-- options = {maxPerServer?}
function StaffNpcService.new(deps, options)
	local self = setmetatable({}, StaffNpcService)
	local opts = if type(options) == "table" then options else {}
	self._companies = deps.companies
	self._plotOf = deps.plotOf
	self._worldAdapter = deps.world
	self._now = deps.now
	self._maxPerServer = if type(opts.maxPerServer) == "number" then opts.maxPerServer else Config.MaxPerServer
	self._records = {}
	self._retryAt = {}
	self._seq = 0
	self._stopped = false
	self._warned = {}
	self._snaps = 0
	self._loadSnaps = 0
	self._energySavedAt = nil :: number?
	return self
end

-- Every world call goes through here: an error warns once per method and counts as nil.
function StaffNpcService:_call(method: string, ...): any
	local world = self._worldAdapter
	local fn = if type(world) == "table" then world[method] else nil
	local ok, result
	if type(fn) == "function" then
		ok, result = pcall(fn, world, ...)
	else
		ok, result = false, "missing method"
	end
	if not ok then
		if not self._warned[method] then
			self._warned[method] = true
			warn(string.format("[ChristmasMarket2] StaffWorldFailed %s: %s", method, tostring(result)))
		end
		return nil
	end
	return result
end

function StaffNpcService:_position(record): Point?
	return validPoint(self:_call("position", record.id))
end

-- Live records sorted by staff ID.
function StaffNpcService:_ordered()
	local list = {}
	for _, record in pairs(self._records) do
		table.insert(list, record)
	end
	table.sort(list, function(a, b)
		return a.id < b.id
	end)
	return list
end

-- CM2-32/33b: the fixture layout of the record's save (nil for load tests = the default frame).
function StaffNpcService:_hqOf(record): HqFrame.Layout?
	if record.loadTest then
		return nil
	end
	return self._companies:npcLayout(record.companyId)
end

-- CM2-32/33b (H9): a lot-frame point of the Lot Manager job config in the record's Stand frame.
function StaffNpcService:_framed(record, p: Point): Point
	local x, z = HqFrame.memberPoint(self:_hqOf(record), "Stand", p.x, p.z)
	return { x = x, z = z }
end

-- Movement (same algorithm as CustomerNpcService) ---------------------------------------------

-- Routes from the avatar's position (or its last goal) to `to` and issues the first MoveTo.
-- A standing avatar is unanchored first.
function StaffNpcService:_startRoute(record, to: Point, now: number)
	self:_call("setAnchored", record.id, false)
	local from = self:_position(record) or record.goal
	-- CM2-G9d-b Amendment 1 (A3): routes avoid only the built checkout counters (1 for load tests).
	local stations = if record.loadTest then 1 else self._companies:npcCheckoutStations(record.companyId)
	record.waypoints = NpcPath.route(from, to, record.level, stations, self:_hqOf(record))
	record.waypointIndex = 1
	record.legStartedAt = now
	record.lastPos = nil
	record.goal = record.waypoints[#record.waypoints] or to
	local first = record.waypoints[1]
	if first ~= nil then
		self:_call("moveTo", record.id, first)
	end
	record.issuedAt = now
end

-- Advances the waypoint and re-issues MoveTo after ReissueSeconds; true once the route is done.
function StaffNpcService:_advance(record, now: number): boolean
	local target = record.waypoints[record.waypointIndex]
	if target == nil then
		return true
	end
	local position = self:_position(record)
	local radius = Npc.ArriveRadius
	if record.waypointIndex < #record.waypoints then
		local stopped = position ~= nil
			and record.lastPos ~= nil
			and NpcPath.distance(position, record.lastPos) < STOPPED_STUDS
		radius = if stopped then Npc.ArriveRadius else Npc.CornerRadius
	end
	local done = false
	if position ~= nil and NpcPath.distance(position, target) <= radius then
		record.waypointIndex += 1
		local nextPoint = record.waypoints[record.waypointIndex]
		if nextPoint == nil then
			done = true
		else
			self:_call("moveTo", record.id, nextPoint)
			record.issuedAt = now
		end
	elseif elapsed(now, record.issuedAt, Npc.ReissueSeconds) then
		self:_call("moveTo", record.id, target)
		record.issuedAt = now
	end
	record.lastPos = position
	return done
end

-- A stuck leg ends at its goal.
function StaffNpcService:_snap(record)
	self:_call("snapTo", record.id, record.goal)
	record.snaps += 1
	if record.loadTest then
		self._loadSnaps += 1
	else
		self._snaps += 1
	end
	record.waypointIndex = #record.waypoints + 1
end

-- The leg is done: arrived, or timed out and snapped to the goal.
function StaffNpcService:_legDone(record, now: number): boolean
	if self:_advance(record, now) then
		return true
	end
	if elapsed(now, record.legStartedAt, Npc.LegTimeoutSeconds) then
		self:_snap(record)
		return true
	end
	return false
end

-- States ---------------------------------------------------------------------------------------

function StaffNpcService:_enter(record, state: string, now: number)
	record.state = state
	record.enteredAt = now
	self:_call("setState", record.id, state)
end

-- Enters a leg state and starts walking to `to`.
function StaffNpcService:_walk(record, state: string, to: Point, now: number)
	self:_enter(record, state, now)
	self:_startRoute(record, to, now)
end

-- Enters a stationary state: snaps to the exact point, faces its target and anchors.
function StaffNpcService:_stand(record, state: string, at: Point, faceTo: Point, now: number)
	self:_enter(record, state, now)
	record.waypoints = {}
	record.waypointIndex = 1
	record.goal = { x = at.x, z = at.z }
	self:_call("snapTo", record.id, at)
	self:_call("face", record.id, faceTo)
	self:_call("setAnchored", record.id, true)
end

-- CM2-G9c: a straight leg without routing (inside the HQ, an NpcPath obstacle); as _startRoute.
function StaffNpcService:_walkDirect(record, state: string, to: Point, now: number)
	self:_enter(record, state, now)
	self:_call("setAnchored", record.id, false)
	record.waypoints = { { x = to.x, z = to.z } }
	record.waypointIndex = 1
	record.legStartedAt = now
	record.lastPos = nil
	record.goal = { x = to.x, z = to.z }
	self:_call("moveTo", record.id, record.waypoints[1])
	record.issuedAt = now
end

-- CM2-G9c: the HQ computer's door, desk and facing point of the record's plot, or nil.
function StaffNpcService:_computerStand(record)
	local world = self._worldAdapter
	if type(world) ~= "table" or type(world.computerStand) ~= "function" then
		return nil
	end
	local raw = self:_call("computerStand", record.plotId)
	if type(raw) ~= "table" then
		return nil
	end
	local desk = validPoint(raw.desk)
	local face = validPoint(raw.face)
	if desk == nil or face == nil then
		return nil
	end
	local door = validPoint(raw.door)
	if door == nil then
		-- CM2-32/33b (H9): the fallback door follows the HQ frame.
		local hq = self:_hqOf(record)
		local dx = HqFrame.memberInverse(hq, "Stand", desk.x, desk.z)
		local x, z = HqFrame.memberPoint(hq, "Stand", dx, Job.DoorFallbackZ)
		door = { x = x, z = z }
	end
	return { door = door, desk = desk, face = face }
end

function StaffNpcService:_toPost(record, now: number)
	-- CM2-G9c: the Lot Manager walks to the HQ door (or to its fallback post without an HQ computer).
	if record.role == "LotManager" then
		record.hq = self:_computerStand(record)
		if record.hq ~= nil then
			self:_walk(record, "WalkingToPost", record.hq.door, now)
			record.hqExit = { x = record.goal.x, z = record.goal.z }
		else
			self:_walk(record, "WalkingToPost", self:_framed(record, Job.FallbackPost), now)
		end
		return
	end
	self:_walk(record, "WalkingToPost", postOf(record.role, self:_hqOf(record)), now)
end

-- CM2-G9c: the Lot Manager stands at the computer; the first order attempt follows shortly.
function StaffNpcService:_atComputer(record, at: Point, face: Point, now: number)
	self:_stand(record, "AtComputer", at, face, now)
	record.nextOrderAt = now + Job.FirstOrderSeconds
end

-- CM2-G9c: a Lot Manager inside the HQ walks out straight first; then (or else) the break.
function StaffNpcService:_leave(record, now: number)
	if record.hqExit ~= nil and record.hq ~= nil then
		self:_walkDirect(record, "LeavingHQ", record.hqExit, now)
	else
		self:_toBreak(record, now)
	end
end

function StaffNpcService:_toBreak(record, now: number)
	self:_walk(record, "WalkingToBreak", Staff.restPoint(record.area, record.role), now)
end

-- CM2-STAFF2: what the other records of the same company target: their Load/Net order numbers
-- (a set) and their Restock spots (a list), so two staff never walk to the same job.
function StaffNpcService:_targets(record): ({ [number]: boolean }, { any })
	local orders: { [number]: boolean } = {}
	local spots = {}
	for _, other in pairs(self._records) do
		local job = other.job
		if other ~= record and not other.loadTest and other.companyId == record.companyId and type(job) == "table" then
			if (job.kind == "Load" or job.kind == "Net") and type(job.orderNumber) == "number" then
				orders[job.orderNumber] = true
			elseif job.kind == "Restock" and type(job.spot) == "table" then
				table.insert(spots, job.spot)
			end
		end
	end
	return orders, spots
end

-- The Lot Worker's next job from where it stands: tired -> break; else the oldest uncarried
-- order; else a sold spot to restock. False when there is nothing to do.
function StaffNpcService:_nextJob(record, now: number): boolean
	if record.role == "Netter" then
		return self:_nextNetJob(record, now) -- CM2-NET3
	end
	if Staff.isTired(record.energy) then
		self:_toBreak(record, now)
		return true
	end
	-- CM2-NET3: while a Netter is hired the Lot Worker loads only netted orders.
	-- CM2-NET4: with the electric machine too; without a Netter it then drops un-netted trees into the rack.
	local skipOrders, skipSpots = self:_targets(record) -- CM2-STAFF2
	local order = self._companies:staffPeekOrder(
		record.companyId,
		if record.netterHired or record.electric then "netted" else nil,
		skipOrders
	)
	if type(order) ~= "table" and record.electric and not record.netterHired then
		order = self._companies:staffPeekOrder(record.companyId, "unnetted", skipOrders)
	end
	if type(order) == "table" then
		record.job = {
			kind = "Load",
			orderNumber = order.orderNumber,
			space = order.parkingSpace,
			sizeId = order.sizeId,
			speciesId = order.speciesId,
			netted = order.netted == true, -- CM2-NET1
			claimed = false,
			netSince = nil :: number?,
		}
		-- CM2-NET4: a tree on the output rack is taken there
		local pickup = if order.rackOut == true
			then outputRackApproach(self:_hqOf(record))
			else Staff.orderApproach(order.parkingSpace, self:_hqOf(record))
		self:_walk(record, "WalkingToPickup", pickup, now)
		return true
	end
	local spot = self._companies:staffPeekRestock(record.companyId, skipSpots)
	if type(spot) == "table" then
		record.job = { kind = "Restock", spot = spot }
		self:_walk(record, "WalkingToBay", Staff.bayApproach(spot.bay), now)
		return true
	end
	return false
end

-- CM2-NET3: the Netter's next job: tired -> break; else the oldest uncarried un-netted order.
-- False when there is nothing to net (the Netter does not restock).
function StaffNpcService:_nextNetJob(record, now: number): boolean
	if Staff.isTired(record.energy) then
		self:_toBreak(record, now)
		return true
	end
	local skipOrders = self:_targets(record) -- CM2-STAFF2
	local order = self._companies:staffPeekOrder(record.companyId, "unnetted", skipOrders)
	if type(order) ~= "table" then
		return false
	end
	record.job = {
		kind = "Net",
		orderNumber = order.orderNumber,
		space = order.parkingSpace,
		sizeId = order.sizeId,
		speciesId = order.speciesId,
		netted = false,
		claimed = false,
		netSince = nil :: number?,
	}
	self:_walk(record, "WalkingToPickup", Staff.orderApproach(order.parkingSpace, self:_hqOf(record)), now)
	return true
end

-- A job ended: the carried tree goes, then break, the next job or the post.
function StaffNpcService:_afterJob(record, now: number)
	self:_call("dropTree", record.id)
	record.job = nil
	if Staff.isTired(record.energy) then
		self:_toBreak(record, now)
	elseif not self:_nextJob(record, now) then
		self:_toPost(record, now)
	end
end

local STEP = {}

function STEP.WalkingToPost(self, record, now: number)
	if Staff.isTired(record.energy) then
		self:_toBreak(record, now)
		return
	end
	if self:_legDone(record, now) then
		-- CM2-G9c: the Lot Manager goes inside to the desk (or works at its fallback post).
		if record.role == "LotManager" then
			if record.hq ~= nil then
				self:_walkDirect(record, "EnteringHQ", record.hq.desk, now)
			else
				self:_atComputer(
					record,
					self:_framed(record, Job.FallbackPost),
					self:_framed(record, Job.FallbackFacing),
					now
				)
			end
			return
		end
		local state = if stationOf(record.role) ~= nil then "OnDuty" else "Idle"
		local hq = self:_hqOf(record)
		self:_stand(record, state, postOf(record.role, hq), postFacing(record.role, hq), now)
	end
end

-- The Cashier leaves its post as soon as it is tired.
function STEP.OnDuty(self, record, now: number)
	if Staff.isTired(record.energy) then
		self:_toBreak(record, now)
	end
end

function STEP.Idle(self, record, now: number)
	self:_nextJob(record, now)
end

-- The claim happens at the pickup tree; a refused claim (taken, gone) ends the job.
function STEP.WalkingToPickup(self, record, now: number)
	if not self:_legDone(record, now) then
		return
	end
	local job = record.job
	-- CM2-NET3: a tired Netter claims nothing and goes to rest.
	if record.role == "Netter" and Staff.isTired(record.energy) then
		self:_afterJob(record, now)
		return
	end
	local ok = self._companies:staffClaimOrder(record.companyId, job.orderNumber, record.role)
	if ok then
		job.claimed = true
		self:_call("holdTree", record.id, job.sizeId, job.speciesId, job.netted)
		if job.netted and record.role ~= "Netter" then
			self:_walk(record, "CarryingToCar", NpcPath.door(job.space), now)
		elseif record.electric then -- CM2-NET4
			self:_walk(record, "CarryingToRack", inputRackApproach(self:_hqOf(record)), now)
		else
			self:_walk(record, "CarryingToMachine", nettingApproach(self:_hqOf(record)), now)
		end
	else
		self:_afterJob(record, now)
	end
end

-- CM2-NET1: the Lot Worker stands at the machine to net the claimed tree.
function STEP.CarryingToMachine(self, record, now: number)
	-- CM2-NET3: a tired Netter releases the tree before the machine (it waits on its spot again).
	if record.role == "Netter" and Staff.isTired(record.energy) then
		self._companies:staffReleaseOrder(record.companyId, record.job.orderNumber, "Netter")
		record.job.claimed = false
		self:_afterJob(record, now)
		return
	end
	if self:_legDone(record, now) then
		local hq = self:_hqOf(record)
		self:_stand(record, "Netting", nettingApproach(hq), nettingFramed(hq, GameConfig.Netting.Machine), now)
	end
end

-- Takes the machine (retried each step while busy), holds ManualPushSeconds, then nets. A refused
-- finish or the state timeout releases the order (it waits at its pickup spot again).
function STEP.Netting(self, record, now: number)
	local job = record.job
	local function giveUp()
		self._companies:staffReleaseOrder(record.companyId, job.orderNumber, record.role)
		job.claimed = false
		self:_afterJob(record, now)
	end
	if elapsed(now, record.enteredAt, Fsm.Netting.timeout :: number) then
		giveUp()
		return
	end
	if job.netSince == nil then
		if self._companies:staffNetBegin(record.companyId, job.orderNumber, record.role) then
			job.netSince = now
		end
		return
	end
	if not elapsed(now, job.netSince, GameConfig.Netting.ManualPushSeconds) then
		return
	end
	if self._companies:staffNetFinish(record.companyId, job.orderNumber, record.role) then
		job.netted = true
		self:_call("holdTree", record.id, job.sizeId, job.speciesId, true)
		if record.role == "Netter" then
			-- CM2-NET3: the Netter puts the netted tree back on its pickup spot.
			self:_walk(record, "CarryingToPickup", Staff.orderApproach(job.space, self:_hqOf(record)), now)
		else
			self:_walk(record, "CarryingToCar", NpcPath.door(job.space), now)
		end
	else
		giveUp()
	end
end

function STEP.CarryingToCar(self, record, now: number)
	if not self:_legDone(record, now) then
		return
	end
	local job = record.job
	self._companies:staffLoadOrder(record.companyId, job.orderNumber, record.role) -- CM2-STAFF2
	job.claimed = false
	self:_afterJob(record, now)
end

-- CM2-NET3: back at the pickup spot the Netter lets go; the tree reappears netted there.
function STEP.CarryingToPickup(self, record, now: number)
	if not self:_legDone(record, now) then
		return
	end
	self._companies:staffReleaseOrder(record.companyId, record.job.orderNumber, "Netter")
	record.job.claimed = false
	self:_afterJob(record, now)
end

-- CM2-NET4: at the input rack the tree is dropped; a full rack is retried each step until the
-- state times out, any other refusal releases the order at once (it waits at its pickup spot).
function STEP.CarryingToRack(self, record, now: number)
	if not self:_legDone(record, now) then
		return
	end
	local job = record.job
	local ok, code = self._companies:staffDropOrder(record.companyId, job.orderNumber, record.role)
	if ok then
		job.claimed = false
		self:_afterJob(record, now)
		return
	end
	if code == "BucketFull" and not elapsed(now, record.enteredAt, Fsm.CarryingToRack.timeout :: number) then
		return
	end
	self._companies:staffReleaseOrder(record.companyId, job.orderNumber, record.role)
	job.claimed = false
	self:_afterJob(record, now)
end

-- The tree from the bay is only a visual until it is placed (the bay count drops there).
function STEP.WalkingToBay(self, record, now: number)
	if not self:_legDone(record, now) then
		return
	end
	local spot = record.job.spot
	self:_call("holdTree", record.id, spot.sizeId, spot.speciesId)
	local approach = NpcPath.approach(spot, record.level, self:_hqOf(record)) or { x = spot.x, z = spot.z }
	self:_walk(record, "CarryingToSpot", approach, now)
end

function STEP.CarryingToSpot(self, record, now: number)
	if not self:_legDone(record, now) then
		return
	end
	self._companies:staffRestock(record.companyId, record.job.spot)
	self:_afterJob(record, now)
end

-- CM2-G9c: the straight leg from the door to the desk.
function STEP.EnteringHQ(self, record, now: number)
	if Staff.isTired(record.energy) then
		self:_leave(record, now)
		return
	end
	if self:_legDone(record, now) then
		self:_atComputer(record, record.hq.desk, record.hq.face, now)
	end
end

-- CM2-G9c: one order attempt every OrderIntervalSeconds through the company service.
function STEP.AtComputer(self, record, now: number)
	if Staff.isTired(record.energy) then
		self:_leave(record, now)
	elseif now >= record.nextOrderAt - EPSILON then
		local ok, code = self._companies:staffOrderTrees(record.companyId)
		record.lastOrderCode = if ok then "Ok" else tostring(code)
		record.nextOrderAt = now + Job.OrderIntervalSeconds
	end
end

-- CM2-G9c: out of the HQ, then the normal route to the break area.
function STEP.LeavingHQ(self, record, now: number)
	if self:_legDone(record, now) then
		self:_toBreak(record, now)
	end
end

function STEP.WalkingToBreak(self, record, now: number)
	if self:_legDone(record, now) then
		self:_stand(record, "Resting", Staff.restPoint(record.area, record.role), areaCentre(record.area), now)
	end
end

function STEP.Resting(self, record, now: number)
	if Staff.isRested(record.energy) or elapsed(now, record.enteredAt, Fsm.Resting.timeout :: number) then
		self:_toPost(record, now)
	end
end

-- Load staff walk post <-> rest point of candidate 1 until their seconds are over.
function STEP.LoadLoop(self, record, now: number)
	if elapsed(now, record.enteredAt, record.loadSeconds) then
		self:_remove(record)
		return
	end
	if self:_legDone(record, now) then
		record.loadLeg = if record.loadLeg == 1 then 2 else 1
		local target = if record.loadLeg == 1
			then postOf(record.role, self:_hqOf(record))
			else Staff.restPoint(record.area, record.role)
		self:_startRoute(record, target, now)
	end
end

function StaffNpcService:_step(record, now: number)
	local dt = math.clamp(now - record.lastTickAt, 0, 1)
	record.lastTickAt = now
	record.energy = Staff.stepEnergy(record.energy, dt, record.state == "Resting")
	-- A lost avatar is removed (a claimed order is released) and respawns next tick.
	if self:_position(record) == nil then
		self:_remove(record)
		return
	end
	local step = STEP[record.state]
	if step then
		step(self, record, now)
	end
	-- The Employees tab follows the record (runtime only, never saved).
	local status = UI_STATUS[record.state]
	if not record.loadTest and status ~= nil and self._records[record.id] == record then
		self._companies:noteStaff(record.companyId, record.role, status, math.floor(record.energy))
	end
end

-- A moved break area: staff walking to or resting at the old spot walk to the new seat.
function StaffNpcService:_followArea(record, area, now: number)
	record.area = area
	local key = breakKey(area)
	if key == record.breakKey then
		return
	end
	record.breakKey = key
	if record.state == "WalkingToBreak" or record.state == "Resting" then
		self:_toBreak(record, now)
	end
end

-- Records -------------------------------------------------------------------------------------

local function newRecord(id: string, plotId: string, role: string, area, at: Point, energy: number, now: number)
	return {
		id = id,
		companyId = nil :: string?,
		plotId = plotId,
		role = role,
		token = nil :: number?,
		loadTest = false,
		loadSeconds = Npc.LoadSeconds,
		loadLeg = 1,
		state = "",
		enteredAt = now,
		lastTickAt = now,
		energy = energy,
		level = 0,
		area = area,
		breakKey = breakKey(area),
		waypoints = {} :: { Point },
		waypointIndex = 1,
		issuedAt = now,
		legStartedAt = now,
		lastPos = nil :: Point?,
		goal = { x = at.x, z = at.z },
		snaps = 0,
		job = nil :: any,
		netterHired = false, -- CM2-NET3
		electric = false, -- CM2-NET4
		-- CM2-G9c
		hq = nil :: any,
		hqExit = nil :: Point?,
		nextOrderAt = 0,
		lastOrderCode = nil :: string?,
	}
end

-- Despawns the avatar; a claimed order is released and the live status cleared.
function StaffNpcService:_remove(record)
	self:_call("despawn", record.id)
	if self._records[record.id] == record then
		self._records[record.id] = nil
	end
	local job = record.job
	record.job = nil
	if
		not record.loadTest
		and type(job) == "table"
		and (job.kind == "Load" or job.kind == "Net") -- CM2-NET3
		and job.claimed
	then
		self._companies:staffReleaseOrder(record.companyId, job.orderNumber, record.role)
	end
	if not record.loadTest and record.companyId ~= nil then
		self._companies:noteStaff(record.companyId, record.role, nil, nil)
	end
end

function StaffNpcService:_countOnPlot(plotId: string): number
	local count = 0
	for _, record in pairs(self._records) do
		if record.plotId == plotId then
			count += 1
		end
	end
	return count
end

-- One hired role appears at its seat: tired -> Resting, else it walks to its post. A failed
-- spawn waits RespawnSeconds.
function StaffNpcService:_spawn(companyId: string, plotId: string, role: string, view, now: number)
	local id = companyId .. "|" .. role
	local retryAt = self._retryAt[id]
	if retryAt ~= nil and now < retryAt then
		return
	end
	local area = view.breakArea
	local at = Staff.restPoint(area, role)
	if not self:_call("spawnAvatar", plotId, id, role, at, areaCentre(area)) then
		self._retryAt[id] = now + Config.RespawnSeconds
		return
	end
	self._retryAt[id] = nil
	local saved = if type(view.energy) == "table" then view.energy[role] else nil
	local energy = if type(saved) == "number" then saved else Config.Energy.Max
	local record = newRecord(id, plotId, role, area, at, energy, now)
	record.companyId = companyId
	record.token = view.token
	record.level = if type(view.lotExpansion) == "number" then view.lotExpansion else 0
	record.netterHired = type(view.hired) == "table" and view.hired.Netter == true -- CM2-NET3
	record.electric = view.electric == true -- CM2-NET4
	self._records[id] = record
	if Staff.isTired(energy) then
		self:_stand(record, "Resting", at, areaCentre(area), now)
	else
		self:_toPost(record, now)
	end
end

function StaffNpcService:_saveEnergy()
	local byCompany: { [string]: { [string]: number } } = {}
	for _, record in pairs(self._records) do
		if not record.loadTest and record.companyId ~= nil then
			local energies = byCompany[record.companyId]
			if energies == nil then
				energies = {}
				byCompany[record.companyId] = energies
			end
			energies[record.role] = record.energy
		end
	end
	local ids = {}
	for companyId in pairs(byCompany) do
		table.insert(ids, companyId)
	end
	table.sort(ids)
	for _, companyId in ipairs(ids) do
		self._companies:setStaffEnergy(companyId, byCompany[companyId])
	end
end

function StaffNpcService:tick()
	if self._stopped then
		return
	end
	local now = self._now()
	-- 1. The live companies with a plot.
	local live = {}
	local views = {}
	for _, companyId in ipairs(self._companies:liveCompanyIds()) do
		local plotId = self._plotOf(companyId)
		if plotId ~= nil then
			local view = self._companies:getStaffView(companyId)
			if type(view) == "table" then
				table.insert(live, companyId)
				views[companyId] = { view = view, plotId = plotId }
			end
		end
	end
	-- 2. Records that lost their session, plot or hire go.
	for _, record in ipairs(self:_ordered()) do
		if not record.loadTest then
			local entry = views[record.companyId]
			if
				entry == nil
				or entry.view.token ~= record.token
				or entry.plotId ~= record.plotId
				or entry.view.hired[record.role] ~= true
			then
				self:_remove(record)
			else
				self:_followArea(record, entry.view.breakArea, now)
				record.level = if type(entry.view.lotExpansion) == "number" then entry.view.lotExpansion else 0
				record.netterHired = entry.view.hired.Netter == true -- CM2-NET3
				record.electric = entry.view.electric == true -- CM2-NET4
			end
		end
	end
	-- 3. Each hired working role without a record appears, within the budget.
	for _, companyId in ipairs(live) do
		local entry = views[companyId]
		for _, role in ipairs(Config.WorkingRoles) do
			local id = companyId .. "|" .. role
			if
				entry.view.hired[role] == true
				and self._records[id] == nil
				and self:count() < self._maxPerServer
				and self:_countOnPlot(entry.plotId) < Config.MaxPerPlot
			then
				self:_spawn(companyId, entry.plotId, role, entry.view, now)
			end
		end
	end
	-- 4. Every record steps.
	for _, record in ipairs(self:_ordered()) do
		if self._records[record.id] == record then
			self:_step(record, now)
		end
	end
	-- 5. Energy rides along with the next save.
	if self._energySavedAt == nil then
		self._energySavedAt = now
	elseif elapsed(now, self._energySavedAt :: number, Config.EnergySaveSeconds) then
		self._energySavedAt = now
		self:_saveEnergy()
	end
end

-- A live Cashier stands at the counter of checkout station `station` (default 1, CM2-G9d-b)
-- (CustomerNpcService serves that station's queue then).
function StaffNpcService:cashierReady(companyId: string, station: number?): boolean
	local role = Config.StationCashiers[station or 1]
	if role == nil then
		return false
	end
	local record = self._records[companyId .. "|" .. role]
	return record ~= nil and record.state == "OnDuty"
end

-- CM2-32/33b (H8): after an HQ move the station Cashiers on duty or on the way and the Lot Manager
-- on its way to or at the HQ computer walk to their posts in the new frame; other legs finish.
-- CM2-LAYOUTFREE-b: the Netter on duty or on the way too. Returns the number of records sent.
local REPOST_STATION = { OnDuty = true, WalkingToPost = true }
local REPOST_MANAGER = { WalkingToPost = true, EnteringHQ = true, AtComputer = true, LeavingHQ = true }

function StaffNpcService:repost(companyId: string): number
	local now = self._now()
	local count = 0
	for _, record in ipairs(self:_ordered()) do
		if not record.loadTest and record.companyId == companyId then
			local station = stationOf(record.role) ~= nil or record.role == "Netter"
			if
				(station and REPOST_STATION[record.state])
				or (record.role == "LotManager" and REPOST_MANAGER[record.state])
			then
				self:_toPost(record, now)
				count += 1
			end
		end
	end
	return count
end

-- CM2-LAYOUTFREE-b: true while a live staff record of the company carries a tree to the netting
-- machine or its rack or stands netting (Fixture.Move of the Netting answers NetBusy).
local NETTING_BUSY = { CarryingToMachine = true, Netting = true, CarryingToRack = true }

function StaffNpcService:nettingBusy(companyId: string): boolean
	for _, record in pairs(self._records) do
		if not record.loadTest and record.companyId == companyId and NETTING_BUSY[record.state] then
			return true
		end
	end
	return false
end

-- Hot Cider Round (CM2-46a): every live staff record of the company is fully rested at once.
-- Returns the number of records rested.
function StaffNpcService:restAll(companyId: string): number
	local count = 0
	for _, record in ipairs(self:_ordered()) do
		if not record.loadTest and record.companyId == companyId then
			record.energy = Config.Energy.Max
			count += 1
		end
	end
	return count
end

-- Removes every record on the plot (the plot is released).
function StaffNpcService:clearPlot(plotId: string)
	for _, record in ipairs(self:_ordered()) do
		if record.plotId == plotId then
			self:_remove(record)
		end
	end
end

-- Removes everything; later ticks do nothing.
function StaffNpcService:shutdown()
	self._stopped = true
	for _, record in ipairs(self:_ordered()) do
		self:_remove(record)
	end
end

function StaffNpcService:count(): number
	local count = 0
	for _ in pairs(self._records) do
		count += 1
	end
	return count
end

-- CM2-SHOPAPPEAL-a: the company's live staff records (load-test records excluded) that are tired.
function StaffNpcService:tiredCount(companyId: string): number
	local count = 0
	for _, record in pairs(self._records) do
		if not record.loadTest and record.companyId == companyId and Staff.isTired(record.energy) then
			count += 1
		end
	end
	return count
end

function StaffNpcService:snapshot()
	local staff = {}
	for _, record in ipairs(self:_ordered()) do
		local job = record.job
		table.insert(staff, {
			staffId = record.id,
			companyId = record.companyId,
			plotId = record.plotId,
			role = record.role,
			state = record.state,
			energy = math.floor(record.energy * 10 + 0.5) / 10,
			job = if type(job) == "table" then job.kind else nil,
			orderNumber = if type(job) == "table" then job.orderNumber else nil,
			snaps = record.snaps,
			lastOrder = record.lastOrderCode, -- CM2-G9c
		})
	end
	return { count = #staff, snaps = self._snaps, loadSnaps = self._loadSnaps, staff = staff }
end

-- Studio test instruments only (StudioTestService); never called by gameplay code.

-- Sets a live record's energy; false without a record.
function StaffNpcService:setEnergyForTest(companyId: string, role: string, energy: number): boolean
	local record = self._records[companyId .. "|" .. role]
	if record == nil or type(energy) ~= "number" or energy ~= energy then
		return false
	end
	record.energy = math.clamp(energy, 0, Config.Energy.Max)
	return true
end

-- Load-test staff: no company, no transaction. The i-th is a Cashier, Lot Worker or Netter in turn and
-- walks between its post and its seat at break-area candidate 1 for `seconds`. Only
-- MaxPerServer limits them. Returns the number spawned.
function StaffNpcService:spawnLoad(plotId: string, count: number, seconds: number?): number
	if self._stopped or type(count) ~= "number" or type(plotId) ~= "string" then
		return 0
	end
	local now = self._now()
	local wanted = math.max(0, math.min(math.floor(count), self._maxPerServer - self:count()))
	local spawned = 0
	for index = 1, wanted do
		self._seq += 1
		local id = "staffload:" .. self._seq
		local roles = Config.WorkingRoles
		local role = roles[((index - 1) % #roles) + 1]
		local area = loadArea()
		local at = Staff.restPoint(area, role)
		if self:_call("spawnAvatar", plotId, id, role, at, areaCentre(area)) then
			local record = newRecord(id, plotId, role, area, at, Config.Energy.Max, now)
			record.loadTest = true
			record.loadSeconds = if type(seconds) == "number" then seconds else Npc.LoadSeconds
			self._records[id] = record
			self:_enter(record, "LoadLoop", now)
			record.loadLeg = 1
			self:_startRoute(record, postOf(role), now)
			spawned += 1
		end
	end
	return spawned
end

-- Removes every remaining load record; returns the number removed.
function StaffNpcService:clearLoad(): number
	local removed = 0
	for _, record in ipairs(self:_ordered()) do
		if record.loadTest then
			self:_remove(record)
			removed += 1
		end
	end
	return removed
end

return StaffNpcService
