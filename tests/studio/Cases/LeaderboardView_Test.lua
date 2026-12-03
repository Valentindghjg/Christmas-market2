--!strict
-- CM2-G12b: sanitizing the published leaderboard rows and the value formats per board.
return function(t)
	local LeaderboardView =
		require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LeaderboardView"))
	local UiTheme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UiTheme"))
	local expect = t.expect

	t.test("sanitizes rows", function()
		local rows = LeaderboardView.rows({
			{ rank = 3, name = "Carol", value = 30 },
			{ rank = 0, name = "Zero", value = 99 },
			{ rank = 11, name = "Eleven", value = 1 },
			{ rank = 1.5, name = "Half", value = 50 },
			{ rank = 1, name = "Alice", value = 100 },
			{ rank = 1, name = "Duplicate", value = 100 },
			{ rank = 4, name = "NaN", value = 0 / 0 },
			{ rank = 5, name = "Negative", value = -1 },
			"not a table",
			{ rank = 2, name = string.rep("x", 33), value = 60 },
		})
		expect.equal(#rows, 3)
		expect.equal(rows[1].rank, 1)
		expect.equal(rows[1].name, "Alice")
		expect.equal(rows[2].rank, 2)
		expect.equal(rows[2].name, nil)
		expect.equal(rows[2].value, 60)
		expect.equal(rows[3].rank, 3)
		expect.equal(rows[3].name, "Carol")
		expect.equal(#LeaderboardView.rows(nil), 0)
		expect.equal(#LeaderboardView.rows("[]"), 0)
	end)

	t.test("formats values per board", function()
		local key, text = LeaderboardView.valueText("CashEarned", 12345)
		expect.equal(key, "hudCash")
		expect.equal(text, "12,345")
		key, text = LeaderboardView.valueText("Reputation", 1234)
		expect.equal(key, "lbReputation")
		expect.equal(text, "1,234")
		key, text = LeaderboardView.valueText("HoursPlayed", 5400)
		expect.equal(key, "lbHours")
		expect.equal(text, "1.5")
		key, text = LeaderboardView.valueText("RobuxSpent", 1234)
		expect.equal(key, "lbRobux")
		expect.equal(text, "1,234")
		expect.equal(LeaderboardView.rankText(0), nil)
		expect.equal(LeaderboardView.rankText(4), "4")
	end)

	-- CM2-ONB7: the live village board's ranking.
	t.test("villageRanking orders by value then id", function()
		local ranking = LeaderboardView.villageRanking({
			{ id = "b", name = "B", value = 50 },
			{ id = "a", name = "A", value = 50 },
			{ id = "c", name = "C", value = 90 },
		})
		expect.equal(#ranking, 3)
		expect.equal(ranking[1].id, "c")
		expect.equal(ranking[1].rank, 1)
		expect.equal(ranking[2].id, "a")
		expect.equal(ranking[2].rank, 2)
		expect.equal(ranking[3].id, "b")
		expect.equal(ranking[3].rank, 3)
	end)

	t.test("villageRanking drops invalid values and keeps nil names", function()
		local entries: any = {
			{ id = "nan", name = "NaN", value = 0 / 0 },
			{ id = "neg", name = "Negative", value = -1 },
			{ id = "inf", name = "Inf", value = math.huge },
			{ id = 7, name = "Number id", value = 10 },
			{ id = "nameless", value = 20 },
		}
		local ranking = LeaderboardView.villageRanking(entries)
		expect.equal(#ranking, 1)
		expect.equal(ranking[1].id, "nameless")
		expect.equal(ranking[1].name, nil)
		expect.equal(ranking[1].value, 20)
	end)

	t.test("valueText formats the village board as cash", function()
		local key, text = LeaderboardView.valueText("Village", 1500)
		expect.equal(key, "hudCash")
		expect.equal(text, UiTheme.formatMoney(1500))
	end)
end
