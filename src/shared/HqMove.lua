--!strict
-- The free fixture move in layout mode (CM2-32/33b; CM2-LAYOUTFREE-b, docs/plans/CM2-LAYOUTFREE-b.md):
-- the spot check of one fixture (H3, H5, N5) and the save change of Fixture.Move. Pure; shared by
-- the server and the client preview. Never requires BusinessState.
local GameConfig = require(script.Parent.GameConfig)
local HqFrame = require(script.Parent.HqFrame)
local NpcPath = require(script.Parent.NpcPath)
local Stocking = require(script.Parent.Stocking)

local HqMove = {}

type Box = HqFrame.Box
type Point = NpcPath.Point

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

local function sameSpot(a: HqFrame.Placement, b: HqFrame.Placement): boolean
	return a.x == b.x and a.z == b.z and a.yaw == b.yaw
end

-- The boxes fixture `id` at `spot` may not overlap (H3, H4): KeepClear without the fixture ids and
-- IgnoredIds, every other fixture's boxes in its frame, the work yard (except for the Netting at
-- its default spot) and the break area.
local function fixedBoxes(input: Stocking.LayoutInput, id: string, spot: HqFrame.Placement): { Box }
	local list: { Box } = {}
	local ignored = GameConfig.HqMove.IgnoredIds
	for _, box in ipairs(GameConfig.Placement.KeepClear) do
		if not HqFrame.isFixtureId(box.id) and table.find(ignored, box.id) == nil then
			table.insert(list, box :: any)
		end
	end
	for _, other in ipairs(GameConfig.HqMove.FixtureIds) do
		if other ~= id then
			for _, box in ipairs(HqFrame.memberBoxes(input.hq, other)) do
				table.insert(list, box)
			end
		end
	end
	if not (id == "Netting" and sameSpot(spot, HqFrame.defaultOf("Netting"))) then
		table.insert(list, GameConfig.HqMove.WorkYard :: any)
	end
	local breakBox = Stocking.breakAreaBox(input.breakArea)
	if breakBox ~= nil then
		table.insert(list, breakBox :: any)
	end
	return list
end

local function nettingPoint(layout: HqFrame.Layout, p: { x: number, z: number }): Point
	local x, z = HqFrame.memberPoint(layout, "Netting", p.x, p.z)
	return { x = x, z = z }
end

-- H5: customers reach the end of every station's queue, every cashier post and every counter
-- pickup approach from aisle 1 (HqUnreachable). N5: staff reach the machine and its racks from the
-- bays, and the counter and the pickup row from the output rack (NetUnreachable).
local function reachable(layout: HqFrame.Layout, lotLevel: number): string?
	local from = NpcPath.aisle(1)
	for station = 1, STATIONS do
		if not NpcPath.routeFound(from, NpcPath.queueSlot(4, station, layout), lotLevel, STATIONS, layout) then
			return "HqUnreachable"
		end
		if not NpcPath.routeFound(from, NpcPath.staffPoint(station, layout), lotLevel, STATIONS, layout) then
			return "HqUnreachable"
		end
	end
	-- CM2-32/33b Amendment 2 B4: and every counter pickup approach (staff carry trees there).
	for k = 1, #GameConfig.Customers.CounterPickup.Approach do
		if not NpcPath.routeFound(from, NpcPath.counterApproach(k, layout), lotLevel, STATIONS, layout) then
			return "HqUnreachable"
		end
	end
	local S = GameConfig.Staff
	local bays: Point = { x = S.BayApproachX, z = -22 }
	local output = nettingPoint(layout, S.OutputRackApproach)
	for _, target in ipairs({
		nettingPoint(layout, S.NettingApproach),
		nettingPoint(layout, S.InputRackApproach),
		output,
	}) do
		if not NpcPath.routeFound(bays, target, lotLevel, STATIONS, layout) then
			return "NetUnreachable"
		end
	end
	for _, target in ipairs({ NpcPath.counterApproach(1, layout), { x = S.Pickup.FirstX, z = S.Pickup.ApproachZ } }) do
		if not NpcPath.routeFound(output, target, lotLevel, STATIONS, layout) then
			return "NetUnreachable"
		end
	end
	return nil
end

-- Checks fixture `fixtureId` at `spot` in the order UnknownFixture -> InvalidPlacement ->
-- OutsideLot -> KeepClear -> TooClose (trees, then decor) -> HqUnreachable / NetUnreachable.
function HqMove.checkInput(input: Stocking.LayoutInput, fixtureId: unknown, spot: unknown): (boolean, string?)
	if not HqFrame.isFixtureId(fixtureId) then
		return false, "UnknownFixture"
	end
	if not HqFrame.isPlacement(spot) then
		return false, "InvalidPlacement"
	end
	local id = fixtureId :: string
	local at = spot :: HqFrame.Placement
	local layout = table.clone(input.hq or HqFrame.defaultLayout())
	layout[id] = at
	local boxes = HqFrame.memberBoxes(layout, id)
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
	local fixed = fixedBoxes(input, id, at)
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
	local code = reachable(layout, lotLevel)
	if code ~= nil then
		return false, code
	end
	return true, nil
end

-- The spot check against the save's lot, layout, trees, decor and break area.
function HqMove.check(state, fixtureId: unknown, spot: unknown): (boolean, string?)
	return HqMove.checkInput(Stocking.layoutInput(state), fixtureId, spot)
end

-- Fixture.Move {fixtureId, x, z, yaw}: every check runs before the first change; returns
-- (true, copy of the new spot) or (false, code). `busy` refuses with NetBusy for the Netting,
-- else HqBusy.
function HqMove.move(state, payload, busy: boolean): (boolean, any)
	local fixtureId = if type(payload) == "table" then payload.fixtureId else nil
	if not HqFrame.isFixtureId(fixtureId) then
		return false, "UnknownFixture"
	end
	if busy then
		return false, if fixtureId == "Netting" then "NetBusy" else "HqBusy"
	end
	local spot = { x = payload.x, z = payload.z, yaw = payload.yaw }
	local ok, code = HqMove.checkInput(Stocking.layoutInput(state), fixtureId, spot)
	if not ok then
		return false, code
	end
	state.fixtures = HqFrame.layoutOf(state)
	state.fixtures[fixtureId] = { x = payload.x, z = payload.z, yaw = payload.yaw }
	return true, table.clone(state.fixtures[fixtureId])
end

return HqMove
