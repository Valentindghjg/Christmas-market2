--!strict
-- Pure view logic of the Robux shop (CM2-SHOPVIS, docs/plans/CM2-SHOPVIS.md): which tabs and items show,
-- the honest value maths (cash per Robux computed from the real grants, never invented), the ribbons,
-- the picture of each product and the card layout numbers. No Roblox objects; ShopPanel draws it.
local ShopConfig = require(script.Parent.ShopConfig)

local ShopView = {}

export type Picture = { art: string?, icon: string, scale: number?, model: string? }
export type Section = { id: string, items: { ShopConfig.Product } }

-- The tab of the products that are not for sale yet.
ShopView.SOON = "Soon"

-- PROVISIONAL numbers (px). Compact values are for phones.
ShopView.Layout = {
	cell = 160,
	compactCell = 128,
	gap = 8,
	maxCols = 3,
	pad = 6,
	picture = 84,
	compactPicture = 44,
	name = 20,
	compactName = 16,
	perk = 32,
	compactPerk = 14,
	heroHeight = 140,
	compactHeroHeight = 110,
	soonCell = 104,
	compactSoonCell = 88,
	soonHeight = 120,
	compactSoonHeight = 100,
	maxViewports = 2,
	turnDegPerSec = 20,
	hoverScale = 1.04,
	hoverSeconds = 0.12,
	shineSeconds = 0.6,
	shineEvery = 4,
	headerHeight = 30,
	compactHeaderHeight = 26,
	jumpSeconds = 0.25,
	-- CM2-OWNEDART: the check badge at the top-right of an owned card's picture.
	ownedBadge = 28,
	compactOwnedBadge = 20,
	ownedBadgeInset = 3,
	-- CM2-SHOPAPPEAL-b: the value line between the perk and the Buy row.
	value = 20,
	compactValue = 16,
}

local ACTION_HEIGHT = 44

-- art: the Batch 6 piece (UiAssets name, absent until the sheet is cut); icon: the UiTheme.ArtIcons fallback.
ShopView.Pictures = {
	StarterPack = { art = "art_shop_starter", icon = "gift" },
	PassCashX2 = { art = "art_pass_cash_x2", icon = "cash" },
	PassReputationX2 = { art = "art_pass_rep_x2", icon = "reputation" },
	PassInstantDelivery = { art = "art_pass_instant", icon = "supplier" },
	PassVip = { art = "art_pass_vip", icon = "emblem" },
	CashPinecone = { art = "art_cash_pinecone", icon = "cash", scale = 0.6 },
	CashSleigh = { art = "art_cash_sleigh", icon = "cash", scale = 0.7 },
	CashCabin = { art = "art_cash_cabin", icon = "cash", scale = 0.8 },
	CashVillage = { art = "art_cash_village", icon = "cash", scale = 0.9 },
	CashMountain = { art = "art_cash_mountain", icon = "cash", scale = 1 },
	BoostCashX2 = { art = "art_boost_cash", icon = "timer" },
	BoostRested = { art = "art_boost_rested", icon = "staffworker" },
	TreeFrostcrown = { icon = "treespruce", model = "Trees/FrostcrownFir/Large" },
	TreeHollyberry = { icon = "treespruce", model = "Trees/HollyberrySpruce/Large" },
	EventTreeCandlelight = { icon = "treespruce", model = "Trees/CandlelightFir/Large" }, -- CM2-EVENTROBUX
	EventTreeStarlight = { icon = "treespruce", model = "Trees/StarlightSpruce/Large" }, -- CM2-EVENTROBUX
	EventTreeSnowberry = { icon = "treespruce", model = "Trees/SnowberryPine/Large" }, -- CM2-EVENTROBUX
} :: { [string]: Picture }

-- CM2-SHOPAPPEAL-b: the products with an owner picture of Batch 17 (docs/art/OWNER_UI_PROMPTS.md), art key
-- "art_product_<Key>"; icon and model stay as the fallback until the picture is ready.
ShopView.ProductArt = {
	"DecorLanternBoardwalk",
	"DecorFarmTruck",
	"DecorSnowGlobe",
	"DecorWorkshopElf",
	"DecorToyTrain",
	"DecorSnowMaker",
	"DecorFatherChristmas",
	"DecorPhotoCorner",
	"DecorVillageExpress",
	"TreeFrostcrown",
	"TreeHollyberry",
	"EventTreeCandlelight",
	"EventTreeStarlight",
	"EventTreeSnowberry",
	"EventDecorPack",
}

local PRODUCT_ART: { [string]: boolean } = {}
for _, key in ipairs(ShopView.ProductArt) do
	PRODUCT_ART[key] = true
end

-- The picture of a product key; the families without an entry fall back to a shared icon. scale is always set.
function ShopView.picture(key: string): Picture
	local art = if PRODUCT_ART[key] then "art_product_" .. key else nil
	local own = ShopView.Pictures[key]
	if own ~= nil then
		return {
			art = art or own.art,
			icon = own.icon,
			scale = own.scale or 1,
			model = own.model,
		}
	end
	local icon = "shop"
	if string.sub(key, 1, 9) == "EventTree" or key == "EventDecorPack" then
		icon = "adventspecial"
	elseif string.sub(key, 1, 5) == "Decor" then
		icon = "decorshop"
	end
	return { art = art, icon = icon, scale = 1 }
end

-- The shop tabs: every category with a product for sale, in ShopConfig order, then Soon if anything is not for sale.
function ShopView.tabs(products: { ShopConfig.Product }): { string }
	local result: { string } = {}
	for _, category in ipairs(ShopConfig.Categories) do
		for _, entry in ipairs(products) do
			if entry.category == category and entry.ready then
				table.insert(result, category)
				break
			end
		end
	end
	for _, entry in ipairs(products) do
		if not entry.ready then
			table.insert(result, ShopView.SOON)
			break
		end
	end
	return result
end

-- The products one tab shows, in catalog order.
function ShopView.items(products: { ShopConfig.Product }, tab: string): { ShopConfig.Product }
	local result: { ShopConfig.Product } = {}
	for _, entry in ipairs(products) do
		if tab == ShopView.SOON then
			if not entry.ready then
				table.insert(result, entry)
			end
		elseif entry.ready and entry.category == tab then
			table.insert(result, entry)
		end
	end
	return result
end

-- The sections of the one scrolling list: one per tab, in tab order (Soon last).
function ShopView.sections(products: { ShopConfig.Product }): { Section }
	local result: { Section } = {}
	for _, id in ipairs(ShopView.tabs(products)) do
		table.insert(result, { id = id, items = ShopView.items(products, id) })
	end
	return result
end

-- The section in view: tops are the canvas-relative header tops in list order, y the scroll position, maxY the
-- largest scroll position; probe is how far below the list top a header still counts as reached.
function ShopView.activeSection(tops: { number }, y: number, maxY: number, probe: number): number
	if #tops == 0 then
		return 1
	end
	if maxY > 0 and y >= maxY - 1 then
		return #tops
	end
	local found = 1
	for index, top in ipairs(tops) do
		if top <= y + probe then
			found = index
		end
	end
	return found
end

-- The scroll position that puts a header at the list top, kept inside the canvas.
function ShopView.jumpTarget(top: number, maxY: number): number
	return math.clamp(math.floor(top), 0, math.max(maxY, 0))
end

-- Cash per Robux of a product's grant; nil without both a price and a cash grant.
function ShopView.cashPerRobux(entry: ShopConfig.Product): number?
	local grant = entry.grant
	local cash = if grant ~= nil then grant.cash else nil
	if cash ~= nil and cash > 0 and entry.price > 0 then
		return cash / entry.price
	end
	return nil
end

-- The rate of the cheapest ready Cash product (the base the bonus is measured against).
function ShopView.baseRate(products: { ShopConfig.Product }): number?
	local cheapest: ShopConfig.Product? = nil
	for _, entry in ipairs(products) do
		if entry.category == "Cash" and entry.ready and (cheapest == nil or entry.price < cheapest.price) then
			cheapest = entry
		end
	end
	if cheapest == nil then
		return nil
	end
	return ShopView.cashPerRobux(cheapest)
end

-- Whole percent of extra cash per Robux over the base; nil for anything but a ready Cash product, or at most 0.
function ShopView.bonusPercent(entry: ShopConfig.Product, products: { ShopConfig.Product }): number?
	if entry.category ~= "Cash" or not entry.ready then
		return nil
	end
	local rate = ShopView.cashPerRobux(entry)
	local base = ShopView.baseRate(products)
	if rate == nil or base == nil then
		return nil
	end
	local percent = math.floor((rate / base - 1) * 100 + 1e-6)
	if percent <= 0 then
		return nil
	end
	return percent
end

-- The ready Cash product with the highest cash per Robux.
function ShopView.bestValueKey(products: { ShopConfig.Product }): string?
	local bestKey: string? = nil
	local bestRate = 0
	for _, entry in ipairs(products) do
		if entry.category == "Cash" and entry.ready then
			local rate = ShopView.cashPerRobux(entry)
			if rate ~= nil and rate > bestRate then
				bestRate = rate
				bestKey = entry.key
			end
		end
	end
	return bestKey
end

-- How many times the cash per Robux of the cheapest Cash product the Starter Pack gives (whole number, rounded down).
function ShopView.starterMultiple(products: { ShopConfig.Product }): number?
	local base = ShopView.baseRate(products)
	local starter: ShopConfig.Product? = nil
	for _, entry in ipairs(products) do
		if entry.key == "StarterPack" then
			starter = entry
		end
	end
	local rate = if starter ~= nil then ShopView.cashPerRobux(starter) else nil
	if base == nil or rate == nil then
		return nil
	end
	return math.floor(rate / base + 1e-6)
end

-- The ribbon of a product: "OneTime", "BestValue", "OurPick" or nil.
function ShopView.badge(entry: ShopConfig.Product, products: { ShopConfig.Product }): string?
	if entry.category == "Starter" and entry.perPlayer then
		return "OneTime"
	end
	if entry.key == ShopView.bestValueKey(products) then
		return "BestValue"
	end
	if entry.key == "PassCashX2" then
		return "OurPick"
	end
	return nil
end

-- Cards per row for a list of this width (scrollbar already taken off).
function ShopView.columns(width: number, compact: boolean): number
	local layout = ShopView.Layout
	local cell = if compact then layout.compactCell else layout.cell
	return math.clamp(math.floor((width + layout.gap) / (cell + layout.gap)), 1, layout.maxCols)
end

-- CM2-SHOPAPPEAL-b A4: the "+X% customers" badge row on a PremiumDecor card. Its perk row is empty, so the
-- badge sits there, centred in the row, clear of the picture. Returns the badge's bottom offset and height.
function ShopView.decorBadgeRow(compact: boolean, maxHeight: number): (number, number)
	local layout = ShopView.Layout
	local picture = if compact then layout.compactPicture else layout.picture
	local name = if compact then layout.compactName else layout.name
	local perk = if compact then layout.compactPerk else layout.perk
	local height = math.min(maxHeight, perk)
	local bottomPx = picture + name + perk - (perk - height) // 2
	return bottomPx, height
end

-- Height of a product card: picture, name, perk, the value line, the Buy row and the padding.
function ShopView.cardHeight(compact: boolean): number
	local layout = ShopView.Layout
	if compact then
		return layout.compactPicture
			+ layout.compactName
			+ layout.compactPerk
			+ layout.compactValue
			+ ACTION_HEIGHT
			+ 2 * layout.pad
	end
	return layout.picture + layout.name + layout.perk + layout.value + ACTION_HEIGHT + 2 * layout.pad
end

return ShopView
