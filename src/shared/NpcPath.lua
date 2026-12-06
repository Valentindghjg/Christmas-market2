--!strict
-- Walking routes of customer NPCs (CM2-N1, docs/archive/plans/CM2-N1.md). Pure and deterministic:
-- every point is in the lot frame (x from the plot centre, z the depth toward the road), and
-- the obstacles are the known keep-clear boxes, so no navmesh is needed and routes are
-- headless-testable. toWorld/fromWorld mirror plots north of the road (Stocking.facing).
local GameConfig = require(script.Parent.GameConfig)
local HqFrame = require(script.Parent.HqFrame) -- CM2-32/33b; CM2-LAYOUTFREE-b: the fixture layout
local LotArt = require(script.Parent.LotArt)
local Stocking = require(script.Parent.Stocking)

local NpcPath = {}

export type Point = { x: number, z: number }
export type Box = { id: string?, minX: number, maxX: number, minZ: number, maxZ: number }

local PUSH_MARGIN = 0.01
local SHRINK = 0.01
local MAX_PUSH_PASSES = 3

local function config()
	return GameConfig.Customers.Npc
end

local function finite(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function point(x: number, z: number): Point
	return { x = x, z = z }
end

local function carPark()
	return GameConfig.Placement.CarPark
end

-- The customer's car door beside parking space `space` (outside the front fence, CM2-LOTLAY).
function NpcPath.door(space: number): Point
	local park = carPark()
	return point(park.X[space] + park.DoorOffsetX, park.DoorDepth)
end

-- The centre of parking space `space` (where the car stands).
function NpcPath.parkingSpot(space: number): Point
	local park = carPark()
	return point(park.X[space], park.Depth)
end

-- The pad of parking space `space` as a lot-frame box (id "Pad<space>").
function NpcPath.parkingPad(space: number): Box
	local park = carPark()
	local spot = NpcPath.parkingSpot(space)
	return {
		id = "Pad" .. space,
		minX = spot.x - park.PadWidth / 2,
		maxX = spot.x + park.PadWidth / 2,
		minZ = spot.z - park.PadLength / 2,
		maxZ = spot.z + park.PadLength / 2,
	}
end

-- The entry point inside the gate for parking space `space`.
function NpcPath.aisle(space: number): Point
	return point(config().Path.EntryX[space], config().Path.EntryDepth)
end

-- CM2-LAYOUTFREE-b: the fixture id of checkout station `station` (nil = station 1).
local function stationId(station: number?): string
	return GameConfig.HqMove.StationIds[station or 1]
end

-- The counter box and queue slots of checkout station `station` (nil/1 = station 1, CM2-G9d-b).
local function stationPath(station: number?): { Counter: any, QueueSlots: any }
	local path = config().Path
	if station == nil or station == 1 then
		return { Counter = path.Counter, QueueSlots = path.QueueSlots }
	end
	local extra = path.ExtraStations[station :: number]
	if extra == nil then
		error("unknown checkout station")
	end
	return { Counter = extra.Counter, QueueSlots = extra.QueueSlots }
end

-- Queue slot `index` (1 = at the counter) of checkout station `station` (default 1), in the
-- station's frame of the layout `hq` (CM2-32/33b, CM2-LAYOUTFREE-b; nil = the default frame).
function NpcPath.queueSlot(index: number, station: number?, hq: HqFrame.Layout?): Point
	local slot = stationPath(station).QueueSlots[index]
	local x, z = HqFrame.memberPoint(hq, stationId(station), slot.x, slot.z)
	return point(x, z)
end

-- Where the cashier stands behind the counter of station `station` (CM2-N2, CM2-25/26, CM2-G9d-b),
-- in the station's frame of the layout `hq` (CM2-32/33b, CM2-LAYOUTFREE-b).
function NpcPath.staffPoint(station: number?, hq: HqFrame.Layout?): Point
	local counter = stationPath(station).Counter
	local x, z =
		HqFrame.memberPoint(hq, stationId(station), (counter.minX + counter.maxX) / 2, config().Path.StaffDepth)
	return point(x, z)
end

-- The counter body of checkout station `station` (default 1) as a lot-frame box (CM2-G9d-b), in the
-- station's frame of the layout `hq` (CM2-32/33b, CM2-LAYOUTFREE-b).
function NpcPath.counterBox(station: number?, hq: HqFrame.Layout?): Box
	local counter = stationPath(station).Counter
	local box = HqFrame.memberBox(
		hq,
		stationId(station),
		{ minX = counter.minX, maxX = counter.maxX, minZ = counter.minZ, maxZ = counter.maxZ }
	)
	return { minX = box.minX, maxX = box.maxX, minZ = box.minZ, maxZ = box.maxZ }
end

-- CM2-CHECKOUTCARRY: index into the counter pickup tables (clamped 1..4, non-finite -> 1).
local function counterIndex(space: number): number
	if not finite(space) then
		return 1
	end
	return math.clamp(math.floor(space), 1, 4)
end

-- The spot next to the counter where the uncarried tree of parking space `space` waits, in the
-- Checkout frame of the layout `hq` (CM2-32/33b Amendment 2 B3, CM2-LAYOUTFREE-b; nil = the default frame).
function NpcPath.counterSpot(space: number, hq: HqFrame.Layout?): Point
	local spot = GameConfig.Customers.CounterPickup.Spots[counterIndex(space)]
	local x, z = HqFrame.memberPoint(hq, "Checkout", spot.x, spot.z)
	return point(x, z)
end

-- Where staff stand to pick up the tree on counter spot `space`, in the Checkout frame of the
-- layout `hq` (CM2-32/33b Amendment 2 B3, CM2-LAYOUTFREE-b).
function NpcPath.counterApproach(space: number, hq: HqFrame.Layout?): Point
	local spot = GameConfig.Customers.CounterPickup.Approach[counterIndex(space)]
	local x, z = HqFrame.memberPoint(hq, "Checkout", spot.x, spot.z)
	return point(x, z)
end

-- Horizontal distance from `p` to the counter body box (0 inside), in the Checkout frame of the
-- layout `hq` (CM2-32/33b Amendment 2 B3: the box of `counterBox(1, hq)`).
function NpcPath.counterGap(p: Point, hq: HqFrame.Layout?): number
	local counter = NpcPath.counterBox(1, hq)
	local dx = math.max(counter.minX - p.x, 0, p.x - counter.maxX)
	local dz = math.max(counter.minZ - p.z, 0, p.z - counter.maxZ)
	return math.sqrt(dx * dx + dz * dz)
end

local function inflate(box, id: string, clearance: number): Box
	return {
		id = id,
		minX = box.minX - clearance,
		maxX = box.maxX + clearance,
		minZ = box.minZ - clearance,
		maxZ = box.maxZ + clearance,
	}
end

-- The raw boxes of the front fence beside the gate, per side from the lot corner post to the gate
-- post's inner edge (CM2-LOTLAY); the router inflates them.
function NpcPath.gateFences(): { Box }
	local half = GameConfig.Placement.LotHalfWidth
	local zf = GameConfig.Placement.LotHalfDepth + LotArt.FENCE_OFFSET
	local posts = LotArt.gatePostBoxes()
	local outer = half + LotArt.FENCE_OFFSET + LotArt.PIECE_HALF
	return {
		{
			id = "FenceLeft",
			minX = -outer,
			maxX = posts[1].maxX,
			minZ = zf - LotArt.PIECE_HALF,
			maxZ = posts[1].maxZ,
		},
		{
			id = "FenceRight",
			minX = posts[2].minX,
			maxX = outer,
			minZ = zf - LotArt.PIECE_HALF,
			maxZ = posts[2].maxZ,
		},
	}
end

-- The sales stand, the receiving bays and the netting machine inflated by Clearance, the counter by
-- CounterClearance (Fix round 1), then the two gate fences by Clearance, in the order Stand,
-- Counter, Bays, Netting (CM2-NET1), FenceLeft, FenceRight, then the counters of stations 2 and 3 by
-- CounterClearance (Counter2, Counter3; CM2-G9d-b). `stations` (default 3) is the number of built
-- checkout stations: Counter2 only when it is >= 2, Counter3 only when it is >= 3 (Amendment 1 A3).
-- CM2-32/33b: Stand and the counters stand in the HQ frame `hq` (turned before inflating).
-- CM2-LAYOUTFREE-b: `hq` is the fixture layout; Stand, each counter and the Netting stand in their
-- own frames; Bays and the fences stay fixed.
function NpcPath.obstacles(stations: number?, hq: HqFrame.Layout?): { Box }
	local built = stations or 3
	local clearance = config().Clearance
	local byId = {}
	for _, box in ipairs(GameConfig.Placement.KeepClear) do
		byId[box.id] = box
	end
	local list = {
		inflate(HqFrame.memberBox(hq, "Stand", byId.Stand), "Stand", clearance),
		inflate(NpcPath.counterBox(1, hq), "Counter", config().CounterClearance),
		inflate(byId.Bays, "Bays", clearance),
		inflate(HqFrame.memberBox(hq, "Netting", byId.Netting), "Netting", clearance),
	}
	for _, fence in ipairs(NpcPath.gateFences()) do
		table.insert(list, inflate(fence, fence.id :: string, clearance))
	end
	if built >= 2 then
		table.insert(list, inflate(NpcPath.counterBox(2, hq), "Counter2", config().CounterClearance))
	end
	if built >= 3 then
		table.insert(list, inflate(NpcPath.counterBox(3, hq), "Counter3", config().CounterClearance))
	end
	return list
end

-- Where a browsing customer may not stand (CM2-BROWSE): every KeepClear box (in its order) and
-- the netting zone (id "Netting"), each inflated by Clearance. CM2-32/33b: the group boxes in the
-- HQ frame `hq`. CM2-LAYOUTFREE-b: each fixture in its own frame, the zone in the Netting frame.
function NpcPath.browseKeepOut(hq: HqFrame.Layout?): { Box }
	local clearance = config().Clearance
	local list = {}
	for _, box in ipairs(HqFrame.keepClear(hq)) do
		table.insert(list, inflate(box, box.id :: string, clearance))
	end
	table.insert(list, inflate(HqFrame.memberBox(hq, "Netting", config().BrowseNettingZone), "Netting", clearance))
	return list
end

local function strictlyInside(p: Point, box: Box): boolean
	return p.x > box.minX and p.x < box.maxX and p.z > box.minZ and p.z < box.maxZ
end

-- Liang-Barsky: the length of segment a-b inside the box.
local function clippedLength(a: Point, b: Point, box: Box): number
	local dx, dz = b.x - a.x, b.z - a.z
	local t0, t1 = 0, 1
	local ps = { -dx, dx, -dz, dz }
	local qs = { a.x - box.minX, box.maxX - a.x, a.z - box.minZ, box.maxZ - a.z }
	for index = 1, 4 do
		local p, q = ps[index], qs[index]
		if p == 0 then
			if q < 0 then
				return 0
			end
		else
			local t = q / p
			if p < 0 then
				t0 = math.max(t0, t)
			else
				t1 = math.min(t1, t)
			end
			if t0 > t1 then
				return 0
			end
		end
	end
	return (t1 - t0) * math.sqrt(dx * dx + dz * dz)
end

-- False when the segment runs through any box (each shrunk by 0.01 per side).
function NpcPath.segmentClear(a: Point, b: Point, boxes: { Box }): boolean
	for _, box in ipairs(boxes) do
		local shrunk = {
			minX = box.minX + SHRINK,
			maxX = box.maxX - SHRINK,
			minZ = box.minZ + SHRINK,
			maxZ = box.maxZ - SHRINK,
		}
		if clippedLength(a, b, shrunk) > 0 then
			return false
		end
	end
	return true
end

function NpcPath.inLot(p: Point, level: number): boolean
	local placement = GameConfig.Placement
	local backDepth = placement.LotHalfDepth + placement.BackDepthPerLevel * level
	return math.abs(p.x) <= placement.LotHalfWidth and p.z >= -backDepth and p.z <= placement.LotHalfDepth
end

-- The area the router may walk: the lot plus the front apron outside the gate (CM2-LOTLAY).
function NpcPath.inWalkArea(p: Point, level: number): boolean
	local placement = GameConfig.Placement
	local backDepth = placement.LotHalfDepth + placement.BackDepthPerLevel * level
	return math.abs(p.x) <= placement.LotHalfWidth
		and p.z >= -backDepth
		and p.z <= placement.LotHalfDepth + placement.FrontApronDepth
end

function NpcPath.distance(a: Point, b: Point): number
	local dx, dz = b.x - a.x, b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

-- Moves a point that lies strictly inside a box to that box's nearest edge + 0.01
-- (ties in the order minX, maxX, minZ, maxZ); at most MAX_PUSH_PASSES passes.
local function pushOut(p: Point, boxes: { Box }): Point
	local current = point(p.x, p.z)
	for _ = 1, MAX_PUSH_PASSES do
		local moved = false
		for _, box in ipairs(boxes) do
			if strictlyInside(current, box) then
				local candidates = {
					{ current.x - box.minX, point(box.minX - PUSH_MARGIN, current.z) },
					{ box.maxX - current.x, point(box.maxX + PUSH_MARGIN, current.z) },
					{ current.z - box.minZ, point(current.x, box.minZ - PUSH_MARGIN) },
					{ box.maxZ - current.z, point(current.x, box.maxZ + PUSH_MARGIN) },
				}
				local best = candidates[1]
				for index = 2, 4 do
					if candidates[index][1] < best[1] then
						best = candidates[index]
					end
				end
				current = best[2]
				moved = true
			end
		end
		if not moved then
			break
		end
	end
	return current
end

-- The waypoints from `from` to `to` around the obstacles, ending with `to` (after it was
-- pushed out of any obstacle). Dijkstra over the box corners; ties go to the lower node index.
-- When `from` lay inside an obstacle, the route first walks out to the pushed start (Fix round 1).
-- `stations` (default 3) is the number of built checkout stations (CM2-G9d-b Amendment 1 A3).
-- Returns the points and whether a route was found (CM2-32/33b).
local function solve(
	from: Point,
	to: Point,
	level: number,
	stations: number?,
	hq: HqFrame.Layout?
): ({ Point }, boolean)
	local boxes = NpcPath.obstacles(stations, hq)
	local start = pushOut(from, boxes)
	local goal = pushOut(to, boxes)
	local startMoved = start.x ~= from.x or start.z ~= from.z
	if NpcPath.segmentClear(start, goal, boxes) then
		if startMoved then
			return { start, goal }, true
		end
		return { goal }, true
	end
	local nodes: { Point } = {}
	for boxIndex, box in ipairs(boxes) do
		for _, corner in ipairs({
			point(box.minX, box.minZ),
			point(box.maxX, box.minZ),
			point(box.maxX, box.maxZ),
			point(box.minX, box.maxZ),
		}) do
			local blocked = not NpcPath.inWalkArea(corner, level)
			if not blocked then
				for otherIndex, other in ipairs(boxes) do
					if otherIndex ~= boxIndex and strictlyInside(corner, other) then
						blocked = true
						break
					end
				end
			end
			if not blocked then
				table.insert(nodes, corner)
			end
		end
	end
	table.insert(nodes, start)
	local startIndex = #nodes
	table.insert(nodes, goal)
	local goalIndex = #nodes

	local count = #nodes
	local dist: { number } = {}
	local previous: { [number]: number } = {}
	local done: { boolean } = {}
	for index = 1, count do
		dist[index] = math.huge
		done[index] = false
	end
	dist[startIndex] = 0
	while true do
		local current: number? = nil
		for index = 1, count do
			if not done[index] and dist[index] < math.huge and (current == nil or dist[index] < dist[current]) then
				current = index
			end
		end
		if current == nil or current == goalIndex then
			break
		end
		local at = current :: number
		done[at] = true
		for index = 1, count do
			if not done[index] and index ~= at and NpcPath.segmentClear(nodes[at], nodes[index], boxes) then
				local candidate = dist[at] + NpcPath.distance(nodes[at], nodes[index])
				if candidate < dist[index] then
					dist[index] = candidate
					previous[index] = at
				end
			end
		end
	end
	local points: { Point } = {}
	if startMoved then
		table.insert(points, start)
	end
	if dist[goalIndex] == math.huge then
		table.insert(points, goal)
		return points, false
	end
	local reversed: { Point } = {}
	local cursor: number? = goalIndex
	while cursor ~= nil and cursor ~= startIndex do
		table.insert(reversed, nodes[cursor])
		cursor = previous[cursor]
	end
	for index = #reversed, 1, -1 do
		table.insert(points, reversed[index])
	end
	return points, true
end

-- The waypoints of `solve`; `hq` (CM2-32/33b) is the HQ frame (nil = the default frame).
function NpcPath.route(from: Point, to: Point, level: number, stations: number?, hq: HqFrame.Layout?): { Point }
	local points = solve(from, to, level, stations, hq)
	return points
end

-- CM2-32/33b (H5): true when the direct segment is clear or the router reaches the goal.
function NpcPath.routeFound(from: Point, to: Point, level: number, stations: number?, hq: HqFrame.Layout?): boolean
	local _, found = solve(from, to, level, stations, hq)
	return found
end

-- Where a customer stands to pick up a tree: beside it, inside the lot and outside every
-- obstacle; else the tree centre. nil without a numeric position.
function NpcPath.approach(tree, level: number, hq: HqFrame.Layout?): Point?
	if type(tree) ~= "table" or not finite(tree.x) or not finite(tree.z) then
		return nil
	end
	local d = Stocking.radius(tree.sizeId) + config().Path.ApproachGap
	local boxes = NpcPath.obstacles(nil, hq)
	for _, candidate in ipairs({
		point(tree.x, tree.z + d),
		point(tree.x, tree.z - d),
		point(tree.x + d, tree.z),
		point(tree.x - d, tree.z),
	}) do
		local clear = NpcPath.inLot(candidate, level)
		if clear then
			for _, box in ipairs(boxes) do
				if strictlyInside(candidate, box) then
					clear = false
					break
				end
			end
		end
		if clear then
			return candidate
		end
	end
	return point(tree.x, tree.z)
end

-- Where a browsing customer looks at a tree (CM2-BROWSE): the candidates of `approach`, the
-- first inside the lot and outside every obstacle and browse keep-out box; nil when none is
-- valid (no centre fallback) or the tree has no numeric position.
function NpcPath.browseSpot(tree, level: number, hq: HqFrame.Layout?): Point?
	if type(tree) ~= "table" or not finite(tree.x) or not finite(tree.z) then
		return nil
	end
	local d = Stocking.radius(tree.sizeId) + config().Path.ApproachGap
	local boxes = NpcPath.obstacles(nil, hq)
	for _, box in ipairs(NpcPath.browseKeepOut(hq)) do
		table.insert(boxes, box)
	end
	for _, candidate in ipairs({
		point(tree.x, tree.z + d),
		point(tree.x, tree.z - d),
		point(tree.x + d, tree.z),
		point(tree.x - d, tree.z),
	}) do
		if NpcPath.inLot(candidate, level) then
			local clear = true
			for _, box in ipairs(boxes) do
				if strictlyInside(candidate, box) then
					clear = false
					break
				end
			end
			if clear then
				return candidate
			end
		end
	end
	return nil
end

-- Lot frame -> world X/Z for a plot centred at c ({x, z}).
function NpcPath.toWorld(c: Point, p: Point): Point
	return point(c.x + p.x, c.z + Stocking.facing(c.z) * p.z)
end

-- World X/Z -> lot frame for a plot centred at c ({x, z}).
function NpcPath.fromWorld(c: Point, x: number, z: number): Point
	return point(x - c.x, (z - c.z) * Stocking.facing(c.z))
end

return NpcPath
