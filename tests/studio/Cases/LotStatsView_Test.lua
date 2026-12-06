--!strict
-- CM2-LMTABS: the pure texts of the Lot Manager's Catalog and Analytics tiles.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local Appeal = require(Shared:WaitForChild("Appeal"))
	local Localization = require(Shared:WaitForChild("Localization"))
	local UiTheme = require(Shared:WaitForChild("UiTheme"))
	local LotStatsView = require(Shared:WaitForChild("LotStatsView"))
	local PricingService = require(game:GetService("ServerScriptService").Server.Services.PricingService)
	local AnalyticsService = require(game:GetService("ServerScriptService").Server.Services.AnalyticsService)
	local expect = t.expect

	local function en(key: string, ...: any): string
		return Localization.format("en", key, ...)
	end
	local function de(key: string, ...: any): string
		return Localization.format("de", key, ...)
	end

	local function catalogSummary()
		local state = BusinessState.new("personal:42", 42)
		state.mediumPrices.DouglasFir = 146
		return {
			pricing = PricingService.summary(state),
			stock = { ["DouglasFir:Small"] = 2, ["DouglasFir:Large"] = 3 },
		}
	end

	-- Day 3; sales 5, revenue 2000; days 1 (2 sold) and 3 (3 sold, 500 worth, 650 revenue); two trees on the lot.
	local function analyticsState(day: number?)
		local state = BusinessState.new("personal:42", 42)
		state.dayCycle.day = day or 3
		state.sales = 5
		state.revenue = 2000
		state.customerVisits = 8
		state.walkedOutCustomers = 2
		state.salesStats.days = {
			{ day = 1, sold = 2, saleValue = 300, revenue = 300 },
			{ day = 3, sold = 3, saleValue = 500, revenue = 650 },
		}
		state.salesStats.soldBySpecies = { DouglasFir = 3, NobleFir = 2 }
		state.salesStats.treesBought = 12
		state.salesStats.supplierSpent = 900
		state.layout.placements.a = { speciesId = "DouglasFir", sizeId = "Small" }
		state.layout.placements.b = { speciesId = "NobleFir", sizeId = "Large" }
		state.appeal.lot = 23.6
		return state
	end

	local function analyticsSummary(): any
		return { analytics = AnalyticsService.summary(analyticsState()), day = 3 }
	end

	local function barTexts(charts: any, field: string): string
		local out = {}
		for _, bar in ipairs(charts.bars) do
			table.insert(out, bar[field])
		end
		return table.concat(out, ",")
	end

	t.test("catalog shows price and stock", function()
		local grid = LotStatsView.catalog(catalogSummary(), en)
		expect.equal(grid.title, "Your trees")
		expect.equal(grid.empty, nil)
		expect.equal(#grid.cells, 4)
		local ids = {}
		for _, cell in ipairs(grid.cells) do
			table.insert(ids, cell.id)
		end
		expect.equal(table.concat(ids, ","), "DouglasFir,FrasierFir,NobleFir,BlueSpruce")
		local first = grid.cells[1]
		expect.equal(first.label, "Douglas Fir")
		expect.equal(first.value, "$146")
		expect.equal(first.note, "5 in stock")
		expect.equal(first.icon, "treedouglas")
	end)

	t.test("catalog without data", function()
		local none = LotStatsView.catalog(nil, en)
		expect.equal(#none.cells, 0)
		expect.equal(none.empty, "Loading...")
		local bare = LotStatsView.catalog({}, en)
		expect.equal(#bare.cells, 4)
		expect.equal(bare.cells[1].value, "—")
		expect.equal(bare.cells[1].note, "0 in stock")
		local odd = LotStatsView.catalog({ stock = { ["DouglasFir:Small"] = -4, ["DouglasFir:Medium"] = "x" } }, en)
		expect.equal(odd.cells[1].note, "0 in stock")
	end)

	t.test("analytics cards", function()
		local grid = LotStatsView.analytics(analyticsSummary(), en)
		expect.equal(grid.title, "Day 3")
		expect.equal(grid.empty, nil)
		expect.equal(#grid.cells, 6)
		local values = {}
		local ids = {}
		for _, cell in ipairs(grid.cells) do
			table.insert(values, cell.value)
			table.insert(ids, cell.id)
			expect.equal(cell.note, "")
		end
		expect.equal(table.concat(ids, ","), "onLot,totalSold,soldToday,avgToday,dailyRevenue,totalRevenue")
		expect.equal(table.concat(values, "|"), "2|5|3|$167|$650|$2,000")
	end)

	t.test("analytics without data", function()
		local none = LotStatsView.analytics(nil, en)
		expect.equal(#none.cells, 0)
		expect.equal(none.empty, "Loading...")
		expect.equal(none.title, "Analytics")
		local noAnalytics = LotStatsView.analytics({ day = 2, analytics = nil }, en)
		expect.equal(#noAnalytics.cells, 0)
		expect.equal(noAnalytics.empty, "Loading...")
		local noStats = LotStatsView.analytics({ day = 2, analytics = {} }, en)
		expect.equal(#noStats.cells, 0)
		expect.equal(noStats.empty, "Loading...")
		local summary = analyticsSummary()
		summary.analytics.stats.totalRevenue = 0 / 0
		summary.analytics.stats.treesOnLot = 0 / 0
		local nan = LotStatsView.analytics(summary, en)
		expect.equal(#nan.cells, 6)
		expect.equal(nan.cells[1].value, "—")
		expect.equal(nan.cells[6].value, "—")
		summary.analytics.stats.soldToday = 0
		expect.equal(LotStatsView.analytics(summary, en).cells[4].value, "—")
	end)

	t.test("chart ranges", function()
		local summary = analyticsSummary()
		local week = LotStatsView.charts(summary, "week", en)
		expect.truthy(week)
		expect.equal(week.range, "week")
		expect.equal(barTexts(week, "label"), "D1,D2,D3")
		expect.equal(barTexts(week, "text"), "2,0,3")
		expect.equal(week.chartEmpty, nil)
		expect.equal(#week.ranges, 3)
		local names = week.ranges[1].label .. "|" .. week.ranges[2].label .. "|" .. week.ranges[3].label
		expect.equal(names, "Today|7 days|All time")
		local today = LotStatsView.charts(summary, "today", en)
		expect.equal(#today.bars, 1)
		expect.equal(today.bars[1].label, "Today")
		expect.equal(today.bars[1].text, "3")
		local all = LotStatsView.charts(summary, "all", en)
		expect.equal(barTexts(all, "label"), "D1,D2,D3")
		expect.equal(barTexts(all, "text"), "2,0,3")
		local unknown = LotStatsView.charts(summary, "month", en)
		expect.equal(unknown.range, "week")
		expect.equal(barTexts(unknown, "label"), "D1,D2,D3")
	end)

	t.test("long all-time chart", function()
		local state = analyticsState(12)
		state.salesStats.days = {
			{ day = 2, sold = 1, saleValue = 100, revenue = 100 },
			{ day = 12, sold = 4, saleValue = 400, revenue = 400 },
		}
		local summary = { analytics = AnalyticsService.summary(state), day = 12 }
		local all = LotStatsView.charts(summary, "all", en)
		expect.equal(#all.bars, 11)
		expect.equal(barTexts(all, "label"), "D2,,,,,,,,,,D12")
		expect.equal(barTexts(all, "text"), ",,,,,,,,,,")
		expect.equal(all.bars[1].value, 1)
		expect.equal(all.bars[11].value, 4)
		local week = LotStatsView.charts(summary, "week", en)
		expect.equal(#week.bars, 7)
		expect.equal(week.bars[1].label, "D6")
		expect.equal(week.bars[7].label, "D12")
		expect.equal(week.bars[7].text, "4")
	end)

	t.test("sellers and more stats", function()
		local charts = LotStatsView.charts(analyticsSummary(), "week", en)
		expect.truthy(charts)
		expect.equal(#charts.sellers, 2)
		expect.equal(charts.sellers[1].label, "Douglas Fir")
		expect.equal(charts.sellers[1].text, "3")
		expect.equal(charts.sellers[2].label, "Noble Fir")
		expect.equal(charts.sellers[2].value, 2)
		expect.equal(charts.sellersEmpty, nil)
		local values = {}
		for _, row in ipairs(charts.more) do
			table.insert(values, row.value)
		end
		expect.equal(table.concat(values, "|"), "12|$900|1.7|5|2")
		expect.equal(charts.chartTitle, "Trees sold per day")
		expect.equal(charts.sellersTitle, "Best sellers")
		expect.equal(charts.moreTitle, "More stats")

		local quiet = analyticsState()
		quiet.salesStats.days = {}
		quiet.salesStats.soldBySpecies = {}
		local none = LotStatsView.charts({ analytics = AnalyticsService.summary(quiet), day = 3 }, "week", en)
		expect.truthy(none)
		expect.equal(none.chartEmpty, "No sales yet")
		expect.equal(#none.sellers, 0)
		expect.equal(none.sellersEmpty, "No sales yet")
	end)

	t.test("lot appeal block", function()
		local summary = analyticsSummary()
		local charts = LotStatsView.charts(summary, "week", en)
		expect.truthy(charts)
		expect.equal(charts.appealTitle, "Lot appeal")
		expect.equal(charts.appealValue, "23%")
		expect.equal(charts.appealFill, 0.23)
		expect.equal(#charts.appeal, 2)
		expect.equal(charts.appeal[1].id, "trees")
		expect.equal(charts.appeal[1].value, "2/" .. Appeal.displayCap(analyticsState()))
		expect.equal(charts.appeal[2].id, "kinds")
		expect.equal(charts.appeal[2].value, "2/8")
		expect.equal(charts.appealHint, "Full, varied lots: prices up to +2%")
		expect.equal(LotStatsView.charts(summary, "week", de).appealHint, "Volle, bunte Plätze: Preise bis +2%")
		summary.analytics.appeal.percent = 250
		expect.equal(LotStatsView.charts(summary, "week", en).appealFill, 1)
	end)

	-- CM2-35c: the Decorations block from summary.analytics.decor.
	t.test("decor block", function()
		local summary = analyticsSummary()
		summary.analytics.decor = {
			percent = 16,
			extraStoppingPercent = 2,
			sightseersToday = 3,
			visitsToday = 4,
			tipsToday = 12,
			tipsTotal = 40,
		}
		local charts: any = LotStatsView.charts(summary, "week", en)
		expect.equal(charts.decorTitle, "Decorations")
		expect.equal(charts.decorValue, "16%")
		expect.equal(charts.decorFill, 0.16)
		local ids, values = {}, {}
		for _, row in ipairs(charts.decor) do
			table.insert(ids, row.id)
			table.insert(values, row.value)
		end
		expect.equal(table.concat(ids, ","), "extra,sightseers,visits,tipsToday,tipsTotal")
		expect.equal(table.concat(values, ","), "+2%,3,4,$12,$40")
		expect.equal(charts.decor[1].label, "Extra customers")
		expect.equal(charts.decorHint, "More and bigger decor: more visitors and tips")
		local german: any = LotStatsView.charts(summary, "week", de)
		expect.equal(german.decorTitle, "Dekoration")
		expect.equal(german.decorHint, "Mehr und größere Deko: mehr Besucher und Trinkgeld")
		summary.analytics.decor = nil
		local none: any = LotStatsView.charts(summary, "week", en)
		expect.equal(none.decorValue, "0%")
		expect.equal(none.decorFill, 0)
		values = {}
		for _, row in ipairs(none.decor) do
			table.insert(values, row.value)
		end
		expect.equal(table.concat(values, ","), "+0%,0,0,$0,$0")
	end)

	t.test("charts without data", function()
		expect.equal(LotStatsView.charts(nil, "week", en), nil)
		expect.equal(LotStatsView.charts({}, "week", en), nil)
		expect.equal(LotStatsView.charts({ analytics = {} }, "week", en), nil)
		local bare = LotStatsView.charts({ analytics = { stats = {} } }, "week", en)
		expect.truthy(bare)
		expect.equal(#bare.bars, 1)
		expect.equal(bare.bars[1].label, "D1")
		expect.equal(bare.bars[1].value, 0)
		expect.equal(bare.chartEmpty, "No sales yet")
		for _, row in ipairs(bare.more) do
			expect.equal(row.value, "—")
		end
		expect.equal(bare.appealValue, "0%")
		expect.equal(bare.appealFill, 0)
		expect.equal(bare.appealHint, "Full, varied lots: prices up to +2%")
	end)

	t.test("chartsLayout fits every screen", function()
		local SIZES = { { 667, 317 }, { 844, 390 }, { 1280, 720 }, { 1920, 1080 } }
		local TOP = 300
		local function bottomOf(box: any): number
			return box.y + box.h
		end
		local function appendAll(target: { any }, list: { any })
			for _, box in ipairs(list) do
				table.insert(target, box)
			end
		end
		for _, size in ipairs(SIZES) do
			local m = UiTheme.metrics(size[1], size[2])
			local manager = UiTheme.hudLayout(m, 0).manager
			local W = math.floor(UiTheme.managerLayout(m, manager).body.w)
			for _, barCount in ipairs({ 1, 7, 30 }) do
				for _, sellerCount in ipairs({ 0, 5 }) do
					local charts: any = LotStatsView.charts(analyticsSummary(), "week", en)
					charts.bars = {}
					for index = 1, barCount do
						table.insert(charts.bars, { label = "", text = "", value = index % 5 })
					end
					charts.sellers = {}
					for index = 1, sellerCount do
						table.insert(charts.sellers, { id = "x" .. index, label = "x", text = "1", value = index })
					end
					local layout = LotStatsView.chartsLayout(m, W, TOP, charts)
					local all: { any } = {
						layout.chartTitle,
						layout.chart,
						layout.chartEmpty,
						layout.sellersTitle,
						layout.moreTitle,
						layout.appealTitle,
						layout.appealValue,
						layout.appealTrack,
						layout.appealFill,
						layout.appealHint,
						layout.decorTitle,
						layout.decorValue,
						layout.decorTrack,
						layout.decorFill,
						layout.decorHint,
					}
					appendAll(all, layout.ranges)
					appendAll(all, layout.bars)
					appendAll(all, layout.barValues)
					appendAll(all, layout.barLabels)
					appendAll(all, layout.sellerNames)
					appendAll(all, layout.sellerCounts)
					appendAll(all, layout.sellerBars)
					appendAll(all, layout.moreLabels)
					appendAll(all, layout.moreValues)
					appendAll(all, layout.appealLabels)
					appendAll(all, layout.appealValues)
					appendAll(all, layout.decorLabels)
					appendAll(all, layout.decorValues)
					if layout.sellersEmpty ~= nil then
						table.insert(all, layout.sellersEmpty)
					end
					for _, box in ipairs(all) do
						expect.truthy(box.w >= 0 and box.h >= 0)
						expect.truthy(box.x >= 0 and box.x + box.w <= W)
						expect.truthy(box.y >= TOP)
					end
					expect.equal(#layout.bars, barCount)
					expect.equal(#layout.sellerBars, sellerCount)
					expect.equal(layout.sellersEmpty ~= nil, sellerCount == 0)
					expect.equal(#layout.ranges, 3)
					for index, range in ipairs(layout.ranges) do
						expect.truthy(range.w >= UiTheme.MinTouch and range.h >= UiTheme.MinTouch)
						for other = index + 1, 3 do
							expect.falsy(UiTheme.overlaps(range, layout.ranges[other]))
						end
					end
					for index, bar in ipairs(layout.bars) do
						expect.truthy(bar.y >= layout.chart.y and bottomOf(bar) <= bottomOf(layout.chart))
						expect.truthy(layout.barValues[index].y >= layout.chart.y)
						expect.truthy(layout.barLabels[index].y >= bottomOf(layout.chart))
					end
					expect.truthy(layout.chartTitle.y < layout.ranges[1].y)
					expect.truthy(bottomOf(layout.ranges[1]) <= layout.chart.y)
					expect.truthy(layout.chart.y < layout.sellersTitle.y)
					expect.truthy(layout.sellersTitle.y < layout.moreTitle.y)
					expect.truthy(layout.moreTitle.y < layout.appealTitle.y)
					expect.truthy(layout.appealTitle.y < layout.appealHint.y)
					expect.truthy(bottomOf(layout.appealHint) <= layout.decorTitle.y)
					expect.truthy(layout.decorTitle.y < layout.decorHint.y)
					expect.equal(#layout.decorLabels, #charts.decor)
					expect.equal(layout.height, bottomOf(layout.decorHint))
				end
			end
		end
	end)

	-- CM2-ANALYTICSBARS: fixed slot per day, zero day = stub, bar width capped, baseline under the bars.
	t.test("barSlot gives fixed slots, stubs and a baseline", function()
		local m = UiTheme.metrics(1280, 720)
		local manager = UiTheme.hudLayout(m, 0).manager
		local W = math.floor(UiTheme.managerLayout(m, manager).body.w)
		local charts: any = LotStatsView.charts(analyticsSummary(), "week", en)
		charts.bars = {
			{ label = "D1", text = "5", value = 5 },
			{ label = "D2", text = "0", value = 0 },
			{ label = "D3", text = "10", value = 10 },
		}
		local layout = LotStatsView.chartsLayout(m, W, 300, charts)
		local slotW = W / 3
		for index = 1, 3 do
			local label = layout.barLabels[index]
			expect.truthy(math.abs(label.w - slotW) <= 1)
			expect.truthy(math.abs(label.x - (index - 1) * slotW) <= 1)
			local bar = layout.bars[index]
			expect.truthy(bar.x >= label.x and bar.x + bar.w <= label.x + label.w)
			expect.truthy(bar.y + bar.h <= layout.baseline.y)
		end
		expect.truthy(layout.bars[2].h > 0 and layout.bars[2].h < layout.bars[1].h)
		expect.truthy(layout.bars[3].h > layout.bars[1].h)
		expect.equal(layout.baseline.x, 0)
		expect.equal(layout.baseline.w, W)
		local one = LotStatsView.barSlot(1, 1, 1000, 200, 18, 4, 4, 4, 56)
		expect.equal(one.w, 56)
		expect.equal(one.slotW, 1000)
	end)

	t.test("German", function()
		expect.equal(LotStatsView.analytics(analyticsSummary(), de).title, "Tag 3")
		expect.equal(LotStatsView.catalog(catalogSummary(), de).cells[1].note, "5 auf Lager")
	end)

	-- CM2-G9d D4: the catalog shows only the species unlocked at the summary's HQ level.
	t.test("catalog hides locked species", function()
		local state = BusinessState.new("personal:42", 42)
		local one = LotStatsView.catalog({
			pricing = PricingService.summary(state),
			stock = {},
			progression = { hq = { level = 1 } },
		}, en)
		expect.equal(#one.cells, 4)
		state.progression.hqLevel = 2
		local two = LotStatsView.catalog({
			pricing = PricingService.summary(state),
			stock = {},
			progression = { hq = { level = 2 } },
		}, en)
		expect.equal(#two.cells, 8)
		expect.equal(two.cells[5].id, "BalsamFir")
	end)

	-- CM2-V2-SPT: the catalog adds the special trees in the summary's `specials` list.
	t.test("catalog shows unlocked specials", function()
		local state = BusinessState.new("personal:42", 42)
		local with = LotStatsView.catalog({
			pricing = PricingService.summary(state, { HollyberrySpruce = true }),
			stock = {},
			progression = { hq = { level = 1 } },
			specials = { "HollyberrySpruce" },
		}, en)
		expect.equal(#with.cells, 5)
		expect.equal(with.cells[5].id, "HollyberrySpruce")
		expect.equal(with.cells[5].label, "Hollyberry Spruce")
		expect.equal(with.cells[5].icon, "treehollyberry")
		local without = LotStatsView.catalog({
			pricing = PricingService.summary(state),
			stock = {},
			progression = { hq = { level = 1 } },
		}, en)
		expect.equal(#without.cells, 4)
		for _, cell in ipairs(without.cells) do
			expect.falsy(cell.id == "HollyberrySpruce" or cell.id == "FrostcrownFir")
		end
	end)
end
