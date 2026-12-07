--!strict
-- Stocking spot rules (CM2-G14, docs/archive/plans/CM2-G14.md), shared by the client preview and the
-- server. Positions use the lot frame: x is the offset from the plot centre, z the depth toward
-- the road (+ = toward the road). Each tree is a circle with radius FootprintRadius[size].
-- CM2-HOTFIX5: trees test decor by its base and the canopy radius
local DecorFootprint = require(script.Parent.DecorFootprint) -- CM2-DECO3
local GameConfig = require(script.Parent.GameConfig)
local HqFrame = require(script.Parent.HqFrame) -- CM2-32/33b

local Stocking = {}

export type Tree = { x: number, z: number, sizeId: string }
export type Position = { x: number, z: number }
-- breakArea (CM2-25/26): the centre of the staff break area; trees may not stand in it.
-- CM2-HOTFIX5: decor boxes carry a tree-clearance base; KeepClear and break-area boxes have none.
export type Box = DecorFootprint.Box
-- decor (CM2-DECO3): the footprint boxes of the placed decor; trees may not reach into them.
-- hq (CM2-32/33b): the HQ frame; nil = the default frame.
export type LayoutInput = {
	lotExpansion: number,
	trees: { Tree },
	breakArea: Position?,
	decor: { Box }?,
	hq: HqFrame.Placement?,
}

-- Error codes of stocking actions and the localization key that explains each one.
Stocking.ErrorKeys = {
	OutsideLot = "stockOutsideLot",
	KeepClear = "stockKeepClear",
	TooClose = "stockTooClose",
	NotEnoughTrees = "stockNotEnough",
	PlacementLimit = "stockPlacementLimit",
	BayChanged = "stockBayChanged",
	HandsFull = "handsFull",
	Reserved = "stockReserved",
	NoFreeBay = "stockNoBay",
	StorageFull = "storageFull",
	UnknownPlacement = "stockUnknownTree",
	RateLimited = "saveErrorRateLimited",
	ConnectionError = "connectionError",
} :: { [string]: string }

local function finite(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function Stocking.radius(sizeId: string): number
	return GameConfig.Placement.FootprintRadius[sizeId] or 0
end

-- CM2-HOTFIX5: the canopy radius a tree tests decor with (spacing keeps FootprintRadius).
function Stocking.canopyRadius(sizeId: string): number
	return GameConfig.Placement.CanopyRadius[sizeId] or Stocking.radius(sizeId)
end

function Stocking.round(v: number): number
	return math.floor(v * 100 + 0.5) / 100
end

-- Plots south of the road (centre Z < 0) face +Z; the others face -Z.
function Stocking.facing(centerZ: number): number
	return if centerZ < 0 then 1 else -1
end

-- Row positions p_i = (x + i*s*cos(rotation), z + i*s*sin(rotation)) with s = 2r + gap.
function Stocking.rowPositions(
	x: number,
	z: number,
	rotation: number,
	sizeId: string,
	count: number,
	gap: number
): { Position }
	local step = 2 * Stocking.radius(sizeId) + gap
	local angle = math.rad(rotation)
	local positions: { Position } = {}
	for index = 0, count - 1 do
		table.insert(positions, {
			x = Stocking.round(x + index * step * math.cos(angle)),
			z = Stocking.round(z + index * step * math.sin(angle)),
		})
	end
	return positions
end

-- The displayed trees with a numeric lot position; legacy placements without one are skipped.
function Stocking.layoutInput(state): LayoutInput
	local trees: { Tree } = {}
	local layout = state.layout
	local placements = if type(layout) == "table" and type(layout.placements) == "table" then layout.placements else {}
	for _, placement in pairs(placements) do
		local transform = if type(placement) == "table" then placement.transform else nil
		if type(transform) == "table" and finite(transform.x) and finite(transform.z) then
			table.insert(trees, { x = transform.x, z = transform.z, sizeId = placement.sizeId })
		end
	end
	local progression = state.progression
	local level = if type(progression) == "table" and finite(progression.lotExpansion)
		then progression.lotExpansion
		else 0
	local area = state.breakArea
	local breakArea: Position? = nil
	if type(area) == "table" and finite(area.x) and finite(area.z) then
		breakArea = { x = area.x, z = area.z }
	end
	-- CM2-DECO3: the placed decor's footprint boxes.
	local decor: { Box } = {}
	local placed = state.decorPlacements
	if type(placed) == "table" then
		for _, entry in ipairs(placed) do
			if type(entry) == "table" and finite(entry.x) and finite(entry.z) and finite(entry.yaw) then
				local box = DecorFootprint.box(entry.itemId, entry.x, entry.z, entry.yaw)
				if box ~= nil then
					table.insert(decor, box)
				end
			end
		end
	end
	return { lotExpansion = level, trees = trees, breakArea = breakArea, decor = decor, hq = HqFrame.of(state) }
end

-- The break area's square (CM2-25/26) for a table with finite x and z, else nil.
function Stocking.breakAreaBox(area: any): Box?
	if type(area) ~= "table" or not finite(area.x) or not finite(area.z) then
		return nil
	end
	local half = GameConfig.Staff.BreakArea.HalfSize
	return { minX = area.x - half, maxX = area.x + half, minZ = area.z - half, maxZ = area.z + half }
end

local function level(input: LayoutInput): number
	local value = if finite(input.lotExpansion) then input.lotExpansion else 0
	return math.clamp(value, 0, GameConfig.Progression.LotExpansion.maxLevel)
end

-- True when the circle (x, z, r) reaches into the box.
function Stocking.hitsBox(x: number, z: number, r: number, box): boolean
	local closestX = math.clamp(x, box.minX, box.maxX)
	local closestZ = math.clamp(z, box.minZ, box.maxZ)
	local dx, dz = x - closestX, z - closestZ
	return math.sqrt(dx * dx + dz * dz) < r
end
local hitsBox = Stocking.hitsBox

local SQRT_HALF = math.sqrt(0.5)

-- True when the circle of radius r at (a, b) reaches into the rectangle [-ha, ha] x [-hb, hb].
local function near(a: number, b: number, ha: number, hb: number, r: number): boolean
	local da = a - math.clamp(a, -ha, ha)
	local db = b - math.clamp(b, -hb, hb)
	return math.sqrt(da * da + db * db) < r
end

-- CM2-HOTFIX5: true when the circle (x, z, r) reaches into a decor's tree-clearance base. A
-- diagonal base counts both 45 degree orientations (the lot frame mirrors z on plots with
-- facing -1), so the shape is facing-independent and lies inside the old 45 degree box.
function Stocking.hitsBase(x: number, z: number, r: number, base: DecorFootprint.Base): boolean
	local dx, dz = x - base.x, z - base.z
	if not base.diagonal then
		return near(dx, dz, base.hx, base.hz, r)
	end
	local u = (dx + dz) * SQRT_HALF
	local v = (dz - dx) * SQRT_HALF
	return near(u, v, base.hx, base.hz, r) or near(u, v, base.hz, base.hx, r)
end

-- CM2-HOTFIX5: the tree-vs-decor rule (Stock.Place and Decor.Place alike): the decor's base and
-- the canopy radius; a box without a base keeps the old rule.
function Stocking.treeHitsDecor(x: number, z: number, sizeId: string, box: Box): boolean
	local base = box.base
	if base ~= nil then
		return Stocking.hitsBase(x, z, Stocking.canopyRadius(sizeId), base)
	end
	return hitsBox(x, z, Stocking.radius(sizeId), box)
end

-- The Placement.KeepClear box with this id; errors on an unknown id (CM2-NET1).
function Stocking.keepClearBox(id: string): Box
	for _, box in ipairs(GameConfig.Placement.KeepClear) do
		if box.id == id then
			return { minX = box.minX, maxX = box.maxX, minZ = box.minZ, maxZ = box.maxZ }
		end
	end
	error("Stocking.keepClearBox: unknown id " .. tostring(id))
end

local function tooClose(x: number, z: number, r: number, otherX: number, otherZ: number, otherR: number): boolean
	local dx, dz = x - otherX, z - otherZ
	return math.sqrt(dx * dx + dz * dz) < r + otherR - GameConfig.Placement.SpacingTolerance
end

-- Checks one spot in the fixed order OutsideLot -> KeepClear (static boxes, then the break
-- area) -> TooClose.
function Stocking.check(input: LayoutInput, x: number, z: number, sizeId: string): (boolean, string?)
	local config = GameConfig.Placement
	local r = Stocking.radius(sizeId)
	local backDepth = config.LotHalfDepth + config.BackDepthPerLevel * level(input)
	if
		x - r < -config.LotHalfWidth
		or x + r > config.LotHalfWidth
		or z + r > config.LotHalfDepth
		or z - r < -backDepth
	then
		return false, "OutsideLot"
	end
	for _, box in ipairs(HqFrame.keepClear(input.hq)) do -- CM2-32/33b: the group in the HQ frame
		if hitsBox(x, z, r, box) then
			return false, "KeepClear"
		end
	end
	local breakBox = Stocking.breakAreaBox(input.breakArea)
	if breakBox ~= nil and hitsBox(x, z, r, breakBox) then
		return false, "KeepClear"
	end
	for _, tree in ipairs(input.trees) do
		if tooClose(x, z, r, tree.x, tree.z, Stocking.radius(tree.sizeId)) then
			return false, "TooClose"
		end
	end
	-- CM2-DECO3: a tree may not reach into placed decor (CM2-HOTFIX5: its base, the canopy radius).
	for _, box in ipairs(input.decor or {}) do
		if Stocking.treeHitsDecor(x, z, sizeId, box) then
			return false, "TooClose"
		end
	end
	return true, nil
end

-- Checks every row position, each also against the earlier ones; returns the failing index.
function Stocking.checkRow(input: LayoutInput, positions: { Position }, sizeId: string): (boolean, string?, number?)
	local r = Stocking.radius(sizeId)
	for index, position in ipairs(positions) do
		local ok, code = Stocking.check(input, position.x, position.z, sizeId)
		if not ok then
			return false, code, index
		end
		for earlier = 1, index - 1 do
			local other = positions[earlier]
			if tooClose(position.x, position.z, r, other.x, other.z, r) then
				return false, "TooClose", index
			end
		end
	end
	return true, nil, nil
end

-- CM2-AUDITFIX1g (B-07): the first valid spot near (x, z). The start itself when it passes, else
-- the square rings r = step, 2*step, ... maxRadius of step-spaced points, ordered by distance,
-- then dx, then dz; nil when none passes. Pure and deterministic.
function Stocking.nearestValid(
	input: LayoutInput,
	x: number,
	z: number,
	sizeId: string,
	step: number,
	maxRadius: number
): Position?
	if Stocking.check(input, x, z, sizeId) then
		return { x = x, z = z }
	end
	if not (finite(step) and step > 0 and finite(maxRadius)) then
		return nil
	end
	local rings = math.floor(maxRadius / step + 1e-9)
	for ring = 1, rings do
		local points: { { dx: number, dz: number, d: number } } = {}
		for i = -ring, ring do
			for j = -ring, ring do
				if math.max(math.abs(i), math.abs(j)) == ring then
					local dx, dz = i * step, j * step
					table.insert(points, { dx = dx, dz = dz, d = dx * dx + dz * dz })
				end
			end
		end
		table.sort(points, function(a, b)
			if a.d ~= b.d then
				return a.d < b.d
			end
			if a.dx ~= b.dx then
				return a.dx < b.dx
			end
			return a.dz < b.dz
		end)
		for _, point in ipairs(points) do
			local px, pz = Stocking.round(x + point.dx), Stocking.round(z + point.dz)
			if Stocking.check(input, px, pz, sizeId) then
				return { x = px, z = pz }
			end
		end
	end
	return nil
end

-- CM2-PLACEBAR-CLOSE: the stocking bar closes itself once this player's place emptied the bay
-- (armed by a successful Stock.Place); never in Store mode.
function Stocking.shouldAutoClose(remaining: number, armed: boolean, storeOn: boolean): boolean
	return remaining == 0 and armed and not storeOn
end

return Stocking
