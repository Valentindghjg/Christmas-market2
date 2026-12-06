--!strict
-- CM2-ONB5: the return cards' lines (docs/plans/CM2-ONB5.md): the returning rule, what waits on the
-- welcome card, what the next visit brings, bad input and the localization keys.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Localization = require(Shared:WaitForChild("Localization"))
	local ReturnHooks = require(Shared:WaitForChild("ReturnHooks"))
	local UiTheme = require(Shared:WaitForChild("UiTheme"))
	local expect = t.expect

	local function ids(lines: { ReturnHooks.Line }): string
		local parts: { string } = {}
		for _, line in ipairs(lines) do
			table.insert(parts, line.id)
		end
		return table.concat(parts, ",")
	end

	local function join(values: { any }?): string
		local parts: { string } = {}
		for _, value in ipairs(values or {}) do
			table.insert(parts, tostring(value))
		end
		return table.concat(parts, "|")
	end

	local function find(lines: { ReturnHooks.Line }, id: string): ReturnHooks.Line?
		for _, line in ipairs(lines) do
			if line.id == id then
				return line
			end
		end
		return nil
	end

	local function input(overrides: { [string]: any }?): ReturnHooks.Input
		local value: { [string]: any } = {
			adventPhase = "Before",
			adventToday = 0,
			adventClaimable = 0,
			dailyClaimable = false,
			dailyNext = 1,
			dailyGroup = "Hidden",
			summary = nil,
		}
		for key, override in pairs(overrides or {}) do
			value[key] = override
		end
		return value :: any
	end

	local function board(claimable: number, rows: { any }): any
		return { quests = { claimable = claimable, quests = rows } }
	end

	t.test("returning rule", function()
		expect.truthy(ReturnHooks.isReturning("Done"))
		expect.truthy(ReturnHooks.isReturning("Skipped"))
		expect.falsy(ReturnHooks.isReturning("Stock"))
		expect.falsy(ReturnHooks.isReturning("Order"))
		expect.falsy(ReturnHooks.isReturning(nil))
		expect.falsy(ReturnHooks.isReturning(1))
	end)

	t.test("welcome lists all five in order", function()
		local summary = {
			quests = { claimable = 2, quests = {} },
			stock = { Fraser_Small = 4, Fraser_Large = 6 },
			goal = { textKey = "hudGoalSellTrees", kind = "SellTrees", target = 2, complete = false, rewardCash = 150 },
		}
		local lines = ReturnHooks.welcomeLines(input({
			adventPhase = "Open",
			adventToday = 5,
			adventClaimable = 3,
			dailyClaimable = true,
			summary = summary,
		}))
		expect.equal(ids(lines), "Advent,Daily,Quests,Stock,Goal")
		expect.equal(lines[1].key, "returnAdvent")
		expect.equal(join(lines[1].args), "3")
		expect.equal(lines[1].rail, "AdventButton")
		expect.equal(lines[2].key, "returnDaily")
		expect.equal(join(lines[2].args), "")
		expect.equal(lines[2].rail, "QuestsButton")
		expect.equal(lines[3].key, "returnQuestsReady")
		expect.equal(join(lines[3].args), "2")
		expect.equal(lines[3].rail, "QuestsButton")
		expect.equal(lines[4].key, "returnStock")
		expect.equal(join(lines[4].args), "10")
		expect.equal(lines[4].rail, nil)
		expect.equal(lines[5].key, "returnGoal")
		expect.equal(lines[5].innerKey, "hudGoalSellTrees")
		expect.equal(join(lines[5].innerArgs), "2")
		expect.equal(lines[5].rail, nil)
	end)

	t.test("welcome skips what is not waiting", function()
		local lines = ReturnHooks.welcomeLines(input({ summary = board(0, {}) }))
		expect.equal(ids(lines), "Stock")
		expect.equal(lines[1].key, "returnStockEmpty")
		expect.equal(join(lines[1].args), "")
		-- A closed Advent phase and no claimable doors show nothing either.
		local closed = ReturnHooks.welcomeLines(input({ adventPhase = "After", adventClaimable = 4 }))
		expect.equal(ids(closed), "Stock")
	end)

	t.test("quest line ready vs open", function()
		local ready = ReturnHooks.welcomeLines(input({ summary = board(2, {}) }))
		local readyLine = find(ready, "Quests")
		expect.truthy(readyLine ~= nil)
		expect.equal((readyLine :: ReturnHooks.Line).key, "returnQuestsReady")
		expect.equal(join((readyLine :: ReturnHooks.Line).args), "2")

		local rows = { { claimed = true }, { claimed = true }, { claimed = true }, { complete = false } }
		local open = ReturnHooks.welcomeLines(input({ summary = board(0, rows) }))
		local openLine = find(open, "Quests")
		expect.truthy(openLine ~= nil)
		expect.equal((openLine :: ReturnHooks.Line).key, "returnQuestsOpen")
		expect.equal(join((openLine :: ReturnHooks.Line).args), "1")

		local done = { { claimed = true }, { claimed = true }, { claimed = true }, { locked = true } }
		expect.equal(find(ReturnHooks.welcomeLines(input({ summary = board(0, done) })), "Quests"), nil)
	end)

	t.test("goal line", function()
		local function goalLine(goal: any): ReturnHooks.Line
			local line = find(ReturnHooks.welcomeLines(input({ summary = { goal = goal } })), "Goal")
			expect.truthy(line ~= nil)
			return line :: ReturnHooks.Line
		end
		local complete = goalLine({
			textKey = "hudGoalSellTrees",
			kind = "SellTrees",
			target = 2,
			complete = true,
			rewardCash = 150,
		})
		expect.equal(complete.key, "returnGoal")
		expect.equal(complete.innerKey, "hudGoalCollect")
		expect.equal(join(complete.innerArgs), UiTheme.formatMoney(150))
		local sell = goalLine({
			textKey = "hudGoalSellTrees",
			kind = "SellTrees",
			target = 3,
			complete = false,
			rewardCash = 150,
		})
		expect.equal(sell.innerKey, "hudGoalSellTrees")
		expect.equal(join(sell.innerArgs), "3")
		local parking = goalLine({
			textKey = "hudGoalParkingTier",
			kind = "ParkingTier",
			target = 2,
			complete = false,
			rewardCash = 200,
		})
		expect.equal(parking.innerKey, "hudGoalParkingTier")
		expect.equal(join(parking.innerArgs), "")
		expect.equal(find(ReturnHooks.welcomeLines(input({ summary = {} })), "Goal"), nil)
	end)

	t.test("session advent", function()
		local ready = ReturnHooks.sessionLines(input({ adventPhase = "Open", adventToday = 5, adventClaimable = 1 }))
		expect.equal(ready[1].key, "returnAdventOne") -- CM2-POLISH-2
		expect.equal(join(ready[1].args), "1")
		expect.equal(ready[1].rail, "AdventButton")
		local tomorrow = ReturnHooks.sessionLines(input({ adventPhase = "Open", adventToday = 5 }))
		expect.equal(find(tomorrow, "Advent"), tomorrow[1])
		expect.equal(tomorrow[1].key, "sessionAdventNext")
		expect.equal(join(tomorrow[1].args), "6")
		expect.equal(tomorrow[1].rail, "AdventButton")
		expect.equal(find(ReturnHooks.sessionLines(input({ adventPhase = "Open", adventToday = 24 })), "Advent"), nil)
		expect.equal(find(ReturnHooks.sessionLines(input({ adventPhase = "Before", adventToday = 5 })), "Advent"), nil)
	end)

	t.test("session daily", function()
		local function dailyLine(overrides: { [string]: any }): ReturnHooks.Line?
			return find(ReturnHooks.sessionLines(input(overrides)), "Daily")
		end
		local ready = dailyLine({ dailyClaimable = true, dailyNext = 2 })
		expect.truthy(ready ~= nil)
		expect.equal((ready :: ReturnHooks.Line).key, "returnDaily")
		expect.equal((ready :: ReturnHooks.Line).rail, "QuestsButton")
		local cash = dailyLine({ dailyNext = 2 })
		expect.truthy(cash ~= nil)
		expect.equal((cash :: ReturnHooks.Line).key, "sessionDailyCash")
		expect.equal(join((cash :: ReturnHooks.Line).args), "2|" .. UiTheme.formatMoney(500))
		expect.equal((cash :: ReturnHooks.Line).rail, "QuestsButton")
		local rep = dailyLine({ dailyNext = 3 })
		expect.truthy(rep ~= nil)
		expect.equal((rep :: ReturnHooks.Line).key, "sessionDailyRep")
		expect.equal(join((rep :: ReturnHooks.Line).args), "3|150")
		local member = dailyLine({ dailyNext = 2, dailyGroup = "Active" })
		expect.truthy(member ~= nil)
		expect.equal(join((member :: ReturnHooks.Line).args), "2|" .. UiTheme.formatMoney(1000))
		for _, bad in { 0, #GameConfig.DailyRewards.Days + 1, 1.5, "2" } do
			expect.equal(dailyLine({ dailyNext = bad }), nil)
		end
	end)

	t.test("one Advent door uses the singular key (CM2-POLISH-2)", function()
		local one = ReturnHooks.welcomeLines(input({ adventPhase = "Open", adventToday = 5, adventClaimable = 1 }))
		expect.equal((find(one, "Advent") :: any).key, "returnAdventOne")
		local three = ReturnHooks.welcomeLines(input({ adventPhase = "Open", adventToday = 5, adventClaimable = 3 }))
		expect.equal((find(three, "Advent") :: any).key, "returnAdvent")
	end)

	t.test("bad input never errors", function()
		local nan = 0 / 0
		local lines = ReturnHooks.welcomeLines(input({
			adventPhase = "Open",
			adventToday = "5",
			adventClaimable = nan,
			dailyClaimable = "yes",
			dailyNext = "2",
			dailyGroup = 5,
			summary = 5,
		}))
		expect.equal(ids(lines), "Stock")
		expect.equal(lines[1].key, "returnStockEmpty")
		expect.equal(#ReturnHooks.sessionLines(input({ adventPhase = "Open", adventToday = nan, dailyNext = nan })), 0)
		local odd = ReturnHooks.welcomeLines(
			input({ summary = { quests = "x", stock = { a = "3", b = nan, c = -1, d = 1.5 }, goal = { textKey = 5 } } })
		)
		expect.equal(ids(odd), "Stock")
		expect.equal(odd[1].key, "returnStockEmpty")
		expect.equal(
			ids(ReturnHooks.welcomeLines(input({ summary = { quests = { claimable = "2", quests = 7 } } }))),
			"Stock"
		)
	end)

	t.test("keys exist and are short", function()
		local function count(text: string, pattern: string): number
			local _, found = string.gsub(text, pattern, "")
			return found
		end
		expect.truthy(#ReturnHooks.KEYS >= 16)
		for _, key in ipairs(ReturnHooks.KEYS) do
			local en = Localization.Strings.en[key]
			local de = Localization.Strings.de[key]
			expect.truthy(type(en) == "string" and en ~= "")
			expect.truthy(type(de) == "string" and de ~= "")
			expect.truthy(count(en, "%S+") <= 6)
			expect.truthy(count(de, "%S+") <= 6)
			expect.equal(count(en, "%%"), count(de, "%%"))
		end
	end)

	t.test("config sane", function()
		local config = GameConfig.ReturnHooks
		expect.truthy(type(config.WelcomeDelaySeconds) == "number" and config.WelcomeDelaySeconds > 0)
		expect.truthy(type(config.WelcomeWaitSeconds) == "number" and config.WelcomeWaitSeconds > 0)
		expect.truthy(type(config.NotifyDelaySeconds) == "number" and config.NotifyDelaySeconds > 0)
	end)
end
