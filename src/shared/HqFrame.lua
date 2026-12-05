--!strict
-- The HQ frame (CM2-32/33b, docs/plans/CM2-32-33b.md): where the HQ group (HQ, checkout
-- stations, queues, cashier posts) stands on the lot. A placement {x, z, yaw} is the lot-frame
-- spot of the Stand centre (GameConfig.HqMove.Anchor) and a turn in 90-degree steps; the group
-- turns rigidly about the anchor. Pure; requires only GameConfig.
local GameConfig = require(script.Parent.GameConfig)

local HqFrame = {}

export type Placement = { x: number, z: number, yaw: number }
export type Box = { id: string?, minX: number, maxX: number, minZ: number, maxZ: number }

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

-- Today's spot: the anchor, yaw 0 (a new table).
function HqFrame.default(): Placement
	local anchor = config().Anchor
	return { x = anchor.x, z = anchor.z, yaw = 0 }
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

-- A copy of a valid state.hqPlacement, else the default.
function HqFrame.of(state: any): Placement
	local value = if type(state) == "table" then state.hqPlacement else nil
	if HqFrame.isPlacement(value) then
		return { x = value.x, z = value.z, yaw = value.yaw }
	end
	return HqFrame.default()
end

-- The triple when it is a valid placement, else the default (client: the plot attributes).
function HqFrame.fromAttributes(x: unknown, z: unknown, yaw: unknown): Placement
	local candidate = { x = x, z = z, yaw = yaw }
	if HqFrame.isPlacement(candidate) then
		return { x = x :: number, z = z :: number, yaw = yaw :: number }
	end
	return HqFrame.default()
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

-- A default-frame lot point in the frame `hq` (nil = the default frame, unchanged).
function HqFrame.point(hq: Placement?, x: number, z: number): (number, number)
	if hq == nil then
		return x, z
	end
	local anchor = config().Anchor
	local rx, rz = HqFrame.rotate(x - anchor.x, z - anchor.z, hq.yaw)
	return rx + hq.x, rz + hq.z
end

-- The inverse of point: a lot point in the frame `hq` back to the default frame.
function HqFrame.inverse(hq: Placement?, x: number, z: number): (number, number)
	if hq == nil then
		return x, z
	end
	local anchor = config().Anchor
	local back = (360 - hq.yaw) % 360
	local dx, dz = HqFrame.rotate(x - hq.x, z - hq.z, back)
	return dx + anchor.x, dz + anchor.z
end

-- A default-frame box in the frame `hq`: the AABB of both turned corners; keeps `id`.
function HqFrame.box(hq: Placement?, box: Box): Box
	local ax, az = HqFrame.point(hq, box.minX, box.minZ)
	local bx, bz = HqFrame.point(hq, box.maxX, box.maxZ)
	return {
		id = box.id,
		minX = math.min(ax, bx),
		maxX = math.max(ax, bx),
		minZ = math.min(az, bz),
		maxZ = math.max(az, bz),
	}
end

-- True for the KeepClear ids of the HQ group (H1).
function HqFrame.isGroupId(id: unknown): boolean
	return type(id) == "string" and table.find(config().GroupIds, id) ~= nil
end

local function keepClearById(id: string): Box?
	for _, box in ipairs(GameConfig.Placement.KeepClear) do
		if box.id == id then
			return box :: any
		end
	end
	return nil
end

-- The HQ group's KeepClear boxes in the frame `hq`, in GroupIds order.
function HqFrame.groupBoxes(hq: Placement?): { Box }
	local list = {}
	for _, id in ipairs(config().GroupIds) do
		local box = keepClearById(id)
		if box ~= nil then
			table.insert(list, HqFrame.box(hq, box))
		end
	end
	return list
end

-- The KeepClear boxes in their order with the group ids in the frame `hq`; nil = the config table.
function HqFrame.keepClear(hq: Placement?): { Box }
	if hq == nil then
		return GameConfig.Placement.KeepClear :: any
	end
	local list = {}
	for _, box in ipairs(GameConfig.Placement.KeepClear) do
		if HqFrame.isGroupId(box.id) then
			table.insert(list, HqFrame.box(hq, box :: any))
		else
			table.insert(list, box :: any)
		end
	end
	return list
end

-- The world turn (radians) of the yaw on a plot facing `facing` (lot z is mirrored on -1 plots).
function HqFrame.worldTurn(facing: number, yaw: number): number
	return facing * math.rad(yaw)
end

return HqFrame
