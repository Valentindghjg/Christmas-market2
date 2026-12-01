--!strict
-- AirSpawn: pure character rules of the join from the air (CM2-SPAWN). CharacterAutoLoads is
-- off, so the server decides when a player needs a new character and what a death leads to.
local AirSpawn = {}

-- True without a living character: none, none with a Humanoid, or a dead one.
function AirSpawn.needsCharacter(character: any): boolean
	if character == nil then
		return true
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return humanoid == nil or humanoid.Health <= 0
end

-- What follows the respawn delay of a death: a new character on a lot, none without one.
function AirSpawn.afterDeath(plotId: unknown): "Respawn" | "Clear"
	return if type(plotId) == "string" then "Respawn" else "Clear"
end

-- True while a fresh character stands off its spawn target and re-pivots are left (CM2-SPAWNbF).
function AirSpawn.shouldRepivot(distance: number, repivots: number, range: number, maxRepivots: number): boolean
	return distance > range and repivots < maxRepivots
end

return AirSpawn
