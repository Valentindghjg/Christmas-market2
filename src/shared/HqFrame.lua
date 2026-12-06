--!strict
-- The fixture frames (CM2-32/33b; CM2-LAYOUTFREE-b, docs/plans/CM2-LAYOUTFREE-b.md): where each
-- fixture (the HQ "Stand", the checkout stations "Checkout", "Checkout2", "Checkout3" and the
-- "Netting" machine) stands on the lot. A placement {x, z, yaw} is the lot-frame spot of the
-- fixture's anchor (the Anchors of GameConfig.HqMove) and a turn in 90-degree steps; each fixture turns
-- alone and rigidly about its own anchor. A layout holds one placement per fixture id. Pure;
-- requires only GameConfig.
local GameConfig = require(script.Parent.GameConfig)

local HqFrame = {}

export type Placement = { x: number, z: number, yaw: number }
export type Box = { id: string?, minX: number, maxX: number, minZ: number, maxZ: number }
export type Layout = { [string]: Placement }

type Anchor = { x: number, z: number }

local KEYS = { x = true, z = true, yaw = true }

local function config()
	return GameConfig.HqMove
end

local function finite(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function onGrid(value: unknown): boolean
	if not finite(value) or math.abs(value :: number) > GameConfig.Placement.CoordinateLimit then
		return false
	end
	local steps = (value :: number) / config().Grid
	return steps == math.floor(steps)
end

local function validYaw(value: unknown): boolean
	return value == 0 or value == 90 or value == 180 or value == 270
end

local function anchorOf(id: string): Anchor
	local anchor = config().Anchors[id]
	if anchor == nil then
		error("HqFrame: unknown fixture " .. tostring(id))
	end
	return anchor :: any
end

local function copy(p: Placement): Placement
	return { x = p.x, z = p.z, yaw = p.yaw }
end

-- True for the fixture ids of GameConfig.HqMove.FixtureIds.
function HqFrame.isFixtureId(id: unknown): boolean
	return type(id) == "string" and table.find(config().FixtureIds, id) ~= nil
end

-- The default spot of fixture `id`: its anchor, yaw 0 (a new table).
function HqFrame.defaultOf(id: string): Placement
	local anchor = anchorOf(id)
	return { x = anchor.x, z = anchor.z, yaw = 0 }
end

-- Every fixture at its default spot (new tables).
function HqFrame.defaultLayout(): Layout
	local layout: Layout = {}
	for _, id in ipairs(config().FixtureIds) do
		layout[id] = HqFrame.defaultOf(id)
	end
	return layout
end

-- Exactly the keys x, z, yaw; x and z finite multiples of Grid within CoordinateLimit; yaw 0/90/180/270.
function HqFrame.isPlacement(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local entry = value :: { [any]: any }
	for key in pairs(entry) do
		if not KEYS[key] then
			return false
		end
	end
	return onGrid(entry.x) and onGrid(entry.z) and validYaw(entry.yaw)
end

-- Exactly the fixture ids as keys, each a valid placement.
function HqFrame.isLayout(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local entries = value :: { [any]: any }
	for key in pairs(entries) do
		if not HqFrame.isFixtureId(key) then
			return false
		end
	end
	for _, id in ipairs(config().FixtureIds) do
		if not HqFrame.isPlacement(entries[id]) then
			return false
		end
	end
	return true
end

-- A deep copy of a valid state.fixtures, else the default layout.
function HqFrame.layoutOf(state: any): Layout
	local value = if type(state) == "table" then state.fixtures else nil
	if not HqFrame.isLayout(value) then
		return HqFrame.defaultLayout()
	end
	local layout: Layout = {}
	for _, id in ipairs(config().FixtureIds) do
		layout[id] = copy(value[id])
	end
	return layout
end

-- A copy of `value` when it is a valid placement, else the Stand's default spot.
function HqFrame.placementOrDefault(value: unknown): Placement
	if HqFrame.isPlacement(value) then
		return copy(value :: any)
	end
	return HqFrame.defaultOf("Stand")
end

-- A copy of the layout's entry for fixture `id` when valid, else its default spot.
function HqFrame.placementOf(layout: Layout?, id: string): Placement
	local entry = if type(layout) == "table" then (layout :: any)[id] else nil
	if HqFrame.isPlacement(entry) then
		return copy(entry)
	end
	return HqFrame.defaultOf(id)
end

-- An offset turned by yaw degrees, as CFrame.Angles(0, rad(yaw), 0) turns (x, z).
function HqFrame.rotate(dx: number, dz: number, yaw: number): (number, number)
	if yaw == 90 then
		return dz, -dx
	elseif yaw == 180 then
		return -dx, -dz
	elseif yaw == 270 then
		return -dz, dx
	end
	return dx, dz
end

-- A default-frame lot point in the frame `p` about `anchor`.
local function about(anchor: Anchor, p: Placement, x: number, z: number): (number, number)
	local rx, rz = HqFrame.rotate(x - anchor.x, z - anchor.z, p.yaw)
	return rx + p.x, rz + p.z
end

-- The inverse of about: a lot point in the frame `p` back to the default frame.
local function aboutInverse(anchor: Anchor, p: Placement, x: number, z: number): (number, number)
	local back = (360 - p.yaw) % 360
	local dx, dz = HqFrame.rotate(x - p.x, z - p.z, back)
	return dx + anchor.x, dz + anchor.z
end

-- A default-frame lot point in the frame of fixture `id` (nil layout = the default frame, unchanged).
function HqFrame.memberPoint(layout: Layout?, id: string, x: number, z: number): (number, number)
	if layout == nil then
		return x, z
	end
	return about(anchorOf(id), HqFrame.placementOf(layout, id), x, z)
end

-- The inverse of memberPoint: a lot point in the frame of fixture `id` back to the default frame.
function HqFrame.memberInverse(layout: Layout?, id: string, x: number, z: number): (number, number)
	if layout == nil then
		return x, z
	end
	return aboutInverse(anchorOf(id), HqFrame.placementOf(layout, id), x, z)
end

-- A default-frame box in the frame of fixture `id`: the AABB of both turned corners; keeps `id`.
function HqFrame.memberBox(layout: Layout?, id: string, box: Box): Box
	local ax, az = HqFrame.memberPoint(layout, id, box.minX, box.minZ)
	local bx, bz = HqFrame.memberPoint(layout, id, box.maxX, box.maxZ)
	return {
		id = box.id,
		minX = math.min(ax, bx),
		maxX = math.max(ax, bx),
		minZ = math.min(az, bz),
		maxZ = math.max(az, bz),
	}
end

local function keepClearById(id: string): Box?
	for _, box in ipairs(GameConfig.Placement.KeepClear) do
		if box.id == id then
			return box :: any
		end
	end
	return nil
end

-- The boxes of fixture `id` in its frame: its KeepClear box; the Netting also has the browse
-- netting zone (id "NettingBrowse").
function HqFrame.memberBoxes(layout: Layout?, id: string): { Box }
	local list: { Box } = {}
	local box = keepClearById(id)
	if box ~= nil then
		table.insert(list, HqFrame.memberBox(layout, id, box))
	end
	if id == "Netting" then
		local zone = GameConfig.Customers.Npc.BrowseNettingZone
		table.insert(
			list,
			HqFrame.memberBox(
				layout,
				id,
				{ id = "NettingBrowse", minX = zone.minX, maxX = zone.maxX, minZ = zone.minZ, maxZ = zone.maxZ }
			)
		)
	end
	return list
end

-- The KeepClear boxes in their order, each fixture id turned in its own frame, the others
-- unchanged; nil = the config table.
function HqFrame.keepClear(layout: Layout?): { Box }
	if layout == nil then
		return GameConfig.Placement.KeepClear :: any
	end
	local list = {}
	for _, box in ipairs(GameConfig.Placement.KeepClear) do
		if HqFrame.isFixtureId(box.id) then
			table.insert(list, HqFrame.memberBox(layout, box.id, box :: any))
		else
			table.insert(list, box :: any)
		end
	end
	return list
end

-- The plot attribute of fixture `id` for axis "X", "Z" or "Yaw".
function HqFrame.attributeName(id: string, axis: string): string
	return "Fixture" .. id .. axis
end

-- The layout from the plot attributes (`get` reads one); an invalid triple gives that fixture's
-- default spot.
function HqFrame.layoutFrom(get: (name: string) -> unknown): Layout
	local layout: Layout = {}
	for _, id in ipairs(config().FixtureIds) do
		local candidate = {
			x = get(HqFrame.attributeName(id, "X")),
			z = get(HqFrame.attributeName(id, "Z")),
			yaw = get(HqFrame.attributeName(id, "Yaw")),
		}
		layout[id] = if HqFrame.isPlacement(candidate) then copy(candidate :: any) else HqFrame.defaultOf(id)
	end
	return layout
end

-- The layout of a schema-33 group frame `hq`: the Stand at `hq`, each station anchor turned with
-- the group (so every station point keeps its world spot), the Netting at its default.
function HqFrame.migrateLayout(hq: Placement): Layout
	local layout: Layout = { Stand = copy(hq) }
	local stand = anchorOf("Stand")
	for _, id in ipairs(config().StationIds) do
		local anchor = anchorOf(id)
		local x, z = about(stand, hq, anchor.x, anchor.z)
		layout[id] = { x = x, z = z, yaw = hq.yaw }
	end
	layout.Netting = HqFrame.defaultOf("Netting")
	return layout
end

-- The world turn (radians) of the yaw on a plot facing `facing` (lot z is mirrored on -1 plots).
function HqFrame.worldTurn(facing: number, yaw: number): number
	return facing * math.rad(yaw)
end

return HqFrame
