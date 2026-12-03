--!strict
-- CM2-35a: bounded saved sales stats (per day, per species, supplier buying) and their summary.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local SalesStats = require(Shared:WaitForChild("SalesStats"))
	local expect = t.expect

	local function newState(day: number)
		local state = BusinessState.new("personal:42", 42)
		state.dayCycle.day = day
		return state
	end

	t.test("sale lands on today", function()
		local state = newState(3)
		SalesStats.noteSale(state, "FrasierFir", 128)
		local days = state.salesStats.days
		expect.equal(#days, 1)
		expect.equal(days[1].day, 3)
		expect.equal(days[1].sold, 1)
		expect.equal(days[1].saleValue, 128)
		expect.equal(days[1].revenue, 128)
		expect.equal(state.salesStats.soldBySpecies.FrasierFir, 1)
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("bounded days", function()
		local state = newState(1)
		for day = 1, 31 do
			state.dayCycle.day = day
			SalesStats.noteSale(state, "FrasierFir", 10)
		end
		expect.equal(#state.salesStats.days, 30)
		expect.equal(state.salesStats.days[1].day, 2)
		expect.equal(state.salesStats.days[30].day, 31)
		expect.truthy(SalesStats.isValid(state.salesStats))
	end)

	t.test("clock set back", function()
		local state = newState(5)
		SalesStats.noteSale(state, "FrasierFir", 10)
		state.dayCycle.day = 4
		SalesStats.noteSale(state, "FrasierFir", 10)
		expect.equal(#state.salesStats.days, 1)
		expect.equal(state.salesStats.days[1].day, 5)
		expect.equal(state.salesStats.days[1].sold, 2)
	end)

	t.test("rollover starts today anew", function()
		local state = newState(7)
		SalesStats.noteSale(state, "FrasierFir", 10)
		SalesStats.noteSale(state, "FrasierFir", 10)
		state.dayCycle.day = 8
		SalesStats.noteSale(state, "FrasierFir", 10)
		local summary = SalesStats.summary(state)
		expect.equal(summary.day, 8)
		expect.equal(summary.soldToday, 1)
		expect.equal(#state.salesStats.days, 2)
		expect.equal(state.salesStats.days[1].sold, 2)
		state.sales = 3
		expect.equal(SalesStats.summary(state).totalSold, 3)
	end)

	t.test("summary", function()
		local state = newState(10)
		state.salesStats.days = {
			{ day = 2, sold = 9, saleValue = 900, revenue = 900 },
			{ day = 5, sold = 4, saleValue = 400, revenue = 400 },
			{ day = 9, sold = 1, saleValue = 100, revenue = 100 },
			{ day = 10, sold = 3, saleValue = 100, revenue = 150 },
		}
		state.salesStats.soldBySpecies = { E = 1, B = 5, A = 5, C = 3, D = 2, F = 7 }
		state.sales = 17
		state.revenue = 1550
		state.layout.placements.x = { speciesId = "FrasierFir", sizeId = "Small" }
		local summary = SalesStats.summary(state)
		expect.equal(summary.day, 10)
		expect.equal(summary.soldToday, 3)
		expect.equal(summary.revenueToday, 150)
		-- (100 + 3 // 2) // 3 = 33 (33.33 rounds to 33)
		expect.equal(summary.avgPriceToday, 33)
		local last7 = summary.last7
		expect.equal(#last7, 7)
		local want = { 0, 4, 0, 0, 0, 1, 3 } -- days 4..10
		for index = 1, 7 do
			expect.equal(last7[index], want[index])
		end
		expect.equal(#summary.days, 4)
		expect.equal(summary.days[1].day, 2)
		expect.equal(summary.days[1].sold, 9)
		expect.equal(summary.days[1].saleValue, nil)
		local best = summary.bestSellers
		expect.equal(#best, 5)
		local order = { "F", "A", "B", "C", "D" }
		for index = 1, 5 do
			expect.equal(best[index].speciesId, order[index])
		end
		expect.equal(best[1].sold, 7)
		-- 17 / 10 = 1.7; 2 sales over 3 days round to 0.7
		expect.equal(summary.avgSoldPerDay, 1.7)
		state.sales = 2
		state.dayCycle.day = 3
		expect.equal(SalesStats.summary(state).avgSoldPerDay, 0.7)
		expect.equal(summary.totalSold, 17)
		expect.equal(summary.totalRevenue, 1550)
		expect.equal(summary.customersServed, 17)
		expect.equal(summary.treesOnLot, 1)
		-- a 2-tree day of 101 + 100: (201 + 1) // 2 = 101 (100.5 rounds up)
		local two = newState(1)
		SalesStats.noteSale(two, "A", 101)
		SalesStats.noteSale(two, "A", 100)
		expect.equal(SalesStats.summary(two).avgPriceToday, 101)
	end)

	t.test("validation", function()
		local function stats(mutate)
			local value = SalesStats.new()
			value.days = { { day = 1, sold = 1, saleValue = 10, revenue = 10 } }
			mutate(value)
			return SalesStats.isValid(value)
		end
		expect.truthy(stats(function() end))
		expect.falsy(stats(function(value)
			value.days = {
				{ day = 2, sold = 1, saleValue = 10, revenue = 10 },
				{ day = 1, sold = 1, saleValue = 10, revenue = 10 },
			}
		end))
		expect.falsy(stats(function(value)
			value.days = {}
			for day = 1, 31 do
				table.insert(value.days, { day = day, sold = 0, saleValue = 0, revenue = 0 })
			end
		end))
		expect.falsy(stats(function(value)
			for index = 1, 33 do
				value.soldBySpecies["S" .. index] = 1
			end
		end))
		expect.falsy(stats(function(value)
			value.treesBought = -1
		end))
		expect.falsy(stats(function(value)
			value.supplierSpent = 1.5
		end))
		expect.falsy(stats(function(value)
			value.days[1].sold = 0.5
		end))
		expect.falsy(stats(function(value)
			value.soldBySpecies.A = -2
		end))
		expect.falsy(stats(function(value)
			value.days[1].day = 0
		end))
		local state = BusinessState.new("personal:42", 42)
		state.salesStats.treesBought = 0 / 0
		expect.falsy(BusinessState.validate(state))
	end)

	-- CM2-35c: the optional decor counters land on today; a tip is revenue, never a sale.
	t.test("decor counters", function()
		local state = newState(4)
		SalesStats.noteSightseer(state)
		SalesStats.noteSightseer(state)
		SalesStats.noteDecorVisit(state)
		SalesStats.noteTip(state, 12)
		SalesStats.noteTip(state, 0)
		local days = state.salesStats.days
		expect.equal(#days, 1)
		expect.equal(days[1].day, 4)
		expect.equal(days[1].sightseers, 2)
		expect.equal(days[1].decorVisits, 1)
		expect.equal(days[1].tips, 12)
		expect.equal(days[1].revenue, 12)
		expect.equal(days[1].sold, 0)
		expect.equal(days[1].saleValue, 0)
		expect.equal(state.salesStats.tipsTotal, 12)
		local today = SalesStats.decorToday(state)
		expect.equal(today.sightseersToday, 2)
		expect.equal(today.visitsToday, 1)
		expect.equal(today.tipsToday, 12)
		expect.equal(today.tipsTotal, 12)
		state.dayCycle.day = 5
		SalesStats.noteTip(state, 5)
		today = SalesStats.decorToday(state)
		expect.equal(today.sightseersToday, 0)
		expect.equal(today.tipsToday, 5)
		expect.equal(today.tipsTotal, 17)
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("optional fields validation", function()
		local function stats(mutate)
			local value = SalesStats.new()
			value.days = { { day = 1, sold = 1, saleValue = 10, revenue = 10 } }
			mutate(value)
			return SalesStats.isValid(value)
		end
		expect.truthy(stats(function() end))
		expect.truthy(stats(function(value)
			value.days[1].sightseers = 3
			value.days[1].decorVisits = 4
			value.days[1].tips = 12
			value.tipsTotal = 40
		end))
		for _, bad in ipairs({ -1, 1.5, 0 / 0 }) do
			for _, field in ipairs({ "sightseers", "decorVisits", "tips" }) do
				expect.falsy(stats(function(value)
					value.days[1][field] = bad
				end))
			end
			expect.falsy(stats(function(value)
				value.tipsTotal = bad
			end))
		end
	end)
end
