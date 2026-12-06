--!strict
-- Supplier tab of the Lot Manager (CM2-SUP, docs/plans/CM2-SUP.md; CM2-UIREF-LMb): a buy view with a
-- suggested order, one card per species with a row per size, and a "Your order" column (a bottom bar on
-- narrow pages) that places the cart as one atomic server order; a sell-back view per species and size.
-- Deliveries land in receiving bays by themselves and are stocked at the bay (CM2-G14,
-- StockingMode.client.lua). Every request goes through the tab context (BusinessAction); the server owns
-- costs and results. MAX and the cart math here are convenience only; the server re-checks everything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Inventory = require(Shared:WaitForChild("Inventory"))
local MarketGoods = require(Shared:WaitForChild("MarketGoods")) -- CM2-SEASON2-a
local OrderStatus = require(Shared:WaitForChild("OrderStatus"))
local SupplierCart = require(Shared:WaitForChild("SupplierCart"))
local UiKit = require(script.Parent.Parent:WaitForChild("UiKit") :: ModuleScript)
local TabLayout = require(script.Parent:WaitForChild("TabLayout") :: ModuleScript)
local UiTheme = require(Shared:WaitForChild("UiTheme"))

type TabContext = {
	request: (action: string, payload: { [string]: any }) -> any,
	refresh: () -> (),
	summary: () -> any?,
}
type TabHandle = {
	render: (summary: any?) -> (),
	shown: ((visible: boolean) -> ())?,
}
type Row = {
	key: string,
	speciesId: string,
	sizeId: string,
	frame: Frame,
	name: TextLabel,
	info: TextLabel,
	qty: TextLabel,
	minus: TextButton,
	plus: TextButton,
	max: TextButton,
	sell: TextButton,
	well: Frame,
	picture: Frame?,
	pictureSize: number,
	demand: Frame?,
	demandKind: string?,
	demandSize: number,
	parts: TabLayout.StepperRow,
}
type Card = {
	speciesId: string,
	frame: Frame,
	name: TextLabel,
	rarity: TextLabel,
	rows: { Row },
	parts: TabLayout.CardParts,
}

local SupplierTab = {}

-- CM2-SHOPAPPEAL-a (R3): the OrderList offer moment is noted once per client session.
local orderListNoted = false

local SIZE_KEYS = { Small = "sizeSmall", Medium = "sizeMedium", Large = "sizeLarge" }
local DISABLED_TRANSPARENCY = 0.45
local CART_PREVIEW_LINES = 5

local function speciesName(speciesId: string): string
	return MarketGoods.name(speciesId)
end

local function sizeName(sizeId: string): string
	local key = SIZE_KEYS[sizeId]
	return if key then UiKit.localized(key) else sizeId
end

local function number(value: unknown): number
	return if type(value) == "number" and value == value then value else 0
end

local function sellBackPercent(): number
	return math.floor(GameConfig.Supplier.SellBackFraction * 100)
end

-- Server error codes that have a player-facing translation.
local ERROR_KEYS = {
	InsufficientFunds = "insufficientFunds",
	ConnectionError = "connectionError",
	StorageFull = "storageFull",
	SupplierOutOfStock = "supplierOutOfStock",
	NotEnoughTrees = "notEnoughTrees",
	OutOfReach = "outOfReach",
	HandsFull = "handsFull",
	-- The cart codes (SupplierCart.normalize) and the open-order limit.
	InvalidCart = "orderUnavailable",
	UnexpectedField = "orderUnavailable",
	InvalidItem = "orderUnavailable",
	InvalidQuantity = "orderUnavailable",
	DuplicateLine = "orderUnavailable",
	TooManyOpenOrders = "orderUnavailable",
	SpeciesLocked = "supplierSpeciesLocked", -- CM2-G9d
	SpecialLocked = "supplierSpecialLocked", -- CM2-V2-SPT
}

function SupplierTab.create(page: ScrollingFrame, context: TabContext): TabHandle
	local colors = UiKit.Colors
	local localized = UiKit.localized
	local localizedFormat = UiKit.localizedFormat

	local mode = "Buy"
	local cart: { [string]: number } = {}
	local sellQty: { [string]: number } = {}
	local lastSummary: any = nil
	-- One in-flight request per action: a double tap must not place two orders.
	local busy = { order = false, sell = false }
	local refreshDeadline: number? = nil
	local statusText = ""
	local metrics: UiTheme.Metrics = UiTheme.metrics(1920, 1080)
	local enabledState: { [TextButton]: boolean } = {}
	-- CM2-V2-ORD: recent orders of this session, never persisted; render(nil) clears them.
	local orderMemory: { [string]: OrderStatus.Entry } = {}
	-- What the last layout showed: the order column lists the recent orders, the bottom bar replaces the column.
	local recentInColumn = false
	local barShown = false
	local infoOpen = false
	local iconCompact: boolean? = nil

	-- The page content box holds the controls itself; it never scrolls (the list does).
	page.CanvasSize = UDim2.new()

	local function setEnabled(button: TextButton, enabled: boolean)
		enabledState[button] = enabled
		button.TextTransparency = if enabled then 0 else DISABLED_TRANSPARENCY
		UiKit.setEnabled(button, enabled)
	end
	local function isEnabled(button: TextButton): boolean
		return enabledState[button] == true
	end

	-- Action row, refresh pill, "i" button, status line and the list (TabLayout.header).
	local header = TabLayout.header(page, {
		{ name = "ModeBuy", text = localized("supplierModeBuy") },
		{ name = "ModeSell", text = localizedFormat("supplierModeSell", sellBackPercent()) },
	}, "RefreshPill", "InfoButton", "SupplierStatus", "SupplierList")
	local modeBuy, modeSell = header.actions[1], header.actions[2]
	local refreshPill, infoButton, status, list = header.pill, header.info, header.status, header.list

	-- Suggested order band at the top of the buy list.
	local banner = TabLayout.banner(list, "Recommend", "RecommendText", "AddRecommended", localized("loading"))
	local recommendText, recommendButton = banner.text, banner.button

	-- One card per species with a row per size.
	local cards: { Card } = {}
	local rows: { Row } = {}
	local rowsByKey: { [string]: Row } = {}
	for _, speciesId in ipairs(GameConfig.SpeciesOrder) do
		local tree = GameConfig.Trees[speciesId]
		local rarity = if tree then tree.rarity else "Common"
		local cardParts =
			TabLayout.card(list, "Card_" .. speciesId, speciesName(speciesId), localized("rarity" .. rarity))
		local card: Card = {
			speciesId = speciesId,
			frame = cardParts.frame,
			name = cardParts.name,
			rarity = cardParts.tag,
			rows = {},
			parts = cardParts,
		}
		table.insert(cards, card)
		local heights = GameConfig.TreeHeightTenths
		for _, sizeId in ipairs(GameConfig.SizeIds) do
			local range = heights[sizeId]
			local parts = TabLayout.stepperRow(
				cardParts.frame,
				"Row_" .. speciesId .. "_" .. sizeId,
				localizedFormat(
					"supplierSizeLine",
					sizeName(sizeId),
					math.floor(range.min / 10),
					math.floor(range.max / 10)
				),
				localized("maxButton"),
				"Sell"
			)
			local row: Row = {
				key = Inventory.key(speciesId, sizeId),
				speciesId = speciesId,
				sizeId = sizeId,
				frame = parts.frame,
				name = parts.name,
				info = parts.info,
				qty = parts.qty,
				minus = parts.minus,
				plus = parts.plus,
				max = parts.max,
				sell = parts.extra,
				well = parts.well,
				picture = nil,
				pictureSize = 0,
				demand = nil,
				demandKind = nil,
				demandSize = 0,
				parts = parts,
			}
			table.insert(card.rows, row)
			table.insert(rows, row)
			rowsByKey[row.key] = row
		end
	end

	-- The "Your order" column (buy view, wide pages); on narrow pages the total, Clear and Order sit in a bar.
	local summaryParts = TabLayout.summary(page, {
		frameName = "OrderColumn",
		titleName = "OrderTitle",
		titleText = localized("cartTitle"),
		titleIcon = "order",
		linesName = "CartLines",
		countName = "CartCount",
		totalName = "CartTotal",
		secondaryName = "ClearCart",
		secondaryText = localized("clearCart"),
		primaryName = "OrderTrees",
		primaryText = localized("placeOrder"),
		recentTitleName = "RecentOrdersTitle",
		recentTitleText = localized("recentOrdersTitle"),
		recentPrefix = "RecentOrder",
		recentCount = GameConfig.Supplier.RecentOrders,
	})
	local cartLines, cartCount, cartTotal = summaryParts.lines, summaryParts.count, summaryParts.total
	local clearButton, orderButton = summaryParts.secondary, summaryParts.primary
	local ordersTitle, orderLabels = summaryParts.recentTitle, summaryParts.recent

	-- The details card behind the "i" button (CM2-G14 stocking hint, delivery space, customers).
	local infoCard = TabLayout.infoCard(page, "InfoCard", "InfoText")
	local infoText = infoCard.text

	local place = TabLayout.place

	local function summaryPart(name: string): any
		return if type(lastSummary) == "table" then lastSummary[name] else nil
	end

	local function limits(): SupplierCart.Limits
		local supplier = summaryPart("supplier")
		local receiving = summaryPart("receiving")
		local stock = if type(supplier) == "table" and type(supplier.stock) == "table" then supplier.stock else {}
		local freeBays, storageFree = 0, 0
		if type(receiving) == "table" then
			freeBays = number(receiving.bayCount) - number(receiving.baysUsed)
			storageFree = number(receiving.storageCapacity) - number(receiving.storageUsed)
		end
		return {
			cash = number(summaryPart("cash")),
			freeBays = math.max(0, freeBays),
			storageFree = math.max(0, storageFree),
			stock = stock,
		}
	end

	local function errorText(errorCode: unknown): string
		if errorCode == "NoFreeBay" then
			local receiving = summaryPart("receiving")
			local full = type(receiving) == "table" and number(receiving.baysUsed) >= number(receiving.bayCount)
			local text = if full
				then localized("noFreeBay")
				else localizedFormat("notEnoughBays", GameConfig.Receiving.BayCapacity)
			return localizedFormat("errorStatus", text)
		end
		local key = type(errorCode) == "string" and ERROR_KEYS[errorCode]
		return localizedFormat("errorStatus", if key then localized(key) else tostring(errorCode))
	end

	local function sellBound(key: string): number
		local supplier = summaryPart("supplier")
		local sellable = if type(supplier) == "table" and type(supplier.sellable) == "table"
			then supplier.sellable
			else {}
		return math.min(math.max(0, math.floor(number(sellable[key]))), GameConfig.MaxOrderQuantity)
	end

	local function setCartCount()
		page:SetAttribute("CartCount", SupplierCart.total(SupplierCart.fromCounts(cart)))
	end

	local function formatSeconds(seconds: number): (number, number)
		local whole = math.max(0, math.floor(seconds))
		return whole // 60, whole % 60
	end

	local function recentOrderLine(row: OrderStatus.Row): string
		local eta = row.eta
		if row.status == "Preparing" then
			return localizedFormat("recentOrderPreparing", row.quantity, row.cost, eta // 60, eta % 60)
		elseif row.status == "InTransit" then
			return localizedFormat("recentOrderInTransit", row.quantity, row.cost)
		end
		return localizedFormat("recentOrderDelivered", row.quantity, row.cost)
	end

	-- The details card: refresh countdown, delivery space, hints, customers and (narrow pages) recent orders.
	local function renderInfo()
		local lines: { string } = {}
		if refreshDeadline ~= nil then
			local minutes, seconds = formatSeconds(math.ceil((refreshDeadline :: number) - os.clock()))
			table.insert(lines, localizedFormat("supplierRefresh", minutes, seconds))
		end
		local buy = mode == "Buy"
		if buy then
			local receiving = summaryPart("receiving")
			local supplier = summaryPart("supplier")
			local current = limits()
			local cartLineList = SupplierCart.fromCounts(cart)
			local free, capacity = SupplierCart.deliveryArea(cart, current.freeBays)
			local baysUsed = if type(receiving) == "table" then number(receiving.baysUsed) else 0
			local bayCount = if type(receiving) == "table"
				then number(receiving.bayCount)
				else GameConfig.Receiving.BayCount
			local delivery = if type(supplier) == "table" and type(supplier.deliverySeconds) == "number"
				then supplier.deliverySeconds
				else GameConfig.DeliverySeconds
			local minutes, seconds = formatSeconds(delivery)
			table.insert(
				lines,
				localizedFormat(
					"cartInfo",
					baysUsed + SupplierCart.baysNeeded(cartLineList),
					bayCount,
					free,
					capacity,
					minutes,
					seconds
				)
			)
		end
		table.insert(lines, localized("supplierStockingHint"))
		table.insert(lines, localizedFormat("sellBackHint", sellBackPercent()))
		local customers = summaryPart("customers")
		if type(customers) == "table" then
			table.insert(
				lines,
				localizedFormat(
					"customerStatus",
					number(customers.activeCustomers),
					number(customers.parkingSpaces),
					number(customers.loadedOrders),
					number(customers.missedPickups)
				)
			)
		end
		if buy and not recentInColumn then
			for _, row in ipairs(OrderStatus.rows(orderMemory, os.clock())) do
				table.insert(lines, recentOrderLine(row))
			end
		end
		infoText.Text = table.concat(lines, "\n")
	end

	local function setInfoOpen(open: boolean)
		infoOpen = open
		infoCard.frame.Visible = open
		UiKit.setSelected(infoButton, open)
		if open then
			renderInfo()
		end
	end

	local function updateRefreshLabel()
		if refreshDeadline == nil then
			refreshPill.Text = ""
		else
			local minutes, seconds = formatSeconds(math.ceil((refreshDeadline :: number) - os.clock()))
			refreshPill.Text = string.format("%d:%02d", minutes, seconds)
		end
		if infoOpen then
			renderInfo()
		end
	end

	local function renderCart()
		local lines = SupplierCart.fromCounts(cart)
		if #lines == 0 then
			cartLines.Text = localized("cartEmpty")
		else
			local items = {}
			for index = 1, math.min(CART_PREVIEW_LINES, #lines) do
				local line = lines[index]
				local unit = GameConfig.wholesaleFor(line.speciesId, line.sizeId) or 0
				table.insert(
					items,
					localizedFormat(
						"cartLineItem",
						line.quantity,
						speciesName(line.speciesId),
						sizeName(line.sizeId),
						line.quantity * unit
					)
				)
			end
			local rest = #lines - CART_PREVIEW_LINES
			if rest > 0 then
				table.insert(items, localizedFormat("cartLinesMore", rest))
			end
			cartLines.Text = table.concat(items, "\n")
		end
		local countText = localizedFormat("cartCount", SupplierCart.total(lines))
		local totalText = localizedFormat("cartTotal", SupplierCart.cost(lines))
		cartCount.Text = countText
		cartTotal.Text = if barShown then countText .. " · " .. totalText else totalText
	end

	local function renderRecommend()
		local supplier = summaryPart("supplier")
		local recommended = if type(supplier) == "table" then supplier.recommended else nil
		local title = localized("recommendTitle")
		if type(recommended) ~= "table" then
			recommendText.Text = title
			recommendButton.Text = localized("loading")
			setEnabled(recommendButton, false)
			return
		end
		if number(recommended.quantity) > 0 then
			local kinds = if type(recommended.lines) == "table" then #recommended.lines else 0
			recommendText.Text = title
				.. "\n"
				.. localizedFormat("recommendSummary", number(recommended.quantity), kinds)
			recommendButton.Text = localizedFormat("addRecommended", number(recommended.cost))
			setEnabled(recommendButton, true)
		else
			recommendText.Text = title
			recommendButton.Text = if recommended.reason == "OutOfStock"
				then localized("recommendNothing")
				else errorText(recommended.reason)
			setEnabled(recommendButton, false)
		end
	end

	-- The tree picture and the demand arrow are badges sized by the layout; they are rebuilt only when the
	-- size (or the demand) changes.
	local function ensurePicture(row: Row, px: number)
		if row.picture ~= nil and row.pictureSize == px then
			return
		end
		if row.picture ~= nil then
			row.picture:Destroy()
		end
		local picture = UiKit.iconBadge(row.frame, MarketGoods.icon(row.speciesId), px, "PineTint", "Pine")
		picture.Name = "Picture"
		row.picture = picture
		row.pictureSize = px
	end

	local function setDemand(row: Row, kind: string, px: number)
		if row.demandKind == kind and row.demandSize == px then
			return
		end
		if row.demand ~= nil then
			row.demand:Destroy()
			row.demand = nil
		end
		row.demandKind = kind
		row.demandSize = px
		if kind == "Normal" then
			return
		end
		local badge: Frame
		if kind == "High" then
			-- The art "hot" stands upright; only the tinted chevron fallback turns inside the badge.
			badge = UiKit.iconBadge(row.frame, "hot", px, "Valid", "Cream", 90)
		else
			badge = UiKit.iconBadge(row.frame, "chevronleft", px, "Brick", "Cream")
			badge.Rotation = -90
		end
		badge.Name = "Demand"
		row.demand = badge
	end

	local function renderBuyRow(row: Row, arrow: UiTheme.Box?)
		local supplier = summaryPart("supplier")
		local wholesale = if type(supplier) == "table" and type(supplier.wholesale) == "table"
			then supplier.wholesale
			else {}
		local stock = if type(supplier) == "table" and type(supplier.stock) == "table" then supplier.stock else {}
		local demand = if type(supplier) == "table" and type(supplier.demand) == "table" then supplier.demand else {}
		row.info.Text = localizedFormat("supplierBuyRowInfo", number(wholesale[row.key]), number(stock[row.key]))
		local demandKind = if demand[row.key] == "High"
			then "High"
			elseif demand[row.key] == "Low" then "Low"
			else "Normal"
		if arrow ~= nil then
			setDemand(row, demandKind, arrow.w)
			local badge = row.demand
			if badge ~= nil then
				place(badge, arrow)
				badge.Visible = true
			end
		end
		local count = cart[row.key] or 0
		row.qty.Text = tostring(count)
		local canAdd = lastSummary ~= nil and SupplierCart.maxAdd(cart, row.speciesId, row.sizeId, limits()) >= 1
		setEnabled(row.minus, count > 0)
		setEnabled(row.plus, canAdd)
		row.max.Text = localized("maxButton")
		setEnabled(row.max, canAdd)
		row.sell.Visible = false
	end

	local function renderSellRow(row: Row)
		local supplier = summaryPart("supplier")
		local sellable = if type(supplier) == "table" and type(supplier.sellable) == "table"
			then supplier.sellable
			else {}
		local refunds = if type(supplier) == "table" and type(supplier.refunds) == "table" then supplier.refunds else {}
		local bound = sellBound(row.key)
		local qty = SupplierCart.applySellQty(sellQty, row.key, bound, row.qty)
		local refund = number(refunds[row.key])
		row.info.Text = localizedFormat("supplierSellRowInfo", number(sellable[row.key]), refund)
		setEnabled(row.minus, qty > 0)
		setEnabled(row.plus, qty < bound)
		row.max.Text = localized("sellAll")
		setEnabled(row.max, bound > 0)
		row.sell.Text = localizedFormat("sellRowButton", refund * qty)
		row.sell.Visible = true
		setEnabled(row.sell, qty > 0 and not busy.sell)
		if row.demand ~= nil then
			row.demand.Visible = false
		end
	end

	local function setStatus(text: string)
		statusText = text
		status.Text = text
		status.Visible = text ~= ""
	end

	-- The recent orders listed in the order column (wide pages); narrow pages show them in the details card.
	local function renderOrders()
		local orderRows = OrderStatus.rows(orderMemory, os.clock())
		local show = mode == "Buy" and recentInColumn
		for index, label in ipairs(orderLabels) do
			local row = orderRows[index]
			if row ~= nil then
				label.Text = recentOrderLine(row)
			end
			label.Visible = show and row ~= nil
		end
		ordersTitle.Visible = show and #orderRows > 0
		if infoOpen then
			renderInfo()
		end
	end

	local function cardHasSellable(card: Card): boolean
		for _, row in ipairs(card.rows) do
			if sellBound(row.key) > 0 then
				return true
			end
		end
		return false
	end

	local function renderView()
		local buy = mode == "Buy"
		UiKit.setFill(modeBuy, if buy then colors.Selected else colors.Sand)
		UiKit.setSelected(modeBuy, buy)
		UiKit.setFill(modeSell, if buy then colors.Sand else colors.Selected)
		UiKit.setSelected(modeSell, not buy)

		local width = math.max(0, math.floor(UiKit.contentWidth(page)))
		local height = math.max(0, math.floor(page.AbsoluteSize.Y - 2 * UiTheme.ClipInset))
		local frame = UiTheme.tabFrameLayout(metrics, width, height, buy, 2)
		local compact = metrics.compact
		TabLayout.applyHeader(header, frame, infoCard)
		if iconCompact ~= compact then
			iconCompact = compact
			UiKit.setIcon(refreshPill, "timer", "left", compact)
			UiKit.setIcon(infoButton, "info", "left", compact)
		end
		UiKit.setSelected(infoButton, infoOpen)

		-- The order column (wide) or the bottom bar (narrow); neither in the sell view.
		barShown = frame.bar ~= nil
		recentInColumn = TabLayout.applySummary(summaryParts, frame, metrics, buy)

		-- The list: suggested order band and one card per species.
		local listWidth = TabLayout.listWidth(header, frame)
		-- CM2-G9d: species locked at the company's HQ level are hidden in the buy view.
		local progression = summaryPart("progression")
		local hq = if type(progression) == "table" then progression.hq else nil
		local level = if type(hq) == "table" and type(hq.level) == "number" then hq.level else 1
		-- CM2-V2-SPT: special trees only while the save holds their unlock (the server re-checks it).
		local unlocked = GameConfig.unlockedSpecies(level, GameConfig.specialSet(summaryPart("specials")))
		local shownCards: { Card } = {}
		for _, card in ipairs(cards) do
			local visible = if buy then table.find(unlocked, card.speciesId) ~= nil else cardHasSellable(card)
			card.frame.Visible = visible
			if visible then
				table.insert(shownCards, card)
			else
				for _, row in ipairs(card.rows) do
					SupplierCart.applySellQty(sellQty, row.key, 0, row.qty)
				end
			end
		end
		local listLayout = UiTheme.tabListLayout(metrics, listWidth, buy, #GameConfig.SizeIds, #shownCards)
		TabLayout.applyBanner(banner, listLayout, frame.textSize)
		for index, card in ipairs(shownCards) do
			TabLayout.applyCard(card.parts, listLayout, index, listWidth, frame.textSize)
			local rowWidth = listWidth - 2 * listLayout.pad
			local rowLayout = UiTheme.tabRowLayout(rowWidth, listLayout.wide, not buy, buy)
			for rowIndex, row in ipairs(card.rows) do
				TabLayout.applyRow(row.parts, rowLayout, listLayout, rowIndex, rowWidth, frame.textSize)
				ensurePicture(row, rowLayout.picture.w)
				if row.picture ~= nil then
					place(row.picture, rowLayout.picture)
				end
				if buy then
					renderBuyRow(row, rowLayout.arrow)
				else
					renderSellRow(row)
				end
			end
		end
		UiKit.setCanvasHeight(list, listLayout.contentHeight)
		renderOrders()

		if buy then
			renderCart()
			renderRecommend()
			if statusText == localized("sellNothing") then
				setStatus("")
			end
		elseif lastSummary ~= nil and #shownCards == 0 then
			setStatus(localized("sellNothing"))
		elseif statusText == localized("sellNothing") then
			setStatus("")
		end
		if infoOpen then
			renderInfo()
		end
	end

	-- Boxes come from UiTheme.tabFrameLayout and follow the page size.
	local function applyLayout(m: UiTheme.Metrics)
		metrics = m
		renderView()
	end
	TabLayout.onLayout(page, applyLayout)

	local function changeCart(key: string, delta: number)
		local value = (cart[key] or 0) + delta
		cart[key] = if value > 0 then value else nil
		setCartCount()
		renderView()
	end

	local function setMode(nextMode: string)
		if mode ~= nextMode then
			mode = nextMode
			setStatus("")
			list.CanvasPosition = Vector2.zero
			renderView()
		end
	end
	UiKit.onActivated(modeBuy, function()
		setMode("Buy")
	end)
	UiKit.onActivated(modeSell, function()
		setMode("Sell")
	end)
	UiKit.onActivated(infoButton, function()
		setInfoOpen(not infoOpen)
	end)

	UiKit.onActivated(clearButton, function()
		cart = {}
		setCartCount()
		renderView()
	end)

	UiKit.onActivated(recommendButton, function()
		local supplier = summaryPart("supplier")
		local recommended = if type(supplier) == "table" then supplier.recommended else nil
		if not isEnabled(recommendButton) then
			-- CM2-POLISH A2 (F3b): a suggested order locked only by cash shows the Get cash button.
			if type(recommended) == "table" and recommended.reason == "InsufficientFunds" then
				UiKit.noteShortfall()
			end
			return
		end
		if type(recommended) ~= "table" or type(recommended.lines) ~= "table" then
			return
		end
		local nextCart: { [string]: number } = {}
		for _, line in ipairs(recommended.lines) do
			if
				type(line) == "table"
				and GameConfig.Trees[line.speciesId]
				and GameConfig.isValidSize(line.sizeId)
				and number(line.quantity) > 0
			then
				nextCart[Inventory.key(line.speciesId, line.sizeId)] = math.floor(number(line.quantity))
			end
		end
		cart = nextCart
		setCartCount()
		renderView()
	end)

	-- CM2-POLISH A2 (F3b): a locked "+" or Max in Buy that only cash blocks shows the Get cash button.
	local function noteCashLock(row: Row)
		if mode ~= "Buy" then
			return
		end
		local l = limits()
		l.cash = math.huge
		if SupplierCart.maxAdd(cart, row.speciesId, row.sizeId, l) >= 1 then
			UiKit.noteShortfall()
		end
	end

	for _, row in ipairs(rows) do
		UiKit.onActivated(row.minus, function()
			if not isEnabled(row.minus) then
				return
			end
			if mode == "Buy" then
				changeCart(row.key, -1)
			else
				local qty = sellQty[row.key] or 0
				sellQty[row.key] = if qty > 1 then qty - 1 else nil
				renderView()
			end
		end)
		UiKit.onActivated(row.plus, function()
			if not isEnabled(row.plus) then
				noteCashLock(row)
				return
			end
			if mode == "Buy" then
				if SupplierCart.maxAdd(cart, row.speciesId, row.sizeId, limits()) >= 1 then
					changeCart(row.key, 1)
				end
			else
				local qty = sellQty[row.key] or 0
				if qty < sellBound(row.key) then
					sellQty[row.key] = qty + 1
				end
				renderView()
			end
		end)
		UiKit.onActivated(row.max, function()
			if not isEnabled(row.max) then
				noteCashLock(row)
				return
			end
			if mode == "Buy" then
				local amount = SupplierCart.maxAdd(cart, row.speciesId, row.sizeId, limits())
				if amount >= 1 then
					changeCart(row.key, amount)
				end
			else
				local bound = sellBound(row.key)
				sellQty[row.key] = if bound > 0 then bound else nil
				renderView()
			end
		end)
		UiKit.onActivated(row.sell, function()
			if mode ~= "Sell" or busy.sell or not isEnabled(row.sell) then
				return
			end
			local quantity = sellQty[row.key] or 0
			if quantity <= 0 then
				return
			end
			busy.sell = true
			renderView()
			local response = context.request(
				"Supplier.SellBack",
				{ speciesId = row.speciesId, sizeId = row.sizeId, quantity = quantity }
			)
			busy.sell = false
			if response.ok then
				sellQty[row.key] = nil
				setStatus("")
				context.refresh()
			else
				setStatus(errorText(response.errorCode))
			end
			renderView()
		end)
	end

	UiKit.onActivated(orderButton, function()
		if busy.order then
			return
		end
		local lines = SupplierCart.fromCounts(cart)
		if #lines == 0 then
			setStatus(localized("cartNeedsTrees"))
			return
		end
		busy.order = true
		orderButton.Text = localized("ordering")
		local response = context.request("Supplier.PlaceOrder", { lines = lines })
		if response.ok then
			cart = {}
			setCartCount()
			setStatus("")
			context.refresh()
		else
			setStatus(errorText(response.errorCode))
		end
		orderButton.Text = localized("placeOrder")
		busy.order = false
		renderView()
	end)

	-- The refresh countdown ticks once a second while the page exists.
	task.spawn(function()
		while page.Parent do
			updateRefreshLabel()
			renderOrders()
			task.wait(1)
		end
	end)

	local function render(summary: any?)
		if summary == nil then
			-- No data: a switched save starts from its own summary, never the previous one.
			lastSummary = nil
			orderMemory = {}
			mode = "Buy"
			cart = {}
			sellQty = {}
			busy.order = false
			busy.sell = false
			refreshDeadline = nil
			setCartCount()
			setStatus(localized("loading"))
			updateRefreshLabel()
			list.CanvasPosition = Vector2.zero
			renderView()
			return
		end
		if lastSummary == nil and statusText == localized("loading") then
			setStatus("")
		end
		lastSummary = summary
		local supplier = summaryPart("supplier")
		refreshDeadline = if type(supplier) == "table" and type(supplier.refreshIn) == "number"
			then os.clock() + supplier.refreshIn
			else nil
		updateRefreshLabel()
		OrderStatus.track(orderMemory, summaryPart("deliveries"), os.clock())
		renderView()
	end

	setCartCount()
	return {
		render = render,
		shown = function(visible: boolean)
			if not visible then
				setInfoOpen(false)
			else
				list.CanvasPosition = Vector2.zero
				-- CM2-SHOPAPPEAL-a: the buy view opening is the OrderList moment (once per client session).
				if mode == "Buy" and not orderListNoted then
					orderListNoted = true
					UiKit.noteOfferMoment("OrderList")
				end
			end
		end,
	}
end

return SupplierTab
