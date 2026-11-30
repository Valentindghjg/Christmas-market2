--!strict
-- CM2-ONB1: the milestone diff behind the funnel (docs/plans/CM2-ONB1.md).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local CompanyMilestones = require(Services:WaitForChild("CompanyMilestones"))
	local expect = t.expect

	t.test("a sale and an order are reported, the sale first", function()
		local state = BusinessState.new("personal:42", 42)
		local before = CompanyMilestones.mark(state)
		expect.equal(before.sales, 0)
		expect.equal(before.last, nil)
		state.sales += 1
		BusinessState.record(state, "OrderPlaced", -100)
		local names = CompanyMilestones.diff(before, state)
		expect.equal(table.concat(names, ","), "Sold,Ordered")
		-- The same mark after the change reports nothing again.
		expect.equal(#CompanyMilestones.diff(CompanyMilestones.mark(state), state), 0)
	end)

	t.test("other changes report nothing", function()
		local state = BusinessState.new("personal:42", 42)
		BusinessState.record(state, "OrderPlaced", -100)
		local before = CompanyMilestones.mark(state)
		expect.equal(#CompanyMilestones.diff(before, state), 0)
		BusinessState.record(state, "SellBack", 50)
		expect.equal(#CompanyMilestones.diff(before, state), 0)
	end)
end
