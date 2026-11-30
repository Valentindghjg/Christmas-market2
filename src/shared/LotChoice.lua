--!strict
-- Pure choice of the lot a first-time player gets when no glowing lot was tapped (CM2-KID1):
-- the nearest free plot with a known distance; a tie goes to the lower plot number.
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

return LotChoice
