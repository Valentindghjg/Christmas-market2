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

	t.test("firstSale reports only the first sale", function()
		local state = BusinessState.new("personal:42", 42)
		local before = CompanyMilestones.mark(state)
		state.sales += 1
		state.cash += 40
		expect.equal(CompanyMilestones.firstSale(before, state), 40)
		-- The second sale is not the first.
		local second = CompanyMilestones.mark(state)
		state.sales += 1
		state.cash += 40
		expect.equal(CompanyMilestones.firstSale(second, state), nil)
		-- No change reports nothing.
		expect.equal(CompanyMilestones.firstSale(CompanyMilestones.mark(state), state), nil)
		-- A first sale that lowered the cash reports 0.
		local fresh = BusinessState.new("personal:43", 43)
		local freshBefore = CompanyMilestones.mark(fresh)
		fresh.sales += 1
		fresh.cash -= 5
		expect.equal(CompanyMilestones.firstSale(freshBefore, fresh), 0)
	end)

	t.test("the first-sale handler runs once per save", function()
		local service: any = { _sessions = {} }
		CompanyMilestones.install(service)
		local calls: { { any } } = {}
		service:setFirstSaleHandler(function(companyId: string, amount: number)
			table.insert(calls, { companyId, amount })
		end)
		local state = BusinessState.new("personal:42", 42)
		local session = { state = state }
		service._sessions.c = session
		local before = CompanyMilestones.mark(state)
		state.sales += 1
		state.cash += 40
		service:_syncMilestones("c", session, before)
		expect.equal(#calls, 1)
		expect.equal(calls[1][1], "c")
		expect.equal(calls[1][2], 40)
		-- A second sale is not a first sale.
		local second = CompanyMilestones.mark(state)
		state.sales += 1
		state.cash += 40
		service:_syncMilestones("c", session, second)
		expect.equal(#calls, 1)
		-- A session that is no longer the save's current one reports nothing.
		local other = BusinessState.new("personal:44", 44)
		local otherBefore = CompanyMilestones.mark(other)
		other.sales += 1
		service:_syncMilestones("gone", { state = other }, otherBefore)
		expect.equal(#calls, 1)
	end)
end
