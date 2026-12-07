--!strict
-- Repeatable Studio playtest (CM2-G20). Run in the Server data model of a Play session:
--   game.ServerStorage.StudioTestHook:Invoke("runPlaytest", { mode = "full" })
--   game.ServerStorage.StudioTestHook:Invoke("runPlaytest", { mode = "soak", minutes = 10 })
--   game.ServerStorage.StudioTestHook:Invoke("runPlaytest", { mode = "full", holdSeconds = 20 })
--   game.ServerStorage.StudioTestHook:Invoke("runPlaytest", { mode = "smoke" })
--   game.ServerStorage.StudioTestHook:Invoke("runPlaytest", { mode = "smoke", only = { "36" } })
-- smoke runs SMOKE only: 12 core steps plus CLEANUP (CM2-FAST). Mapping: active save 02a;
-- preflight 02 shadow join + 03; order 04; delivery into the bay 05; place from the bay 07;
-- sale 08 (feeds carry/load); carry 09; load 13; flush and rejoin 19; NPC sale with manual
-- checkout 41 (its withNpcCleanup also expires the open order B, so 22 stays clean); leak
-- check 22; cleanup 23. Left out: 06, 11, 12 (checks only). `only` adds those steps and,
-- transitively, their needs; a need outside the run counts as met.
-- Between 02 and 23 customers stay paused; after every other step the runner checks it (CM2-LEAK22).
-- holdSeconds (0..60, default 0) pauses step 41 at the checkout queue for screen captures.
-- It drives the real player and a shadow company through StudioTestHook and prints
-- PASS/FAIL/SKIP per step prefixed with [PLAYTEST]. The runner installs helpers from
-- Playtest/Support and steps from Playtest/Steps (CM2-RF); none of them is under Cases, so the
-- unit-test runners never execute them. Nothing touches a game service at load time.
local RunPlaytest = {}
RunPlaytest.BUILD = "cm2-47"
RunPlaytest.SMOKE = { "02a", "02", "03", "04", "05", "07", "08", "09", "13", "19", "41", "22", "23" }

local PREFIX = "[PLAYTEST]"

-- Refuses unless a Studio server with the test hook is idle and no perf probe runs (CM2-HANG41).
-- Order: Studio, server, hook, status, probe status.
function RunPlaytest.guard(
	isStudio: boolean,
	isServer: boolean,
	hookPresent: boolean,
	status: string?,
	probeStatus: string?
): (boolean, string?)
	if not isStudio then
		return false, "NotStudio"
	end
	if not isServer then
		return false, "NotServer"
	end
	if not hookPresent then
		return false, "NoHook"
	end
	if status == "running" then
		return false, "AlreadyRunning"
	end
	if probeStatus == "running" then
		return false, "ProbeRunning"
	end
	return true, nil
end

-- Seconds one hook call may take before Base.invoke fails it (CM2-HANG41).
local QUICK_HOOK_COMMANDS: { [string]: boolean } = {}
for _, command in
	{
		"snapshot",
		"npcSnapshot",
		"staffSnapshot",
		"act",
		"npcVisit",
		"npcGiveUp",
		"npcReset",
		"npcNextArrival",
		"prompt",
		"advanceClock",
		"pauseCustomers",
		"customersPaused",
		"clock",
		"visit",
		"setStaff",
		"setDay",
		"setProgression",
		"shopClearBoosts",
		"shopPasses",
		"diagnose",
		"respawn",
		"customerOrders",
		"supplierRestock", -- CM2-NET4 Amendment 3
	}
do
	QUICK_HOOK_COMMANDS[command] = true
end

function RunPlaytest.hookTimeout(command: string): number
	if command == "npcLoadTest" or command == "trafficLoad" then -- CM2-TRAFFIC A4: 60 s load + 120 s drain
		return 400
	end
	if QUICK_HOOK_COMMANDS[command] == true then
		return 60
	end
	return 180
end

-- One heartbeat line while a step runs (CM2-HANG41).
function RunPlaytest.heartbeatText(id: string, seconds: number, phase: any, call: any): string
	return string.format(
		"WAIT %s %ds phase=%s call=%s",
		id,
		seconds,
		if phase == nil then "none" else tostring(phase),
		if call == nil then "none" else tostring(call)
	)
end

-- Seconds between heartbeat lines: 120 in soak, else 30.
function RunPlaytest.heartbeatSeconds(mode: string): number
	if mode == "soak" then
		return 120
	end
	return 30
end

-- Seconds one step may run before the runner aborts it (CM2-12W amendment 1). CLEANUP gets a
-- short fixed budget; "smoke" steps 300 s (CM2-HANG41); "full" steps 600 s; a soak step lasts
-- its minutes plus 600 s.
function RunPlaytest.stepTimeout(mode: string, minutes: number, name: string): number
	if name == "CLEANUP" then
		return 120
	end
	if mode == "soak" then
		return minutes * 60 + 600
	end
	if mode == "smoke" then
		return 300
	end
	return 600
end

local DIAG_WAIT_SECONDS = 5

-- Seconds without a runner beat before a run counts as stalled (CM2-25HANG).
local BEAT_STALE_SECONDS = 5

-- "idle" when no run is in progress, "stalled" when the beat is older than BEAT_STALE_SECONDS, else "running".
function RunPlaytest.stallVerdict(status: any, beat: any, now: number): string
	if status ~= "running" then
		return "idle"
	end
	if type(beat) ~= "number" or now - beat > BEAT_STALE_SECONDS then
		return "stalled"
	end
	return "running"
end

-- CM2-50FIX: every employee ID of GameConfig.Employees, sorted; PREFLIGHT sets each to 0 on R.
function RunPlaytest.staffResetRoles(employees: { [string]: any }): { string }
	local ids: { string } = {}
	for id in employees do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

-- CM2-RUNNERDECOR: whether Stocking.check rejects a sizeId tree at (x, z) on a lot that holds
-- only the placed decor (default HQ, no trees, no break area). The runner's freeSlot skips such
-- slots. Requires Stocking on the call, so nothing touches a game service at load time.
function RunPlaytest.decorBlocks(decorPlacements: any, x: number, z: number, sizeId: string): boolean
	local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Stocking = require(shared:WaitForChild("Stocking")) :: any
	local input = Stocking.layoutInput({ decorPlacements = decorPlacements })
	local ok = Stocking.check(input, x, z, sizeId)
	return not ok
end

-- Validates the options of runPlaytest. Returns mode, minutes, holdSeconds, only; all nil on failure.
function RunPlaytest.parseOptions(options: any): (string?, number?, number?, { string }?)
	if type(options) ~= "table" then
		return nil, nil, nil, nil
	end
	if options.mode ~= "full" and options.mode ~= "smoke" and options.mode ~= "soak" then
		return nil, nil, nil, nil
	end
	local minutes = options.minutes
	if minutes == nil then
		minutes = 10
	end
	if type(minutes) ~= "number" or minutes ~= math.floor(minutes) or minutes < 1 or minutes > 30 then
		return nil, nil, nil, nil
	end
	local holdSeconds = options.holdSeconds
	if holdSeconds == nil then
		holdSeconds = 0
	end
	if
		type(holdSeconds) ~= "number"
		or holdSeconds ~= math.floor(holdSeconds)
		or holdSeconds < 0
		or holdSeconds > 60
	then
		return nil, nil, nil, nil
	end
	local only: { string }? = nil
	local rawOnly = options.only
	if rawOnly ~= nil then
		if type(rawOnly) ~= "table" or options.mode == "soak" then
			return nil, nil, nil, nil
		end
		local count = #rawOnly
		if count < 1 or count > 20 then
			return nil, nil, nil, nil
		end
		local copy: { string } = {}
		for index = 1, count do
			local id = rawOnly[index]
			if type(id) ~= "string" or #id < 1 or #id > 4 then
				return nil, nil, nil, nil
			end
			copy[index] = id
		end
		-- Any other key (non-sequence) fails: the table must hold exactly `count` entries.
		local total = 0
		for _ in rawOnly do
			total += 1
		end
		if total ~= count then
			return nil, nil, nil, nil
		end
		only = copy
	end
	return options.mode, minutes, holdSeconds, only
end

-- Picks the steps a run executes. Returns the selected ID set, or nil and the first unknown ID.
function RunPlaytest.selectSteps(
	steps: { { id: string, needs: { string } } },
	mode: string,
	only: { string }?
): ({ [string]: boolean }?, string?)
	local byId: { [string]: { id: string, needs: { string } } } = {}
	for _, step in steps do
		byId[step.id] = step
	end
	local selected: { [string]: boolean } = {}
	if mode == "full" and only == nil then
		for _, step in steps do
			selected[step.id] = true
		end
		return selected, nil
	end
	for _, id in RunPlaytest.SMOKE do
		if byId[id] == nil then
			return nil, id
		end
		selected[id] = true
	end
	if only ~= nil then
		for _, id in only do
			if byId[id] == nil then
				return nil, id
			end
		end
		-- Closure over the needs of every `only` step; it walks through smoke steps too.
		local visited: { [string]: boolean } = {}
		local queue: { string } = {}
		for _, id in only do
			table.insert(queue, id)
		end
		local head = 1
		while head <= #queue do
			local id = queue[head]
			head += 1
			local step = byId[id]
			if step ~= nil and visited[id] ~= true then
				visited[id] = true
				selected[id] = true
				for _, need in step.needs do
					if byId[need] ~= nil then
						table.insert(queue, need)
					end
				end
			end
		end
	end
	return selected, nil
end

-- A need outside the run counts as met (for example 07 -> 06 in smoke).
function RunPlaytest.needMet(selected: { [string]: boolean }, outcome: { [string]: string }, need: string): boolean
	return selected[need] ~= true or outcome[need] == "PASS"
end

-- Customers stay paused from 02 to 23 CLEANUP (CM2-LEAK22). Returns an error text or nil.
function RunPlaytest.pauseGuard(
	mode: string,
	stepName: string,
	pausedSinceJoin: boolean,
	readPaused: () -> any
): string?
	if mode == "soak" or stepName == "CLEANUP" or not pausedSinceJoin then
		return nil
	end
	local paused = readPaused()
	if paused == true then
		return nil
	elseif paused == false then
		return "customers left unpaused after the step (02 pauses them until 23 CLEANUP)"
	end
	return "customersPaused query failed"
end

-- Names the first 5 live customers of an ordered npcSnapshot().visits array.
function RunPlaytest.describeVisits(visits: { any }): string
	if #visits == 0 then
		return "none"
	end
	local parts = {}
	for index = 1, math.min(#visits, 5) do
		local v = visits[index]
		parts[index] = string.format(
			"%s %s %s #%s (%s)",
			tostring(v.visitId),
			tostring(v.plotId),
			tostring(v.state),
			tostring(v.customerNumber),
			table.concat(v.history or {}, ">")
		)
	end
	local text = table.concat(parts, "; ")
	if #visits > 5 then
		text ..= string.format(" +%d more", #visits - 5)
	end
	return text
end

-- Names the first 6 leftover order objects (plot, name, class, order number) (CM2-LEAK22).
function RunPlaytest.describeLeftovers(entries: { any }): string
	if #entries == 0 then
		return "none"
	end
	local parts = {}
	for index = 1, math.min(#entries, 6) do
		local e = entries[index]
		parts[index] = string.format(
			"%s %s %s #%s",
			tostring(e.plotId),
			tostring(e.name),
			tostring(e.className),
			tostring(e.orderNumber)
		)
	end
	local text = table.concat(parts, "; ")
	if #entries > 6 then
		text ..= string.format(" +%d more", #entries - 6)
	end
	return text
end

-- Requires one installer from Playtest/Support or Playtest/Steps (CM2-RF).
local function installer(group: string, name: string): (any) -> ()
	local folder = (script.Parent :: Instance):FindFirstChild(group)
	local module = folder and folder:FindFirstChild(name)
	assert(module ~= nil and module:IsA("ModuleScript"), "playtest module missing: " .. group .. "/" .. name)
	return require(module :: ModuleScript) :: any
end

local function execute(hook: any, mode: string, minutes: number, holdSeconds: number, only: { string }?)
	local HttpService = game:GetService("HttpService")
	local ServerStorage = game:GetService("ServerStorage")

	local startedAt = os.clock()
	local results: { { id: string, name: string, result: string, detail: string } } = {}
	local outcome: { [string]: string } = {}
	local pickedSteps: { [string]: boolean } = {}

	-- Steps --------------------------------------------------------------------------------
	type Step = { id: string, name: string, needs: { string }, run: () -> string? }
	local steps: { Step } = {}
	local function addStep(id: string, name: string, needs: { string }, run: () -> string?)
		table.insert(steps, { id = id, name = name, needs = needs, run = run })
	end

	local ctx: any = setmetatable({}, {
		__index = function(_, key)
			error("playtest context has no field " .. tostring(key), 2)
		end,
	})
	ctx.PREFIX = PREFIX
	ctx.hook = hook
	ctx.minutes = minutes
	ctx.holdSeconds = holdSeconds
	ctx.results = results
	ctx.outcome = outcome
	ctx.addStep = addStep
	ctx.describeVisits = RunPlaytest.describeVisits
	ctx.describeLeftovers = RunPlaytest.describeLeftovers
	ctx.staffResetRoles = RunPlaytest.staffResetRoles
	ctx.decorBlocks = RunPlaytest.decorBlocks -- CM2-RUNNERDECOR
	ctx.hookTimeout = RunPlaytest.hookTimeout
	-- Phase marker: steps call ctx.phase(text); a hung run shows where in ServerStorage.PlaytestPhase.
	local currentId = ""
	ctx.phase = function(text: string)
		ServerStorage:SetAttribute("PlaytestPhase", currentId .. " " .. text)
	end
	for _, name in { "Base", "Saves", "Fixtures" } do
		installer("Support", name)(ctx)
	end
	if mode ~= "soak" then
		for _, name in
			{
				"Core",
				"Saves",
				"RowFill",
				"Npc",
				"Checkout",
				"Stations", -- CM2-G9d-b
				"HqMove", -- CM2-32/33b
				"SaveTolerant", -- CM2-SAVETOLERANT
				"Reviews",
				"Staff",
				"Shop",
				"Offers", -- CM2-SHOPAPPEAL-a (step 110)
				"ShopValue", -- CM2-SHOPAPPEAL-b (step 111)
				"SocialToast", -- CM2-SHOPAPPEAL-c (step 112)
				"Tutorial",
				"Funnel",
				"Onboarding",
				"StartFlow",
				"Map",
				"Progression",
				"DayNight",
				"Leaderboards",
				"Trees",
				"PlotPicker",
				"LotArt",
				"Vehicles",
				"Quests",
				"Supplier",
				"Advent",
				"Events",
				"Decor", -- CM2-DECO1
				"DecorPlace", -- CM2-DECO3
				"Storm",
				"Netting",
				"LotManager", -- CM2-G9c
				"Passersby", -- CM2-PEDS
				"Cocoa", -- CM2-COCOA1
				"Sightseers", -- CM2-35c
				"WelcomeGift",
				"Season", -- CM2-SEASON2-a
				"Goals",
				"Exploit",
				"Rebirth", -- CM2-REBIRTH
				"BoostHud", -- CM2-BOOSTHUD (step 114)
				"StaffReenter", -- CM2-HOTFIX4 (step 115)
				"StarterBoost", -- CM2-STARTERBOOST (step 119)
				"AuditFix", -- CM2-AUDITFIX1 (steps 120-126)
			}
		do
			installer("Steps", name)(ctx)
		end
		addStep("22", "LEAK_CHECK", { "02" }, ctx.leakCheck)
		addStep("23", "CLEANUP", {}, ctx.cleanup)
		local selected, unknown = RunPlaytest.selectSteps(steps, mode, only)
		if selected == nil then
			local refusal = "REFUSED UnknownStep " .. tostring(unknown)
			print(PREFIX .. " " .. refusal)
			ServerStorage:SetAttribute("PlaytestSummary", refusal)
			return
		end
		pickedSteps = selected
		local kept: { Step } = {}
		for _, step in steps do
			if selected[step.id] == true then
				table.insert(kept, step)
			end
		end
		steps = kept
	else
		installer("Steps", "Soak")(ctx)
		for _, step in steps do
			pickedSteps[step.id] = true
		end
	end
	local emit, record, R, player = ctx.emit, ctx.record, ctx.R, ctx.player

	-- Runner -------------------------------------------------------------------------------
	local plotText = tostring(R.plotId)
	emit(
		string.format(
			"START mode=%s player=%s (%d) plot=%s",
			mode,
			if player then player.Name else "none",
			R.userId,
			plotText
		)
	)

	-- One hook call of the runner thread, bounded by DIAG_WAIT_SECONDS (CM2-HANG41, W6). Returns
	-- true and the response only when the call finished without an error.
	local function runnerInvoke(command: string, arg: any): (boolean, any)
		local called, response = false, nil
		local finished = false
		task.spawn(function()
			called, response = pcall(hook.Invoke, hook, command, arg)
			finished = true
		end)
		local waitedSince = os.clock()
		while not finished and os.clock() - waitedSince < DIAG_WAIT_SECONDS do
			task.wait(0.1)
		end
		if finished and called then
			return true, response
		end
		return false, nil
	end

	-- Read-only server state of both test users, requested when a step times out.
	local function collectDiagnosis(): string
		local finished, result = runnerInvoke("diagnose", { R.userId, ctx.S.userId })
		if not finished or result == nil then
			return HttpService:JSONEncode("none")
		end
		local encoded, text = pcall(HttpService.JSONEncode, HttpService, result)
		return if encoded then text else HttpService:JSONEncode("none")
	end

	-- CM2-NET4 Amendment 3: a saved supplier refreshAt from an older session (advanced test clock)
	-- is cleared once per user, as soon as R and S have an active save, before the next step runs.
	local restocked: { [number]: boolean } = {}
	local function restockPending()
		for _, userId in { R.userId, ctx.S.userId } do
			if not restocked[userId] then
				local finished, response = runnerInvoke("supplierRestock", userId)
				if finished and type(response) == "table" and response.ok == true then
					restocked[userId] = true
				end
			end
		end
	end

	local aborted: string? = nil
	for _, step in steps do
		restockPending()
		local unmet: string? = nil
		for _, need in step.needs do
			if not RunPlaytest.needMet(pickedSteps, outcome, need) then
				unmet = need
				break
			end
		end
		if aborted ~= nil and step.name ~= "CLEANUP" then
			record(step.id, step.name, "SKIP", "aborted after timeout in " .. aborted)
		elseif unmet then
			record(step.id, step.name, "SKIP", "needs " .. unmet)
		else
			currentId = step.id
			ctx.phase("start")
			local limit = RunPlaytest.stepTimeout(mode, minutes, step.name)
			local ok, detail: any = false, nil
			local done = false
			ServerStorage:SetAttribute("PlaytestBeat", os.clock())
			local thread = task.spawn(function()
				ok, detail = pcall(step.run)
				done = true
			end)
			local stepStart = os.clock()
			local beat = RunPlaytest.heartbeatSeconds(mode)
			local nextBeat = beat
			while not done and os.clock() - stepStart < limit do
				task.wait(0.5)
				ServerStorage:SetAttribute("PlaytestBeat", os.clock())
				local elapsed = os.clock() - stepStart
				if not done and elapsed >= nextBeat then
					emit(
						RunPlaytest.heartbeatText(
							step.id,
							math.floor(elapsed),
							ServerStorage:GetAttribute("PlaytestPhase"),
							ServerStorage:GetAttribute("PlaytestCall")
						)
					)
					nextBeat += beat
				end
			end
			if done then
				local pauseError = RunPlaytest.pauseGuard(mode, step.name, outcome["02"] == "PASS", function()
					local called, response = runnerInvoke("customersPaused", nil)
					if called and type(response) == "table" and response.ok == true then
						return response.data
					end
					return nil
				end)
				if pauseError ~= nil then
					runnerInvoke("pauseCustomers", true)
				end
				if not ok and string.find(tostring(detail), "did not return within", 1, true) ~= nil then
					emit("DIAG " .. collectDiagnosis())
				end
				if ok and pauseError == nil then
					record(step.id, step.name, "PASS", if type(detail) == "string" then detail else "")
				elseif ok then
					record(step.id, step.name, "FAIL", pauseError :: string)
				else
					record(
						step.id,
						step.name,
						"FAIL",
						tostring(detail) .. (if pauseError then " | " .. pauseError else "")
					)
				end
			else
				emit("TRACE " .. step.id .. " " .. debug.traceback(thread))
				emit("DIAG " .. collectDiagnosis())
				pcall(task.cancel, thread)
				record(
					step.id,
					step.name,
					"FAIL",
					string.format(
						"timeout after %d s at %s",
						limit,
						tostring(ServerStorage:GetAttribute("PlaytestPhase"))
					)
				)
				aborted = step.id
			end
		end
	end

	local passCount, failCount, skipCount = 0, 0, 0
	for _, entry in results do
		if entry.result == "PASS" then
			passCount += 1
		elseif entry.result == "FAIL" then
			failCount += 1
		else
			skipCount += 1
		end
	end
	local seconds = math.floor(os.clock() - startedAt + 0.5)
	local verdict = if failCount == 0 and skipCount == 0 then "PASS" else "FAIL"
	local summary = string.format(
		"SUMMARY mode=%s steps=%d pass=%d fail=%d skip=%d seconds=%d result=%s",
		mode,
		#results,
		passCount,
		failCount,
		skipCount,
		seconds,
		verdict
	)
	emit(summary)
	ServerStorage:SetAttribute("PlaytestSummary", summary)
	ServerStorage:SetAttribute("PlaytestReport", HttpService:JSONEncode(results))
end

function RunPlaytest.run(hook: any, options: any)
	local RunService = game:GetService("RunService")
	local ServerStorage = game:GetService("ServerStorage")
	local allowed, reason = RunPlaytest.guard(
		RunService:IsStudio(),
		RunService:IsServer(),
		hook ~= nil,
		ServerStorage:GetAttribute("PlaytestStatus"),
		ServerStorage:GetAttribute("PerfProbeStatus")
	)
	if not allowed then
		print(string.format("%s REFUSED %s", PREFIX, tostring(reason)))
		return
	end
	local mode, minutes, holdSeconds, only = RunPlaytest.parseOptions(options)
	if mode == nil or minutes == nil or holdSeconds == nil then
		print(string.format("%s REFUSED BadOptions", PREFIX))
		return
	end
	ServerStorage:SetAttribute("PlaytestStatus", "running")
	ServerStorage:SetAttribute("PlaytestSummary", nil)
	ServerStorage:SetAttribute("PlaytestReport", nil)
	ServerStorage:SetAttribute("PlaytestPhase", nil)
	ServerStorage:SetAttribute("PlaytestBeat", nil)
	local ok, message = pcall(execute, hook, mode, minutes, holdSeconds, only)
	if not ok then
		warn(string.format("%s runner error: %s", PREFIX, tostring(message)))
		ServerStorage:SetAttribute("PlaytestSummary", "SUMMARY runner error: " .. tostring(message))
	end
	ServerStorage:SetAttribute("PlaytestStatus", "done")
	ServerStorage:SetAttribute("PlaytestPhase", nil)
	ServerStorage:SetAttribute("PlaytestBeat", nil)
end

return RunPlaytest
