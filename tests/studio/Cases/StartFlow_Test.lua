--!strict
-- CM2-KID1: the server start of a joining player (SaveSlotStart), with the real Persistence,
-- CompanyState and Plot services over fake DataStores. No test touches a real DataStore.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local SaveProfile = require(Shared:WaitForChild("SaveProfile"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local PersistenceService = require(Services:WaitForChild("PersistenceService"))
	local PlotService = require(Services:WaitForChild("PlotService"))
	local SaveSlotService = require(Services:WaitForChild("SaveSlotService"))
	local expect = t.expect

	local USER = 42
	local PROFILE_KEY = "profile:42"
	local KEY_NAME_LIMIT = 50 -- real DataStore rule (KeyNameLimit)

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
	-- An optional store.beforeUpdate(key) runs at the start of every UpdateAsync.
	local function fakeStore()
		local store: any = { records = {}, failCount = 0, writes = 0, beforeUpdate = nil }
		function store.UpdateAsync(_, key: string, transform)
			if #key > KEY_NAME_LIMIT then
				error("KeyNameLimit: Key name exceeds the 50 character limit.")
			end
			if store.beforeUpdate then
				store.beforeUpdate(key)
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

	-- One SaveSlotService (one server) over the env's stores; `jobId` and `firstId` keep the
	-- servers' job and save ids apart.
	local function buildService(env, jobId: string, firstId: number)
		local function clock(): number
			return env.now
		end
		local persistence = PersistenceService.new(env.companyStore, jobId, clock, noWait)
		local companies = CompanyStateService.new(persistence, clock, nil, function(seconds: number)
			env.companyWait(seconds)
		end)
		local plots = PlotService.new(env.plotIds)
		local counter = firstId
		local service = SaveSlotService.new({
			profileStore = env.profileStore,
			persistence = persistence,
			companies = companies,
			plots = plots,
			clock = clock,
			wait = noWait,
			newSaveId = function(userId: number): string
				counter += 1
				return string.format("%d_%016x", userId, counter)
			end,
			filterName = function(userId: number, text: string)
				env.filterCalls += 1
				return env.filter(userId, text)
			end,
			teleport = function(userId: number, data)
				table.insert(env.teleports, { userId = userId, data = data })
				return env.teleportResult
			end,
			plotLabel = function(plotId: string): string?
				return env.labels[plotId]
			end,
		})
		service:setActivationHandlers(function(...)
			table.insert(env.activated, table.pack(...))
		end, function(...)
			table.insert(env.deactivated, table.pack(...))
		end)
		return service, plots, companies, persistence
	end

	local function setup(plotIds: { string }?)
		local env: any = {
			now = 1000,
			teleports = {},
			teleportResult = true,
			filterCalls = 0,
			activated = {},
			deactivated = {},
			companyWait = noWait,
			labels = {},
			plotIds = plotIds or { "Plot_01", "Plot_02" },
		}
		env.filter = function(_, text: string)
			return true, text
		end
		env.companyStore = fakeStore()
		env.profileStore = fakeStore()
		env.service, env.plots, env.companies, env.persistence = buildService(env, "job-a", 0)
		return env
	end

	local requestNumber = 0
	local function request(action: string, payload: any?, requestId: string?)
		requestNumber += 1
		return {
			version = 1,
			requestId = requestId or string.format("start_req_%06d", requestNumber),
			action = action,
			payload = payload or {},
		}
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

	local function create(env, name: string?): string
		local response = env.service:handle(USER, request("Save.Create", { name = name }))
		expect.truthy(response.ok)
		return response.data.saveId
	end

	local function delete(service, saveId: string, name: string)
		local response = service:handle(USER, request("Save.Delete", { saveId = saveId, confirmName = name }))
		expect.truthy(response.ok)
	end

	local function play(env, saveId: string, options: any?)
		return env.service:play(USER, saveId, options)
	end

	t.test("a new player starts on the starter save with a lot pick", function()
		local env = setup()
		local choice, reason = env.service:startChoice(USER)
		expect.equal(reason, nil)
		expect.truthy(choice)
		local value = stored(env)
		expect.equal(#value.saves, 1)
		expect.equal(choice.saveId, value.saves[1].saveId)
		expect.equal(value.saves[1].name, "Tree Lot 1")
		expect.equal(choice.pick, true)
		expect.equal(choice.created, false)
		expect.equal(choice.preferPlotId, nil)
	end)

	t.test("a player without saves gets one Solo save, once", function()
		local env = setup()
		local saveId = starter(env)
		delete(env.service, saveId, "Tree Lot 1")
		expect.equal(#stored(env).saves, 0)
		local choice, reason = env.service:startChoice(USER)
		expect.equal(reason, nil)
		expect.truthy(choice)
		expect.equal(choice.created, true)
		expect.equal(choice.pick, true)
		local entry = SaveProfile.find(stored(env), choice.saveId)
		expect.truthy(entry)
		expect.equal(entry.size, "Solo")
		expect.equal(entry.name, "Tree Lot 2")
		expect.equal(entry.role, "Owner")
		expect.equal(#stored(env).saves, 1)
		local again = env.service:startChoice(USER)
		expect.equal(again.saveId, choice.saveId)
		expect.equal(again.created, false)
		env.service:closeProfile(USER)
		local reopened = env.service:startChoice(USER)
		expect.equal(reopened.saveId, choice.saveId)
		expect.equal(reopened.created, false)
		expect.equal(#stored(env).saves, 1)
	end)

	t.test("two servers create only one save", function()
		local env = setup()
		local saveId = starter(env)
		delete(env.service, saveId, "Tree Lot 1")
		env.service:closeProfile(USER)
		local serviceB = buildService(env, "job-b", 100)
		local choiceB, reasonB = serviceB:startChoice(USER)
		expect.equal(reasonB, nil)
		expect.equal(choiceB.created, true)
		local choiceA, reasonA = env.service:startChoice(USER)
		expect.equal(reasonA, nil)
		expect.equal(choiceA.created, false)
		expect.equal(choiceA.saveId, choiceB.saveId)
		expect.equal(#stored(env).saves, 1)
	end)

	t.test("a returning player resumes the last save on its last plot", function()
		local env = setup()
		local saveId = starter(env)
		local played, playError = play(env, saveId, { plotId = "Plot_02" })
		expect.equal(playError, nil)
		expect.truthy(played)
		expect.truthy(env.service:leave(USER))
		local choice, reason = env.service:startChoice(USER)
		expect.equal(reason, nil)
		expect.equal(choice.saveId, saveId)
		expect.equal(choice.pick, false)
		expect.equal(choice.preferPlotId, "Plot_02")
		local ok, resumeError, data = play(env, choice.saveId, { preferPlotId = choice.preferPlotId })
		expect.equal(resumeError, nil)
		expect.truthy(ok)
		expect.equal(data.plotId, "Plot_02")
	end)

	t.test("without lastSaveId the most recently played save wins", function()
		local env = setup()
		starter(env)
		local saveX = create(env, "Lot X")
		expect.truthy(play(env, saveX))
		env.now = 2000
		local saveY = create(env, "Lot Y")
		expect.truthy(play(env, saveY))
		expect.truthy(env.service:leave(USER))
		delete(env.service, saveY, "Lot Y")
		expect.equal(stored(env).lastSaveId, nil)
		local choice, reason = env.service:startChoice(USER)
		expect.equal(reason, nil)
		expect.equal(choice.saveId, saveX)
		expect.equal(choice.pick, false)
	end)

	t.test("a taken preferred plot falls back to a free plot", function()
		local env = setup()
		local saveId = starter(env)
		expect.truthy(play(env, saveId, { plotId = "Plot_02" }))
		expect.truthy(env.service:leave(USER))
		expect.equal(env.plots:claim("save:77_other", "Plot_02"), "Plot_02")
		local choice = env.service:startChoice(USER)
		expect.equal(choice.preferPlotId, "Plot_02")
		local ok, reason, data = play(env, choice.saveId, { preferPlotId = choice.preferPlotId })
		expect.equal(reason, nil)
		expect.truthy(ok)
		expect.equal(data.plotId, "Plot_01")
	end)

	t.test("startChoice is refused while a save is active", function()
		local env = setup()
		local saveId = starter(env)
		expect.truthy(play(env, saveId))
		local profileWrites = env.profileStore.writes
		local companyWrites = env.companyStore.writes
		local choice, reason = env.service:startChoice(USER)
		expect.equal(choice, nil)
		expect.equal(reason, "AlreadyPlaying")
		expect.equal(env.profileStore.writes, profileWrites)
		expect.equal(env.companyStore.writes, companyWrites)
	end)

	t.test("a double play of the start save loads once", function()
		local env = setup()
		local choice = env.service:startChoice(USER)
		expect.truthy(choice)
		local first, firstError, firstData = play(env, choice.saveId, { preferPlotId = choice.preferPlotId })
		expect.equal(firstError, nil)
		expect.truthy(first)
		local second, secondError, secondData = play(env, choice.saveId, { preferPlotId = choice.preferPlotId })
		expect.equal(secondError, nil)
		expect.truthy(second)
		expect.equal(secondData.plotId, firstData.plotId)
		expect.equal(#env.activated, 1)
	end)

	t.test("an unreadable profile fails closed", function()
		local env = setup()
		env.profileStore.failCount = 99
		local choice, reason = env.service:startChoice(USER)
		expect.equal(choice, nil)
		expect.equal(reason, "ProfileUnavailable")
		expect.equal(env.profileStore.writes, 0)
		expect.equal(env.companyStore.writes, 0)
		expect.equal(stored(env), nil)
	end)
end
