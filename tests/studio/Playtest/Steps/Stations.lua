--!strict
-- Playtest step 104 (full mode): checkout stations 2 and 3 (CM2-G9d-b, docs/plans/CM2-G9d-b.md).
-- Installed by RunPlaytest.execute after Steps/Checkout (it uses npcVisit and ensureDouglas).
-- `104 CHECKOUT_STATIONS` (needs 03): (1) customers paused; R's HQ level, Cashier, Cashier2 and cash
-- remembered; `setProgression {hqLevel = 2, cash = 20000}`, Cashier and Cashier2 set to 0. (2)
-- `CheckoutCounter_2` exists with a `CheckoutPrompt` whose `Station` is 2, no `CheckoutCounter_3`.
-- (3) `Employee.Hire {employeeId = "Cashier2"}` ok, cash 18800; the same request ID
-- `DuplicateRequest`; within 30 s Cashier2 is `OnDuty` within 2 studs (XZ) of `staffPoint(2)`.
-- (4) two customers: one queues at station 1 (no Cashier, waits) and one at station 2 within 60 s;
-- Cashier2 sells the station-2 visit (cash + its price once); the checkout prompt of station 1 at
-- counter 1 sells the other. (5) `hqLevel = 4` builds `CheckoutCounter_3`; `hqLevel = 1` removes
-- both extra counters. (6) R's HQ level, staff, cash and the pause state are always restored.
return function(ctx: any)
	local ACTION_PAUSE = ctx.ACTION_PAUSE
	local HttpService = ctx.HttpService
	local NpcPath = ctx.NpcPath
	local R = ctx.R
	local act = ctx.act
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local counterPart = ctx.counterPart
	local ensureDouglas = ctx.ensureDouglas
	local findNpc = ctx.findNpc
	local findStaff = ctx.findStaff
	local invoke = ctx.invoke
	local npcSnapshot = ctx.npcSnapshot
	local npcVisit = ctx.npcVisit
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local snap = ctx.snap
	local staffSnapshot = ctx.staffSnapshot
	local teleport = ctx.teleport
	local withNpcCleanup = ctx.withNpcCleanup

	local HIRE_COST = ctx.GameConfig.Employees.Cashier2.hireCost

	local function codeOf(response: any): string
		return tostring(type(response) == "table" and response.errorCode or response)
	end

	local function counterModel(name: string): Instance?
		local plot = plotFolder(R.plotId)
		return plot and plot:FindFirstChild(name)
	end

	local function plotCenter(): { x: number, z: number }
		local plot = plotFolder(R.plotId)
		check(plot ~= nil and plot:IsA("Model") and plot.PrimaryPart ~= nil, "player plot has no PrimaryPart")
		local position = ((plot :: Model).PrimaryPart :: BasePart).Position
		return { x = position.X, z = position.Z }
	end

	local function staffEntry(role: string): any
		for _, entry in staffSnapshot().staff do
			if entry.plotId == R.plotId and entry.role == role then
				return entry
			end
		end
		return nil
	end

	local function visitOf(visitId: string): any
		return findNpc(npcSnapshot(), visitId)
	end

	local remembered: any = nil

	local function body(): string
		-- 1. Setup.
		ctx.phase("1 setup")
		call("pauseCustomers", true)
		local before = snap(R.userId)
		remembered = {
			hqLevel = before.progression.hqLevel,
			cash = before.cash,
			Cashier = before.staff.Cashier or 0,
			Cashier2 = before.staff.Cashier2 or 0,
		}
		call("setProgression", { userId = R.userId, hqLevel = 2, cash = 20000 })
		call("setStaff", { userId = R.userId, employeeId = "Cashier", count = 0 })
		call("setStaff", { userId = R.userId, employeeId = "Cashier2", count = 0 })

		-- 2. Counter 2 with its own prompt; no counter 3.
		ctx.phase("2 counters")
		check(
			poll(function()
				return counterModel("CheckoutCounter_2") ~= nil
			end, 5),
			"no CheckoutCounter_2 at HQ 2"
		)
		local base = (counterModel("CheckoutCounter_2") :: Instance):FindFirstChild("CounterBase")
		local prompt2 = base and base:FindFirstChild("CheckoutPrompt")
		check(prompt2 ~= nil and prompt2:IsA("ProximityPrompt"), "CheckoutCounter_2 has no CheckoutPrompt")
		check(
			(prompt2 :: Instance):GetAttribute("Station") == 2,
			"CheckoutPrompt Station " .. tostring((prompt2 :: Instance):GetAttribute("Station"))
		)
		check(counterModel("CheckoutCounter_3") == nil, "CheckoutCounter_3 exists at HQ 2")

		-- 3. Hire Cashier2 once; it takes its post at counter 2.
		ctx.phase("3 hire")
		local requestId = "g9db_" .. HttpService:GenerateGUID(false)
		local hired = act(R.userId, "Employee.Hire", { employeeId = "Cashier2" }, requestId)
		check(type(hired) == "table" and hired.ok == true, "Employee.Hire Cashier2 failed: " .. codeOf(hired))
		check(
			snap(R.userId).cash == 20000 - HIRE_COST,
			string.format("cash %d after the hire, expected %d", snap(R.userId).cash, 20000 - HIRE_COST)
		)
		local replay = act(R.userId, "Employee.Hire", { employeeId = "Cashier2" }, requestId)
		check(codeOf(replay) == "DuplicateRequest", "replay returned " .. codeOf(replay))
		check(snap(R.userId).cash == 20000 - HIRE_COST, "cash moved on the replay")
		local post = NpcPath.toWorld(plotCenter(), NpcPath.staffPoint(2))
		local distance = math.huge
		local onDuty = poll(function()
			local entry = staffEntry("Cashier2")
			local model = findStaff(R.plotId, "Cashier2")
			local root = model and model:FindFirstChild("HumanoidRootPart")
			if entry == nil or entry.state ~= "OnDuty" or not (root and root:IsA("BasePart")) then
				return false
			end
			local position = (root :: BasePart).Position
			distance = math.sqrt((position.X - post.x) ^ 2 + (position.Z - post.z) ^ 2)
			return distance <= 2
		end, 30)
		check(onDuty, string.format("Cashier2 not OnDuty within 2 studs of staffPoint(2) in 30 s (%.2f)", distance))

		-- 4. Two customers: station 1 waits (no Cashier), Cashier2 sells station 2.
		-- Customers stay paused: npcVisit spawns while paused, and no other arrival can join a queue.
		ctx.phase("4 queues")
		ensureDouglas(2)
		local cashBefore = snap(R.userId).cash
		local salesBefore = snap(R.userId).sales
		local one = npcVisit(8)
		local two = npcVisit(20)
		local atOne: string? = nil
		local atTwo: string? = nil
		local split = poll(function()
			local a, b = visitOf(one), visitOf(two)
			if a == nil or b == nil or a.station == nil or b.station == nil then
				return false
			end
			if a.station == 1 and b.station == 2 then
				atOne, atTwo = one, two
				return true
			elseif a.station == 2 and b.station == 1 then
				atOne, atTwo = two, one
				return true
			end
			return false
		end, 60)
		check(split, "the two customers did not split onto stations 1 and 2 within 60 s")
		local first, second = atOne :: string, atTwo :: string
		local sold = poll(function()
			local visit = visitOf(second)
			return visit ~= nil and visit.sold == true
		end, 60)
		check(sold, second .. " at station 2 not sold by Cashier2 within 60 s")
		local price2 = (visitOf(second) :: any).salePrice
		task.wait(ACTION_PAUSE)
		local afterTwo = snap(R.userId)
		check(
			afterTwo.cash == cashBefore + price2,
			string.format("cash %d -> %d, expected +%d once", cashBefore, afterTwo.cash, price2)
		)
		check(afterTwo.sales == salesBefore + 1, "sales did not rise by 1 for the station-2 sale")
		check(
			poll(function()
				local visit = visitOf(first)
				return visit ~= nil and visit.state == "CheckingOut"
			end, 60),
			first .. " not waiting at counter 1 (" .. tostring(visitOf(first) and visitOf(first).state) .. ")"
		)
		local price1 = (visitOf(first) :: any).salePrice
		teleport(counterPart())
		local served = invoke("prompt", { userId = R.userId, kind = "checkout", station = 1 })
		check(type(served) == "table" and served.ok == true, "prompt checkout station 1 failed: " .. codeOf(served))
		task.wait(ACTION_PAUSE)
		local afterOne = snap(R.userId)
		check(afterOne.sales == salesBefore + 2, "the station-1 prompt did not sell")
		check(
			afterOne.cash == cashBefore + price2 + price1,
			string.format("cash %d, expected %d", afterOne.cash, cashBefore + price2 + price1)
		)

		-- 5. HQ 4 builds counter 3; HQ 1 removes both extra counters.
		ctx.phase("5 levels")
		call("setProgression", { userId = R.userId, hqLevel = 4 })
		check(
			poll(function()
				return counterModel("CheckoutCounter_3") ~= nil
			end, 5),
			"no CheckoutCounter_3 at HQ 4"
		)
		call("setProgression", { userId = R.userId, hqLevel = 1 })
		check(
			poll(function()
				return counterModel("CheckoutCounter_2") == nil and counterModel("CheckoutCounter_3") == nil
			end, 5),
			"extra checkout counters left at HQ 1"
		)
		return string.format(
			"counter 2 with Station 2; Cashier2 hired -$%d once, replay DuplicateRequest, on duty %.2f studs "
				.. "from its post; station 2 sold +$%d by Cashier2, station 1 by prompt +$%d; counter 3 at HQ 4, "
				.. "none at HQ 1",
			HIRE_COST,
			distance,
			price2,
			price1
		)
	end

	-- 6. R's HQ level, staff, cash and the pause state are always restored.
	local function cleanup()
		if remembered ~= nil then
			call("setStaff", { userId = R.userId, employeeId = "Cashier2", count = remembered.Cashier2 })
			call("setStaff", { userId = R.userId, employeeId = "Cashier", count = remembered.Cashier })
			call("setProgression", { userId = R.userId, hqLevel = remembered.hqLevel, cash = remembered.cash })
		end
		call("pauseCustomers", true)
	end

	local function stationsStep(): string
		remembered = nil
		local ok, result = pcall(body)
		cleanup()
		if not ok then
			error(result, 0)
		end
		return result
	end

	addStep("104", "CHECKOUT_STATIONS", { "03" }, withNpcCleanup(stationsStep))
end
