--!strict
-- Paid customer orders waiting at a parked car (docs/REFERENCE_GAME_LIVE_TEST.md §3.7).
-- A sale creates an order with a sequential number tied to the customer's parking space;
-- the tree is carried to the car with the same number. Every transition happens exactly
-- once inside the company critical section; the client never supplies prices or rewards.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BusinessState = require(Shared:WaitForChild("BusinessState"))
local ElectricNetting = require(Shared:WaitForChild("ElectricNetting")) -- CM2-NET4
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Progression = require(Shared:WaitForChild("Progression"))
local Reviews = require(Shared:WaitForChild("Reviews"))
local SalesStats = require(Shared:WaitForChild("SalesStats")) -- CM2-35a
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
local TreeHeight = require(Shared:WaitForChild("TreeHeight"))
local Tutorial = require(Shared:WaitForChild("Tutorial")) -- CM2-TUT5

local CustomerOrderService = {}

local function isPositiveInteger(value: unknown): boolean
	return type(value) == "number" and value == value and value == math.floor(value) and value >= 1 and value < 2 ^ 31
end

local function orderCount(state): number
	local count = 0
	for _ in pairs(state.customerOrders) do
		count += 1
	end
	return count
end

local function sortedOrders(state)
	local orders = {}
	for _, order in pairs(state.customerOrders) do
		table.insert(orders, order)
	end
	table.sort(orders, function(a, b)
		return a.orderNumber < b.orderNumber
	end)
	return orders
end

-- The spaces of the save's parking tier (CM2-G9a, CM2-PARK): tiers 1 to 4 hold 1 to 4 spaces.
function CustomerOrderService.parkingSpaces(state): number
	return Progression.parkingSpaces(state)
end

-- Runtime parking claims of walking customers (CM2-N1): { [space] = visitId }, never saved.
local function claimCount(claims): number
	local count = 0
	if type(claims) == "table" then
		for _ in pairs(claims) do
			count += 1
		end
	end
	return count
end

-- Every browsing (reserved or claimed) or waiting (paid) customer occupies one parked car. A
-- walking customer's reservation and parking claim are the same car, hence the max.
function CustomerOrderService.activeCustomers(state, claims): number
	local reservations = 0
	for _ in pairs(state.reservations) do
		reservations += 1
	end
	return orderCount(state) + math.max(reservations, claimCount(claims))
end

function CustomerOrderService.freeParking(state, claims): number
	local free = CustomerOrderService.parkingSpaces(state) - CustomerOrderService.activeCustomers(state, claims)
	local orderRoom = GameConfig.Customers.MaxOpenCustomerOrders - orderCount(state)
	return math.max(0, math.min(free, orderRoom))
end

local function spacesUsedByOrders(state): { [number]: boolean }
	local used = {}
	for _, order in pairs(state.customerOrders) do
		used[order.parkingSpace] = true
	end
	return used
end

-- The lowest space no order uses and no walking customer claims.
function CustomerOrderService.freeParkingSpace(state, claims): number
	local used = spacesUsedByOrders(state)
	for index = 1, CustomerOrderService.parkingSpaces(state) do
		if not used[index] and not (type(claims) == "table" and claims[index] ~= nil) then
			return index
		end
	end
	return CustomerOrderService.parkingSpaces(state) + 1
end

-- Turns a settled sale into an order waiting at the customer's car. parkingSpace (CM2-N1) is
-- the walking customer's own space; it is used when valid and free of orders. queueSeconds
-- (CM2-G15) is the walking customer's wait in the checkout queue; it counts toward the review.
function CustomerOrderService.createFromSale(
	state,
	sale,
	timestamp: number,
	parkingSpace: number?,
	claims,
	queueSeconds: number?
)
	if type(sale) ~= "table" or type(sale.placementId) ~= "string" then
		return false, "InvalidSale"
	end
	if orderCount(state) >= GameConfig.Customers.MaxOpenCustomerOrders then
		return false, "TooManyCustomerOrders"
	end
	local space = CustomerOrderService.freeParkingSpace(state, claims)
	if
		isPositiveInteger(parkingSpace)
		and (parkingSpace :: number) <= CustomerOrderService.parkingSpaces(state)
		and not spacesUsedByOrders(state)[parkingSpace :: number]
	then
		space = parkingSpace :: number
	end
	local queued = 0
	if
		type(queueSeconds) == "number"
		and queueSeconds == queueSeconds
		and queueSeconds ~= math.huge
		and queueSeconds ~= -math.huge
	then
		queued = math.clamp(math.floor(queueSeconds), 0, GameConfig.Reviews.MaxQueueSeconds)
	end
	-- CM2-STORM: the snowstorm multiplier the sale was paid with (integer 1..10, else 1)
	local storm = sale.stormMultiplier
	if type(storm) ~= "number" or storm < 1 or storm > 10 or math.floor(storm) ~= storm then
		storm = 1
	end
	local orderNumber = state.nextOrderNumber
	local order = {
		orderNumber = orderNumber,
		speciesId = sale.speciesId,
		sizeId = sale.sizeId,
		heightTenths = TreeHeight.tenthsFor(sale.placementId, sale.sizeId) or 0,
		salePrice = sale.salePrice,
		soldAt = timestamp,
		expiresAt = timestamp + GameConfig.Customers.PickupPatienceSeconds,
		parkingSpace = space,
		queueSeconds = queued,
		stormMultiplier = storm,
	}
	state.nextOrderNumber += 1
	state.customerOrders[tostring(orderNumber)] = order
	return true, order
end

local function find(state, orderNumber: unknown)
	if not isPositiveInteger(orderNumber) then
		return nil
	end
	return state.customerOrders[tostring(orderNumber)]
end

local function carriedBy(state, userId: number)
	for _, order in pairs(state.customerOrders) do
		if order.carriedBy == userId then
			return order
		end
	end
	return nil
end

function CustomerOrderService.carriedOrderNumber(state, userId: number): number?
	local order = carriedBy(state, userId)
	return if order then order.orderNumber else nil
end

function CustomerOrderService.carry(state, userId: number, orderNumber: number)
	local order = find(state, orderNumber)
	if not order then
		return false, "UnknownOrder"
	end
	-- CM2-NET4: a tree in the input rack or the electric machine stays there
	if order.netStage == "queued" or order.netStage == "netting" then
		return false, "InMachine"
	end
	if order.carriedBy == userId then
		return true, order.orderNumber
	end
	if order.carriedBy ~= nil then
		return false, "AlreadyCarried"
	end
	if carriedBy(state, userId) then
		return false, "HandsFull"
	end
	order.carriedBy = userId
	order.rackOutAt = nil -- CM2-NET4: taken from the output rack
	return true, order.orderNumber
end

function CustomerOrderService.release(state, userId: number, orderNumber: number)
	local order = find(state, orderNumber)
	if not order then
		return false, "UnknownOrder"
	end
	if order.carriedBy ~= userId then
		return false, "NotCarrying"
	end
	order.carriedBy = nil
	return true, order.orderNumber
end

-- Nets the order this player carries (CM2-NET1). Netting an already netted order is a no-op
-- success; the first netting adds ReviewAllowanceSeconds to the customer's patience.
function CustomerOrderService.net(state, userId: number, orderNumber: number, method: string): (boolean, any)
	local order = find(state, orderNumber)
	if not order then
		return false, "UnknownOrder"
	end
	if order.carriedBy ~= userId then
		return false, "NotCarrying"
	end
	if order.netStage == "netted" then
		return true, order.orderNumber
	end
	order.netStage = "netted"
	order.netMethod = method
	order.expiresAt += GameConfig.Netting.ReviewAllowanceSeconds
	Tutorial.advance(state, "Netted") -- CM2-TUT5
	return true, order.orderNumber
end

-- Drops whatever this player carries (respawn, leaving the plot).
function CustomerOrderService.releaseCarriedBy(state, userId: number): number
	local released = 0
	for _, order in pairs(state.customerOrders) do
		if order.carriedBy == userId then
			order.carriedBy = nil
			released += 1
		end
	end
	return released
end

-- The customer reviews the service (CM2-G15): queue time plus the wait at the car, minus the
-- netting allowance for a netted tree (CM2-NET1). perks
-- (CM2-46a): Evergreen VIP lifts the stars, Shining Star doubles the reputation gain.
local function complete(state, order, timestamp: number, perks)
	local allowance = if order.netStage == "netted" then GameConfig.Netting.ReviewAllowanceSeconds else 0
	-- CM2-NET4: the time in the electric machine's racks costs no stars
	local pickup = math.max(0, timestamp - order.soldAt - allowance - (order.netWaitSeconds or 0))
	local stars = Reviews.starsFor(order.queueSeconds + pickup)
	if type(perks) == "table" and perks.vip == true then
		stars = math.min(5, stars + ShopConfig.VipStarBonus)
	end
	local gain = GameConfig.Reviews.ReputationByStars[stars]
	if type(perks) == "table" and perks.reputationX2 == true then
		gain *= ShopConfig.ReputationMultiplier
	end
	state.customerOrders[tostring(order.orderNumber)] = nil
	state.reputation += gain
	state.loadedOrders += 1
	Reviews.record(state, stars)
	BusinessState.record(state, "OrderLoaded", 0)
	-- CM2-NET4 R1: an electrically netted tree pays a bonus on its base sale price, never
	-- multiplied by storm, Golden Till or Cash Rush; the order is gone, so it pays once.
	local netBonus = 0
	if order.netMethod == "electric" then
		netBonus = math.floor(order.salePrice * GameConfig.Netting.ElectricSaleBonus)
		if netBonus > 0 then
			state.cash += netBonus
			state.revenue += netBonus
			SalesStats.noteRevenue(state, netBonus) -- CM2-35a
			BusinessState.record(state, "NetBonus", netBonus)
		end
	end
	Tutorial.advance(state, "Loaded") -- CM2-TUT5
	return {
		orderNumber = order.orderNumber,
		reputationGain = gain,
		stars = stars,
		textKey = Reviews.textKeyFor(stars, order.queueSeconds, pickup),
		netBonus = netBonus, -- CM2-NET4
	}
end

-- CM2-BUS: a bus passenger's carless sale reviews at once: stars from its queue time (clamped as in
-- createFromSale), reputation, loadedOrders and the review as for a loaded order; no order is made.
-- Returns the review.
function CustomerOrderService.completeCarless(state, sale, timestamp: number, queueSeconds: number?, perks: any?)
	local queued = 0
	if
		type(queueSeconds) == "number"
		and queueSeconds == queueSeconds
		and queueSeconds ~= math.huge
		and queueSeconds ~= -math.huge
	then
		queued = math.clamp(math.floor(queueSeconds), 0, GameConfig.Reviews.MaxQueueSeconds)
	end
	return complete(state, {
		orderNumber = 0,
		soldAt = timestamp,
		queueSeconds = queued,
		salePrice = sale.salePrice,
	}, timestamp, perks)
end

-- Completes an order only for the carrying player at the car with the same number.
function CustomerOrderService.load(
	state,
	userId: number,
	orderNumber: number,
	carNumber: number,
	timestamp: number,
	perks: any?
)
	local order = find(state, orderNumber)
	if not order then
		return false, "UnknownOrder"
	end
	if order.carriedBy ~= userId then
		return false, "NotCarrying"
	end
	if carNumber ~= orderNumber then
		return false, "WrongCar"
	end
	if order.netStage ~= "netted" then
		return false, "NotNetted"
	end
	return true, complete(state, order, timestamp, perks)
end

-- Customers whose patience ran out drive off unhappy; the paid sale stays booked. Each leaves
-- a one-star review (CM2-G15), appended to reviews when the caller passes a list.
function CustomerOrderService.expire(state, timestamp: number, reviews: { any }?): number
	local expired = 0
	for _, order in ipairs(sortedOrders(state)) do
		-- CM2-NET4: a tree in the input rack or the machine is never given up on
		if order.expiresAt <= timestamp and order.netStage ~= "queued" and order.netStage ~= "netting" then
			state.customerOrders[tostring(order.orderNumber)] = nil
			local before = state.reputation
			state.reputation = math.max(0, state.reputation - GameConfig.Customers.MissedPickupReputationPenalty)
			state.missedPickups += 1
			Reviews.record(state, 1)
			BusinessState.record(state, "PickupMissed", 0)
			if reviews ~= nil then
				table.insert(reviews, {
					orderNumber = order.orderNumber,
					stars = 1,
					textKey = "reviewNoTree",
					reputationGain = -(before - state.reputation),
				})
			end
			expired += 1
		end
	end
	if expired > 0 then
		Tutorial.reconcile(state) -- CM2-TUT5: the tutorial order is gone, serve the next customer
	end
	return expired
end

-- Client-safe projection for HUD and world visuals.
function CustomerOrderService.summary(state, claims)
	local orders = {}
	local unnetted = false
	-- CM2-NET4: rack stage and slot of each order
	local lists = ElectricNetting.lists(state)
	local slots = {}
	for index, order in ipairs(lists.input) do
		slots[order.orderNumber] = index
	end
	for index, order in ipairs(lists.output) do
		slots[order.orderNumber] = index
	end
	for _, order in ipairs(sortedOrders(state)) do
		local stage = ElectricNetting.stageOf(order)
		table.insert(orders, {
			orderNumber = order.orderNumber,
			speciesId = order.speciesId,
			sizeId = order.sizeId,
			heightTenths = order.heightTenths,
			parkingSpace = order.parkingSpace,
			expiresAt = order.expiresAt,
			carried = order.carriedBy ~= nil,
			salePrice = order.salePrice,
			stormMultiplier = order.stormMultiplier or 1,
			netted = order.netStage == "netted",
			-- CM2-NET4
			stage = stage,
			slot = slots[order.orderNumber],
			cycleStart = if stage == "machine" then order.netStartedAt else nil,
		})
		if order.netStage ~= "netted" then
			unnetted = true
		end
	end
	local onboarding = state.onboarding
	return {
		orders = orders,
		parkingSpaces = CustomerOrderService.parkingSpaces(state),
		activeCustomers = CustomerOrderService.activeCustomers(state, claims),
		loadedOrders = state.loadedOrders,
		missedPickups = state.missedPickups,
		drivePastCustomers = state.drivePastCustomers,
		-- CM2-NET1: the machine's arrow shows until the first tree is netted
		netHint = type(onboarding) == "table" and onboarding.netHintDone == false and unnetted,
		electric = ElectricNetting.owned(state), -- CM2-NET4
	}
end

return CustomerOrderService
