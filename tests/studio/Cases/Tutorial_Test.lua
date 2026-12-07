--!strict
-- CM2-49: the guided tutorial's server-owned progress (shared/Tutorial.lua, schema 18), its
-- advancement through the services and the validated Tutorial.Skip action.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local Tutorial = require(Shared:WaitForChild("Tutorial"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local CustomerOrderService = require(Services:WaitForChild("CustomerOrderService"))
	local PersistenceService = require(Services:WaitForChild("PersistenceService"))
	local PlacementService = require(Services:WaitForChild("PlacementService"))
	local expect = t.expect

	local COMPANY = "personal:42"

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

	local requestNumber = 0
	local function request(action: string, payload: any?, requestId: string?)
		requestNumber += 1
		return {
			version = 1,
			requestId = requestId or string.format("tutorial_req_%06d", requestNumber),
			action = action,
			payload = payload or {},
		}
	end

	local function withStep(step: string)
		local state = BusinessState.new(COMPANY, 42)
		state.tutorial = { step = step, skipped = false }
		return state
	end

	t.test("a new save is done unless the tutorial is offered", function()
		local fresh = BusinessState.new()
		expect.equal(fresh.tutorial.step, "Done")
		expect.equal(fresh.tutorial.skipped, false)
		expect.equal(Tutorial.attribute(fresh), "Done")
		local offered = Tutorial.new(true)
		expect.equal(offered.step, "Stock") -- CM2-TUTDROP: the starter trees come first
		expect.equal(offered.skipped, false)
		expect.equal(Tutorial.attribute({ tutorial = offered }), "Stock")
	end)

	t.test("advances step by step and catches up", function()
		-- CM2-TUTDROP: Stock -> Checkout -> Net -> Load -> Order -> Done.
		local state = withStep("Stock")
		local expected = { "Checkout", "Net", "Load", "Order", "Done" }
		for index, event in ipairs({ "Stocked", "Sold", "Netted", "Loaded", "Ordered" }) do
			expect.truthy(Tutorial.advance(state, event))
			expect.equal(state.tutorial.step, expected[index])
		end
		expect.equal(state.tutorial.skipped, false)
		-- Catch-up: placing on Stock moves to Checkout; a sale on Stock moves to Net.
		local stocked = withStep("Stock")
		expect.truthy(Tutorial.advance(stocked, "Stocked"))
		expect.equal(stocked.tutorial.step, "Checkout")
		local sold = withStep("Stock")
		expect.truthy(Tutorial.advance(sold, "Sold"))
		expect.equal(sold.tutorial.step, "Net")
		expect.falsy(Tutorial.advance(sold, "Stocked"))
		expect.equal(sold.tutorial.step, "Net")
		local unknown = withStep("Stock")
		expect.falsy(Tutorial.advance(unknown, "Shopped"))
		expect.equal(unknown.tutorial.step, "Stock")
		local done = withStep("Done")
		for _, event in { "Ordered", "Stocked", "Sold", "Netted", "Loaded" } do
			expect.falsy(Tutorial.advance(done, event))
			expect.equal(done.tutorial.step, "Done")
		end
	end)

	t.test("events below their minimum step change nothing, an early order never advances (CM2-TUTDROP)", function()
		for _, step in ipairs({ "Stock", "Checkout", "Net", "Load" }) do
			local early = withStep(step)
			expect.falsy(Tutorial.advance(early, "Ordered"))
			expect.equal(early.tutorial.step, step)
		end
		local order = withStep("Order")
		expect.truthy(Tutorial.advance(order, "Ordered"))
		expect.equal(order.tutorial.step, "Done")
		expect.equal(order.tutorial.skipped, false)
		local checkout = withStep("Checkout")
		expect.falsy(Tutorial.advance(checkout, "Netted"))
		expect.equal(checkout.tutorial.step, "Checkout")
		expect.falsy(Tutorial.advance(checkout, "Loaded"))
		expect.equal(checkout.tutorial.step, "Checkout")
		local net = withStep("Net")
		expect.truthy(Tutorial.advance(net, "Loaded"))
		expect.equal(net.tutorial.step, "Order")
	end)

	t.test("legacy steps load unchanged and resume (CM2-TUT5)", function()
		for _, step in ipairs({ "Stock", "Checkout", "Order", "Done" }) do
			local record = withStep(step)
			expect.equal(record.schemaVersion, BusinessState.SCHEMA_VERSION)
			local first = BusinessState.migrate(deepCopy(record), COMPANY, 42)
			expect.truthy(first)
			expect.equal(first.tutorial.step, step)
			expect.equal(first.tutorial.skipped, false)
			local second = BusinessState.migrate(deepCopy(first), COMPANY, 42)
			expect.truthy(second)
			expect.equal(second.tutorial.step, step)
			expect.equal(second.tutorial.skipped, false)
		end
		local resumed = BusinessState.migrate(withStep("Checkout"), COMPANY, 42)
		expect.truthy(Tutorial.advance(resumed, "Sold"))
		expect.equal(resumed.tutorial.step, "Net")
	end)

	t.test("reconcile sends Net and Load without an order back to Checkout (CM2-TUT5)", function()
		for _, step in ipairs({ "Net", "Load" }) do
			local state = withStep(step)
			expect.truthy(Tutorial.reconcile(state))
			expect.equal(state.tutorial.step, "Checkout")
			expect.falsy(Tutorial.reconcile(state))
			expect.equal(state.tutorial.step, "Checkout")
			local withOrder = withStep(step)
			expect.truthy(
				CustomerOrderService.createFromSale(
					withOrder,
					{ placementId = "placement:tut5", speciesId = "DouglasFir", sizeId = "Medium", salePrice = 50 },
					100
				)
			)
			expect.falsy(Tutorial.reconcile(withOrder))
			expect.equal(withOrder.tutorial.step, step)
			local migrated = BusinessState.migrate(withStep(step), COMPANY, 42)
			expect.truthy(migrated)
			expect.equal(migrated.tutorial.step, "Checkout")
		end
		for _, step in ipairs({ "Order", "Stock", "Checkout", "Done" }) do
			expect.falsy(Tutorial.reconcile(withStep(step)))
		end
		expect.falsy(Tutorial.reconcile({ tutorial = { step = "Net", skipped = true } }))
		expect.falsy(Tutorial.reconcile(nil))
	end)

	t.test("services drive Net and Load (CM2-TUT5)", function()
		local sale = { placementId = "placement:tut5", speciesId = "DouglasFir", sizeId = "Medium", salePrice = 50 }
		local state = withStep("Net")
		local created, order = CustomerOrderService.createFromSale(state, sale, 100)
		expect.truthy(created)
		expect.truthy(CustomerOrderService.carry(state, 42, order.orderNumber))
		expect.truthy(CustomerOrderService.net(state, 42, order.orderNumber, "manual"))
		expect.equal(state.tutorial.step, "Load")
		expect.truthy(CustomerOrderService.net(state, 42, order.orderNumber, "manual"))
		expect.equal(state.tutorial.step, "Load")
		expect.truthy(CustomerOrderService.load(state, 42, order.orderNumber, order.orderNumber, 110))
		expect.equal(state.tutorial.step, "Order") -- CM2-TUTDROP: the order comes last
		local expiring = withStep("Net")
		local made, only = CustomerOrderService.createFromSale(expiring, sale, 100)
		expect.truthy(made)
		expect.equal(CustomerOrderService.expire(expiring, only.expiresAt), 1)
		expect.equal(expiring.tutorial.step, "Checkout")
	end)

	t.test("skip ends the tutorial once", function()
		local state = withStep("Stock")
		local ok, result = Tutorial.skip(state)
		expect.truthy(ok)
		expect.equal(result.step, "Done")
		expect.equal(state.tutorial.step, "Done")
		expect.equal(state.tutorial.skipped, true)
		expect.equal(Tutorial.attribute(state), "Skipped")
		expect.truthy(BusinessState.validate(state))
		local again, code = Tutorial.skip(state)
		expect.falsy(again)
		expect.equal(code, "TutorialDone")
	end)

	t.test("validates the tutorial record", function()
		local state = BusinessState.new(COMPANY, 42)
		expect.truthy(BusinessState.validate(state))
		state.tutorial = { step = "Shop", skipped = false }
		expect.falsy(BusinessState.validate(state))
		state.tutorial = { step = "Done", skipped = "yes" }
		expect.falsy(BusinessState.validate(state))
		state.tutorial = { step = "Order", skipped = true }
		expect.falsy(BusinessState.validate(state))
		state.tutorial = nil
		expect.falsy(BusinessState.validate(state))
	end)

	t.test("migrates schema 17 to 18 with a finished tutorial", function()
		local record = BusinessState.new(COMPANY, 42)
		record.schemaVersion = 17
		record.tutorial = nil
		local migrated, reason = BusinessState.migrate(record, COMPANY, 42)
		expect.equal(reason, nil)
		expect.truthy(migrated)
		expect.equal(migrated.schemaVersion, 33)
		expect.equal(migrated.tutorial.step, "Done")
		expect.equal(migrated.tutorial.skipped, false)
		expect.truthy(BusinessState.validate(migrated))
		local v1 = {
			schemaVersion = 1,
			cash = 500,
			reputation = 10,
			stock = {},
			pendingOrders = {},
			history = {},
			sales = 0,
			revenue = 0,
			spent = 0,
		}
		local fromV1 = BusinessState.migrate(v1, COMPANY, 42)
		expect.truthy(fromV1)
		expect.equal(fromV1.schemaVersion, 33)
		expect.equal(fromV1.tutorial.step, "Done")
	end)

	t.test("an order, stocking and a sale advance it through the services", function()
		local service = CompanyStateService.new(fakePersistence(), function()
			return 160
		end, function()
			return 0
		end)
		local notified = {}
		service:setTutorialChangedHandler(function(companyId, value)
			expect.equal(companyId, COMPANY)
			table.insert(notified, value)
		end)
		local state = service:loadCompany(COMPANY, 42)
		state.tutorial = Tutorial.new(true)
		expect.truthy(BusinessState.placeOrder(state, "tutorial_order_1", "FrasierFir", "Small", 1, 100))
		expect.equal(state.tutorial.step, "Stock") -- CM2-TUTDROP: an early order never advances
		local ok, delivered = service:reconcileDeliveriesAll()
		expect.truthy(ok)
		expect.equal(delivered, 1)
		expect.equal(state.bays[1].counts.Small, 1)
		local stocked =
			PlacementService.stockFromBay(state, "tutorial_place", 1, "FrasierFir", "Small", -35, -13, 0, 1, 0.5)
		expect.truthy(stocked)
		expect.equal(state.tutorial.step, "Checkout")
		table.clear(notified)
		local simulated, sales = service:simulateCustomerVisits()
		expect.truthy(simulated)
		expect.equal(sales, 1)
		expect.equal(state.tutorial.step, "Net")
		expect.equal(#notified, 1)
		expect.equal(notified[1], "Net")
		expect.truthy(BusinessState.placeOrder(state, "tutorial_order_2", "FrasierFir", "Small", 1, 160))
		expect.equal(state.tutorial.step, "Net") -- a later order changes nothing
	end)

	t.test("tutorial progress is server-owned and survives a rejoin", function()
		local companyId = "save:42_0000000000000001"
		local store = copyingStore()
		local clock = function(): number
			return 1000
		end
		local persistence = PersistenceService.new(store, "job-a", clock, noWait)
		local service = CompanyStateService.new(persistence, clock, nil, noWait)
		local notified = {}
		service:setTutorialChangedHandler(function(_, value)
			table.insert(notified, value)
		end)
		local state = service:loadCompany(companyId, 42, "Lot", { tutorial = true })
		expect.truthy(state)
		expect.equal(service:snapshotForTest(companyId).tutorial.step, "Stock")
		-- CM2-ONB3: the fresh record holds the starter trees in bay 1; placing one completes Stock.
		local placed = service:handle(
			companyId,
			42,
			request("Stock.Place", {
				bay = 1,
				speciesId = "DouglasFir",
				sizeId = "Medium",
				x = -35,
				z = -13,
				rotation = 0,
				count = 1,
				gap = 0.5,
			})
		)
		expect.truthy(placed.ok)
		expect.equal(service:snapshotForTest(companyId).tutorial.step, "Checkout")
		expect.equal(notified[#notified], "Checkout")
		expect.truthy(service:unloadCompany(companyId))
		expect.truthy(service:loadCompany(companyId, 42, "Lot", { tutorial = true }))
		expect.equal(service:snapshotForTest(companyId).tutorial.step, "Checkout")
		local forged = service:handle(companyId, 42, request("Tutorial.Skip", { step = "Done" }))
		expect.falsy(forged.ok)
		expect.equal(forged.errorCode, "UnexpectedField")
		expect.equal(service:snapshotForTest(companyId).tutorial.step, "Checkout")
	end)

	t.test("Tutorial.Skip is validated, member-only and rate-limited", function()
		local service = CompanyStateService.new(fakePersistence(), function()
			return 100
		end)
		local state = service:loadCompany(COMPANY, 42)
		state.tutorial = Tutorial.new(true)
		local outsider = service:handle(COMPANY, 7, request("Tutorial.Skip"))
		expect.falsy(outsider.ok)
		expect.equal(outsider.errorCode, "Forbidden")
		expect.equal(state.tutorial.step, "Stock")
		local skipped = service:handle(COMPANY, 42, request("Tutorial.Skip", nil, "tutorial_skip_1"))
		expect.truthy(skipped.ok)
		expect.equal(service:tutorialAttribute(COMPANY), "Skipped")
		local replay = service:handle(COMPANY, 42, request("Tutorial.Skip", nil, "tutorial_skip_1"))
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		for _ = 1, 8 do
			local again = service:handle(COMPANY, 42, request("Tutorial.Skip"))
			expect.falsy(again.ok)
			expect.equal(again.errorCode, "TutorialDone")
		end
		local limited = service:handle(COMPANY, 42, request("Tutorial.Skip"))
		expect.falsy(limited.ok)
		expect.equal(limited.errorCode, "RateLimited")
	end)

	t.test("resetTutorialForTest puts a Done save back on the first step (CM2-TUTHOOK)", function()
		local service = CompanyStateService.new(fakePersistence(), function()
			return 100
		end)
		local notified = {}
		service:setTutorialChangedHandler(function(_, value)
			table.insert(notified, value)
		end)
		expect.equal(service:resetTutorialForTest(COMPANY), nil)
		local state = service:loadCompany(COMPANY, 42)
		expect.equal(state.tutorial.step, "Done")
		expect.equal(service:resetTutorialForTest(COMPANY), Tutorial.Steps[1])
		expect.equal(service:tutorialAttribute(COMPANY), Tutorial.Steps[1])
		expect.equal(service:snapshotForTest(COMPANY).tutorial.step, Tutorial.Steps[1])
		expect.equal(notified[#notified], Tutorial.Steps[1])
	end)

	t.test("guaranteesSale only on the Checkout step (CM2-SALE1)", function()
		expect.equal(Tutorial.guaranteesSale({ tutorial = { step = "Checkout", skipped = false } }), true)
		for _, step in ipairs({ "Order", "Stock", "Net", "Load", "Done" }) do
			expect.equal(Tutorial.guaranteesSale({ tutorial = { step = step, skipped = false } }), false)
		end
		expect.equal(Tutorial.guaranteesSale({ tutorial = { step = "Done", skipped = true } }), false)
		-- Invalid: skipped is only allowed on Done.
		expect.equal(Tutorial.guaranteesSale({ tutorial = { step = "Checkout", skipped = true } }), false)
		expect.equal(Tutorial.guaranteesSale(nil), false)
	end)
end
