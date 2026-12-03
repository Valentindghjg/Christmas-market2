--!strict
-- CM2-LMTABS: the pure texts of the Lot Manager's Catalog and Analytics tiles.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local Localization = require(Shared:WaitForChild("Localization"))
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

	local function analyticsSummary()
		local state = BusinessState.new("personal:42", 42)
		state.customerVisits = 5
		state.sales = 3
		state.revenue = 1234
		state.spent = 5000
		state.walkedOutCustomers = 2
		return { analytics = AnalyticsService.summary(state), placementCount = 7, day = 2 }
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
		expect.equal(grid.title, "Day 2")
		expect.equal(grid.empty, nil)
		expect.equal(#grid.cells, 6)
		local values = {}
		local ids = {}
		for _, cell in ipairs(grid.cells) do
			table.insert(values, cell.value)
			table.insert(ids, cell.id)
			expect.equal(cell.note, "")
		end
		expect.equal(table.concat(ids, ","), "onLot,sold,avgPrice,revenue,spent,walkedOut")
		expect.equal(table.concat(values, "|"), "7|3|$411|$1,234|$5,000|2")
	end)

	t.test("analytics without data", function()
		local none = LotStatsView.analytics(nil, en)
		expect.equal(#none.cells, 0)
		expect.equal(none.empty, "Loading...")
		expect.equal(none.title, "Analytics")
		local noAnalytics = LotStatsView.analytics({ day = 2, analytics = nil }, en)
		expect.equal(#noAnalytics.cells, 0)
		expect.equal(noAnalytics.empty, "Loading...")
		local summary = analyticsSummary()
		summary.analytics.revenue = 0 / 0
		summary.placementCount = 0 / 0
		local nan = LotStatsView.analytics(summary, en)
		expect.equal(#nan.cells, 6)
		expect.equal(nan.cells[1].value, "—")
		expect.equal(nan.cells[4].value, "—")
	end)

	t.test("German", function()
		expect.equal(LotStatsView.analytics(analyticsSummary(), de).title, "Tag 2")
		expect.equal(LotStatsView.catalog(catalogSummary(), de).cells[1].note, "5 auf Lager")
	end)
end
