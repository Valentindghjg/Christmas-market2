--!strict
return function(t)
	local Shared = game:GetService("ReplicatedStorage").Shared
	local BusinessState = require(Shared.BusinessState)
	local EmployeeService = require(game:GetService("ServerScriptService").Server.Services.EmployeeService)
	local expect = t.expect

	t.test("charges one-time cashier hire once", function()
		local state = BusinessState.new("personal:42", 42)
		state.cash = 1200
		expect.truthy(EmployeeService.hire(state, "Cashier"))
		expect.equal(state.cash, 0)
		expect.equal(state.staff.Cashier, 1)
		expect.falsy(EmployeeService.hire(state, "Cashier"))
	end)

	-- CM2-25/26 part b: the Lot Manager needs HQ 4, which CM2-G9 adds.
	t.test("the Lot Manager stays locked until HQ 4", function()
		local state = BusinessState.new("personal:42", 42)
		state.cash = 2000000
		local ok, code = EmployeeService.hire(state, "LotManager")
		expect.falsy(ok)
		expect.equal(code, "EmployeeLocked")
		expect.equal(state.cash, 2000000)
		expect.equal(state.staff.LotManager, 0)
	end)

	-- CM2-G9a: HQ 4 (Mountain Chalet) unlocks the Lot Manager hire.
	t.test("the Lot Manager hires once at HQ 4", function()
		local state = BusinessState.new("personal:42", 42)
		state.progression.hqLevel = 4
		state.cash = 2000000
		expect.truthy(EmployeeService.hire(state, "LotManager"))
		expect.equal(state.cash, 750000)
		expect.equal(state.staff.LotManager, 1)
		local again, code = EmployeeService.hire(state, "LotManager")
		expect.falsy(again)
		expect.equal(code, "AlreadyHired")
		expect.equal(state.cash, 750000)
		expect.equal(EmployeeService.capacity(state), 6)
	end)

	t.test("hiring respects the employee capacity", function()
		local state = BusinessState.new("personal:42", 42)
		expect.equal(EmployeeService.capacity(state), 3) -- CM2-STAFF2
		state.progression.hqLevel = 2
		expect.equal(EmployeeService.capacity(state), 4) -- CM2-STAFF2
		state.progression.hqLevel = 1
		expect.equal(EmployeeService.hiredCount(state), 0)
		state.staff.Cashier = 1
		state.staff.LotManager = 1
		state.staff.Netter = 1
		expect.equal(EmployeeService.hiredCount(state), 3)
		state.cash = 5000
		local ok, code = EmployeeService.hire(state, "LotWorker")
		expect.falsy(ok)
		expect.equal(code, "EmployeeCapacity")
		expect.equal(state.cash, 5000)
		expect.equal(state.staff.LotWorker, 0)
		state.staff.LotWorker = 1
		expect.equal(EmployeeService.hiredCount(state), 4)
	end)

	-- CM2-STAFF2: the second all-round Lot Worker.
	t.test("the second Lot Worker hires once", function()
		local state = BusinessState.new("personal:42", 42)
		state.cash = 2400
		expect.truthy(EmployeeService.hire(state, "LotWorker2"))
		expect.equal(state.cash, 0)
		expect.equal(state.staff.LotWorker2, 1)
		expect.equal(state.staffEnergy.LotWorker2, 100)
		local again, code = EmployeeService.hire(state, "LotWorker2")
		expect.falsy(again)
		expect.equal(code, "AlreadyHired")
		expect.equal(state.cash, 0)
		local full = BusinessState.new("personal:43", 43)
		full.staff.Cashier = 1
		full.staff.LotWorker = 1
		full.staff.Netter = 1
		full.cash = 5000
		local ok, refusal = EmployeeService.hire(full, "LotWorker2")
		expect.falsy(ok)
		expect.equal(refusal, "EmployeeCapacity")
		expect.equal(full.cash, 5000)
		expect.equal(full.staff.LotWorker2, nil)
	end)

	-- CM2-G9d-b (D7): the station Cashiers need HQ 2 (Cashier2) and HQ 4 (Cashier3).
	t.test("the station Cashiers hire once at their HQ level", function()
		local state = BusinessState.new("personal:42", 42)
		state.cash = 5000
		local locked, code = EmployeeService.hire(state, "Cashier2")
		expect.falsy(locked)
		expect.equal(code, "EmployeeLocked")
		expect.equal(state.cash, 5000)
		state.progression.hqLevel = 2
		expect.truthy(EmployeeService.hire(state, "Cashier2"))
		expect.equal(state.cash, 3800)
		expect.equal(state.staff.Cashier2, 1)
		expect.equal(state.staffEnergy.Cashier2, 100)
		local again, repeatCode = EmployeeService.hire(state, "Cashier2")
		expect.falsy(again)
		expect.equal(repeatCode, "AlreadyHired")
		expect.equal(state.cash, 3800)
		local third = BusinessState.new("personal:43", 43)
		third.progression.hqLevel = 3
		third.cash = 5000
		local thirdOk, thirdCode = EmployeeService.hire(third, "Cashier3")
		expect.falsy(thirdOk)
		expect.equal(thirdCode, "EmployeeLocked")
		expect.equal(third.cash, 5000)
		third.progression.hqLevel = 4
		expect.truthy(EmployeeService.hire(third, "Cashier3"))
		expect.equal(third.cash, 3800)
		expect.truthy(BusinessState.validate(third))
	end)

	t.test("hiring rests the new employee", function()
		local state = BusinessState.new("personal:42", 42)
		state.cash = 1800
		state.staffEnergy.LotWorker = 30
		expect.truthy(EmployeeService.hire(state, "LotWorker"))
		expect.equal(state.staffEnergy.LotWorker, 100)
		expect.equal(state.cash, 0)
	end)
end
