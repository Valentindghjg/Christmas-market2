--!strict
-- CM2-AUDITFIX1c: the goal card's tap route (docs/plans/CM2-AUDITFIX1c.md).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GoalRoute = require(Shared:WaitForChild("GoalRoute"))
	local expect = t.expect

	local function goal(kind: string, complete: boolean?): any
		return { kind = kind, complete = complete == true, step = 1 }
	end

	t.test("routes", function()
		for kind, card in pairs({
			ParkingTier = "Land_Parking",
			LotExpansion = "Land_LotExpansion",
			HqLevel = "Land_HQ",
		}) do
			local route = GoalRoute.forGoal(goal(kind)) :: GoalRoute.Route
			expect.truthy(route ~= nil)
			expect.equal(route.tab, "Land")
			expect.equal(route.cards[1], card)
			expect.equal(route.button, "Buy")
		end
		local hire = GoalRoute.forGoal(goal("HireStaff")) :: GoalRoute.Route
		expect.truthy(hire ~= nil)
		expect.equal(hire.tab, "Employees")
		expect.equal(hire.cards[1], "Staff_Cashier")
		expect.equal(hire.button, "Hire")
		expect.equal(GoalRoute.forGoal(goal("SellTrees")), nil)
		expect.equal(GoalRoute.forGoal(goal("ParkingTier", true)), nil)
		expect.equal(GoalRoute.forGoal(nil), nil)
	end)

	t.test("tap action", function()
		expect.equal(GoalRoute.tapAction(nil), "Quests")
		expect.equal(GoalRoute.tapAction(goal("SellTrees", true)), "Claim")
		expect.equal(GoalRoute.tapAction(goal("ParkingTier")), "Route")
		expect.equal(GoalRoute.tapAction(goal("SellTrees")), "None")
	end)

	t.test("settings hint", function()
		expect.equal(GoalRoute.settingsHintDue(3), true)
		expect.equal(GoalRoute.settingsHintDue(2), false)
		expect.equal(GoalRoute.settingsHintDue(4), false)
		expect.equal(GoalRoute.settingsHintDue(nil), false)
		expect.equal(GoalRoute.settingsHintDue("3"), false)
		-- Card names: LandTab SPECS and EmployeesTab ROLES (literal lists).
		expect.equal(GoalRoute.Routes.ParkingTier.cards[1], "Land_Parking")
		expect.equal(GoalRoute.Routes.LotExpansion.cards[1], "Land_LotExpansion")
		expect.equal(GoalRoute.Routes.HqLevel.cards[1], "Land_HQ")
		local roles = { "Cashier", "Cashier2", "Cashier3", "LotWorker", "LotWorker2", "Netter", "LotManager" }
		local cards = GoalRoute.Routes.HireStaff.cards
		expect.equal(#cards, #roles)
		for _, role in ipairs(roles) do
			expect.truthy(table.find(cards, "Staff_" .. role) ~= nil)
		end
	end)
end
