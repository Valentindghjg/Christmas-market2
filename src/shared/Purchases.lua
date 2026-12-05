--!strict
-- Robux purchases recorded in a company save (CM2-46a, schema 17). Pure logic over a company
-- record: `purchases = { receipts, owned, boosts }`.
-- receipts: the purchase IDs this save received, oldest first, written in the same record as
-- their grant, so a replayed receipt never grants twice. owned: count per product key.
-- boosts.CashX2: seconds of the Cash Rush boost left (counts down only while loaded).
local DecorShop = require(script.Parent.DecorShop) -- CM2-DECORECON-b; requires only ArtLibrary, GameConfig
local EventConfig = require(script.Parent.EventConfig) -- CM2-EVENTROBUX; requires nothing
local GameConfig = require(script.Parent.GameConfig)
local Rebirth = require(script.Parent.Rebirth) -- CM2-REBIRTH
local ShopConfig = require(script.Parent.ShopConfig)

local Purchases = {}

local MAX_OWNED = 10000
local MAX_PURCHASE_ID_BYTES = 64

-- CM2-SAVETOLERANT: the boost keys this build knows; any other key is held (SaveTolerance).
Purchases.BOOST_KEYS = { CashX2 = true }

Purchases.NO_PERKS = table.freeze({
	cashX2 = false,
	reputationX2 = false,
	instantDelivery = false,
	vip = false,
})

local function isFiniteInteger(value: unknown): boolean
	return type(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and value == math.floor(value)
end

-- A proper array: keys exactly 1..n. Returns n, or nil when the table is not an array.
local function arrayLength(value: { [any]: any }): number?
	local entries = 0
	local maxKey = 0
	for key in pairs(value) do
		if not isFiniteInteger(key) or key < 1 then
			return nil
		end
		entries += 1
		if key > maxKey then
			maxKey = key
		end
	end
	if maxKey ~= entries then
		return nil
	end
	return entries
end

local function isPurchaseId(value: unknown): boolean
	return type(value) == "string" and #value >= 1 and #value <= MAX_PURCHASE_ID_BYTES
end

function Purchases.new()
	return { receipts = {}, owned = {}, boosts = { CashX2 = 0 } }
end

function Purchases.isValid(state: any): boolean
	local purchases = if type(state) == "table" then state.purchases else nil
	if type(purchases) ~= "table" then
		return false
	end
	local receipts = purchases.receipts
	if type(receipts) ~= "table" then
		return false
	end
	local length = arrayLength(receipts)
	if length == nil or length > ShopConfig.MaxSaveReceipts then
		return false
	end
	for _, purchaseId in ipairs(receipts) do
		if not isPurchaseId(purchaseId) then
			return false
		end
	end
	if type(purchases.owned) ~= "table" then
		return false
	end
	for key, count in pairs(purchases.owned) do
		if not ShopConfig.isKey(key) or not isFiniteInteger(count) or count < 1 or count > MAX_OWNED then
			return false
		end
	end
	local boosts = purchases.boosts
	if type(boosts) ~= "table" then
		return false
	end
	for key in pairs(boosts) do
		if Purchases.BOOST_KEYS[key] == nil then
			return false
		end
	end
	local cashX2 = boosts.CashX2
	if not (isFiniteInteger(cashX2) and cashX2 >= 0 and cashX2 <= ShopConfig.BoostHardCapSeconds) then
		return false
	end
	-- CM2-VIP: paid VIP guests not yet served; optional (nil = 0), no schema bump.
	local vipGuests = purchases.vipGuests
	return vipGuests == nil
		or (isFiniteInteger(vipGuests) and vipGuests >= 0 and vipGuests <= GameConfig.VipGuest.PendingCap)
end

-- Config limits can shrink between builds; trim instead of locking the player out.
function Purchases.normalize(state: any)
	local purchases = if type(state) == "table" then state.purchases else nil
	if type(purchases) ~= "table" then
		return
	end
	local receipts = purchases.receipts
	if type(receipts) == "table" then
		while #receipts > ShopConfig.MaxSaveReceipts do
			table.remove(receipts, 1)
		end
	end
	local boosts = purchases.boosts
	if type(boosts) == "table" and isFiniteInteger(boosts.CashX2) then
		boosts.CashX2 = math.clamp(boosts.CashX2, 0, ShopConfig.BoostHardCapSeconds)
	end
	if isFiniteInteger(purchases.vipGuests) then
		purchases.vipGuests = math.clamp(purchases.vipGuests, 0, GameConfig.VipGuest.PendingCap)
	end
end

function Purchases.hasReceipt(state: any, purchaseId: string): boolean
	for _, received in ipairs(state.purchases.receipts) do
		if received == purchaseId then
			return true
		end
	end
	return false
end

-- CM2-EVENTROBUX: the valid entries of a grant's decor set (crate ids with an integer count in
-- 1..DecorMaxCount); {} when there is none.
local function decorSetOf(grant: ShopConfig.Grant): { { id: string, count: number } }
	local valid = {}
	local set = grant.decorSet
	if type(set) ~= "table" then
		return valid
	end
	for _, entry in ipairs(set) do
		if
			type(entry) == "table"
			and EventConfig.isDecorItem(entry.id)
			and isFiniteInteger(entry.count)
			and entry.count >= 1
			and entry.count <= GameConfig.Advent.DecorMaxCount
		then
			table.insert(valid, { id = entry.id, count = entry.count })
		end
	end
	return valid
end

export type Applied = {
	cash: number,
	reputation: number,
	boostSeconds: number,
	rested: boolean,
	vipGuest: number,
	decor: number, -- CM2-DECORECON-b, CM2-EVENTROBUX: decor items added to the crate in total (0 when none)
}

-- CM2-RECEIPTCAP / CM2-DECORECON-b Amendment 2: false and an error code when the product's full
-- grant would break a save bound; nothing is cut and the receipt stays unprocessed. Boost over
-- BoostHardCapSeconds: "BoostFull"; VIP over PendingCap: "VipFull"; a premium decor whose crate
-- count is at the cap, or a decor set (CM2-EVENTROBUX) with any id over the cap after its count:
-- "DecorFull". One gate before any write; callers check hasReceipt first,
-- so an already granted receipt stays granted.
function Purchases.fits(state: any, product: ShopConfig.Product): (boolean, string?)
	local grant: ShopConfig.Grant = product.grant or {}
	if
		type(grant.boostSeconds) == "number"
		and state.purchases.boosts.CashX2 + grant.boostSeconds > ShopConfig.BoostHardCapSeconds
	then
		return false, "BoostFull"
	end
	if type(grant.vipGuest) == "number" and Purchases.vipPending(state) + 1 > GameConfig.VipGuest.PendingCap then
		return false, "VipFull"
	end
	if type(grant.decor) == "string" and DecorShop.isPremium(grant.decor) then
		local count = state.decorInventory[grant.decor :: string] or 0
		if count >= GameConfig.Advent.DecorMaxCount then
			return false, "DecorFull"
		end
	end
	-- CM2-EVENTROBUX E5: a decor set is refused whole when any id would pass the cap.
	for _, entry in ipairs(decorSetOf(grant)) do
		if (state.decorInventory[entry.id] or 0) + entry.count > GameConfig.Advent.DecorMaxCount then
			return false, "DecorFull"
		end
	end
	return true, nil
end

-- Grants one product into the record and records its receipt. Returns the amounts actually
-- applied. Callers check hasReceipt and fits first (CompanyPurchases.grantPurchase); apply never
-- cuts a grant (CM2-RECEIPTCAP).
function Purchases.apply(state: any, product: ShopConfig.Product, purchaseId: string): Applied
	local purchases = state.purchases
	table.insert(purchases.receipts, purchaseId)
	while #purchases.receipts > ShopConfig.MaxSaveReceipts do
		table.remove(purchases.receipts, 1)
	end
	local count = purchases.owned[product.key]
	purchases.owned[product.key] = math.min((if type(count) == "number" then count else 0) + 1, MAX_OWNED)

	local grant: ShopConfig.Grant = product.grant or {}
	local cash = if type(grant.cash) == "number" then grant.cash else 0
	local reputation = if type(grant.reputation) == "number" then grant.reputation else 0
	state.cash += cash
	Rebirth.notePaidCash(state, cash) -- CM2-REBIRTH RB4: paid cash survives a rebirth
	state.reputation += reputation

	local boostSeconds = 0
	if type(grant.boostSeconds) == "number" then
		local before = purchases.boosts.CashX2
		local after = before + grant.boostSeconds
		purchases.boosts.CashX2 = after
		boostSeconds = after - before
	end

	local rested = grant.rested == true
	if rested then
		for _, role in ipairs(GameConfig.Staff.Roles) do
			state.staffEnergy[role] = GameConfig.Staff.Energy.Max
		end
	end
	-- CM2-VIP: one more paid VIP guest waits to be served; fits keeps it ≤ PendingCap.
	local vipGuest = 0
	if type(grant.vipGuest) == "number" then
		local before = Purchases.vipPending(state)
		local after = before + 1
		purchases.vipGuests = after
		vipGuest = after - before
	end
	-- CM2-DECORECON-b: one premium decor into the save's decor crate (capped like every crate item).
	local decor = 0
	if type(grant.decor) == "string" and DecorShop.isPremium(grant.decor) then
		local id = grant.decor :: string
		local before = state.decorInventory[id] or 0
		local after = math.min(before + 1, GameConfig.Advent.DecorMaxCount)
		state.decorInventory[id] = after
		decor = after - before
	end
	-- CM2-EVENTROBUX E4: a decor set into the save's decor crate; fits keeps every id within the cap.
	for _, entry in ipairs(decorSetOf(grant)) do
		local before = state.decorInventory[entry.id] or 0
		local after = math.min(before + entry.count, GameConfig.Advent.DecorMaxCount)
		state.decorInventory[entry.id] = after
		decor += after - before
	end
	return {
		cash = cash,
		reputation = reputation,
		boostSeconds = boostSeconds,
		rested = rested,
		vipGuest = vipGuest,
		decor = decor,
	}
end

-- CM2-VIP: the paid VIP guests this save still owes the player.
function Purchases.vipPending(state: any): number
	local count = state.purchases.vipGuests
	return if type(count) == "number" then count else 0
end

-- CM2-VIP: uses one pending VIP guest; false when none is pending.
function Purchases.consumeVip(state: any): boolean
	local count = Purchases.vipPending(state)
	if count < 1 then
		return false
	end
	state.purchases.vipGuests = count - 1
	return true
end

-- The Cash Rush boost counts down by whole seconds while the save is loaded.
function Purchases.tick(state: any, seconds: number)
	if not isFiniteInteger(seconds) or seconds <= 0 then
		return
	end
	local boosts = state.purchases.boosts
	boosts.CashX2 = math.max(0, boosts.CashX2 - seconds)
end

-- Sale cash multiplier: Golden Till x2 times Cash Rush x2 (x4 with both, PROVISIONAL) times the
-- rebirth bonus (CM2-REBIRTH RB8, x1.5 .. x6; x24 at the top).
function Purchases.cashMultiplier(state: any, perks: any): number
	local multiplier = 1
	if type(perks) == "table" and perks.cashX2 == true then
		multiplier *= ShopConfig.PassCashMultiplier
	end
	if state.purchases.boosts.CashX2 > 0 then
		multiplier *= ShopConfig.BoostCashMultiplier
	end
	multiplier *= Rebirth.multiplier(state)
	return multiplier
end

return Purchases
