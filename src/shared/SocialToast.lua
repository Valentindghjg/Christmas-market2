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

return SocialToast
