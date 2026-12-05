--!strict
-- Robux shop products (CM2-46a, docs/archive/plans/CM2-46a.md; PRODUCT_SPEC 2026-11-21 "Monetization
-- and events", REFERENCE_GAME_LIVE_TEST §7). Pure data plus lookups.
-- Every `id` is 0: the owner creates the passes and developer products on Roblox and enters
-- their IDs here later. A product with id 0 or `ready = false` is never prompted. Prices are
-- the OBSERVED Robux prices of the reference, except StarterPack, the 5 Cash products and BoostCashX2
-- (lowered, OWNER DECIDED 2026-12-04, CM2-PRICES). No product grants a random reward (paid random
-- items only from version 2).
local ShopConfig = {}

export type Grant = {
	cash: number?,
	reputation: number?,
	boostSeconds: number?,
	rested: boolean?,
	vipGuest: number?, -- CM2-VIP: one paid VIP guest
	species: string?, -- CM2-V2-SPT: a special tree species the per-player unlock lets the buyer's saves order
	decor: string?, -- CM2-DECORECON-b: one premium decor id into the save's decor crate
	decorSet: { { id: string, count: number } }?, -- CM2-EVENTROBUX: event decor into the crate
}

export type Product = {
	key: string,
	category: string,
	kind: string, -- "Pass" or "Product"
	id: number,
	price: number,
	ready: boolean,
	perPlayer: boolean,
	perk: string?, -- passes only
	grant: Grant?, -- products only; {} = owned count only
}

-- Display order of the shop tabs.
ShopConfig.Categories = { "Starter", "Passes", "Cash", "Boosts", "SpecialTrees", "Event", "PremiumDecor" }

-- The pass perks a save can have (MonetizationService ORs them over its players).
ShopConfig.PerkFields = { "cashX2", "reputationX2", "instantDelivery", "vip" }

local function pass(key: string, price: number, perk: string): Product
	return {
		key = key,
		category = "Passes",
		kind = "Pass",
		id = 0,
		price = price,
		ready = true,
		perPlayer = false,
		perk = perk,
	}
end

local function product(
	key: string,
	category: string,
	price: number,
	ready: boolean,
	perPlayer: boolean,
	grant: Grant
): Product
	return {
		key = key,
		category = category,
		kind = "Product",
		id = 0,
		price = price,
		ready = ready,
		perPlayer = perPlayer,
		grant = grant,
	}
end

-- `ready = false`: the target system does not exist yet; "Coming soon", never prompted. A stray
-- receipt only stores the owned count. Special trees (CM2-V2-SPT), premium decor (CM2-DECORECON-b)
-- and the Event items (CM2-EVENTROBUX) wait only for their IDs: ready once the ID is set (below).
-- The event tree IDs are entered only after their CM2-EVENTROBUX-m models are uploaded.
ShopConfig.Products = {
	product("StarterPack", "Starter", 49, true, true, { cash = 20000, reputation = 750 }),
	pass("PassCashX2", 99, "cashX2"),
	pass("PassReputationX2", 79, "reputationX2"),
	pass("PassInstantDelivery", 149, "instantDelivery"),
	pass("PassVip", 199, "vip"),
	product("CashPinecone", "Cash", 19, true, false, { cash = 1200 }),
	product("CashSleigh", "Cash", 79, true, false, { cash = 5000 }),
	product("CashCabin", "Cash", 199, true, false, { cash = 13000 }),
	product("CashVillage", "Cash", 499, true, false, { cash = 34000 }),
	product("CashMountain", "Cash", 699, true, false, { cash = 90000 }),
	product("BoostCashX2", "Boosts", 9, true, false, { boostSeconds = 1800 }),
	product("BoostRested", "Boosts", 5, true, false, { rested = true }),
	product("TreeFrostcrown", "SpecialTrees", 149, false, true, { species = "FrostcrownFir" }),
	product("TreeHollyberry", "SpecialTrees", 149, false, true, { species = "HollyberrySpruce" }),
	product("EventTreeCandlelight", "Event", 199, false, true, { species = "CandlelightFir" }),
	product("EventTreeStarlight", "Event", 199, false, true, { species = "StarlightSpruce" }),
	product("EventTreeSnowberry", "Event", 199, false, true, { species = "SnowberryPine" }),
	product("EventDecorPack", "Event", 29, false, false, {
		decorSet = {
			{ id = "CandleArch", count = 3 },
			{ id = "CandleLanternPost", count = 3 },
			{ id = "CandleWreathStand", count = 3 },
			{ id = "CandleMiniFir", count = 3 },
			{ id = "CandleStarSled", count = 3 },
		},
	}),
	product("DecorLanternBoardwalk", "PremiumDecor", 49, false, false, { decor = "DecorLanternBoardwalk" }),
	product("DecorFarmTruck", "PremiumDecor", 75, false, false, { decor = "DecorFarmTruck" }),
	product("DecorSnowGlobe", "PremiumDecor", 79, false, false, { decor = "DecorSnowGlobe" }),
	product("DecorWorkshopElf", "PremiumDecor", 79, false, false, { decor = "DecorWorkshopElf" }),
	product("DecorToyTrain", "PremiumDecor", 99, false, false, { decor = "DecorToyTrain" }),
	product("DecorSnowMaker", "PremiumDecor", 99, false, false, { decor = "DecorSnowMaker" }),
	product("DecorFatherChristmas", "PremiumDecor", 99, false, false, { decor = "DecorFatherChristmas" }),
	product("DecorPhotoCorner", "PremiumDecor", 129, false, false, { decor = "DecorPhotoCorner" }),
	product("DecorVillageExpress", "PremiumDecor", 149, false, false, { decor = "DecorVillageExpress" }),
	-- CM2-VIP: bought at the VIP's prompt only; category VipGuest is in no shop tab. ID from PC-39 (CM2-VIPID).
	product("VipGuest", "VipGuest", 5, true, false, { vipGuest = 1 }),
}

-- Roblox IDs of the products the owner created (DECISION_LOG 2026-11-24, PC-8); the rest stay 0.
local CREATED_IDS: { [string]: number } = {
	StarterPack = 3735805319,
	PassCashX2 = 2101828296,
	PassReputationX2 = 2099729097,
	PassInstantDelivery = 2099165138,
	PassVip = 2098973055,
	CashPinecone = 3735805373,
	CashSleigh = 3735805396,
	CashCabin = 3735805416,
	CashVillage = 3735805452,
	CashMountain = 3735805469,
	BoostCashX2 = 3735805526,
	BoostRested = 3735805549,
	VipGuest = 3739643915, -- CM2-VIPID (PC-39)
	TreeFrostcrown = 3740076988, -- CM2-ROBUXID (owner 2026-12-05)
	TreeHollyberry = 3740077120,
	EventTreeCandlelight = 3740077239,
	EventTreeStarlight = 3740077353,
	EventTreeSnowberry = 3740077450,
	EventDecorPack = 3740077550,
	DecorLanternBoardwalk = 3740064093, -- CM2-DECORECON-ID (PC-44)
	DecorFarmTruck = 3740064279,
	DecorSnowGlobe = 3740064413,
	DecorWorkshopElf = 3740064519,
	DecorToyTrain = 3740064611,
	DecorSnowMaker = 3740064789,
	DecorFatherChristmas = 3740064877,
	DecorPhotoCorner = 3740064984,
	DecorVillageExpress = 3740065083,
}
for _, entry in ipairs(ShopConfig.Products) do
	entry.id = CREATED_IDS[entry.key] or 0
	-- CM2-DECORECON-b: premium decor is ready exactly when its ID exists (no ID = "Coming soon").
	if entry.category == "SpecialTrees" or entry.category == "PremiumDecor" or entry.category == "Event" then
		entry.ready = entry.id > 0
	end
end

-- Caps and timings (PROVISIONAL unless marked).
ShopConfig.MaxSaveReceipts = 100
ShopConfig.BoostCapSeconds = 21600
-- CM2-RECEIPTCAP: save bound for Cash Rush; BoostCapSeconds + LedgerPendingCap x 1800; only receipts go over BoostCapSeconds
ShopConfig.BoostHardCapSeconds = 57600
ShopConfig.PassCashMultiplier = 2
ShopConfig.BoostCashMultiplier = 2
ShopConfig.ReputationMultiplier = 2 -- OBSERVED
ShopConfig.VipPriceTolerance = 1.15 -- OBSERVED "up to 15%"
ShopConfig.VipStarBonus = 1
ShopConfig.ReceiptWaitSeconds = 60
ShopConfig.ReceiptPollSeconds = 2
ShopConfig.LedgerDoneCap = 200
ShopConfig.LedgerPendingCap = 20
ShopConfig.BoostTickSeconds = 5
ShopConfig.ShopLimit = { limit = 10, window = 10 }
-- CM2-OFFERPOP (OWNER DECIDED 2026-11-30): one buyable product pops up every 5 minutes for 20 seconds.
-- CM2-SHOPAPPEAL-a: offers come at the moment of need, at most one per budgetSeconds across all sources
-- (240 OWNER DECIDED 2026-12-05); the rotation only fills gaps. The rest is design/PROVISIONAL.
-- Server triggers: Shortfall, Busy, Tired, Starter. Once per session: Starter, OrderList.
-- shortfallByHq: the Shortfall pack per HQ level (index = level; PROVISIONAL, base chat, Amendment 1).
ShopConfig.Offer = {
	intervalSeconds = 300,
	showSeconds = 20,
	budgetSeconds = 240,
	rotationSeconds = 300,
	afterPurchaseSeconds = 60,
	pendingSeconds = 30,
	busyQueue = 6,
	pollSeconds = 10,
	getCashSeconds = 6,
	triggers = { "Shortfall", "Busy", "Tired", "Starter", "OrderList", "Rotation" },
	shortfallByHq = { "CashPinecone", "CashSleigh", "CashCabin" },
}
-- CM2-SHOPAPPEAL-c: the server-wide purchase toast. categories, gapSeconds and showSeconds from the design
-- (OWNER DECIDED scope); the rest PROVISIONAL. Starter, Cash, Boosts and VipGuest are excluded by omission.
ShopConfig.SocialToast = {
	categories = { "PremiumDecor", "SpecialTrees", "Event", "Passes" },
	gapSeconds = 20,
	showSeconds = 4,
	queueMax = 5,
	maxAgeSeconds = 120,
	tickSeconds = 1,
	nameMaxBytes = 32,
}

function ShopConfig.byKey(key: unknown): Product?
	for _, entry in ipairs(ShopConfig.Products) do
		if entry.key == key then
			return entry
		end
	end
	return nil
end

-- A developer product by its Roblox ID; never matches an empty ID (0).
function ShopConfig.byProductId(id: unknown): Product?
	if type(id) ~= "number" or id <= 0 then
		return nil
	end
	for _, entry in ipairs(ShopConfig.Products) do
		if entry.kind == "Product" and entry.id == id then
			return entry
		end
	end
	return nil
end

-- A game pass by its Roblox ID; never matches an empty ID (0).
function ShopConfig.byPassId(id: unknown): Product?
	if type(id) ~= "number" or id <= 0 then
		return nil
	end
	for _, entry in ipairs(ShopConfig.Products) do
		if entry.kind == "Pass" and entry.id == id then
			return entry
		end
	end
	return nil
end

-- The localization keys of a product's name and description (CM2-46b).
function ShopConfig.textKeys(entry: Product): (string, string)
	local descKey
	if entry.category == "Cash" then
		descKey = "shopDescCash"
	elseif entry.category == "SpecialTrees" then
		descKey = "shopDescSpecialTree"
	elseif string.sub(entry.key, 1, 9) == "EventTree" then
		descKey = "shopDescEventTree"
	elseif entry.category == "PremiumDecor" then
		descKey = "shopDescPremiumDecor"
	else
		descKey = "shopDesc" .. entry.key
	end
	return "shopName" .. entry.key, descKey
end

-- A product key: a letter, then letters or digits, at most 32 bytes.
function ShopConfig.isKey(value: unknown): boolean
	return type(value) == "string" and #value <= 32 and string.match(value, "^%a%w*$") ~= nil
end

return ShopConfig
