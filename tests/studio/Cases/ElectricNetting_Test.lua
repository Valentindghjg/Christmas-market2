--!strict
-- CM2-NET4: the electric netting machine (shared/ElectricNetting.lua): Order.Drop's checks, the
-- server-time queue (one tree per cycle, drop order, output rack pause, catch-up after a rejoin),
-- the patience and review allowance of rack time and carrying from the racks.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local ElectricNetting = require(Shared:WaitForChild("ElectricNetting"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local Orders = require(Services:WaitForChild("CustomerOrderService"))
	local expect = t.expect

	local Netting = GameConfig.Netting
	local CYCLE = Netting.ElectricCycleSeconds
	local USER = 42

	local function deepCopy(value: any): any
		if type(value) ~= "table" then
			return value
		end
		local result = {}
		for key, inner in pairs(value) do
			result[key] = deepCopy(inner)
		end
		return result
	end

	local function same(a: any, b: any): boolean
		if type(a) ~= "table" or type(b) ~= "table" then
			return a == b
		end
		for key, value in pairs(a) do
			if not same(value, b[key]) then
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

	local function electricState(owned: boolean?)
		local state = BusinessState.new("personal:42", USER)
		state.progression.parkingTier = 4
		if owned ~= false then
			state.progression.electricNetter = 1
		end
		return state
	end

	local function sell(state, soldAt: number, salePrice: number?)
		local created, order = Orders.createFromSale(state, {
			placementId = "sold_" .. state.nextOrderNumber,
			speciesId = "DouglasFir",
			sizeId = "Medium",
			salePrice = salePrice or 140,
		}, soldAt)
		expect.truthy(created)
		return order
	end

	-- Sells, carries and drops one tree at `now`; returns the order.
	local function dropOne(state, now: number)
		local order = sell(state, now)
		expect.truthy(Orders.carry(state, USER, order.orderNumber))
		local ok, result = ElectricNetting.drop(state, USER, order.orderNumber, now)
		expect.truthy(ok)
		expect.equal(result, order.orderNumber)
		return order
	end

	local function numbers(list): string
		local out = {}
		for _, order in ipairs(list) do
			table.insert(out, tostring(order.orderNumber))
		end
		return table.concat(out, ",")
	end

	t.test("drop refuses bad requests", function()
		local manual = electricState(false)
		local order = sell(manual, 100)
		expect.truthy(Orders.carry(manual, USER, order.orderNumber))
		local before = deepCopy(manual)
		local ok, code = ElectricNetting.drop(manual, USER, order.orderNumber, 100)
		expect.falsy(ok)
		expect.equal(code, "NotOwned")
		expect.truthy(same(manual, before))

		local state = electricState()
		local carried = sell(state, 100)
		expect.truthy(Orders.carry(state, USER, carried.orderNumber))
		before = deepCopy(state)
		ok, code = ElectricNetting.drop(state, USER, 99, 100)
		expect.falsy(ok)
		expect.equal(code, "UnknownOrder")
		ok, code = ElectricNetting.drop(state, 7, carried.orderNumber, 100)
		expect.falsy(ok)
		expect.equal(code, "NotCarrying")
		expect.truthy(same(state, before))
		expect.truthy(Orders.net(state, USER, carried.orderNumber, "manual"))
		before = deepCopy(state)
		ok, code = ElectricNetting.drop(state, USER, carried.orderNumber, 100)
		expect.falsy(ok)
		expect.equal(code, "AlreadyNetted")
		expect.truthy(same(state, before))
	end)

	t.test("drop starts the machine", function()
		local state = electricState()
		state.onboarding.netHintDone = false
		local order = dropOne(state, 200)
		expect.equal(ElectricNetting.stageOf(order), "machine")
		expect.equal(order.netStartedAt, 200)
		expect.equal(order.queuedAt, 200)
		expect.equal(order.carriedBy, nil)
		expect.equal(order.netMethod, "electric")
		expect.equal(state.onboarding.netHintDone, true)
		expect.equal(ElectricNetting.lists(state).machine, order)
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("queue holds five", function()
		local state = electricState()
		for _ = 1, 1 + Netting.InputCapacity do
			dropOne(state, 100)
		end
		local lists = ElectricNetting.lists(state)
		expect.truthy(lists.machine ~= nil)
		expect.equal(#lists.input, 5)
		local extra = sell(state, 100)
		expect.truthy(Orders.carry(state, USER, extra.orderNumber))
		local ok, code = ElectricNetting.drop(state, USER, extra.orderNumber, 100)
		expect.falsy(ok)
		expect.equal(code, "BucketFull")
		expect.equal(extra.carriedBy, USER)
		expect.equal(extra.netStage, nil)
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("one tree per cycle in order", function()
		local state = electricState()
		local first = dropOne(state, 100)
		local second = dropOne(state, 101)
		local third = dropOne(state, 102)
		expect.equal(ElectricNetting.advance(state, 100 + CYCLE - 1), 0)
		expect.equal(ElectricNetting.advance(state, 100 + CYCLE), 2)
		local lists = ElectricNetting.lists(state)
		expect.equal(numbers(lists.output), tostring(first.orderNumber))
		expect.equal(first.rackOutAt, 100 + CYCLE)
		expect.equal(lists.machine, second)
		expect.equal(second.netStartedAt, 100 + CYCLE)
		expect.equal(ElectricNetting.advance(state, 100 + 2 * CYCLE), 2)
		lists = ElectricNetting.lists(state)
		expect.equal(numbers(lists.output), first.orderNumber .. "," .. second.orderNumber)
		expect.equal(lists.machine, third)
		expect.equal(ElectricNetting.stageOf(first), "output")
		expect.equal(first.netStage, "netted")
		expect.equal(first.queuedAt, nil)
		expect.equal(first.netStartedAt, nil)
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("pauses while output is full", function()
		local state = electricState()
		for index = 1, 1 + Netting.OutputCapacity do
			dropOne(state, index)
		end
		ElectricNetting.advance(state, 1000)
		local lists = ElectricNetting.lists(state)
		expect.equal(#lists.output, Netting.OutputCapacity)
		local last = lists.machine
		expect.truthy(last ~= nil)
		expect.equal(last.netStage, "netting")
		expect.equal(ElectricNetting.advance(state, 1001), 0)
		expect.equal(#ElectricNetting.lists(state).output, Netting.OutputCapacity)
		expect.truthy(Orders.carry(state, USER, lists.output[1].orderNumber))
		expect.equal(lists.output[1].rackOutAt, nil)
		expect.truthy(ElectricNetting.advance(state, 1002) >= 1)
		lists = ElectricNetting.lists(state)
		expect.equal(lists.machine, nil)
		expect.equal(#lists.output, Netting.OutputCapacity)
		expect.equal(ElectricNetting.stageOf(last), "output")
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("rejoin resumes by server time", function()
		local state = electricState()
		for _ = 1, 1 + Netting.InputCapacity do
			dropOne(state, 100)
		end
		local loaded = BusinessState.migrate(deepCopy(state), "personal:42", USER)
		expect.truthy(loaded ~= nil)
		ElectricNetting.advance(loaded, 100 + 3600)
		local lists = ElectricNetting.lists(loaded)
		expect.equal(#lists.output, Netting.OutputCapacity)
		expect.equal(#lists.input, 0)
		expect.truthy(lists.machine ~= nil)
		expect.equal(lists.machine.netStage, "netting")
		expect.equal(lists.output[Netting.OutputCapacity].rackOutAt, 100 + Netting.OutputCapacity * CYCLE)
		expect.equal(ElectricNetting.advance(loaded, 100 + 3601), 0)
		expect.truthy(BusinessState.validate(loaded))
	end)

	t.test("rack time costs no stars", function()
		local state = electricState()
		local first = sell(state, 0)
		local second = sell(state, 0)
		local patience = GameConfig.Customers.PickupPatienceSeconds
		for _, order in ipairs({ first, second }) do
			expect.truthy(Orders.carry(state, USER, order.orderNumber))
			expect.truthy(ElectricNetting.drop(state, USER, order.orderNumber, 10))
		end
		ElectricNetting.advance(state, 10 + 2 * CYCLE)
		expect.equal(first.netWaitSeconds, CYCLE)
		expect.equal(first.expiresAt, patience + CYCLE + Netting.ReviewAllowanceSeconds)
		expect.equal(second.netWaitSeconds, 2 * CYCLE)
		expect.equal(second.expiresAt, patience + 2 * CYCLE + Netting.ReviewAllowanceSeconds)
		-- A tree in the machine never expires, however late.
		local third = sell(state, 0)
		expect.truthy(Orders.carry(state, USER, third.orderNumber))
		expect.truthy(ElectricNetting.drop(state, USER, third.orderNumber, 20))
		expect.equal(ElectricNetting.stageOf(third), "machine")
		expect.equal(Orders.expire(state, patience + 1), 0)
		expect.truthy(state.customerOrders[tostring(third.orderNumber)] ~= nil)
		-- Loaded at 49: 49 - 15 allowance - 5 rack time = 29 s -> 5 stars (34 s without the rack time).
		expect.truthy(Orders.carry(state, USER, first.orderNumber))
		local loaded, review = Orders.load(state, USER, first.orderNumber, first.orderNumber, 49)
		expect.truthy(loaded)
		expect.equal(review.stars, 5)
	end)

	t.test("carry from the racks", function()
		local state = electricState()
		local first = dropOne(state, 100)
		local second = dropOne(state, 100)
		expect.equal(ElectricNetting.stageOf(second), "input")
		local ok, code = Orders.carry(state, USER, second.orderNumber)
		expect.falsy(ok)
		expect.equal(code, "InMachine")
		ok, code = Orders.carry(state, USER, first.orderNumber)
		expect.falsy(ok)
		expect.equal(code, "InMachine")
		ElectricNetting.advance(state, 100 + CYCLE)
		expect.equal(ElectricNetting.stageOf(first), "output")
		expect.truthy(Orders.carry(state, USER, first.orderNumber))
		expect.equal(first.rackOutAt, nil)
		expect.equal(first.carriedBy, USER)
		expect.equal(ElectricNetting.stageOf(first), "pickup")
		expect.truthy(BusinessState.validate(state))
	end)
end
