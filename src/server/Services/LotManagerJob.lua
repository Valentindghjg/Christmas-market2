--!strict
-- CM2-G9c: the Lot Manager's cart rule (docs/plans/CM2-G9c.md), pure. While the bays and the
-- open orders hold fewer than ReorderBelowTrees trees it names the supplier's recommended cart;
-- otherwise it names why it does not order. CompanyStaff.staffOrderTrees places the cart.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BusinessState = require(Shared:WaitForChild("BusinessState"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local SupplierStockService = require(script.Parent:WaitForChild("SupplierStockService"))

local Job = GameConfig.LotManagerJob

local LotManagerJob = {}

-- The cart lines to order, or nil and a reason code.
function LotManagerJob.cart(state): ({ any }?, string?)
	local hired = state.staff.LotManager
	if not (type(hired) == "number" and hired >= 1) then
		return nil, "NotHired"
	end
	if BusinessState.openOrderCount(state) >= GameConfig.MaxOpenOrders then
		return nil, "TooManyOpenOrders"
	end
	if BusinessState.storageUsed(state) >= Job.ReorderBelowTrees then
		return nil, "Stocked"
	end
	local recommendation = SupplierStockService.recommend(state)
	if recommendation.quantity == 0 then
		return nil, recommendation.reason
	end
	return recommendation.lines, nil
end

return LotManagerJob
