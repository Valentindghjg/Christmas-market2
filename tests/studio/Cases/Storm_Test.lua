--!strict
-- CM2-STORM: the snowstorm schedule (shared/Storm.lua), pure on the storm clock.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Storm = require(Shared:WaitForChild("Storm"))
	local expect = t.expect
	local Config = GameConfig.Storm

	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-6
	end

	t.test("config is consistent", function()
		expect.equal(Config.IntervalSeconds, 600)
		expect.equal(Config.DurationSeconds, 75)
		expect.equal(Config.SaleMultiplier, 2)
		expect.equal(Config.WarningSeconds, 10)
		for _, key in { "IntervalSeconds", "DurationSeconds", "SaleMultiplier", "WarningSeconds", "RampSeconds" } do
			local value = (Config :: any)[key]
			expect.truthy(value > 0 and math.floor(value) == value)
		end
		expect.truthy(Config.IntervalSeconds > Config.DurationSeconds + Config.WarningSeconds)
		expect.truthy(Config.SaleMultiplier >= 1)
	end)

	t.test("start inclusive, end exclusive", function()
		local start = Storm.phaseAt(600)
		expect.truthy(start.active)
		expect.falsy(start.warning)
		expect.equal(start.secondsLeft, 75)
		expect.truthy(Storm.phaseAt(674.999).active)
		local after = Storm.phaseAt(675)
		expect.falsy(after.active)
		expect.equal(after.secondsLeft, 525)
	end)

	t.test("warning window", function()
		local warning = Storm.phaseAt(590)
		expect.truthy(warning.warning)
		expect.falsy(warning.active)
		expect.equal(warning.secondsLeft, 10)
		expect.falsy(Storm.phaseAt(589.9).warning)
		expect.truthy(Storm.phaseAt(599.99).warning)
	end)

	t.test("multiplier per cycle", function()
		expect.equal(Storm.multiplierAt(1200), 2)
		expect.equal(Storm.multiplierAt(1275), 1)
		expect.equal(Storm.multiplierAt(599.9), 1)
	end)

	t.test("visual ramp", function()
		expect.truthy(near(Storm.visualBlendAt(602), 0.5))
		expect.equal(Storm.visualBlendAt(637), 1)
		expect.truthy(near(Storm.visualBlendAt(673), 0.5))
		expect.equal(Storm.visualBlendAt(700), 0)
	end)

	t.test("bad input is calm", function()
		for _, value in { 0 / 0, math.huge, -math.huge, "x" } :: { any } do
			local phase = Storm.phaseAt(value)
			expect.falsy(phase.active)
			expect.falsy(phase.warning)
			expect.equal(phase.secondsLeft, 0)
			expect.equal(Storm.multiplierAt(value), 1)
			expect.equal(Storm.visualBlendAt(value), 0)
		end
	end)

	t.test("clock text", function()
		expect.equal(Storm.formatClock(75), "1:15")
		expect.equal(Storm.formatClock(9.2), "0:10")
		expect.equal(Storm.formatClock(0), "0:00")
	end)
end
