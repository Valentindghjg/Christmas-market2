--!strict
-- Decor shop panel (CM2-DECO1, docs/plans/CM2-DECO1.md): the on-sale cash decorations from the
-- company summary (`summary.decorShop.items`) in a grid, each with a picture of its landed model.
-- It only sends Decor.Buy {itemId} through the validated BusinessAction remote; the server owns
-- the gate, prices and the crate cap. The greyed Buy button is not an authority boundary.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary"))
local DecorShop = require(Shared:WaitForChild("DecorShop"))
local GameConfig = require(Shared:WaitForChild("GameConfig")) -- CM2-COCOA1
local ShopConfig = require(Shared:WaitForChild("ShopConfig")) -- CM2-DECORECON-b
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiSkins = require(script.Parent:WaitForChild("UiSkins") :: ModuleScript)
local DecorBadge = require(script.Parent:WaitForChild("DecorBadge") :: ModuleScript) -- CM2-DECORECON-a
local LotManager = require(script.Parent:WaitForChild("LotManager") :: ModuleScript)

local DecorShopPanel = {}

export type Panel = { render: (summary: any?) -> () }

local MODAL_ID = "Decor"
local BUTTON_HEIGHT = UiTheme.MinTouch
local CLOSE_WIDTH = 120
local SCROLL_BAR = 6
local CELL_PAD = 6
local LINE_HEIGHT = 18
local PRICE_HEIGHT = 24 -- CM2-LIVEFIX1: the price pill

local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat
local textLabel = UiKit.label
local textButton = UiKit.button

local PANEL = UiKit.Colors.Panel
local ROW = UiKit.Colors.Row
local PRIMARY = UiKit.Colors.Primary
local SAND = UiKit.Colors.Sand
local GOLD = UiKit.Colors.Gold
local SNOW = UiKit.Colors.Snow
local ROBUX_TAG_INSET = 6
local ROBUX_TAG_HEIGHT = 22
local PREMIUM_ORDER = 100 -- CM2-DECORECON-b: premium cells after the cash and cocoa cells

local ERROR_KEYS: { [string]: string } = {
	InsufficientFunds = "insufficientFunds",
	DecorFull = "decorErrorFull",
	RateLimited = "shopErrorBusy",
	DuplicateRequest = "shopErrorBusy",
}

-- CM2-DECORECON-b: Shop.Prompt refusals of a premium (Robux) decor; anything else is "unavailable".
local PROMPT_ERROR_KEYS: { [string]: string } = {
	ComingSoon = "shopErrorComingSoon",
	NoActiveSave = "shopErrorNoSave",
	DecorFull = "decorErrorFull",
	RateLimited = "shopErrorBusy",
}

local function isNumber(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- The on-sale rows of a summary: { id, price, count } for known ids only.
local function itemsOf(summary: any?): { any }
	local rows = {}
	local shop = if type(summary) == "table" then summary.decorShop else nil
	local items = if type(shop) == "table" and type(shop.items) == "table" then shop.items else {}
	for _, item in ipairs(items) do
		if type(item) == "table" and DecorShop.isItem(item.id) and isNumber(item.price) then
			table.insert(rows, item)
		end
	end
	return rows
end

-- CM2-COCOA1: the machine view of a summary ({onSale, price, owned, placed}), or nil.
local COCOA_ID = GameConfig.CocoaMachine.Id

local function cocoaOf(summary: any?): any?
	local cocoa = if type(summary) == "table" then summary.cocoa else nil
	if type(cocoa) == "table" and isNumber(cocoa.price) then
		return cocoa
	end
	return nil
end

-- CM2-DECORECON-b: a premium decor cell exists only while its model has landed (never the fallback).
local function hasModel(id: string): boolean
	return ArtLibrary.find(ArtLibrary.root(ReplicatedStorage), DecorShop.artPath(id)) ~= nil
end

-- CM2-DECORECON-b: the "Robux" tag at the top right of a premium cell's picture.
local function addRobuxTag(cell: Frame)
	local tag = textLabel(cell, "RobuxTag", localized("decorRobuxTag"), UiTheme.TextSize.Small)
	tag.AnchorPoint = Vector2.new(1, 0)
	tag.Position = UDim2.new(1, -ROBUX_TAG_INSET, 0, ROBUX_TAG_INSET)
	tag.Size = UDim2.fromOffset(0, ROBUX_TAG_HEIGHT)
	tag.AutomaticSize = Enum.AutomaticSize.X
	tag.BackgroundColor3 = GOLD
	tag.BackgroundTransparency = 0
	tag.TextColor3 = SNOW
	tag.ZIndex = cell.ZIndex + 3
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, ROBUX_TAG_INSET)
	padding.PaddingRight = UDim.new(0, ROBUX_TAG_INSET)
	padding.Parent = tag
	UiKit.corner(tag, ROBUX_TAG_INSET)
end

-- A ViewportFrame with a clone of the landed model, or nil when the model is missing.
local function buildPicture(cell: Frame, id: string, share: number): GuiObject?
	local template = ArtLibrary.find(ArtLibrary.root(ReplicatedStorage), DecorShop.artPath(id))
	if template == nil then
		return nil
	end
	-- CM2-DECOPICS: the owner's picture first (the model must still exist, DECO1 R1).
	local content = UiSkins.content("art_decor_" .. id)
	if content ~= nil then
		local image = Instance.new("ImageLabel")
		image.Name = "Picture"
		image.BackgroundTransparency = 1
		image.BorderSizePixel = 0
		image.Size = UDim2.fromScale(1, share)
		image.Image = content
		image.ScaleType = Enum.ScaleType.Fit
		image.Parent = cell
		return image
	end
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Picture"
	viewport.BackgroundTransparency = 1
	viewport.BorderSizePixel = 0
	viewport.Size = UDim2.fromScale(1, share)
	local world = Instance.new("WorldModel")
	world.Parent = viewport
	local model = ArtLibrary.prepareClone(template)
	model.Parent = world
	local boxCFrame, size = model:GetBoundingBox()
	local center = boxCFrame.Position
	local maxSize = math.max(size.X, size.Y, size.Z)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(center + Vector3.new(1, 0.7, 1).Unit * (maxSize * 1.6), center)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	viewport.Parent = cell
	return viewport
end

function DecorShopPanel.new(context: LotManager.TabContext): Panel
	-- Layout --------------------------------------------------------------------------------

	local gui = UiKit.screenGui("DecorUI", 15)
	local railButton = UiKit.addRailButton("DecorButton", "decorButton", 15, "decorshop")

	local panel = Instance.new("Frame")
	panel.Name = "DecorShopPanel"
	panel.BackgroundColor3 = PANEL
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Visible = false
	panel.Parent = gui
	UiKit.window(panel)
	UiKit.padding(panel, 12)

	local title = textLabel(panel, "Title", localized("decorShopTitle"), UiTheme.TextSize.Title)
	UiKit.headerBand(title, "decorshop", "center")
	title.Size = UDim2.new(1, 0, 0, 30)

	local grid = Instance.new("ScrollingFrame")
	grid.Name = "Grid"
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.CanvasSize = UDim2.new()
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.ScrollingDirection = Enum.ScrollingDirection.Y
	grid.ScrollBarThickness = SCROLL_BAR
	UiKit.clipInset(grid)
	grid.Parent = panel
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.FillDirection = Enum.FillDirection.Horizontal
	gridLayout.CellPadding = UDim2.fromOffset(UiTheme.DecorShopGrid.gap, UiTheme.DecorShopGrid.gap)
	gridLayout.Parent = grid

	local footer = Instance.new("Frame")
	footer.Name = "Footer"
	footer.BackgroundTransparency = 1
	footer.BorderSizePixel = 0
	footer.Parent = panel

	local status = textLabel(footer, "Status", "", UiTheme.TextSize.Small)
	status.Size = UDim2.fromScale(1, 1) -- CM2-POLISH-2: the Close sits on the corner on every screen
	status.TextWrapped = true

	local closeButton = textButton(footer, "CloseButton", localized("closeGlyph"), SAND)
	closeButton.AnchorPoint = Vector2.new(1, 1)
	closeButton.Position = UDim2.fromScale(1, 1)
	closeButton.Size = UDim2.fromOffset(CLOSE_WIDTH, BUTTON_HEIGHT)
	UiKit.setButtonKind(closeButton, "close")
	UiKit.setIcon(closeButton, "close", "left")
	UiKit.cornerClose(closeButton, true)

	local spec = UiTheme.Dialogs.Decor
	UiKit.bindDialog(gui, { frame = panel, list = grid, footer = footer, rightHeader = title }, spec)
	UiKit.onLayout(gui, function(m)
		-- CM2-POLISH-2 B7: on desktop Get cash docks at the footer's right end.
		status.Size = if m.compact then UDim2.fromScale(1, 1) else UDim2.new(1, -148, 1, 0)
		local box = UiTheme.dialogLayout(m, spec).list
		local width = if box then box.w else grid.AbsoluteSize.X
		-- CM2-LIVEFIX1: the cells share the width inside the clip padding (no empty strip).
		local pad = UiTheme.clipPadding(SCROLL_BAR)
		local cols, cellW, cellH = UiTheme.decorShopCell(width - pad.left - pad.right, m.compact)
		gridLayout.CellSize = UDim2.fromOffset(cellW, cellH)
		gridLayout.FillDirectionMaxCells = cols
	end)

	-- State ---------------------------------------------------------------------------------

	local items: { any } = {} -- the last summary.decorShop.items from the server
	local cocoa: any? = nil -- CM2-COCOA1: the last summary.cocoa from the server
	local crate: { [string]: number } = {} -- CM2-DECORECON-b: id -> count from the last summary.decorCrate
	local shopAction: RemoteFunction? = nil -- CM2-DECORECON-b: found on the first premium buy
	local cash = 0
	local inFlight = false
	local cells: { [string]: Frame } = {}

	local function isReady(): boolean
		return player:GetAttribute("CompanyReady") == true
	end

	-- Cells ---------------------------------------------------------------------------------

	local buy: (id: string) -> ()

	local function buildCell(id: string): Frame
		local cell = Instance.new("Frame")
		cell.Name = "Item_" .. id
		cell.BackgroundColor3 = ROW
		cell.BorderSizePixel = 0
		UiKit.card(cell)

		local share = UiTheme.DecorShopGrid.pictureShare
		-- CM2-LIVEFIX1: the picture sits in a well plate (main-shop art-plate style).
		local well = Instance.new("Frame")
		well.Name = "PictureWell"
		well.Position = UDim2.fromOffset(CELL_PAD, CELL_PAD)
		well.Size = UDim2.new(1, -2 * CELL_PAD, share, -CELL_PAD)
		well.BackgroundColor3 = UiKit.Colors.ListWell
		well.BorderSizePixel = 0
		UiKit.corner(well, UiTheme.CornerRadius.Button)
		UiKit.setCardKind(well, "well")
		well.Parent = cell
		if buildPicture(well, id, 1) == nil then
			-- Studio override only: the gate is open without a landed model.
			local picture = textLabel(well, "Picture", "", UiTheme.TextSize.Small)
			picture.Size = UDim2.fromScale(1, 1)
			UiKit.setIcon(picture, "decorshop", "top")
		end

		local body = Instance.new("Frame")
		body.Name = "Body"
		body.BackgroundTransparency = 1
		body.BorderSizePixel = 0
		body.Position = UDim2.fromScale(0, share)
		body.Size = UDim2.fromScale(1, 1 - share)
		body.Parent = cell
		local bodyPadding = Instance.new("UIPadding")
		bodyPadding.PaddingLeft = UDim.new(0, CELL_PAD)
		bodyPadding.PaddingRight = UDim.new(0, CELL_PAD)
		bodyPadding.PaddingBottom = UDim.new(0, CELL_PAD)
		bodyPadding.Parent = body

		local name = textLabel(body, "Name", localized(DecorShop.nameKey(id)), UiTheme.TextSize.Body)
		name.Size = UDim2.new(1, 0, 0, LINE_HEIGHT)

		-- CM2-LIVEFIX1: a prominent price pill and the owned count at the right.
		local price = textLabel(body, "Price", "", UiTheme.TextSize.Body)
		price.Position = UDim2.fromOffset(0, LINE_HEIGHT)
		price.Size = UDim2.fromOffset(0, PRICE_HEIGHT)
		price.AutomaticSize = Enum.AutomaticSize.X
		price.TextScaled = false
		price.TextSize = UiTheme.TextSize.Body
		local pricePadding = Instance.new("UIPadding")
		pricePadding.PaddingLeft = UDim.new(0, 8)
		pricePadding.PaddingRight = UDim.new(0, 8)
		pricePadding.Parent = price
		UiKit.setCardKind(price, "tint", "Header")

		local owned = textLabel(body, "Owned", "", UiTheme.TextSize.Small)
		owned.AnchorPoint = Vector2.new(1, 0)
		owned.Position = UDim2.new(1, 0, 0, LINE_HEIGHT)
		owned.Size = UDim2.new(0.4, 0, 0, PRICE_HEIGHT)
		owned.TextXAlignment = Enum.TextXAlignment.Right

		local button = textButton(body, "BuyButton", localized("shopBuy"), PRIMARY)
		button.AnchorPoint = Vector2.new(0, 1)
		button.Position = UDim2.fromScale(0, 1)
		button.Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT)
		UiKit.onActivated(button, function()
			-- CM2-POLISH A2 (F3c): a Buy locked only by cash shows the Get cash button.
			if button:GetAttribute("CashShort") == true then
				UiKit.noteShortfall()
			elseif button.Active then
				buy(id)
			end
		end)

		-- CM2-DECORECON-a: "+X% customers"; CM2-LIVEFIX1: taller chip at the well bottom.
		DecorBadge.attach(cell, id, { height = UiTheme.DecorShopGrid.badgeHeight })
		if DecorShop.isPremium(id) then
			addRobuxTag(cell) -- CM2-DECORECON-b
		end
		cell.Parent = grid
		return cell
	end

	local function renderCells()
		local seen: { [string]: boolean } = {}
		for index, item in ipairs(items) do
			local id = item.id :: string
			seen[id] = true
			local cell = cells[id]
			if cell == nil then
				cell = buildCell(id)
				cells[id] = cell
			end
			cell.LayoutOrder = index
			local body = cell:FindFirstChild("Body") :: Frame
			local price = body:FindFirstChild("Price") :: TextLabel
			local owned = body:FindFirstChild("Owned") :: TextLabel
			local button = body:FindFirstChild("BuyButton") :: TextButton
			price.Text = localizedFormat("eventPriceCash", UiTheme.formatMoney(item.price))
			owned.Text = localizedFormat("decorOwned", if isNumber(item.count) then item.count else 0)
			local enabled = not inFlight and cash >= item.price
			local short = not inFlight and cash < item.price
			UiKit.setEnabled(button, enabled, PRIMARY)
			button.Active = enabled or short
			button:SetAttribute("CashShort", short or nil)
		end
		-- CM2-COCOA1: the machine cell after the decor rows.
		if cocoa ~= nil and cocoa.onSale == true then
			seen[COCOA_ID] = true
			local cell = cells[COCOA_ID]
			if cell == nil then
				cell = buildCell(COCOA_ID)
				cells[COCOA_ID] = cell
			end
			cell.LayoutOrder = #items + 1
			local body = cell:FindFirstChild("Body") :: Frame
			local price = body:FindFirstChild("Price") :: TextLabel
			local owned = body:FindFirstChild("Owned") :: TextLabel
			local button = body:FindFirstChild("BuyButton") :: TextButton
			local isOwned = cocoa.owned == true
			price.Text = localizedFormat("eventPriceCash", UiTheme.formatMoney(cocoa.price))
			owned.Text = ""
			button.Text = localized(if isOwned then "cocoaOwned" else "shopBuy")
			UiKit.setButtonKind(button, if isOwned then "owned" else nil)
			local enabled = not inFlight and not isOwned and cash >= cocoa.price
			local short = not inFlight and not isOwned and cash < cocoa.price
			UiKit.setEnabled(button, enabled, PRIMARY)
			button.Active = enabled or short
			button:SetAttribute("CashShort", short or nil)
		end
		-- CM2-DECORECON-b: one Robux cell per premium id whose model exists; no ID = "Coming soon".
		for index, id in ipairs(GameConfig.PremiumDecor.Ids) do
			local product = ShopConfig.byKey(id)
			if product ~= nil and hasModel(id) then
				seen[id] = true
				local cell = cells[id]
				if cell == nil then
					cell = buildCell(id)
					cells[id] = cell
				end
				cell.LayoutOrder = PREMIUM_ORDER + index
				local body = cell:FindFirstChild("Body") :: Frame
				local price = body:FindFirstChild("Price") :: TextLabel
				local owned = body:FindFirstChild("Owned") :: TextLabel
				local button = body:FindFirstChild("BuyButton") :: TextButton
				local count = crate[id]
				price.Text = localizedFormat("shopPrice", product.price)
				owned.Text = if isNumber(count) and count > 0 then localizedFormat("decorOwned", count) else ""
				button.Text = localized(if product.ready then "shopBuy" else "shopComingSoon")
				local enabled = product.ready and not inFlight
				UiKit.setEnabled(button, enabled, PRIMARY)
				button.Active = enabled
				button:SetAttribute("CashShort", nil)
			end
		end
		for id, cell in pairs(cells) do
			if not seen[id] then
				cell:Destroy()
				cells[id] = nil
			end
		end
	end

	-- Buy -----------------------------------------------------------------------------------

	-- CM2-DECORECON-b: a premium decor only asks the server for the Roblox prompt; the grant comes
	-- with the receipt and the crate count with the next summary.
	local function promptPremium(id: string)
		if shopAction == nil then
			shopAction = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShopAction") :: RemoteFunction
		end
		local response = UiKit.request(shopAction :: RemoteFunction, "Shop.Prompt", { productKey = id })
		if response.ok then
			status.Text = localized("shopPromptOpen")
			UiKit.setStatusError(status, false)
		else
			local code = response.errorCode
			local errorKey = if type(code) == "string" then PROMPT_ERROR_KEYS[code] else nil
			status.Text = localized(errorKey or "shopErrorUnavailable")
			UiKit.setStatusError(status, true)
		end
	end

	-- CM2-POLISH-2: a finished (bought or cancelled) premium prompt clears its status.
	local function promptDone()
		if status.Text == localized("shopPromptOpen") then
			status.Text = ""
			UiKit.setStatusError(status, false)
		end
	end
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number)
		if userId == player.UserId then
			promptDone()
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(who: Player)
		if who == player then
			promptDone()
		end
	end)

	buy = function(id: string)
		if inFlight then
			return
		end
		inFlight = true
		renderCells()
		if DecorShop.isPremium(id) then
			promptPremium(id)
			inFlight = false
			renderCells()
			return
		end
		local isCocoa = id == COCOA_ID -- CM2-COCOA1: Cocoa.Buy {}
		local response = if isCocoa
			then context.request("Cocoa.Buy", {})
			else context.request("Decor.Buy", { itemId = id })
		inFlight = false
		if response.ok then
			status.Text = localized("decorBought")
			UiKit.setStatusError(status, false)
		else
			local code = response.errorCode
			local errorKey = if type(code) == "string" then ERROR_KEYS[code] else nil
			if isCocoa and code == "AlreadyOwned" then
				errorKey = "shopErrorOwned"
			end
			status.Text = localized(errorKey or "rewardErrorFailed")
			UiKit.setStatusError(status, true)
		end
		renderCells()
		context.refresh()
	end

	-- Open and close ------------------------------------------------------------------------

	local close: () -> ()

	local function open()
		UiKit.claimModal(MODAL_ID, close)
		panel.Visible = true
		status.Text = ""
		UiKit.setStatusError(status, false)
		renderCells()
		task.spawn(context.refresh)
	end

	close = function()
		UiKit.releaseModal(MODAL_ID)
		panel.Visible = false
	end

	UiKit.onActivated(closeButton, close)
	UiKit.onActivated(railButton, function()
		if panel.Visible then
			close()
		else
			open()
		end
	end)

	local function update()
		local shown = isReady() and (#items > 0 or (cocoa ~= nil and cocoa.onSale == true)) -- CM2-COCOA1
		railButton.Visible = shown
		if panel.Visible and not shown then
			close()
		end
	end

	player:GetAttributeChangedSignal("CompanyReady"):Connect(update)
	update()

	local function render(summary: any?)
		items = itemsOf(summary)
		cocoa = cocoaOf(summary) -- CM2-COCOA1
		crate = DecorShop.crateCounts(if type(summary) == "table" then summary.decorCrate else nil) -- CM2-DECORECON-b A3
		cash = if type(summary) == "table" and isNumber(summary.cash) then summary.cash else 0
		update()
		if panel.Visible then
			renderCells()
		end
	end

	return { render = render }
end

return DecorShopPanel
