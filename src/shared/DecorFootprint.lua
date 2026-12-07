--!strict
-- Footprints of every crate decor id (CM2-DECO3, docs/plans/CM2-DECO3.md). Pure lookups: the Market
-- ids from GameConfig.DecorShop.Items, the Advent and event ids from
-- GameConfig.DecorPlacement.Footprints. A placed footprint is the axis-aligned lot-frame box of
-- the envelope turned by its yaw (R2); it carries the tree-clearance base (CM2-HOTFIX5). Requires only GameConfig and DecorShop, so Stocking and
-- Protocol can require it.
local DecorShop = require(script.Parent.DecorShop)
local GameConfig = require(script.Parent.GameConfig)

local DecorFootprint = {}

export type Size = { sizeX: number, sizeZ: number, height: number }
-- CM2-HOTFIX5: the tree clearance of a placed decor (the art's solid base). diagonal = turned by an
-- odd multiple of 45 degrees; hx/hz then stay the unturned halves.
export type Base = { x: number, z: number, hx: number, hz: number, diagonal: boolean }
export type Box = { minX: number, maxX: number, minZ: number, maxZ: number, base: Base? }

local SQRT_HALF = math.sqrt(0.5)

-- The envelope of a crate decor id, or nil for an unknown id.
function DecorFootprint.size(id: unknown): Size?
	local item = DecorShop.item(id)
	if item ~= nil then
		return { sizeX = item.sizeX, sizeZ = item.sizeZ, height = item.height }
	end
	if type(id) ~= "string" then
		return nil
	end
	for _, entry in ipairs(GameConfig.DecorPlacement.Footprints) do
		if entry.id == id then
			return { sizeX = entry.sizeX, sizeZ = entry.sizeZ, height = entry.height }
		end
	end
	-- CM2-COCOA1: the vending machine (R1, R3).
	local cocoa = GameConfig.CocoaMachine
	if id == cocoa.Id then
		return { sizeX = cocoa.sizeX, sizeZ = cocoa.sizeZ, height = cocoa.height }
	end
	return nil
end

-- CM2-HOTFIX5: the tree-clearance size of an id: its DecorPlacement.TreeClear entry, else the
-- envelope, else nil for an unknown id.
function DecorFootprint.treeSize(id: unknown): { sizeX: number, sizeZ: number }?
	if type(id) == "string" then
		local clear = GameConfig.DecorPlacement.TreeClear[id]
		if clear ~= nil then
			return { sizeX = clear.x, sizeZ = clear.z }
		end
	end
	local size = DecorFootprint.size(id)
	if size == nil then
		return nil
	end
	return { sizeX = size.sizeX, sizeZ = size.sizeZ }
end

-- CM2-HOTFIX5: the tree-clearance base of `itemId` centred at (x, z) and turned by `yaw` degrees:
-- 90 and 270 swap the halves; odd multiples of 45 keep them and set diagonal.
function DecorFootprint.base(itemId: unknown, x: number, z: number, yaw: number): Base?
	local size = DecorFootprint.treeSize(itemId)
	if size == nil then
		return nil
	end
	local hx, hz = size.sizeX / 2, size.sizeZ / 2
	local turn = yaw % 180
	local diagonal = false
	if turn % 90 ~= 0 then
		diagonal = true
	elseif turn == 90 then
		hx, hz = hz, hx
	end
	return { x = x, z = z, hx = hx, hz = hz, diagonal = diagonal }
end

-- Every id with a footprint: DecorShop order, then Footprints order, then the CocoaMachine.
function DecorFootprint.ids(): { string }
	local ids = {}
	for _, item in ipairs(GameConfig.DecorShop.Items) do
		table.insert(ids, item.id)
	end
	for _, entry in ipairs(GameConfig.DecorPlacement.Footprints) do
		table.insert(ids, entry.id)
	end
	table.insert(ids, GameConfig.CocoaMachine.Id) -- CM2-COCOA1: last
	return ids
end

-- The lot-frame box of `itemId` centred at (x, z) and turned by `yaw` degrees (R2): odd
-- multiples of 45 give both halves (hx + hz) * sqrt(1/2); 90 and 270 swap the halves.
function DecorFootprint.box(itemId: unknown, x: number, z: number, yaw: number): Box?
	local size = DecorFootprint.size(itemId)
	if size == nil then
		return nil
	end
	local hx, hz = size.sizeX / 2, size.sizeZ / 2
	local turn = yaw % 180
	if turn % 90 ~= 0 then
		local half = (hx + hz) * SQRT_HALF
		hx, hz = half, half
	elseif turn == 90 then
		hx, hz = hz, hx
	end
	return {
		minX = x - hx,
		maxX = x + hx,
		minZ = z - hz,
		maxZ = z + hz,
		base = DecorFootprint.base(itemId, x, z, yaw), -- CM2-HOTFIX5
	}
end

function DecorFootprint.artPath(id: string): string
	return "Decor/" .. id
end

return DecorFootprint
