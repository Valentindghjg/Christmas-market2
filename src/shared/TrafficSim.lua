--!strict
-- Road traffic kinematics and right of way (CM2-TRAFFIC, docs/plans/CM2-TRAFFIC.md). Pure: the clock is
-- the sum of the step() dt values; TrafficService owns the models and writes the poses.
-- A car is `Lane` (moving along its route), `Parked` (on its pad) or `WaitExit` (on its pad, waiting
-- for the merge grant). Routes are TrafficPath samples with a braking profile; a car on a loop sample
-- keeps CarLength + Gap behind the next car or virtual obstacle ahead (an arrival turning in, a left
-- turn crossing the near lane, an exit backing out). Driveway locks per plot side and pad, the
-- Hold / Cross / Merge grants and timeouts with fallbacks (force-park, despawn) keep it deadlock-free.
-- CM2-BUS: every vehicle has a length; two vehicles keep (length a + length b) / 2 + Gap apart, and a
-- longer vehicle counts in a grant window widened by half its extra length. One bus (kind `Bus`)
-- drives the loop like an ambient car, stops at each bus stop (state `Dwell`, DwellSeconds) and
-- reports BusStop and BusLeave events.
local GameConfig = require(script.Parent.GameConfig)
local TrafficPath = require(script.Parent.TrafficPath)

local TrafficSim = {}
TrafficSim.__index = TrafficSim

type Plot = TrafficPath.Plot
type Pose = TrafficPath.Pose
type Sample = TrafficPath.Sample

-- kind "Parked" | "Despawn" | "BusStop" | "BusLeave" (CM2-BUS); `stop` is the bus stop ID.
export type Event = { id: string, kind: string, fallback: boolean, stop: string? }
-- CM2-TRAFFIC Amendment 4: one counted fallback; reason Hold, Cross, WaitExit, StuckArrival or StuckExit.
-- CM2-BUS Amendment 1: `kind` is the car's kind, `busState` the live bus's state (nil without a bus),
-- `busLeftAgo` the seconds since the bus last left a stop (nil before the first).
export type FallbackEntry = {
	id: string,
	reason: string,
	plotId: string?,
	space: number?,
	t: number,
	kind: string,
	busState: string?,
	busLeftAgo: number?,
}
export type Stats = {
	moving: number,
	parked: number,
	ambient: number,
	fallbacks: number,
	maxMoving: number,
	fallbackLog: { FallbackEntry },
	buses: number, -- CM2-BUS: live buses
	busStops: number, -- CM2-BUS: BusStop events so far
}
export type SnapshotEntry = {
	id: string,
	kind: string,
	state: string,
	plotId: string?,
	space: number?,
	x: number,
	z: number,
}

type Route = {
	samples: { Sample },
	dist: { number },
	cap: { number },
	length: number,
	loopStart: number,
	loopEnd: number,
}
type Gate = { kind: string, at: number }
type Driveway = { id: string, kind: string, committed: boolean }
type Obstacle = { sigma: number, id: string, car: any, virtual: boolean, length: number }

local EPS = 1e-6
local TEST_HOLD_ID = "test:hold"

local function copySample(sample: Sample): Sample
	return {
		x = sample.x,
		y = sample.y,
		z = sample.z,
		lookX = sample.lookX,
		lookZ = sample.lookZ,
		speed = sample.speed,
		sigma = sample.sigma,
	}
end

-- Appends `sample`; one at the same spot as the last merges into it (lower speed, sigma kept).
local function push(list: { Sample }, sample: Sample)
	local last = list[#list]
	if last ~= nil and math.abs(last.x - sample.x) < EPS and math.abs(last.z - sample.z) < EPS then
		local merged = copySample(last)
		merged.speed = math.min(last.speed, sample.speed)
		if merged.sigma == nil then
			merged.sigma = sample.sigma
		end
		list[#list] = merged
		return
	end
	table.insert(list, copySample(sample))
end

function TrafficSim.new(options: { [string]: any }?)
	local self = setmetatable({}, TrafficSim)
	local cfg: { [string]: any } = table.clone(GameConfig.Traffic)
	local bus: { [string]: any } = table.clone(GameConfig.Traffic.Bus)
	if type(options) == "table" then
		for key, value in pairs(options) do
			if key == "Bus" and type(value) == "table" then
				-- CM2-BUS: options.Bus keys override Traffic.Bus keys.
				for busKey, busValue in pairs(value) do
					bus[busKey] = busValue
				end
			else
				cfg[key] = value
			end
		end
	end
	cfg.Bus = bus
	self._cfg = cfg
	self._clock = 0
	self._cars = {} :: { [string]: any }
	self._order = nil :: { string }?
	self._plots = {} :: { [string]: Plot }
	self._driveways = {} :: { [string]: Driveway }
	self._events = {} :: { Event }
	self._fallbacks = 0
	self._fallbackLog = {} :: { FallbackEntry }
	self._maxMoving = 0
	self._busStops = 0 -- CM2-BUS
	self._busLeftAt = nil :: number? -- CM2-BUS Amendment 1: clock when the bus last left a stop
	return self
end

-- Geometry -----------------------------------------------------------------------------------

-- The loop sample at loop distance `sigma`; behind the spawn (sigma < 0) on the east lane.
function TrafficSim:_sampleAt(sigma: number): Sample
	local loop = TrafficPath.loop()
	local samples = loop.samples
	local first = samples[1]
	if sigma <= 0 then
		return {
			x = first.x + sigma * first.lookX,
			y = first.y,
			z = first.z + sigma * first.lookZ,
			lookX = first.lookX,
			lookZ = first.lookZ,
			speed = first.speed,
			sigma = sigma,
		}
	end
	if sigma >= loop.length then
		return copySample(samples[#samples])
	end
	local lo, hi = 1, #samples
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if (samples[mid].sigma :: number) <= sigma then
			lo = mid
		else
			hi = mid
		end
	end
	local a, b = samples[lo], samples[hi]
	local sa, sb = a.sigma :: number, b.sigma :: number
	local t = if sb > sa then (sigma - sa) / (sb - sa) else 0
	local lx, lz = a.lookX + (b.lookX - a.lookX) * t, a.lookZ + (b.lookZ - a.lookZ) * t
	local length = math.sqrt(lx * lx + lz * lz)
	if length < EPS then
		lx, lz, length = a.lookX, a.lookZ, 1
	end
	return {
		x = a.x + (b.x - a.x) * t,
		y = a.y + (b.y - a.y) * t,
		z = a.z + (b.z - a.z) * t,
		lookX = lx / length,
		lookZ = lz / length,
		speed = math.min(a.speed, b.speed),
		sigma = sigma,
	}
end

-- Appends the loop samples from sigma a to b (both ends interpolated).
function TrafficSim:_appendLoop(list: { Sample }, a: number, b: number)
	push(list, self:_sampleAt(a))
	for _, sample in TrafficPath.loop().samples do
		local sigma = sample.sigma :: number
		if sigma > a + EPS and sigma < b - EPS then
			push(list, sample)
		end
	end
	push(list, self:_sampleAt(b))
end

-- Distances and the braking profile cap[i] = min(speed_i, sqrt(cap[i+1]^2 + 2 Decel step)).
function TrafficSim:_route(samples: { Sample }, loopStart: number, loopEnd: number): Route
	local dist: { number } = { 0 }
	for i = 2, #samples do
		local a, b = samples[i - 1], samples[i]
		local dx, dz = b.x - a.x, b.z - a.z
		dist[i] = dist[i - 1] + math.sqrt(dx * dx + dz * dz)
	end
	local cap: { number } = {}
	cap[#samples] = samples[#samples].speed
	for i = #samples - 1, 1, -1 do
		local step = dist[i + 1] - dist[i]
		cap[i] = math.min(samples[i].speed, math.sqrt(cap[i + 1] * cap[i + 1] + 2 * self._cfg.Decel * step))
	end
	return {
		samples = samples,
		dist = dist,
		cap = cap,
		length = dist[#samples],
		loopStart = loopStart,
		loopEnd = loopEnd,
	}
end

local function sideOf(plotId: string, space: number): string
	return plotId .. (if GameConfig.Placement.CarPark.X[space] < 0 then "L" else "R")
end

-- Cars ---------------------------------------------------------------------------------------

function TrafficSim:_ids(): { string }
	if self._order == nil then
		local ids: { string } = {}
		for id in pairs(self._cars) do
			table.insert(ids, id)
		end
		table.sort(ids)
		self._order = ids
	end
	return self._order :: { string }
end

function TrafficSim:_add(car: any)
	self._cars[car.id] = car
	self._order = nil
end

function TrafficSim:_drop(car: any)
	local key = car.side
	if key ~= nil then
		local held = self._driveways[key]
		if held ~= nil and held.id == car.id then
			self._driveways[key] = nil
		end
	end
	self._cars[car.id] = nil
	self._order = nil
end

function TrafficSim:_event(id: string, kind: string, fallback: boolean, stop: string?)
	table.insert(self._events, { id = id, kind = kind, fallback = fallback, stop = stop })
end

-- CM2-BUS: the distance two vehicles keep on the loop (cars only: CarLength + Gap).
function TrafficSim:_sep(a: number, b: number): number
	return (a + b) / 2 + self._cfg.Gap
end

function TrafficSim:_moving(): number
	local count = 0
	for _, car in pairs(self._cars) do
		if car.state == "Lane" then
			count += 1
		end
	end
	return count
end

-- The pose on the route at the car's distance s.
local function routePose(car: any): Pose
	local route: Route = car.route
	local i = car.seg
	local a = route.samples[i]
	local b = route.samples[i + 1]
	if b == nil then
		return { x = a.x, y = a.y, z = a.z, lookX = a.lookX, lookZ = a.lookZ }
	end
	local span = route.dist[i + 1] - route.dist[i]
	local t = if span > EPS then math.clamp((car.s - route.dist[i]) / span, 0, 1) else 0
	local lx, lz = a.lookX + (b.lookX - a.lookX) * t, a.lookZ + (b.lookZ - a.lookZ) * t
	local length = math.sqrt(lx * lx + lz * lz)
	if length < EPS then
		lx, lz, length = a.lookX, a.lookZ, 1
	end
	return {
		x = a.x + (b.x - a.x) * t,
		y = a.y + (b.y - a.y) * t,
		z = a.z + (b.z - a.z) * t,
		lookX = lx / length,
		lookZ = lz / length,
	}
end

-- Moves the segment index to the sample at or before s and refreshes the loop distance (nil off
-- the loop samples).
local function settle(car: any)
	local route: Route = car.route
	while car.seg < #route.samples and route.dist[car.seg + 1] <= car.s + EPS do
		car.seg += 1
	end
	if car.s >= route.dist[route.loopStart] - EPS and car.s <= route.dist[route.loopEnd] + EPS then
		local sample = route.samples[car.seg]
		local sigma = sample.sigma
		if sigma ~= nil then
			car.sigma = sigma + (car.s - route.dist[car.seg])
		else
			car.sigma = nil
		end
	else
		car.sigma = nil
	end
end

local function newLaneCar(
	id: string,
	kind: string,
	role: string,
	route: Route,
	s: number,
	v: number,
	length: number
): any
	local car = {
		id = id,
		kind = kind,
		role = role,
		length = length,
		state = "Lane",
		route = route,
		s = s,
		v = v,
		seg = 1,
		sigma = nil :: number?,
		gates = {} :: { Gate },
		gateIndex = 1,
		waitSince = nil :: number?,
		stuckSince = nil :: number?,
	}
	settle(car)
	return car
end

-- Every loop car position and virtual obstacle except `exclude`'s.
function TrafficSim:_obstacles(exclude: string?): { Obstacle }
	local list: { Obstacle } = {}
	for _, id in self:_ids() do
		local car = self._cars[id]
		if car ~= nil and id ~= exclude and (car.state == "Lane" or car.state == "Dwell") then
			local carLength = self._cfg.CarLength
			if car.sigma ~= nil then
				table.insert(list, { sigma = car.sigma, id = id, car = car, virtual = false, length = car.length })
			end
			if car.role == "Arrival" and car.s < car.arcEndDist then
				if car.sigma == nil and car.s >= car.route.dist[car.route.loopEnd] - EPS then
					table.insert(list, { sigma = car.sigmaT, id = id, car = car, virtual = true, length = carLength })
				end
				if car.crossGranted then
					table.insert(
						list,
						{ sigma = car.sigmaCross, id = id, car = car, virtual = true, length = carLength }
					)
				end
			elseif car.role == "Exit" and car.mergeGranted and not car.released then
				table.insert(list, { sigma = car.sigmaMerge, id = id, car = car, virtual = true, length = carLength })
			end
		end
	end
	return list
end

-- True when a loop car or virtual obstacle (not `exclude`, not skipped) lies in [lo, hi]; CM2-BUS: the
-- window widens by (length - CarLength) / 2 at both ends for a longer vehicle.
function TrafficSim:_occupied(lo: number, hi: number, exclude: string, skip: ((Obstacle) -> boolean)?): boolean
	for _, obstacle in self:_obstacles(exclude) do
		local widen = math.max(0, (obstacle.length - self._cfg.CarLength) / 2)
		if
			obstacle.sigma >= lo - widen - EPS
			and obstacle.sigma <= hi + widen + EPS
			and not (skip ~= nil and skip(obstacle))
		then
			return true
		end
	end
	return false
end

-- The spawn distance at or behind `want` clear of every car and virtual obstacle by their separation
-- from a vehicle of `length`; nil more than QueueRoom behind `want`.
function TrafficSim:_spawnSigma(want: number, length: number): number?
	local obstacles = self:_obstacles(nil)
	local sigma = want
	local moved = true
	while moved do
		moved = false
		for _, obstacle in obstacles do
			local spacing = self:_sep(length, obstacle.length)
			if math.abs(obstacle.sigma - sigma) < spacing - EPS then
				sigma = obstacle.sigma - spacing
				moved = true
			end
		end
	end
	if want - sigma > self._cfg.QueueRoom + EPS then
		return nil
	end
	return sigma
end

function TrafficSim:_padFree(plotId: string, space: number, exclude: string?): boolean
	for id, car in pairs(self._cars) do
		if id ~= exclude and car.plot ~= nil and car.plot.id == plotId and car.space == space then
			if car.state == "Parked" or car.state == "WaitExit" or (car.state == "Lane" and car.role == "Arrival") then
				return false
			end
		end
	end
	return true
end

-- True when a driveway of the plot opposite `plot` (same cx, other facing) passes `test`.
function TrafficSim:_opposite(plot: Plot, test: (Driveway) -> boolean): boolean
	for id, other in pairs(self._plots) do
		if math.abs(other.cx - plot.cx) < EPS and other.facing == -plot.facing then
			for _, side in { "L", "R" } do
				local held = self._driveways[id .. side]
				if held ~= nil and test(held) then
					return true
				end
			end
		end
	end
	return false
end

-- Grants ----------------------------------------------------------------------------------------

function TrafficSim:_grant(car: any, gate: Gate): boolean
	local cfg = self._cfg
	if gate.kind == "Hold" then
		if self._driveways[car.side] ~= nil or not self:_padFree(car.plot.id, car.space, car.id) then
			return false
		end
		self._driveways[car.side] = { id = car.id, kind = "In", committed = car.legKind == "Right" }
		return true
	end
	-- Cross (a left turn at T): the near lane is clear and the opposite plot backs nobody out.
	if self:_occupied(car.sigmaCross - cfg.CrossWindow, car.sigmaCross + cfg.CarLength + cfg.Gap, car.id, nil) then
		return false
	end
	if self:_opposite(car.plot, function(held: Driveway): boolean
		return held.kind == "Out"
	end) then
		return false
	end
	local held = self._driveways[car.side]
	if held ~= nil and held.id == car.id then
		held.committed = true
	end
	car.crossGranted = true
	return true
end

function TrafficSim:_mergeOk(car: any): boolean
	local cfg = self._cfg
	if self._driveways[car.side] ~= nil or self:_moving() >= cfg.MaxMovingCars - 2 then
		return false
	end
	local sigma = car.exitLeg.sigmaMerge
	local function waitingForThisPad(obstacle: Obstacle): boolean
		local other = obstacle.car
		if obstacle.virtual or other.role ~= "Arrival" then
			return false
		end
		local gate = other.gates[other.gateIndex]
		return other.plot.id == car.plot.id
			and other.space == car.space
			and gate ~= nil
			and gate.kind == "Hold"
			and other.s >= gate.at - EPS
	end
	if self:_occupied(sigma - cfg.MergeWindow, sigma + cfg.CarLength + cfg.Gap, car.id, waitingForThisPad) then
		return false
	end
	if
		car.plot.facing == -1
		and self:_opposite(car.plot, function(held: Driveway): boolean
			return held.kind == "In" and held.committed
		end)
	then
		return false
	end
	return true
end

-- State changes ---------------------------------------------------------------------------------

-- Despawns a leaver of `car`'s pad (WaitExit or still on its exit leg).
function TrafficSim:_despawnLeavers(car: any)
	for _, id in table.clone(self:_ids()) do
		local other = self._cars[id]
		if
			other ~= nil
			and id ~= car.id
			and other.plot ~= nil
			and other.plot.id == car.plot.id
			and other.space == car.space
			and (other.state == "WaitExit" or (other.state == "Lane" and other.role == "Exit" and not other.released))
		then
			self:_drop(other)
			self:_event(id, "Despawn", true)
		end
	end
end

-- Counts a fallback and logs its reason (Amendment 4) with the bus diagnostics (CM2-BUS Amendment 1).
function TrafficSim:_count(car: any, reason: string)
	self._fallbacks += 1
	local busState: string? = nil
	for _, id in self:_ids() do
		local other = self._cars[id]
		if other ~= nil and other.kind == "Bus" then
			busState = other.state
			break
		end
	end
	table.insert(self._fallbackLog, {
		id = car.id,
		reason = reason,
		plotId = if car.plot ~= nil then car.plot.id else nil,
		space = car.space,
		t = self._clock,
		kind = car.kind,
		busState = busState,
		busLeftAgo = if self._busLeftAt ~= nil then self._clock - self._busLeftAt else nil,
	})
end

-- Puts `car` on its pad: a leaver there goes, its own driveway is freed, event Parked. A `reason`
-- counts the park as a fallback.
function TrafficSim:_park(car: any, fallback: boolean, reason: string?)
	self:_despawnLeavers(car)
	local held = self._driveways[car.side]
	if held ~= nil and held.id == car.id then
		self._driveways[car.side] = nil
	end
	car.state = "Parked"
	car.role = "Parked"
	car.route = nil
	car.sigma = nil
	car.v = 0
	car.gates = {}
	car.gateIndex = 1
	car.waitSince = nil
	car.stuckSince = nil
	car.crossGranted = false
	car.pose = TrafficPath.parkedPose(car.plot, car.space)
	if reason ~= nil then
		self:_count(car, reason)
	end
	self:_event(car.id, "Parked", fallback)
end

function TrafficSim:_despawn(car: any, fallback: boolean, reason: string?)
	self:_drop(car)
	if reason ~= nil then
		self:_count(car, reason)
	end
	self:_event(car.id, "Despawn", fallback)
end

function TrafficSim:_startExit(car: any)
	local leg = car.exitLeg
	local samples: { Sample } = {}
	for _, sample in leg.samples do
		push(samples, sample)
	end
	local loopStart = #samples
	self:_appendLoop(samples, leg.sigmaMerge, TrafficPath.loop().length)
	local route = self:_route(samples, loopStart, #samples)
	self._driveways[car.side] = { id = car.id, kind = "Out", committed = true }
	car.state = "Lane"
	car.role = "Exit"
	car.route = route
	car.s = 0
	car.v = 0
	car.seg = 1
	car.sigmaMerge = leg.sigmaMerge
	car.mergeGranted = true
	car.released = false
	car.waitSince = nil
	car.stuckSince = nil
	car.pose = nil
	settle(car)
end

-- Steps ---------------------------------------------------------------------------------------

-- Amendment 4: a leaver queued behind traffic that still moves (its side's driveway held Out by
-- another car, or a moving loop car in its merge window) is not stuck: its wait restarts.
function TrafficSim:_exitQueued(car: any): boolean
	local held = self._driveways[car.side]
	if held ~= nil and held.kind == "Out" and held.id ~= car.id then
		return true
	end
	local cfg = self._cfg
	local sigma = car.exitLeg.sigmaMerge
	for _, obstacle in self:_obstacles(car.id) do
		local widen = math.max(0, (obstacle.length - cfg.CarLength) / 2) -- CM2-BUS
		if
			not obstacle.virtual
			and obstacle.car.v >= 0.1
			and obstacle.sigma >= sigma - cfg.MergeWindow - widen - EPS
			and obstacle.sigma <= sigma + cfg.CarLength + cfg.Gap + widen + EPS
		then
			return true
		end
	end
	return false
end

function TrafficSim:_stepWaitExit(car: any)
	if self:_mergeOk(car) then
		self:_startExit(car)
		return
	end
	if self:_exitQueued(car) then
		car.waitSince = self._clock
	end
	if
		self._clock - car.waitSince > self._cfg.GrantTimeoutSeconds
		or self._clock - car.exitWaitStart > self._cfg.ExitWaitCapSeconds
	then
		self:_despawn(car, true, "WaitExit")
	end
end

function TrafficSim:_stepLane(car: any, dt: number)
	local cfg = self._cfg
	local clock = self._clock
	local gate: Gate? = car.gates[car.gateIndex]
	while gate ~= nil and car.s >= gate.at - EPS do
		if self:_grant(car, gate) then
			car.gateIndex += 1
			car.waitSince = nil
			gate = car.gates[car.gateIndex]
		else
			car.waitSince = car.waitSince or clock
			if clock - car.waitSince > cfg.GrantTimeoutSeconds then
				self:_park(car, true, gate.kind)
				return
			end
			break
		end
	end

	local route: Route = car.route
	local stop = route.length
	if gate ~= nil then
		stop = math.min(stop, gate.at)
	end
	local busStop = self:_nextBusStop(car)
	if busStop ~= nil and car.sigma ~= nil then
		stop = math.min(stop, car.s + (busStop.sigma - car.sigma))
	end
	if car.sigma ~= nil then
		for _, obstacle in self:_obstacles(car.id) do
			local ahead = obstacle.sigma - car.sigma
			if (ahead > 0 or (ahead == 0 and obstacle.id > car.id)) and ahead <= cfg.Lookahead then
				stop = math.min(stop, car.s + ahead - self:_sep(car.length, obstacle.length))
			end
		end
	end
	local i = car.seg
	local cap = route.cap[i]
	if i < #route.samples then
		local nextCap = route.cap[i + 1]
		cap = math.min(cap, math.sqrt(nextCap * nextCap + 2 * cfg.Decel * math.max(0, route.dist[i + 1] - car.s)))
	end
	local v = math.min(car.v + cfg.Accel * dt, cap, math.sqrt(2 * cfg.Decel * math.max(0, stop - car.s)))
	v = math.max(0, v)
	car.v = v
	car.s += math.max(0, math.min(v * dt, stop - car.s))
	settle(car)

	if car.role == "Exit" and not car.released and car.s >= route.dist[route.loopStart] - EPS then
		car.released = true
		car.mergeGranted = false
		local held = self._driveways[car.side]
		if held ~= nil and held.id == car.id then
			self._driveways[car.side] = nil
		end
	end
	if car.s >= route.length - EPS then
		if car.role == "Arrival" then
			self:_park(car, false, nil)
		else
			self:_despawn(car, false, nil)
		end
		return
	end
	-- CM2-BUS: at its next stop and at rest the bus dwells (the stuck rule skips Dwell).
	if busStop ~= nil and car.sigma ~= nil and car.sigma >= busStop.sigma - 0.05 and v < 0.1 then
		car.state = "Dwell"
		car.dwellSince = clock
		car.dwellStop = busStop
		car.stuckSince = nil
		self._busStops += 1
		self:_event(car.id, "BusStop", false, busStop.id)
		return
	end
	if v < 0.1 then
		car.stuckSince = car.stuckSince or clock
		if clock - car.stuckSince >= cfg.StuckSeconds then
			if car.role == "Arrival" then
				self:_park(car, true, "StuckArrival")
			else
				self:_despawn(car, true, "StuckExit")
			end
		end
	else
		car.stuckSince = nil
	end
end

-- CM2-BUS: the bus's next unserved stop, or nil (not a bus, or every stop served).
function TrafficSim:_nextBusStop(car: any): TrafficPath.BusStop?
	if car.kind ~= "Bus" then
		return nil
	end
	return car.busStops[car.busServed + 1]
end

-- CM2-BUS: after DwellSeconds at a stop the bus drives on (stop served, event BusLeave).
function TrafficSim:_stepDwell(car: any)
	if self._clock - car.dwellSince >= self._cfg.Bus.DwellSeconds - EPS then
		local stop = car.dwellStop
		car.busServed += 1
		car.state = "Lane"
		car.dwellSince = nil
		car.dwellStop = nil
		car.stuckSince = nil
		self._busLeftAt = self._clock
		self:_event(car.id, "BusLeave", false, stop.id)
	end
end

-- Advances every car by dt seconds (sorted by id); returns the Parked, Despawn, BusStop and BusLeave
-- events.
function TrafficSim:step(dt: number): { Event }
	self._clock += dt
	-- CM2-BUS Amendment 1: a dwell is bounded, not a deadlock; while the bus dwells, the wait and stuck
	-- timers of every other car pause.
	local dwelling = false
	for _, car in pairs(self._cars) do
		if car.state == "Dwell" then
			dwelling = true
			break
		end
	end
	if dwelling then
		for _, id in self:_ids() do
			local car = self._cars[id]
			if car.kind ~= "Bus" then
				if car.waitSince ~= nil then
					car.waitSince += dt
				end
				if car.stuckSince ~= nil then
					car.stuckSince += dt
				end
				if car.exitWaitStart ~= nil then
					car.exitWaitStart += dt
				end
			end
		end
	end
	for _, id in table.clone(self:_ids()) do
		local car = self._cars[id]
		if car ~= nil then
			if car.state == "WaitExit" then
				self:_stepWaitExit(car)
			elseif car.state == "Lane" then
				self:_stepLane(car, dt)
			elseif car.state == "Dwell" then
				self:_stepDwell(car)
			end
		end
	end
	self._maxMoving = math.max(self._maxMoving, self:_moving())
	local events = self._events
	self._events = {}
	return events
end

-- API -------------------------------------------------------------------------------------------

-- A customer car enters at the spawn (direct: just behind its Hold point, at rest) for `space`.
function TrafficSim:arrive(id: string, plot: Plot, space: number, direct: boolean?): boolean
	local cfg = self._cfg
	if cfg.Enabled ~= true or self._cars[id] ~= nil or self:_moving() >= cfg.MaxMovingCars then
		return false
	end
	local leg = TrafficPath.arrival(plot, space)
	local spacing = cfg.CarLength + cfg.Gap
	local sigma0 = self:_spawnSigma(if direct then leg.sigmaT - spacing else 0, cfg.CarLength)
	if sigma0 == nil then
		return false
	end
	self._plots[plot.id] = plot
	local samples: { Sample } = {}
	self:_appendLoop(samples, sigma0, leg.sigmaT)
	local loopEnd = #samples
	for _, sample in leg.samples do
		push(samples, sample)
	end
	local route = self:_route(samples, 1, loopEnd)
	local car = newLaneCar(id, "Customer", "Arrival", route, 0, if direct then 0 else cfg.CruiseSpeed, cfg.CarLength)
	car.plot = plot
	car.space = space
	car.side = sideOf(plot.id, space)
	car.legKind = leg.kind
	car.sigmaT = leg.sigmaT
	car.sigmaCross = leg.sigmaCross
	car.crossGranted = false
	car.arcEndDist = route.dist[loopEnd - 1 + leg.arcEnd]
	table.insert(car.gates, { kind = "Hold", at = math.max(0, route.dist[loopEnd] - spacing) })
	if leg.kind == "Left" then
		table.insert(car.gates, { kind = "Cross", at = route.dist[loopEnd] })
	end
	self:_add(car)
	return true
end

-- A car already standing on its pad (an order car built in place): a leaver there goes.
function TrafficSim:parked(id: string, plot: Plot, space: number)
	local existing = self._cars[id]
	if existing ~= nil then
		self:_drop(existing)
	end
	self._plots[plot.id] = plot
	local car = {
		id = id,
		kind = "Customer",
		role = "Parked",
		state = "Parked",
		length = self._cfg.CarLength,
		plot = plot,
		space = space,
		side = sideOf(plot.id, space),
		s = 0,
		v = 0,
		seg = 1,
		gates = {} :: { Gate },
		gateIndex = 1,
	}
	self:_add(car)
	self:_park(car, true, nil) -- an outside call: fallback event, not counted
end

-- The car leaves its pad (false: unknown); a car still driving in is parked first.
function TrafficSim:depart(id: string): boolean
	local car = self._cars[id]
	if car == nil then
		return false
	end
	if car.state == "Lane" and car.role == "Arrival" then
		self:_park(car, true, nil)
	end
	if car.state == "Parked" then
		car.state = "WaitExit"
		car.waitSince = self._clock
		car.exitWaitStart = self._clock
		car.exitLeg = TrafficPath.exit(car.plot, car.space)
	end
	return true
end

-- An ambient car enters at the spawn and drives the loop once.
function TrafficSim:ambient(id: string): boolean
	local cfg = self._cfg
	if self._cars[id] ~= nil or self:_moving() >= cfg.MaxMovingCars - cfg.AmbientHeadroom then
		return false
	end
	local sigma0 = self:_spawnSigma(0, cfg.CarLength)
	if sigma0 == nil then
		return false
	end
	return self:ambientAtForTest(id, sigma0)
end

-- CM2-BUS: the bus enters at the spawn, drives the loop once and stops at every bus stop (in loop
-- order). False when traffic or the bus is off, or the moving cap leaves no ambient headroom.
function TrafficSim:bus(id: string): boolean
	local cfg = self._cfg
	if
		cfg.Enabled ~= true
		or cfg.Bus.Enabled ~= true
		or self._cars[id] ~= nil
		or self:_moving() >= cfg.MaxMovingCars - cfg.AmbientHeadroom
	then
		return false
	end
	local sigma0 = self:_spawnSigma(0, cfg.Bus.Length)
	if sigma0 == nil then
		return false
	end
	local samples: { Sample } = {}
	self:_appendLoop(samples, sigma0, TrafficPath.loop().length)
	local route = self:_route(samples, 1, #samples)
	local car = newLaneCar(id, "Bus", "Bus", route, 0, cfg.CruiseSpeed, cfg.Bus.Length)
	car.busStops = TrafficPath.busStops()
	car.busServed = 0
	self:_add(car)
	return true
end

-- An ambient car at loop distance `sigma`, at cruise speed.
function TrafficSim:ambientAtForTest(id: string, sigma: number): boolean
	if self._cars[id] ~= nil then
		return false
	end
	local samples: { Sample } = {}
	local length = TrafficPath.loop().length
	self:_appendLoop(samples, sigma, length)
	local route = self:_route(samples, 1, #samples)
	self:_add(newLaneCar(id, "Ambient", "Ambient", route, 0, self._cfg.CruiseSpeed, self._cfg.CarLength))
	return true
end

-- Puts a car that is driving in on its pad at once (not counted as a fallback).
function TrafficSim:forcePark(id: string): boolean
	local car = self._cars[id]
	if car == nil then
		return false
	end
	if car.state == "Lane" and car.role == "Arrival" then
		self:_park(car, true, nil)
		return true
	end
	return car.state == "Parked" or car.state == "WaitExit"
end

-- Forgets a car (its model is gone): frees its driveway and pad.
function TrafficSim:remove(id: string)
	local car = self._cars[id]
	if car ~= nil then
		self:_drop(car)
	end
end

function TrafficSim:pose(id: string): Pose?
	local car = self._cars[id]
	if car == nil then
		return nil
	end
	if car.state == "Lane" or car.state == "Dwell" then
		return routePose(car)
	end
	local pose = car.pose :: Pose
	return { x = pose.x, y = pose.y, z = pose.z, lookX = pose.lookX, lookZ = pose.lookZ }
end

-- True unless the car is known and driving (an unknown car counts as parked).
function TrafficSim:isParked(id: string): boolean
	local car = self._cars[id]
	return car == nil or car.state ~= "Lane"
end

-- No car stands on, waits on or drives to this pad.
function TrafficSim:padFree(plotId: string, space: number): boolean
	return self:_padFree(plotId, space, nil)
end

function TrafficSim:stats(): Stats
	local parked, ambient, buses = 0, 0, 0
	for _, car in pairs(self._cars) do
		if car.state == "Parked" or car.state == "WaitExit" then
			parked += 1
		end
		if car.kind == "Ambient" then
			ambient += 1
		elseif car.kind == "Bus" then
			buses += 1
		end
	end
	return {
		moving = self:_moving(),
		parked = parked,
		ambient = ambient,
		fallbacks = self._fallbacks,
		maxMoving = self._maxMoving,
		fallbackLog = table.clone(self._fallbackLog),
		buses = buses,
		busStops = self._busStops,
	}
end

function TrafficSim:snapshot(): { SnapshotEntry }
	local list: { SnapshotEntry } = {}
	for _, id in self:_ids() do
		local car = self._cars[id]
		local pose = self:pose(id) :: Pose
		table.insert(list, {
			id = id,
			kind = car.kind,
			state = car.state,
			plotId = if car.plot ~= nil then car.plot.id else nil,
			space = car.space,
			x = pose.x,
			z = pose.z,
		})
	end
	return list
end

-- Holds (or releases) both driveway sides of a plot, as if a car used them.
function TrafficSim:holdDrivewayForTest(plotId: string, held: boolean)
	for _, side in { "L", "R" } do
		local key = plotId .. side
		if held then
			self._driveways[key] = { id = TEST_HOLD_ID, kind = "In", committed = false }
		elseif self._driveways[key] ~= nil and self._driveways[key].id == TEST_HOLD_ID then
			self._driveways[key] = nil
		end
	end
end

return TrafficSim
