--!strict
-- Route after a refused Save.Start in the save panel (CM2-SPAWNc); pure, no Roblox API.
local JoinRoute = {}

export type StartRoute = "Teleport" | "Lost" | "NeedLot" | "Rehold" | "Error"

-- code: the refusal's errorCode; holding: the panel holds a lot; reheld: it already held the lot
-- again once for this Start.
function JoinRoute.afterStartFailure(code: unknown, holding: boolean, reheld: boolean): StartRoute
	if code == "SaveInUseElsewhere" then
		return "Teleport"
	end
	if code == "PlotTaken" then
		return "Lost"
	end
	if not holding then
		return if code == "NoHold" then "NeedLot" else "Error"
	end
	if reheld then
		return "Error"
	end
	return "Rehold"
end

return JoinRoute
