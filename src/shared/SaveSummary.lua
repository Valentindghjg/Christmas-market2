--!strict
-- Pure save summary (CM2-SAVESTAT): the day, cash and rating a save card shows without loading
-- the save. Kept in the player profile entry (`summary`, profile v2); primitives only.
local SaveSummary = {}

SaveSummary.MAX_DAY = 100000
SaveSummary.MAX_CASH = 1e12

export type Summary = { day: number, cash: number, ratingTenths: number? }

local KEYS = { day = true, cash = true, ratingTenths = true }

local function isIntegerIn(value: unknown, minimum: number, maximum: number): boolean
	return type(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and value == math.floor(value)
		and value >= minimum
		and value <= maximum
end

function SaveSummary.isValid(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local summary = value :: { [any]: any }
	for key in pairs(summary) do
		if not KEYS[key] then
			return false
		end
	end
	if not isIntegerIn(summary.day, 1, SaveSummary.MAX_DAY) then
		return false
	end
	if not isIntegerIn(summary.cash, 0, SaveSummary.MAX_CASH) then
		return false
	end
	return summary.ratingTenths == nil or isIntegerIn(summary.ratingTenths, 10, 50)
end

function SaveSummary.equal(a: Summary?, b: Summary?): boolean
	if a == nil or b == nil then
		return a == nil and b == nil
	end
	return a.day == b.day and a.cash == b.cash and a.ratingTenths == b.ratingTenths
end

function SaveSummary.copy(s: Summary): Summary
	return { day = s.day, cash = s.cash, ratingTenths = s.ratingTenths }
end

return SaveSummary
