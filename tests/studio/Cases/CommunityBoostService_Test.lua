--!strict
-- CM2-COMMBOOST: the Community.Claim action with the real SaveSlot, Persistence, CompanyState and
-- Plot services over fake DataStores and a mutable clock. No test touches a real DataStore.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local SaveProfile = require(Shared:WaitForChild("SaveProfile"))
	local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CommunityBoostService = require(Services:WaitForChild("CommunityBoostService"))
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local PersistenceService = require(Services:WaitForChild("PersistenceService"))
	local PlotService = require(Services:WaitForChild("PlotService"))
	local SaveSlotService = require(Services:WaitForChild("SaveSlotService"))
	local expect = t.expect

	local USER = 42
	local GROUP = GameConfig.DailyRewards.GroupId
	local BOOST = GameConfig.CommunityBoost.BoostSeconds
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

	-- Sets up the services; play = true plays the starter save. The player is a group member
	-- unless the test replaces env.groupsOf.
	local function setup(play: boolean)
		local env: any = { now = 1796600000, attributes = {} }
		local function clock(): number
			return env.now
		end
		env.groupsOf = function(_userId: number): any
			return { { Id = GROUP } }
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
		env.boost = CommunityBoostService.new({
			saveSlots = env.saveSlots,
			companies = env.companies,
			clock = clock,
			groupsOf = function(userId: number)
				return env.groupsOf(userId)
			end,
			setAttribute = function(userId: number, name: string, value: any)
				env.attributes[userId] = env.attributes[userId] or {}
				env.attributes[userId][name] = value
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

	local requestNumber = 0
	local function claimRequest(payload: any?)
		requestNumber += 1
		return {
			version = 1,
			requestId = string.format("community_req_%06d", requestNumber),
			action = "Community.Claim",
			payload = payload or {},
		}
	end

	local function claim(env)
		return env.boost:handle(USER, claimRequest())
	end

	local function rush(env, companyId: string?): number
		return env.companies:snapshotForTest(companyId or env.companyId).purchases.boosts.CashX2
	end

	local function guard(env): number?
		local open, at = env.saveSlots:communityBoostOf(USER)
		expect.truthy(open)
		return at
	end

	local function storedGuard(env): number?
		return env.profileStore.records[SaveSlotService.profileKey(USER)].communityBoostAt
	end

	-- Runs fn with GameConfig.DailyRewards.GroupId set to groupId and restores it afterwards.
	local function withGroup(groupId: number, fn: () -> ())
		local original = GameConfig.DailyRewards.GroupId
		GameConfig.DailyRewards.GroupId = groupId
		local ok, err = pcall(fn)
		GameConfig.DailyRewards.GroupId = original
		if not ok then
			error(err, 0)
		end
	end

	t.test("grants once", function()
		local env = setup(true)
		expect.equal(rush(env), 0)
		local response = claim(env)
		expect.truthy(response.ok)
		expect.equal(type(response.revision), "number")
		expect.equal(response.data.boostSeconds, BOOST)
		expect.equal(rush(env), 1800)
		expect.equal(guard(env), env.now)
		expect.equal(storedGuard(env), env.now)
		expect.equal(env.attributes[USER].CommunityBoostClaimed, true)
		expect.equal(env.attributes[USER].CommunityGroupId, GROUP)
		local again = claim(env)
		expect.falsy(again.ok)
		expect.equal(again.errorCode, "AlreadyClaimed")
		expect.equal(rush(env), 1800)
	end)

	t.test("across saves", function()
		local env = setup(true)
		expect.truthy(claim(env).ok)
		local created = env.saveSlots:handle(USER, {
			version = 1,
			requestId = "community_create_0001",
			action = "Save.Create",
			payload = { name = "Second Lot" },
		})
		expect.truthy(created.ok)
		local companyB = "save:" .. created.data.saveId
		expect.truthy(env.saveSlots:play(USER, created.data.saveId))
		local before = env.companies:snapshotForTest(companyB)
		local again = claim(env)
		expect.equal(again.errorCode, "AlreadyClaimed")
		local after = env.companies:snapshotForTest(companyB)
		expect.equal(after.purchases.boosts.CashX2, before.purchases.boosts.CashX2)
		expect.equal(after.cash, before.cash)
	end)

	t.test("second server", function()
		local env = setup(true)
		-- Another server claimed: the stored profile has the field, this server's cache does not.
		env.profileStore.records[SaveSlotService.profileKey(USER)].communityBoostAt = 1733200000
		expect.equal(guard(env), nil)
		local response = claim(env)
		expect.falsy(response.ok)
		expect.equal(response.errorCode, "AlreadyClaimed")
		expect.equal(rush(env), 0)
		expect.equal(storedGuard(env), 1733200000)
	end)

	t.test("cap", function()
		local env = setup(true)
		local state = env.companies._sessions[env.companyId].state
		state.purchases.boosts.CashX2 = CAP - 1000
		local full = claim(env)
		expect.equal(full.errorCode, "BoostFull")
		expect.equal(guard(env), nil)
		expect.equal(storedGuard(env), nil)
		expect.equal(rush(env), CAP - 1000)
		state.purchases.boosts.CashX2 = CAP - 1800
		local ok = claim(env)
		expect.truthy(ok.ok)
		expect.equal(rush(env), CAP)
	end)

	t.test("refusals", function()
		withGroup(0, function()
			local env = setup(true)
			expect.equal(claim(env).errorCode, "Unavailable")
			expect.equal(guard(env), nil)
			expect.equal(rush(env), 0)
		end)
		local outsider = setup(true)
		outsider.groupsOf = function(): any
			return {}
		end
		expect.equal(claim(outsider).errorCode, "NotInGroup")
		expect.equal(guard(outsider), nil)
		expect.equal(rush(outsider), 0)
		local failing = setup(true)
		failing.groupsOf = function(): any
			error("group service down")
		end
		expect.equal(claim(failing).errorCode, "GroupCheckFailed")
		expect.equal(guard(failing), nil)
		expect.equal(rush(failing), 0)
		local idle = setup(false)
		expect.equal(claim(idle).errorCode, "NoSave")
		expect.equal(guard(idle), nil)
	end)

	t.test("revert", function()
		local env = setup(true)
		local state = env.companies._sessions[env.companyId].state
		state.members[SaveProfile.userIdText(USER)] = nil
		local response = claim(env)
		expect.falsy(response.ok)
		expect.equal(response.errorCode, "Forbidden")
		expect.equal(guard(env), nil)
		expect.equal(storedGuard(env), nil)
		expect.equal(rush(env), 0)
	end)

	t.test("limits", function()
		local env = setup(true)
		local codes = {}
		for index = 1, 4 do
			codes[index] = claim(env).errorCode
		end
		expect.equal(codes[1], nil)
		expect.equal(codes[2], "AlreadyClaimed")
		expect.equal(codes[3], "AlreadyClaimed")
		expect.equal(codes[4], "RateLimited")
		local bad = env.boost:handle(USER, claimRequest({ x = 1 }))
		expect.equal(bad.errorCode, "UnexpectedField")
		expect.equal(rush(env), 1800)
	end)

	-- CM2-HOTFIX3: the test override alone decides membership; groupsOf is never asked.
	t.test("override gates membership (CM2-HOTFIX3)", function()
		local env = setup(true)
		env.groupsOf = function(): any
			error("groupsOf must not be used")
		end
		env.boost:setGroupForTest(GROUP, false)
		local outsider = claim(env)
		expect.falsy(outsider.ok)
		expect.equal(outsider.errorCode, "NotInGroup")
		expect.equal(guard(env), nil)
		expect.equal(storedGuard(env), nil)
		expect.equal(rush(env), 0)
		env.boost:setGroupForTest(GROUP, true)
		local member = claim(env)
		expect.truthy(member.ok)
		expect.equal(rush(env), 1800)
		expect.equal(guard(env), env.now)
		expect.equal(storedGuard(env), env.now)
		local again = claim(env)
		expect.falsy(again.ok)
		expect.equal(again.errorCode, "AlreadyClaimed")
		expect.equal(rush(env), 1800)
	end)

	-- CM2-HOTFIX3: a join made in this session counts at the next claim on the same service.
	t.test("join in session (CM2-HOTFIX3)", function()
		local env = setup(true)
		env.groupsOf = function(): any
			return {}
		end
		local outsider = claim(env)
		expect.falsy(outsider.ok)
		expect.equal(outsider.errorCode, "NotInGroup")
		expect.equal(guard(env), nil)
		expect.equal(rush(env), 0)
		env.now += GameConfig.CommunityBoost.ClaimLimit.window + 1
		env.groupsOf = function(): any
			return { { Id = GROUP } }
		end
		local member = claim(env)
		expect.truthy(member.ok)
		expect.equal(rush(env), 1800)
	end)
end
