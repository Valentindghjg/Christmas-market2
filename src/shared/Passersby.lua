--!strict
-- Passers-by on the main-street sidewalks and around the square (CM2-PEDS, docs/plans/CM2-PEDS.md).
-- Pure and deterministic: nine fixed polylines (no pathfinding, no collisions), the walker count
-- by graphics quality, and the stepping and pose of one walker. The client script clones the
-- template figures and applies these numbers; nothing here touches the world or the economy.
local GameConfig = require(script.Parent.GameConfig)
local MapLayout = require(script.Parent.MapLayout)

local Passersby = {}

export type Point = { x: number, z: number }
export type Path = { id: string, points: { Point }, loop: boolean, y: number }
export type Walker = { pathId: string, distance: number, direction: number, pause: number }

local cachedPaths: { Path }? = nil

local function config()
	return GameConfig.Passersby
end

-- The pieces of [minX, maxX] left after removing every [from, to] range (west to east).
local function subtract(pieces: { { number } }, from: number, to: number): { { number } }
	local result: { { number } } = {}
	for _, piece in ipairs(pieces) do
		local lo, hi = piece[1], piece[2]
		if to <= lo or from >= hi then
			table.insert(result, piece)
		else
			if from > lo then
				table.insert(result, { lo, from })
			end
			if to < hi then
				table.insert(result, { to, hi })
			end
		end
	end
	return result
end

-- The free x ranges along the line z, at least MinPathLength long, west to east.
local function freeRanges(z: number): { { number } }
	local cfg = config()
	local pieces: { { number } } = { { -cfg.SpanX, cfg.SpanX } }
	for _, box in ipairs(MapLayout.keepOut()) do
		if box.id ~= "Road" and z >= box.minZ - cfg.Clearance and z <= box.maxZ + cfg.Clearance then
			pieces = subtract(pieces, box.minX - cfg.Clearance, box.maxX + cfg.Clearance)
		end
	end
	local kept: { { number } } = {}
	for _, piece in ipairs(pieces) do
		if piece[2] - piece[1] >= cfg.MinPathLength then
			table.insert(kept, piece)
		end
	end
	return kept
end

-- S1..S4 (south sidewalk, z = -SidewalkZ), N1..N4 (north), then the Square loop.
function Passersby.paths(): { Path }
	if cachedPaths ~= nil then
		return cachedPaths
	end
	local cfg = config()
	local list: { Path } = {}
	for _, side in ipairs({ { prefix = "S", z = -cfg.SidewalkZ }, { prefix = "N", z = cfg.SidewalkZ } }) do
		for index, piece in ipairs(freeRanges(side.z)) do
			table.insert(list, {
				id = side.prefix .. index,
				points = { { x = piece[1], z = side.z }, { x = piece[2], z = side.z } },
				loop = false,
				y = cfg.SidewalkY,
			})
		end
	end
	local points: { Point } = {}
	-- CM2-TRAFFIC Amendment 2: with road traffic on, the square loop stays north of the car ring.
	local corners = if GameConfig.Traffic.Enabled then cfg.Square.trafficPoints else cfg.Square.points
	for _, p in ipairs(corners) do
		table.insert(points, { x = p.x, z = p.z })
	end
	table.insert(list, { id = "Square", points = points, loop = true, y = cfg.Square.y })
	cachedPaths = list
	return list
end

local function edgeLength(a: Point, b: Point): number
	local dx, dz = b.x - a.x, b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

-- Polyline length; a loop adds its closing edge.
function Passersby.length(path: Path): number
	local points = path.points
	local total = 0
	for index = 1, #points - 1 do
		total += edgeLength(points[index], points[index + 1])
	end
	if path.loop and #points > 2 then
		total += edgeLength(points[#points], points[1])
	end
	return total
end

-- Walker count by graphics quality level (0 = Automatic).
function Passersby.countFor(qualityLevel: number): number
	local cfg = config()
	if qualityLevel >= 1 and qualityLevel < cfg.LowQualityBelow then
		return cfg.LowQualityCount
	end
	return cfg.MaxCount
end

-- The path ids of the first `count` walkers.
function Passersby.assign(count: number): { string }
	local order = config().Order
	local result: { string } = {}
	for index = 1, math.clamp(count, 0, #order) do
		table.insert(result, order[index])
	end
	return result
end

function Passersby.start(index: number, path: Path): Walker
	return {
		pathId = path.id,
		distance = Passersby.length(path) * ((index * 0.37) % 1),
		direction = index % 2 == 0 and -1 or 1,
		pause = 0,
	}
end

-- Advances `w` by dt seconds (mutates and returns it). Open paths pause at both ends.
function Passersby.step(w: Walker, path: Path, dt: number): Walker
	local cfg = config()
	if w.pause > 0 then
		w.pause = math.max(0, w.pause - dt)
		return w
	end
	local length = Passersby.length(path)
	if path.loop then
		w.distance = (w.distance + cfg.WalkSpeed * dt) % length
		return w
	end
	local distance = w.distance + w.direction * cfg.WalkSpeed * dt
	if distance <= 0 then
		w.distance = 0
		w.direction = -w.direction
		w.pause = cfg.EndPauseSeconds
	elseif distance >= length then
		w.distance = length
		w.direction = -w.direction
		w.pause = cfg.EndPauseSeconds
	else
		w.distance = distance
	end
	return w
end

-- x, z, the unit heading (hx, hz) in the direction of travel, and whether the walker walks.
function Passersby.pose(w: Walker, path: Path): (number, number, number, number, boolean)
	local points = path.points
	local edges = if path.loop and #points > 2 then #points else #points - 1
	local remaining = math.max(0, w.distance)
	local ax, az, hx, hz = points[1].x, points[1].z, 1, 0
	for index = 1, edges do
		local a = points[index]
		local b = points[index % #points + 1]
		local length = edgeLength(a, b)
		if length > 0 then
			hx, hz = (b.x - a.x) / length, (b.z - a.z) / length
			ax, az = a.x, a.z
			if remaining <= length or index == edges then
				ax, az = a.x + hx * math.min(remaining, length), a.z + hz * math.min(remaining, length)
				break
			end
			remaining -= length
		end
	end
	if not path.loop and w.direction < 0 then
		hx, hz = -hx, -hz
	end
	return ax, az, hx, hz, w.pause <= 0
end

return Passersby
