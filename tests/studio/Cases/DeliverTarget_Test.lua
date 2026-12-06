--!strict
-- CM2-HOTFIX1-A: the pure helpers of the target-car marker.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local DeliverTarget = require(Shared:WaitForChild("DeliverTarget"))
	local expect = t.expect

	t.test("orderOf, pulse, bounce", function()
		expect.equal(DeliverTarget.orderOf(3), 3)
		local invalid: { any } = { 0, -1, 2.5, "3" }
		for _, value in invalid do
			expect.equal(DeliverTarget.orderOf(value), nil)
		end
		expect.equal(DeliverTarget.orderOf(nil), nil)
		for step = 0, 200 do
			local time = step * 0.037
			local pulse = DeliverTarget.pulse(time)
			expect.truthy(pulse >= 0.3 and pulse <= 0.8)
			local bounce = DeliverTarget.bounce(time)
			expect.truthy(bounce >= -0.6 and bounce <= 0.6)
		end
		-- Amendment 1: the target label's width.
		expect.truthy(DeliverTarget.labelWidth("#12 · Deliver here!", 21, 130) >= 19 * 21 * 0.6)
		local german = DeliverTarget.labelWidth("#12 · Hier abliefern!", 21, 130)
		expect.truthy(german >= 21 * 21 * 0.6 and german <= 300)
		expect.equal(DeliverTarget.labelWidth("#1", 21, 130), 169)
		expect.equal(DeliverTarget.labelWidth(string.rep("x", 40), 21, 130), 300)
	end)
end
