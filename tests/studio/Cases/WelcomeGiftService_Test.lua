--!strict
-- CM2-ONB6: the welcome gift grant with the real SaveSlot, Persistence, CompanyState and Plot
-- services over fake DataStores and a mutable clock. No test touches a real DataStore.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local PersistenceService = require(Services:WaitForChild("PersistenceService"))
	local PlotService = require(Services:WaitForChild("PlotService"))
	local SaveSlotService = require(Services:WaitForChild("SaveSlotService"))
	local WelcomeGiftService = require(Services:WaitForChild("WelcomeGiftService"))
	local expect = t.expect

	local USER = 42
	local START = GameConfig.WelcomeGift.StartUtc
	local END = GameConfig.WelcomeGift.EndUtc
	local IN_WINDOW = START + 3600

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

	-- Sets up the services with the profile created at `createdAt`; play = true plays the
	-- starter save.
	local function setup(createdAt: number, play: boolean)
		local env: any = { now = createdAt, notices = {} }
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
		local function newGift()
			return WelcomeGiftService.new({
				saveSlots = env.saveSlots,
				companies = env.companies,
				clock = clock,
				notify = function(userId: number, key: string)
					table.insert(env.notices, { userId = userId, key = key })
				end,
			})
		end
		env.newGift = newGift
		env.gift = newGift()
		local profile = env.saveSlots:openProfile(USER)
		expect.truthy(profile)
		env.saveId = profile.saves[1].saveId
		env.companyId = "save:" .. env.saveId
		if play then
			expect.truthy(env.saveSlots:play(USER, env.saveId))
		end
		return env
	end

	local function snapshot(env)
		return env.companies:snapshotForTest(env.companyId)
	end

	local function snowmen(env): number
		return snapshot(env).decorInventory.AdventSnowman or 0
	end

	local function guard(env): number?
		local open, facts = env.saveSlots:welcomeGiftOf(USER)
		expect.truthy(open)
		return facts.welcomeGiftAt
	end

	local function storedGuard(env): number?
		return env.profileStore.records[SaveSlotService.profileKey(USER)].welcomeGiftAt
	end

	t.test("grants one snowman to a first join in the window", function()
		local env = setup(IN_WINDOW, true)
		env.now = IN_WINDOW + 60
		local before = snapshot(env)
		local granted, code = env.gift:tryGrant(USER)
		expect.truthy(granted)
		expect.equal(code, nil)
		local after = snapshot(env)
		expect.equal(after.decorInventory.AdventSnowman, 1)
		expect.equal(after.cash, before.cash)
		expect.equal(after.reputation, before.reputation)
		expect.equal(after.purchases.boosts.CashX2, before.purchases.boosts.CashX2)
		local history = env.companies._sessions[env.companyId].state.history
		local last = history[#history]
		expect.equal(last.kind, "WelcomeGift")
		expect.equal(last.amount, 0)
		expect.equal(guard(env), IN_WINDOW + 60)
		expect.equal(#env.notices, 1)
		expect.equal(env.notices[1].userId, USER)
		expect.equal(env.notices[1].key, "welcomeGiftToast")
	end)

	t.test("a second try is AlreadyGranted without a write or a notice", function()
		local env = setup(IN_WINDOW, true)
		expect.truthy((env.gift:tryGrant(USER)))
		local writes = env.profileStore.writes
		local granted, code = env.gift:tryGrant(USER)
		expect.falsy(granted)
		expect.equal(code, "AlreadyGranted")
		expect.equal(env.profileStore.writes, writes)
		expect.equal(#env.notices, 1)
		expect.equal(snowmen(env), 1)
	end)

	t.test("a rejoin or another server does not grant again", function()
		local env = setup(IN_WINDOW, true)
		expect.truthy((env.gift:tryGrant(USER)))
		env.saveSlots:closeProfile(USER)
		expect.truthy(env.saveSlots:openProfile(USER))
		local other = env.newGift()
		local granted, code = other:tryGrant(USER)
		expect.falsy(granted)
		expect.equal(code, "AlreadyGranted")
		expect.equal(snowmen(env), 1)
		expect.equal(#env.notices, 1)
	end)

	t.test("a profile created before the window is NotEligible without a profile write", function()
		local env = setup(START - 1, true)
		local writes = env.profileStore.writes
		env.now = IN_WINDOW
		local granted, code = env.gift:tryGrant(USER)
		expect.falsy(granted)
		expect.equal(code, "NotEligible")
		expect.equal(env.profileStore.writes, writes)
		expect.equal(snowmen(env), 0)
		expect.equal(#env.notices, 0)
	end)

	t.test("a profile created at the window end is NotEligible", function()
		local env = setup(END, true)
		local granted, code = env.gift:tryGrant(USER)
		expect.falsy(granted)
		expect.equal(code, "NotEligible")
		expect.equal(snowmen(env), 0)
		expect.equal(guard(env), nil)
	end)

	t.test("a migrated legacy player is NotEligible", function()
		local env = setup(IN_WINDOW, true)
		env.saveSlots._profiles[USER].legacyState = "Done"
		local granted, code = env.gift:tryGrant(USER)
		expect.falsy(granted)
		expect.equal(code, "NotEligible")
		expect.equal(snowmen(env), 0)
		expect.equal(#env.notices, 0)
	end)

	t.test("without an active save the guard stays clear, then play grants once", function()
		local env = setup(IN_WINDOW, false)
		local granted, code = env.gift:tryGrant(USER)
		expect.falsy(granted)
		expect.equal(code, "NoActiveSave")
		expect.equal(guard(env), nil)
		expect.equal(storedGuard(env), nil)
		expect.truthy(env.saveSlots:play(USER, env.saveId))
		expect.truthy((env.gift:tryGrant(USER)))
		expect.equal((env.gift:tryGrant(USER)), false)
		expect.equal(snowmen(env), 1)
		expect.equal(#env.notices, 1)
	end)

	t.test("a refused grant reverts the guard and the next try grants once", function()
		local env = setup(IN_WINDOW, true)
		local session = env.companies._sessions[env.companyId]
		local mark = env.saveSlots.markWelcomeGift
		env.saveSlots.markWelcomeGift = function(...)
			local at, markError = mark(...)
			session.unloading = true
			return at, markError
		end
		local granted, code = env.gift:tryGrant(USER)
		expect.falsy(granted)
		expect.equal(code, "CompanyUnavailable")
		expect.equal(guard(env), nil)
		expect.equal(storedGuard(env), nil)
		expect.equal(#env.notices, 0)
		session.unloading = false
		env.saveSlots.markWelcomeGift = nil
		expect.truthy((env.gift:tryGrant(USER)))
		expect.equal((env.gift:tryGrant(USER)), false)
		expect.equal(snowmen(env), 1)
		expect.equal(#env.notices, 1)
	end)

	t.test("refuses a concurrent grant while one is in flight", function()
		local env = setup(IN_WINDOW, true)
		local grant = env.companies.grantReward
		local innerGranted, innerCode = nil, nil
		env.companies.grantReward = function(...)
			if innerCode == nil then
				innerGranted, innerCode = env.gift:tryGrant(USER)
			end
			return grant(...)
		end
		expect.truthy((env.gift:tryGrant(USER)))
		expect.falsy(innerGranted)
		expect.equal(innerCode, "GiftBusy")
		expect.equal(snowmen(env), 1)
		expect.equal(#env.notices, 1)
	end)

	t.test("the first-join override sets and clears eligibility", function()
		local env = setup(START - 86400, true)
		env.saveSlots._profiles[USER].legacyState = "Done"
		env.gift:setFirstJoinForTest(END)
		expect.equal(select(2, env.gift:tryGrant(USER)), "NotEligible")
		env.gift:setFirstJoinForTest(START)
		env.gift:setFirstJoinForTest(nil)
		expect.equal(select(2, env.gift:tryGrant(USER)), "NotEligible")
		expect.equal(snowmen(env), 0)
		env.gift:setFirstJoinForTest(START)
		expect.truthy((env.gift:tryGrant(USER)))
		expect.equal(snowmen(env), 1)
		expect.equal(#env.notices, 1)
	end)
end
