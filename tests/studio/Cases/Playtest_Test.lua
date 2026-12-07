--!strict
-- CM2-G20: the Studio-only guard of the repeatable playtest.
return function(t)
	local RunPlaytest = require(
		game:GetService("ServerStorage"):WaitForChild("UnitTest"):WaitForChild("Playtest"):WaitForChild("RunPlaytest")
	)
	local expect = t.expect

	t.test("guard refuses outside Studio", function()
		local ok, reason = RunPlaytest.guard(false, true, true, nil)
		expect.falsy(ok)
		expect.equal(reason, "NotStudio")
	end)

	t.test("guard refuses outside the server or without the hook", function()
		local clientOk, clientReason = RunPlaytest.guard(true, false, true, nil)
		expect.falsy(clientOk)
		expect.equal(clientReason, "NotServer")
		local hookOk, hookReason = RunPlaytest.guard(true, true, false, nil)
		expect.falsy(hookOk)
		expect.equal(hookReason, "NoHook")
	end)

	t.test("gives every step a finite timeout", function()
		expect.equal(RunPlaytest.stepTimeout("full", 10, "SOAK_FAST"), 600)
		expect.equal(RunPlaytest.stepTimeout("full", 10, "CLEANUP"), 120)
		expect.equal(RunPlaytest.stepTimeout("soak", 10, "SOAK_REALTIME"), 1200)
		expect.equal(RunPlaytest.stepTimeout("smoke", 10, "CHECKOUT_MANUAL"), 300)
	end)

	-- CM2-HANG41: every hook call, heartbeat and the probe exclusion.
	t.test("hookTimeout bounds every hook command", function()
		expect.equal(RunPlaytest.hookTimeout("snapshot"), 60)
		expect.equal(RunPlaytest.hookTimeout("npcVisit"), 60)
		expect.equal(RunPlaytest.hookTimeout("act"), 60)
		expect.equal(RunPlaytest.hookTimeout("rejoin"), 180)
		expect.equal(RunPlaytest.hookTimeout("shadowLeave"), 180)
		expect.equal(RunPlaytest.hookTimeout("x"), 180)
		expect.equal(RunPlaytest.hookTimeout("npcLoadTest"), 400)
	end)

	t.test("heartbeat names step, seconds, phase and call", function()
		expect.equal(
			RunPlaytest.heartbeatText("41", 30, "41 4 queue", "npcVisit"),
			"WAIT 41 30s phase=41 4 queue call=npcVisit"
		)
		expect.equal(RunPlaytest.heartbeatText("41", 30, nil, nil), "WAIT 41 30s phase=none call=none")
		expect.equal(RunPlaytest.heartbeatSeconds("smoke"), 30)
		expect.equal(RunPlaytest.heartbeatSeconds("soak"), 120)
	end)

	-- CM2-25HANG: a run whose beat is older than 5 s is stalled.
	t.test("stallVerdict tells a stalled run apart", function()
		expect.equal(RunPlaytest.stallVerdict("done", nil, 10), "idle")
		expect.equal(RunPlaytest.stallVerdict("running", 10, 14), "running")
		expect.equal(RunPlaytest.stallVerdict("running", 10, 15.5), "stalled")
		expect.equal(RunPlaytest.stallVerdict("running", nil, 1), "stalled")
	end)

	-- CM2-50FIX: PREFLIGHT resets every employee, incl. LotWorker2 and LotManager.
	t.test("staffResetRoles covers every employee", function()
		local GameConfig =
			require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameConfig"))
		local roles = RunPlaytest.staffResetRoles(GameConfig.Employees)
		expect.equal(table.concat(roles, ","), "Cashier,Cashier2,Cashier3,LotManager,LotWorker,LotWorker2,Netter")
		local keys = 0
		for _ in GameConfig.Employees do
			keys += 1
		end
		expect.equal(#roles, keys)
		expect.equal(table.concat(RunPlaytest.staffResetRoles({ b = {}, a = {} }), ","), "a,b")
	end)

	t.test("guard refuses while a perf probe runs", function()
		local probeOk, probeReason = RunPlaytest.guard(true, true, true, "done", "running")
		expect.falsy(probeOk)
		expect.equal(probeReason, "ProbeRunning")
		local busyOk, busyReason = RunPlaytest.guard(true, true, true, "running", "running")
		expect.falsy(busyOk)
		expect.equal(busyReason, "AlreadyRunning")
		local ok, reason = RunPlaytest.guard(true, true, true, "done", "done")
		expect.truthy(ok)
		expect.equal(reason, nil)
	end)

	t.test("guard refuses a concurrent run and accepts a valid call", function()
		local busyOk, busyReason = RunPlaytest.guard(true, true, true, "running")
		expect.falsy(busyOk)
		expect.equal(busyReason, "AlreadyRunning")
		local ok, reason = RunPlaytest.guard(true, true, true, "done")
		expect.truthy(ok)
		expect.equal(reason, nil)
	end)

	-- Fake steps: every SMOKE ID plus 06, 12 and 36; chain 08 -> 07 -> 06 -> 05 -> 04 -> 03 -> 02.
	local function fakeSteps(): { { id: string, needs: { string } } }
		local needsById: { [string]: { string } } = {
			["02a"] = {},
			["02"] = {},
			["03"] = { "02" },
			["04"] = { "03" },
			["05"] = { "04" },
			["06"] = { "05" },
			["07"] = { "06" },
			["08"] = { "07" },
			["09"] = { "08" },
			["12"] = { "09" },
			["13"] = { "12" },
			["19"] = {},
			["36"] = { "08" },
			["41"] = { "03" },
			["22"] = { "02" },
			["23"] = {},
		}
		local ids = { "02a", "02", "03", "04", "05", "06", "07", "08", "09", "12", "13", "19", "36", "41", "22", "23" }
		local list = {}
		for _, id in ids do
			table.insert(list, { id = id, needs = needsById[id] or {} })
		end
		return list
	end

	local function countKeys(set: { [string]: boolean }): number
		local count = 0
		for _ in set do
			count += 1
		end
		return count
	end

	t.test("smoke selects the fixed core list", function()
		local selected, unknown = RunPlaytest.selectSteps(fakeSteps(), "smoke", nil)
		expect.equal(unknown, nil)
		expect.equal(#RunPlaytest.SMOKE, 13)
		local set = selected :: { [string]: boolean }
		expect.equal(countKeys(set), 13)
		for _, id in RunPlaytest.SMOKE do
			expect.truthy(set[id])
		end
		expect.falsy(set["06"])
		expect.falsy(set["12"])
		expect.falsy(set["36"])
	end)

	t.test("only adds the named steps and their needs", function()
		for _, mode in { "smoke", "full" } do
			local selected = RunPlaytest.selectSteps(fakeSteps(), mode, { "36" }) :: { [string]: boolean }
			expect.equal(countKeys(selected), 15)
			expect.truthy(selected["36"])
			expect.truthy(selected["06"])
			expect.falsy(selected["12"])
		end
		local all = RunPlaytest.selectSteps(fakeSteps(), "full", nil) :: { [string]: boolean }
		expect.equal(countKeys(all), #fakeSteps())
	end)

	t.test("an unknown step id refuses", function()
		local selected, unknown = RunPlaytest.selectSteps(fakeSteps(), "smoke", { "36", "77" })
		expect.equal(selected, nil)
		expect.equal(unknown, "77")
	end)

	t.test("a need outside the run counts as met", function()
		expect.truthy(RunPlaytest.needMet({ ["07"] = true }, {}, "06"))
		expect.falsy(RunPlaytest.needMet({ ["06"] = true }, { ["06"] = "FAIL" }, "06"))
		expect.truthy(RunPlaytest.needMet({ ["06"] = true }, { ["06"] = "PASS" }, "06"))
	end)

	t.test("parses smoke, full, soak and only", function()
		local smokeMode, _, _, smokeOnly = RunPlaytest.parseOptions({ mode = "smoke", only = { "36", "12" } })
		expect.equal(smokeMode, "smoke")
		expect.equal(#(smokeOnly :: { string }), 2)
		local fullMode, minutes, holdSeconds, fullOnly = RunPlaytest.parseOptions({ mode = "full", holdSeconds = 20 })
		expect.equal(fullMode, "full")
		expect.equal(minutes, 10)
		expect.equal(holdSeconds, 20)
		expect.equal(fullOnly, nil)
		local soakMode, soakMinutes, _, soakOnly = RunPlaytest.parseOptions({ mode = "soak", minutes = 5 })
		expect.equal(soakMode, "soak")
		expect.equal(soakMinutes, 5)
		expect.equal(soakOnly, nil)
		expect.equal((RunPlaytest.parseOptions({ mode = "soak", only = { "36" } })), nil)
		expect.equal((RunPlaytest.parseOptions({ mode = "smoke", only = {} })), nil)
		expect.equal((RunPlaytest.parseOptions({ mode = "smoke", only = { 1 } })), nil)
		expect.equal((RunPlaytest.parseOptions({ mode = "smoke", only = { "12345" } })), nil)
		local tooMany = {}
		for index = 1, 21 do
			tooMany[index] = "a" .. tostring(index)
		end
		expect.equal((RunPlaytest.parseOptions({ mode = "smoke", only = tooMany })), nil)
		expect.equal((RunPlaytest.parseOptions({ mode = "full", minutes = 31 })), nil)
		expect.equal((RunPlaytest.parseOptions({ mode = "full", holdSeconds = 61 })), nil)
		expect.equal((RunPlaytest.parseOptions({ mode = "other" })), nil)
	end)

	t.test("pauseGuard skips soak, CLEANUP and steps before 02", function()
		local reads = 0
		local function readPaused()
			reads += 1
			return false
		end
		expect.equal(RunPlaytest.pauseGuard("soak", "SOAK_FAST", true, readPaused), nil)
		expect.equal(RunPlaytest.pauseGuard("full", "CLEANUP", true, readPaused), nil)
		expect.equal(RunPlaytest.pauseGuard("smoke", "ACTIVE_SAVE", false, readPaused), nil)
		expect.equal(reads, 0)
	end)

	t.test("pauseGuard fails a step that leaves customers unpaused", function()
		local reads = 0
		local value: any = false
		local function readPaused()
			reads += 1
			return value
		end
		expect.equal(
			RunPlaytest.pauseGuard("smoke", "EVENT_SHOP", true, readPaused),
			"customers left unpaused after the step (02 pauses them until 23 CLEANUP)"
		)
		expect.equal(reads, 1)
		value = true
		expect.equal(RunPlaytest.pauseGuard("smoke", "EVENT_SHOP", true, readPaused), nil)
		expect.equal(reads, 2)
		value = nil
		expect.equal(RunPlaytest.pauseGuard("smoke", "EVENT_SHOP", true, readPaused), "customersPaused query failed")
		expect.equal(reads, 3)
	end)

	t.test("describeVisits names each live customer", function()
		expect.equal(RunPlaytest.describeVisits({}), "none")
		local function visit(n: number)
			return {
				visitId = "visit:" .. n,
				plotId = "Plot_02",
				state = "WalkingIn",
				customerNumber = 3,
				history = { "Arriving", "WalkingIn" },
			}
		end
		expect.equal(RunPlaytest.describeVisits({ visit(41) }), "visit:41 Plot_02 WalkingIn #3 (Arriving>WalkingIn)")
		local many = {}
		for index = 1, 7 do
			many[index] = visit(index)
		end
		local text = RunPlaytest.describeVisits(many)
		expect.truthy(string.find(text, " +2 more", 1, true))
		expect.truthy(string.find(text, "visit:5", 1, true))
		expect.falsy(string.find(text, "visit:6", 1, true))
	end)

	-- CM2-LEAK22: step 22's failure detail names each leftover order object.
	t.test("describeLeftovers names each leftover order object", function()
		expect.equal(RunPlaytest.describeLeftovers({}), "none")
		local function entry(n: number, orderNumber: number?)
			return { plotId = "Plot_01", name = "CustomerCar_" .. n, className = "Model", orderNumber = orderNumber }
		end
		expect.equal(RunPlaytest.describeLeftovers({ entry(7, 7) }), "Plot_01 CustomerCar_7 Model #7")
		local missing = RunPlaytest.describeLeftovers({ entry(9, nil) })
		expect.equal(string.sub(missing, -4), "#nil")
		local many = {}
		for index = 1, 8 do
			many[index] = entry(index, index)
		end
		local text = RunPlaytest.describeLeftovers(many)
		expect.truthy(string.find(text, " +2 more", 1, true))
		expect.truthy(string.find(text, "CustomerCar_6", 1, true))
		expect.falsy(string.find(text, "CustomerCar_7", 1, true))
	end)

	-- CM2-RUNNERDECOR: freeSlot skips a runner slot that placed decor blocks.
	t.test("decorBlocks follows Stocking.check for decor footprints", function()
		for _, xz in { { -35, -13 }, { -28, -13 }, { -35, -6 }, { -28, 8 }, { 25.5, -1 } } do
			expect.falsy(RunPlaytest.decorBlocks({}, xz[1], xz[2], "Medium"))
			expect.falsy(RunPlaytest.decorBlocks(nil, xz[1], xz[2], "Medium"))
		end
		local decor = {
			{ id = "decor-1", itemId = "DecorFarmTruck", x = -35, z = -6, yaw = 0 },
			{ id = "decor-2", itemId = "FrostIgloo", x = -28, z = 8, yaw = 90 },
		}
		expect.truthy(RunPlaytest.decorBlocks(decor, -35, -6, "Medium"))
		expect.truthy(RunPlaytest.decorBlocks(decor, -28, 8, "Medium"))
		expect.falsy(RunPlaytest.decorBlocks(decor, 25.5, -1, "Medium"))
		-- An unknown item has no footprint, so it blocks nothing.
		local unknown = { { id = "decor-3", itemId = "NoSuchDecor", x = -35, z = -13, yaw = 0 } }
		expect.falsy(RunPlaytest.decorBlocks(unknown, -35, -13, "Medium"))
	end)
end
