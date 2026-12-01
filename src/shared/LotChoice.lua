--!strict
-- Pure choice of the lot a first-time player gets when no glowing lot was tapped (CM2-KID1):
-- the nearest free plot with a known distance; a tie goes to the lower plot number.
local MapLayout = require(script.Parent.MapLayout)

local LotChoice = {}

export type Plot = { plotId: string, number: number, free: boolean }

function LotChoice.nearest(plots: { Plot }, distanceOf: (plotId: string) -> number?): string?
	local bestId: string? = nil
	local bestDistance = math.huge
	local bestNumber = math.huge
	for _, plot in ipairs(plots) do
		if plot.free then
			local distance = distanceOf(plot.plotId)
			if distance ~= nil then
				if distance < bestDistance or (distance == bestDistance and plot.number < bestNumber) then
					bestId = plot.plotId
					bestDistance = distance
					bestNumber = plot.number
				end
			end
		end
	end
	return bestId
end

-- CM2-SPAWN: the lot list's arrow step; wraps both ways (count < 1 counts as 1).
function LotChoice.step(index: number, delta: number, count: number): number
	local size = if count < 1 then 1 else count
	return ((index - 1 + delta) % size) + 1
end

-- CM2-SPAWN: the free plot nearest to the map centre (the start of the lot list).
function LotChoice.nearestToCentre(plots: { Plot }): string?
	local numberOf = {}
	for _, plot in ipairs(plots) do
		numberOf[plot.plotId] = plot.number
	end
	return LotChoice.nearest(plots, function(plotId: string): number?
		local spot = MapLayout.PLOTS[numberOf[plotId]]
		if spot == nil then
			return nil
		end
		return math.sqrt(spot.x ^ 2 + spot.z ^ 2)
	end)
end

return LotChoice
