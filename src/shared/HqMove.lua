--!strict
-- The free HQ move in layout mode (CM2-32/33b, docs/plans/CM2-32-33b.md): the spot check of the
-- HQ group (H3, H5) and the save change of Hq.Move. Pure; shared by the server and the client
-- preview. Never requires BusinessState.
local GameConfig = require(script.Parent.GameConfig)
local HqFrame = require(script.Parent.HqFrame)
local NpcPath = require(script.Parent.NpcPath)
local Stocking = require(script.Parent.Stocking)

local HqMove = {}

type Box = HqFrame.Box

local STATIONS = 3

local function finite(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function level(input: Stocking.LayoutInput): number
	local value = if finite(input.lotExpansion) then input.lotExpansion else 0
	return math.clamp(value, 0, GameConfig.Progression.LotExpansion.maxLevel)
end

-- Strict overlap: touching boxes pass (H3).
local function overlaps(a: Box, b): boolean
	return a.minX < b.maxX and b.minX < a.maxX and a.minZ < b.maxZ and b.minZ < a.maxZ
end

-- The fixed keep-clear boxes (H3, H4): KeepClear without the group and IgnoredIds, the browse
-- netting zone, the work yard and the break area.
local function fixedBoxes(input: Stocking.LayoutInput): { Box }
	local list: { Box } = {}
	local ignored = GameConfig.HqMove.IgnoredIds
	for _, box in ipairs(GameConfig.Placement.KeepClear) do
		if not HqFrame.isGroupId(box.id) and table.find(ignored, box.id) == nil then
			table.insert(list, box :: any)
		end
	end
	table.insert(list, GameConfig.Customers.Npc.BrowseNettingZone :: any)
	table.insert(list, GameConfig.HqMove.WorkYard :: any)
	local breakBox = Stocking.breakAreaBox(input.breakArea)
	if breakBox ~= nil then
		table.insert(list, breakBox :: any)
	end
	return list
end

-- H5: customers reach the end of every station's queue and every cashier post from aisle 1.
local function reachable(spot: HqFrame.Placement, lotLevel: number): boolean
	local from = NpcPath.aisle(1)
	for station = 1, STATIONS do
		if not NpcPath.routeFound(from, NpcPath.queueSlot(4, station, spot), lotLevel, STATIONS, spot) then
			return false
		end
		if not NpcPath.routeFound(from, NpcPath.staffPoint(station, spot), lotLevel, STATIONS, spot) then
			return false
		end
	end
	-- CM2-32/33b Amendment 2 B4: and every counter pickup approach (staff carry trees there).
	for k = 1, #GameConfig.Customers.CounterPickup.Approach do
		if not NpcPath.routeFound(from, NpcPath.counterApproach(k, spot), lotLevel, STATIONS, spot) then
			return false
		end
	end
	return true
end

-- Checks the HQ group at `spot` in the order InvalidPlacement -> OutsideLot -> KeepClear ->
-- TooClose (trees, then decor) -> HqUnreachable.
function HqMove.checkInput(input: Stocking.LayoutInput, spot: unknown): (boolean, string?)
	if not HqFrame.isPlacement(spot) then
		return false, "InvalidPlacement"
	end
	local hq = spot :: HqFrame.Placement
	local boxes = HqFrame.groupBoxes(hq)
	local placement = GameConfig.Placement
	local lotLevel = level(input)
	local backDepth = placement.LotHalfDepth + placement.BackDepthPerLevel * lotLevel
	for _, box in ipairs(boxes) do
		if
			box.minX < -placement.LotHalfWidth
			or box.maxX > placement.LotHalfWidth
			or box.maxZ > placement.LotHalfDepth
			or box.minZ < -backDepth
		then
			return false, "OutsideLot"
		end
	end
	local fixed = fixedBoxes(input)
	for _, box in ipairs(boxes) do
		for _, other in ipairs(fixed) do
			if overlaps(box, other) then
				return false, "KeepClear"
			end
		end
	end
	for _, box in ipairs(boxes) do
		for _, tree in ipairs(input.trees) do
			if Stocking.hitsBox(tree.x, tree.z, Stocking.radius(tree.sizeId), box) then
				return false, "TooClose"
			end
		end
	end
	for _, box in ipairs(boxes) do
		for _, decor in ipairs(input.decor or {}) do
			if overlaps(box, decor) then
				return false, "TooClose"
			end
		end
	end
	if not reachable(hq, lotLevel) then
		return false, "HqUnreachable"
	end
	return true, nil
end

-- The spot check against the save's lot, trees, decor and break area.
function HqMove.check(state, spot: unknown): (boolean, string?)
	return HqMove.checkInput(Stocking.layoutInput(state), spot)
end

-- Hq.Move {x, z, yaw}: every check runs before the first change; returns (true, copy) or (false, code).
function HqMove.move(state, payload, busy: boolean): (boolean, any)
	if busy then
		return false, "HqBusy"
	end
	local ok, code = HqMove.checkInput(Stocking.layoutInput(state), payload)
	if not ok then
		return false, code
	end
	state.hqPlacement = { x = payload.x, z = payload.z, yaw = payload.yaw }
	return true, table.clone(state.hqPlacement)
end

return HqMove
