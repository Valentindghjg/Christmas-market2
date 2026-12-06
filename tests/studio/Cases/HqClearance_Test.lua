--!strict
-- CM2-HOTFIX2 Amendment 1: the HQ rebuild clearance check (no fling when the HQ appears around a player).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local HqClearance = require(Shared:WaitForChild("HqClearance"))
	local expect = t.expect

	t.test("old AlpineHut Body box around the feet blocks", function()
		expect.equal(HqClearance.blocks(0, -4.25, 0, 22.8, 7.3, 14.8), true)
	end)

	t.test("standing on the Base floor does not block", function()
		expect.equal(HqClearance.blocks(0, 0.6, 0, 24, 1.2, 16), false)
	end)

	t.test("Desk blocks within the player half width and not beyond", function()
		expect.equal(HqClearance.blocks(0, -1.6, -1.2, 7, 3.2, 0.9), true)
		expect.equal(HqClearance.blocks(0, -1.6, -1.6, 7, 3.2, 0.9), false)
	end)

	t.test("feet above a wall top do not block", function()
		-- AlpineHut WallL (0.6, 7.3, 13.6): its top is at ly = 3.65; feet at 4 are above it.
		expect.equal(HqClearance.blocks(0, 4, 0, 0.6, 7.3, 13.6), false)
	end)

	t.test("constants", function()
		expect.equal(HqClearance.HALF_WIDTH, 1.0)
		expect.equal(HqClearance.HEIGHT, 5.0)
		expect.equal(HqClearance.MAX_STEP, 1.0)
		expect.equal(HqClearance.EXIT_OUT, 4.0)
		expect.equal(HqClearance.EXIT_RISE, 3.0)
		expect.equal(HqClearance.RESTORE_SECONDS, 0.5)
	end)
end
