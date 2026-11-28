--!strict
-- CM2-HOOKSA: the argument shape of StudioTestHook "saveAction" (docs/TEST_PLAN.md).
-- The hook is installed with a fake save-slot service that applies the real
-- Protocol.validateSaveRequest, so each documented payload is checked against the real rules.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Protocol = require(Shared:WaitForChild("Protocol"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local StudioTestService = require(Services:WaitForChild("StudioTestService"))
	local expect = t.expect

	local SHADOW = StudioTestService.SHADOW_USER_ID
	local SAVE_ID = "42_0000000000000001"

	local function install(): any
		local saveSlots = {}
		function saveSlots:handle(_userId: number, request: any)
			local ok, errorCode = Protocol.validateSaveRequest(request)
			if not ok then
				return { ok = false, errorCode = errorCode }
			end
			return { ok = true, data = { action = request.action } }
		end
		return StudioTestService.install({
			companies = {},
			saveSlots = saveSlots,
			companyIdFor = function()
				return nil
			end,
			handleSaveAction = function()
				return { ok = false, errorCode = "NoPlayer" }
			end,
		})
	end

	t.test("saveAction accepts the documented shape for Create, Play and Delete", function()
		local hook = install()
		local create =
			hook:Invoke("saveAction", { userId = SHADOW, action = "Save.Create", payload = { name = "Hook Test" } })
		expect.truthy(create.ok)
		local play =
			hook:Invoke("saveAction", { userId = SHADOW, action = "Save.Play", payload = { saveId = SAVE_ID } })
		expect.truthy(play.ok)
		local delete = hook:Invoke(
			"saveAction",
			{ userId = SHADOW, action = "Save.Delete", payload = { saveId = SAVE_ID, confirmName = "Hook Test" } }
		)
		expect.truthy(delete.ok)
	end)

	t.test("saveAction refuses a wrong shape with BadArgument", function()
		local hook = install()
		expect.equal(hook:Invoke("saveAction", nil).errorCode, "BadArgument")
		expect.equal(hook:Invoke("saveAction", "Save.Create").errorCode, "BadArgument")
		expect.equal(
			hook:Invoke("saveAction", { action = "Save.Create", payload = { name = "x" } }).errorCode,
			"BadArgument"
		)
		expect.equal(
			hook:Invoke("saveAction", { userId = tostring(SHADOW), action = "Save.Create", payload = {} }).errorCode,
			"BadArgument"
		)
	end)

	t.test("saveAction passes a payload with a wrong field through to the validator", function()
		local hook = install()
		local response = hook:Invoke(
			"saveAction",
			{ userId = SHADOW, action = "Save.Delete", payload = { saveId = SAVE_ID, name = "Hook Test" } }
		)
		expect.equal(response.errorCode, "UnexpectedField")
	end)

	-- CM2-47: rawAction forwards a raw request to a real player's handler; these two refusals
	-- happen before any handler runs.
	t.test("rawAction refuses an unknown remote", function()
		local hook = install()
		expect.equal(hook:Invoke("rawAction", { userId = SHADOW, remote = "Nope" }).errorCode, "BadArgument")
	end)

	t.test("rawAction refuses a user without a player", function()
		local hook = install()
		expect.equal(hook:Invoke("rawAction", { userId = SHADOW, remote = "Business" }).errorCode, "NoPlayer")
	end)

	-- CM2-RC5FIX: both probes validate their argument before any world or ServerStorage access.
	t.test("perfProbe refuses a bad argument (CM2-RC5FIX)", function()
		local hook = install()
		expect.equal(hook:Invoke("perfProbe", { hide = { "Sky" } }).errorCode, "BadArgument")
		expect.equal(hook:Invoke("perfProbe", { hide = "Greenery" }).errorCode, "BadArgument")
		expect.equal(hook:Invoke("perfProbe", { seconds = "x" }).errorCode, "BadArgument")
	end)

	-- CM2-HANG41: perfProbe and runPlaytest refuse each other.
	t.test("perfProbe refuses during a playtest run", function()
		local hook = install()
		local ServerStorage = game:GetService("ServerStorage")
		local saved = ServerStorage:GetAttribute("PlaytestStatus")
		ServerStorage:SetAttribute("PlaytestStatus", "running")
		local called, response = pcall(function()
			return hook:Invoke("perfProbe", { seconds = 10, load = false, staff = false })
		end)
		ServerStorage:SetAttribute("PlaytestStatus", saved)
		expect.truthy(called)
		expect.equal(response.errorCode, "PlaytestRunning")
	end)

	t.test("npcRouteProbe refuses an unknown plot (CM2-RC5FIX)", function()
		local hook = install()
		expect.equal(hook:Invoke("npcRouteProbe", { plotId = "Plot_99" }).errorCode, "UnknownPlot")
	end)

	-- CM2-RC5FIX Amendment 1, C1: soak 03a gates on server physics + heartbeat time, not FPS.
	t.test("serverWorkOk gates physics + heartbeat at 16 ms (CM2-RC5FIX)", function()
		local serverWorkOk = StudioTestService.serverWorkOk :: any
		local ok, worst = serverWorkOk({ { physicsMs = 3, heartbeatMs = 1 } })
		expect.equal(ok, true)
		expect.equal(worst, 4)
		ok, worst = serverWorkOk({ { physicsMs = 3, heartbeatMs = 1 }, { physicsMs = 15, heartbeatMs = 2 } })
		expect.equal(ok, false)
		expect.equal(worst, 17)
		ok = serverWorkOk({ { physicsMs = -1, heartbeatMs = 1 } })
		expect.equal(ok, false)
	end)
end
