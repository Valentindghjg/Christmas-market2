--!strict
-- G1 customer car loading and G2 parking-limited arrivals.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Reviews = require(Shared:WaitForChild("Reviews"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local Orders = require(Services:WaitForChild("CustomerOrderService"))
	local Simulation = require(Services:WaitForChild("CustomerSimulationService"))
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local expect = t.expect

	-- A settled sale as CustomerService returns it; keeps order tests independent of
	-- which tree a generated customer profile prefers.
	local function addOrder(state, placementId: string, timestamp: number)
		local created, order = Orders.createFromSale(
			state,
			{ placementId = placementId, speciesId = "FrasierFir", sizeId = "Medium", salePrice = 82 },
			timestamp
		)
		expect.truthy(created)
		return order
	end

	local function stateWithSale()
		local state = BusinessState.new("personal:42", 42)
		return state, addOrder(state, "placement:sale", 100)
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

	local function request(id: string, action: string, payload)
		return { version = 1, requestId = id, action = action, payload = payload }
	end

	t.test("a simulated sale creates a numbered order at a parking space", function()
		local state = BusinessState.new("personal:42", 42)
		state.layout.placements.fir_sale = { speciesId = "FrasierFir", sizeId = "Small" }
		local started, visit = Simulation.beginVisit(state, 1, 100, 0)
		expect.truthy(started)
		local sold, sale = Simulation.completeVisit(state, visit, 100)
		expect.truthy(sold)
		local order = sale.order
		expect.equal(order.orderNumber, 1)
		expect.equal(order.parkingSpace, 1)
		expect.equal(state.nextOrderNumber, 2)
		expect.truthy(state.customerOrders["1"])
		expect.truthy(order.heightTenths >= 50 and order.heightTenths <= 60)
		expect.truthy(BusinessState.validate(state))
	end)

	-- CM2-G15: the customer's review sets the reputation gain.
	t.test("loads exactly once and rewards fast service", function()
		local state, order = stateWithSale()
		local reputation = state.reputation
		local gain = GameConfig.Reviews.ReputationByStars[5]
		expect.truthy(Orders.carry(state, 42, order.orderNumber))
		expect.truthy(Orders.net(state, 42, order.orderNumber, "manual"))
		local loaded, result = Orders.load(state, 42, order.orderNumber, order.orderNumber, order.soldAt + 10 + 15)
		expect.truthy(loaded)
		expect.equal(result.stars, 5)
		expect.equal(result.reputationGain, gain)
		expect.equal(state.reputation, reputation + gain)
		expect.equal(state.reviews.count, 1)
		expect.equal(state.loadedOrders, 1)
		local again, reason = Orders.load(state, 42, order.orderNumber, order.orderNumber, order.soldAt + 11 + 15)
		expect.falsy(again)
		expect.equal(reason, "UnknownOrder")
		expect.equal(state.loadedOrders, 1)
		expect.equal(state.reviews.count, 1)
	end)

	t.test("slow loading earns less reputation", function()
		local state, order = stateWithSale()
		local reputation = state.reputation
		local stars = GameConfig.Reviews.ReputationByStars
		expect.truthy(Orders.carry(state, 42, order.orderNumber))
		expect.truthy(Orders.net(state, 42, order.orderNumber, "manual"))
		local _, result = Orders.load(state, 42, order.orderNumber, order.orderNumber, order.soldAt + 90 + 15)
		expect.equal(result.stars, 2)
		expect.equal(result.reputationGain, stars[2])
		expect.truthy(stars[2] < stars[5])
		expect.equal(state.reputation, reputation + stars[2])
		expect.equal(Reviews.ratingTenths(state), 20)
	end)

	t.test("queue time counts toward the review", function()
		local state = BusinessState.new("personal:42", 42)
		local sale = { placementId = "placement:q", speciesId = "FrasierFir", sizeId = "Medium", salePrice = 82 }
		local created, order = Orders.createFromSale(state, sale, 100, nil, nil, 40)
		expect.truthy(created)
		expect.equal(order.queueSeconds, 40)
		expect.truthy(BusinessState.validate(state))
		expect.truthy(Orders.carry(state, 42, order.orderNumber))
		expect.truthy(Orders.net(state, 42, order.orderNumber, "manual"))
		local _, result = Orders.load(state, 42, order.orderNumber, order.orderNumber, order.soldAt + 15 + 15)
		expect.equal(result.stars, 3)
		expect.equal(result.textKey, "reviewSlowService")
		expect.equal(result.reputationGain, GameConfig.Reviews.ReputationByStars[3])
	end)

	t.test("a missed pickup leaves a one-star review", function()
		local state, order = stateWithSale()
		local reputation = state.reputation
		local reviews = {}
		expect.equal(Orders.expire(state, order.expiresAt, reviews), 1)
		expect.equal(#reviews, 1)
		expect.equal(reviews[1].orderNumber, order.orderNumber)
		expect.equal(reviews[1].stars, 1)
		expect.equal(reviews[1].textKey, "reviewNoTree")
		expect.equal(reviews[1].reputationGain, -1)
		expect.equal(state.reviews.recent[#state.reviews.recent], 1)
		expect.equal(state.reviews.count, 1)
		expect.equal(state.reputation, reputation - 1)
	end)

	-- CM2-25/26: the walking Lot Worker carries and loads with the staff carrier ID.
	t.test("the staff carrier loads like a player and leaves a review", function()
		local state, order = stateWithSale()
		local carrier = GameConfig.Staff.CarrierUserId
		local reputation = state.reputation
		expect.truthy(Orders.carry(state, carrier, order.orderNumber))
		local taken, reason = Orders.carry(state, 42, order.orderNumber)
		expect.falsy(taken)
		expect.equal(reason, "AlreadyCarried")
		expect.truthy(Orders.net(state, carrier, order.orderNumber, "manual"))
		local timestamp = order.soldAt + 20 + 15
		local loaded, review = Orders.load(state, carrier, order.orderNumber, order.orderNumber, timestamp)
		expect.truthy(loaded)
		local stars = Reviews.starsFor(timestamp - order.soldAt - 15)
		expect.equal(review.orderNumber, order.orderNumber)
		expect.equal(review.stars, stars)
		expect.equal(state.reputation, reputation + GameConfig.Reviews.ReputationByStars[stars])
		expect.equal(state.loadedOrders, 1)
		expect.equal(state.reviews.count, 1)
		expect.equal(state.customerOrders[tostring(order.orderNumber)], nil)
	end)

	t.test("rejects the wrong car without completing", function()
		local state, order = stateWithSale()
		expect.truthy(Orders.carry(state, 42, order.orderNumber))
		local ok, reason = Orders.load(state, 42, order.orderNumber, order.orderNumber + 1, 110)
		expect.falsy(ok)
		expect.equal(reason, "WrongCar")
		expect.truthy(state.customerOrders[tostring(order.orderNumber)])
		expect.equal(state.loadedOrders, 0)
	end)

	t.test("only the carrying player can load and hands hold one tree", function()
		local state, first = stateWithSale()
		local second = addOrder(state, "placement:second", 101)
		expect.equal(second.parkingSpace, 2)
		expect.falsy(Orders.load(state, 42, first.orderNumber, first.orderNumber, 110))
		expect.truthy(Orders.carry(state, 42, first.orderNumber))
		local busy, busyReason = Orders.carry(state, 42, second.orderNumber)
		expect.falsy(busy)
		expect.equal(busyReason, "HandsFull")
		local taken, takenReason = Orders.carry(state, 7, first.orderNumber)
		expect.falsy(taken)
		expect.equal(takenReason, "AlreadyCarried")
		local stolen, stolenReason = Orders.load(state, 7, first.orderNumber, first.orderNumber, 110)
		expect.falsy(stolen)
		expect.equal(stolenReason, "NotCarrying")
		expect.truthy(Orders.release(state, 42, first.orderNumber))
		expect.truthy(Orders.carry(state, 42, second.orderNumber))
	end)

	t.test("an impatient customer leaves with a reputation penalty", function()
		local state, order = stateWithSale()
		local reputation = state.reputation
		expect.equal(Orders.expire(state, order.expiresAt - 1), 0)
		expect.equal(Orders.expire(state, order.expiresAt), 1)
		expect.equal(state.customerOrders[tostring(order.orderNumber)], nil)
		expect.equal(state.missedPickups, 1)
		expect.equal(state.reputation, reputation - GameConfig.Customers.MissedPickupReputationPenalty)
	end)

	t.test("a reload clears carried trees", function()
		local state, order = stateWithSale()
		expect.truthy(Orders.carry(state, 42, order.orderNumber))
		local migrated = BusinessState.migrate(state, "personal:42", 42)
		expect.truthy(migrated)
		expect.equal(migrated.customerOrders[tostring(order.orderNumber)].carriedBy, nil)
	end)

	-- CM2-N1: a walking customer's order waits in the space its car parked in.
	t.test("an order takes the given parking space", function()
		local state = BusinessState.new("personal:42", 42)
		state.progression.parkingTier = 4
		local sale = { placementId = "placement:a", speciesId = "FrasierFir", sizeId = "Medium", salePrice = 82 }
		local created, order = Orders.createFromSale(state, sale, 100, 3)
		expect.truthy(created)
		expect.equal(order.parkingSpace, 3)
		local again = { placementId = "placement:b", speciesId = "FrasierFir", sizeId = "Medium", salePrice = 82 }
		local createdAgain, second = Orders.createFromSale(state, again, 100, 3)
		expect.truthy(createdAgain)
		expect.equal(second.parkingSpace, 1)
	end)

	t.test("claimed spaces count and are skipped", function()
		local state = BusinessState.new("personal:42", 42)
		state.progression.parkingTier = 2
		local claims = { [1] = "visit:1" }
		expect.equal(Orders.parkingSpaces(state), 2)
		expect.equal(Orders.activeCustomers(state, claims), 1)
		expect.equal(Orders.freeParking(state, claims), 1)
		local sale = { placementId = "placement:a", speciesId = "FrasierFir", sizeId = "Medium", salePrice = 82 }
		local created, order = Orders.createFromSale(state, sale, 100, nil, claims)
		expect.truthy(created)
		expect.equal(order.parkingSpace, 2)
	end)

	t.test("parking limits waiting customers and full lots make cars drive past", function()
		local service = CompanyStateService.new(fakePersistence(), function()
			return 100
		end, function()
			return 0
		end)
		local state = service:loadCompany("personal:42", 42)
		for index = 1, 3 do
			state.layout.placements["fir_" .. index] = { speciesId = "FrasierFir", sizeId = "Small" }
			state.layout.placements["noble_" .. index] = { speciesId = "NobleFir", sizeId = "Small" }
		end
		state.staff.Cashier = 1
		local _, sales = service:simulateCustomerVisits()
		expect.equal(sales, GameConfig.Customers.BaseParkingSpaces)
		expect.equal(Orders.activeCustomers(state), GameConfig.Customers.BaseParkingSpaces)
		-- A full lot records a drive-past without bumping the revision.
		local revision = state.revision
		local _, none = service:simulateCustomerVisits()
		expect.equal(none, 0)
		expect.equal(state.revision, revision)
		expect.equal(state.sales, GameConfig.Customers.BaseParkingSpaces)
		expect.equal(state.drivePastCustomers, 1)
		-- Parking upgrades raise the number of cars that can wait.
		state.progression.parkingTier = 4
		expect.equal(Orders.freeParking(state), 3)
	end)

	t.test("carry and load through the authoritative action protocol", function()
		local service = CompanyStateService.new(fakePersistence(), function()
			return 100
		end, function()
			return 0
		end)
		local synced = 0
		service:setCustomerOrdersChangedHandler(function()
			synced += 1
		end)
		local state = service:loadCompany("personal:42", 42)
		state.layout.placements.fir = { speciesId = "FrasierFir", sizeId = "Small" }
		service:simulateCustomerVisits()
		expect.equal(synced, 1)
		local carry = service:handle("personal:42", 42, request("carry_0001", "Order.Carry", { orderNumber = 1 }))
		expect.truthy(carry.ok)
		-- Another player's company cannot touch this order.
		local foreign =
			service:handle("personal:42", 77, request("foreign_001", "Order.Load", { orderNumber = 1, carNumber = 1 }))
		expect.equal(foreign.errorCode, "Forbidden")
		local wrong =
			service:handle("personal:42", 42, request("wrong_0001", "Order.Load", { orderNumber = 1, carNumber = 2 }))
		expect.equal(wrong.errorCode, "WrongCar")
		expect.truthy(Orders.net(state, 42, 1, "manual"))
		local load =
			service:handle("personal:42", 42, request("load_00001", "Order.Load", { orderNumber = 1, carNumber = 1 }))
		expect.truthy(load.ok)
		local replay =
			service:handle("personal:42", 42, request("load_00001", "Order.Load", { orderNumber = 1, carNumber = 1 }))
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(state.loadedOrders, 1)
		expect.equal(synced, 3)
	end)

	t.test("releases a respawned player's carried tree", function()
		local service = CompanyStateService.new(fakePersistence(), function()
			return 100
		end, function()
			return 0
		end)
		local state = service:loadCompany("personal:42", 42)
		state.layout.placements.fir = { speciesId = "FrasierFir", sizeId = "Small" }
		service:simulateCustomerVisits()
		expect.truthy(service:handle("personal:42", 42, request("carry_0002", "Order.Carry", { orderNumber = 1 })).ok)
		expect.equal(service:releaseCarried("personal:42", 42), 1)
		expect.equal(state.customerOrders["1"].carriedBy, nil)
	end)

	t.test("expires orders through the server pass", function()
		local clock = 100
		local service = CompanyStateService.new(fakePersistence(), function()
			return clock
		end, function()
			return 0
		end)
		local state = service:loadCompany("personal:42", 42)
		state.layout.placements.fir = { speciesId = "FrasierFir", sizeId = "Small" }
		service:simulateCustomerVisits()
		clock += GameConfig.Customers.PickupPatienceSeconds
		local ok, changed = service:serviceCustomerOrdersAll()
		expect.truthy(ok)
		expect.equal(changed, 1)
		expect.equal(state.missedPickups, 1)
	end)
	t.test("looks up the carried order from the authoritative record", function()
		local service = CompanyStateService.new(fakePersistence(), function()
			return 100
		end, function()
			return 0
		end)
		local state = service:loadCompany("personal:42", 42)
		expect.equal(service:getCarriedOrderNumber("personal:42", 42), nil)
		local order = addOrder(state, "placement:carried", 100)
		expect.truthy(Orders.carry(state, 42, order.orderNumber))
		expect.equal(service:getCarriedOrderNumber("personal:42", 42), order.orderNumber)
	end)

	t.test("a reload trims orders beyond the configured maximum", function()
		local state = BusinessState.new("personal:42", 42)
		for index = 1, GameConfig.Customers.MaxOpenCustomerOrders + 2 do
			state.customerOrders[tostring(index)] = {
				orderNumber = index,
				speciesId = "FrasierFir",
				sizeId = "Small",
				heightTenths = 55,
				salePrice = 66,
				soldAt = 100,
				expiresAt = 200,
				parkingSpace = 1,
				queueSeconds = 0,
			}
		end
		state.nextOrderNumber = GameConfig.Customers.MaxOpenCustomerOrders + 3
		state.supplier.stock["FrasierFir:Small"] = 5000
		local migrated, reason = BusinessState.migrate(state, "personal:42", 42)
		expect.truthy(migrated)
		expect.equal(reason, nil)
		expect.equal(migrated.customerOrders[tostring(GameConfig.Customers.MaxOpenCustomerOrders + 1)], nil)
		expect.truthy(migrated.customerOrders["1"])
		expect.equal(migrated.supplier.stock["FrasierFir:Small"], 1000)
	end)

	-- CM2-G9a: parking tier 2 holds 4 cars and is bought once.
	t.test("parking purchases add to the base spaces", function()
		local Progression = require(Services:WaitForChild("ProgressionService"))
		local state = BusinessState.new("personal:42", 42)
		state.cash = 400
		expect.equal(Orders.parkingSpaces(state), GameConfig.Customers.BaseParkingSpaces)
		local ok, tier = Progression.buyParking(state, 2)
		expect.truthy(ok)
		expect.equal(tier, 2)
		expect.equal(state.cash, 0)
		expect.equal(Orders.parkingSpaces(state), 2)
		local again, reason = Progression.buyParking(state, 2)
		expect.falsy(again)
		expect.equal(reason, "AlreadyOwned")
	end)

	-- CM2-46a: Shining Star doubles the review's reputation; Evergreen VIP adds a star (max 5).
	t.test("doubles reputation and lifts VIP stars", function()
		local stars = GameConfig.Reviews.ReputationByStars
		local state, order = stateWithSale()
		local reputation = state.reputation
		expect.truthy(Orders.carry(state, 42, order.orderNumber))
		expect.truthy(Orders.net(state, 42, order.orderNumber, "manual"))
		local _, fast = Orders.load(
			state,
			42,
			order.orderNumber,
			order.orderNumber,
			order.soldAt + 10 + 15,
			{ reputationX2 = true, vip = true }
		)
		expect.equal(fast.stars, 5)
		expect.equal(fast.reputationGain, stars[5] * 2)
		expect.equal(state.reputation, reputation + stars[5] * 2)
		local slowState, slowOrder = stateWithSale()
		expect.truthy(Orders.carry(slowState, 42, slowOrder.orderNumber))
		expect.truthy(Orders.net(slowState, 42, slowOrder.orderNumber, "manual"))
		local _, slow = Orders.load(
			slowState,
			42,
			slowOrder.orderNumber,
			slowOrder.orderNumber,
			slowOrder.soldAt + 90 + 15,
			{ vip = true }
		)
		expect.equal(slow.stars, 3)
		expect.equal(slow.reputationGain, stars[3])
		expect.equal(slowState.reviews.recent[1], 3)
		local plainState, plainOrder = stateWithSale()
		expect.truthy(Orders.carry(plainState, 42, plainOrder.orderNumber))
		expect.truthy(Orders.net(plainState, 42, plainOrder.orderNumber, "manual"))
		local _, plain =
			Orders.load(plainState, 42, plainOrder.orderNumber, plainOrder.orderNumber, plainOrder.soldAt + 90 + 15)
		expect.equal(plain.stars, 2)
		expect.equal(plain.reputationGain, stars[2])
	end)

	-- CM2-NET1: the net-before-car flow.
	t.test("load refuses an un-netted order", function()
		local state, order = stateWithSale()
		expect.truthy(Orders.carry(state, 42, order.orderNumber))
		local stranger, strangerReason = Orders.load(state, 7, order.orderNumber, order.orderNumber, 110)
		expect.falsy(stranger)
		expect.equal(strangerReason, "NotCarrying")
		local wrong, wrongReason = Orders.load(state, 42, order.orderNumber, order.orderNumber + 1, 110)
		expect.falsy(wrong)
		expect.equal(wrongReason, "WrongCar")
		local bare, bareReason = Orders.load(state, 42, order.orderNumber, order.orderNumber, 110)
		expect.falsy(bare)
		expect.equal(bareReason, "NotNetted")
		expect.truthy(state.customerOrders[tostring(order.orderNumber)] ~= nil)
		expect.equal(state.loadedOrders, 0)
	end)

	t.test("net is idempotent and extends expiry once", function()
		local state, order = stateWithSale()
		local expires = order.expiresAt
		local unknown, unknownReason = Orders.net(state, 42, 99, "manual")
		expect.falsy(unknown)
		expect.equal(unknownReason, "UnknownOrder")
		local loose, looseReason = Orders.net(state, 42, order.orderNumber, "manual")
		expect.falsy(loose)
		expect.equal(looseReason, "NotCarrying")
		expect.truthy(Orders.carry(state, 42, order.orderNumber))
		local first, firstNumber = Orders.net(state, 42, order.orderNumber, "manual")
		expect.truthy(first)
		expect.equal(firstNumber, order.orderNumber)
		local second, secondNumber = Orders.net(state, 42, order.orderNumber, "manual")
		expect.truthy(second)
		expect.equal(secondNumber, order.orderNumber)
		expect.equal(order.netStage, "netted")
		expect.equal(order.netMethod, "manual")
		expect.equal(order.expiresAt, expires + GameConfig.Netting.ReviewAllowanceSeconds)
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("fast netted load gets 5 stars", function()
		local state, order = stateWithSale()
		expect.truthy(Orders.carry(state, 42, order.orderNumber))
		expect.truthy(Orders.net(state, 42, order.orderNumber, "manual"))
		local timestamp = order.soldAt
			+ GameConfig.Netting.ReviewAllowanceSeconds
			+ GameConfig.Reviews.StarMaxSeconds[1]
		local loaded, review = Orders.load(state, 42, order.orderNumber, order.orderNumber, timestamp)
		expect.truthy(loaded)
		expect.equal(review.stars, 5)
	end)

	t.test("netting alone never expires an order", function()
		local state, order = stateWithSale()
		local patience = GameConfig.Customers.PickupPatienceSeconds
		expect.truthy(Orders.carry(state, 42, order.orderNumber))
		-- Netted at patience - 1 (net takes no time from the caller).
		expect.equal(Orders.expire(state, order.soldAt + patience - 1), 0)
		expect.truthy(Orders.net(state, 42, order.orderNumber, "manual"))
		expect.equal(Orders.expire(state, order.soldAt + patience + 1), 0)
		expect.truthy(state.customerOrders[tostring(order.orderNumber)] ~= nil)
	end)

	t.test("summary shows netted and the hint", function()
		local state, order = stateWithSale()
		local summary = Orders.summary(state)
		expect.equal(summary.orders[1].netted, false)
		expect.equal(summary.netHint, true)
		state.onboarding.netHintDone = true
		expect.equal(Orders.summary(state).netHint, false)
		state.onboarding.netHintDone = false
		expect.truthy(Orders.carry(state, 42, order.orderNumber))
		expect.truthy(Orders.net(state, 42, order.orderNumber, "manual"))
		local netted = Orders.summary(state)
		expect.equal(netted.orders[1].netted, true)
		expect.equal(netted.netHint, false)
		addOrder(state, "placement:second", 120)
		expect.equal(Orders.summary(state).netHint, true)
		state.onboarding = nil
		expect.equal(Orders.summary(state).netHint, false)
	end)

	-- CM2-NET4: the electric machine's sale bonus (R1).
	local ElectricNetting = require(Shared:WaitForChild("ElectricNetting"))

	local function electricLoad(state, salePrice: number, storm: number?)
		local created, order = Orders.createFromSale(state, {
			placementId = "placement:electric_" .. state.nextOrderNumber,
			speciesId = "FrasierFir",
			sizeId = "Medium",
			salePrice = salePrice,
			stormMultiplier = storm,
		}, 100)
		expect.truthy(created)
		expect.truthy(Orders.carry(state, 42, order.orderNumber))
		expect.truthy(ElectricNetting.drop(state, 42, order.orderNumber, 100))
		ElectricNetting.advance(state, 100 + GameConfig.Netting.ElectricCycleSeconds)
		expect.truthy(Orders.carry(state, 42, order.orderNumber))
		return order
	end

	local function bonusRecords(state): number
		local count = 0
		for _, entry in ipairs(state.history) do
			if entry.kind == "NetBonus" then
				count += 1
			end
		end
		return count
	end

	t.test("electric bonus paid once", function()
		local state = BusinessState.new("personal:42", 42)
		state.progression.electricNetter = 1
		local order = electricLoad(state, 200)
		local cash, revenue = state.cash, state.revenue
		local loaded, result = Orders.load(state, 42, order.orderNumber, order.orderNumber, 110)
		expect.truthy(loaded)
		expect.equal(result.netBonus, 50)
		expect.equal(state.cash, cash + 50)
		expect.equal(state.revenue, revenue + 50)
		expect.equal(bonusRecords(state), 1)
		expect.equal(state.history[#state.history].amount, 50)
		local again, code = Orders.load(state, 42, order.orderNumber, order.orderNumber, 111)
		expect.falsy(again)
		expect.equal(code, "UnknownOrder")
		expect.equal(state.cash, cash + 50)
		expect.equal(bonusRecords(state), 1)
		-- Economy: the $10,000 machine pays back after 10000 / 50 = 200 sales of a $200 tree.
		expect.equal(GameConfig.Netting.ElectricMachine.cashCost / result.netBonus, 200)
	end)

	t.test("no bonus on manual, base price in a storm", function()
		local manual = BusinessState.new("personal:42", 42)
		local created, order = Orders.createFromSale(
			manual,
			{ placementId = "placement:manual", speciesId = "FrasierFir", sizeId = "Medium", salePrice = 200 },
			100
		)
		expect.truthy(created)
		expect.truthy(Orders.carry(manual, 42, order.orderNumber))
		expect.truthy(Orders.net(manual, 42, order.orderNumber, "manual"))
		local cash = manual.cash
		local loaded, result = Orders.load(manual, 42, order.orderNumber, order.orderNumber, 110)
		expect.truthy(loaded)
		expect.equal(result.netBonus, 0)
		expect.equal(manual.cash, cash)
		expect.equal(bonusRecords(manual), 0)
		local storm = BusinessState.new("personal:42", 42)
		storm.progression.electricNetter = 1
		local stormy = electricLoad(storm, 200, 2)
		expect.equal(stormy.stormMultiplier, 2)
		local stormCash = storm.cash
		local stormLoaded, stormResult = Orders.load(storm, 42, stormy.orderNumber, stormy.orderNumber, 110)
		expect.truthy(stormLoaded)
		expect.equal(stormResult.netBonus, 50)
		expect.equal(storm.cash, stormCash + 50)
	end)

	-- CM2-35a: the electric net bonus is revenue of the day, not a sale.
	t.test("electric net bonus counts as today's revenue", function()
		local state = BusinessState.new("personal:42", 42)
		state.progression.electricNetter = 1
		local order = electricLoad(state, 200)
		local loaded, result = Orders.load(state, 42, order.orderNumber, order.orderNumber, 110)
		expect.truthy(loaded)
		expect.equal(result.netBonus, 50)
		local today = state.salesStats.days[#state.salesStats.days]
		expect.equal(today.day, state.dayCycle.day)
		expect.equal(today.revenue, 50)
		expect.equal(today.sold, 0)
		expect.equal(today.saleValue, 0)
	end)
end
