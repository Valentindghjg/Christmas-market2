--!strict
-- Road traffic geometry (CM2-TRAFFIC, docs/plans/CM2-TRAFFIC.md): the car loop (east lane from the
-- spawn, round the village tree, west lane back to the spawn) and the legs between a lane and a
-- parking space. Pure maths, no Roblox types; TrafficSim drives cars along these samples.
-- World frame: y up, road along X; lot frame (lx, depth): world x = cx + lx, z = cz + facing * depth.
-- Keep right: eastbound z +LaneZ, westbound z -LaneZ. A plot's near lane is at depth |cz| - LaneZ,
-- its far lane at |cz| + LaneZ; plots 4-6 (facing -1) turn right in from the near (east) lane,
-- plots 1-3 (facing 1) turn left in from the far (east) lane. Every exit backs out onto the near lane.
local GameConfig = require(script.Parent.GameConfig)

local TrafficPath = {}

export type Plot = { id: string, cx: number, cz: number, facing: number, padY: number }
export type Pose = { x: number, y: number, z: number, lookX: number, lookZ: number }
export type Sample = {
	x: number,
	y: number,
	z: number,
	lookX: number,
	lookZ: number,
	speed: number,
	sigma: number?,
}
export type Loop = { samples: { Sample }, length: number }
export type Arrival = {
	samples: { Sample },
	kind: string, -- "Right" | "Left"
	sigmaT: number,
	sigmaCross: number?,
	arcEnd: number,
}
export type Exit = { samples: { Sample }, sigmaMerge: number }
export type Point = { x: number, z: number }
-- CM2-BUS: a bus stop on a lane; `facing` is the facing of the plots it serves, `door` the bus door
-- and `sidewalk` the sidewalk point beside it (world x/z).
export type BusStop = {
	id: string,
	sigma: number,
	x: number,
	z: number,
	lookX: number,
	facing: number,
	door: Point,
	sidewalk: Point,
}

local ROAD_Y = 0.35 -- VehicleArt.ROAD_TOP (TrafficPath requires GameConfig only)
-- CM2-PARK Amendment 1: the leg height by lot depth; CarPark_DriveL/R top 0.80 (depth 46..59).
local DRIVE_Y = 0.80
local DRIVE_START = 58.5
local DRIVE_END = 46
local PAD_START = 45.5

local function cfg()
	return GameConfig.Traffic
end

local function carPark()
	return GameConfig.Placement.CarPark
end

local cachedLoop: Loop? = nil

-- Appends the samples of one straight segment (its start sample only on an empty list). A shared
-- boundary sample keeps the lower of the two speeds.
local function addLine(
	list: { Sample },
	ax: number,
	az: number,
	bx: number,
	bz: number,
	speed: number,
	sigma0: number
): number
	local dx, dz = bx - ax, bz - az
	local length = math.sqrt(dx * dx + dz * dz)
	local n = math.max(1, math.ceil(length / cfg().SampleStep - 1e-9))
	local lx, lz = dx / length, dz / length
	local first = 0
	if #list > 0 then
		first = 1
		local last = list[#list]
		last.speed = math.min(last.speed, speed)
	end
	for i = first, n do
		local t = i / n
		table.insert(list, {
			x = ax + dx * t,
			y = ROAD_Y,
			z = az + dz * t,
			lookX = lx,
			lookZ = lz,
			speed = speed,
			sigma = sigma0 + length * t,
		})
	end
	return sigma0 + length
end

-- Appends an arc round (cx, cz) from angle a0 to a1 (radians, atan2(z, x) convention).
local function addArc(
	list: { Sample },
	cx: number,
	cz: number,
	r: number,
	a0: number,
	a1: number,
	speed: number,
	sigma0: number
): number
	local length = r * math.abs(a1 - a0)
	local n = math.max(1, math.ceil(length / cfg().SampleStep - 1e-9))
	local dir = if a1 < a0 then -1 else 1
	local last = list[#list]
	last.speed = math.min(last.speed, speed)
	for i = 1, n do
		local t = i / n
		local a = a0 + (a1 - a0) * t
		table.insert(list, {
			x = cx + r * math.cos(a),
			y = ROAD_Y,
			z = cz + r * math.sin(a),
			lookX = -dir * math.sin(a),
			lookZ = dir * math.cos(a),
			speed = speed,
			sigma = sigma0 + length * t,
		})
	end
	return sigma0 + length
end

-- The loop: east lane, tangent onto the ring round the village tree, the arc with falling angle,
-- tangent off, west lane back to SpawnX. Cached; every sample carries sigma.
function TrafficPath.loop(): Loop
	if cachedLoop ~= nil then
		return cachedLoop
	end
	local c = cfg()
	local lane, r = c.LaneZ, c.RingRadius
	local cx, cz = c.RingCenterX, 0
	local jx = c.RingJoinX
	local dx, dz = jx - cx, lane - cz
	local a = math.atan2(dz, dx) - math.acos(r / math.sqrt(dx * dx + dz * dz))
	local list: { Sample } = {}
	local sigma = addLine(list, c.SpawnX, lane, jx, lane, c.CruiseSpeed, 0)
	sigma = addLine(list, jx, lane, cx + r * math.cos(a), cz + r * math.sin(a), c.RingSpeed, sigma)
	sigma = addArc(list, cx, cz, r, a, -a, c.RingSpeed, sigma)
	sigma = addLine(list, cx + r * math.cos(-a), cz + r * math.sin(-a), jx, -lane, c.RingSpeed, sigma)
	sigma = addLine(list, jx, -lane, c.SpawnX, -lane, c.CruiseSpeed, sigma)
	cachedLoop = { samples = list, length = sigma }
	return cachedLoop :: Loop
end

-- Loop distance of world x on the east lane (negative behind the spawn: the spawn queue).
function TrafficPath.sigmaE(x: number): number
	return x - cfg().SpawnX
end

-- Loop distance of world x on the west lane.
function TrafficPath.sigmaW(x: number): number
	return TrafficPath.loop().length - (x - cfg().SpawnX)
end

-- Leg height at lot depth d (CM2-PARK Amendment 1): road, ramp onto the drive slab, the slab, the pad.
local function legY(depth: number, padY: number): number
	if depth >= cfg().StraightDepth then
		return ROAD_Y
	elseif depth >= DRIVE_START then
		local t = (cfg().StraightDepth - depth) / (cfg().StraightDepth - DRIVE_START)
		return ROAD_Y + (DRIVE_Y - ROAD_Y) * t
	elseif depth >= DRIVE_END then
		return DRIVE_Y
	elseif depth >= PAD_START then
		local t = (DRIVE_END - depth) / (DRIVE_END - PAD_START)
		return DRIVE_Y + (padY - DRIVE_Y) * t
	end
	return padY
end

-- A lot-frame sample (lx, depth, motion direction mx/md) as a world sample; `reverse` turns the nose
-- against the motion.
local function legSample(
	plot: Plot,
	lx: number,
	depth: number,
	mx: number,
	md: number,
	speed: number,
	reverse: boolean
): Sample
	local f = plot.facing
	local sign = if reverse then -1 else 1
	return {
		x = plot.cx + lx,
		y = legY(depth, plot.padY),
		z = plot.cz + f * depth,
		lookX = sign * mx,
		lookZ = sign * f * md,
		speed = speed,
	}
end

-- The forward arrival leg in the lot frame: arc from T (on a lane, heading `dir` in lot x) round
-- (X - dir * r, StraightDepth) to (X, StraightDepth), then the straight to the pad. Returns the
-- samples and the index of (X, StraightDepth).
local function forwardLeg(plot: Plot, space: number, dir: number, r: number): ({ Sample }, number)
	local c = cfg()
	local park = carPark()
	local x = park.X[space]
	local centerX = x - dir * r
	local list: { Sample } = {}
	local arcLength = r * math.pi / 2
	local n = math.max(1, math.ceil(arcLength / c.SampleStep - 1e-9))
	for i = 0, n do
		local phi = (math.pi / 2) * i / n
		table.insert(
			list,
			legSample(
				plot,
				centerX + dir * r * math.sin(phi),
				c.StraightDepth + r * math.cos(phi),
				dir * math.cos(phi),
				-math.sin(phi),
				c.TurnSpeed,
				false
			)
		)
	end
	local arcEnd = #list
	local straight = c.StraightDepth - park.Depth
	local m = math.max(1, math.ceil(straight / c.SampleStep - 1e-9))
	for i = 1, m do
		local depth = c.StraightDepth - straight * i / m
		table.insert(list, legSample(plot, x, depth, 0, -1, c.ParkSpeed, false))
	end
	list[arcEnd].speed = math.min(c.TurnSpeed, c.ParkSpeed)
	return list, arcEnd
end

-- The direction of a plot's near lane in world x (= lot x): -facing.
local function nearDirection(plot: Plot): number
	return -plot.facing
end

-- The arrival leg of `space` on `plot`: Right (near lane, plots facing -1) or Left (far lane,
-- plots facing 1); sigmaT is T on the loop, sigmaCross where a Left leg crosses the near lane.
function TrafficPath.arrival(plot: Plot, space: number): Arrival
	local c = cfg()
	local x = carPark().X[space]
	if plot.facing == -1 then
		local dn = nearDirection(plot)
		local samples, arcEnd = forwardLeg(plot, space, dn, c.RightTurnRadius)
		return {
			samples = samples,
			kind = "Right",
			sigmaT = TrafficPath.sigmaE(plot.cx + x - dn * c.RightTurnRadius),
			sigmaCross = nil,
			arcEnd = arcEnd,
		}
	end
	local samples, arcEnd = forwardLeg(plot, space, 1, c.LeftTurnRadius)
	return {
		samples = samples,
		kind = "Left",
		sigmaT = TrafficPath.sigmaE(plot.cx + x - c.LeftTurnRadius),
		sigmaCross = TrafficPath.sigmaW(plot.cx + x),
		arcEnd = arcEnd,
	}
end

-- The exit leg of `space`: the right leg reversed (backing out from the pad to T on the near lane,
-- nose toward the near lane's direction at the end); sigmaMerge is T on the near lane.
function TrafficPath.exit(plot: Plot, space: number): Exit
	local c = cfg()
	local dn = nearDirection(plot)
	local forward = forwardLeg(plot, space, dn, c.RightTurnRadius)
	local samples: { Sample } = {}
	for i = #forward, 1, -1 do
		local s = forward[i]
		table.insert(samples, {
			x = s.x,
			y = s.y,
			z = s.z,
			lookX = s.lookX,
			lookZ = s.lookZ,
			speed = c.ReverseSpeed,
		})
	end
	local xm = plot.cx + carPark().X[space] - dn * c.RightTurnRadius
	local sigmaMerge = if plot.facing == -1 then TrafficPath.sigmaE(xm) else TrafficPath.sigmaW(xm)
	return { samples = samples, sigmaMerge = sigmaMerge }
end

-- The parked pose of `space` (WorldService.parkedAt): nose into the lot.
function TrafficPath.parkedPose(plot: Plot, space: number): Pose
	local park = carPark()
	return {
		x = plot.cx + park.X[space],
		y = plot.padY,
		z = plot.cz + plot.facing * park.Depth,
		lookX = 0,
		lookZ = -plot.facing,
	}
end

-- CM2-BUS: the two bus stops, eastbound `E` (serves the plots facing -1) and westbound `W` (facing
-- 1), in loop order. Cached.
local cachedStops: { BusStop }? = nil

function TrafficPath.busStops(): { BusStop }
	if cachedStops ~= nil then
		return cachedStops
	end
	local c = cfg()
	local bus = c.Bus
	local sidewalk = GameConfig.Passersby.SidewalkZ
	local function stop(id: string, x: number, lane: number, lookX: number, facing: number, sigma: number): BusStop
		local side = if lane > 0 then 1 else -1
		local door = { x = x + lookX * bus.DoorForward, z = lane + side * bus.DoorSide }
		return {
			id = id,
			sigma = sigma,
			x = x,
			z = lane,
			lookX = lookX,
			facing = facing,
			door = door,
			sidewalk = { x = door.x, z = side * sidewalk },
		}
	end
	local list = {
		stop("E", bus.StopXE, c.LaneZ, 1, -1, TrafficPath.sigmaE(bus.StopXE)),
		stop("W", bus.StopXW, -c.LaneZ, -1, 1, TrafficPath.sigmaW(bus.StopXW)),
	}
	table.sort(list, function(a, b)
		return a.sigma < b.sigma
	end)
	cachedStops = list
	return list
end

-- The four corners of the vehicle rectangle at `pose`: `length` x 2 `halfWidth` (default the car,
-- CarLength x 2 CarHalfWidth).
function TrafficPath.corners(pose: Pose, length: number?, halfWidth: number?): { Point }
	local c = cfg()
	local norm = math.sqrt(pose.lookX * pose.lookX + pose.lookZ * pose.lookZ)
	local fx, fz = pose.lookX / norm, pose.lookZ / norm
	local rx, rz = -fz, fx
	local half, side = (length or c.CarLength) / 2, halfWidth or c.CarHalfWidth
	return {
		{ x = pose.x + fx * half + rx * side, z = pose.z + fz * half + rz * side },
		{ x = pose.x + fx * half - rx * side, z = pose.z + fz * half - rz * side },
		{ x = pose.x - fx * half - rx * side, z = pose.z - fz * half - rz * side },
		{ x = pose.x - fx * half + rx * side, z = pose.z - fz * half + rz * side },
	}
end

return TrafficPath
