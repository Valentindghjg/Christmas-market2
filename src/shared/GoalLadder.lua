--!strict
-- Goal ladder of one save (CM2-ONB4, docs/plans/CM2-ONB4.md): a fixed list of next goals in
-- `GameConfig.Goals.Ladder`, read from lifetime save state (sales, parking, staff, lot, HQ).
-- Only the number of goals collected is saved (`onboarding.goalStep`); pure functions, no cash.
local GameConfig = require(script.Parent.GameConfig)

local GoalLadder = {}

GoalLadder.KINDS = {
	SellTrees = { base = 0 },
	ParkingTier = { base = 1 },
	HireStaff = { base = 0 },
	LotExpansion = { base = 0 },
	HqLevel = { base = 1 },
} :: { [string]: { base: number } }

export type View = {
	step: number,
	count: number,
	kind: string,
	textKey: string,
	have: number,
	base: number,
	target: number,
	rewardCash: number,
	complete: boolean,
}

local function isFiniteInteger(value: unknown): boolean
	return type(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and value == math.floor(value)
end

local function number(value: unknown, fallback: number): number
	if type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge then
		return value
	end
	return fallback
end

local function baseOf(kind: string): number
	local info = GoalLadder.KINDS[kind]
	return if info then info.base else 0
end

function GoalLadder.count(): number
	return #GameConfig.Goals.Ladder
end

function GoalLadder.have(state: any, kind: string): number
	local base = baseOf(kind)
	if type(state) ~= "table" then
		return base
	end
	local progression = if type(state.progression) == "table" then state.progression else {}
	if kind == "SellTrees" then
		return number(state.sales, base)
	elseif kind == "ParkingTier" then
		return number(progression.parkingTier, base)
	elseif kind == "HireStaff" then
		if type(state.staff) ~= "table" then
			return base
		end
		local total = 0
		for _, role in GameConfig.Staff.Roles do
			total += number(state.staff[role], 0)
		end
		return total
	elseif kind == "LotExpansion" then
		return number(progression.lotExpansion, base)
	elseif kind == "HqLevel" then
		return number(progression.hqLevel, base)
	end
	return base
end

function GoalLadder.met(state: any, index: number): boolean
	local goal = GameConfig.Goals.Ladder[index]
	if goal == nil then
		return false
	end
	return GoalLadder.have(state, goal.kind) >= goal.target
end

function GoalLadder.isStep(value: unknown): boolean
	return value == nil
		or (isFiniteInteger(value) and (value :: number) >= 0 and (value :: number) <= GoalLadder.count())
end

function GoalLadder.stepOf(state: any): number
	local onboarding = if type(state) == "table" then state.onboarding else nil
	local step = if type(onboarding) == "table" then onboarding.goalStep else nil
	if step ~= nil and GoalLadder.isStep(step) then
		return step
	end
	return 0
end

-- Load-time fill of the optional `goalStep` (no schema bump): a save without it skips the goals
-- it already meets, without pay. Idempotent; never touches cash.
function GoalLadder.normalize(state: any)
	if type(state) ~= "table" or type(state.onboarding) ~= "table" or state.onboarding.goalStep ~= nil then
		return
	end
	local step = 0
	while step < GoalLadder.count() and GoalLadder.met(state, step + 1) do
		step += 1
	end
	state.onboarding.goalStep = step
end

function GoalLadder.view(state: any): View?
	local step = GoalLadder.stepOf(state)
	local count = GoalLadder.count()
	if step >= count then
		return nil
	end
	local index = step + 1
	local goal = GameConfig.Goals.Ladder[index]
	local base = baseOf(goal.kind)
	return {
		step = index,
		count = count,
		kind = goal.kind,
		textKey = "hudGoal" .. goal.kind,
		have = math.clamp(GoalLadder.have(state, goal.kind), base, goal.target),
		base = base,
		target = goal.target,
		rewardCash = goal.rewardCash,
		complete = GoalLadder.met(state, index),
	}
end

-- Marks goal `step` collected when it is the current one and met. The caller credits the cash.
function GoalLadder.claim(state: any, step: number): (boolean, any)
	local current = GoalLadder.stepOf(state)
	if current >= GoalLadder.count() then
		return false, "GoalsDone"
	end
	if step ~= current + 1 then
		return false, "GoalStale"
	end
	if not GoalLadder.met(state, step) then
		return false, "GoalNotReady"
	end
	state.onboarding.goalStep = step
	return true, { step = step, cash = GameConfig.Goals.Ladder[step].rewardCash }
end

function GoalLadder.fraction(view: View): number
	return math.clamp((view.have - view.base) / math.max(1, view.target - view.base), 0, 1)
end

-- CM2-HOTFIX1-A: the goal card shows a progress bar only for a goal in progress with more than one
-- step (a complete goal and a one-step goal show none).
function GoalLadder.showsBar(view: View): boolean
	return view.complete ~= true and view.target - view.base > 1
end

return GoalLadder
