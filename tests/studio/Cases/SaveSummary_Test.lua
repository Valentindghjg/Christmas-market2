--!strict
-- CM2-SAVESTAT: save-card summaries (day, cash, rating) in the player profile v2, the v1 -> v2
-- migration and its backfill, with the real SaveSlot, Persistence, CompanyState, Plot and
-- InviteCode services over fake DataStores and a fake clock. No test touches a real DataStore.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local SaveProfile = require(Shared:WaitForChild("SaveProfile"))
	local SaveSummary = require(Shared:WaitForChild("SaveSummary"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local InviteCodeService = require(Services:WaitForChild("InviteCodeService"))
	local PersistenceService = require(Services:WaitForChild("PersistenceService"))
	local PlotService = require(Services:WaitForChild("PlotService"))
	local SaveSlotService = require(Services:WaitForChild("SaveSlotService"))
	local expect = t.expect

	local USER = 42
	local FRIEND = 43
	local KEY_NAME_LIMIT = 50 -- real DataStore rule (KeyNameLimit)
	local PLOT_IDS = { "Plot_01", "Plot_02", "Plot_03", "Plot_04", "Plot_05", "Plot_06" }
	local SAVE_A = "42_0000000000000a01"
	local SAVE_B = "42_0000000000000b02"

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

	local function deepEqual(a: any, b: any): boolean
		if type(a) ~= "table" or type(b) ~= "table" then
			return a == b
		end
		for key, inner in pairs(a) do
			if not deepEqual(inner, b[key]) then
				return false
			end
		end
		for key in pairs(b) do
			if a[key] == nil then
				return false
			end
		end
		return true
	end

	-- Deep-copies on read and write like a real DataStore; UpdateAsync throws while
	-- failCount > 0, GetAsync while failGets > 0.
	local function fakeStore()
		local store: any = { records = {}, failCount = 0, failGets = 0, writes = 0, gets = 0 }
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
		function store.GetAsync(_, key: string)
			if store.failGets > 0 then
				store.failGets -= 1
				error("Throttled")
			end
			store.gets += 1
			return deepCopy(store.records[key])
		end
		return store
	end

	local function noWait() end

	local function setup()
		local env: any = { now = 1000, nextCode = 12344, counter = 0 }
		env.companyStore = fakeStore()
		env.profileStore = fakeStore()
		env.inviteStore = fakeStore()
		local function clock(): number
			return env.now
		end
		env.persistence = PersistenceService.new(env.companyStore, "job-a", clock, noWait)
		env.companies = CompanyStateService.new(env.persistence, clock, nil, noWait)
		env.plots = PlotService.new(PLOT_IDS, clock)
		env.invites = InviteCodeService.new(env.inviteStore, clock, noWait, function(): number
			env.nextCode += 1
			return env.nextCode
		end)
		env.service = SaveSlotService.new({
			profileStore = env.profileStore,
			persistence = env.persistence,
			companies = env.companies,
			plots = env.plots,
			invites = env.invites,
			clock = clock,
			wait = noWait,
			newSaveId = function(userId: number): string
				env.counter += 1
				return string.format("%d_%016x", userId, env.counter)
			end,
			filterName = function(_, text: string)
				return true, text
			end,
			teleport = function()
				return false
			end,
		})
		env.service:setActivationHandlers(function() end, function() end)
		env.companies:setSavedHandler(function(companyId, summary, userIds, final)
			env.service:noteSaved(companyId, summary, userIds, final)
		end)
		return env
	end

	local requestNumber = 0
	local function act(env, userId: number, action: string, payload: any?)
		requestNumber += 1
		return env.service:handle(userId, {
			version = 1,
			requestId = string.format("sum_req_%06d", requestNumber),
			action = action,
			payload = payload or {},
		})
	end

	local function order(env, companyId: string, userId: number)
		requestNumber += 1
		local response = env.companies:handle(companyId, userId, {
			version = 1,
			requestId = string.format("sum_order_%06d", requestNumber),
			action = "Supplier.PlaceOrder",
			payload = { speciesId = "DouglasFir", sizeId = "Medium", quantity = 1 },
		})
		expect.truthy(response.ok)
	end

	local function profileOf(env, userId: number)
		return env.profileStore.records[SaveSlotService.profileKey(userId)]
	end

	local function recordOf(env, saveId: string)
		return env.companyStore.records[PersistenceService.keyFor("save:" .. saveId)]
	end

	local function entryOf(env, userId: number, saveId: string)
		return SaveProfile.find(profileOf(env, userId), saveId)
	end

	local function v1Entry(saveId: string, name: string, lastPlayedAt: number)
		return {
			saveId = saveId,
			name = name,
			role = "Owner",
			size = "Solo",
			createdAt = 500,
			lastPlayedAt = lastPlayedAt,
			lastPlotId = "Plot_02",
		}
	end

	-- A stored v1 profile with saves A and B, past the legacy migration.
	local function v1Profile()
		local profile = SaveProfile.new(USER, 500)
		profile.profileVersion = 1
		profile.legacyState = "Done"
		profile.nextSaveNumber = 3
		profile.lastSaveId = SAVE_A
		profile.saves = { v1Entry(SAVE_A, "Lot A", 900), v1Entry(SAVE_B, "Lot B", 800) }
		profile.daily = { lastDay = 20000, streak = 2 }
		profile.musicVolume = 0.3
		profile.tutorialOffered = true
		return profile
	end

	-- USER plays the starter save, orders one tree and saves; returns its ID and company ID.
	local function playedStarter(env): (string, string)
		local profile = env.service:openProfile(USER)
		expect.truthy(profile)
		local saveId = profile.saves[1].saveId
		local companyId = "save:" .. saveId
		local ok, reason = env.service:play(USER, saveId)
		expect.equal(reason, nil)
		expect.truthy(ok)
		order(env, companyId, USER)
		expect.truthy(env.companies:flushDirty(true))
		return saveId, companyId
	end

	t.test("isValid accepts summaries and rejects bad fields", function()
		expect.truthy(SaveSummary.isValid({ day = 3, cash = 1615, ratingTenths = 45 }))
		expect.truthy(SaveSummary.isValid({ day = 1, cash = 0 }))
		local bad: { any } = {
			{ day = 0, cash = 10 },
			{ day = 1.5, cash = 10 },
			{ day = 1, cash = -1 },
			{ day = 1, cash = 0 / 0 },
			{ day = 1, cash = math.huge },
			{ day = 1, cash = 1e13 },
			{ day = 1, cash = 10, ratingTenths = 9 },
			{ day = 1, cash = 10, ratingTenths = 51 },
			{ day = 1, cash = 10, region = "EU" },
			"Day 1",
		}
		for _, value in ipairs(bad) do
			expect.falsy(SaveSummary.isValid(value))
		end
	end)

	t.test("summaryOf reads day, cash and rating", function()
		local state = BusinessState.new("save:" .. SAVE_A, USER)
		state.dayCycle.day = 4
		state.cash = 777
		state.reviews.recent = { 5, 4 }
		local summary = BusinessState.summaryOf(state)
		expect.truthy(summary)
		expect.truthy(SaveSummary.equal(summary, { day = 4, cash = 777, ratingTenths = 45 }))
		state.reviews.recent = {}
		local unrated = BusinessState.summaryOf(state)
		expect.truthy(SaveSummary.equal(unrated, { day = 4, cash = 777 }))
		state.reviews = nil
		local noReviews = BusinessState.summaryOf(state)
		expect.truthy(SaveSummary.equal(noReviews, { day = 4, cash = 777 }))
		state.cash = -1
		expect.equal(BusinessState.summaryOf(state), nil)
	end)

	t.test("migrate turns v1 into v2 once", function()
		local original = v1Profile()
		local stored = deepCopy(original)
		local migrated, changed = SaveProfile.migrate(stored)
		expect.truthy(migrated)
		expect.equal(changed, true)
		expect.equal(migrated.profileVersion, 2)
		expect.equal(migrated.summaryBackfill, "Pending")
		expect.truthy(deepEqual(migrated.saves, original.saves))
		expect.truthy(SaveProfile.validate(migrated))
		local snapshot = deepCopy(migrated)
		local again, changedAgain = SaveProfile.migrate(migrated)
		expect.equal(changedAgain, false)
		expect.truthy(deepEqual(again, snapshot))

		local empty = SaveProfile.new(USER, 500)
		empty.profileVersion = 1
		local emptyMigrated, emptyChanged = SaveProfile.migrate(empty)
		expect.equal(emptyChanged, true)
		expect.equal(emptyMigrated.profileVersion, 2)
		expect.equal(emptyMigrated.summaryBackfill, nil)

		local future = { profileVersion = 99, saves = "broken" }
		local futureCopy = deepCopy(future)
		local none, noneChanged = SaveProfile.migrate(future)
		expect.equal(none, nil)
		expect.equal(noneChanged, false)
		expect.truthy(deepEqual(future, futureCopy))
	end)

	t.test("open migrates a stored v1 profile without loss", function()
		local env = setup()
		local original = v1Profile()
		env.profileStore.records[SaveSlotService.profileKey(USER)] = deepCopy(original)
		expect.truthy(env.service:openProfile(USER))
		local stored = profileOf(env, USER)
		expect.equal(stored.profileVersion, 2)
		expect.equal(stored.summaryBackfill, "Pending")
		for key, value in pairs(original) do
			if key ~= "profileVersion" and key ~= "updatedAt" then
				expect.truthy(deepEqual(stored[key], value))
			end
		end
		expect.truthy(SaveProfile.validate(stored))
	end)

	-- Stored v1 profile with A (readable: day 5, cash 900) and B (unknown schema).
	local function backfillSetup()
		local env = setup()
		env.profileStore.records[SaveSlotService.profileKey(USER)] = v1Profile()
		local recordA = BusinessState.new("save:" .. SAVE_A, USER, "Lot A")
		recordA.dayCycle.day = 5
		recordA.cash = 900
		env.companyStore.records[PersistenceService.keyFor("save:" .. SAVE_A)] = recordA
		env.companyStore.records[PersistenceService.keyFor("save:" .. SAVE_B)] = { schemaVersion = 999 }
		expect.truthy(env.service:openProfile(USER))
		return env
	end

	t.test("backfill fills readable saves and leaves an unreadable one empty", function()
		local env = backfillSetup()
		local recordB = deepCopy(recordOf(env, SAVE_B))
		env.service:flushSummaries()
		expect.truthy(SaveSummary.equal(entryOf(env, USER, SAVE_A).summary, { day = 5, cash = 900 }))
		expect.equal(entryOf(env, USER, SAVE_B).summary, nil)
		expect.equal(profileOf(env, USER).summaryBackfill, nil)
		expect.equal(env.companyStore.writes, 0)
		expect.truthy(deepEqual(recordOf(env, SAVE_B), recordB))
		local writes = env.profileStore.writes
		env.service:flushSummaries()
		expect.equal(env.profileStore.writes, writes)
	end)

	t.test("a failed read keeps the backfill pending", function()
		local env = backfillSetup()
		local before = deepCopy(profileOf(env, USER))
		env.companyStore.failGets = 3
		env.service:flushSummaries()
		expect.truthy(deepEqual(profileOf(env, USER), before))
		expect.equal(profileOf(env, USER).summaryBackfill, "Pending")
		env.service:flushSummaries()
		expect.truthy(SaveSummary.equal(entryOf(env, USER, SAVE_A).summary, { day = 5, cash = 900 }))
		expect.equal(profileOf(env, USER).summaryBackfill, nil)
	end)

	t.test("a save writes the summary for every member", function()
		local env = setup()
		expect.truthy(env.service:openProfile(USER))
		local created = act(env, USER, "Save.Create", { name = "Duo Lot", size = "Duo" })
		expect.truthy(created.ok)
		local saveId = created.data.saveId
		local companyId = "save:" .. saveId
		local ok, reason = env.service:play(USER, saveId)
		expect.equal(reason, nil)
		expect.truthy(ok)
		local info = env.companies:teamInfo(companyId)
		expect.truthy(info and info.inviteCode)
		expect.truthy(act(env, FRIEND, "Save.Join", { code = info.inviteCode }).ok)
		local played, playError = env.service:play(FRIEND, saveId)
		expect.equal(playError, nil)
		expect.truthy(played)
		order(env, companyId, FRIEND)
		expect.truthy(env.companies:flushDirty(true))
		env.service:flushSummaries()
		local record = recordOf(env, saveId)
		expect.equal(record.cash, GameConfig.StartingCash - (GameConfig.wholesaleFor("DouglasFir", "Medium") :: number))
		for _, userId in ipairs({ USER, FRIEND }) do
			local summary = entryOf(env, userId, saveId).summary
			expect.truthy(summary)
			expect.equal(summary.cash, record.cash)
			expect.equal(summary.day, 1)
		end
	end)

	t.test("non-final writes are throttled, the final one is not", function()
		local env = setup()
		local saveId, companyId = playedStarter(env)
		env.service:flushSummaries()
		local firstCash = recordOf(env, saveId).cash
		expect.equal(entryOf(env, USER, saveId).summary.cash, firstCash)
		order(env, companyId, USER)
		env.now += 10
		expect.truthy(env.companies:flushDirty(true))
		local secondCash = recordOf(env, saveId).cash
		expect.truthy(secondCash < firstCash)
		local writes = env.profileStore.writes
		env.service:flushSummaries()
		expect.equal(env.profileStore.writes, writes)
		expect.equal(entryOf(env, USER, saveId).summary.cash, firstCash)
		expect.truthy(env.service:leave(USER, true))
		env.service:flushSummaries()
		expect.equal(entryOf(env, USER, saveId).summary.cash, secondCash)
		-- Played again without a change: the equal summary writes nothing.
		expect.truthy(env.service:openProfile(USER))
		local ok = env.service:play(USER, saveId)
		expect.truthy(ok)
		env.now += 400
		expect.truthy(env.companies:flushDirty(true))
		local before = env.profileStore.writes
		env.service:flushSummaries()
		expect.equal(env.profileStore.writes, before)
		expect.equal(entryOf(env, USER, saveId).summary.cash, secondCash)
	end)

	t.test("List and Hold rows carry the summary", function()
		local env = setup()
		local saveId = playedStarter(env)
		expect.truthy(env.service:leave(USER, true))
		env.service:flushSummaries()
		local created = act(env, USER, "Save.Create", { name = "Fresh Lot" })
		expect.truthy(created.ok)
		local stored = entryOf(env, USER, saveId).summary
		expect.truthy(stored)
		local listed = act(env, USER, "Save.List")
		expect.truthy(listed.ok)
		local held = act(env, USER, "Save.Hold", { plotId = "Plot_01" })
		expect.truthy(held.ok)
		for _, rows in ipairs({ listed.data.saves, held.data.saves }) do
			local seen = 0
			for _, row in ipairs(rows) do
				if row.saveId == saveId then
					seen += 1
					expect.truthy(SaveSummary.equal(row.summary, stored))
				elseif row.saveId == created.data.saveId then
					seen += 1
					expect.equal(row.summary, nil)
				end
			end
			expect.equal(seen, 2)
		end
	end)
end
