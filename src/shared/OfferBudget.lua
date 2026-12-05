--!strict
-- Offer budget (CM2-SHOPAPPEAL-a, docs/plans/CM2-SHOPAPPEAL-a.md): the pure per-session rules of the Robux
-- offer popup. An offer comes at a moment of need (a trigger), at most one per budgetSeconds across all
-- sources; the rotation only fills gaps. "Not now" mutes a trigger for the session; Starter and OrderList
-- show once per session; no offer within afterPurchaseSeconds of a purchase. Server triggers need a moment
-- the server noted within pendingSeconds. No save field: a session lives only while the player is here.
local ShopConfig = require(script.Parent.ShopConfig)
local OfferRotation = require(script.Parent.OfferRotation)
local ShopView = require(script.Parent.ShopView)

local OfferBudget = {}

export type Session = {
	lastShownAt: number?,
	lastPurchaseAt: number?,
	muted: { [string]: boolean },
	pending: { [string]: number },
	once: { [string]: boolean },
	rotationKey: string?,
}

local SERVER_TRIGGERS: { [string]: boolean } = { Shortfall = true, Busy = true, Tired = true, Starter = true }
local ONCE_TRIGGERS: { [string]: boolean } = { Starter = true, OrderList = true }

function OfferBudget.new(): Session
	return { muted = {}, pending = {}, once = {} }
end

-- A trigger only the server notes (a game moment it saw).
function OfferBudget.isServerTrigger(trigger: unknown): boolean
	return type(trigger) == "string" and SERVER_TRIGGERS[trigger] == true
end

-- A trigger of ShopConfig.Offer.triggers.
function OfferBudget.isTrigger(trigger: unknown): boolean
	return type(trigger) == "string" and table.find(ShopConfig.Offer.triggers, trigger) ~= nil
end

-- Why an offer for `trigger` may not show at `now`, or nil. The first failing reason in this order wins.
function OfferBudget.allow(s: Session, trigger: string, now: number, cfg: any): string?
	if s.muted[trigger] == true then
		return "OfferMuted"
	end
	if s.once[trigger] == true then
		return "OfferOnce"
	end
	if OfferBudget.isServerTrigger(trigger) then
		local notedAt = s.pending[trigger]
		if notedAt == nil or now - notedAt > cfg.pendingSeconds then
			return "OfferNoMoment"
		end
	end
	local purchasedAt = s.lastPurchaseAt
	if purchasedAt ~= nil and now - purchasedAt < cfg.afterPurchaseSeconds then
		return "OfferAfterPurchase"
	end
	local shownAt = s.lastShownAt
	local window = if trigger == "Rotation" then cfg.rotationSeconds else cfg.budgetSeconds
	if shownAt ~= nil and now - shownAt < window then
		return "OfferBudget"
	end
	return nil
end

-- Notes a server moment: true (and the moment pending) unless the trigger is muted or done for the session
-- or a moment younger than pendingSeconds is already pending (debounce).
function OfferBudget.note(s: Session, trigger: string, now: number, cfg: any): boolean
	if OfferBudget.allow(s, trigger, now, cfg) ~= "OfferNoMoment" then
		return false
	end
	local notedAt = s.pending[trigger]
	if notedAt ~= nil and now - notedAt < cfg.pendingSeconds then
		return false
	end
	s.pending[trigger] = now
	return true
end

-- An offer for `trigger` (product `key`) was handed to the client at `now`.
function OfferBudget.markShown(s: Session, trigger: string, key: string, now: number)
	s.lastShownAt = now
	s.pending[trigger] = nil
	if ONCE_TRIGGERS[trigger] then
		s.once[trigger] = true
	end
	if trigger == "Rotation" then
		s.rotationKey = key
	end
end

-- "Not now": no more offers for `trigger` this session.
function OfferBudget.mute(s: Session, trigger: string)
	s.muted[trigger] = true
end

function OfferBudget.notePurchase(s: Session, now: number)
	s.lastPurchaseAt = now
end

local function offerableKey(key: string?, offerable: (string) -> boolean): string?
	if key ~= nil and offerable(key) then
		return key
	end
	return nil
end

-- Amendment 1: the HQ level picks the pack (shortfallByHq; beyond the table the "Best value" pack); when that
-- is not offerable, the first offerable Cash product in config order. A level below 1 counts as level 1.
local function pickShortfall(products: { ShopConfig.Product }, offerable: (string) -> boolean, hqLevel: number): string?
	local byHq = ShopConfig.Offer.shortfallByHq
	local level = math.max(1, hqLevel)
	local want = byHq[level]
	if want == nil then
		want = ShopView.bestValueKey(products)
	end
	local picked = offerableKey(want, offerable)
	if picked ~= nil then
		return picked
	end
	for _, product in ipairs(products) do
		if product.category == "Cash" and offerable(product.key) then
			return product.key
		end
	end
	return nil
end

-- The product an offer for `trigger` shows, only among offerable keys; nil when none fits.
function OfferBudget.pick(
	trigger: string,
	products: { ShopConfig.Product },
	offerable: (string) -> boolean,
	hqLevel: number,
	rotationKey: string?
): string?
	if trigger == "Shortfall" then
		return pickShortfall(products, offerable, hqLevel)
	elseif trigger == "Busy" then
		return offerableKey("BoostCashX2", offerable)
	elseif trigger == "Tired" then
		return offerableKey("BoostRested", offerable)
	elseif trigger == "Starter" then
		return offerableKey("StarterPack", offerable)
	elseif trigger == "OrderList" then
		for _, product in ipairs(products) do
			local grant = product.grant
			if grant ~= nil and type(grant.species) == "string" and offerable(product.key) then
				return product.key
			end
		end
		return nil
	elseif trigger == "Rotation" then
		local keys: { string } = {}
		for _, product in ipairs(products) do
			if product.category ~= "VipGuest" and offerable(product.key) then
				table.insert(keys, product.key)
			end
		end
		return OfferRotation.nextKey(keys, rotationKey)
	end
	return nil
end

return OfferBudget
