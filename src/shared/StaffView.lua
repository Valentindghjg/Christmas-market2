--!strict
-- Pure helpers of the Lot Manager's Employees tab (CM2-LMSTYLE-b): the hire request, the Hire button state and
-- the sentence key of a refused hire. The server decides every hire; nothing here changes money or staff.
local StaffView = {}

export type Request = (string, { [string]: any }) -> any

-- Hire refusals and the sentence shown for each (inside errorStatus).
local ERROR_KEYS: { [string]: string } = {
	EmployeeLocked = "staffLocked",
	EmployeeCapacity = "staffCapacityFull",
	InsufficientFunds = "insufficientFunds",
	AlreadyHired = "staffHired",
	RateLimited = "saveErrorRateLimited",
}

-- Sends the hire for `role` through the tab context's request.
function StaffView.requestHire(request: Request, role: string): any
	return request("Employee.Hire", { employeeId = role })
end

-- Whether the role's button may send a hire.
function StaffView.hireable(entry: any, cash: number?): boolean
	if entry.locked == true or entry.hired == true then
		return false
	end
	return cash == nil or cash >= entry.hireCost
end

-- The button's state name and whether it is enabled.
function StaffView.buttonState(entry: any, cash: number?, confirming: boolean, busy: boolean): (string, boolean)
	if entry.locked == true then
		return "Locked", false
	elseif entry.hired == true then
		return "Hired", false
	elseif not StaffView.hireable(entry, cash) then
		return "NoFunds", false
	elseif confirming then
		return "Confirm", not busy
	end
	return "Hire", not busy
end

-- The localization key for a refusal code, or nil.
function StaffView.errorKey(code: unknown): string?
	if type(code) == "string" then
		return ERROR_KEYS[code]
	end
	return nil
end

return StaffView
