--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BusinessState = require(Shared:WaitForChild("BusinessState"))
local GameConfig = require(Shared:WaitForChild("GameConfig")) -- CM2-VIP
local CustomerProfile = require(Shared:WaitForChild("CustomerProfile"))
local CustomerSelection = require(Shared:WaitForChild("CustomerSelection"))
local EventVip = require(Shared:WaitForChild("EventVip")) -- CM2-EVENTVIP
local Progression = require(Shared:WaitForChild("Progression")) -- CM2-G9d
local Purchases = require(Shared:WaitForChild("Purchases")) -- CM2-VIP
local SalesStats = require(Shared:WaitForChild("SalesStats")) -- CM2-35a
local Tutorial = require(Shared:WaitForChild("Tutorial"))
local CustomerService = require(script.Parent:WaitForChild("CustomerService"))
local CustomerOrderService = require(script.Parent:WaitForChild("CustomerOrderService"))

local CustomerSimulationService = {}

-- A deterministic server visit reserves at most one eligible tree; callers own scheduling.
-- A customer only arrives when a parking space is free (callers check freeParking).
-- options (CM2-N1): duration replaces the profile's patience as the reservation length and
-- customerId replaces the profile ID as the reservation owner (a walking NPC's visit ID).
-- priceTolerance (CM2-46a, Evergreen VIP) lets the customer pay that much over its budget.
-- guaranteed (CM2-SALE1) picks with `CustomerSelection.chooseGuaranteed`.
function CustomerSimulationService.beginVisit(
	state,
	customerNumber: number,
	timestamp: number,
	roll: number,
	options: {
		duration: number?,
		customerId: string?,
		priceTolerance: number?,
		guaranteed: boolean?,
	}?
)
	if type(roll) ~= "number" or roll < 0 or roll > 1 then
		return false, "InvalidRoll"
	end
	state.customerVisits += 1
	local profile = CustomerProfile.create(customerNumber, Progression.hqLevel(state))
	if not profile then
		state.abandonedCustomers += 1
		return false, "InvalidCustomer"
	end
	local candidate = if options ~= nil and options.guaranteed == true
		then CustomerSelection.chooseGuaranteed(state)
		else CustomerSelection.choose(state, profile, if options ~= nil then options.priceTolerance else nil)
	if not candidate then
		state.abandonedCustomers += 1
		return false, "NoEligibleStock"
	end
	if roll > candidate.conversionScore then
		state.abandonedCustomers += 1
		return false, "NoConversion"
	end
	local duration = if options ~= nil and options.duration ~= nil then options.duration else profile.patienceSeconds
	local customerId = if options ~= nil and options.customerId ~= nil then options.customerId else profile.id
	local reserved, reservation = CustomerService.reserve(state, candidate.placementId, customerId, timestamp, duration)
	if not reserved then
		state.abandonedCustomers += 1
		return false, reservation
	end
	return true,
		{
			customerId = customerId,
			placementId = candidate.placementId,
			salePrice = candidate.salePrice,
			expiresAt = reservation.expiresAt,
		}
end

-- Settles the sale, then leaves the customer waiting at the car for the tree.
-- parkingSpace and claims (CM2-N1): the walking customer's car keeps its space, and runtime
-- parking claims are skipped when the order needs a free one. queueSeconds (CM2-G15) is the
-- walking customer's queue time for the review. cashMultiplier (CM2-46a, Golden Till and Cash
-- Rush) pays salePrice x storm x (multiplier - 1) on top; the bonus counts as revenue too.
-- stormMultiplier (CM2-STORM, an integer 2..10 during a snowstorm, else 1) pays salePrice x
-- (storm - 1) as stormBonus; the storm multiplies with the cash multiplier. Quest progress and the
-- order's salePrice stay the base price.
-- vip (CM2-VIP): a paid VIP guest uses one pending VIP (Purchases.consumeVip) and pays salePrice x
-- (PriceMultiplier - 1) as vipBonus; he ignores the storm and the cash multiplier applies on the
-- 10x price. Nothing pending: a normal sale.
-- eventMultiplier (CM2-EVENTVIP, VIP Night: an integer 2..10 inside the window, else 1 or nil):
-- every other sale is a VIP sale without using a pending VIP; it pays salePrice x
-- (eventMultiplier - 1) as vipBonus (sale.eventVip), ignores the storm, and the cash multiplier
-- applies on that price. A paid VIP in the window still uses one pending VIP and pays 10x.
-- An invalid eventMultiplier is a normal sale.
function CustomerSimulationService.completeVisit(
	state,
	visit,
	timestamp: number,
	parkingSpace: number?,
	claims,
	queueSeconds: number?,
	cashMultiplier: number?,
	stormMultiplier: number?,
	vip: boolean?,
	eventMultiplier: number?
)
	if type(visit) ~= "table" or type(visit.placementId) ~= "string" or type(visit.customerId) ~= "string" then
		return false, "InvalidVisit"
	end
	local sold, sale = CustomerService.completeReservedSale(state, visit.placementId, visit.customerId, timestamp)
	if not sold then
		return false, sale
	end
	local storm = 1
	local vipPaid = vip == true and Purchases.consumeVip(state)
	local eventPaid = not vipPaid and EventVip.validMultiplier(eventMultiplier)
	if
		not vipPaid
		and not eventPaid
		and type(stormMultiplier) == "number"
		and stormMultiplier >= 2
		and stormMultiplier <= 10
		and math.floor(stormMultiplier) == stormMultiplier
	then
		storm = stormMultiplier
	end
	sale.stormMultiplier = storm
	if storm > 1 then
		local stormBonus = sale.salePrice * (storm - 1)
		state.cash += stormBonus
		state.revenue += stormBonus
		SalesStats.noteRevenue(state, stormBonus) -- CM2-35a
		sale.stormBonus = stormBonus
		BusinessState.record(state, "StormBonus", stormBonus)
	end
	local paidPrice = sale.salePrice * storm
	if vipPaid or eventPaid then
		local multiplier = if vipPaid then GameConfig.VipGuest.PriceMultiplier else eventMultiplier :: number
		local vipBonus = sale.salePrice * (multiplier - 1)
		state.cash += vipBonus
		state.revenue += vipBonus
		SalesStats.noteRevenue(state, vipBonus)
		BusinessState.record(state, "VipBonus", vipBonus)
		sale.vipBonus = vipBonus
		sale.vip = true
		if eventPaid then
			sale.eventVip = true
		end
		paidPrice = sale.salePrice * multiplier
	end
	if type(cashMultiplier) == "number" and cashMultiplier > 1 and cashMultiplier ~= math.huge then
		local bonus = math.floor(paidPrice * (cashMultiplier - 1))
		state.cash += bonus
		state.revenue += bonus
		if bonus > 0 then
			SalesStats.noteRevenue(state, bonus) -- CM2-35a
		end
		sale.bonus = bonus
		BusinessState.record(state, "SaleBonus", bonus)
	end
	if visit.carless == true then
		-- CM2-BUS: a bus passenger takes the tree on foot: no order, the review at once.
		sale.order = nil
		sale.review = CustomerOrderService.completeCarless(state, sale, timestamp, queueSeconds, visit.perks)
	else
		local _, order = CustomerOrderService.createFromSale(state, sale, timestamp, parkingSpace, claims, queueSeconds)
		sale.order = order
	end
	Tutorial.advance(state, "Sold")
	if type(sale.order) ~= "table" then
		-- CM2-TUT5: a carless sale or a failed order has nothing to net or load
		Tutorial.advance(state, "Loaded")
	end
	return true, sale
end

return CustomerSimulationService
