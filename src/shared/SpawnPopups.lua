--!strict
-- CM2-SPAWNPOP: windows that open by themselves after spawn wait the owner-decided extra seconds.
local GameConfig = require(script.Parent.GameConfig)

local SpawnPopups = {}

function SpawnPopups.delay(baseSeconds: number): number
	return baseSeconds + GameConfig.SpawnPopups.ExtraDelaySeconds
end

return SpawnPopups
