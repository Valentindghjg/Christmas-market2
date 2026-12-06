--!strict
-- Return hooks (CM2-ONB5, docs/plans/CM2-ONB5.md): which lines the "Welcome back!" card (what waits) and
-- the "Come back tomorrow!" card (what the next visit brings) show. Pure functions over the Advent*/Daily*
-- player attributes and one company summary; bad types read as absent, nothing here errors or pays.
local DailyRewards = require(script.Parent.DailyRewards)
local GameConfig = require(script.Parent.GameConfig)
local UiTheme = require(script.Parent.UiTheme)

local ReturnHooks = {}

export type Line = {
	id: string,
	key: string,
	args: { any },
	innerKey: string?,
	innerArgs: { any }?,
	rail: string?,
}

export type Input = {
	adventPhase: any,
	adventToday: any,
	adventClaimable: any,
	dailyClaimable: any,
	dailyNext: any,
	dailyGroup: any,
	summary: any,
}

-- Every key the two cards use (the localization test walks it).
ReturnHooks.KEYS = {
	"returnWelcomeTitle",
	"returnAdvent",
	"returnAdventOne", -- CM2-POLISH-2
	"returnDaily",
	"returnQuestsReady",
	"returnQuestsOpen",
	"returnStock",
	"returnStockEmpty",
	"returnGoal",
	"returnGo",
	"sessionTitle",
	"sessionAdventNext",
	"sessionDailyCash",
	"sessionDailyRep",
	"sessionOpenSaves",
	"sessionStay",
	"sessionOk",
} :: { string }

local function isCount(value: any): boolean
	return type(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and value >= 0
		and value == math.floor(value)
end

-- A save that finished or skipped the tutorial.
function ReturnHooks.isReturning(step: any): boolean
	return step == "Done" or step == "Skipped"
end

local function adventLine(input: Input): Line?
	if input.adventPhase == "Open" and isCount(input.adventClaimable) and input.adventClaimable >= 1 then
		-- CM2-POLISH-2: one door uses the singular key (args unchanged).
		local key = if input.adventClaimable == 1 then "returnAdventOne" else "returnAdvent"
		return { id = "Advent", key = key, args = { input.adventClaimable }, rail = "AdventButton" }
	end
	return nil
end

local function dailyReadyLine(input: Input): Line?
	if input.dailyClaimable == true then
		return { id = "Daily", key = "returnDaily", args = {}, rail = "QuestsButton" }
	end
	return nil
end

local function questsLine(summary: any): Line?
	local board = if type(summary) == "table" then summary.quests else nil
	if type(board) ~= "table" then
		return nil
	end
	if isCount(board.claimable) and board.claimable >= 1 then
		return { id = "Quests", key = "returnQuestsReady", args = { board.claimable }, rail = "QuestsButton" }
	end
	local open = 0
	if type(board.quests) == "table" then
		for _, row in ipairs(board.quests) do
			if type(row) == "table" and row.complete ~= true and row.claimed ~= true and row.locked ~= true then
				open += 1
			end
		end
	end
	if open >= 1 then
		return { id = "Quests", key = "returnQuestsOpen", args = { open }, rail = "QuestsButton" }
	end
	return nil
end

local function stockLine(summary: any): Line
	local sum = 0
	local stock = if type(summary) == "table" then summary.stock else nil
	if type(stock) == "table" then
		for _, count in pairs(stock) do
			if isCount(count) then
				sum += count
			end
		end
	end
	if sum > 0 then
		return { id = "Stock", key = "returnStock", args = { sum } }
	end
	return { id = "Stock", key = "returnStockEmpty", args = {} }
end

local function goalLine(summary: any): Line?
	local goal = if type(summary) == "table" then summary.goal else nil
	if type(goal) ~= "table" or type(goal.textKey) ~= "string" then
		return nil
	end
	local innerKey = goal.textKey
	local innerArgs: { any } = {}
	if goal.complete == true and isCount(goal.rewardCash) then
		innerKey = "hudGoalCollect"
		innerArgs = { UiTheme.formatMoney(goal.rewardCash) }
	elseif goal.kind == "SellTrees" and isCount(goal.target) then
		innerArgs = { goal.target }
	end
	return { id = "Goal", key = "returnGoal", args = {}, innerKey = innerKey, innerArgs = innerArgs }
end

-- What waits for a returning save, in card order.
function ReturnHooks.welcomeLines(input: Input): { Line }
	local lines: { Line } = {}
	local advent = adventLine(input)
	if advent then
		table.insert(lines, advent)
	end
	local daily = dailyReadyLine(input)
	if daily then
		table.insert(lines, daily)
	end
	local quests = questsLine(input.summary)
	if quests then
		table.insert(lines, quests)
	end
	table.insert(lines, stockLine(input.summary))
	local goal = goalLine(input.summary)
	if goal then
		table.insert(lines, goal)
	end
	return lines
end

-- What the next visit brings: tomorrow's Advent door and the next daily gift (or what is ready now).
function ReturnHooks.sessionLines(input: Input): { Line }
	local lines: { Line } = {}
	local advent = adventLine(input)
	if advent then
		table.insert(lines, advent)
	elseif
		input.adventPhase == "Open"
		and isCount(input.adventToday)
		and input.adventToday >= 1
		and input.adventToday <= 23
	then
		table.insert(lines, {
			id = "Advent",
			key = "sessionAdventNext",
			args = { input.adventToday + 1 },
			rail = "AdventButton",
		})
	end
	local daily = dailyReadyLine(input)
	if daily then
		table.insert(lines, daily)
	else
		local nextDay = input.dailyNext
		if isCount(nextDay) and nextDay >= 1 and nextDay <= #GameConfig.DailyRewards.Days then
			local reward = DailyRewards.rewardFor(nextDay, input.dailyGroup == "Active")
			if reward.cash > 0 then
				table.insert(lines, {
					id = "Daily",
					key = "sessionDailyCash",
					args = { nextDay, UiTheme.formatMoney(reward.cash) },
					rail = "QuestsButton",
				})
			else
				table.insert(lines, {
					id = "Daily",
					key = "sessionDailyRep",
					args = { nextDay, reward.reputation },
					rail = "QuestsButton",
				})
			end
		end
	end
	return lines
end

return ReturnHooks
