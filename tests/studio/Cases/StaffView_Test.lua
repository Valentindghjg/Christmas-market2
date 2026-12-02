--!strict
-- CM2-LMSTYLE-b: the Employees tab's hire request, button states and error keys.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local StaffView = require(Shared:WaitForChild("StaffView"))
	local expect = t.expect

	t.test("sends today's hire request through a fake remote (CM2-LMSTYLE-b)", function()
		local calls = {}
		local function fake(action: string, payload: { [string]: any }): any
			table.insert(calls, { action = action, payload = payload })
			return { ok = true }
		end
		for index, role in ipairs({ "Cashier", "LotWorker" }) do
			local response = StaffView.requestHire(fake, role)
			expect.equal(response.ok, true)
			expect.equal(calls[index].action, "Employee.Hire")
			expect.equal(calls[index].payload.employeeId, role)
			local fields = 0
			for _ in pairs(calls[index].payload) do
				fields += 1
			end
			expect.equal(fields, 1)
		end
		expect.equal(#calls, 2)
	end)

	t.test("keeps today's hire button states and errors (CM2-LMSTYLE-b)", function()
		local function state(entry: any, cash: number?, confirming: boolean, busy: boolean): string
			local name, enabled = StaffView.buttonState(entry, cash, confirming, busy)
			return name .. ":" .. tostring(enabled)
		end
		local open = { hireCost = 100 }
		expect.equal(state({ hireCost = 100, locked = true }, 500, false, false), "Locked:false")
		expect.equal(state({ hireCost = 100, hired = true }, 500, false, false), "Hired:false")
		expect.equal(state(open, 50, false, false), "NoFunds:false")
		expect.equal(state(open, nil, false, false), "Hire:true")
		expect.equal(state(open, 100, false, false), "Hire:true")
		expect.equal(state(open, 100, true, false), "Confirm:true")
		expect.equal(state(open, 100, true, true), "Confirm:false")
		expect.equal(state(open, 100, false, true), "Hire:false")
		expect.equal(StaffView.hireable({ hireCost = 100, locked = true }, 500), false)
		expect.equal(StaffView.hireable({ hireCost = 100, hired = true }, 500), false)
		expect.equal(StaffView.hireable(open, 50), false)
		expect.equal(StaffView.hireable(open, 100), true)
		expect.equal(StaffView.errorKey("EmployeeLocked"), "staffLocked")
		expect.equal(StaffView.errorKey("EmployeeCapacity"), "staffCapacityFull")
		expect.equal(StaffView.errorKey("InsufficientFunds"), "insufficientFunds")
		expect.equal(StaffView.errorKey("AlreadyHired"), "staffHired")
		expect.equal(StaffView.errorKey("RateLimited"), "saveErrorRateLimited")
		expect.equal(StaffView.errorKey("Other"), nil)
		expect.equal(StaffView.errorKey(nil), nil)
		expect.equal(StaffView.errorKey(5), nil)
	end)
end
