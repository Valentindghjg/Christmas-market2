--!strict
-- Winter market texts (CM2-SEASON2-a, docs/plans/CM2-SEASON2.md S6-S8). Data only; Localization
-- copies `NewKeys` into its tables and returns an `en` override while the season is Winter.
local LocalizationWinter = {}

-- Key prefixes that keep their tree or Christmas text in Winter (S8): a key is allowlisted when it
-- starts with an entry.
LocalizationWinter.Allowlist =
	{ "shop", "eventTitleAdvent", "eventItem", "eventDesc", "decorName", "advent", "sessionAdvent" }

-- New keys of both languages (identical texts; German winter texts come later).
LocalizationWinter.NewKeys = {
	en = {
		goodNameFirewoodBundle = "Firewood Bundle",
		goodNameWoolScarf = "Wool Scarf",
		goodNameSnowShovel = "Snow Shovel",
		goodNameWoodenSled = "Wooden Sled",
		goodNameKnitMittens = "Knitted Mittens",
		goodNameSnowBoots = "Snow Boots",
		goodNameIceSkates = "Ice Skates",
		goodNameSnowshoes = "Snowshoes",
		goodNameWinterJacket = "Winter Jacket",
		goodNameToboggan = "Toboggan",
		goodNameSkiSet = "Ski Set",
		goodNameSnowboard = "Snowboard",
		goodNameSparklerBox = "Sparkler Box",
		goodNameRocketBundle = "Rocket Bundle",
		goodNameFireworkFountain = "Firework Fountain",
		goodNameFireworkBattery = "Grand Firework Battery",
		goodShortFirewoodBundle = "Firewood",
		goodShortKnitMittens = "Mittens",
		goodShortWinterJacket = "Jacket",
		goodShortSparklerBox = "Sparklers",
		goodShortRocketBundle = "Rockets",
		goodShortFireworkFountain = "Fountain",
		goodShortFireworkBattery = "Fireworks XL",
		goodLabel = "%s · %s · $%d",
	},
	de = {
		goodNameFirewoodBundle = "Firewood Bundle",
		goodNameWoolScarf = "Wool Scarf",
		goodNameSnowShovel = "Snow Shovel",
		goodNameWoodenSled = "Wooden Sled",
		goodNameKnitMittens = "Knitted Mittens",
		goodNameSnowBoots = "Snow Boots",
		goodNameIceSkates = "Ice Skates",
		goodNameSnowshoes = "Snowshoes",
		goodNameWinterJacket = "Winter Jacket",
		goodNameToboggan = "Toboggan",
		goodNameSkiSet = "Ski Set",
		goodNameSnowboard = "Snowboard",
		goodNameSparklerBox = "Sparkler Box",
		goodNameRocketBundle = "Rocket Bundle",
		goodNameFireworkFountain = "Firework Fountain",
		goodNameFireworkBattery = "Grand Firework Battery",
		goodShortFirewoodBundle = "Firewood",
		goodShortKnitMittens = "Mittens",
		goodShortWinterJacket = "Jacket",
		goodShortSparklerBox = "Sparklers",
		goodShortRocketBundle = "Rockets",
		goodShortFireworkFountain = "Fountain",
		goodShortFireworkBattery = "Fireworks XL",
		goodLabel = "%s · %s · $%d",
	},
}

-- Winter overrides of en texts that name trees or Christmas (S7), whole texts.
LocalizationWinter.en = {
	alreadyCarried = "Someone is already carrying this item",
	bayContents = "%s · %d items",
	bayContentsOne = "%s · 1 item",
	breakAreaTrees = "Items are in the way.",
	cartCount = "%d items",
	cartEmpty = "Order is empty. Add items below.",
	cartNeedsTrees = "Add items to your order first.",
	checkoutAtCounter = "Hands full! Item waits at the counter",
	deliverLine = "Bring item #%d to car #%d", -- CM2-HOTFIX1-A Amendment 1
	hudGoalSellTrees = "Sell %d items",
	landLotStatus = "%s (%d/%d) · holds %d items", -- CM2-AUDITFIX1e Amendment 2
	landUnlockDeliveryStorage = "+%d items in storage", -- CM2-AUDITFIX1e Amendment 2
	landUnlockDisplaySpace = "%d studs more item room behind HQ", -- CM2-AUDITFIX1e Amendment 2
	landUnlockNetBonus = "+%d%% per item",
	landUnlockNetQueue = "Holds %d items",
	landUnlockNewSpecies = "%d new goods",
	landUnlockNewSpeciesSoon = "%d new goods (coming soon)",
	lmAppealKinds = "Item kinds",
	lmAppealTrees = "Items on display",
	lmCatalogTitle = "Your goods",
	lmChartTitle = "Items sold per day",
	lmStatsBought = "Items bought",
	lmStatsOnLot = "Items on lot",
	lmStatsSold = "Total items sold",
	lmStatsSpent = "Spent on items", -- CM2-AUDITFIX1e Amendment 2
	lotSignDefault = "Winter Market",
	lotSignOwnerLot = "%s's Winter Market",
	mapWelcome = "Winter Market Village",
	netHint = "Wrap it!",
	noFreeBay = "Delivery spots full. Stock items first.", -- CM2-AUDITFIX1d
	notEnoughBays = "Room for %d item kinds only.", -- CM2-AUDITFIX1d Amendment 2
	notEnoughTrees = "Not enough free items to sell", -- CM2-AUDITFIX1d
	orderPlacedToast = "%d items for $%d · %ds",
	pricingMargin = "You earn $%d per medium item.", -- CM2-AUDITFIX1e
	pricingRule = "Set the medium price. Others follow.", -- CM2-AUDITFIX1e
	pricingSaved = "%s now sells for $%d as a medium item.",
	pricingSentimentBargain = "Cheap! Shoppers grab these items fast.", -- CM2-AUDITFIX1e
	promptCarry = "Pick up customer item",
	promptDrop = "Drop item",
	promptLoad = "Load item",
	promptNet = "Wrap it!",
	promptTake = "Take item",
	questOrderTrees = "Order %d items",
	questSellLarge = "Sell %d Large items",
	questSellMedium = "Sell %d Medium items",
	questSellSmall = "Sell %d Small items",
	questSellTrees = "Sell %d items",
	recentOrderDelivered = "%d items · $%d · Delivered",
	recentOrderInTransit = "%d items · $%d · On the way", -- CM2-AUDITFIX1e
	recentOrderPreparing = "%d items · $%d · Packing · %d:%02d", -- CM2-AUDITFIX1e
	recommendSummary = "%d items, %d kinds",
	returnStock = "%d items in stock",
	returnStockEmpty = "No items left: order more", -- CM2-AUDITFIX1d
	reviewGood = '%s "Lovely gift!" #%d',
	reviewGreat = '%s "Perfect find!" #%d',
	reviewNoTree = '%s "Nothing for me!" #%d',
	saveDeleteWarning = "Lot, cash and items are lost.",
	savePanelTitle = "Your markets",
	savePanelTitleFirst = "Your market",
	sellBackHint = "You get %d%% back. Picked items stay.", -- CM2-AUDITFIX1e
	sellNothing = "No items to sell back.",
	soldBackToast = "Sold %d items: +$%d",
	staffLotManagerRole = "Orders items and works at the lot computer.",
	staffLotWorkerRole = "Stocks items, wraps them and loads customer cars.",
	staffNetterRole = "Wraps sold items.",
	stockNoBay = "No free spot. Stock items first.", -- CM2-AUDITFIX1d
	stockNotEnough = "Not enough items here",
	stockReserved = "A customer picked this item",
	stockTooClose = "That is too close to another item.",
	stockUnknownTree = "That item is no longer on your lot.",
	stockingPlacedMany = "%d items placed.",
	stockingPlacedOne = "1 item placed.",
	stockingStoreAction = "Put back", -- CM2-AUDITFIX1d
	stockingStoreHint = "Tap an item, then Put back", -- CM2-AUDITFIX1d (reviewer)
	stockingWaiting = "%d items waiting",
	supplier = "Winter Supplier",
	supplierModeBuy = "Buy items",
	supplierOutOfStock = "Sold out. New items soon.", -- CM2-AUDITFIX1e
	supplierRefresh = "New items in %d:%02d", -- CM2-AUDITFIX1e Amendment 2
	supplierSpecialLocked = "Buy this item in the Shop first.",
	supplierSpeciesLocked = "Upgrade your HQ to order this item.",
	supplierStockingHint = "Items wait at Deliveries. Stock them!", -- CM2-AUDITFIX1d
	tabSupplier = "Winter Supplier",
	tutorialDelivery = "Your items are coming!",
	tutorialNet = "Walk to the wrap machine!", -- CM2-AUDITFIX1b
	tutorialNetHold = "Hold to wrap it!", -- CM2-AUDITFIX1b
	tutorialPickUp = "Pick up the item!",
	tutorialStock = "Walk to your items!",
	tutorialOrderMore = "Order more items!", -- CM2-TUTDROP
	tutorialStockPrompt = "Stock your items!", -- CM2-AUDITFIX1b
	tutorialOrderCart = "Add items, then order!", -- CM2-AUDITFIX1b
	tutorialCoachStock = "Stock your new items!", -- CM2-AUDITFIX1b
	vipBadge = "VIP guest · pays 10x for an item",
	vipWindowPays = "Pays %dx for an item", -- CM2-HOTFIX1-B (as vipBadge)
	wrongCar = "Item #%d goes to car #%d",
	landNetTitle = "Wrapping Machine",
}

return LocalizationWinter
