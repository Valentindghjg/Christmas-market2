-- Slide math of the netting machine animation (CM2-NETANIM).
return function(t)
	local Shared = game:GetService("ReplicatedStorage").Shared
	local NetSlide = require(Shared.NetSlide)
	local expect = t.expect

	t.test("constants", function()
		expect.equal(NetSlide.NET_AT, 0.5)
		expect.equal(NetSlide.CANCEL_GRACE, 0.15)
		expect.equal(NetSlide.RESULT_TIMEOUT, 2)
	end)

	t.test("hold alpha", function()
		expect.equal(NetSlide.holdAlpha(-1, 2), 0)
		expect.equal(NetSlide.holdAlpha(1, 2), 0.5)
		expect.equal(NetSlide.holdAlpha(3, 2), 1)
		expect.equal(NetSlide.holdAlpha(1, 0), 1)
	end)

	t.test("cycle alpha", function()
		expect.equal(NetSlide.cycleAlpha(102.5, 100, 5), 0.5)
		expect.equal(NetSlide.cycleAlpha(99, 100, 5), 0)
		expect.equal(NetSlide.cycleAlpha(106, 100, 5), 1)
		expect.equal(NetSlide.cycleAlpha("x", 100, 5), nil)
		expect.equal(NetSlide.cycleAlpha(1, 100, 0), nil)
	end)

	t.test("business now", function()
		expect.equal(NetSlide.businessNow(100, 30), 130)
		expect.equal(NetSlide.businessNow(100, nil), 100)
		expect.equal(NetSlide.businessNow(100, "x"), 100)
		expect.equal(NetSlide.businessNow(100.25, 0), 100.25)
	end)

	t.test("net switch", function()
		expect.equal(NetSlide.isNetted(0.49), false)
		expect.equal(NetSlide.isNetted(0.5), true)
		expect.equal(NetSlide.isNetted(1), true)
	end)

	t.test("travel", function()
		expect.equal(NetSlide.travel(0, 8, 3), -4)
		expect.equal(NetSlide.travel(0.5, 8, 3), 1.5)
		expect.equal(NetSlide.travel(1, 8, 3), 7)
	end)
end
