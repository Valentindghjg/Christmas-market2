--!strict
-- Lot appeal (CM2-35a, docs/plans/CM2-35a.md): a saved 0..100 value that slowly moves toward a
-- target from the trees on display and their kinds (species x size) while the save is loaded;
-- customers then accept prices up to GameConfig.Appeal.MaxToleranceBonus higher. Requires only
-- GameConfig and Progression, so BusinessState and CustomerSelection can require it.
local GameConfig = require(script.Parent.GameConfig)
local Progression = require(script.Parent.Progression)

local Appeal = {}

export type Value = { lot: number }
export type View = {
	percent: number,
	displayed: number,
	displayCap: number,
	kinds: number,
	kindsCap: number,
	maxBonusPercent: number,
}

local function isFinite(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function Appeal.new(): Value
	return { lot = 0 }
end

function Appeal.isValid(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local lot = (value :: any).lot
	return isFinite(lot) and lot >= 0 and lot <= 100
end

-- Trees on display (reserved ones count, they are still on display) and distinct species:size kinds.
function Appeal.counts(state): (number, number)
	local displayed = 0
	local kinds = 0
	local seen = {}
	local layout = if type(state) == "table" then state.layout else nil
	local placements = if type(layout) == "table" then layout.placements else nil
	if type(placements) ~= "table" then
		return 0, 0
	end
	for _, placement in pairs(placements) do
		if type(placement) == "table" and type(placement.speciesId) == "string" then
			displayed += 1
			local kind = placement.speciesId .. ":" .. tostring(placement.sizeId)
			if not seen[kind] then
				seen[kind] = true
				kinds += 1
			end
		end
	end
	return displayed, kinds
end

function Appeal.displayCap(state): number
	local config = GameConfig.Appeal
	return config.DisplayCapBase + config.DisplayCapPerLotLevel * Progression.lotLevel(state)
end

function Appeal.target(state): number
	local config = GameConfig.Appeal
	local displayed, kinds = Appeal.counts(state)
	return 100
		* (
			config.DisplayWeight * math.min(1, displayed / Appeal.displayCap(state))
			+ config.KindsWeight * math.min(1, kinds / config.KindsCap)
		)
end

-- Moves the lot appeal toward the target for at most MaxStepSeconds (no offline growth).
-- Returns true when the whole percent changed.
function Appeal.advance(state, seconds: number): boolean
	if not isFinite(seconds) or seconds <= 0 then
		return false
	end
	if type(state) ~= "table" or not Appeal.isValid(state.appeal) then
		return false
	end
	local config = GameConfig.Appeal
	local s = math.min(seconds, config.MaxStepSeconds)
	local old = state.appeal.lot
	local target = Appeal.target(state)
	local new = old
	if old < target then
		new = math.min(target, old + config.RisePerMinute * s / 60)
	elseif old > target then
		new = math.max(target, old - config.FallPerMinute * s / 60)
	end
	new = math.clamp(new, 0, 100)
	state.appeal.lot = new
	return math.floor(old) ~= math.floor(new)
end

function Appeal.percent(state): number
	if type(state) ~= "table" or not Appeal.isValid(state.appeal) then
		return 0
	end
	return math.floor(state.appeal.lot)
end

function Appeal.priceTolerance(state): number
	return 1 + GameConfig.Appeal.MaxToleranceBonus * Appeal.percent(state) / 100
end

function Appeal.view(state): View
	local displayed, kinds = Appeal.counts(state)
	return {
		percent = Appeal.percent(state),
		displayed = displayed,
		displayCap = Appeal.displayCap(state),
		kinds = kinds,
		kindsCap = GameConfig.Appeal.KindsCap,
		maxBonusPercent = 2,
	}
end

return Appeal
