--!strict
-- CM2-ONB6: the pure welcome-gift window, guard and eligibility (shared/WelcomeGift.lua).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local AdventCalendar = require(Shared:WaitForChild("AdventCalendar"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local WelcomeGift = require(Shared:WaitForChild("WelcomeGift"))
	local expect = t.expect

	local Config = GameConfig.WelcomeGift
	local START = Config.StartUtc
	local END = Config.EndUtc

	local function facts(createdAt: number, legacyState: string?, welcomeGiftAt: number?)
		return { createdAt = createdAt, legacyState = legacyState or "None", welcomeGiftAt = welcomeGiftAt }
	end

	t.test("window constants are Dec 6 20:00 and Dec 10 08:00 UTC", function()
		expect.equal(START, AdventCalendar.utcTime(2026, 12, 6, 20))
		expect.equal(END, AdventCalendar.utcTime(2026, 12, 10, 8))
		expect.equal(START, 1796587200)
		expect.equal(END, 1796889600)
		expect.truthy(table.find(GameConfig.Advent.DecorItems, Config.DecorId) ~= nil)
	end)

	t.test("the window start is inclusive", function()
		expect.truthy(WelcomeGift.inWindow(START))
		local eligible, code = WelcomeGift.isEligible(facts(START))
		expect.truthy(eligible)
		expect.equal(code, nil)
	end)

	t.test("the window end is exclusive and end - 1 is eligible", function()
		expect.falsy(WelcomeGift.inWindow(END))
		local eligible, code = WelcomeGift.isEligible(facts(END))
		expect.falsy(eligible)
		expect.equal(code, "NotEligible")
		expect.truthy((WelcomeGift.isEligible(facts(END - 1))))
	end)

	t.test("start - 1 is not eligible", function()
		expect.falsy(WelcomeGift.inWindow(START - 1))
		local eligible, code = WelcomeGift.isEligible(facts(START - 1))
		expect.falsy(eligible)
		expect.equal(code, "NotEligible")
		expect.falsy(WelcomeGift.inWindow(START + 0.5))
		expect.falsy(WelcomeGift.inWindow("x"))
		expect.equal(select(2, WelcomeGift.isEligible(nil)), "NotEligible")
	end)

	t.test("a migrated legacy player is not eligible, a new one is", function()
		local eligible, code = WelcomeGift.isEligible(facts(START + 60, "Done"))
		expect.falsy(eligible)
		expect.equal(code, "NotEligible")
		expect.truthy((WelcomeGift.isEligible(facts(START + 60, "None"))))
	end)

	t.test("a set guard is AlreadyGranted", function()
		local eligible, code = WelcomeGift.isEligible(facts(START + 60, "None", START + 120))
		expect.falsy(eligible)
		expect.equal(code, "AlreadyGranted")
		expect.equal(select(2, WelcomeGift.isEligible(facts(START + 60, "None", 0), START)), "AlreadyGranted")
	end)

	t.test("the first-join override replaces createdAt and the legacy rule", function()
		expect.truthy((WelcomeGift.isEligible(facts(START - 86400), START)))
		expect.truthy((WelcomeGift.isEligible(facts(START - 86400, "Done"), START + 60)))
		expect.equal(select(2, WelcomeGift.isEligible(facts(START + 60), END)), "NotEligible")
		expect.equal(select(2, WelcomeGift.isEligible(facts(START + 60), START - 1)), "NotEligible")
	end)

	t.test("isGuard accepts nil and whole numbers >= 0 only", function()
		for _, good in { 0, 1796587200 } do
			expect.truthy(WelcomeGift.isGuard(good))
		end
		expect.truthy(WelcomeGift.isGuard(nil))
		for _, bad in { -1, 1.5, "x", 0 / 0, math.huge } :: { any } do
			expect.falsy(WelcomeGift.isGuard(bad))
		end
	end)
end
