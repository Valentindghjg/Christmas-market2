--!strict
-- CM2-SHOPAPPEAL-c (docs/plans/CM2-SHOPAPPEAL-c.md): which granted products the server-wide purchase
-- toast announces, and which follow-up action the buyer's celebration card offers. Pure rules.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))

local SocialToast = {}

-- Whether a granted product is announced to the server (ShopConfig.SocialToast.categories).
function SocialToast.toastable(product: ShopConfig.Product?): boolean
	if product == nil then
		return false
	end
	return table.find(ShopConfig.SocialToast.categories, product.category) ~= nil
end

-- The celebration action: "Place" with the decor id (nil for a decor set), "Order" with the tree
-- species, or nil, nil (passes and everything else).
function SocialToast.action(product: ShopConfig.Product): (string?, string?)
	local grant = product.grant
	if grant == nil then
		return nil, nil
	end
	if product.category == "PremiumDecor" and type(grant.decor) == "string" then
		return "Place", grant.decor
	end
	if grant.decorSet ~= nil then
		return "Place", nil
	end
	if type(grant.species) == "string" then
		return "Order", grant.species
	end
	return nil, nil
end

-- Amendment 1: what "Place it now" does with the client's crate. "Place" when the crate lists the item
-- with count > 0 and has room; "Refresh" once (a stale summary) when an item was asked for; else "Open".
function SocialToast.placeChoice(
	crate: { items: { any }, placed: number, max: number }?,
	itemId: string?,
	refreshed: boolean
): string
	if itemId ~= nil and crate ~= nil and crate.placed < crate.max then
		for _, item in ipairs(crate.items) do
			if item.id == itemId and item.count > 0 then
				return "Place"
			end
		end
	end
	if not refreshed and itemId ~= nil then
		return "Refresh"
	end
	return "Open"
end

return SocialToast
