--!strict
-- CM2-SPAWN A1.2: the pure character rules of the join from the air.
return function(t)
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local AirSpawn = require(Services:WaitForChild("AirSpawn"))
	local expect = t.expect

	-- A character stand-in: needsCharacter uses only FindFirstChildOfClass and Health.
	local function character(humanoid: any): any
		return {
			FindFirstChildOfClass = function(_, className: string)
				return if className == "Humanoid" then humanoid else nil
			end,
		}
	end

	t.test("needsCharacter: missing, no humanoid, dead, alive", function()
		expect.equal(AirSpawn.needsCharacter(nil), true)
		expect.equal(AirSpawn.needsCharacter(character(nil)), true)
		expect.equal(AirSpawn.needsCharacter(character({ Health = 0 })), true)
		expect.equal(AirSpawn.needsCharacter(character({ Health = 100 })), false)
	end)

	t.test("afterDeath respawns only on a lot", function()
		expect.equal(AirSpawn.afterDeath("Plot_01"), "Respawn")
		expect.equal(AirSpawn.afterDeath(nil), "Clear")
		expect.equal(AirSpawn.afterDeath(5), "Clear")
	end)

	-- CM2-SPAWNbF: re-pivot a fresh character only while it is off target and tries are left.
	t.test("shouldRepivot: off target with tries left", function()
		expect.equal(AirSpawn.shouldRepivot(118, 0, 12, 2), true)
		expect.equal(AirSpawn.shouldRepivot(118, 2, 12, 2), false)
		expect.equal(AirSpawn.shouldRepivot(5, 0, 12, 2), false)
		expect.equal(AirSpawn.shouldRepivot(12, 0, 12, 2), false)
	end)
end
