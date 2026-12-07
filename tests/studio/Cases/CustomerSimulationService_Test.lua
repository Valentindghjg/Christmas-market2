--!strict
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local Service = require(game:GetService("ServerScriptService").Server.Services.CustomerSimulationService)
	local expect = t.expect

	t.test("reserves and settles an eligible deterministic visit", function()
		local state = BusinessState.new("personal:42", 42)
		state.layout.placements.fir = { speciesId = "FrasierFir", sizeId = "Small" }
		local started, visit = Service.beginVisit(state, 1, 100, 0)
		expect.truthy(started)
		expect.equal(visit.placementId, "fir")
		expect.truthy(Service.completeVisit(state, visit, 101))
		expect.equal(state.sales, 1)
	end)

	-- CM2-N1: a walking customer's reservation lasts for its walk and carries its visit ID.
	t.test("beginVisit honours duration and customer ID", function()
		local state = BusinessState.new("personal:42", 42)
		state.layout.placements.fir = { speciesId = "FrasierFir", sizeId = "Small" }
		local started, visit = Service.beginVisit(state, 1, 100, 0, { duration = 120, customerId = "visit:7" })
		expect.truthy(started)
		expect.equal(visit.customerId, "visit:7")
		expect.equal(visit.expiresAt, 220)
		expect.equal(state.reservations.fir.customerId, "visit:7")
		expect.equal(state.reservations.fir.expiresAt, 220)
	end)

	t.test("does not reserve a failed conversion", function()
		local state = BusinessState.new("personal:42", 42)
		state.layout.placements.fir = { speciesId = "FrasierFir", sizeId = "Small" }
		expect.falsy(Service.beginVisit(state, 1, 100, 1))
		expect.equal(state.reservations.fir, nil)
	end)

	-- CM2-STORM: one reserved sale of a Medium Douglas Fir at 101 with the given multipliers.
	local function stormSale(stormMultiplier: any, cashMultiplier: number?)
		local state = BusinessState.new("personal:42", 42)
		state.layout.placements.douglas = { speciesId = "DouglasFir", sizeId = "Medium" }
		local started, visit = Service.beginVisit(state, 1, 100, 0)
		expect.truthy(started)
		local cash, revenue = state.cash, state.revenue
		local sold, sale = Service.completeVisit(state, visit, 101, nil, nil, nil, cashMultiplier, stormMultiplier)
		expect.truthy(sold)
		return state, sale, state.cash - cash, state.revenue - revenue, visit
	end

	local function historyAmount(state, kind: string): number?
		for _, entry in ipairs(state.history) do
			if entry.kind == kind then
				return entry.amount
			end
		end
		return nil
	end

	t.test("storm sale pays double", function()
		local state, sale, cash, revenue = stormSale(2)
		expect.equal(cash, sale.salePrice * 2)
		expect.equal(revenue, sale.salePrice * 2)
		expect.equal(sale.stormMultiplier, 2)
		expect.equal(sale.stormBonus, sale.salePrice)
		expect.equal(sale.order.stormMultiplier, 2)
		expect.equal(historyAmount(state, "StormBonus"), sale.salePrice)
	end)

	t.test("calm sale pays once", function()
		local function expectOnce(storm: number?)
			local state, sale, cash, revenue = stormSale(storm)
			expect.equal(cash, sale.salePrice)
			expect.equal(revenue, sale.salePrice)
			expect.equal(sale.stormMultiplier, 1)
			expect.equal(sale.order.stormMultiplier, 1)
			expect.equal(historyAmount(state, "StormBonus"), nil)
		end
		expectOnce(nil)
		expectOnce(1)
	end)

	t.test("replay pays nothing more", function()
		local state, _, _, _, visit = stormSale(2)
		local cash, revenue = state.cash, state.revenue
		local sold, code = Service.completeVisit(state, visit, 102, nil, nil, nil, nil, 2)
		expect.falsy(sold)
		expect.equal(code, "ReservationRequired")
		expect.equal(state.cash, cash)
		expect.equal(state.revenue, revenue)
	end)

	t.test("storm stacks with cash multiplier", function()
		local QuestBoard = require(Shared:WaitForChild("QuestBoard"))
		local state, sale, cash, revenue = stormSale(2, 2)
		expect.equal(cash, sale.salePrice * 4)
		expect.equal(revenue, sale.salePrice * 4)
		expect.equal(sale.bonus, sale.salePrice * 2)
		expect.equal(sale.order.salePrice, sale.salePrice)
		local found = 0
		for slot = 1, #state.quests.progress do
			local quest = QuestBoard.questFor(state.quests.period, slot)
			if quest.kind == "SalesCash" then
				found += 1
				expect.equal(state.quests.progress[slot], math.min(quest.target, sale.salePrice))
			end
		end
		expect.truthy(found > 0)
	end)

	t.test("invalid storm values pay once", function()
		for _, storm in { 1.5, -1, math.huge, 11, "2" } :: { any } do
			local _, sale, cash, revenue = stormSale(storm)
			expect.equal(cash, sale.salePrice)
			expect.equal(revenue, sale.salePrice)
			expect.equal(sale.stormMultiplier, 1)
		end
	end)

	-- CM2-35a: cash-multiplier and storm bonuses count as today's revenue, not as sale value.
	t.test("bonus counts as revenue", function()
		local state, sale = stormSale(nil, 2)
		local today = state.salesStats.days[#state.salesStats.days]
		expect.equal(today.day, state.dayCycle.day)
		expect.equal(today.sold, 1)
		expect.equal(today.revenue, 2 * sale.salePrice)
		expect.equal(today.saleValue, sale.salePrice)
		local stormy, stormSaleResult = stormSale(2)
		local stormToday = stormy.salesStats.days[#stormy.salesStats.days]
		expect.equal(stormToday.revenue, 2 * stormSaleResult.salePrice)
		expect.equal(stormToday.saleValue, stormSaleResult.salePrice)
		expect.equal(stormy.salesStats.soldBySpecies.DouglasFir, 1)
	end)

	-- CM2-BUS: a bus passenger takes its tree on foot; it reviews at once from its queue time.
	t.test("a carless sale books one review and no order", function()
		local Reviews = require(Shared:WaitForChild("Reviews"))
		local state = BusinessState.new("personal:42", 42)
		state.layout.placements.douglas = { speciesId = "DouglasFir", sizeId = "Medium" }
		local started, visit = Service.beginVisit(state, 1, 100, 0, { customerId = "visit:9" })
		expect.truthy(started)
		local cash, loaded = state.cash, state.loadedOrders
		local reviews = #state.reviews.recent
		local orderCount = 0
		for _ in pairs(state.customerOrders) do
			orderCount += 1
		end
		local queueSeconds = 40
		local sold, sale = Service.completeVisit(
			state,
			{ placementId = visit.placementId, customerId = visit.customerId, carless = true },
			101,
			nil,
			nil,
			queueSeconds
		)
		expect.truthy(sold)
		expect.equal(state.cash, cash + sale.salePrice)
		expect.equal(sale.order, nil)
		local after = 0
		for _ in pairs(state.customerOrders) do
			after += 1
		end
		expect.equal(after, orderCount)
		expect.equal(state.loadedOrders, loaded + 1)
		expect.equal(#state.reviews.recent, reviews + 1)
		expect.equal(state.reviews.recent[#state.reviews.recent], Reviews.starsFor(queueSeconds))
		expect.equal(sale.review.stars, Reviews.starsFor(queueSeconds))
	end)
	-- CM2-VIP: a paid VIP guest's sale (pending VIPs in the save) at 101.
	local function vipSale(state, placementId: string, stormMultiplier: number?, cashMultiplier: number?)
		state.layout.placements[placementId] = { speciesId = "DouglasFir", sizeId = "Medium" }
		local started, visit = Service.beginVisit(state, 1, 100, 0)
		expect.truthy(started)
		local cash = state.cash
		local sold, sale =
			Service.completeVisit(state, visit, 101, nil, nil, nil, cashMultiplier, stormMultiplier, true)
		expect.truthy(sold)
		return sale, state.cash - cash
	end

	t.test("a paid VIP pays 10x once", function()
		local state = BusinessState.new("personal:42", 42)
		state.purchases.vipGuests = 1
		local sale, cash = vipSale(state, "first")
		local price = sale.salePrice
		expect.equal(cash, 10 * price)
		expect.equal(sale.vipBonus, 9 * price)
		expect.equal(sale.vip, true)
		expect.equal(historyAmount(state, "VipBonus"), 9 * price)
		expect.equal(state.purchases.vipGuests, 0)
		expect.equal(sale.order.salePrice, price)
		local second, secondCash = vipSale(state, "second")
		expect.equal(secondCash, second.salePrice)
		expect.equal(second.vipBonus, nil)
		expect.equal(state.purchases.vipGuests, 0)
	end)

	t.test("the VIP ignores the storm, cash x2 applies", function()
		local state = BusinessState.new("personal:42", 42)
		state.purchases.vipGuests = 1
		local sale, cash = vipSale(state, "storm", 3, 2)
		expect.equal(cash, 20 * sale.salePrice)
		expect.equal(sale.stormMultiplier, 1)
		expect.equal(sale.stormBonus, nil)
		expect.equal(sale.bonus, 10 * sale.salePrice)
	end)

	-- CM2-EVENTVIP: a sale during VIP Night (eventMultiplier) at 101.
	local function eventSale(
		state,
		placementId: string,
		vip: boolean,
		eventMultiplier: number?,
		stormMultiplier: number?,
		cashMultiplier: number?
	)
		state.layout.placements[placementId] = { speciesId = "DouglasFir", sizeId = "Medium" }
		local started, visit = Service.beginVisit(state, 1, 100, 0)
		expect.truthy(started)
		local cash = state.cash
		local sold, sale = Service.completeVisit(
			state,
			visit,
			101,
			nil,
			nil,
			nil,
			cashMultiplier,
			stormMultiplier,
			vip,
			eventMultiplier
		)
		expect.truthy(sold)
		return sale, state.cash - cash
	end

	t.test("an event sale pays 3x without using a pending VIP", function()
		local state = BusinessState.new("personal:42", 42)
		state.purchases.vipGuests = 1
		local sale, cash = eventSale(state, "event", false, 3)
		local price = sale.salePrice
		expect.equal(cash, 3 * price)
		expect.equal(sale.vipBonus, 2 * price)
		expect.equal(historyAmount(state, "VipBonus"), 2 * price)
		expect.equal(sale.vip, true)
		expect.equal(sale.eventVip, true)
		expect.equal(state.purchases.vipGuests, 1)
		expect.equal(sale.order.salePrice, price)
	end)

	t.test("an event sale ignores the storm, cash x2 applies", function()
		local state = BusinessState.new("personal:42", 42)
		local sale, cash = eventSale(state, "storm", false, 3, 3, 2)
		expect.equal(cash, 6 * sale.salePrice)
		expect.equal(sale.stormMultiplier, 1)
		expect.equal(sale.stormBonus, nil)
		expect.equal(sale.bonus, 3 * sale.salePrice)
	end)

	t.test("a paid VIP in the window pays 10x and uses one", function()
		local state = BusinessState.new("personal:42", 42)
		state.purchases.vipGuests = 1
		local sale, cash = eventSale(state, "paid", true, 3)
		expect.equal(cash, 10 * sale.salePrice)
		expect.equal(state.purchases.vipGuests, 0)
		expect.equal(sale.eventVip, nil)
	end)

	t.test("an invalid event multiplier is a normal sale", function()
		local multipliers: { [number]: number? } = { [1] = nil, [2] = 1, [3] = 1.5, [4] = 11 }
		for index = 1, 4 do
			local multiplier = multipliers[index]
			local state = BusinessState.new("personal:42", 42)
			local sale, cash = eventSale(state, "normal" .. index, false, multiplier)
			expect.equal(cash, sale.salePrice)
			expect.equal(sale.vipBonus, nil)
		end
	end)
end
