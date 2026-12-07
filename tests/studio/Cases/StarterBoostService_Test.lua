--!strict
-- CM2-STARTERBOOST: the once-per-player starter Cash Rush with the real SaveSlot, Persistence,
-- CompanyState and Plot services over fake DataStores and a mutable clock. No test touches a
-- real DataStore.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local SaveProfile = require(Shared:WaitForChild("SaveProfile"))
	local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local PersistenceService = require(Services:WaitForChild("PersistenceService"))
	local PlotService = require(Services:WaitForChild("PlotService"))
	local SaveSlotService = require(Services:WaitForChild("SaveSlotService"))
	local StarterBoostService = require(Services:WaitForChild("StarterBoostService"))
	local expect = t.expect

	local USER = 42
	local Config = GameConfig.StarterBoost
	local CAP = ShopConfig.BoostCapSeconds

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

	local function fakeStore()
		local store: any = { records = {}, writes = 0 }
		function store.UpdateAsync(_, key: string, transform)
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

	-- Sets up the services; play = true plays the starter save. notify and delay only record.
	local function setup(play: boolean)
		local env: any = { now = 1796600000, notices = {}, delays = {} }
		local function clock(): number
			return env.now
		end
		env.persistence = PersistenceService.new(fakeStore(), "job-a", clock, noWait)
		env.companies = CompanyStateService.new(env.persistence, clock, nil, noWait)
		env.profileStore = fakeStore()
		local counter = 0
		env.saveSlots = SaveSlotService.new({
			profileStore = env.profileStore,
			persistence = env.persistence,
			companies = env.companies,
			plots = PlotService.new({ "Plot_01", "Plot_02" }),
			clock = clock,
			wait = noWait,
			newSaveId = function(userId: number): string
				counter += 1
				return string.format("%d_%016x", userId, counter)
			end,
			filterName = function(_, text: string)
				return true, text
			end,
			teleport = function()
				return true
			end,
		})
		env.boost = StarterBoostService.new({
			saveSlots = env.saveSlots,
			companies = env.companies,
			clock = clock,
			notify = function(userId: number, key: string)
				table.insert(env.notices, { userId = userId, key = key })
			end,
			delay = function(seconds: number, fn: () -> ())
				table.insert(env.delays, { seconds = seconds, fn = fn })
			end,
		})
		local profile = env.saveSlots:openProfile(USER)
		expect.truthy(profile)
		env.saveId = profile.saves[1].saveId
		env.companyId = "save:" .. env.saveId
		if play then
			expect.truthy(env.saveSlots:play(USER, env.saveId))
		end
		return env
	end

	local function rush(env, companyId: string?): number
		return env.companies:snapshotForTest(companyId or env.companyId).purchases.boosts.CashX2
	end

	local function guard(env): number?
		local open, at = env.saveSlots:starterBoostOf(USER)
		expect.truthy(open)
		return at
	end

	local function storedGuard(env): number?
		return env.profileStore.records[SaveSlotService.profileKey(USER)].starterBoostAt
	end

	-- Creates and plays a second own save; returns its company ID.
	local function playNewSave(env, requestId: string): string
		local created = env.saveSlots:handle(USER, {
			version = 1,
			requestId = requestId,
			action = "Save.Create",
			payload = { name = "Second Lot" },
		})
		expect.truthy(created.ok)
		expect.truthy(env.saveSlots:play(USER, created.data.saveId))
		return "save:" .. created.data.saveId
	end

	t.test("grants once with a toast", function()
		local env = setup(true)
		expect.equal(rush(env), 0)
		local granted, code = env.boost:tryGrant(USER)
		expect.truthy(granted)
		expect.equal(code, nil)
		expect.equal(rush(env), 1800)
		expect.equal(guard(env), env.now)
		expect.equal(storedGuard(env), env.now)
		expect.equal(#env.notices, 1)
		expect.equal(env.notices[1].userId, USER)
		expect.equal(env.notices[1].key, "starterBoostToast")
		expect.equal(#env.delays, 0)
	end)

	t.test("second try is AlreadyGranted", function()
		local env = setup(true)
		expect.truthy((env.boost:tryGrant(USER)))
		local granted, code = env.boost:tryGrant(USER)
		expect.falsy(granted)
		expect.equal(code, "AlreadyGranted")
		expect.equal(rush(env), 1800)
		expect.equal(#env.notices, 1)
	end)

	t.test("no farming across saves", function()
		local env = setup(true)
		expect.truthy((env.boost:tryGrant(USER)))
		local companyB = playNewSave(env, "starter_create_0001")
		local granted, code = env.boost:tryGrant(USER)
		expect.falsy(granted)
		expect.equal(code, "AlreadyGranted")
		expect.equal(rush(env, companyB), 0)
		expect.equal(#env.notices, 1)
	end)

	t.test("second server", function()
		local env = setup(true)
		-- Another server granted: the stored profile has the field, this server's cache does not.
		env.profileStore.records[SaveSlotService.profileKey(USER)].starterBoostAt = 1796500000
		expect.equal(guard(env), nil)
		local granted, code = env.boost:tryGrant(USER)
		expect.falsy(granted)
		expect.equal(code, "AlreadyGranted")
		expect.equal(rush(env), 0)
		expect.equal(storedGuard(env), 1796500000)
		expect.equal(#env.notices, 0)
	end)

	t.test("no active save keeps the guard clear", function()
		local env = setup(false)
		local granted, code = env.boost:tryGrant(USER)
		expect.falsy(granted)
		expect.equal(code, "NoActiveSave")
		expect.equal(guard(env), nil)
		expect.equal(storedGuard(env), nil)
		expect.truthy(env.saveSlots:play(USER, env.saveId))
		expect.truthy((env.boost:tryGrant(USER)))
		expect.equal(rush(env), 1800)
		expect.equal(#env.notices, 1)
	end)

	t.test("cap", function()
		local env = setup(true)
		local state = env.companies._sessions[env.companyId].state
		state.purchases.boosts.CashX2 = CAP - 1000
		local granted, code = env.boost:tryGrant(USER)
		expect.falsy(granted)
		expect.equal(code, "BoostFull")
		expect.equal(guard(env), nil)
		expect.equal(storedGuard(env), nil)
		expect.equal(rush(env), CAP - 1000)
		state.purchases.boosts.CashX2 = CAP - 1800
		expect.truthy((env.boost:tryGrant(USER)))
		expect.equal(rush(env), CAP)
	end)

	t.test("owner only", function()
		local env = setup(true)
		local state = env.companies._sessions[env.companyId].state
		state.members[SaveProfile.userIdText(USER)] = "Member"
		local granted, code = env.boost:tryGrant(USER)
		expect.falsy(granted)
		expect.equal(code, "NotOwner")
		expect.equal(guard(env), nil)
		expect.equal(storedGuard(env), nil)
		expect.equal(rush(env), 0)
		expect.equal(#env.notices, 0)
		-- Amendment 1: the first own save played afterwards gets the boost.
		local companyB = playNewSave(env, "starter_create_0002")
		expect.truthy((env.boost:tryGrant(USER)))
		expect.equal(rush(env, companyB), 1800)
		expect.equal(#env.notices, 1)
		local again, againCode = env.boost:tryGrant(USER)
		expect.falsy(again)
		expect.equal(againCode, "AlreadyGranted")
	end)

	t.test("refused grant reverts", function()
		local env = setup(true)
		local state = env.companies._sessions[env.companyId].state
		local key = SaveProfile.userIdText(USER)
		local role = state.members[key]
		env.companies.memberRole = function()
			return "Owner"
		end
		state.members[key] = nil
		local granted, code = env.boost:tryGrant(USER)
		expect.falsy(granted)
		expect.equal(code, "Forbidden")
		expect.equal(guard(env), nil)
		expect.equal(storedGuard(env), nil)
		expect.equal(rush(env), 0)
		expect.equal(#env.notices, 0)
		state.members[key] = role
		env.companies.memberRole = nil
		expect.truthy((env.boost:tryGrant(USER)))
		expect.equal(rush(env), 1800)
		expect.equal(#env.notices, 1)
	end)

	t.test("disabled and busy", function()
		local env = setup(true)
		local writes = env.profileStore.writes
		Config.Enabled = false
		local called, granted, code = pcall(function()
			return env.boost:tryGrant(USER)
		end)
		Config.Enabled = true
		expect.truthy(called)
		expect.falsy(granted)
		expect.equal(code, "Disabled")
		env.boost._busy[USER] = true
		local busy, busyCode = env.boost:tryGrant(USER)
		env.boost._busy[USER] = nil
		expect.falsy(busy)
		expect.equal(busyCode, "GrantBusy")
		expect.equal(env.profileStore.writes, writes)
		expect.equal(guard(env), nil)
		expect.equal(rush(env), 0)
		expect.equal(#env.notices, 0)
	end)

	-- Amendment 1: the boost toast never overlaps the welcome-gift toast.
	t.test("toast waits for the snowman toast", function()
		local env = setup(true)
		expect.truthy((env.boost:tryGrant(USER, true)))
		expect.equal(rush(env), 1800)
		expect.equal(#env.notices, 0)
		expect.equal(#env.delays, 1)
		expect.equal(env.delays[1].seconds, 3.5)
		env.delays[1].fn()
		expect.equal(#env.notices, 1)
		expect.equal(env.notices[1].key, "starterBoostToast")
	end)

	t.test("no gift, no wait", function()
		local env = setup(true)
		expect.truthy((env.boost:tryGrant(USER, false)))
		expect.equal(#env.notices, 1)
		expect.equal(env.notices[1].key, "starterBoostToast")
		expect.equal(#env.delays, 0)
	end)
end
