--!strict
-- CM2-REBIRTH: Rebirth.Confirm through CompanyStateService:handle: the checks (all before any
-- change), the reset (RB2), what stays (RB3-RB5), replay and stale requests, the own rate limit,
-- the sale multiplier, the summary view and a save/reload of the reset record.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Appeal = require(Shared:WaitForChild("Appeal"))
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Progression = require(Shared:WaitForChild("Progression"))
	local Receiving = require(Shared:WaitForChild("Receiving"))
	local Staff = require(Shared:WaitForChild("Staff"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local Service = require(Services:WaitForChild("CompanyStateService"))
	local Simulation = require(Services:WaitForChild("CustomerSimulationService"))
	local expect = t.expect

	local COMPANY = "save:42_" .. string.rep("0r", 8)
	local OWNER = 42
	local MEMBER = 43
	local GIFT = "MarketGiftPile"
	local SNOWMAN = "AdventSnowman"
	local STARTER = GameConfig.Onboarding.StarterTrees

	local function deepCopy(value: any): any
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
		for key, value in pairs(a) do
			if not deepEqual(value, b[key]) then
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

	local function expectSame(actual: any, expected: any, label: string)
		if not deepEqual(actual, expected) then
			error(label .. " changed")
		end
	end

	-- The record without the request log (a refused request still records its ID).
	local function withoutRequests(state: any): any
		local copy = deepCopy(state)
		copy.recentRequests = nil
		return copy
	end

	-- Stores detached copies, so a reload reads only what was saved.
	local function fakePersistence()
		local records = {}
		return {
			records = records,
			load = function(_, companyId, ownerUserId)
				local stored = records[companyId]
				if stored == nil then
					return BusinessState.new(companyId, ownerUserId), nil
				end
				return BusinessState.migrate(deepCopy(stored), companyId, ownerUserId)
			end,
			save = function(_, companyId, state)
				records[companyId] = deepCopy(state)
				return true, nil
			end,
			release = function()
				return true, nil
			end,
		}
	end

	type Env = { service: any, state: any, persistence: any, now: number }

	local function setup(): Env
		local env: any = { now = 1000 }
		env.persistence = fakePersistence()
		env.service = Service.new(env.persistence, function()
			return env.now
		end, function()
			return 0.5
		end, function() end)
		env.state = env.service:loadCompany(COMPANY, OWNER)
		expect.truthy(env.state)
		return env
	end

	-- An HQ 4 save, ready for its first rebirth.
	local function eligible(): Env
		local env = setup()
		env.state.progression.hqLevel = 4
		return env
	end

	local sequence = 0
	local function send(env: Env, userId: number, action: string, payload, requestId: string?)
		sequence += 1
		return env.service:handle(COMPANY, userId, {
			version = 1,
			requestId = requestId or string.format("rebirth_%05d", sequence),
			action = action,
			payload = payload,
		})
	end

	-- One Rebirth.Confirm a minute after the last, clear of the 2 per 60 s limit.
	local function confirm(env: Env, rebirths: number, userId: number?, requestId: string?)
		env.now += 61
		return send(env, userId or OWNER, "Rebirth.Confirm", { rebirths = rebirths }, requestId)
	end

	local function decorEntry(id: string, itemId: string, x: number)
		return { id = id, itemId = itemId, x = x, z = -40, yaw = 0 }
	end

	t.test("requirement", function()
		local env = setup()
		env.state.progression.hqLevel = 3
		local before = withoutRequests(env.state)
		expect.equal(confirm(env, 0).errorCode, "NotEligible")
		expectSame(withoutRequests(env.state), before, "record after NotEligible")
		env.state.progression.hqLevel = 4
		env.state.rebirth.count = 10
		before = withoutRequests(env.state)
		expect.equal(confirm(env, 10).errorCode, "MaxRebirths")
		expectSame(withoutRequests(env.state), before, "record after MaxRebirths")
	end)

	t.test("owner only", function()
		local env = eligible()
		env.state.saveSize = "Duo"
		expect.truthy(BusinessState.addMember(env.state, MEMBER))
		local before = withoutRequests(env.state)
		expect.equal(confirm(env, 0, MEMBER).errorCode, "OwnerOnly")
		expect.equal(confirm(env, 0, 99).errorCode, "Forbidden")
		expectSame(withoutRequests(env.state), before, "record after OwnerOnly")
		expect.truthy(confirm(env, 0).ok)
	end)

	t.test("team online", function()
		local env = eligible()
		local presence = 2
		env.service:setRebirthPresenceHandler(function(companyId: string): number
			expect.equal(companyId, COMPANY)
			return presence
		end)
		local before = withoutRequests(env.state)
		expect.equal(confirm(env, 0).errorCode, "TeamOnline")
		expectSame(withoutRequests(env.state), before, "record after TeamOnline")
		presence = 1
		expect.truthy(confirm(env, 0).ok)
	end)

	t.test("reset set", function()
		local env = eligible()
		local state = env.state
		state.cash = 500000
		state.rebirth.paidCash = 1200
		state.progression = { lotExpansion = 5, parkingTier = 4, hqLevel = 4, electricNetter = 1 }
		state.layout.placements.tree1 = { speciesId = "DouglasFir", sizeId = "Medium" }
		state.reservations.tree1 = { customerId = "c1", expiresAt = 2000, salePrice = 50 }
		state.pendingOrders.order1 = { speciesId = "DouglasFir", sizeId = "Medium", quantity = 2, status = "Pending" }
		state.customerOrders["1"] = { orderNumber = 1, carriedBy = OWNER }
		expect.truthy(Receiving.add(state, 1, "BlueSpruce", "Large", 4))
		state.supplier.stock["DouglasFir:Medium"] = 0
		state.staff = { Cashier = 1, LotWorker = 1, LotManager = 1, Cashier2 = 1, Cashier3 = 1 } -- CM2-G9d-b stations
		state.fixtures.Stand = { x = -8, z = -12, yaw = 0 } -- CM2-32/33b: a moved HQ
		state.fixtures.Netting = { x = 14, z = -10, yaw = 90 } -- CM2-LAYOUTFREE-b: a moved machine
		for role in pairs(state.staffEnergy) do
			state.staffEnergy[role] = 5
		end
		state.appeal.lot = 60
		state.onboarding.starterGranted = true
		state.onboarding.firstDeliveryInstant = false

		local response = confirm(env, 0)
		expect.truthy(response.ok)
		expect.equal(response.data.rebirths, 1)
		expect.equal(response.data.multiplier, 1.5)
		expect.equal(response.data.cash, 1284)
		expect.equal(response.data.keptPaidCash, 1200)
		expect.equal(response.data.decorReturned, 0)
		expect.equal(state.cash, GameConfig.StartingCash + 1200)
		expectSame(state.progression, Progression.new(), "progression")
		expectSame(state.layout, { placements = {} }, "layout")
		expectSame(state.reservations, {}, "reservations")
		expectSame(state.pendingOrders, {}, "pendingOrders")
		expectSame(state.customerOrders, {}, "customerOrders")
		expectSame(state.supplier, BusinessState.newSupplier(), "supplier")
		expectSame(state.staff, { Cashier = 0, LotWorker = 0, LotManager = 0 }, "staff")
		expectSame(state.staffEnergy, Staff.newEnergy(), "staffEnergy")
		expectSame(state.breakArea, BusinessState.new(COMPANY, OWNER).breakArea, "breakArea")
		expectSame(state.fixtures, BusinessState.new(COMPANY, OWNER).fixtures, "fixtures")
		expectSame(state.appeal, Appeal.new(), "appeal")
		expectSame(state.decorPlacements, {}, "decorPlacements")
		-- The starter trees wait in a bay; the first order arrives at once.
		expect.equal(Receiving.storedTotal(state), STARTER.count)
		expect.equal(Receiving.count(state, STARTER.speciesId, STARTER.sizeId), STARTER.count)
		expect.equal(state.onboarding.starterGranted, true)
		expect.equal(state.onboarding.firstDeliveryInstant, true)
		expect.equal(state.history[#state.history].kind, "Rebirth")
		expect.equal(state.history[#state.history].amount, 0)
		expect.truthy(BusinessState.validate(state))

		-- Less cash on hand than was paid: only the cash on hand stays.
		local poorer = eligible()
		poorer.state.cash = 300
		poorer.state.rebirth.paidCash = 1200
		local kept = confirm(poorer, 0)
		expect.truthy(kept.ok)
		expect.equal(kept.data.keptPaidCash, 300)
		expect.equal(poorer.state.cash, 384)
	end)

	t.test("kept set", function()
		local env = eligible()
		local state = env.state
		state.reputation = 3000
		state.sales = 40
		state.customerVisits = 55
		state.abandonedCustomers = 3
		state.walkedOutCustomers = 2
		state.revenue = 90000
		state.spent = 70000
		state.loadedOrders = 30
		state.missedPickups = 1
		state.drivePastCustomers = 4
		state.nextOrderNumber = 41
		state.mediumPrices.DouglasFir = 140
		state.autoPricing = true
		state.purchases.receipts = { "receipt-a", "receipt-b" }
		state.purchases.owned = { CashPinecone = 2, PassCashX2 = 1, VipGuest = 2 }
		state.purchases.boosts.CashX2 = 3600
		state.purchases.vipGuests = 2
		state.eventPurchases = {}
		state.cocoaMachine = true
		state.decorInventory = { [GIFT] = 2 }
		state.decorPlacements = {
			decorEntry("decor:gift", GIFT, -20),
			decorEntry("decor:snowman", SNOWMAN, -10),
			decorEntry("decor:cocoa", GameConfig.CocoaMachine.Id, 0),
		}
		state.onboarding.goalStep = 2
		state.onboarding.netHintDone = true
		state.tutorial.step = "Done"
		BusinessState.record(state, "Sale", 120)
		local kept = {
			"reputation",
			"sales",
			"customerVisits",
			"abandonedCustomers",
			"walkedOutCustomers",
			"revenue",
			"spent",
			"loadedOrders",
			"missedPickups",
			"drivePastCustomers",
			"nextOrderNumber",
			"salesStats",
			"reviews",
			"likes",
			"quests",
			"tutorial",
			"dayCycle",
			"eventPurchases",
			"mediumPrices",
			"autoPricing",
			"cocoaMachine",
			"purchases",
			"companyId",
			"ownerUserId",
			"saveName",
			"saveSize",
			"mode",
			"members",
			"inviteCode",
		}
		local before = deepCopy(state)
		local response = confirm(env, 0)
		expect.truthy(response.ok)
		for _, field in ipairs(kept) do
			expectSame(state[field], before[field], field)
		end
		expect.equal(state.purchases.boosts.CashX2, 3600)
		expect.equal(state.purchases.vipGuests, 2)
		expect.equal(state.purchases.owned.CashPinecone, 2)
		expect.equal(state.purchases.receipts[2], "receipt-b")
		-- History and the request log keep every entry; each gains one.
		expect.equal(#state.history, #before.history + 1)
		for index, entry in ipairs(before.history) do
			expectSame(state.history[index], entry, "history entry " .. index)
		end
		expect.equal(#state.recentRequests, #before.recentRequests + 1)
		for index, entry in ipairs(before.recentRequests) do
			expectSame(state.recentRequests[index], entry, "request " .. index)
		end
		expect.equal(state.onboarding.goalStep, 2)
		expect.equal(state.onboarding.netHintDone, true)
		-- RB5: each placed decor back in the crate; the cocoa machine unplaced and still owned.
		expect.equal(response.data.decorReturned, 2)
		expect.equal(state.decorInventory[GIFT], 3)
		expect.equal(state.decorInventory[SNOWMAN], 1)
		expect.equal(state.decorInventory[GameConfig.CocoaMachine.Id], nil)
		expect.equal(#state.decorPlacements, 0)
		expect.equal(state.cocoaMachine, true)
		expectSame(state.rebirth, { count = 1, paidCash = 0 }, "rebirth")
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("idempotent", function()
		local env = eligible()
		local revision = env.state.revision
		local first = confirm(env, 0, OWNER, "rebirth_same_0001")
		expect.truthy(first.ok)
		expect.equal(env.state.revision, revision + 1)
		local cash = env.state.cash
		local replay = confirm(env, 0, OWNER, "rebirth_same_0001")
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(replay.previousResult, "Success")
		local stale = confirm(env, 0)
		expect.falsy(stale.ok)
		expect.equal(stale.errorCode, "StaleRebirth")
		expect.equal(env.state.rebirth.count, 1)
		expect.equal(env.state.revision, revision + 1)
		expect.equal(env.state.cash, cash)
	end)

	t.test("decor full", function()
		local env = eligible()
		env.state.decorInventory = { [GIFT] = GameConfig.Advent.DecorMaxCount }
		env.state.decorPlacements = { decorEntry("decor:gift", GIFT, -20) }
		local before = withoutRequests(env.state)
		expect.equal(confirm(env, 0).errorCode, "DecorFull")
		expectSame(withoutRequests(env.state), before, "record after DecorFull")
	end)

	t.test("rate limit", function()
		local env = setup()
		local function quick()
			return send(env, OWNER, "Rebirth.Confirm", { rebirths = 0 })
		end
		expect.equal(quick().errorCode, "NotEligible")
		expect.equal(quick().errorCode, "NotEligible")
		expect.equal(quick().errorCode, "RateLimited")
		env.now += 61
		expect.equal(quick().errorCode, "NotEligible")
	end)

	t.test("sale pays the multiplier", function()
		local env = eligible()
		expect.truthy(confirm(env, 0).ok)
		local state = env.state
		local multiplier = env.service:cashMultiplierOf(COMPANY, state)
		expect.equal(multiplier, 1.5)
		state.layout.placements.douglas = { speciesId = "DouglasFir", sizeId = "Medium" }
		local started, visit = Simulation.beginVisit(state, 1, 100, 0)
		expect.truthy(started)
		local cash = state.cash
		local sold, sale = Simulation.completeVisit(state, visit, 101, nil, nil, nil, multiplier)
		expect.truthy(sold)
		expect.equal(sale.bonus, math.floor(sale.salePrice * 0.5))
		expect.equal(state.cash - cash, sale.salePrice + math.floor(sale.salePrice * 0.5))
	end)

	t.test("summary view", function()
		local env = eligible()
		env.state.saveSize = "Duo"
		expect.truthy(BusinessState.addMember(env.state, MEMBER))
		local owner = send(env, OWNER, "Company.GetSummary", {}).data.rebirth
		expect.equal(owner.eligible, true)
		expect.equal(owner.reason, nil)
		expect.equal(owner.count, 0)
		expect.equal(owner.nextMultiplier, 1.5)
		local member = send(env, MEMBER, "Company.GetSummary", {}).data.rebirth
		expect.equal(member.eligible, false)
		expect.equal(member.reason, "OwnerOnly")
		local snapshot: any = env.service:snapshotForTest(COMPANY)
		expectSame(snapshot.rebirth, { count = 0, paidCash = 0 }, "snapshot rebirth")
	end)

	t.test("refusals change nothing", function()
		local cases = {
			{
				code = "OwnerOnly",
				prepare = function(env: Env)
					env.state.saveSize = "Duo"
					BusinessState.addMember(env.state, MEMBER)
				end,
				userId = MEMBER,
			},
			{ code = "StaleRebirth", rebirths = 1 },
			{
				code = "MaxRebirths",
				prepare = function(env: Env)
					env.state.rebirth.count = 10
				end,
				rebirths = 10,
			},
			{
				code = "NotEligible",
				prepare = function(env: Env)
					env.state.progression.hqLevel = 3
				end,
			},
			{
				code = "TeamOnline",
				prepare = function(env: Env)
					env.service:setRebirthPresenceHandler(function()
						return 2
					end)
				end,
			},
			{
				code = "DecorFull",
				prepare = function(env: Env)
					env.state.decorInventory = { [GIFT] = GameConfig.Advent.DecorMaxCount }
					env.state.decorPlacements = { decorEntry("decor:gift", GIFT, -20) }
				end,
			},
		}
		for _, case in ipairs(cases) do
			local env = eligible()
			env.state.cash = 9000
			env.state.rebirth.paidCash = 1200
			env.state.purchases.owned.CashPinecone = 1
			if case.prepare then
				case.prepare(env)
			end
			local revision = env.state.revision
			local before = withoutRequests(env.state)
			local response = confirm(env, case.rebirths or 0, case.userId)
			expect.equal(response.errorCode, case.code)
			expectSame(withoutRequests(env.state), before, "record after " .. case.code)
			expect.equal(env.state.revision, revision)
		end
	end)

	t.test("a rebirth without reload saves", function()
		local env = eligible()
		env.state.cash = 5000
		env.state.rebirth.paidCash = 1200
		local response = confirm(env, 0)
		expect.truthy(response.ok)
		expect.truthy(env.service:flushDirty(true))
		expect.truthy(env.service:unloadCompany(COMPANY))
		local reloaded = env.service:loadCompany(COMPANY, OWNER)
		expect.truthy(reloaded)
		expect.equal(reloaded.rebirth.count, 1)
		expect.equal(reloaded.rebirth.paidCash, 0)
		expect.equal(reloaded.cash, response.data.cash)
		expect.equal(reloaded.progression.hqLevel, 1)
		expect.equal(Receiving.storedTotal(reloaded), STARTER.count)
	end)

	-- CM2-SEASON2-c (RB5): a placed Winter decor goes back to the crate like any decor.
	t.test("winter decor returns to the crate", function()
		local env = eligible()
		env.state.decorPlacements = { decorEntry("decor:castle", "WinterSnowCastle", -20) }
		local response = confirm(env, 0)
		expect.truthy(response.ok)
		expect.equal(env.state.decorInventory.WinterSnowCastle, 1)
		expect.equal(#env.state.decorPlacements, 0)
	end)

	-- Amendment 2 A7/A9: the reset parts of unknownHeld go, the paid parts and unnamed keys stay;
	-- unknown keys of the rebirth record stay.
	t.test("a rebirth filters held data", function()
		local env = eligible()
		env.state.rebirth = { count = 0, paidCash = 0, future = "x" }
		env.state.unknownHeld = {
			decor = { FutureDecor = 2 },
			placedDecor = { { id = "decor:f_000001", itemId = "FutureDecor", x = 0, z = 0, yaw = 0 } },
			trees = {
				["placement:f"] = {
					speciesId = "FutureFir",
					sizeId = "Medium",
					transform = { x = 0, y = 0, z = 0, rotation = 0 },
				},
			},
			stock = { { bay = 1, speciesId = "FutureFir", sizeId = "Medium", quantity = 3 } },
			progression = { hqLevel = 9 },
			boosts = { FutureBoost = 60 },
		}
		local expected = { decor = { FutureDecor = 3 }, boosts = { FutureBoost = 60 } }
		local response = confirm(env, 0)
		expect.truthy(response.ok)
		expectSame(env.state.unknownHeld, expected, "held after rebirth")
		expect.equal(env.state.rebirth.count, 1)
		expect.equal(env.state.rebirth.paidCash, 0)
		expect.equal(env.state.rebirth.future, "x")
		expect.truthy(BusinessState.validate(env.state))
		expect.truthy(env.service:flushDirty(true))
		expect.truthy(env.service:unloadCompany(COMPANY))
		local reloaded = env.service:loadCompany(COMPANY, OWNER)
		expect.truthy(reloaded)
		expectSame(reloaded.unknownHeld, expected, "held after reload")
		expect.equal(reloaded.rebirth.count, 1)
		expect.equal(reloaded.rebirth.paidCash, 0)
		expect.equal(reloaded.rebirth.future, "x")
	end)
end
