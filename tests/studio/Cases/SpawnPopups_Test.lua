--!strict
-- CM2-SPAWNPOP: the one extra wait for auto-opening windows (docs/plans/CM2-SPAWNPOP.md).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local SpawnPopups = require(Shared:WaitForChild("SpawnPopups"))
	local expect = t.expect

	t.test("extra delay is five seconds", function()
		expect.equal(GameConfig.SpawnPopups.ExtraDelaySeconds, 5)
	end)

	t.test("delay adds the extra wait", function()
		expect.equal(SpawnPopups.delay(0), 5)
		expect.equal(SpawnPopups.delay(2), 7)
		expect.equal(SpawnPopups.delay(300), 305)
	end)

	t.test("welcome follows the quest panel", function()
		expect.truthy(SpawnPopups.delay(GameConfig.ReturnHooks.WelcomeDelaySeconds) >= SpawnPopups.delay(0) + 2)
	end)
end
