--!strict
-- CM2-SPAWN: join from the air (SaveSlotJoin: Save.Lots, Save.Hold, Save.Release, Save.Start),
-- with the real Persistence, CompanyState, Plot and InviteCode services over fake DataStores and
-- a fake clock. No test touches a real DataStore.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local SaveProfile = require(Shared:WaitForChild("SaveProfile"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local InviteCodeService = require(Services:WaitForChild("InviteCodeService"))
	local PersistenceService = require(Services:WaitForChild("PersistenceService"))
	local PlotService = require(Services:WaitForChild("PlotService"))
	local SaveSlotService = require(Services:WaitForChild("SaveSlotService"))
	local expect = t.expect

	local USER = 42
	local OTHER = 43
	local PROFILE_KEY = "profile:42"
	local KEY_NAME_LIMIT = 50 -- real DataStore rule (KeyNameLimit)
	local PLOT_IDS = { "Plot_01", "Plot_02", "Plot_03", "Plot_04", "Plot_05", "Plot_06" }

	local function deepCopy(value)
		if type(value) ~= "table" then
			return value
		end
		local copy = {}
		for key, inner in pairs(value) do
			copy[key] = deepCopy(inner)
		end
		return copy
	end

	-- Deep-copies on read and write like a real DataStore; throws while failCount > 0.
	local function fakeStore()
		local store: any = { records = {}, failCount = 0, writes = 0 }
		function store.UpdateAsync(_, key: string, transform)
			if #key > KEY_NAME_LIMIT then
				error("KeyNameLimit: Key name exceeds the 50 character limit.")
			end
			if store.failCount > 0 then
				store.failCount -= 1
				error("Throttled")
			end
			local nextValue = transform(deepCopy(store.records[key]))
			if nextValue ~= nil then
				store.records[key] = deepCopy(nextValue)
				store.writes += 1
			end
			return deepCopy(store.records[key])
		end
		return store
	end

	local function noWait() end

	-- One SaveSlotService (one server) over the env's stores; its PlotService runs on the env's
	-- fake clock. `jobId` and `firstId` keep the servers' job and save ids apart.
	local function buildService(env, jobId: string, firstId: number)
		local function clock(): number
			return env.now
		end
		local persistence = PersistenceService.new(env.companyStore, jobId, clock, noWait)
		local companies = CompanyStateService.new(persistence, clock, nil, noWait)
		local plots = PlotService.new(PLOT_IDS, clock)
		local invites = InviteCodeService.new(env.inviteStore, clock, noWait, function(): number
			env.nextCode += 1
			return env.nextCode
		end)
		local counter = firstId
		local service = SaveSlotService.new({
			profileStore = env.profileStore,
			persistence = persistence,
			companies = companies,
			plots = plots,
			invites = invites,
			clock = clock,
			wait = noWait,
			newSaveId = function(userId: number): string
				counter += 1
				return string.format("%d_%016x", userId, counter)
			end,
			filterName = function(_, text: string)
				return true, text
			end,
			teleport = function(userId: number, data)
				table.insert(env.teleports, { userId = userId, data = data })
				return true
			end,
		})
		local activated = {}
		service:setActivationHandlers(function(...)
			table.insert(activated, table.pack(...))
		end, function() end)
		return service, plots, companies, activated
	end

	local function setup()
		local env: any = {
			now = 1000,
			teleports = {},
			nextCode = 12344,
		}
		env.companyStore = fakeStore()
		env.profileStore = fakeStore()
		env.inviteStore = fakeStore()
		env.service, env.plots, env.companies, env.activated = buildService(env, "job-a", 0)
		return env
	end

	local requestNumber = 0
	local function request(action: string, payload: any?)
		requestNumber += 1
		return {
			version = 1,
			requestId = string.format("join_req_%06d", requestNumber),
			action = action,
			payload = payload or {},
		}
	end

	local function act(service, userId: number, action: string, payload: any?)
		return service:handle(userId, request(action, payload))
	end

	local function stored(env)
		return env.profileStore.records[PROFILE_KEY]
	end

	-- Opens the profile of a new player and returns the starter save's ID.
	local function starter(env): string
		local profile = env.service:openProfile(USER)
		expect.truthy(profile)
		return profile.saves[1].saveId
	end

	local function rowOf(lots, plotId: string)
		for _, row in ipairs(lots.data.plots) do
			if row.plotId == plotId then
				return row
			end
		end
		return nil
	end

	-- Starter save deleted: the player has no saves.
	local function withoutSaves(env)
		local saveId = starter(env)
		local deleted = act(env.service, USER, "Save.Delete", { saveId = saveId, confirmName = "Tree Lot 1" })
		expect.truthy(deleted.ok)
		expect.equal(#stored(env).saves, 0)
	end

	t.test("browse, hold, start on the held plot", function()
		local env = setup()
		local saveId = starter(env)
		local lots = act(env.service, USER, "Save.Lots")
		expect.truthy(lots.ok)
		expect.equal(lots.data.total, 6)
		expect.equal(#lots.data.plots, 6)
		expect.equal(lots.data.startIndex, 2)
		expect.equal(lots.data.plots[2].plotId, "Plot_02")
		expect.equal(lots.data.plots[2].side, "South")
		expect.equal(lots.data.plots[5].side, "North")
		local held = act(env.service, USER, "Save.Hold", { plotId = "Plot_02" })
		expect.truthy(held.ok)
		expect.equal(held.data.plotId, "Plot_02")
		expect.equal(held.data.seconds, 60)
		expect.equal(held.data.firstVisit, true)
		expect.equal(#held.data.saves, 1)
		local again = act(env.service, USER, "Save.Lots")
		expect.equal(again.data.heldPlotId, "Plot_02")
		expect.equal(rowOf(again, "Plot_02").mine, true)
		expect.equal(rowOf(again, "Plot_02").free, true)
		local started = act(env.service, USER, "Save.Start", {})
		expect.truthy(started.ok)
		expect.equal(started.data.saveId, saveId)
		expect.equal(started.data.plotId, "Plot_02")
		expect.equal(started.data.created, false)
		expect.equal(env.plots:getPlot("save:" .. saveId), "Plot_02")
		expect.falsy(env.plots:hasHold(USER))
	end)

	t.test("first visit without saves creates one Solo save, once", function()
		local env = setup()
		withoutSaves(env)
		local held = act(env.service, USER, "Save.Hold", { plotId = "Plot_01" })
		expect.truthy(held.ok)
		expect.equal(held.data.firstVisit, true)
		local first = act(env.service, USER, "Save.Start", {})
		expect.truthy(first.ok)
		expect.equal(first.data.created, true)
		local entry = SaveProfile.find(stored(env), first.data.saveId)
		expect.truthy(entry)
		expect.equal(entry.size, "Solo")
		expect.equal(entry.role, "Owner")
		local second = act(env.service, USER, "Save.Start", {})
		expect.truthy(second.ok)
		expect.equal(second.data.created, false)
		expect.equal(second.data.saveId, first.data.saveId)
		-- Rejoin.
		expect.truthy(env.service:leave(USER, true))
		expect.truthy(act(env.service, USER, "Save.Hold", { plotId = "Plot_01" }).ok)
		local rejoined = act(env.service, USER, "Save.Start", {})
		expect.truthy(rejoined.ok)
		expect.equal(rejoined.data.created, false)
		expect.equal(rejoined.data.saveId, first.data.saveId)
		expect.equal(#stored(env).saves, 1)
	end)

	t.test("two servers create only one start save", function()
		local env = setup()
		-- Server A caches the profile without saves.
		withoutSaves(env)
		local serviceB = buildService(env, "job-b", 100)
		expect.truthy(act(serviceB, USER, "Save.Hold", { plotId = "Plot_01" }).ok)
		local startB = act(serviceB, USER, "Save.Start", {})
		expect.truthy(startB.ok)
		expect.equal(startB.data.created, true)
		expect.truthy(serviceB:leave(USER, true))
		expect.truthy(act(env.service, USER, "Save.Hold", { plotId = "Plot_01" }).ok)
		local startA = act(env.service, USER, "Save.Start", {})
		expect.truthy(startA.ok)
		expect.equal(startA.data.created, false)
		expect.equal(startA.data.saveId, startB.data.saveId)
		expect.equal(#stored(env).saves, 1)
	end)

	t.test("back frees the hold", function()
		local env = setup()
		starter(env)
		expect.truthy(act(env.service, USER, "Save.Hold", { plotId = "Plot_03" }).ok)
		local blocked = act(env.service, OTHER, "Save.Hold", { plotId = "Plot_03" })
		expect.equal(blocked.errorCode, "PlotTaken")
		local released = act(env.service, USER, "Save.Release")
		expect.truthy(released.ok)
		expect.equal(released.data.released, true)
		local other = act(env.service, OTHER, "Save.Hold", { plotId = "Plot_03" })
		expect.truthy(other.ok)
		expect.equal(env.plots:holdUserOf("Plot_03"), OTHER)
		expect.equal(act(env.service, USER, "Save.Release").data.released, false)
	end)

	t.test("an expired hold frees the plot", function()
		local env = setup()
		starter(env)
		expect.truthy(act(env.service, USER, "Save.Hold", { plotId = "Plot_01" }).ok)
		env.now += 61
		expect.truthy(act(env.service, OTHER, "Save.Hold", { plotId = "Plot_01" }).ok)
		local started = act(env.service, USER, "Save.Start", {})
		expect.falsy(started.ok)
		expect.equal(started.errorCode, "PlotTaken")
		expect.equal(#env.activated, 0)
		expect.equal(env.plots:holdUserOf("Plot_01"), OTHER)
	end)

	t.test("an expired hold nobody took still starts", function()
		local env = setup()
		starter(env)
		expect.truthy(act(env.service, USER, "Save.Hold", { plotId = "Plot_04" }).ok)
		env.now += 61
		local started = act(env.service, USER, "Save.Start", {})
		expect.truthy(started.ok)
		expect.equal(started.data.plotId, "Plot_04")
	end)

	t.test("two players race for one plot", function()
		local env = setup()
		starter(env)
		expect.truthy(act(env.service, USER, "Save.Hold", { plotId = "Plot_02" }).ok)
		local raced = act(env.service, OTHER, "Save.Hold", { plotId = "Plot_02" })
		expect.falsy(raced.ok)
		expect.equal(raced.errorCode, "PlotTaken")
		local lots = act(env.service, OTHER, "Save.Lots")
		expect.truthy(lots.ok)
		expect.equal(rowOf(lots, "Plot_02").free, false)
		expect.equal(rowOf(lots, "Plot_02").mine, false)
		expect.equal(lots.data.heldPlotId, nil)
		-- Plot_02 is not free for OTHER, so the list starts at Plot_05 (the same distance).
		expect.equal(lots.data.startIndex, 5)
	end)

	t.test("start without a hold is refused", function()
		local env = setup()
		starter(env)
		local started = act(env.service, USER, "Save.Start", {})
		expect.falsy(started.ok)
		expect.equal(started.errorCode, "NoHold")
		expect.equal(#env.activated, 0)
		expect.equal(env.companyStore.writes, 0)
	end)

	t.test("returning player: saves last-played first", function()
		local env = setup()
		local first = starter(env)
		local created = act(env.service, USER, "Save.Create", { name = "Lot X" })
		expect.truthy(created.ok)
		local second = created.data.saveId
		expect.truthy(env.service:play(USER, first))
		expect.truthy(env.service:leave(USER))
		env.now = 2000
		expect.truthy(env.service:play(USER, second))
		expect.truthy(env.service:leave(USER))
		local held = act(env.service, USER, "Save.Hold", { plotId = "Plot_01" })
		expect.truthy(held.ok)
		expect.equal(held.data.firstVisit, false)
		expect.equal(held.data.saves[1].saveId, second)
		expect.equal(held.data.saves[2].saveId, first)
	end)

	t.test("double start loads once", function()
		local env = setup()
		starter(env)
		expect.truthy(act(env.service, USER, "Save.Hold", { plotId = "Plot_06" }).ok)
		local first = act(env.service, USER, "Save.Start", {})
		expect.truthy(first.ok)
		local second = act(env.service, USER, "Save.Start", {})
		expect.truthy(second.ok)
		expect.equal(second.data.saveId, first.data.saveId)
		expect.equal(second.data.plotId, first.data.plotId)
		expect.equal(second.data.plotId, "Plot_06")
		expect.equal(#env.activated, 1)
	end)

	t.test("hold and start refused while playing", function()
		local env = setup()
		local saveId = starter(env)
		local created = act(env.service, USER, "Save.Create", { name = "Lot Y" })
		expect.truthy(created.ok)
		expect.truthy(act(env.service, USER, "Save.Hold", { plotId = "Plot_01" }).ok)
		expect.truthy(act(env.service, USER, "Save.Start", { saveId = saveId }).ok)
		local held = act(env.service, USER, "Save.Hold", { plotId = "Plot_02" })
		expect.equal(held.errorCode, "AlreadyPlaying")
		expect.equal(env.plots:holdUserOf("Plot_02"), nil)
		local other = act(env.service, USER, "Save.Start", { saveId = created.data.saveId })
		expect.equal(other.errorCode, "AlreadyPlaying")
		local same = act(env.service, USER, "Save.Start", { saveId = saveId })
		expect.truthy(same.ok)
		expect.equal(same.data.saveId, saveId)
		expect.equal(same.data.plotId, "Plot_01")
		expect.equal(#env.activated, 1)
	end)

	t.test("a teammate's live save starts without a hold", function()
		local env = setup()
		starter(env)
		local created = act(env.service, USER, "Save.Create", { name = "Duo Lot", size = "Duo" })
		expect.truthy(created.ok)
		local saveId = created.data.saveId
		expect.truthy(act(env.service, USER, "Save.Hold", { plotId = "Plot_03" }).ok)
		expect.truthy(act(env.service, USER, "Save.Start", { saveId = saveId }).ok)
		local info = env.companies:teamInfo("save:" .. saveId)
		expect.truthy(info and info.inviteCode)
		expect.truthy(act(env.service, OTHER, "Save.Join", { code = info.inviteCode }).ok)
		expect.equal(env.service:liveSaveFor(OTHER), saveId)
		local started = act(env.service, OTHER, "Save.Start", { saveId = saveId })
		expect.truthy(started.ok)
		expect.equal(started.data.plotId, "Plot_03")
		expect.equal(env.service:activeCompanyId(OTHER), "save:" .. saveId)
	end)

	t.test("a failed start frees the lot; holding it again starts there", function()
		local env = setup()
		local saveId = starter(env)
		expect.truthy(act(env.service, USER, "Save.Hold", { plotId = "Plot_04" }).ok)
		env.companyStore.failCount = 99
		local failed = act(env.service, USER, "Save.Start", {})
		expect.falsy(failed.ok)
		expect.falsy(env.plots:hasHold(USER))
		expect.equal(env.plots:holdUserOf("Plot_04"), nil)
		expect.equal(env.plots:holderOf("Plot_04"), nil)
		env.companyStore.failCount = 0
		expect.truthy(act(env.service, USER, "Save.Hold", { plotId = "Plot_04" }).ok)
		local started = act(env.service, USER, "Save.Start", {})
		expect.truthy(started.ok)
		expect.equal(started.data.saveId, saveId)
		expect.equal(started.data.plotId, "Plot_04")
		expect.equal(env.plots:getPlot("save:" .. saveId), "Plot_04")
	end)

	t.test("a joined save starts on the held lot", function()
		local env = setup()
		starter(env)
		local created = act(env.service, USER, "Save.Create", { name = "Duo Lot", size = "Duo" })
		expect.truthy(created.ok)
		local saveId = created.data.saveId
		expect.truthy(env.service:play(USER, saveId))
		local info = env.companies:teamInfo("save:" .. saveId)
		expect.truthy(info and info.inviteCode)
		local code = info.inviteCode
		expect.truthy(env.service:leave(USER))
		expect.truthy(act(env.service, OTHER, "Save.Join", { code = code }).ok)
		expect.truthy(act(env.service, OTHER, "Save.Hold", { plotId = "Plot_05" }).ok)
		local started = act(env.service, OTHER, "Save.Start", { saveId = saveId })
		expect.truthy(started.ok)
		expect.equal(started.data.plotId, "Plot_05")
		expect.equal(env.plots:getPlot("save:" .. saveId), "Plot_05")
		expect.falsy(env.plots:hasHold(OTHER))
	end)

	t.test("an unreadable profile fails closed", function()
		local env = setup()
		env.profileStore.failCount = 99
		local started = act(env.service, USER, "Save.Start", {})
		expect.falsy(started.ok)
		expect.equal(started.errorCode, "ProfileUnavailable")
		expect.equal(env.profileStore.writes, 0)
		expect.equal(env.companyStore.writes, 0)
		expect.equal(stored(env), nil)
	end)
end
