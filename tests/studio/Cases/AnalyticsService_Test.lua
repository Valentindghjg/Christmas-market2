--!strict
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local AnalyticsService = require(game:GetService("ServerScriptService").Server.Services.AnalyticsService)
	local expect = t.expect

	t.test("returns bounded aggregate sales metrics", function()
		local state = BusinessState.new("personal:42", 42)
		state.customerVisits = 4
		state.abandonedCustomers = 3
		state.walkedOutCustomers = 2
		state.sales = 1
		state.revenue = 66
		local summary = AnalyticsService.summary(state)
		expect.equal(summary.conversionRate, 0.25)
		expect.equal(summary.averageSale, 66)
		expect.equal(summary.abandonedCustomers, 3)
		expect.equal(summary.walkedOutCustomers, 2)
	end)

	-- CM2-35a: Company.GetSummary's analytics carry the sales stats and the lot appeal.
	t.test("summary carries stats and appeal", function()
		local SalesStats = require(Shared:WaitForChild("SalesStats"))
		local state = BusinessState.new("personal:42", 42)
		state.layout.placements.a = { speciesId = "FrasierFir", sizeId = "Small" }
		SalesStats.noteSale(state, "FrasierFir", 50)
		SalesStats.noteSale(state, "DouglasFir", 60)
		state.appeal.lot = 42.5
		state.progression.lotExpansion = 1
		local summary = AnalyticsService.summary(state)
		expect.equal(summary.stats.soldToday, 2)
		expect.equal(summary.stats.soldToday, state.salesStats.days[1].sold)
		expect.equal(summary.appeal.percent, 42)
		expect.equal(summary.appeal.displayCap, 24)
		expect.equal(summary.appeal.displayed, 1)
		expect.equal(summary.appeal.maxBonusPercent, 2)
		expect.equal(summary.revenue, state.revenue)
	end)

	-- CM2-35c: the analytics carry the Decorations block.
	t.test("summary carries decor", function()
		local SalesStats = require(Shared:WaitForChild("SalesStats"))
		local state = BusinessState.new("personal:42", 42)
		table.insert(state.decorPlacements, { id = "decor:a", itemId = "MarketLightArch", x = 0, z = -30, yaw = 0 })
		SalesStats.noteTip(state, 7)
		local summary = AnalyticsService.summary(state)
		expect.equal(summary.decor.percent, 12) -- CM2-DECORECON-a: LightArch 10 of Cap 80
		expect.equal(summary.decor.tipsTotal, 7)
		expect.equal(summary.decor.tipsToday, 7)
	end)
end
