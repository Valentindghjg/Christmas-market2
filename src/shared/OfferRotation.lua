--!strict
-- Rotating offer popup (CM2-OFFERPOP): pure gate, candidate list, rotation and icon choice.
-- The client UI (src/client/OfferPopup.client.lua) owns the timer and the Roblox calls.
local ShopConfig = require(script.Parent.ShopConfig)

local OfferRotation = {}

export type GateState = {
	companyReady: boolean,
	hasPlot: boolean,
	tutorialStep: unknown,
	modal: string?,
	baseLayer: boolean,
	computerOpen: boolean,
	modeBar: boolean, -- CM2-SHOPAPPEAL-a: a mode bar (layout, decor place, stocking, break area) shows
	afterTutorial: boolean?, -- CM2-AUDITFIX1a: the post-tutorial sequence still runs (PostTutorial)
	toastOpen: boolean?, -- CM2-AUDITFIX1a: the centre toast shows
}

-- Why a slot does not show an offer, or "Show". The first reason in this order wins.
function OfferRotation.gate(s: GateState): string
	if not s.companyReady then
		return "NotReady"
	end
	if not s.hasPlot then
		return "NoLot"
	end
	if s.tutorialStep ~= "Done" and s.tutorialStep ~= "Skipped" then
		return "Tutorial"
	end
	if s.afterTutorial == true then
		return "AfterTutorial"
	end
	if s.modal ~= nil then
		return "Modal"
	end
	if s.baseLayer then
		return "BaseLayer"
	end
	if s.computerOpen then
		return "Computer"
	end
	if s.modeBar then
		return "Mode"
	end
	if s.toastOpen == true then
		return "Toast"
	end
	return "Show"
end

-- Keys of the products worth offering, in `products` order: a real ID, ready, and "Buy" in the server catalog.
function OfferRotation.candidates(products: { ShopConfig.Product }, catalog: { any }?): { string }
	local keys: { string } = {}
	if type(catalog) ~= "table" then
		return keys
	end
	local buyable: { [string]: boolean } = {}
	for _, entry in ipairs(catalog) do
		if type(entry) == "table" and type(entry.key) == "string" and entry.state == "Buy" then
			buyable[entry.key] = true
		end
	end
	for _, product in ipairs(products) do
		if
			product.category ~= "VipGuest" -- CM2-VIP: bought only at the VIP's prompt
			and type(product.id) == "number"
			and product.id > 0
			and product.ready
			and buyable[product.key]
		then
			table.insert(keys, product.key)
		end
	end
	return keys
end

-- The key after `lastKey` (wrapping); the first one when `lastKey` is nil or not in the list; nil when empty.
function OfferRotation.nextKey(candidates: { string }, lastKey: string?): string?
	if #candidates == 0 then
		return nil
	end
	local index = if lastKey ~= nil then table.find(candidates, lastKey) else nil
	if index == nil then
		return candidates[1]
	end
	return candidates[index % #candidates + 1]
end

-- PROVISIONAL: no product art exists, so the badge shows the icon of the product's category.
local ICONS: { [string]: string } = {
	Starter = "gift",
	Passes = "shop",
	Cash = "cash",
	Boosts = "clock",
}

function OfferRotation.icon(category: string): string
	return ICONS[category] or "shop"
end

return OfferRotation
