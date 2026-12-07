--!strict
-- CM2-STARTERBOOST B: the hidden newcomer x2 with the real SaveSlot, Persistence, CompanyState and
-- Plot services over fake DataStores and a mutable clock. No test touches a real DataStore.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local SaveProfile = require(Shared:WaitForChild("SaveProfile"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local NewcomerBoostService = require(Services:WaitForChild("NewcomerBoostService"))
	local PersistenceService = require(Services:WaitForChild("PersistenceService"))
	local PlotService = require(Services:WaitForChild("PlotService"))
	local SaveSlotService = require(Services:WaitForChild("SaveSlotService"))
	local expect = t.expect

	local USER = 42
	local SECONDS = GameConfig.NewcomerBoost.Seconds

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

	-- Sets up the services with a fresh profile; play = true plays the starter save. defer runs
	-- at once; the only player is USER.
	local function setup(play: boolean)
		local env: any = { now = 1796600000 }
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
		env.newcomer = NewcomerBoostService.new({
			saveSlots = env.saveSlots,
			companies = env.companies,
			userIds = function(): { number }
				return { USER }
			end,
			defer = function(fn: () -> ())
				fn()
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

	local function stored(env): number?
		return env.profileStore.records[SaveSlotService.profileKey(USER)].newcomerSeconds
	end

	local function on(env, companyId: string?): boolean
		return env.companies:newcomerOn(companyId or env.companyId)
	end

	local function multiplier(env): number
		local state = env.companies._sessions[env.companyId].state
		return env.companies:cashMultiplierOf(env.companyId, state)
	end

	local function ticks(env, count: number)
		for _ = 1, count do
			env.newcomer:tick(5)
		end
	end

	t.test("new profile is a newcomer, old is not", function()
		local env = setup(true)
		expect.equal(stored(env), 0)
		env.newcomer:refresh(USER)
		expect.truthy(on(env))
		-- An existing profile has no field.
		expect.truthy(env.saveSlots:setNewcomerForTest(USER, nil))
		env.newcomer:resetForTest(USER)
		env.newcomer:refresh(USER)
		expect.falsy(on(env))
		-- A migrated legacy player is never a newcomer.
		expect.truthy(env.saveSlots:setNewcomerForTest(USER, 0))
		env.saveSlots._profiles[USER].legacyState = "Done"
		-- A live player never has the Studio test override (Amendment 4).
		env.saveSlots._newcomerTestOverride[USER] = nil
		env.newcomer:resetForTest(USER)
		env.newcomer:refresh(USER)
		expect.falsy(on(env))
		ticks(env, 2)
		expect.falsy(on(env))
		expect.equal(stored(env), 0)
	end)

	-- CM2-STARTERBOOST Amendment 4: the Studio hook arms a migrated legacy profile while it is on.
	t.test("test override arms a legacy profile", function()
		local env = setup(true)
		expect.equal(stored(env), 0)
		-- legacyState Done in the store and the cache, so a cache refresh keeps it.
		env.profileStore.records[SaveSlotService.profileKey(USER)].legacyState = "Done"
		env.saveSlots._profiles[USER].legacyState = "Done"
		env.newcomer:resetForTest(USER)
		env.newcomer:refresh(USER)
		expect.falsy(on(env))
		expect.equal(env.saveSlots:legacyStateOf(USER), "Done")
		-- The override arms it.
		expect.truthy(env.saveSlots:setNewcomerForTest(USER, 0))
		env.newcomer:resetForTest(USER)
		env.newcomer:refresh(USER)
		expect.truthy(on(env))
		expect.equal(env.saveSlots:legacyStateOf(USER), "Done")
		-- nil clears the field and the override.
		expect.truthy(env.saveSlots:setNewcomerForTest(USER, nil))
		env.newcomer:resetForTest(USER)
		env.newcomer:refresh(USER)
		expect.falsy(on(env))
		expect.equal(env.saveSlots._newcomerTestOverride[USER], nil)
	end)

	t.test("ends after 600 s of play", function()
		local env = setup(true)
		env.newcomer:refresh(USER)
		expect.truthy(on(env))
		expect.equal(multiplier(env), 2)
		ticks(env, 119)
		expect.truthy(on(env))
		expect.equal(env.newcomer._seconds[USER], 595)
		ticks(env, 1)
		expect.falsy(on(env))
		expect.equal(multiplier(env), 1)
		expect.equal(stored(env), SECONDS)
		ticks(env, 3)
		expect.equal(env.newcomer._seconds[USER], SECONDS)
		expect.falsy(on(env))
	end)

	t.test("stacks multiplicatively", function()
		local env = setup(true)
		env.newcomer:refresh(USER)
		expect.equal(multiplier(env), 2)
		env.companies._sessions[env.companyId].state.purchases.boosts.CashX2 = 1800
		expect.equal(multiplier(env), 4)
		env.companies:setPerks(env.companyId, { cashX2 = true })
		expect.equal(multiplier(env), 8)
		env.companies:setNewcomer(env.companyId, false)
		expect.equal(multiplier(env), 4)
	end)

	t.test("owner only, loaded save only", function()
		local member = setup(true)
		local state = member.companies._sessions[member.companyId].state
		state.members[SaveProfile.userIdText(USER)] = "Member"
		member.newcomer:refresh(USER)
		ticks(member, 3)
		expect.falsy(on(member))
		expect.equal(member.newcomer._seconds[USER], 0)
		expect.equal(stored(member), 0)
		local idle = setup(false)
		idle.newcomer:refresh(USER)
		ticks(idle, 3)
		expect.falsy(on(idle))
		expect.equal(idle.newcomer._seconds[USER], 0)
		expect.equal(stored(idle), 0)
	end)

	t.test("a new save does not reset", function()
		local env = setup(true)
		env.newcomer:refresh(USER)
		ticks(env, 60)
		expect.equal(env.newcomer._seconds[USER], 300)
		expect.equal(stored(env), 300)
		local created = env.saveSlots:handle(USER, {
			version = 1,
			requestId = "newcomer_create_0001",
			action = "Save.Create",
			payload = { name = "Second Lot" },
		})
		expect.truthy(created.ok)
		expect.truthy(env.saveSlots:play(USER, created.data.saveId))
		local companyB = "save:" .. created.data.saveId
		env.newcomer:refresh(USER)
		expect.equal(env.newcomer._seconds[USER], 300)
		expect.truthy(on(env, companyB))
		expect.falsy(on(env))
	end)

	t.test("flush is monotonic", function()
		local env = setup(true)
		expect.truthy(env.saveSlots:setNewcomerForTest(USER, 300))
		expect.truthy(env.saveSlots:flushNewcomer(USER, 240))
		expect.equal(stored(env), 300)
		expect.truthy(env.saveSlots:flushNewcomer(USER, 360))
		expect.equal(stored(env), 360)
		expect.truthy(env.saveSlots:flushNewcomer(USER, 900))
		expect.equal(stored(env), SECONDS)
		expect.truthy(env.saveSlots:setNewcomerForTest(USER, nil))
		expect.truthy(env.saveSlots:flushNewcomer(USER, 100))
		expect.equal(stored(env), nil)
	end)

	t.test("leave flushes", function()
		local env = setup(true)
		env.newcomer:refresh(USER)
		ticks(env, 25)
		expect.equal(env.newcomer._seconds[USER], 125)
		expect.equal(stored(env), 120)
		env.newcomer:forgetUser(USER)
		expect.equal(stored(env), 125)
		expect.falsy(on(env))
		expect.equal(env.newcomer._seconds[USER], nil)
	end)
end
