--!strict
-- Placed decor on the own lot (CM2-DECO3, docs/plans/CM2-DECO3.md): the save field
-- `decorPlacements` (schema 27), its spot check, the gate (R1), the crate moves Decor.Place and
-- Decor.PickUp, the load-time normalize (R5) and the crate view. Pure; shared by the server and
-- the client preview. Never requires BusinessState (BusinessState requires this module).
local ArtLibrary = require(script.Parent.ArtLibrary)
local CocoaMachine = require(script.Parent.CocoaMachine) -- CM2-COCOA1
local DecorFootprint = require(script.Parent.DecorFootprint)
local GameConfig = require(script.Parent.GameConfig)
local HqFrame = require(script.Parent.HqFrame) -- CM2-32/33b
local LotArt = require(script.Parent.LotArt)
local Stocking = require(script.Parent.Stocking)

local DecorPlacement = {}

export type Entry = { id: string, itemId: string, x: number, z: number, yaw: number }
export type Box = DecorFootprint.Box

local ENTRY_KEYS = { id = true, itemId = true, x = true, z = true, yaw = true }

local function config()
	return GameConfig.DecorPlacement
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
	return finite(value)
		and value == math.floor(value :: number)
		and (value :: number) >= 0
		and (value :: number) < 360
		and (value :: number) % config().YawStep == 0
end

local function level(input: Stocking.LayoutInput): number
	local value = if finite(input.lotExpansion) then input.lotExpansion else 0
	return math.clamp(value, 0, GameConfig.Progression.LotExpansion.maxLevel)
end

-- Overlap with the edge tolerance: touching boxes do not overlap.
local function overlaps(a: Box, b): boolean
	local tol = config().EdgeTolerance
	return a.minX < b.maxX - tol and b.minX < a.maxX - tol and a.minZ < b.maxZ - tol and b.minZ < a.maxZ - tol
end

-- One saved placement: exact keys, a known item, x/z on the Grid within the coordinate bound,
-- yaw an integer step of YawStep in [0, 360).
function DecorPlacement.isEntry(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local entry = value :: { [any]: any }
	for key in pairs(entry) do
		if not ENTRY_KEYS[key] then
			return false
		end
	end
	return type(entry.id) == "string"
		and #entry.id >= 1
		and #entry.id <= 96
		and DecorFootprint.size(entry.itemId) ~= nil
		and onGrid(entry.x)
		and onGrid(entry.z)
		and validYaw(entry.yaw)
end

-- The save field: an array (no other keys) of at most MaxPlaced valid entries with unique ids.
function DecorPlacement.isPlacements(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local list = value :: { [any]: any }
	local count = 0
	for _ in pairs(list) do
		count += 1
	end
	if count ~= #list or count > config().MaxPlaced then
		return false
	end
	local seen: { [string]: boolean } = {}
	for index = 1, count do
		local entry = list[index]
		if not DecorPlacement.isEntry(entry) or seen[entry.id] then
			return false
		end
		seen[entry.id] = true
	end
	return true
end

function DecorPlacement.copy(list: { Entry }): { Entry }
	local result = {}
	for _, entry in ipairs(list) do
		table.insert(result, table.clone(entry))
	end
	return result
end

-- The footprint boxes of the list, without the entry `ignoreId`.
function DecorPlacement.boxes(list: { Entry }, ignoreId: string?): { Box }
	local result = {}
	for _, entry in ipairs(list) do
		if entry.id ~= ignoreId then
			local box = DecorFootprint.box(entry.itemId, entry.x, entry.z, entry.yaw)
			if box ~= nil then
				table.insert(result, box)
			end
		end
	end
	return result
end

-- Checks one spot in the fixed order UnknownItem -> OutsideLot -> KeepClear (static boxes, the
-- browse-netting zone, the break area) -> TooClose (trees, then other decor).
function DecorPlacement.check(
	input: Stocking.LayoutInput,
	itemId: unknown,
	x: number,
	z: number,
	yaw: number
): (boolean, string?)
	local box = DecorFootprint.box(itemId, x, z, yaw)
	if box == nil then
		return false, "UnknownItem"
	end
	local placement = GameConfig.Placement
	local backDepth = placement.LotHalfDepth + placement.BackDepthPerLevel * level(input)
	if
		box.minX < -placement.LotHalfWidth
		or box.maxX > placement.LotHalfWidth
		or box.maxZ > placement.LotHalfDepth
		or box.minZ < -backDepth
	then
		return false, "OutsideLot"
	end
	for _, keepClear in ipairs(HqFrame.keepClear(input.hq)) do -- CM2-32/33b, CM2-LAYOUTFREE-b: each fixture in its frame
		if overlaps(box, keepClear) then
			return false, "KeepClear"
		end
	end
	-- CM2-LAYOUTFREE-b: the browse netting zone follows the Netting.
	if overlaps(box, HqFrame.memberBox(input.hq, "Netting", GameConfig.Customers.Npc.BrowseNettingZone :: any)) then
		return false, "KeepClear"
	end
	local breakBox = Stocking.breakAreaBox(input.breakArea)
	if breakBox ~= nil and overlaps(box, breakBox) then
		return false, "KeepClear"
	end
	for _, tree in ipairs(input.trees) do
		if Stocking.hitsBox(tree.x, tree.z, Stocking.radius(tree.sizeId), box) then
			return false, "TooClose"
		end
	end
	for _, other in ipairs(input.decor or {}) do
		if overlaps(box, other) then
			return false, "TooClose"
		end
	end
	return true, nil
end

-- R1: a footprint AND (the model Decor/<id> or the Studio override true); override false blocks.
function DecorPlacement.isPlaceable(id: unknown, artRoot: Instance?, force: boolean?): boolean
	if DecorFootprint.size(id) == nil then
		return false
	end
	if force == true then
		return true
	end
	if force == false then
		return false
	end
	return ArtLibrary.find(artRoot, DecorFootprint.artPath(id :: string)) ~= nil
end

local function crateCount(state, itemId: string): number
	-- CM2-COCOA1 R1: the machine's only crate is the save flag.
	if CocoaMachine.isMachine(itemId) then
		return CocoaMachine.crateCount(state)
	end
	local count = state.decorInventory[itemId]
	return if type(count) == "number" then count else 0
end

-- Decor.Place {itemId, x, z, yaw} as `placementId`. Every check runs before the first change.
function DecorPlacement.place(state, payload, placementId: string, placeable: boolean): (boolean, any)
	local itemId = payload.itemId
	if not placeable or DecorFootprint.size(itemId) == nil then
		return false, "UnknownItem"
	end
	local count = crateCount(state, itemId)
	if count < 1 then
		return false, "NotInCrate"
	end
	local list = state.decorPlacements
	if #list >= config().MaxPlaced then
		return false, "DecorLimit"
	end
	-- A request ID that left the bounded replay list must never duplicate a placement id.
	for _, entry in ipairs(list) do
		if entry.id == placementId then
			return false, "InvalidPlacement"
		end
	end
	if not DecorPlacement.check(Stocking.layoutInput(state), itemId, payload.x, payload.z, payload.yaw) then
		return false, "InvalidPlacement"
	end
	count -= 1
	if not CocoaMachine.isMachine(itemId) then -- CM2-COCOA1: never in decorInventory
		state.decorInventory[itemId] = if count > 0 then count else nil
	end
	table.insert(list, { id = placementId, itemId = itemId, x = payload.x, z = payload.z, yaw = payload.yaw })
	return true,
		{
			placementId = placementId,
			itemId = itemId,
			x = payload.x,
			z = payload.z,
			yaw = payload.yaw,
			count = count,
			placed = #list,
		}
end

-- Decor.PickUp {placementId}: the placement goes back into the crate.
function DecorPlacement.pickUp(state, placementId: unknown): (boolean, any)
	local list = state.decorPlacements
	local index: number? = nil
	for position, entry in ipairs(list) do
		if entry.id == placementId then
			index = position
			break
		end
	end
	if index == nil then
		return false, "UnknownPlacement"
	end
	local entry = list[index]
	-- CM2-COCOA1: the machine goes back to its flag crate, never to decorInventory.
	if CocoaMachine.isMachine(entry.itemId) then
		table.remove(list, index)
		return true, { placementId = entry.id, itemId = entry.itemId, count = 1, placed = #list }
	end
	local count = crateCount(state, entry.itemId)
	if count >= GameConfig.Advent.DecorMaxCount then
		return false, "DecorFull"
	end
	table.remove(list, index)
	state.decorInventory[entry.itemId] = count + 1
	return true, { placementId = entry.id, itemId = entry.itemId, count = count + 1, placed = #list }
end

-- CM2-32/33a R1: Decor.Move {placementId, x, z, yaw} changes x/z/yaw of one placement; id, list
-- position and crate counts stay. The spot is checked against everything but the entry itself.
-- Every check runs before the first change.
function DecorPlacement.move(state, payload): (boolean, any)
	local list = state.decorPlacements
	local index: number? = nil
	for position, entry in ipairs(list) do
		if entry.id == payload.placementId then
			index = position
			break
		end
	end
	if index == nil then
		return false, "UnknownPlacement"
	end
	local entry = list[index]
	local input = Stocking.layoutInput(state)
	input.decor = DecorPlacement.boxes(list, entry.id)
	if not DecorPlacement.check(input, entry.itemId, payload.x, payload.z, payload.yaw) then
		return false, "InvalidPlacement"
	end
	entry.x = payload.x
	entry.z = payload.z
	entry.yaw = payload.yaw
	return true,
		{
			placementId = entry.id,
			itemId = entry.itemId,
			x = entry.x,
			z = entry.z,
			yaw = entry.yaw,
			placed = #list,
		}
end

-- R5 on load: keeps valid, unique, in-limit entries on a free spot (trees and other decor are not
-- checked); every other entry with a known item goes back into the crate (capped at
-- DecorMaxCount), never deleting an owned item. Returns how many went back.
function DecorPlacement.normalize(state): number
	local raw = state.decorPlacements
	state.decorPlacements = {}
	if type(raw) ~= "table" then
		return 0
	end
	local values = {}
	local count = 0
	for _ in pairs(raw) do
		count += 1
	end
	for index = 1, #raw do
		table.insert(values, raw[index])
	end
	if #values < count then
		local arrayLength = #raw
		for key, value in pairs(raw) do
			if type(key) ~= "number" or key < 1 or key > arrayLength or key ~= math.floor(key) then
				table.insert(values, value)
			end
		end
	end
	local layout = Stocking.layoutInput(state)
	local input: Stocking.LayoutInput =
		{ lotExpansion = layout.lotExpansion, trees = {}, breakArea = layout.breakArea, hq = layout.hq }
	local seen: { [string]: boolean } = {}
	local kept = state.decorPlacements
	local returned = 0
	local machineKept = false -- CM2-COCOA1 R7
	for _, entry in ipairs(values) do
		local machine = type(entry) == "table" and CocoaMachine.isMachine(entry.itemId)
		if machine then
			-- CM2-COCOA1 R7: one machine entry, only when owned; a dropped one stays in the flag crate.
			if
				state.cocoaMachine == true
				and not machineKept
				and DecorPlacement.isEntry(entry)
				and not seen[entry.id]
				and #kept < config().MaxPlaced
				and DecorPlacement.check(input, entry.itemId, entry.x, entry.z, entry.yaw)
			then
				machineKept = true
				seen[entry.id] = true
				table.insert(kept, table.clone(entry))
			end
		elseif
			DecorPlacement.isEntry(entry)
			and not seen[entry.id]
			and #kept < config().MaxPlaced
			and DecorPlacement.check(input, entry.itemId, entry.x, entry.z, entry.yaw)
		then
			seen[entry.id] = true
			table.insert(kept, table.clone(entry))
		elseif
			type(entry) == "table"
			and DecorFootprint.size(entry.itemId) ~= nil
			and type(state.decorInventory) == "table"
		then
			local itemId = entry.itemId :: string
			state.decorInventory[itemId] = math.min(crateCount(state, itemId) + 1, GameConfig.Advent.DecorMaxCount)
			returned += 1
		end
	end
	return returned
end

-- The crate tile view: placeable ids with a count in ids() order, the placed count and the limit.
function DecorPlacement.crateView(
	state,
	placeable: (id: string) -> boolean
): { items: { { id: string, count: number } }, placed: number, max: number }
	local items = {}
	for _, id in ipairs(DecorFootprint.ids()) do
		local count = crateCount(state, id)
		if count >= 1 and placeable(id) then
			table.insert(items, { id = id, count = count })
		end
	end
	return { items = items, placed = #state.decorPlacements, max = config().MaxPlaced }
end

-- The world yaw (radians) of a placement on a plot facing `facing`: the art front faces the road at 0.
function DecorPlacement.worldYaw(facing: number, yaw: number): number
	return LotArt.roadYaw(facing) + math.rad(yaw)
end

return DecorPlacement
