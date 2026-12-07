--!strict
-- CM2-ONB1: the onboarding funnel (docs/plans/CM2-ONB1.md): step table, once and ascending,
-- tutorial replay, first-session funnels, failure handling and the time steps.
return function(t)
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local OnboardingFunnel = require(Services:WaitForChild("OnboardingFunnel"))
	local expect = t.expect

	-- A fake AnalyticsService: every call lands in `calls`; `failing` makes each one throw.
	local function fakeAnalytics(failing: boolean?): any
		local analytics: any = { calls = {} }
		local function method(kind: string)
			return function(_self: any, _player: any, ...: any)
				table.insert(analytics.calls, { kind = kind, args = { ... } })
				if failing then
					error("analytics down")
				end
			end
		end
		analytics.LogOnboardingFunnelStepEvent = method("Onboarding")
		analytics.LogFunnelStepEvent = method("Funnel")
		analytics.LogCustomEvent = method("Custom")
		return analytics
	end

	local function fakePlayer(userId: number): any
		return { UserId = userId }
	end

	-- A funnel with a recording delay: `delays` holds {seconds, fn} in call order.
	local function newFunnel(analytics: any): (any, { any })
		local delays: { any } = {}
		local funnel = OnboardingFunnel.new({
			analytics = analytics,
			delay = function(seconds: number, fn: () -> ())
				table.insert(delays, { seconds = seconds, fn = fn })
			end,
		})
		return funnel, delays
	end

	local function onboardingSteps(analytics: any): { number }
		local steps = {}
		for _, call in analytics.calls do
			if call.kind == "Onboarding" then
				table.insert(steps, call.args[1])
			end
		end
		return steps
	end

	t.test("the step table follows the tutorial", function()
		local steps = OnboardingFunnel.Steps
		expect.equal(#steps, 11) -- CM2-TUT5 R5
		local keys: { [string]: boolean } = {}
		local names: { [string]: boolean } = {}
		for index, step in steps do
			expect.equal(step.number, index)
			expect.falsy(keys[step.key])
			expect.falsy(names[step.name])
			keys[step.key] = true
			names[step.name] = true
		end
		-- CM2-TUTDROP: Stock first, the first sale after Checkout, Order last.
		expect.equal(steps[5].name, "Tutorial: Stock")
		expect.equal(steps[6].name, "Tutorial: Checkout")
		expect.equal(steps[7].key, "FirstSale")
		expect.equal(steps[7].name, "First sale")
		expect.equal(steps[8].name, "Tutorial: Net")
		expect.equal(steps[9].name, "Tutorial: Load")
		expect.equal(steps[10].name, "Tutorial: Order")
		expect.equal(steps[11].key, "TutorialDone")
		expect.equal(steps[11].name, "Tutorial done")
	end)

	t.test("buildSteps places the first sale in a new tutorial", function()
		local steps = OnboardingFunnel.buildSteps({ "Carry", "Place", "Sell", "Manager", "Order", "Done" }, "Sell")
		expect.equal(#steps, 11)
		expect.equal(steps[7].key, "Tutorial:Sell")
		expect.equal(steps[8].key, "FirstSale")
		expect.equal(steps[9].key, "Tutorial:Manager")
		expect.equal(steps[11].key, "TutorialDone")
		expect.throws(function()
			OnboardingFunnel.buildSteps({ "Carry", "Done" }, "Done")
		end)
		expect.throws(function()
			OnboardingFunnel.buildSteps({ "Carry", "Done" }, "Sell")
		end)
	end)

	t.test("every step logs once, in order, after the lot", function()
		local analytics = fakeAnalytics()
		local funnel = newFunnel(analytics)
		local player = fakePlayer(1)
		funnel:begin(player, true)
		funnel:mark(player, "SaveChosen")
		funnel:mark(player, "SaveChosen")
		funnel:mark(player, "PlotChosen")
		funnel:tutorial(player, "Stock", false)
		expect.equal(#analytics.calls, 3)
		funnel:mark(player, "AtLot")
		expect.equal(#analytics.calls, 5)
		local steps = onboardingSteps(analytics)
		for index = 1, 5 do
			expect.equal(steps[index], index)
		end
		expect.equal(analytics.calls[5].args[2], "Tutorial: Stock")
		funnel:mark(player, "AtLot")
		funnel:tutorial(player, "Stock", true)
		expect.equal(#analytics.calls, 5)
	end)

	t.test("an ineligible player logs nothing", function()
		local analytics = fakeAnalytics()
		local funnel, delays = newFunnel(analytics)
		local player = fakePlayer(2)
		funnel:begin(player, false)
		funnel:mark(player, "SaveChosen")
		funnel:mark(player, "AtLot")
		funnel:tutorial(player, "Stock", true)
		funnel:tutorial(player, "Skipped", true)
		funnel:milestone(player, "Sold")
		funnel:milestone(player, "Ordered")
		expect.equal(#analytics.calls, 0)
		expect.equal(#delays, 0)
		expect.equal(#funnel:logForTest(2), 0)
	end)

	t.test("a lower step after a higher one is dropped", function()
		local analytics = fakeAnalytics()
		local funnel = newFunnel(analytics)
		local player = fakePlayer(3)
		funnel:begin(player, true)
		funnel:milestone(player, "Sold")
		expect.equal(#analytics.calls, 2)
		funnel:mark(player, "SaveChosen")
		funnel:mark(player, "AtLot")
		expect.equal(#analytics.calls, 2)
		local steps = onboardingSteps(analytics)
		expect.equal(steps[2], 7) -- CM2-TUTDROP: First sale is step 7
	end)

	t.test("Done logs when changed, Skipped logs a custom event and stops", function()
		local analytics = fakeAnalytics()
		local funnel = newFunnel(analytics)
		local done = fakePlayer(4)
		funnel:begin(done, true)
		funnel:mark(done, "AtLot")
		local before = #analytics.calls
		funnel:tutorial(done, "Done", false)
		expect.equal(#analytics.calls, before)
		funnel:tutorial(done, "Done", true)
		expect.equal(#analytics.calls, before + 1)
		expect.equal(analytics.calls[before + 1].args[1], 11)

		local skipped = fakePlayer(5)
		funnel:begin(skipped, true)
		local start = #analytics.calls
		funnel:tutorial(skipped, "Skipped", false)
		expect.equal(#analytics.calls, start)
		funnel:tutorial(skipped, "Skipped", true)
		expect.equal(#analytics.calls, start + 1)
		expect.equal(analytics.calls[start + 1].kind, "Custom")
		expect.equal(analytics.calls[start + 1].args[1], "TutorialSkipped")
		funnel:tutorial(skipped, "Skipped", true)
		funnel:mark(skipped, "SaveChosen")
		funnel:milestone(skipped, "Sold")
		expect.equal(#analytics.calls, start + 1)
	end)

	t.test("the first-session funnel logs each step once without a session ID", function()
		local analytics = fakeAnalytics()
		local funnel = newFunnel(analytics)
		local player = fakePlayer(6)
		funnel:begin(player, true)
		funnel:milestone(player, "Ordered")
		funnel:milestone(player, "Ordered")
		funnel:milestone(player, "Unlocked")
		funnel:milestone(player, "Unlocked")
		expect.equal(#analytics.calls, 3)
		local first, second = analytics.calls[2], analytics.calls[3]
		expect.equal(first.kind, "Funnel")
		expect.equal(first.args[1], "FirstSession")
		expect.equal(first.args[2], nil)
		expect.equal(first.args[3], 1)
		expect.equal(first.args[4], "First order")
		expect.equal(second.args[1], "FirstSession")
		expect.equal(second.args[3], 2)
		expect.equal(second.args[4], "First progression purchase")
	end)

	t.test("a failing analytics call neither throws nor retries", function()
		local analytics = fakeAnalytics(true)
		local funnel = newFunnel(analytics)
		local player = fakePlayer(7)
		funnel:begin(player, true)
		funnel:mark(player, "SaveChosen")
		funnel:mark(player, "SaveChosen")
		funnel:milestone(player, "Ordered")
		expect.equal(#analytics.calls, 3)
		local log = funnel:logForTest(7)
		expect.equal(#log, 3)
		for _, entry in log do
			expect.equal(entry.ok, false)
		end
		expect.equal(log[1].funnel, "Onboarding")
		expect.equal(log[3].funnel, "FirstSession")
	end)

	t.test("the time steps follow the delays and stop after forget", function()
		local analytics = fakeAnalytics()
		local funnel, delays = newFunnel(analytics)
		local player = fakePlayer(8)
		funnel:begin(player, true)
		local seconds = {}
		for _, entry in delays do
			table.insert(seconds, entry.seconds)
		end
		expect.equal(table.concat(seconds, ","), "60,180,300,600,900,1800")
		for _, entry in delays do
			entry.fn()
		end
		expect.equal(#analytics.calls, 7)
		for index = 1, 6 do
			local call = analytics.calls[index + 1]
			expect.equal(call.kind, "Funnel")
			expect.equal(call.args[1], "FirstSessionTime")
			expect.equal(call.args[2], nil)
			expect.equal(call.args[3], index)
		end
		expect.equal(analytics.calls[2].args[4], "Played 1 min")
		expect.equal(analytics.calls[7].args[4], "Played 30 min")

		local gone = fakePlayer(9)
		local before = #delays
		funnel:begin(gone, true)
		funnel:forget(9)
		for index = before + 1, #delays do
			delays[index].fn()
		end
		expect.equal(#analytics.calls, 8)
	end)

	-- CM2-SPAWNbF: a Start join activates before handleSaveAction marks the save.
	t.test("activation logs the save before the plot", function()
		local function expectSteps(actual: { number }, expected: { number })
			expect.equal(#actual, #expected)
			for index, step in expected do
				expect.equal(actual[index], step)
			end
		end

		local startAnalytics = fakeAnalytics()
		local startFunnel = newFunnel(startAnalytics)
		local starter = fakePlayer(10)
		startFunnel:begin(starter, true)
		startFunnel:activated(starter)
		startFunnel:mark(starter, "AtLot")
		expectSteps(onboardingSteps(startAnalytics), { 1, 2, 3, 4 })

		local plotsAnalytics = fakeAnalytics()
		local plotsFunnel = newFunnel(plotsAnalytics)
		local picker = fakePlayer(11)
		plotsFunnel:begin(picker, true)
		plotsFunnel:mark(picker, "SaveChosen")
		plotsFunnel:activated(picker)
		expectSteps(onboardingSteps(plotsAnalytics), { 1, 2, 3 })
	end)
end
