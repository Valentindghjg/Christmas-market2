--!strict
-- Cash decor shop of the company service (CM2-DECO1, docs/plans/CM2-DECO1.md): a mixin that
-- CompanyStateService installs. Decor.Buy runs inside _dispatch (idempotency, members and limits
-- come from handle); price and cap come only from GameConfig, the on-sale gate from
-- shared/DecorShop.lua (switch AND model, R1). Bought items land in the save's decorInventory.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary"))
local BusinessState = require(Shared:WaitForChild("BusinessState"))
local DecorShop = require(Shared:WaitForChild("DecorShop"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local CompanyDecor = {}

-- One validated Decor.Buy of `id`. Every check runs before the first change; a not-on-sale id
-- is refused as UnknownItem (R3).
function CompanyDecor.buy(state, id: unknown, onSale: boolean): (boolean, any)
	local item = DecorShop.item(id)
	if item == nil or not onSale then
		return false, "UnknownItem"
	end
	local count = state.decorInventory[item.id] or 0
	if count >= GameConfig.Advent.DecorMaxCount then
		return false, "DecorFull"
	end
	local price = item.price
	if state.cash < price then
		return false, "InsufficientFunds"
	end
	state.cash -= price
	state.spent += price
	BusinessState.record(state, "DecorPurchase", -price)
	state.decorInventory[item.id] = count + 1
	return true, { itemId = item.id, price = price, count = count + 1, cash = state.cash }
end

-- The on-sale items of the current season (price order) with the save's crate count.
-- CM2-SEASON2-c: an off-season id is not on sale, so Decor.Buy refuses it as UnknownItem.
function CompanyDecor.view(
	state,
	isOnSale: (id: string) -> boolean
): { items: { { id: string, price: number, count: number } } }
	local items = {}
	for _, item in ipairs(DecorShop.seasonItems()) do
		if isOnSale(item.id) then
			table.insert(items, { id = item.id, price = item.price, count = state.decorInventory[item.id] or 0 })
		end
	end
	return { items = items }
end

local function artRoot(): Instance?
	if typeof(ReplicatedStorage) ~= "Instance" then
		return nil -- headless fake
	end
	return ArtLibrary.root(ReplicatedStorage)
end

function CompanyDecor.install(CompanyStateService)
	function CompanyStateService:decorOnSale(id: string): boolean
		return DecorShop.isOnSale(id, artRoot(), self._decorGateOverride)
	end

	function CompanyStateService:_buyDecor(state, payload): (boolean, any)
		return CompanyDecor.buy(
			state,
			payload.itemId,
			DecorShop.isItem(payload.itemId) and self:decorOnSale(payload.itemId)
		)
	end

	function CompanyStateService:decorShopView(state)
		return CompanyDecor.view(state, function(id: string): boolean
			return self:decorOnSale(id)
		end)
	end

	-- CM2-DECORECON-b: the save's crate count of one decor id; nil while the session is unavailable.
	function CompanyStateService:decorCrateCount(companyId: string, itemId: string): number?
		if not self:isAvailable(companyId) then
			return nil
		end
		return self._sessions[companyId].state.decorInventory[itemId] or 0
	end

	-- Studio test instrument only (StudioTestService decorGate): true/false forces the gate;
	-- nil restores config + art.
	function CompanyStateService:setDecorGateForTest(open: boolean?)
		self._decorGateOverride = open
	end
end

return CompanyDecor
