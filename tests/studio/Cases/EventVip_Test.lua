--!strict
-- CM2-EVENTVIP: the VIP Night window (shared/EventVip.lua) and its server clock (EventVipClock).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local EventVip = require(Shared:WaitForChild("EventVip"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local EventVipClock = require(Services:WaitForChild("EventVipClock"))
	local expect = t.expect
	local Config = GameConfig.EventVip

	local function withConfig(overrides: { [string]: any }): { [string]: any }
		local config = table.clone(Config) :: { [string]: any }
		for key, value in overrides do
			config[key] = value
		end
		return config
	end

	local function expectPhase(now: number, phase: string, left: number)
		local result = EventVip.phaseAt(now)
		expect.equal(result.phase, phase)
		expect.equal(result.secondsLeft, left)
	end

	t.test("phase boundaries", function()
		expectPhase(Config.AnnounceAt - 1, "None", 0)
		expectPhase(Config.AnnounceAt, "Announce", 86400)
		expectPhase(Config.StartsAt - 1, "Announce", 1)
		expectPhase(Config.StartsAt, "Active", 18000)
		expectPhase(Config.EndsAt - 1, "Active", 1)
		expectPhase(Config.EndsAt, "None", 0)
	end)

	t.test("multiplier only inside the window", function()
		expect.equal(EventVip.multiplierAt(Config.StartsAt), 3)
		expect.equal(EventVip.multiplierAt(Config.EndsAt - 1), 3)
		expect.equal(EventVip.multiplierAt(Config.StartsAt - 1), 1)
		expect.equal(EventVip.multiplierAt(Config.EndsAt), 1)
	end)

	t.test("invalid config is off", function()
		local inside = Config.StartsAt + 10
		for _, config in
			{
				withConfig({ Enabled = false }),
				withConfig({ StartsAt = Config.EndsAt }),
				withConfig({ AnnounceAt = Config.StartsAt + 1 }),
			}
		do
			expect.equal(EventVip.phaseAt(inside, config).phase, "None")
			expect.equal(EventVip.phaseAt(Config.AnnounceAt, config).phase, "None")
			expect.equal(EventVip.multiplierAt(inside, config), 1)
		end
		for _, multiplier in { 1, 1.5, 11, 0 / 0 } do
			expect.equal(EventVip.multiplierAt(inside, withConfig({ PriceMultiplier = multiplier })), 1)
		end
	end)

	t.test("formatDuration", function()
		expect.equal(EventVip.formatDuration(18000), "5:00:00")
		expect.equal(EventVip.formatDuration(86400), "24:00:00")
		expect.equal(EventVip.formatDuration(59.2), "0:01:00")
		expect.equal(EventVip.formatDuration(0), "0:00:00")
		expect.equal(EventVip.formatDuration(-3), "0:00:00")
	end)

	t.test("clock test offset", function()
		local ok, err = pcall(function()
			EventVipClock.setOffsetForTest(Config.StartsAt - os.time())
			expect.truthy(EventVipClock.activeNow())
			expect.equal(EventVipClock.multiplierNow(), 3)
			EventVipClock.setOffsetForTest(nil)
			local now = os.time()
			local clockNow = EventVipClock.now()
			expect.truthy(clockNow >= now and clockNow <= now + 1)
		end)
		EventVipClock.setOffsetForTest(nil)
		if not ok then
			error(err, 0)
		end
	end)
end
