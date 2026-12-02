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
local OrderStatus = require(Shared:WaitForChild("OrderStatus"))
local SupplierCart = require(Shared:WaitForChild("SupplierCart"))
local UiKit = require(script.Parent.Parent:WaitForChild("UiKit") :: ModuleScript)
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
}
type Card = {
	speciesId: string,
	frame: Frame,
	name: TextLabel,
	rarity: TextLabel,
	rows: { Row },
}

local SupplierTab = {}

local SIZE_KEYS = { Small = "sizeSmall", Medium = "sizeMedium", Large = "sizeLarge" }
local DISABLED_TRANSPARENCY = 0.45
local CART_PREVIEW_LINES = 5
local INFO_TEXT_MIN = 10
local INFO_CARD_Z = 5

local function speciesName(speciesId: string): string
	local tree = GameConfig.Trees[speciesId]
	return if tree then tree.displayName else speciesId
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

	-- The outline marks the active view (UiKit.setSelected), so it is not shown by colour alone.
	local function modeButton(name: string, text: string): TextButton
		return UiKit.button(page, name, text, colors.Sand, 13)
	end
	local modeBuy = modeButton("ModeBuy", localized("supplierModeBuy"))
	local modeSell = modeButton("ModeSell", localizedFormat("supplierModeSell", sellBackPercent()))

	-- The refresh countdown as a pill, and the "i" button that opens the details card.
	local refreshPill = UiKit.label(page, "RefreshPill", "", 14)
	refreshPill.TextXAlignment = Enum.TextXAlignment.Center
	UiKit.corner(refreshPill, UiTheme.CornerRadius.Button)
	UiKit.setCardKind(refreshPill, "tint", "Pine")
	local infoButton = UiKit.button(page, "InfoButton", "", colors.Sand, 14)
	infoButton:SetAttribute("IconCenter", true)
	local status = UiKit.label(page, "SupplierStatus", "", 14)
	status.Visible = false

	-- The species list scrolls on its own; it is set up like the Page_* frames of the Lot Manager.
	local list = Instance.new("ScrollingFrame")
	list.Name = "SupplierList"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	UiKit.clipInset(list)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.CanvasSize = UDim2.new()
	list.Parent = page

	-- Suggested order band at the top of the buy list.
	local recommend = Instance.new("Frame")
	recommend.Name = "Recommend"
	recommend.BackgroundColor3 = colors.Pine
	recommend.BorderSizePixel = 0
	recommend.Parent = list
	UiKit.corner(recommend, UiTheme.CornerRadius.Panel)
	local recommendText = UiKit.label(recommend, "RecommendText", "", 15)
	recommendText.TextColor3 = colors.Cream
	recommendText.FontFace = UiTheme.fontFace("Title")
	recommendText.TextWrapped = true
	recommendText.TextTruncate = Enum.TextTruncate.None
	recommendText.TextYAlignment = Enum.TextYAlignment.Center
	local recommendButton = UiKit.button(recommend, "AddRecommended", localized("loading"), colors.Primary, 15)
	recommendButton.TextScaled = true
	local recommendLimit = Instance.new("UITextSizeConstraint")
	recommendLimit.MinTextSize = INFO_TEXT_MIN
	recommendLimit.MaxTextSize = UiTheme.TextSize.Title
	recommendLimit.Parent = recommendButton

	-- One card per species with a row per size.
	local cards: { Card } = {}
	local rows: { Row } = {}
	local rowsByKey: { [string]: Row } = {}
	for _, speciesId in ipairs(GameConfig.SpeciesOrder) do
		local tree = GameConfig.Trees[speciesId]
		local rarity = if tree then tree.rarity else "Common"
		local cardFrame = Instance.new("Frame")
		cardFrame.Name = "Card_" .. speciesId
		cardFrame.BackgroundColor3 = colors.Cream
		cardFrame.BorderSizePixel = 0
		cardFrame.Parent = list
		UiKit.corner(cardFrame, UiTheme.CornerRadius.Panel)
		UiKit.setCardKind(cardFrame, "card")
		local cardName = UiKit.label(cardFrame, "Name", speciesName(speciesId), 20)
		cardName.FontFace = UiTheme.fontFace("Title")
		local cardRarity = UiKit.label(cardFrame, "Rarity", localized("rarity" .. rarity), 14)
		cardRarity.TextColor3 = colors.Muted
		cardRarity.TextXAlignment = Enum.TextXAlignment.Right
		local card: Card = { speciesId = speciesId, frame = cardFrame, name = cardName, rarity = cardRarity, rows = {} }
		table.insert(cards, card)
		local heights = GameConfig.TreeHeightTenths
		for _, sizeId in ipairs(GameConfig.SizeIds) do
			local frame = Instance.new("Frame")
			frame.Name = "Row_" .. speciesId .. "_" .. sizeId
			frame.BackgroundTransparency = 1
			frame.BorderSizePixel = 0
			frame.Parent = cardFrame
			-- The sand well sits behind the stepper.
			local well = Instance.new("Frame")
			well.Name = "StepWell"
			well.BackgroundColor3 = colors.Sand
			well.BorderSizePixel = 0
			well.ZIndex = 0
			well.Active = false
			well.Interactable = false
			well.Parent = frame
			UiKit.corner(well, UiTheme.CornerRadius.Button)
			UiKit.setCardKind(well, "well")
			local qty = UiKit.label(frame, "Qty", "0", 15)
			qty.TextXAlignment = Enum.TextXAlignment.Center
			local range = heights[sizeId]
			local nameLabel = UiKit.label(
				frame,
				"Name",
				localizedFormat(
					"supplierSizeLine",
					sizeName(sizeId),
					math.floor(range.min / 10),
					math.floor(range.max / 10)
				),
				15
			)
			nameLabel.FontFace = UiTheme.fontFace("Title")
			local row: Row = {
				key = Inventory.key(speciesId, sizeId),
				speciesId = speciesId,
				sizeId = sizeId,
				frame = frame,
				name = nameLabel,
				info = UiKit.label(frame, "Info", "", 14),
				qty = qty,
				minus = UiKit.button(frame, "Minus", "−", colors.Sand, 17),
				plus = UiKit.button(frame, "Plus", "+", colors.Sand, 17),
				max = UiKit.button(frame, "Max", localized("maxButton"), colors.Sand, 13),
				sell = UiKit.button(frame, "Sell", "", colors.Primary, 12),
				well = well,
				picture = nil,
				pictureSize = 0,
				demand = nil,
				demandKind = nil,
				demandSize = 0,
			}
			table.insert(card.rows, row)
			table.insert(rows, row)
			rowsByKey[row.key] = row
		end
	end

	-- The "Your order" column (buy view, wide pages); on narrow pages the total, Clear and Order sit in a bar.
	local orderColumn = Instance.new("Frame")
	orderColumn.Name = "OrderColumn"
	orderColumn.BackgroundColor3 = colors.Sand
	orderColumn.BorderSizePixel = 0
	orderColumn.ZIndex = 0
	orderColumn.Active = false
	orderColumn.Interactable = false
	orderColumn.Parent = page
	UiKit.corner(orderColumn, UiTheme.CornerRadius.Panel)
	UiKit.setCardKind(orderColumn, "cardSand")
	local orderTitle = UiKit.label(page, "OrderTitle", localized("cartTitle"), 22)
	orderTitle.FontFace = UiTheme.fontFace("Title")
	UiKit.setIcon(orderTitle, "order", "left")
	local cartLines = UiKit.label(page, "CartLines", "", 15)
	cartLines.TextWrapped = true
	cartLines.TextTruncate = Enum.TextTruncate.None
	cartLines.TextYAlignment = Enum.TextYAlignment.Top
	local cartCount = UiKit.label(page, "CartCount", "", 15)
	local cartTotal = UiKit.label(page, "CartTotal", "", 32)
	cartTotal.FontFace = UiTheme.fontFace("Title")
	local clearButton = UiKit.button(page, "ClearCart", localized("clearCart"), colors.Sand, 15)
	local orderButton = UiKit.button(page, "OrderTrees", localized("placeOrder"), colors.Primary, 22)

	local ordersTitle = UiKit.label(page, "RecentOrdersTitle", localized("recentOrdersTitle"), 15)
	local orderLabels: { TextLabel } = {}
	for index = 1, GameConfig.Supplier.RecentOrders do
		local label = UiKit.label(page, "RecentOrder" .. index, "", 14)
		label.TextWrapped = true
		label.TextTruncate = Enum.TextTruncate.None
		orderLabels[index] = label
	end

	-- The details card behind the "i" button (CM2-G14 stocking hint, delivery space, customers).
	local infoCard = Instance.new("Frame")
	infoCard.Name = "InfoCard"
	infoCard.BackgroundColor3 = colors.Sand
	infoCard.BorderSizePixel = 0
	infoCard.ZIndex = INFO_CARD_Z
	infoCard.Active = true
	infoCard.Visible = false
	infoCard.Parent = page
	UiKit.corner(infoCard, UiTheme.CornerRadius.Panel)
	UiKit.setCardKind(infoCard, "cardSand")
	local infoText = UiKit.label(infoCard, "InfoText", "", 15)
	infoText.ZIndex = INFO_CARD_Z + 1
	infoText.Position = UDim2.fromOffset(12, 8)
	infoText.Size = UDim2.new(1, -24, 1, -16)
	infoText.TextWrapped = true
	infoText.TextScaled = true
	infoText.TextTruncate = Enum.TextTruncate.None
	infoText.TextYAlignment = Enum.TextYAlignment.Top
	local infoLimit = Instance.new("UITextSizeConstraint")
	infoLimit.MinTextSize = INFO_TEXT_MIN
	infoLimit.MaxTextSize = UiTheme.TextSize.Body
	infoLimit.Parent = infoText

	local function place(item: GuiObject, placed: UiTheme.Box)
		item.Position = UDim2.fromOffset(placed.x, placed.y)
		item.Size = UDim2.fromOffset(placed.w, placed.h)
	end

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
		infoCard.Visible = open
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
		local picture =
			UiKit.iconBadge(row.frame, UiTheme.SpeciesIcons[row.speciesId] or "tree", px, "PineTint", "Pine")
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
		local centre = UiTheme.supplierCentreLayout(metrics, width, height, not buy)
		local compact = metrics.compact
		place(modeBuy, centre.modeBuy)
		place(modeSell, centre.modeSell)
		place(refreshPill, centre.refresh)
		place(infoButton, centre.info)
		place(status, centre.status)
		place(list, centre.list)
		place(infoCard, centre.infoCard)
		for _, item in ipairs({ modeBuy, modeSell, refreshPill, status }) do
			item.TextSize = centre.textSize
		end
		infoLimit.MaxTextSize = centre.textSize
		if iconCompact ~= compact then
			iconCompact = compact
			UiKit.setIcon(refreshPill, "timer", "left", compact)
			UiKit.setIcon(infoButton, "info", "left", compact)
		end
		UiKit.setSelected(infoButton, infoOpen)

		-- The order column (wide) or the bottom bar (narrow); neither in the sell view.
		local column = centre.order
		local bar = centre.bar
		barShown = bar ~= nil
		recentInColumn = false
		orderColumn.Visible = column ~= nil
		for _, item in ipairs({ orderTitle, cartLines, cartCount }) do
			item.Visible = column ~= nil
		end
		cartTotal.Visible = buy
		clearButton.Visible = buy
		orderButton.Visible = buy
		if column ~= nil then
			local orderLayout = UiTheme.supplierOrderLayout(metrics, math.floor(column.w), math.floor(column.h))
			local function inColumn(placed: UiTheme.Box): UiTheme.Box
				return { x = column.x + placed.x, y = column.y + placed.y, w = placed.w, h = placed.h }
			end
			place(orderColumn, column)
			place(orderTitle, inColumn(orderLayout.title))
			place(cartLines, inColumn(orderLayout.lines))
			place(cartCount, inColumn(orderLayout.count))
			place(cartTotal, inColumn(orderLayout.total))
			place(clearButton, inColumn(orderLayout.clear))
			place(orderButton, inColumn(orderLayout.placeOrder))
			orderTitle.TextSize = orderLayout.titleSize
			cartLines.TextSize = centre.textSize
			cartCount.TextSize = centre.textSize
			cartTotal.TextSize = orderLayout.totalSize
			clearButton.TextSize = centre.textSize
			orderButton.TextSize = orderLayout.buttonSize
			local recentTitle = orderLayout.recentTitle
			if recentTitle ~= nil then
				recentInColumn = true
				place(ordersTitle, inColumn(recentTitle))
				ordersTitle.TextSize = centre.textSize
				for index, label in ipairs(orderLabels) do
					local box = orderLayout.recent[index]
					if box ~= nil then
						place(label, inColumn(box))
						label.TextSize = centre.textSize
					end
				end
			end
		elseif bar ~= nil and centre.barTotal ~= nil and centre.barClear ~= nil and centre.barPlace ~= nil then
			place(cartTotal, centre.barTotal)
			place(clearButton, centre.barClear)
			place(orderButton, centre.barPlace)
			cartTotal.TextSize = if compact then 16 else 20
			clearButton.TextSize = centre.textSize
			orderButton.TextSize = centre.textSize
		end

		-- The list: suggested order band and one card per species.
		local sides = UiTheme.clipPadding(list.ScrollBarThickness)
		local listWidth = math.max(0, math.floor(centre.list.w) - sides.left - sides.right)
		local shownCards: { Card } = {}
		for _, card in ipairs(cards) do
			local visible = buy or cardHasSellable(card)
			card.frame.Visible = visible
			if visible then
				table.insert(shownCards, card)
			else
				for _, row in ipairs(card.rows) do
					SupplierCart.applySellQty(sellQty, row.key, 0, row.qty)
				end
			end
		end
		local listLayout = UiTheme.supplierListLayout(metrics, listWidth, not buy, #shownCards)
		recommend.Visible = buy
		local recommendBox, recButtonBox, recTextBox = listLayout.recommend, listLayout.recButton, listLayout.recText
		if recommendBox ~= nil and recButtonBox ~= nil and recTextBox ~= nil then
			place(recommend, recommendBox)
			place(recommendButton, recButtonBox)
			place(recommendText, recTextBox)
			recommendText.TextSize = centre.textSize
			recommendLimit.MaxTextSize = if listLayout.wide then 22 else 15
		end
		for index, card in ipairs(shownCards) do
			card.frame.Position = UDim2.fromOffset(0, listLayout.cardsTop + (index - 1) * listLayout.cardPitch)
			card.frame.Size = UDim2.fromOffset(listWidth, listLayout.cardHeight)
			place(card.name, listLayout.name)
			place(card.rarity, listLayout.rarity)
			card.name.TextSize = listLayout.nameSize
			card.rarity.TextSize = centre.textSize
			local rowWidth = listWidth - 2 * listLayout.pad
			local rowLayout = UiTheme.supplierSizeRowLayout(rowWidth, not buy, listLayout.wide)
			for rowIndex, row in ipairs(card.rows) do
				row.frame.Position =
					UDim2.fromOffset(listLayout.pad, listLayout.header + (rowIndex - 1) * listLayout.rowPitch)
				row.frame.Size = UDim2.fromOffset(rowWidth, listLayout.rowHeight)
				ensurePicture(row, rowLayout.picture.w)
				if row.picture ~= nil then
					place(row.picture, rowLayout.picture)
				end
				place(row.name, rowLayout.nameLine)
				place(row.info, rowLayout.infoLine)
				place(row.minus, rowLayout.minus)
				place(row.qty, rowLayout.qty)
				place(row.plus, rowLayout.plus)
				place(row.max, rowLayout.max)
				place(row.well, {
					x = rowLayout.minus.x - 2,
					y = rowLayout.minus.y - 2,
					w = rowLayout.plus.x + rowLayout.plus.w - rowLayout.minus.x + 4,
					h = rowLayout.minus.h + 4,
				})
				if rowLayout.sell then
					place(row.sell, rowLayout.sell)
				end
				row.name.TextSize = centre.textSize
				row.info.TextSize = centre.textSize
				local stepSize = if listLayout.wide then 24 else 17
				row.minus.TextSize = stepSize
				row.plus.TextSize = stepSize
				row.qty.TextSize = if listLayout.wide then 20 else 15
				row.max.TextSize = centre.textSize
				row.sell.TextSize = centre.textSize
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

	-- Boxes come from UiTheme.supplierCentreLayout and follow the page size.
	local function applyLayout(m: UiTheme.Metrics)
		metrics = m
		renderView()
	end
	local gui = page:FindFirstAncestorOfClass("ScreenGui")
	if gui then
		UiKit.onLayout(gui, applyLayout)
		page:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			applyLayout(UiTheme.metrics(gui.AbsoluteSize.X, gui.AbsoluteSize.Y))
		end)
	else
		applyLayout(metrics)
	end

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
		if not isEnabled(recommendButton) then
			return
		end
		local supplier = summaryPart("supplier")
		local recommended = if type(supplier) == "table" then supplier.recommended else nil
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
			end
		end,
	}
end

return SupplierTab
