--!strict
-- CM2-LMTABS / CM2-35b: the Analytics tile of the Lot Manager (six number cards, the trees-sold chart, the best
-- sellers, more stats, the lot appeal and the decorations (CM2-35c) from the server summary). Read-only; the grid comes from
-- LotStatsView.analytics through StatGrid, the charts from AnalyticsCharts. Studio hook "analyticsdiff" compares
-- the shown texts with strings built straight from the summary.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LotStatsView = require(Shared:WaitForChild("LotStatsView"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent.Parent:WaitForChild("UiKit") :: ModuleScript)
local AnalyticsCharts = require(script.Parent:WaitForChild("AnalyticsCharts") :: ModuleScript)
local StatGrid = require(script.Parent:WaitForChild("StatGrid") :: ModuleScript)

type TabContext = {
	refresh: () -> (),
	summary: () -> any?,
}

local AnalyticsTab = {}

local RANGES = { today = true, week = true, all = true }

local function finite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function countText(value: any): string
	return if finite(value) then UiTheme.formatMoney(value) else UiKit.localized("lmStatsNone")
end

local function moneyText(value: any): string
	return if finite(value)
		then UiKit.localizedFormat("hudCash", UiTheme.formatMoney(value))
		else UiKit.localized("lmStatsNone")
end

local function wholeNumber(value: any): number
	return if finite(value) and value > 0 then math.floor(value) else 0
end

function AnalyticsTab.create(page: ScrollingFrame, context: any)
	local charts = AnalyticsCharts.create(page)
	local handle = StatGrid.create(page, LotStatsView.analytics, charts)

	UiKit.setStudioAction("analyticsdiff", function(arg: string)
		if RANGES[arg] then
			charts.setRange(arg)
		end
		local ctx: TabContext = context
		local summary: any = ctx.summary()
		local analytics: any = if type(summary) == "table" then summary.analytics else nil
		local s: any = if type(analytics) == "table" then analytics.stats else nil
		if type(s) ~= "table" then
			return { ok = false, errorCode = "NoSummary" }
		end
		handle.render(summary)

		local checked = 0
		local diffs = 0
		local mismatches: { string } = {}
		local function compare(name: string, expected: string)
			checked += 1
			local item = page:FindFirstChild(name)
			local shown = if item ~= nil and item:IsA("TextLabel") then item.Text else nil
			if item ~= nil and not item:IsA("TextLabel") then
				local nested = item:FindFirstChild("Value")
				shown = if nested ~= nil and nested:IsA("TextLabel") then nested.Text else nil
			end
			if shown ~= expected then
				diffs += 1
				if #mismatches < 5 then
					table.insert(mismatches, string.format("%s shown %s expected %s", name, tostring(shown), expected))
				end
			end
		end

		compare("Cell_onLot", countText(s.treesOnLot))
		compare("Cell_totalSold", countText(s.totalSold))
		compare("Cell_soldToday", countText(s.soldToday))
		compare(
			"Cell_avgToday",
			if finite(s.soldToday) and s.soldToday > 0
				then moneyText(s.avgPriceToday)
				else UiKit.localized("lmStatsNone")
		)
		compare("Cell_dailyRevenue", moneyText(s.revenueToday))
		compare("Cell_totalRevenue", moneyText(s.totalRevenue))

		compare("MoreValue_bought", countText(s.treesBought))
		compare("MoreValue_supplierSpent", moneyText(s.supplierSpent))
		compare(
			"MoreValue_perDay",
			if finite(s.avgSoldPerDay) then string.format("%.1f", s.avgSoldPerDay) else UiKit.localized("lmStatsNone")
		)
		compare("MoreValue_served", countText(s.customersServed))
		compare("MoreValue_walkedOut", countText(s.walkedOut))

		local appeal: any = if type(analytics.appeal) == "table" then analytics.appeal else {}
		compare("AppealValue", UiKit.localizedFormat("lmAppealPercent", wholeNumber(appeal.percent)))
		compare(
			"AppealRow_trees",
			UiKit.localizedFormat("lmAppealCount", wholeNumber(appeal.displayed), wholeNumber(appeal.displayCap))
		)
		compare(
			"AppealRow_kinds",
			UiKit.localizedFormat("lmAppealCount", wholeNumber(appeal.kinds), wholeNumber(appeal.kindsCap))
		)

		-- CM2-35c: the Decorations block.
		local decor: any = if type(analytics.decor) == "table" then analytics.decor else {}
		compare("DecorValue", UiKit.localizedFormat("lmDecorPercent", wholeNumber(decor.percent)))
		compare("DecorRow_extra", UiKit.localizedFormat("lmDecorExtraValue", wholeNumber(decor.extraStoppingPercent)))
		compare("DecorRow_sightseers", countText(wholeNumber(decor.sightseersToday)))
		compare("DecorRow_visits", countText(wholeNumber(decor.visitsToday)))
		compare("DecorRow_tipsToday", moneyText(wholeNumber(decor.tipsToday)))
		compare("DecorRow_tipsTotal", moneyText(wholeNumber(decor.tipsTotal)))

		local sellers: any = if type(s.bestSellers) == "table" then s.bestSellers else {}
		for index, entry in ipairs(sellers) do
			if type(entry) == "table" then
				compare("SellerCount_" .. index, tostring(wholeNumber(entry.sold)))
			end
		end

		local range = charts.range()
		if range == "today" then
			compare("BarValue_1", tostring(wholeNumber(s.soldToday)))
		elseif range == "week" and type(s.last7) == "table" then
			local day = if finite(s.day) and s.day >= 1 then math.floor(s.day) else 1
			local bars = math.min(#s.last7, day)
			for index = 1, bars do
				compare("BarValue_" .. index, tostring(wholeNumber(s.last7[#s.last7 - bars + index])))
			end
		end

		return {
			ok = true,
			range = range,
			checked = checked,
			diffs = diffs,
			mismatches = mismatches,
			soldToday = s.soldToday,
		}
	end)

	return handle
end

return AnalyticsTab
