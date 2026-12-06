--!strict
-- CM2-ONB4: the goal ladder (docs/plans/CM2-ONB4.md): config, view, progress, claims and the
-- load-time fill of onboarding.goalStep.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local GoalLadder = require(Shared:WaitForChild("GoalLadder"))
	local expect = t.expect

	local function isInteger(value: any): boolean
		return type(value) == "number" and value == math.floor(value)
	end

	t.test("ladder config is valid", function()
		local ladder = GameConfig.Goals.Ladder
		expect.equal(#ladder, 8)
		expect.equal(GoalLadder.count(), 8)
		local lastSell = -1
		for _, goal in ipairs(ladder) do
			local info = GoalLadder.KINDS[goal.kind]
			expect.truthy(info ~= nil)
			expect.truthy(isInteger(goal.target))
			expect.truthy(goal.target > info.base)
			expect.truthy(isInteger(goal.rewardCash))
			expect.truthy(goal.rewardCash > 0)
			if goal.kind == "SellTrees" then
				expect.truthy(goal.target > lastSell)
				lastSell = goal.target
			end
		end
	end)

	t.test("fresh save shows goal 1", function()
		local state = BusinessState.new()
		local view = GoalLadder.view(state)
		expect.truthy(view ~= nil)
		local shown = view :: GoalLadder.View
		expect.equal(shown.step, 1)
		expect.equal(shown.kind, "SellTrees")
		expect.equal(shown.textKey, "hudGoalSellTrees")
		expect.equal(shown.have, 0)
		expect.equal(shown.target, 2)
		expect.equal(shown.complete, false)
		expect.equal(GoalLadder.fraction(shown), 0)
	end)

	t.test("progress and fraction", function()
		local state = BusinessState.new()
		state.sales = 1
		local view = GoalLadder.view(state) :: GoalLadder.View
		expect.equal(view.have, 1)
		expect.equal(GoalLadder.fraction(view), 1 / 2)
		state.sales = 99
		view = GoalLadder.view(state) :: GoalLadder.View
		expect.equal(view.have, 2)
		expect.equal(view.complete, true)
		state.onboarding.goalStep = 1
		state.progression.parkingTier = 1
		view = GoalLadder.view(state) :: GoalLadder.View
		expect.equal(view.kind, "ParkingTier")
		expect.equal(view.base, 1)
		expect.equal(GoalLadder.fraction(view), 0)
		state.progression.parkingTier = 2
		view = GoalLadder.view(state) :: GoalLadder.View
		expect.equal(GoalLadder.fraction(view), 1)
	end)

	t.test("claim errors", function()
		local state = BusinessState.new()
		local cash = state.cash
		local ok, reason = GoalLadder.claim(state, 1)
		expect.falsy(ok)
		expect.equal(reason, "GoalNotReady")
		expect.equal(state.onboarding.goalStep, 0)
		state.sales = 3
		ok, reason = GoalLadder.claim(state, 2)
		expect.falsy(ok)
		expect.equal(reason, "GoalStale")
		expect.equal(state.onboarding.goalStep, 0)
		state.onboarding.goalStep = 8
		ok, reason = GoalLadder.claim(state, 1)
		expect.falsy(ok)
		expect.equal(reason, "GoalsDone")
		expect.equal(state.onboarding.goalStep, 8)
		expect.equal(GoalLadder.view(state), nil)
		expect.equal(state.cash, cash)
	end)

	t.test("claim advances once", function()
		local state = BusinessState.new()
		state.sales = 2
		local cash, revenue = state.cash, state.revenue
		local ok, reward = GoalLadder.claim(state, 1)
		expect.truthy(ok)
		expect.equal(reward.step, 1)
		expect.equal(reward.cash, 150)
		expect.equal(state.onboarding.goalStep, 1)
		local again, reason = GoalLadder.claim(state, 1)
		expect.falsy(again)
		expect.equal(reason, "GoalStale")
		expect.equal(state.onboarding.goalStep, 1)
		expect.equal(state.cash, cash)
		expect.equal(state.revenue, revenue)
	end)

	t.test("normalize skips met goals without pay", function()
		local state = BusinessState.new()
		state.onboarding.goalStep = nil
		state.sales = 20
		state.progression.parkingTier = 2
		state.staff = { Cashier = 0, LotWorker = 0, LotManager = 0 }
		local cash = state.cash
		GoalLadder.normalize(state)
		expect.equal(state.onboarding.goalStep, 3)
		expect.equal(state.cash, cash)
		local fresh = BusinessState.new()
		fresh.onboarding.goalStep = nil
		GoalLadder.normalize(fresh)
		expect.equal(fresh.onboarding.goalStep, 0)
		local kept = BusinessState.new()
		kept.onboarding.goalStep = 1
		kept.sales = 200
		GoalLadder.normalize(kept)
		expect.equal(kept.onboarding.goalStep, 1)
	end)

	-- CM2-HOTFIX1-A: the goal card's bar shows only for a goal in progress with more than one step.
	t.test("showsBar", function()
		local function view(kind: string, have: number, base: number, target: number, complete: boolean): any
			return {
				step = 1,
				count = 8,
				kind = kind,
				textKey = "x",
				have = have,
				base = base,
				target = target,
				rewardCash = 0,
				complete = complete,
			}
		end
		expect.equal(GoalLadder.showsBar(view("SellTrees", 5, 0, 15, false)), true)
		expect.equal(GoalLadder.showsBar(view("SellTrees", 15, 0, 15, true)), false)
		expect.equal(GoalLadder.showsBar(view("HireStaff", 0, 0, 1, false)), false)
		expect.equal(GoalLadder.showsBar(view("ParkingTier", 1, 1, 2, false)), false)
	end)
end
