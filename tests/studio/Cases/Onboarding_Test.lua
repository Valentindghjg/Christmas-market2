--!strict
-- CM2-ONB3: the hands-on first session. Starter trees granted once per fresh save record,
-- schema 25 migration, the instant first delivery and the waiting first customer.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Receiving = require(Shared:WaitForChild("Receiving"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local CustomerNpcService = require(Services:WaitForChild("CustomerNpcService"))
	local PersistenceService = require(Services:WaitForChild("PersistenceService"))
	local expect = t.expect

	local COMPANY = "save:42_" .. string.rep("0c", 8)
	local OTHER = "save:42_" .. string.rep("0d", 8)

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

	-- Deep-copies on read and write like a real DataStore.
	local function copyingStore()
		local store: any = { records = {} }
		function store.UpdateAsync(_, key: string, transform)
			local nextValue = transform(deepCopy(store.records[key]))
			if nextValue ~= nil then
				store.records[key] = deepCopy(nextValue)
			end
			return deepCopy(store.records[key])
		end
		return store
	end

	local function noWait() end

	local function granted()
		local state = BusinessState.new(COMPANY, 42)
		expect.truthy(BusinessState.grantStarter(state))
		return state
	end

	local function schema24(step: string)
		local record = BusinessState.new(COMPANY, 42)
		record.schemaVersion = 24
		record.onboarding = nil
		record.tutorial = { step = step, skipped = false }
		return record
	end

	local function cart(state, requestId: string, timestamp: number)
		return BusinessState.placeCart(
			state,
			requestId,
			{ { speciesId = "FrasierFir", sizeId = "Small", quantity = 1 } },
			timestamp
		)
	end

	t.test("grantStarter fills one bay once", function()
		local state = BusinessState.new(COMPANY, 42)
		local cash, spent = state.cash, state.spent
		local ok, code = BusinessState.grantStarter(state)
		expect.truthy(ok)
		expect.equal(code, nil)
		expect.equal(state.bays[1].speciesId, "DouglasFir")
		expect.equal(state.bays[1].counts.Medium, 3)
		expect.equal(Receiving.storedTotal(state), 3)
		expect.equal(state.onboarding.starterGranted, true)
		expect.equal(state.onboarding.firstDeliveryInstant, true)
		local again, againCode = BusinessState.grantStarter(state)
		expect.falsy(again)
		expect.equal(againCode, "AlreadyGranted")
		expect.equal(state.bays[1].counts.Medium, 3)
		expect.equal(Receiving.storedTotal(state), 3)
		expect.equal(state.cash, cash)
		expect.equal(state.spent, spent)
		expect.equal(#state.history, 0)
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("grantStarter refuses a full lot", function()
		local busy = BusinessState.new(COMPANY, 42)
		for index = 1, Receiving.BayCount do
			expect.truthy(Receiving.add(busy, index, "NobleFir", "Small", 1))
		end
		local before = deepCopy(busy.bays)
		local ok, code = BusinessState.grantStarter(busy)
		expect.falsy(ok)
		expect.equal(code, "NoFreeBay")
		expect.equal(busy.onboarding.starterGranted, false)
		expect.equal(busy.onboarding.firstDeliveryInstant, false)
		for index = 1, Receiving.BayCount do
			expect.equal(busy.bays[index].counts.Small, before[index].counts.Small)
		end
		local full = BusinessState.new(COMPANY, 42)
		local room = BusinessState.storageCapacity(full) - GameConfig.Onboarding.StarterTrees.count + 1
		expect.truthy(Receiving.add(full, 1, "NobleFir", "Small", room))
		local fullOk, fullCode = BusinessState.grantStarter(full)
		expect.falsy(fullOk)
		expect.equal(fullCode, "StorageFull")
		expect.equal(Receiving.storedTotal(full), room)
		expect.equal(full.onboarding.starterGranted, false)
		expect.equal(full.onboarding.firstDeliveryInstant, false)
	end)

	t.test("a fresh persisted record gets the trees, a reload does not", function()
		local store = copyingStore()
		local persistence = PersistenceService.new(store, "job-a", function()
			return 100
		end, noWait)
		local first = persistence:load(COMPANY, 42, "Lot")
		expect.truthy(first)
		expect.equal(Receiving.storedTotal(first), 3)
		expect.equal(first.onboarding.starterGranted, true)
		expect.truthy(persistence:release(COMPANY))
		local second = persistence:load(COMPANY, 42, "Lot")
		expect.truthy(second)
		expect.equal(Receiving.storedTotal(second), 3)
		expect.equal(second.onboarding.starterGranted, true)
		local missing, reason = persistence:load(OTHER, 42, "Lot", { requireExisting = true })
		expect.equal(missing, nil)
		expect.equal(reason, "SaveNotFound")
		expect.equal(store.records[PersistenceService.keyFor(OTHER)], nil)
	end)

	t.test("migrates 24 to 25", function()
		local done = BusinessState.migrate(schema24("Done"), COMPANY, 42)
		expect.truthy(done)
		expect.equal(done.schemaVersion, 33)
		expect.equal(done.onboarding.starterGranted, true)
		expect.equal(done.onboarding.firstDeliveryInstant, false)
		expect.equal(Receiving.storedTotal(done), 0)
		expect.truthy(BusinessState.validate(done))

		local order = BusinessState.migrate(schema24("Order"), COMPANY, 42)
		expect.truthy(order)
		expect.equal(order.tutorial.step, "Stock")
		expect.equal(Receiving.storedTotal(order), 3)
		expect.equal(order.onboarding.starterGranted, true)
		expect.equal(order.onboarding.firstDeliveryInstant, true)
		expect.truthy(BusinessState.validate(order))

		local busyRecord = schema24("Order")
		for index = 1, Receiving.BayCount do
			expect.truthy(Receiving.add(busyRecord, index, "NobleFir", "Small", 1))
		end
		local busy = BusinessState.migrate(busyRecord, COMPANY, 42)
		expect.truthy(busy)
		expect.equal(busy.tutorial.step, "Order")
		expect.equal(Receiving.storedTotal(busy), Receiving.BayCount)
		expect.equal(busy.onboarding.starterGranted, true)
		expect.equal(busy.onboarding.firstDeliveryInstant, false)
		expect.truthy(BusinessState.validate(busy))

		for _, step in ipairs({ "Stock", "Checkout" }) do
			local kept = BusinessState.migrate(schema24(step), COMPANY, 42)
			expect.truthy(kept)
			expect.equal(kept.tutorial.step, step)
			expect.equal(Receiving.storedTotal(kept), 0)
			expect.equal(kept.onboarding.starterGranted, true)
			expect.equal(kept.onboarding.firstDeliveryInstant, false)
			expect.truthy(BusinessState.validate(kept))
		end
	end)

	-- CM2-TUTDROP: a TUT5-era new save on its first step Order starts at Stock.
	local function tut5Order()
		local state = granted()
		state.tutorial = { step = "Order", skipped = false }
		return state
	end

	t.test("TUT5-era Order save starts at Stock (CM2-TUTDROP)", function()
		local state = tut5Order()
		expect.equal(state.sales, 0)
		expect.equal(state.onboarding.firstDeliveryInstant, true)
		expect.equal(Receiving.storedTotal(state), 3)
		expect.equal(BusinessState.normalizeTutorialOrder(state), true)
		expect.equal(state.tutorial.step, "Stock")
		expect.equal(state.tutorial.skipped, false)
		expect.equal(BusinessState.normalizeTutorialOrder(state), false)
		expect.equal(state.tutorial.step, "Stock")
		expect.truthy(BusinessState.validate(state))
		-- The load path runs it too.
		local loaded = BusinessState.migrate(tut5Order(), COMPANY, 42)
		expect.truthy(loaded)
		expect.equal(loaded.tutorial.step, "Stock")
		expect.equal(Receiving.storedTotal(loaded), 3)
		expect.truthy(BusinessState.validate(loaded))
	end)

	t.test("final Order is kept (CM2-TUTDROP)", function()
		local sold = tut5Order()
		sold.sales = 1
		sold.customerVisits = 1
		expect.equal(BusinessState.normalizeTutorialOrder(sold), false)
		expect.equal(sold.tutorial.step, "Order")
		local ordered = tut5Order()
		ordered.onboarding.firstDeliveryInstant = false
		expect.equal(BusinessState.normalizeTutorialOrder(ordered), false)
		expect.equal(ordered.tutorial.step, "Order")
		local empty = BusinessState.new(COMPANY, 42)
		empty.onboarding.firstDeliveryInstant = true
		empty.tutorial = { step = "Order", skipped = false }
		expect.equal(Receiving.storedTotal(empty), 0)
		expect.equal(BusinessState.normalizeTutorialOrder(empty), false)
		expect.equal(empty.tutorial.step, "Order")
		local skipped = tut5Order()
		skipped.tutorial = { step = "Done", skipped = true }
		expect.equal(BusinessState.normalizeTutorialOrder(skipped), false)
		expect.equal(skipped.tutorial.step, "Done")
		expect.equal(skipped.tutorial.skipped, true)
		local done = tut5Order()
		done.tutorial = { step = "Done", skipped = false }
		expect.equal(BusinessState.normalizeTutorialOrder(done), false)
		expect.equal(done.tutorial.step, "Done")
	end)

	t.test("the first delivery is instant, later ones 30 s", function()
		local state = granted()
		expect.equal(BusinessState.deliverySecondsFor(state, false), 0)
		expect.equal(BusinessState.deliverySecondsFor(state, true), 0)
		local ok, result = cart(state, "onb3_first_0001", 100)
		expect.truthy(ok)
		expect.equal(result.dueIn, 0)
		expect.equal(state.pendingOrders["order:onb3_first_0001"].dueAt, 100)
		expect.equal(state.onboarding.firstDeliveryInstant, false)
		expect.equal(BusinessState.deliverySecondsFor(state, false), GameConfig.DeliverySeconds)
		expect.truthy(cart(state, "onb3_second_0001", 200))
		expect.equal(state.pendingOrders["order:onb3_second_0001"].dueAt, 230)

		local poor = granted()
		poor.cash = 0
		local refused, code = cart(poor, "onb3_poor_0001", 100)
		expect.falsy(refused)
		expect.equal(code, "InsufficientFunds")
		expect.equal(poor.onboarding.firstDeliveryInstant, true)
	end)

	t.test("old saves wait 30 s", function()
		local migrated = BusinessState.migrate(schema24("Done"), COMPANY, 42)
		expect.truthy(migrated)
		expect.equal(BusinessState.deliverySecondsFor(migrated, false), GameConfig.DeliverySeconds)
		expect.truthy(cart(migrated, "onb3_old_0001", 100))
		expect.equal(migrated.pendingOrders["order:onb3_old_0001"].dueAt, 130)
	end)

	t.test("holdsFirstCustomer", function()
		local state = granted()
		expect.equal(BusinessState.holdsFirstCustomer(state), true)
		state.layout.placements["douglas_1"] = {
			speciesId = "DouglasFir",
			sizeId = "Medium",
			transform = { x = -28, y = 0, z = -20, rotation = 0 },
		}
		expect.equal(BusinessState.holdsFirstCustomer(state), false)
		local sold = granted()
		sold.sales = 1
		expect.equal(BusinessState.holdsFirstCustomer(sold), false)
		local empty = BusinessState.new(COMPANY, 42)
		expect.equal(BusinessState.holdsFirstCustomer(empty), false)
	end)

	-- The CustomerNpcService harness of CustomerNpcService_Test, reduced: an instant-walk world.
	local function fakeWorld()
		local world = { positions = {} }
		local function copy(p)
			return { x = p.x, z = p.z }
		end
		function world:spawnCar()
			return true
		end
		function world:adoptCar() end
		function world:dismissCar() end
		function world:destroyCar() end
		function world:spawnAvatar(_, visitId, _, door)
			self.positions[visitId] = copy(door)
			return true
		end
		function world:moveTo(visitId, p)
			if self.positions[visitId] then
				self.positions[visitId] = copy(p)
			end
		end
		function world:snapTo(visitId, p)
			if self.positions[visitId] then
				self.positions[visitId] = copy(p)
			end
		end
		function world:position(visitId)
			local p = self.positions[visitId]
			return if p then copy(p) else nil
		end
		function world:holdTree() end
		function world:dropTree() end
		function world:say() end
		function world:despawn(visitId)
			self.positions[visitId] = nil
		end
		function world:showCheckout() end
		function world:face() end
		return world
	end

	local function fakePersistence()
		local records = {}
		return {
			load = function(_, companyId, ownerUserId)
				records[companyId] = records[companyId] or BusinessState.new(companyId, ownerUserId)
				return records[companyId], nil
			end,
			save = function(_, companyId, state)
				records[companyId] = state
				return true, nil
			end,
			release = function()
				return true, nil
			end,
		}
	end

	-- h.hold toggles the company service's npcHoldsForStock.
	local function harness(options)
		local h: any = { ticks = 0, clock = 1000, hold = true }
		h.world = fakeWorld()
		h.service = CompanyStateService.new(fakePersistence(), function()
			return h.clock
		end, function()
			return 0
		end)
		h.service.npcHoldsForStock = function(_, _companyId)
			return h.hold
		end
		h.plots = {}
		h.npc = CustomerNpcService.new({
			companies = h.service,
			plotOf = function(companyId)
				return h.plots[companyId]
			end,
			world = h.world,
			now = function()
				return h.ticks / 5
			end,
			staff = {
				cashierReady = function(_, companyId)
					local view = h.service:getStaffView(companyId)
					return view ~= nil and view.hired.Cashier == true
				end,
			},
			arrivalRate = function()
				return 1
			end,
		}, options)
		h.service:setCustomerOrdersChangedHandler(function(companyId, summary)
			h.npc:onOrdersChanged(companyId, summary)
		end)
		local state = h.service:loadCompany(COMPANY, 42)
		state.progression.parkingTier = 4
		state.staff.Cashier = 1
		state.layout.placements["douglas_1"] = {
			speciesId = "DouglasFir",
			sizeId = "Medium",
			transform = { x = -28, y = 0, z = -20, rotation = 0 },
		}
		h.plots[COMPANY] = "Plot_01"
		h.state = state
		return h
	end

	local function run(h, seconds: number)
		for _ = 1, math.floor(seconds * 5 + 0.5) do
			h.ticks += 1
			h.npc:tick()
		end
	end

	local function visitOf(h, visitId: string)
		for _, visit in ipairs(h.npc:snapshot().visits) do
			if visit.visitId == visitId then
				return visit
			end
		end
		return nil
	end

	local function runUntil(h, visitId: string, wanted: string, maxSeconds: number)
		for _ = 1, math.floor(maxSeconds * 5) do
			local visit = visitOf(h, visitId)
			if visit and visit.state == wanted then
				break
			end
			h.ticks += 1
			h.npc:tick()
		end
		local visit = visitOf(h, visitId)
		expect.equal(if visit then visit.state else nil, wanted)
		return visit
	end

	t.test("the first customer waits, then buys", function()
		-- 200 s of waiting plus the visit exceed this cap; only the wait must not count.
		local h = harness({ maxVisitSeconds = 205 })
		expect.equal(h.npc:arrivalPass(false), 1)
		local visitId = h.npc:snapshot().visits[1].visitId
		local waiting = runUntil(h, visitId, "WaitingForStock", 30)
		expect.equal(waiting.waited, true)
		expect.truthy(table.find(waiting.history, "WalkingIn") ~= nil)
		for _ = 1, 20 do
			run(h, 10)
			expect.equal(h.npc:arrivalPass(false), 0)
			expect.equal(h.npc:countOnPlot("Plot_01"), 1)
			expect.equal(visitOf(h, visitId).state, "WaitingForStock")
		end
		h.hold = false
		run(h, 0.2)
		expect.equal(visitOf(h, visitId).state, "Browsing")
		expect.truthy(h.npc._visits[visitId].waitedSeconds > 0)
		runUntil(h, visitId, "WaitingAtCar", 200)
		expect.equal(h.state.sales, 1)
		expect.equal(table.find(visitOf(h, visitId).history, "Departing"), nil)
	end)

	t.test("the wait times out", function()
		local h = harness()
		expect.equal(h.npc:arrivalPass(false), 1)
		local visitId = h.npc:snapshot().visits[1].visitId
		runUntil(h, visitId, "WaitingForStock", 30)
		run(h, GameConfig.Onboarding.FirstCustomerWaitSeconds - 1)
		expect.equal(visitOf(h, visitId).state, "WaitingForStock")
		run(h, 2)
		local visit = visitOf(h, visitId)
		expect.truthy(visit.state ~= "WaitingForStock")
		local waitedAt = table.find(visit.history, "WaitingForStock") :: number
		expect.truthy(table.find(visit.history, "Browsing", waitedAt) ~= nil)
		expect.equal(h.npc:countOnPlot("Plot_01"), 1)
		runUntil(h, visitId, "WaitingAtCar", 200)
		expect.equal(h.state.sales, 1)
	end)
end
