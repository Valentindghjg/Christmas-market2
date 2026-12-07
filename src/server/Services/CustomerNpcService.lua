--!strict
-- Walking customer NPCs (CM2-N1, docs/archive/plans/CM2-N1.md): the director. Every customer is a
-- visit record driven by a small state machine. It requires only GameConfig and NpcPath and
-- calls no game service itself: the company service (transactions), the plot lookup, the
-- world adapter (avatar, car, tree) and the clock are injected, so it runs headless.
--
-- Money and stock change only in the company service's npc* methods (server-trusted, inside
-- the company's critical section); no client input reaches this module. A visit that loses
-- its session (unload, reload, save switch) or its plot is hard-removed without any
-- transaction; its reservation and claim are swept or cleared on reload.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local HqFrame = require(Shared:WaitForChild("HqFrame")) -- CM2-32/33b
local NpcPath = require(Shared:WaitForChild("NpcPath"))

local Npc = GameConfig.Customers.Npc
local Bus = GameConfig.Traffic.Bus -- CM2-BUS

-- Float slack for timers driven by fractional tick clocks.
local EPSILON = 1e-6
local HISTORY_LIMIT = 20
local QUEUE_TAIL = 4

local CustomerNpcService = {}
CustomerNpcService.__index = CustomerNpcService

-- Every state has a positive timeout. onTimeout holds the success exit (Amendment 1, row 5),
-- except Queued and CheckingOut, whose timeout is the walk-out (CM2-N2); the other exits
-- (failed pick, failed settle, give-up, order gone, the served checkout) live in code.
CustomerNpcService.Fsm = {
	Arriving = { timeout = Npc.CarArriveSeconds, onTimeout = "WalkingIn" },
	WalkingIn = { timeout = Npc.LegTimeoutSeconds, onTimeout = "Browsing" },
	-- CM2-ONB3: the first customer of a new save waits at the lot until a tree is displayed.
	WaitingForStock = { timeout = GameConfig.Onboarding.FirstCustomerWaitSeconds, onTimeout = "Browsing" },
	-- CM2-BROWSE: the overall browse cap; the real exit is visit.browseExit.
	Browsing = { timeout = Npc.BrowseMaxSeconds, onTimeout = "WalkingToTree" },
	WalkingToTree = { timeout = Npc.LegTimeoutSeconds, onTimeout = "PickingUp" },
	PickingUp = { timeout = Npc.PickUpSeconds, onTimeout = "WalkingToQueue" },
	WalkingToQueue = { timeout = Npc.LegTimeoutSeconds, onTimeout = "Queued" },
	Queued = { timeout = Npc.QueuePatienceSeconds, onTimeout = "WalkingOut" },
	CheckingOut = { timeout = Npc.QueuePatienceSeconds, onTimeout = "WalkingOut" },
	WalkingToCar = { timeout = Npc.LegTimeoutSeconds, onTimeout = "WaitingAtCar" },
	WaitingAtCar = {
		timeout = GameConfig.Customers.PickupPatienceSeconds + Npc.WaitAtCarExtraSeconds,
		onTimeout = "Departing",
	},
	WalkingOut = { timeout = Npc.LegTimeoutSeconds, onTimeout = "Departing" },
	Departing = { timeout = Npc.DepartSeconds, onTimeout = "Done" },
	LoadLoop = { timeout = Npc.LoadSeconds, onTimeout = "Departing" },
	-- CM2-COCOA1 R4: a buyer walks to the machine's stand spot, then holds the cup CupSeconds.
	WalkingToCocoa = { timeout = Npc.LegTimeoutSeconds, onTimeout = "DrinkingCocoa" },
	DrinkingCocoa = { timeout = GameConfig.CocoaMachine.CupSeconds, onTimeout = "Browsing" },
	-- CM2-35c R4: a sightseer walks to one or two decor items, looks LookSeconds each, then leaves.
	WalkingToDecor = { timeout = Npc.LegTimeoutSeconds, onTimeout = "ViewingDecor" },
	ViewingDecor = { timeout = GameConfig.DecorAppeal.LookSeconds, onTimeout = "WalkingOut" },
	-- CM2-BUS: a bus passenger walks from the stop to the lot gate, back to the stop, waits for the
	-- bus (timeout: stranded, it leaves) and boards it.
	WalkingFromStop = { timeout = Bus.WalkLegSeconds, onTimeout = "WalkingIn" },
	WalkingToStop = { timeout = Bus.WalkLegSeconds, onTimeout = "WaitingForBus" },
	WaitingForBus = { timeout = Bus.WaitSeconds, onTimeout = "Departing" },
	Boarding = { timeout = Bus.BoardSeconds, onTimeout = "Departing" },
	-- CM2-VIP: an unpaid VIP guest waits at the lot entrance for the player's payment.
	VipWaiting = { timeout = GameConfig.VipGuest.WaitSeconds, onTimeout = "WalkingOut" },
}
local Fsm = CustomerNpcService.Fsm

-- One route leg each; reaching its end and the leg timeout (with a snap) share the exit.
local LEG_STATES = {
	WalkingIn = true,
	WalkingToTree = true,
	WalkingToQueue = true,
	WalkingToCar = true,
	WalkingOut = true,
	WalkingToCocoa = true, -- CM2-COCOA1
	WalkingToDecor = true, -- CM2-35c
	-- CM2-BUS
	WalkingFromStop = true,
	WalkingToStop = true,
	Boarding = true,
}

-- CM2-BUS: the passenger states the MaxVisitSeconds check skips.
local PASSENGER_STATES = {
	WalkingFromStop = true,
	WalkingToStop = true,
	WaitingForBus = true,
	Boarding = true,
}
-- CM2-BUS: lot-frame points of the gate a passenger walks through (inside, and on the sidewalk side).
local GATE_OUT = { x = 0, z = 34 }
local GATE_WALK = { x = 0, z = 57 }

-- giveUpForTest works from WalkingIn up to CheckingOut.
local GIVE_UP_STATES = {
	WalkingIn = true,
	WaitingForStock = true,
	Browsing = true,
	WalkingToTree = true,
	PickingUp = true,
	WalkingToQueue = true,
	Queued = true,
	CheckingOut = true,
	-- CM2-COCOA1
	WalkingToCocoa = true,
	DrinkingCocoa = true,
	-- CM2-35c
	WalkingToDecor = true,
	ViewingDecor = true,
	VipWaiting = true, -- CM2-VIP
}

type Point = NpcPath.Point

-- CM2-BROWSE: a displayed tree a customer may look at, and one stop of its browse route.
export type BrowseTree = { placementId: string, x: number, z: number, sizeId: string? }
export type BrowseStop = { placementId: string, spot: Point, tree: Point }

local function validPoint(value: any): Point?
	if type(value) == "table" and type(value.x) == "number" and type(value.z) == "number" then
		return { x = value.x, z = value.z }
	end
	return nil
end

local function elapsed(now: number, since: number, seconds: number): boolean
	return now - since >= seconds - EPSILON
end

-- deps = {companies, plotOf(companyId) -> plotId?, world, now() -> seconds, staff?,
-- arrivalRate?(companyId) -> number}; staff (CM2-25/26, StaffNpcService) answers
-- cashierReady(companyId, station?) (CM2-G9d-b: per checkout station); arrivalRate (CM2-G12a) is the
-- save's day/night arrival rate.
-- options = {maxPerServer?, maxPerPlot?, maxVisitSeconds?}
function CustomerNpcService.new(deps, options)
	local self = setmetatable({}, CustomerNpcService)
	local opts = if type(options) == "table" then options else {}
	self._companies = deps.companies
	self._staff = deps.staff
	self._plotOf = deps.plotOf
	self._worldAdapter = deps.world
	self._now = deps.now
	self._arrivalRate = deps.arrivalRate
	self._eventVip = deps.eventVip -- CM2-EVENTVIP, optional: true while VIP Night runs
	-- Arrival credit per company (CM2-G12a): each pass adds the arrival rate; an arrival needs 1.
	self._arrivalCredit = {}
	self._arrivalExtra = {} :: { [string]: number } -- CM2-COCOA1 R6: the boost's extra credit
	self._sightseerCredit = {} :: { [string]: number } -- CM2-35c R3: the sightseer credit
	-- Held arrivals (CM2-PARK): companyId -> the time the next car started waiting for a space.
	self._held = {} :: { [string]: number }
	self._maxPerServer = if type(opts.maxPerServer) == "number" then opts.maxPerServer else Npc.MaxPerServer
	self._maxPerPlot = if type(opts.maxPerPlot) == "number" then opts.maxPerPlot else Npc.MaxPerPlot
	self._maxVisitSeconds = if type(opts.maxVisitSeconds) == "number" then opts.maxVisitSeconds else Npc.MaxVisitSeconds
	self._visits = {}
	self._queues = {}
	self._seq = 0
	self._stopped = false
	self._warned = {}
	self._loadSnaps = 0
	self._customerSnaps = 0
	self._snapLog = {}
	self._decisionLog = {}
	self._arrivalOverrides = {}
	-- CM2-BUS: the bus runs; due arrivals waiting for it per company; the due-arrival counter.
	self._bus = false
	self._busPending = {} :: { [string]: { count: number, since: number } }
	self._busTurn = 0
	self._busStats = { alighted = 0, boarded = 0, stranded = 0, returned = 0 }
	return self
end

-- Every world call goes through here: an error warns once per method and counts as nil.
function CustomerNpcService:_call(method: string, ...): any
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
			warn(string.format("[ChristmasMarket2] NpcWorldFailed %s: %s", method, tostring(result)))
		end
		return nil
	end
	return result
end

function CustomerNpcService:_position(visit): Point?
	return validPoint(self:_call("position", visit.id))
end

-- Live visits in spawn order.
function CustomerNpcService:_ordered()
	local list = {}
	for _, visit in pairs(self._visits) do
		table.insert(list, visit)
	end
	table.sort(list, function(a, b)
		return a.seq < b.seq
	end)
	return list
end

-- Queue -------------------------------------------------------------------------------------

-- CM2-G9d-b: one queue per checkout station, keyed plotId .. "#" .. station.
local function queueKey(plotId: string, station: number): string
	return plotId .. "#" .. station
end

-- CM2-G9d-b (D6): the open station with the fewest queued visits, a tie to the lowest index;
-- load-test visits always use station 1.
function CustomerNpcService:_pickStation(visit): number
	if visit.loadTest then
		return 1
	end
	local best, bestCount = 1, math.huge
	for _, station in ipairs(self._companies:npcOpenStations(visit.companyId)) do
		local queue = self._queues[queueKey(visit.plotId, station)]
		local count = if queue then #queue else 0
		if count < bestCount or (count == bestCount and station < best) then
			best, bestCount = station, count
		end
	end
	return best
end

function CustomerNpcService:_joinQueue(visit)
	if visit.station == nil then
		visit.station = self:_pickStation(visit)
	end
	local key = queueKey(visit.plotId, visit.station)
	local queue = self._queues[key]
	if queue == nil then
		queue = {}
		self._queues[key] = queue
	end
	if table.find(queue, visit.id) == nil then
		table.insert(queue, visit.id)
	end
end

function CustomerNpcService:_leaveQueue(visit)
	local key = queueKey(visit.plotId, visit.station or 1)
	local queue = self._queues[key]
	if queue == nil then
		return
	end
	local index = table.find(queue, visit.id)
	if index ~= nil then
		table.remove(queue, index)
	end
	if #queue == 0 then
		self._queues[key] = nil
	end
end

function CustomerNpcService:_queueIndex(visit): number
	local queue = self._queues[queueKey(visit.plotId, visit.station or 1)]
	return if queue then table.find(queue, visit.id) or 1 else 1
end

-- Movement ----------------------------------------------------------------------------------

-- CM2-G9d-b Amendment 1 (A3): the built checkout stations the visit's routes avoid (1 for load tests).
function CustomerNpcService:_builtStations(visit): number
	if visit.loadTest then
		return 1
	end
	return self._companies:npcCheckoutStations(visit.companyId)
end

-- CM2-32/33b: the HQ frame the visit's routes and checkout points use (nil for load tests = default).
function CustomerNpcService:_hqOf(visit): HqFrame.Placement?
	if visit.loadTest then
		return nil
	end
	return self._companies:npcHqPlacement(visit.companyId)
end

-- CM2-32/33b (H6): true while a visit of the plot walks to, waits in or stands at a checkout queue.
function CustomerNpcService:checkoutBusy(plotId: string): boolean
	for _, visit in pairs(self._visits) do
		if
			visit.plotId == plotId
			and (visit.state == "WalkingToQueue" or visit.state == "Queued" or visit.state == "CheckingOut")
		then
			return true
		end
	end
	return false
end

-- Routes from the avatar's position (or its last goal) to `to` and issues the first MoveTo.
function CustomerNpcService:_startRoute(visit, to: Point, now: number)
	local from = self:_position(visit) or visit.goal
	visit.waypoints = NpcPath.route(from, to, visit.level, self:_builtStations(visit), self:_hqOf(visit))
	visit.waypointIndex = 1
	visit.legStartedAt = now
	visit.lastPos = nil
	visit.goal = visit.waypoints[#visit.waypoints] or to
	local first = visit.waypoints[1]
	if first ~= nil then
		self:_call("moveTo", visit.id, first)
	end
	visit.issuedAt = now
end

-- Stays at the current point: the leg is done at once.
function CustomerNpcService:_stay(visit, now: number)
	visit.waypoints = {}
	visit.waypointIndex = 1
	visit.legStartedAt = now
	visit.issuedAt = now
	visit.lastPos = nil
end

-- CM2-BUS: follows the given waypoints as they are (no router) and issues the first MoveTo.
function CustomerNpcService:_startWaypoints(visit, points: { Point }, now: number)
	visit.waypoints = points
	visit.waypointIndex = 1
	visit.legStartedAt = now
	visit.lastPos = nil
	visit.goal = points[#points] or visit.goal
	local first = points[1]
	if first ~= nil then
		self:_call("moveTo", visit.id, first)
	end
	visit.issuedAt = now
end

-- Advances the waypoint and re-issues MoveTo after ReissueSeconds; returns true once the
-- route is done. The last waypoint counts as reached within ArriveRadius; an intermediate
-- corner within CornerRadius, or within ArriveRadius once the avatar has stopped (moved
-- < STOPPED_STUDS since the previous call), so routes do not cut the obstacle corners.
local STOPPED_STUDS = 0.05

function CustomerNpcService:_advance(visit, now: number): boolean
	local target = visit.waypoints[visit.waypointIndex]
	if target == nil then
		return true
	end
	local position = self:_position(visit)
	local radius = Npc.ArriveRadius
	if visit.waypointIndex < #visit.waypoints then
		local stopped = position ~= nil
			and visit.lastPos ~= nil
			and NpcPath.distance(position, visit.lastPos) < STOPPED_STUDS
		radius = if stopped then Npc.ArriveRadius else Npc.CornerRadius
	end
	local done = false
	if position ~= nil and NpcPath.distance(position, target) <= radius then
		visit.waypointIndex += 1
		local nextPoint = visit.waypoints[visit.waypointIndex]
		if nextPoint == nil then
			done = true
		else
			self:_call("moveTo", visit.id, nextPoint)
			visit.issuedAt = now
		end
	elseif elapsed(now, visit.issuedAt, Npc.ReissueSeconds) then
		self:_call("moveTo", visit.id, target)
		visit.issuedAt = now
	end
	visit.lastPos = position
	return done
end

-- A stuck leg ends at its last point. The snap log keeps the last SNAP_LOG_LIMIT snaps.
local SNAP_LOG_LIMIT = 20

function CustomerNpcService:_snap(visit)
	local position = self:_position(visit)
	table.insert(self._snapLog, {
		visitId = visit.id,
		state = visit.state,
		x = if position then position.x else nil,
		z = if position then position.z else nil,
		goalX = visit.goal.x,
		goalZ = visit.goal.z,
	})
	while #self._snapLog > SNAP_LOG_LIMIT do
		table.remove(self._snapLog, 1)
	end
	self:_call("snapTo", visit.id, visit.goal)
	visit.snaps += 1
	if visit.loadTest then
		self._loadSnaps += 1
	else
		self._customerSnaps += 1
	end
	visit.waypointIndex = #visit.waypoints + 1
end

-- Transactions ------------------------------------------------------------------------------

-- Puts the tree down, releases an unsold reservation once and leaves the queue.
function CustomerNpcService:_releaseIfHeld(visit)
	local wasCarrying = visit.carrying
	visit.carrying = false
	self:_call("dropTree", visit.id)
	local notified = false
	if visit.reserved and not visit.sold and visit.placementId ~= nil then
		visit.reserved = false
		notified = self._companies:npcCancel(visit.companyId, visit.id, visit.placementId, visit.walkedOut)
	end
	if wasCarrying and not notified then
		-- The hidden tree shows again even when no cancel re-synced the displayed trees.
		self._companies:refreshPlacements(visit.companyId)
	end
	self:_leaveQueue(visit)
end

-- No transaction: avatar, car and queue place go, the runtime claim is dropped. A
-- reservation stays until npcSweep or the reload clear. Load visits: despawn and delete.
function CustomerNpcService:_hardRemove(visit)
	if visit.state == "CheckingOut" then
		self:_call("showCheckout", visit.plotId, nil, visit.station)
	end
	self:_call("despawn", visit.id)
	if not visit.loadTest then
		self:_call("destroyCar", visit.plotId, visit.id)
		self:_leaveQueue(visit)
		self._companies:npcDepart(visit.companyId, visit.id)
	end
	if self._visits[visit.id] == visit then
		self._visits[visit.id] = nil
	end
end

function CustomerNpcService:_finish(visit)
	self:_leaveQueue(visit)
	if not visit.loadTest then
		self._companies:npcDepart(visit.companyId, visit.id)
	end
	if self._visits[visit.id] == visit then
		self._visits[visit.id] = nil
	end
end

-- Decision log (CM2-SALE1): the last DECISION_LOG_LIMIT picks, a Studio test instrument.
local DECISION_LOG_LIMIT = 20

function CustomerNpcService:_logDecision(visit)
	table.insert(self._decisionLog, {
		visitId = visit.id,
		companyId = visit.companyId,
		customerNumber = visit.customerNumber,
		decision = visit.decision,
		placementId = visit.placementId,
		salePrice = visit.salePrice,
	})
	while #self._decisionLog > DECISION_LOG_LIMIT do
		table.remove(self._decisionLog, 1)
	end
end

-- The customer's one decision (CM2-BROWSE: made when browsing starts); enters no state.
-- Returns true when a tree is reserved for this visit.
function CustomerNpcService:_decide(visit): boolean
	local ok, result = self._companies:npcDecide(
		visit.companyId,
		visit.id,
		visit.customerNumber :: number,
		visit.roll,
		visit.vip == "Paid" -- CM2-VIP: a paid VIP's pick is guaranteed
	)
	if ok and type(result) == "table" then
		visit.placementId = result.placementId
		visit.sizeId = result.sizeId
		visit.speciesId = result.speciesId
		visit.salePrice = result.salePrice
		visit.treeX = result.x
		visit.treeZ = result.z
		visit.reserved = true
		visit.decision = "Reserved"
		visit.pickSpot = nil
		self:_logDecision(visit)
		return true
	end
	visit.decision = tostring(result)
	self:_logDecision(visit)
	return false
end

-- Browse route (CM2-BROWSE) -------------------------------------------------------------------

local function lowerId(a: string, b: string): boolean
	return a < b
end

-- CM2-TUT5: how many trees a customer browses (pure). While the save is on the tutorial's
-- "Checkout" step the tutorial customer stops GameConfig.Tutorial.CustomerBrowseStops times.
function CustomerNpcService.browseStopCount(seq: number, tutorial: boolean): number
	if tutorial then
		return GameConfig.Tutorial.CustomerBrowseStops
	end
	return Npc.BrowseStopsMin + (seq % (Npc.BrowseStopsMax - Npc.BrowseStopsMin + 1))
end

-- The stops of a browse (pure): up to `count` trees with a browse spot, greedily nearest from
-- `start`; a chosen tree (when in `trees`) is the last stop and the others are picked by the
-- least detour toward it. Ties go to the lower placementId; no tree twice.
function CustomerNpcService.browseRoute(
	start: Point,
	trees: { BrowseTree },
	chosenId: string?,
	count: number,
	level: number,
	hq: HqFrame.Placement?
): { BrowseStop }
	local wanted = if count < 1 then 1 else count
	local candidates: { BrowseStop } = {}
	local chosen: BrowseStop? = nil
	for _, tree in ipairs(trees) do
		local treePoint = { x = tree.x, z = tree.z }
		if chosenId ~= nil and tree.placementId == chosenId then
			if chosen == nil then
				local spot = NpcPath.browseSpot(tree, level, hq) or NpcPath.approach(tree, level, hq) or treePoint
				chosen = { placementId = tree.placementId, spot = spot, tree = treePoint }
			end
		else
			local spot = NpcPath.browseSpot(tree, level, hq)
			if spot ~= nil then
				table.insert(candidates, { placementId = tree.placementId, spot = spot, tree = treePoint })
			end
		end
	end
	local stops: { BrowseStop } = {}
	local taken: { [string]: boolean } = {}
	local others = if chosen ~= nil then wanted - 1 else wanted
	local prev = start
	for _ = 1, math.min(others, #candidates) do
		local best: BrowseStop? = nil
		local bestCost = math.huge
		for _, candidate in ipairs(candidates) do
			if not taken[candidate.placementId] then
				local cost = NpcPath.distance(prev, candidate.spot)
				if chosen ~= nil then
					cost += NpcPath.distance(candidate.spot, chosen.spot)
				end
				if
					best == nil
					or cost < bestCost
					or (cost == bestCost and lowerId(candidate.placementId, best.placementId))
				then
					best = candidate
					bestCost = cost
				end
			end
		end
		if best == nil then
			break
		end
		taken[best.placementId] = true
		table.insert(stops, best)
		prev = best.spot
	end
	if chosen ~= nil then
		table.insert(stops, chosen)
	end
	return stops
end

function CustomerNpcService:_settle(visit, carrierUserId: number?): (boolean, any)
	-- Queue time counts toward the customer's review (CM2-G15).
	local now = self._now()
	local queueSeconds = math.max(0, math.floor(now - (visit.queuedAt or now)))
	local ok, result = self._companies:npcSettle(visit.companyId, visit.id, visit.placementId :: string, function(sale)
		if sale.order then
			self:_call("adoptCar", visit.plotId, visit.id, sale.order.orderNumber)
			visit.orderNumber = sale.order.orderNumber
		end
	end, queueSeconds, visit.vip == "Paid", carrierUserId)
	if ok then
		visit.sold = true
		if visit.passenger ~= nil then
			-- CM2-BUS: the passenger carries its tree back to the stop.
			self:_leaveQueue(visit)
			self:_enter(visit, "WalkingToStop")
		elseif visit.orderNumber ~= nil then
			self:_enter(visit, "WalkingToCar")
		else
			self:_enter(visit, "WalkingOut")
		end
	else
		-- npcSettle already counted the abandonment; no npcCancel (Amendment 1, row 9).
		visit.reserved = false
		self:_enter(visit, "WalkingOut")
	end
	return ok, result
end

-- Serves the customer at the counter once (CM2-N2): `settling` blocks re-entry while
-- npcSettle runs; a raised error warns and returns InternalError.
function CustomerNpcService:_serve(visit, carrierUserId: number?): (boolean, any)
	visit.settling = true
	local called, ok, result = pcall(self._settle, self, visit, carrierUserId)
	visit.settling = false
	if not called then
		warn(string.format("[ChristmasMarket2] NpcCheckoutFailed %s: %s", visit.id, tostring(ok)))
		return false, "InternalError"
	end
	return ok, result
end

-- Queue patience runs from entering Queued and covers Queued and CheckingOut (CM2-N2).
function CustomerNpcService:_patienceOut(visit, now: number): boolean
	return elapsed(now, visit.queuedAt or visit.enteredAt, visit.queuePatience or Npc.QueuePatienceSeconds)
end

-- The customer's patience ran out: it walks out and counts as walked out (CM2-N2).
function CustomerNpcService:_walkOut(visit)
	visit.walkedOut = true
	self:_enter(visit, "WalkingOut")
end

-- The customer visit at checkout station `station`'s counter of this plot (state CheckingOut), or nil.
function CustomerNpcService:_atCounter(plotId: string, station: number)
	for _, visit in ipairs(self:_ordered()) do
		if
			not visit.loadTest
			and visit.plotId == plotId
			and visit.state == "CheckingOut"
			and (visit.station or 1) == station
		then
			return visit
		end
	end
	return nil
end

-- States ------------------------------------------------------------------------------------

local function loadTarget(visit, leg: number): Point
	if leg == 1 then
		return NpcPath.aisle(visit.space)
	elseif leg == 2 then
		return NpcPath.queueSlot(QUEUE_TAIL)
	end
	return NpcPath.door(visit.space)
end

local ENTRY = {}

function ENTRY.Arriving(self, visit, _now: number)
	self:_call("spawnCar", visit.plotId, visit.id, visit.space, visit.seq, visit.vip ~= nil or visit.eventVip)
end

function ENTRY.WalkingIn(self, visit, now: number)
	if visit.passenger ~= nil then -- CM2-BUS: the avatar walked in from the bus stop
		self:_startRoute(visit, NpcPath.aisle(visit.space), now)
		return
	end
	local door = NpcPath.door(visit.space)
	visit.goal = door
	if not self:_call("spawnAvatar", visit.plotId, visit.id, visit.seq, door, visit.vip ~= nil or visit.eventVip) then
		self:_enter(visit, "Departing")
		return
	end
	self:_startRoute(visit, NpcPath.aisle(visit.space), now)
end

-- CM2-BUS: the passenger gets off at the bus door and walks via the sidewalk through the gate.
function ENTRY.WalkingFromStop(self, visit, now: number)
	visit.goal = visit.stopDoor
	if not self:_call("spawnAvatar", visit.plotId, visit.id, visit.seq, visit.stopDoor) then
		self:_enter(visit, "Departing")
		return
	end
	self:_call("setPassenger", visit.id)
	self:_startWaypoints(visit, { visit.stopWalk, GATE_WALK, GATE_OUT }, now)
end

-- CM2-BUS: back through the gate to the sidewalk point of the stop.
function ENTRY.WalkingToStop(self, visit, now: number)
	local from = self:_position(visit) or visit.goal
	local points =
		table.clone(NpcPath.route(from, GATE_OUT, visit.level, self:_builtStations(visit), self:_hqOf(visit)))
	table.insert(points, GATE_WALK)
	table.insert(points, visit.stopWalk)
	self:_startWaypoints(visit, points, now)
end

function ENTRY.WaitingForBus(self, visit, now: number)
	self:_stay(visit, now)
end

function ENTRY.Boarding(self, visit, now: number)
	self:_startWaypoints(visit, { visit.stopDoor }, now)
end

-- CM2-BROWSE: one decision when browsing starts (same call, same roll), then a route of 2-4
-- displayed trees; the exit (WalkingToTree on a pick, else WalkingOut) waits for the last look.
function ENTRY.Browsing(self, visit, now: number)
	if visit.sightseer then -- CM2-35c R4: a sightseer never decides
		self:_decorStart(visit)
		return
	end
	if visit.vip == "Offer" then -- CM2-VIP: the unpaid VIP waits for the player's payment
		self:_enter(visit, "VipWaiting")
		return
	end
	if not visit.waited and not visit.loadTest and self:_holds(visit.companyId) then
		self:_enter(visit, "WaitingForStock")
		return
	end
	-- CM2-COCOA1 R4: one roll per visit, before the decision.
	if not visit.loadTest and not visit.cocoaRolled then
		visit.cocoaRolled = true
		if self:_cocoaDetour(visit) then
			self:_enter(visit, "WalkingToCocoa")
			return
		end
	end
	local picked = self:_decide(visit)
	visit.browseExit = if picked then "WalkingToTree" else "WalkingOut"
	if picked or visit.decision == "NoEligibleStock" then
		local trees = self._companies:npcBrowseTrees(visit.companyId, visit.id)
		if type(trees) ~= "table" then
			trees = {}
		end
		local tutorial = self._companies.tutorialAttribute ~= nil
			and self._companies:tutorialAttribute(visit.companyId) == "Checkout"
		local count = CustomerNpcService.browseStopCount(visit.seq, tutorial)
		visit.browseStops = CustomerNpcService.browseRoute(
			self:_position(visit) or visit.goal,
			trees,
			if picked then visit.placementId else nil,
			count,
			visit.level,
			self:_hqOf(visit)
		)
	else
		visit.browseStops = {}
	end
	if picked then
		for _, stop in ipairs(visit.browseStops) do
			if stop.placementId == visit.placementId then
				visit.pickSpot = stop.spot
			end
		end
	end
	visit.browseIndex = 1
	visit.browseLooks = {}
	if #visit.browseStops == 0 then
		self:_enter(visit, visit.browseExit)
		return
	end
	visit.browsePhase = "walk"
	self:_startRoute(visit, visit.browseStops[1].spot, now)
end

-- CM2-COCOA1 R4: false for old fakes without npcCocoaRoll, a bad plot facing or a failed roll.
function CustomerNpcService:_cocoaDetour(visit): boolean
	local companies = self._companies
	if type(companies.npcCocoaRoll) ~= "function" then
		return false
	end
	local facing = self:_call("plotFacing", visit.plotId)
	if type(facing) ~= "number" then
		return false
	end
	local ok, spots = companies:npcCocoaRoll(visit.companyId, visit.id, facing)
	if not ok or type(spots) ~= "table" then
		return false
	end
	local stand, face = validPoint(spots.stand), validPoint(spots.face)
	if stand == nil or face == nil then
		return false
	end
	visit.cocoaStand = stand
	visit.cocoaFace = face
	return true
end

function ENTRY.WalkingToCocoa(self, visit, now: number)
	visit.cocoaStartedAt = now
	self:_startRoute(visit, visit.cocoaStand, now)
end

-- CM2-COCOA1 R5: the cup is paid at the machine; without the machine the customer browses on.
function ENTRY.DrinkingCocoa(self, visit, now: number)
	local ok = self._companies:npcCocoaBuy(visit.companyId, visit.id)
	if ok then
		visit.cocoaPaid = true
		self:_call("face", visit.id, visit.cocoaFace)
		self:_call("holdCup", visit.id)
	else
		visit.cocoaSeconds = now - (visit.cocoaStartedAt or now)
		self:_enter(visit, "Browsing")
	end
end

-- CM2-35c R4: the sightseer's stops at the current placements; none -> it walks out at once.
function CustomerNpcService:_decorStart(visit)
	local companies = self._companies
	local stops = {}
	local facing = self:_call("plotFacing", visit.plotId)
	if type(companies.npcDecorStops) == "function" and type(facing) == "number" then
		local ok, result = companies:npcDecorStops(visit.companyId, visit.id, facing, visit.seq)
		if ok and type(result) == "table" then
			for _, stop in ipairs(result) do
				local stand = if type(stop) == "table" then validPoint(stop.stand) else nil
				local face = if type(stop) == "table" then validPoint(stop.face) else nil
				if type(stop) == "table" and type(stop.placementId) == "string" and stand ~= nil and face ~= nil then
					table.insert(stops, { placementId = stop.placementId, stand = stand, face = face })
				end
			end
		end
	end
	visit.decorStops = stops
	visit.decorIndex = 1
	if #stops == 0 then
		self:_enter(visit, "WalkingOut")
		return
	end
	self:_enter(visit, "WalkingToDecor")
end

-- CM2-35c: the next stop, or out after the last one.
function CustomerNpcService:_nextDecor(visit)
	visit.decorIndex += 1
	if visit.decorStops[visit.decorIndex] ~= nil then
		self:_enter(visit, "WalkingToDecor")
	else
		self:_enter(visit, "WalkingOut")
	end
end

function ENTRY.WalkingToDecor(self, visit, now: number)
	local stop = visit.decorStops[visit.decorIndex]
	self:_startRoute(visit, stop.stand, now)
end

-- CM2-35c R5: the look counts (and may tip) at the item; a gone or refused item skips on at once.
function ENTRY.ViewingDecor(self, visit, _now: number)
	local stop = visit.decorStops[visit.decorIndex]
	self:_call("face", visit.id, stop.face)
	local ok, result = self._companies:npcDecorLook(visit.companyId, visit.id, stop.placementId)
	if ok then
		visit.decorLooks += 1
		if type(result) == "table" and type(result.tip) == "number" then
			visit.decorTip += result.tip
		end
	else
		self:_nextDecor(visit)
	end
end

function ENTRY.WalkingToTree(self, visit, now: number)
	local spot = visit.pickSpot
		or NpcPath.approach({ x = visit.treeX, z = visit.treeZ, sizeId = visit.sizeId }, visit.level, self:_hqOf(visit))
	if spot ~= nil then
		self:_startRoute(visit, spot, now)
	else
		self:_stay(visit, now)
	end
end

function ENTRY.PickingUp(self, visit, _now: number)
	visit.carrying = true
	self:_call("holdTree", visit.id, visit.sizeId, visit.speciesId)
	self._companies:refreshPlacements(visit.companyId)
end

function ENTRY.WalkingToQueue(self, visit, now: number)
	self:_joinQueue(visit)
	local index = self:_queueIndex(visit)
	visit.queueSlot = index
	self:_startRoute(visit, NpcPath.queueSlot(index, visit.station, self:_hqOf(visit)), now)
end

function ENTRY.Queued(_self, visit, now: number)
	visit.queuedAt = now
end

-- The customer stands upright facing the staff side; the counter prompt shows its tree.
function ENTRY.CheckingOut(self, visit, _now: number)
	self:_call("face", visit.id, NpcPath.staffPoint(visit.station, self:_hqOf(visit)))
	self:_call("showCheckout", visit.plotId, {
		placementId = visit.placementId,
		speciesId = visit.speciesId,
		sizeId = visit.sizeId,
		price = visit.salePrice,
	}, visit.station)
end

function ENTRY.WalkingToCar(self, visit, now: number)
	self:_leaveQueue(visit)
	visit.carrying = false
	self:_call("dropTree", visit.id)
	self:_call("say", visit.id)
	self:_startRoute(visit, NpcPath.door(visit.space), now)
end

function ENTRY.WalkingOut(self, visit, now: number)
	self:_releaseIfHeld(visit)
	-- CM2-BUS: a passenger walks to the gate (its leg exit is WalkingToStop).
	self:_startRoute(visit, if visit.passenger ~= nil then GATE_OUT else NpcPath.door(visit.space), now)
end

function ENTRY.Departing(self, visit, _now: number)
	self:_leaveQueue(visit)
	if visit.passenger ~= nil then
		-- CM2-BUS: the passenger rides away with its tree; there is no car to dismiss.
		visit.carrying = false
		self:_call("dropTree", visit.id)
		self:_call("despawn", visit.id)
		return
	end
	self:_call("despawn", visit.id)
	if not visit.loadTest and visit.orderNumber == nil then
		self:_call("dismissCar", visit.plotId, visit.id)
	end
end

function ENTRY.LoadLoop(self, visit, now: number)
	local door = NpcPath.door(visit.space)
	visit.goal = door
	if not self:_call("spawnAvatar", visit.plotId, visit.id, visit.seq, door) then
		self:_enter(visit, "Departing")
		return
	end
	visit.loadLeg = 1
	self:_startRoute(visit, loadTarget(visit, 1), now)
end

function CustomerNpcService:_enter(visit, state: string)
	if visit.state == "CheckingOut" and state ~= "CheckingOut" then
		self:_call("showCheckout", visit.plotId, nil, visit.station)
	end
	if visit.state == "VipWaiting" and state ~= "VipWaiting" then -- CM2-VIP
		self:_call("showVipPrompt", visit.plotId, visit.id, false)
	end
	-- CM2-COCOA1 Amendment 1: one cup drop on every exit from DrinkingCocoa.
	if visit.state == "DrinkingCocoa" and state ~= "DrinkingCocoa" then
		self:_call("dropCup", visit.id)
	end
	if state == "Done" then
		self:_finish(visit)
		return
	end
	local now = self._now()
	visit.state = state
	visit.enteredAt = now
	table.insert(visit.history, state)
	while #visit.history > HISTORY_LIMIT do
		table.remove(visit.history, 1)
	end
	local entry = ENTRY[state]
	if entry then
		entry(self, visit, now)
	end
end

-- CM2-VIP: the waiting VIP shows the payment prompt and badge.
function ENTRY.VipWaiting(self, visit, _now: number)
	self:_call("showVipPrompt", visit.plotId, visit.id, true)
end

-- CM2-ONB3: the avatar stands where WalkingIn ended until the hold ends or times out.
function ENTRY.WaitingForStock(_self, visit, _now: number)
	visit.waited = true
end

-- CM2-ONB3: true while the company holds its first customer; fakes without the method never hold.
function CustomerNpcService:_holds(companyId: string): boolean
	local fn = self._companies.npcHoldsForStock
	return type(fn) == "function" and fn(self._companies, companyId) == true
end

local STEP = {}

local function timedOut(visit, now: number): boolean
	return elapsed(now, visit.enteredAt, Fsm[visit.state].timeout)
end

-- CM2-TRAFFIC: an optional world call; a missing method or an error counts as parked, never warns.
function CustomerNpcService:_carParked(visit): boolean
	local world = self._worldAdapter
	local fn = if type(world) == "table" then world.carParked else nil
	if type(fn) ~= "function" then
		return true
	end
	local ok, result = pcall(fn, world, visit.id)
	if not ok then
		return true
	end
	return result ~= false
end

-- CM2-TRAFFIC: the customer gets out once the car is parked; at CarArriveCapSeconds the car is
-- force-parked (optional world call) and the customer walks in anyway.
function STEP.Arriving(self, visit, now: number)
	if not timedOut(visit, now) then
		return
	end
	if self:_carParked(visit) then
		self:_enter(visit, Fsm.Arriving.onTimeout)
	elseif elapsed(now, visit.enteredAt, Npc.CarArriveCapSeconds) then
		local world = self._worldAdapter
		local forcePark = if type(world) == "table" then world.forceParkCar else nil
		if type(forcePark) == "function" then
			pcall(forcePark, world, visit.plotId, visit.id)
		end
		self:_enter(visit, Fsm.Arriving.onTimeout)
	end
end

local function stepLeg(self, visit, now: number)
	local exit = Fsm[visit.state].onTimeout
	if visit.state == "WalkingOut" and visit.passenger ~= nil then
		exit = "WalkingToStop" -- CM2-BUS
	end
	if self:_advance(visit, now) then
		self:_enter(visit, exit)
	elseif timedOut(visit, now) then
		self:_snap(visit)
		self:_enter(visit, exit)
	end
end

for state in pairs(LEG_STATES) do
	STEP[state] = stepLeg
end

-- The customer reached (or snapped to) its current browse stop: it faces the tree.
function CustomerNpcService:_beginLook(visit, now: number, snapped: boolean)
	local stop = visit.browseStops[visit.browseIndex]
	local pos = self:_position(visit)
	table.insert(visit.browseLooks, {
		placementId = stop.placementId,
		distance = if pos then NpcPath.distance(pos, stop.spot) else nil,
		snapped = snapped,
	})
	self:_call("face", visit.id, stop.tree)
	visit.browsePhase = "look"
	visit.lookAt = now
end

function STEP.WaitingForStock(self, visit, now: number)
	if timedOut(visit, now) or not self:_holds(visit.companyId) then
		visit.waitedSeconds = now - visit.enteredAt
		self:_enter(visit, "Browsing")
	end
end

-- CM2-VIP: paid -> he shops; unpaid after WaitSeconds -> he walks out. The wait never counts
-- toward MaxVisitSeconds.
function STEP.VipWaiting(self, visit, now: number)
	if visit.vip == "Paid" then
		visit.waitedSeconds += now - visit.enteredAt
		self:_enter(visit, "Browsing")
	elseif timedOut(visit, now) then
		visit.waitedSeconds += now - visit.enteredAt
		self:_walkOut(visit)
	end
end

-- CM2-BROWSE: walk to a stop (a stuck leg snaps after BrowseLegTimeoutSeconds), look for
-- BrowsePauseSeconds, go on; after the last stop or the overall cap the visit takes its exit.
function STEP.Browsing(self, visit, now: number)
	if timedOut(visit, now) then
		self:_enter(visit, visit.browseExit)
		return
	end
	if visit.browsePhase == "walk" then
		if self:_advance(visit, now) then
			self:_beginLook(visit, now, false)
		elseif elapsed(now, visit.legStartedAt, Npc.BrowseLegTimeoutSeconds) then
			self:_snap(visit)
			self:_beginLook(visit, now, true)
		end
	elseif visit.browsePhase == "look" then
		if elapsed(now, visit.lookAt, Npc.BrowsePauseSeconds) then
			visit.browseIndex += 1
			local stop = visit.browseStops[visit.browseIndex]
			if stop ~= nil then
				visit.browsePhase = "walk"
				self:_startRoute(visit, stop.spot, now)
			else
				self:_enter(visit, visit.browseExit)
			end
		end
	end
end

function STEP.DrinkingCocoa(self, visit, now: number) -- CM2-COCOA1
	if timedOut(visit, now) then
		visit.cocoaSeconds = now - (visit.cocoaStartedAt or now)
		self:_enter(visit, Fsm.DrinkingCocoa.onTimeout)
	end
end

function STEP.ViewingDecor(self, visit, now: number) -- CM2-35c
	if timedOut(visit, now) then
		self:_nextDecor(visit)
	end
end

function STEP.PickingUp(self, visit, now: number)
	if timedOut(visit, now) then
		self:_enter(visit, Fsm.PickingUp.onTimeout)
	end
end

function STEP.Queued(self, visit, now: number)
	local index = self:_queueIndex(visit)
	if index ~= visit.queueSlot then
		visit.queueSlot = index
		self:_startRoute(visit, NpcPath.queueSlot(index, visit.station, self:_hqOf(visit)), now)
	end
	local arrived = self:_advance(visit, now)
	if arrived and index == 1 then
		self:_enter(visit, "CheckingOut")
	elseif self:_patienceOut(visit, now) then
		self:_walkOut(visit)
	end
end

-- The counter waits for the player's prompt (checkout) or the visible Cashier on duty
-- (CM2-25/26): it serves CashierCheckoutSeconds after the first tick it stands at the counter
-- while this customer waits. Without a Cashier on duty (none hired, walking, resting) the
-- customer walks out once its patience ran out.
function STEP.CheckingOut(self, visit, now: number)
	if visit.settling then
		return
	end
	if self._staff ~= nil and self._staff:cashierReady(visit.companyId, visit.station or 1) then
		visit.cashierSince = visit.cashierSince or now
		if elapsed(now, visit.cashierSince, Npc.CashierCheckoutSeconds) then
			self:_serve(visit)
		end
	else
		visit.cashierSince = nil
		if self:_patienceOut(visit, now) then
			self:_walkOut(visit)
		end
	end
end

function STEP.WaitingAtCar(self, visit, now: number)
	if timedOut(visit, now) then
		self:_enter(visit, Fsm.WaitingAtCar.onTimeout)
	end
end

-- CM2-BUS: no bus came in time: the passenger is stranded and leaves.
function STEP.WaitingForBus(self, visit, now: number)
	if timedOut(visit, now) then
		self._busStats.stranded += 1
		self:_enter(visit, Fsm.WaitingForBus.onTimeout)
	end
end

function STEP.Departing(self, visit, now: number)
	if timedOut(visit, now) then
		self:_enter(visit, Fsm.Departing.onTimeout)
	end
end

function STEP.LoadLoop(self, visit, now: number)
	if elapsed(now, visit.enteredAt, visit.loadSeconds) then
		self:_enter(visit, Fsm.LoadLoop.onTimeout)
		return
	end
	local done = self:_advance(visit, now)
	if not done and elapsed(now, visit.legStartedAt, Npc.LegTimeoutSeconds) then
		self:_snap(visit)
		done = true
	end
	if done then
		visit.loadLeg = (visit.loadLeg % 3) + 1
		self:_startRoute(visit, loadTarget(visit, visit.loadLeg), now)
	end
end

function CustomerNpcService:_step(visit, now: number)
	if visit.settling then
		return
	end
	if not visit.loadTest then
		-- 1. A lost session (unload, reload, save switch) or plot: hard remove.
		if
			self._companies:sessionToken(visit.companyId) ~= visit.token
			or self._plotOf(visit.companyId) ~= visit.plotId
		then
			self:_hardRemove(visit)
			return
		end
		-- 2. A lost avatar or an over-long visit gives up.
		if visit.state ~= "Arriving" and visit.state ~= "Departing" then
			if
				self:_position(visit) == nil
				or (
					not PASSENGER_STATES[visit.state]
					and now - visit.startedAt - visit.waitedSeconds - visit.cocoaSeconds > self._maxVisitSeconds
				)
			then
				self:_releaseIfHeld(visit)
				self:_enter(visit, "Departing")
				return
			end
		end
	end
	-- 3. The state's movement or timer.
	local step = STEP[visit.state]
	if step then
		step(self, visit, now)
	end
end

-- Visits ------------------------------------------------------------------------------------

local function newVisit(id: string, seq: number, plotId: string, space: number, now: number)
	local door = NpcPath.door(space)
	return {
		id = id,
		seq = seq,
		loadTest = false,
		companyId = nil :: string?,
		plotId = plotId,
		token = nil :: number?,
		space = space,
		customerNumber = nil :: number?,
		level = 0,
		roll = nil :: number?,
		state = "",
		enteredAt = now,
		startedAt = now,
		waited = false, -- CM2-ONB3
		waitedSeconds = 0,
		history = {},
		snaps = 0,
		waypoints = {},
		waypointIndex = 1,
		issuedAt = now,
		legStartedAt = now,
		lastPos = nil :: Point?,
		goal = door,
		loadLeg = 1,
		loadSeconds = Npc.LoadSeconds,
		queueSlot = nil :: number?,
		station = nil :: number?, -- CM2-G9d-b: the checkout station, picked when the queue is joined
		placementId = nil :: string?,
		sizeId = nil :: string?,
		speciesId = nil :: string?,
		salePrice = nil :: number?,
		treeX = nil :: number?,
		treeZ = nil :: number?,
		reserved = false,
		sold = false,
		carrying = false,
		orderNumber = nil :: number?,
		queuedAt = nil :: number?,
		settling = false,
		walkedOut = false,
		cashierSince = nil :: number?,
		decision = nil :: string?,
		-- CM2-BROWSE
		browseStops = {} :: { BrowseStop },
		browseIndex = 1,
		browsePhase = nil :: string?,
		lookAt = nil :: number?,
		browseLooks = {},
		browseExit = nil :: string?,
		pickSpot = nil :: Point?,
		-- CM2-COCOA1
		cocoaRolled = false,
		cocoaStand = nil :: Point?,
		cocoaFace = nil :: Point?,
		cocoaStartedAt = nil :: number?,
		cocoaSeconds = 0,
		cocoaPaid = false,
		-- CM2-35c
		sightseer = false,
		decorStops = {} :: { { placementId: string, stand: Point, face: Point } },
		decorIndex = 1,
		decorLooks = 0,
		decorTip = 0,
		-- CM2-BUS: the bus stop of a passenger (nil: came by car) and its lot-frame points.
		passenger = nil :: string?,
		stopDoor = nil :: Point?,
		stopWalk = nil :: Point?,
		-- CM2-VIP: "Offer" (waits for payment), "Paid" (pays 10x) or nil (a normal customer).
		vip = nil :: string?,
		-- CM2-EVENTVIP: a normal customer in the VIP look (arrived during VIP Night).
		eventVip = false,
	}
end

function CustomerNpcService:_hasRoom(plotId: string): boolean
	return self:countOnPlot(plotId) < self._maxPerPlot and self:count() < self._maxPerServer
end

-- One car arrives: the company claims a parking space (or refuses). Returns ok, visitId | code.
-- CM2-35c R4: a sightseer arrives through npcSightseerArrive (NoSightseers on old fakes).
-- CM2-BUS: a bus passenger (`stop`) arrives through npcWalkerArrive, claims no space (space 1 for
-- the lot routes) and walks in from the stop.
function CustomerNpcService:_arrive(
	companyId: string,
	plotId: string,
	forcedNumber: number?,
	roll: number?,
	sightseer: boolean?,
	stop: any?,
	vip: string?
)
	if sightseer and type(self._companies.npcSightseerArrive) ~= "function" then
		return false, "NoSightseers"
	end
	local stopDoor, stopWalk = nil, nil
	if stop ~= nil then
		stopDoor = validPoint(self:_call("toLot", plotId, stop.door.x, stop.door.z))
		stopWalk = validPoint(self:_call("toLot", plotId, stop.sidewalk.x, stop.sidewalk.z))
		if stopDoor == nil or stopWalk == nil or type(self._companies.npcWalkerArrive) ~= "function" then
			return false, "NoBusStop"
		end
	end
	self._seq += 1
	local seq = self._seq
	local visitId = "visit:" .. seq
	local ok, info
	if sightseer then
		ok, info = self._companies:npcSightseerArrive(companyId, visitId)
	elseif stop ~= nil then
		ok, info = self._companies:npcWalkerArrive(companyId, visitId, forcedNumber)
	else
		ok, info = self._companies:npcArrive(companyId, visitId, forcedNumber)
	end
	if not ok then
		return false, info
	end
	local visit = newVisit(visitId, seq, plotId, if stop ~= nil then 1 else info.space, self._now())
	visit.companyId = companyId
	visit.token = info.token
	visit.customerNumber = info.customerNumber
	visit.level = if type(info.lotExpansion) == "number" then info.lotExpansion else 0
	-- CM2-G9a: the HQ tier's patience bonus, fixed for this visit when its car arrives.
	visit.queuePatience = if type(info.queuePatience) == "number" then info.queuePatience else Npc.QueuePatienceSeconds
	visit.roll = roll
	visit.sightseer = sightseer == true
	-- CM2-VIP: set before Arriving so the sports car and the VIP look spawn.
	visit.vip = vip
	visit.eventVip = vip == nil and sightseer ~= true and self._eventVip ~= nil and self._eventVip() == true
	if vip == "Paid" then
		visit.queuePatience = GameConfig.VipGuest.PaidQueuePatienceSeconds
	end
	self._visits[visitId] = visit
	if stop ~= nil then
		visit.passenger = stop.id
		visit.stopDoor = stopDoor
		visit.stopWalk = stopWalk
		self:_enter(visit, "WalkingFromStop")
	else
		self:_enter(visit, "Arriving")
	end
	return true, visitId
end

-- The company's arrival rate in [0, 1] (CM2-G12a): 1 without the dependency or on a bad value.
function CustomerNpcService:_rateOf(companyId: string): number
	local source = self._arrivalRate
	if type(source) ~= "function" then
		return 1
	end
	local ok, rate = pcall(source, companyId)
	if not ok or type(rate) ~= "number" or rate ~= rate then
		return 1
	end
	return math.clamp(rate, 0, 1)
end

-- One company number source (pcall); 0 if the method is missing, raises or is not a number.
function CustomerNpcService:_companyNumber(method: string, companyId: string): number
	local fn = self._companies[method]
	if type(fn) ~= "function" then
		return 0
	end
	local ok, value = pcall(fn, self._companies, companyId)
	if not ok or type(value) ~= "number" or value ~= value then
		return 0
	end
	return value
end

-- CM2-COCOA1 R6, CM2-35c R3: the cocoa plus the decor arrival boost, clamped to [0, 1].
function CustomerNpcService:_boostOf(companyId: string): number
	local boost = self:_companyNumber("cocoaArrivalBoost", companyId)
		+ self:_companyNumber("decorArrivalBoost", companyId)
	return math.clamp(boost, 0, 1)
end

-- CM2-35c R3: the sightseer arrivals per pass in [0, 1].
function CustomerNpcService:_sightseerRateOf(companyId: string): number
	return math.clamp(self:_companyNumber("sightseerRate", companyId), 0, 1)
end

-- Per live company with a plot: sweep orphaned reservations and claims, then (unless paused
-- or stopped) one arrival if the budget allows. Returns the number of new visits.
function CustomerNpcService:arrivalPass(paused: boolean?): number
	if self._stopped then
		return 0
	end
	local spawned = 0
	local companyIds = self._companies:liveCompanyIds()
	local liveIds = {}
	for _, companyId in ipairs(companyIds) do
		liveIds[companyId] = true
	end
	for companyId in pairs(self._arrivalCredit) do
		if not liveIds[companyId] then
			self._arrivalCredit[companyId] = nil
		end
	end
	for companyId in pairs(self._arrivalExtra) do -- CM2-COCOA1
		if not liveIds[companyId] then
			self._arrivalExtra[companyId] = nil
		end
	end
	for companyId in pairs(self._sightseerCredit) do -- CM2-35c
		if not liveIds[companyId] then
			self._sightseerCredit[companyId] = nil
		end
	end
	for companyId in pairs(self._held) do
		if not liveIds[companyId] then
			self._held[companyId] = nil
		end
	end
	for companyId in pairs(self._busPending) do -- CM2-BUS
		if not liveIds[companyId] then
			self._busPending[companyId] = nil
		end
	end
	for _, companyId in ipairs(companyIds) do
		-- CM2-BUS: arrivals waiting too long for the bus come by car (the credit is due again).
		local pending = self._busPending[companyId]
		if pending ~= nil and self._now() - pending.since >= Bus.PendingSeconds - EPSILON then
			self._arrivalCredit[companyId] = 1
			self._busStats.returned += pending.count
			self._busPending[companyId] = nil
		end
		local plotId = self._plotOf(companyId)
		if plotId == nil then
			self._held[companyId] = nil
		else
			local live = {}
			for _, visit in pairs(self._visits) do
				if visit.companyId == companyId and not visit.loadTest then
					live[visit.id] = true
				end
			end
			self._companies:npcSweep(companyId, live)
			-- CM2-ONB3: exactly one customer waits; this pass leaves credit and hold as they are.
			local waitingFirst = self:_holds(companyId) and self:countOnPlot(plotId) >= 1
			if not waitingFirst and not paused and self:_hasRoom(plotId) then
				local credit = math.min(1, (self._arrivalCredit[companyId] or 1) + self:_rateOf(companyId))
				if credit >= 1 - 1e-9 then
					-- A test override forces the next arrival's profile (roll 0); it is cleared
					-- only once an arrival succeeded.
					local override = self._arrivalOverrides[companyId]
					local byBus = false
					if override == nil then
						self._busTurn += 1
						byBus = self:_rideBus(companyId, plotId)
					end
					local ok, code
					if byBus then
						ok = false
					elseif override ~= nil then
						ok, code = self:_arrive(companyId, plotId, override, 0)
					else
						ok, code = self:_arrive(companyId, plotId, nil, nil)
					end
					if byBus then
						-- CM2-BUS: this arrival waits for the bus; no car.
						local entry = self._busPending[companyId]
						if entry == nil then
							entry = { count = 0, since = self._now() }
							self._busPending[companyId] = entry
						end
						entry.count += 1
						credit -= 1
						self._held[companyId] = nil
					elseif ok then
						if override ~= nil then
							self._arrivalOverrides[companyId] = nil
						end
						spawned += 1
						credit -= 1
						self._held[companyId] = nil
					elseif code == "NoParking" then
						-- CM2-PARK: the car waits for a free space; the credit stays, so each
						-- pass retries and it enters one pass after a space frees.
						self._held[companyId] = self._held[companyId] or self._now()
					else
						self._held[companyId] = nil
					end
				end
				self._arrivalCredit[companyId] = credit
				-- CM2-COCOA1 R6: a separate extra credit; same room and parking checks, none while held.
				local boost = self:_boostOf(companyId)
				if boost > 0 then
					local extra = math.min(1, (self._arrivalExtra[companyId] or 0) + self:_rateOf(companyId) * boost)
					if extra >= 1 - 1e-9 and self._held[companyId] == nil and self:_hasRoom(plotId) then
						local ok = self:_arrive(companyId, plotId, nil, nil)
						if ok then
							spawned += 1
							extra -= 1
						end
					end
					self._arrivalExtra[companyId] = extra
				else
					self._arrivalExtra[companyId] = nil
				end
				-- CM2-35c R3: a separate sightseer credit; same room and parking checks, none while held.
				local sightseerRate = self:_sightseerRateOf(companyId)
				if sightseerRate > 0 then
					local sightCredit =
						math.min(1, (self._sightseerCredit[companyId] or 0) + self:_rateOf(companyId) * sightseerRate)
					if sightCredit >= 1 - 1e-9 and self._held[companyId] == nil and self:_hasRoom(plotId) then
						local ok = self:_arrive(companyId, plotId, nil, nil, true)
						if ok then
							spawned += 1
							sightCredit -= 1
						end
					end
					self._sightseerCredit[companyId] = sightCredit
				else
					self._sightseerCredit[companyId] = nil
				end
			end
		end
	end
	return spawned
end

-- CM2-BUS: whether this due arrival rides the bus: the bus runs, it is the ShareEvery-th due
-- arrival, the plot has pending room, the company is eligible and the plot faces a stop.
function CustomerNpcService:_rideBus(companyId: string, plotId: string): boolean
	if not self._bus or self._busTurn % Bus.ShareEvery ~= 0 then
		return false
	end
	local pending = self._busPending[companyId]
	if pending ~= nil and pending.count >= Bus.MaxPendingPerPlot then
		return false
	end
	local eligible = self._companies.npcWalkerEligible
	if type(eligible) ~= "function" or eligible(self._companies, companyId) ~= true then
		return false
	end
	local facing = self:_call("plotFacing", plotId)
	return facing == 1 or facing == -1
end

-- CM2-BUS: the bus runs (true) or stopped (false: pending arrivals come by car again, passengers
-- waiting for or boarding the bus leave).
function CustomerNpcService:setBus(active: boolean)
	self._bus = active == true
	if self._bus then
		return
	end
	for companyId, pending in pairs(self._busPending) do
		self._arrivalCredit[companyId] = 1
		self._busStats.returned += pending.count
	end
	self._busPending = {}
	for _, visit in ipairs(self:_ordered()) do
		if self._visits[visit.id] == visit and (visit.state == "WaitingForBus" or visit.state == "Boarding") then
			self:_enter(visit, "Departing")
		end
	end
end

-- CM2-BUS: the bus dwells at `stop`: its waiting passengers board, then pending arrivals of the
-- plots it serves get off (live companies sorted, at most MaxPassengersPerStop).
function CustomerNpcService:busStop(stop): { boarded: number, alighted: number }
	local result = { boarded = 0, alighted = 0 }
	if self._stopped or type(stop) ~= "table" then
		return result
	end
	for _, visit in ipairs(self:_ordered()) do
		if self._visits[visit.id] == visit and visit.passenger == stop.id and visit.state == "WaitingForBus" then
			self:_enter(visit, "Boarding")
			result.boarded += 1
		end
	end
	local companyIds = table.clone(self._companies:liveCompanyIds())
	table.sort(companyIds)
	for _, companyId in ipairs(companyIds) do
		local plotId = self._plotOf(companyId)
		local waiting = self._busPending[companyId]
		if
			plotId ~= nil
			and waiting ~= nil
			and waiting.count >= 1
			and self:_call("plotFacing", plotId) == stop.facing
		then
			while result.alighted < Bus.MaxPassengersPerStop do
				local pending = self._busPending[companyId]
				if pending == nil or pending.count < 1 or not self:_hasRoom(plotId) then
					break
				end
				if
					validPoint(self:_call("toLot", plotId, stop.door.x, stop.door.z)) == nil
					or validPoint(self:_call("toLot", plotId, stop.sidewalk.x, stop.sidewalk.z)) == nil
				then
					break
				end
				local override = self._arrivalOverrides[companyId]
				local ok
				if override ~= nil then
					ok = self:_arrive(companyId, plotId, override, 0, false, stop)
				else
					ok = self:_arrive(companyId, plotId, nil, nil, false, stop)
				end
				if not ok then
					break
				end
				if override ~= nil then
					self._arrivalOverrides[companyId] = nil
				end
				pending.count -= 1
				if pending.count < 1 then
					self._busPending[companyId] = nil
				end
				result.alighted += 1
			end
		end
	end
	self._busStats.alighted += result.alighted
	self._busStats.boarded += result.boarded
	return result
end

function CustomerNpcService:tick()
	if self._stopped then
		return
	end
	local now = self._now()
	for _, visit in ipairs(self:_ordered()) do
		if self._visits[visit.id] == visit then
			self:_step(visit, now)
		end
	end
end

-- Visits waiting for an order that is gone (loaded or expired) leave.
function CustomerNpcService:onOrdersChanged(companyId: string, summary)
	local open = {}
	local orders = if type(summary) == "table" and type(summary.orders) == "table" then summary.orders else {}
	for _, order in ipairs(orders) do
		if type(order) == "table" and type(order.orderNumber) == "number" then
			open[order.orderNumber] = true
		end
	end
	for _, visit in ipairs(self:_ordered()) do
		if
			self._visits[visit.id] == visit
			and visit.companyId == companyId
			and (visit.state == "WalkingToCar" or visit.state == "WaitingAtCar")
			and (visit.orderNumber == nil or not open[visit.orderNumber])
		then
			self:_enter(visit, "Departing")
		end
	end
end

-- Hard-removes every visit on the plot (the plot is released).
function CustomerNpcService:clearPlot(plotId: string)
	for _, visit in ipairs(self:_ordered()) do
		if visit.plotId == plotId then
			self:_hardRemove(visit)
		end
	end
end

-- Hard-removes everything; later passes do nothing.
function CustomerNpcService:shutdown()
	self._stopped = true
	self._held = {}
	for _, visit in ipairs(self:_ordered()) do
		self:_hardRemove(visit)
	end
end

-- Placements a walking customer carries (their displayed tree is hidden).
function CustomerNpcService:carriedPlacements(companyId: string): { [string]: boolean }
	local carried = {}
	for _, visit in pairs(self._visits) do
		if visit.companyId == companyId and visit.carrying and visit.placementId ~= nil then
			carried[visit.placementId] = true
		end
	end
	return carried
end

function CustomerNpcService:count(): number
	local count = 0
	for _ in pairs(self._visits) do
		count += 1
	end
	return count
end

function CustomerNpcService:countOnPlot(plotId: string): number
	local count = 0
	for _, visit in pairs(self._visits) do
		if visit.plotId == plotId then
			count += 1
		end
	end
	return count
end

-- Visit IDs of checkout station `station`'s queue (default 1, CM2-G9d-b) in join order; index 1
-- stands at the counter (CM2-N2 serves it).
function CustomerNpcService:queue(plotId: string, station: number?): { string }
	local queue = self._queues[queueKey(plotId, station or 1)]
	return if queue then table.clone(queue) else {}
end

-- A player at checkout station `station`'s counter (default 1, CM2-G9d-b) serves the customer
-- there (CM2-N2). Server-trusted callers only; main.server validates the player first. Returns
-- true plus the sale, or false plus a code.
-- carrierUserId (CM2-CHECKOUTCARRY): the validated player who holds the tree.
function CustomerNpcService:checkout(
	companyId: string,
	plotId: string,
	station: number?,
	carrierUserId: number?
): (boolean, any)
	local at = if station == nil then 1 else station
	if type(at) ~= "number" or at ~= math.floor(at) or at < 1 or at > #GameConfig.Staff.StationCashiers then
		return false, "NoCustomer"
	end
	if self._stopped then
		return false, "NoCustomer"
	end
	if type(companyId) ~= "string" or type(plotId) ~= "string" or self._plotOf(companyId) ~= plotId then
		return false, "Forbidden"
	end
	local visit = self:_atCounter(plotId, at)
	if visit == nil then
		return false, "NoCustomer"
	end
	if visit.companyId ~= companyId then
		return false, "Forbidden"
	end
	if visit.settling then
		return false, "CheckoutBusy"
	end
	return self:_serve(visit, carrierUserId)
end

local function browseStopIds(stops: { BrowseStop }): { string }
	local ids = {}
	for _, stop in ipairs(stops) do
		table.insert(ids, stop.placementId)
	end
	return ids
end

local function decorStopIds(stops: { { placementId: string } }): { string }
	local ids = {}
	for _, stop in ipairs(stops) do
		table.insert(ids, stop.placementId)
	end
	return ids
end

function CustomerNpcService:snapshot()
	local visits = {}
	for _, visit in ipairs(self:_ordered()) do
		table.insert(visits, {
			visitId = visit.id,
			plotId = visit.plotId,
			state = visit.state,
			history = table.clone(visit.history),
			snaps = visit.snaps,
			space = visit.space,
			placementId = visit.placementId,
			speciesId = visit.speciesId,
			salePrice = visit.salePrice,
			orderNumber = visit.orderNumber,
			carrying = visit.carrying,
			loadTest = visit.loadTest,
			customerNumber = visit.customerNumber,
			decision = visit.decision,
			passenger = visit.passenger, -- CM2-BUS
			station = visit.station, -- CM2-G9d-b
			vip = visit.vip, -- CM2-VIP
			eventVip = visit.eventVip, -- CM2-EVENTVIP
			sold = visit.sold,
			waited = visit.waited, -- CM2-ONB3
			cocoaPaid = visit.cocoaPaid, -- CM2-COCOA1
			-- CM2-35c
			sightseer = visit.sightseer,
			decorLooks = visit.decorLooks,
			decorTip = visit.decorTip,
			decorStops = decorStopIds(visit.decorStops),
			browse = {
				planned = #visit.browseStops,
				looks = table.clone(visit.browseLooks),
				stops = browseStopIds(visit.browseStops),
			},
		})
	end
	local snapLog = {}
	for _, entry in ipairs(self._snapLog) do
		table.insert(snapLog, table.clone(entry))
	end
	local decisionLog = {}
	for _, entry in ipairs(self._decisionLog) do
		table.insert(decisionLog, table.clone(entry))
	end
	local held = {}
	for companyId, since in pairs(self._held) do
		table.insert(held, { companyId = companyId, plotId = self._plotOf(companyId), since = since })
	end
	table.sort(held, function(a, b)
		return a.companyId < b.companyId
	end)
	return {
		count = #visits,
		visits = visits,
		loadSnaps = self._loadSnaps,
		customerSnaps = self._customerSnaps,
		snapLog = snapLog,
		decisionLog = decisionLog,
		held = held,
	}
end

-- The time the company's next car started waiting for a free space, or nil (CM2-PARK).
-- CM2-TRAFFIC may show it on the road.
function CustomerNpcService:heldSince(companyId: string): number?
	return self._held[companyId]
end

-- CM2-BUS: the bus counters: active, pending (all companies), alighted, boarded, stranded, returned.
function CustomerNpcService:busStats()
	local pending = 0
	for _, entry in pairs(self._busPending) do
		pending += entry.count
	end
	local stats = self._busStats
	return {
		active = self._bus,
		pending = pending,
		alighted = stats.alighted,
		boarded = stats.boarded,
		stranded = stats.stranded,
		returned = stats.returned,
	}
end

-- CM2-VIP: one VIP guest drives up (paid: he shops at once; else he waits for the payment).
-- Returns ok, visitId | code.
function CustomerNpcService:spawnVip(companyId: string, plotId: string, paid: boolean): (boolean, string)
	if not self:_hasRoom(plotId) then
		return false, "NoRoom"
	end
	return self:_arrive(companyId, plotId, nil, nil, nil, nil, if paid then "Paid" else "Offer")
end

-- CM2-VIP: the waiting (unpaid) VIP becomes a paid one; false when he is gone or leaving.
function CustomerNpcService:payVip(visitId: string): boolean
	local visit = self._visits[visitId]
	if visit == nil or visit.vip ~= "Offer" or visit.state == "WalkingOut" or visit.state == "Departing" then
		return false
	end
	visit.vip = "Paid"
	return true
end

-- CM2-VIPDISMISS: the lot team sends the waiting (unpaid) VIP away; false when he is not waiting.
function CustomerNpcService:dismissVip(visitId: string): boolean
	local visit = self._visits[visitId]
	if not (visit ~= nil and visit.vip == "Offer" and visit.state == "VipWaiting") then
		return false
	end
	visit.waitedSeconds += self._now() - visit.enteredAt
	self:_enter(visit, "WalkingOut")
	return true
end

-- CM2-VIP: the VIP visit's state, kind and whether he bought; nil when the visit is gone.
function CustomerNpcService:vipVisit(visitId: string): { state: string, vip: string?, sold: boolean }?
	local visit = self._visits[visitId]
	if visit == nil then
		return nil
	end
	return { state = visit.state, vip = visit.vip, sold = visit.sold }
end

-- Studio test instruments only (StudioTestService); never called by gameplay code.

-- CM2-BUS: the company has one arrival waiting for the bus.
function CustomerNpcService:busForceForTest(companyId: string)
	local entry = self._busPending[companyId]
	if entry == nil then
		self._busPending[companyId] = { count = 1, since = self._now() }
	elseif entry.count < 1 then
		entry.count = 1
	end
end

-- One forced customer (roll 0) with the given profile number.
function CustomerNpcService:spawnForTest(companyId: string, profile: number): (boolean, string)
	if self._stopped then
		return false, "NpcBudget"
	end
	local plotId = self._plotOf(companyId)
	if plotId == nil then
		return false, "CompanyUnavailable"
	end
	if not self:_hasRoom(plotId) then
		return false, "NpcBudget"
	end
	return self:_arrive(companyId, plotId, profile, 0)
end

-- CM2-35c: one sightseer (npcSightseerArrive), with the same room checks as spawnForTest.
function CustomerNpcService:spawnSightseerForTest(companyId: string): (boolean, string)
	if self._stopped then
		return false, "NpcBudget"
	end
	local plotId = self._plotOf(companyId)
	if plotId == nil then
		return false, "CompanyUnavailable"
	end
	if not self:_hasRoom(plotId) then
		return false, "NpcBudget"
	end
	return self:_arrive(companyId, plotId, nil, nil, true)
end

-- The customer gives up and walks out (WalkingIn up to CheckingOut).
function CustomerNpcService:giveUpForTest(visitId: string): boolean
	local visit = self._visits[visitId]
	if visit == nil or visit.loadTest or not GIVE_UP_STATES[visit.state] then
		return false
	end
	self:_enter(visit, "WalkingOut")
	return true
end

-- The company's next live arrival (arrivalPass) gets this profile number and roll 0; the
-- override is cleared only when that arrival succeeds.
function CustomerNpcService:setArrivalOverrideForTest(companyId: string, profile: number)
	self._arrivalOverrides[companyId] = profile
end

-- Hard-removes the company's customer visits at once (nil: every visit, load visits
-- included) and clears the arrival override(s); then sweeps the company's orphaned
-- reservations and claims, re-syncs its displayed trees and drops its decision-log entries
-- (CM2-SALE1). Returns the number removed.
function CustomerNpcService:resetForTest(companyId: string?): number
	local removed = 0
	for _, visit in ipairs(self:_ordered()) do
		if companyId == nil or (visit.companyId == companyId and not visit.loadTest) then
			self:_hardRemove(visit)
			removed += 1
		end
	end
	for index = #self._decisionLog, 1, -1 do
		if companyId == nil or self._decisionLog[index].companyId == companyId then
			table.remove(self._decisionLog, index)
		end
	end
	local companyIds: { string }
	if companyId ~= nil then
		self._arrivalOverrides[companyId] = nil
		self._held[companyId] = nil
		self._arrivalExtra[companyId] = nil -- CM2-COCOA1
		self._sightseerCredit[companyId] = nil -- CM2-35c
		companyIds = { companyId }
	else
		self._arrivalOverrides = {}
		self._held = {}
		self._arrivalExtra = {} -- CM2-COCOA1
		self._sightseerCredit = {} -- CM2-35c
		companyIds = self._companies:liveCompanyIds()
	end
	for _, id in ipairs(companyIds) do
		local live = {}
		for _, visit in pairs(self._visits) do
			if visit.companyId == id and not visit.loadTest then
				live[visit.id] = true
			end
		end
		self._companies:npcSweep(id, live)
		self._companies:refreshPlacements(id)
	end
	return removed
end

-- Load-test NPCs: no car, no claim, no company call. The i-th uses space ((i - 1) % 4) + 1
-- and loops door -> aisle -> queue tail -> door for `seconds` (default Npc.LoadSeconds).
function CustomerNpcService:spawnLoad(plotId: string, count: number, seconds: number?): number
	if self._stopped or type(count) ~= "number" then
		return 0
	end
	local room = math.min(self._maxPerPlot - self:countOnPlot(plotId), self._maxPerServer - self:count())
	local spawned = math.max(0, math.min(math.floor(count), room))
	for index = 1, spawned do
		self._seq += 1
		local seq = self._seq
		local visit = newVisit("load:" .. seq, seq, plotId, ((index - 1) % 4) + 1, self._now())
		visit.loadTest = true
		visit.loadSeconds = if type(seconds) == "number" then seconds else Npc.LoadSeconds
		self._visits[visit.id] = visit
		self:_enter(visit, "LoadLoop")
	end
	return spawned
end

-- Hard-removes every remaining load visit; returns the number removed.
function CustomerNpcService:clearLoad(): number
	local removed = 0
	for _, visit in ipairs(self:_ordered()) do
		if visit.loadTest then
			self:_hardRemove(visit)
			removed += 1
		end
	end
	return removed
end

return CustomerNpcService
