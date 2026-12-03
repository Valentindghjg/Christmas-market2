--!strict
-- Hot chocolate vending machine (CM2-COCOA1, docs/plans/CM2-COCOA1.md). Pure lookups over the
-- save: the machine is the placement item GameConfig.CocoaMachine.Id in decorPlacements (R1); its
-- only crate is the save flag cocoaMachine (R7). Requires only GameConfig, so DecorFootprint,
-- DecorPlacement and BusinessState can require it.
local GameConfig = require(script.Parent.GameConfig)

local CocoaMachine = {}

export type Point = { x: number, z: number }
export type Entry = { id: string, itemId: string, x: number, z: number, yaw: number }

local function config()
	return GameConfig.CocoaMachine
end

CocoaMachine.ID = GameConfig.CocoaMachine.Id

function CocoaMachine.isMachine(id: unknown): boolean
	return id == config().Id
end

-- The first machine entry in decorPlacements, or nil.
function CocoaMachine.placed(state): Entry?
	local list = state.decorPlacements
	if type(list) ~= "table" then
		return nil
	end
	for _, entry in ipairs(list) do
		if type(entry) == "table" and entry.itemId == config().Id then
			return entry
		end
	end
	return nil
end

-- R1: 1 while owned and not placed, else 0.
function CocoaMachine.crateCount(state): number
	if state.cocoaMachine == true and CocoaMachine.placed(state) == nil then
		return 1
	end
	return 0
end

-- R7: the flag is a boolean; at most one machine placement, and only when owned.
function CocoaMachine.isValid(state): boolean
	if type(state.cocoaMachine) ~= "boolean" then
		return false
	end
	local list = state.decorPlacements
	if type(list) ~= "table" then
		return false
	end
	local machines = 0
	for _, entry in ipairs(list) do
		if type(entry) == "table" and entry.itemId == config().Id then
			machines += 1
		end
	end
	if machines > 1 then
		return false
	end
	return machines == 0 or state.cocoaMachine == true
end

-- R3: the stand and face points in the lot frame. Front = (facing * sin y, cos y), y = rad(yaw);
-- stand = centre + front * StandOffset; face = centre - front * FaceOffset.
function CocoaMachine.spots(entry: Entry, facing: number): (Point, Point)
	local y = math.rad(entry.yaw)
	local fx, fz = facing * math.sin(y), math.cos(y)
	local stand = config().StandOffset
	local face = config().FaceOffset
	return { x = entry.x + fx * stand, z = entry.z + fz * stand }, { x = entry.x - fx * face, z = entry.z - fz * face }
end

function CocoaMachine.isBuyer(roll: number): boolean
	return roll < config().BuyChance
end

return CocoaMachine
