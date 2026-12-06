--!strict
-- Robux shop panel (CM2-46b, CM2-SHOPVIS, CM2-SHOPSCROLL): picture cards with honest computed value badges,
-- a Starter hero, a gold Owned and a "Coming soon" section, in one scrolling list with section headers; the
-- tab buttons jump to their header and light up for the section in view. Buy only asks the server to open the Roblox prompt
-- (Shop.Prompt); the server owns prices, states and every grant. The client never calls
-- MarketplaceService; it only listens for a prompt to finish (CM2-POLISH-2).
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary"))
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
local ShopView = require(Shared:WaitForChild("ShopView"))
local ShopValue = require(Shared:WaitForChild("ShopValue")) -- CM2-SHOPAPPEAL-b
local UiAssets = require(Shared:WaitForChild("UiAssets"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiSkins = require(script.Parent:WaitForChild("UiSkins") :: ModuleScript)
local DecorBadge = require(script.Parent:WaitForChild("DecorBadge") :: ModuleScript) -- CM2-DECORECON-b
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shopAction = remotes:WaitForChild("ShopAction") :: RemoteFunction
local businessAction = remotes:WaitForChild("BusinessAction") :: RemoteFunction

local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat

local BUTTON_HEIGHT = UiTheme.MinTouch
local PANEL = UiKit.Colors.Panel
local ROW = UiKit.Colors.Row
local SELECTED = UiKit.Colors.Selected
local GOLD_TEXT = UiKit.Colors.GoldText
local GOLD = UiKit.Colors.Gold
local PRIMARY = UiKit.Colors.Primary
local SAND = UiKit.Colors.Sand

local textLabel = UiKit.label
local textButton = UiKit.button

local ERROR_KEYS: { [string]: string } = {
	ComingSoon = "shopErrorComingSoon",
	AlreadyOwned = "shopErrorOwned",
	NoActiveSave = "shopErrorNoSave",
	BoostFull = "shopErrorBoostFull",
	DecorFull = "decorErrorFull", -- CM2-DECORECON-b
	RateLimited = "shopErrorBusy",
}

-- Layout ------------------------------------------------------------------------------------

local gui = UiKit.screenGui("ShopUI", 15)
local shopButton = UiKit.addRailButton("ShopButton", "shopButton", 20, "shop")
-- CM2-UIREF-HUD: the wide tile under Shop and Quests opens the shop on the passes.
local gamepassButton = UiKit.addRailButton("GamepassButton", "gamepassButton", 32, "gift")
gamepassButton:SetAttribute("TileShape", "Wide")

local panel = Instance.new("Frame")
panel.Name = "ShopPanel"
panel.BackgroundColor3 = PANEL
panel.BorderSizePixel = 0
panel.Active = true
panel.Visible = false
panel.Parent = gui
UiKit.window(panel)
UiKit.padding(panel, 12)

local title = textLabel(panel, "Title", localized("shopTitle"), 22)
UiKit.headerBand(title, "shop", "center")
title.Size = UDim2.new(0.5, 0, 0, 30)

local boostLine = textLabel(panel, "BoostLine", "", UiTheme.TextSize.Small)
boostLine.Position = UDim2.new(0.5, 0, 0, UiTheme.Festive.plaqueClear)
boostLine.Size = UDim2.new(0.5, 0, 0, 22)
boostLine.TextXAlignment = Enum.TextXAlignment.Right
boostLine.TextColor3 = GOLD_TEXT
boostLine.Visible = false

local categoryBar = Instance.new("Frame")
categoryBar.Name = "CategoryBar"
categoryBar.BackgroundTransparency = 1
categoryBar.BorderSizePixel = 0
categoryBar.ClipsDescendants = true
categoryBar.Position = UDim2.fromOffset(0, 38)
categoryBar.Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT)
UiKit.clipOutward(categoryBar)
categoryBar.Parent = panel
local barLayout = Instance.new("UIListLayout")
barLayout.FillDirection = Enum.FillDirection.Horizontal
barLayout.Padding = UDim.new(0, UiTheme.ShopCategoryBar.gap)
barLayout.SortOrder = Enum.SortOrder.LayoutOrder
barLayout.Parent = categoryBar

local footer = Instance.new("Frame")
footer.Name = "Footer"
footer.BackgroundTransparency = 1
footer.BorderSizePixel = 0
footer.Parent = panel

local productList = Instance.new("ScrollingFrame")
productList.Name = "ProductList"
productList.BackgroundTransparency = 1
productList.BorderSizePixel = 0
productList.CanvasSize = UDim2.new()
productList.AutomaticCanvasSize = Enum.AutomaticSize.Y
productList.ScrollingDirection = Enum.ScrollingDirection.Y
productList.ScrollBarThickness = 6
UiKit.clipInset(productList)
productList.Parent = panel
-- The status line (LayoutOrder -1) sits above everything; each section is a header and a grid of cards.
local listLayout = Instance.new("UIListLayout")
listLayout.FillDirection = Enum.FillDirection.Vertical
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Padding = UDim.new(0, ShopView.Layout.gap)
listLayout.Parent = productList

local status = UiKit.listStatus(productList, "ShopStatus")

local closeButton = textButton(footer, "Close", localized("shopClose"), SAND)
closeButton.AnchorPoint = Vector2.new(0, 1)
closeButton.Position = UDim2.fromScale(0, 1)
closeButton.Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT)
UiKit.setButtonKind(closeButton, "close")
UiKit.setIcon(closeButton, "close", "left")
UiKit.cornerClose(closeButton, true)

UiKit.bindDialog(gui, { frame = panel, list = productList, footer = footer }, UiTheme.Dialogs.Shop)

local categoryButtons: { [string]: TextButton } = {}
local tabs = ShopView.tabs(ShopConfig.Products)
local isTab: { [string]: boolean } = {}
for _, id in ipairs(tabs) do
	isTab[id] = true
end
panel:SetAttribute("Tabs", table.concat(tabs, ","))
local sectionList = ShopView.sections(ShopConfig.Products)
local sectionIds: { string } = {}
local headers: { [string]: TextLabel } = {}
local grids: { [string]: Frame } = {}
local gridLayouts: { [string]: UIGridLayout } = {}
for index, section in ipairs(sectionList) do
	local id = section.id
	table.insert(sectionIds, id)
	local header = textLabel(
		productList,
		"Header_" .. id,
		localized("shopCategory" .. id),
		math.min(UiTheme.Heading.textSize, ShopView.Layout.headerHeight - 6)
	)
	header.LayoutOrder = 2 * index
	header.Size = UDim2.new(1, 0, 0, ShopView.Layout.headerHeight)
	header.Visible = false
	headers[id] = header
	local grid = Instance.new("Frame")
	grid.Name = "Grid_" .. id
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.LayoutOrder = 2 * index + 1
	grid.Size = UDim2.fromScale(1, 0)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.Visible = false
	grid.Parent = productList
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellPadding = UDim2.fromOffset(ShopView.Layout.gap, ShopView.Layout.gap)
	gridLayout.FillDirection = Enum.FillDirection.Horizontal
	gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = grid
	grids[id] = grid
	gridLayouts[id] = gridLayout
end
local tabCount = #tabs
local tabGap = UiTheme.ShopCategoryBar.gap
for index, id in ipairs(tabs) do
	local button = textButton(categoryBar, "Category_" .. id, localized("shopCategory" .. id), SAND)
	button.LayoutOrder = index
	button.Size = UDim2.new(1 / tabCount, -math.ceil(tabGap * (tabCount - 1) / tabCount), 0, BUTTON_HEIGHT)
	button.TextScaled = true
	button.TextWrapped = true
	local textLimit = Instance.new("UITextSizeConstraint")
	textLimit.MaxTextSize = UiTheme.ShopCategoryBar.maxText
	textLimit.MinTextSize = UiTheme.ShopCategoryBar.minText
	textLimit.Parent = button
	categoryButtons[id] = button
end

-- State -------------------------------------------------------------------------------------

local catalog: { any }? = nil
local stats: ShopValue.Stats? = nil -- CM2-SHOPAPPEAL-b: this session's numbers from the last fetch
local boostLeft = 0
local buyInFlight = false
local openToken = 0
local active = "Starter" -- the section whose tab button is lit
local pinned: string? = nil -- a tab tapped: stays lit until the player scrolls
local pendingJump: string? = nil -- the section to scroll to once the first render has laid out
local promptTab: string? = nil -- CM2-POLISH-2: the tab lit when a Roblox prompt opened; restored when it finishes
local jumpTween: Tween? = nil
local jumpToken = 0 -- bumped by every jump, cancel and landing; a stale tween callback does nothing
local scrollByCode = false -- true while the code sets CanvasPosition (the listener ignores it)

local function formatClock(seconds: number): string
	return string.format("%02d:%02d", seconds // 60, seconds % 60)
end

local function updateBoostLabel()
	boostLine.Visible = boostLeft > 0
	if boostLeft > 0 then
		boostLine.Text = localizedFormat("shopBoostActive", formatClock(boostLeft))
	end
end

-- Cards -------------------------------------------------------------------------------------

local viewLayout = ShopView.Layout
local VIEW_DIRECTION = Vector3.new(1, 0.7, 1).Unit
local RIBBONS: { [string]: { key: string, tint: string } } = {
	OneTime = { key = "shopBadgeOneTime", tint = "Red" },
	BestValue = { key = "shopBadgeBestValue", tint = "Red" },
	OurPick = { key = "shopBadgeOurPick", tint = "Pine" },
}

type Turner = { camera: Camera, center: Vector3, distance: number }

local compactMode = false
local calm = false -- reduced motion: no hover, shine or turning (read at each render)
local turners: { Turner } = {}
local shines: { UIGradient } = {}
local viewportsUsed = 0
local turnAngle = 0
local turnConnection: RBXScriptConnection? = nil
local effectToken = 0

local function reducedMotion(): boolean
	local ok, value = pcall(function()
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

-- Ends the turning connection and the shine task, and forgets every effect of the cards on screen.
local function endEffects()
	effectToken += 1
	if turnConnection ~= nil then
		turnConnection:Disconnect()
		turnConnection = nil
	end
	turners = {}
	shines = {}
	viewportsUsed = 0
	turnAngle = 0
end

local function orbit(center: Vector3, distance: number, degrees: number): CFrame
	local direction = CFrame.Angles(0, math.rad(degrees), 0):VectorToWorldSpace(VIEW_DIRECTION)
	return CFrame.lookAt(center + direction * distance, center)
end

local function startEffects()
	if #turners > 0 and turnConnection == nil then
		turnConnection = RunService.RenderStepped:Connect(function(dt: number)
			turnAngle = (turnAngle + viewLayout.turnDegPerSec * dt) % 360
			for _, item in ipairs(turners) do
				item.camera.CFrame = orbit(item.center, item.distance, turnAngle)
			end
		end)
	end
	if #shines > 0 then
		local token = effectToken
		local gradients = shines
		task.spawn(function()
			while effectToken == token and panel.Visible do
				task.wait(viewLayout.shineEvery)
				if effectToken ~= token or not panel.Visible then
					break
				end
				for _, gradient in ipairs(gradients) do
					if gradient.Parent ~= nil then
						gradient.Offset = Vector2.new(-1, 0)
						TweenService:Create(
							gradient,
							TweenInfo.new(viewLayout.shineSeconds, Enum.EasingStyle.Linear),
							{ Offset = Vector2.new(1, 0) }
						):Play()
					end
				end
			end
		end)
	end
end

-- hide: also hide the headers and grids; a re-render keeps them so the canvas does not collapse.
local function clearRows(hide: boolean)
	endEffects()
	for _, id in ipairs(sectionIds) do
		for _, child in grids[id]:GetChildren() do
			if child:IsA("Frame") and string.sub(child.Name, 1, 8) == "Product_" then
				child:Destroy()
			end
		end
		if hide then
			headers[id].Visible = false
			grids[id].Visible = false
		end
	end
end

local buy: (key: string) -> ()

-- The list width the cells share: inside the clip padding, which already holds the scroll bar.
local function contentWidth(): number
	local inset = productList:FindFirstChild("ClipInset")
	local used = 0
	if inset ~= nil and inset:IsA("UIPadding") then
		used = inset.PaddingLeft.Offset + inset.PaddingRight.Offset
	end
	return math.max(productList.AbsoluteSize.X - used, 1)
end

-- Header size and cell size of every section (Starter: one hero cell, Soon: small cells, else the cards).
local function applyGrid()
	local width = contentWidth()
	local gap = viewLayout.gap
	local headerHeight = if compactMode then viewLayout.compactHeaderHeight else viewLayout.headerHeight
	for _, id in ipairs(sectionIds) do
		local header = headers[id]
		header.Size = UDim2.new(1, 0, 0, headerHeight)
		header.TextSize = math.min(UiTheme.Heading.textSize, headerHeight - 6)
		local gridLayout = gridLayouts[id]
		if id == "Starter" then
			local height = if compactMode then viewLayout.compactHeroHeight else viewLayout.heroHeight
			gridLayout.CellSize = UDim2.fromOffset(width, height)
			gridLayout.FillDirectionMaxCells = 1
		elseif id == ShopView.SOON then
			local cell = if compactMode then viewLayout.compactSoonCell else viewLayout.soonCell
			local height = if compactMode then viewLayout.compactSoonHeight else viewLayout.soonHeight
			gridLayout.CellSize = UDim2.fromOffset(cell, height)
			gridLayout.FillDirectionMaxCells = 0
		else
			local columns = ShopView.columns(width, compactMode)
			local cell = math.floor((width - gap * (columns - 1)) / columns)
			gridLayout.CellSize = UDim2.fromOffset(cell, ShopView.cardHeight(compactMode))
			gridLayout.FillDirectionMaxCells = columns
		end
	end
end

local function perkText(product: ShopConfig.Product, bonus: number?): string
	local category = product.category
	if category == "Passes" or category == "Boosts" then
		local key = "shopPerk" .. product.key
		if product.key == "BoostCashX2" then
			local grant = product.grant
			local seconds = if grant ~= nil and grant.boostSeconds ~= nil then grant.boostSeconds else 0
			return localizedFormat(key, seconds // 60)
		end
		return localized(key)
	elseif category == "Cash" then
		local grant = product.grant
		local money = UiTheme.formatMoney(if grant ~= nil and grant.cash ~= nil then grant.cash else 0)
		if bonus ~= nil then
			return localizedFormat("shopPerkCashBonus", money, bonus)
		end
		return localizedFormat("shopPerkCash", money)
	end
	return ""
end

-- A viewport with a clone of a tree model, framed like DecorPicture; false when the model is missing.
local function fillViewport(parent: GuiObject, path: string, turn: boolean): boolean
	local template = ArtLibrary.find(ArtLibrary.root(ReplicatedStorage), path)
	if template == nil then
		return false
	end
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Viewport"
	viewport.BackgroundTransparency = 1
	viewport.BorderSizePixel = 0
	viewport.Size = UDim2.fromScale(1, 1)
	local world = Instance.new("WorldModel")
	world.Parent = viewport
	local model = ArtLibrary.prepareClone(template)
	model.Parent = world
	local boxCFrame, size = model:GetBoundingBox()
	local center = boxCFrame.Position
	local distance = math.max(size.X, size.Y, size.Z) * 1.6
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = orbit(center, distance, 0)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	viewport.Parent = parent
	if turn then
		table.insert(turners, { camera = camera, center = center, distance = distance })
	end
	return true
end

-- The picture of a product in `frame`: the Batch 6 art once it is ready, a tree viewport, else the icon badge.
local function fillPicture(frame: GuiObject, product: ShopConfig.Product, side: number)
	local info = ShopView.picture(product.key)
	-- CM2-SHOPAPPEAL-b: an owner picture (art_product_<Key>) replaces the model viewport.
	local hasArt = info.art ~= nil and UiAssets.Pieces[info.art] ~= nil
	if info.model ~= nil and not hasArt and not compactMode and viewportsUsed < viewLayout.maxViewports then
		if fillViewport(frame, info.model, not calm) then
			viewportsUsed += 1
			return
		end
	end
	local badge = UiKit.iconBadge(frame, info.icon, math.floor(side * (info.scale or 1)), "Header")
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.fromScale(0.5, 0.5)
	local art = info.art
	if art ~= nil and UiAssets.Pieces[art] ~= nil then
		local function paint()
			local content = UiSkins.content(art)
			if content == nil or frame.Parent == nil then
				return
			end
			local found = frame:FindFirstChild("Art")
			local image: ImageLabel
			if found ~= nil and found:IsA("ImageLabel") then
				image = found
			else
				image = Instance.new("ImageLabel")
				image.Name = "Art"
				image.BackgroundTransparency = 1
				image.BorderSizePixel = 0
				image.ScaleType = Enum.ScaleType.Fit
				image.Size = UDim2.fromScale(1, 1)
				image.Parent = frame
			end
			image.Image = content
			image.ImageColor3 = UiKit.Colors.ArtTint
			badge.Visible = false
		end
		paint()
		UiSkins.onReady(paint, frame)
	end
end

local function newPictureFrame(parent: GuiObject, size: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.Name = "Picture"
	frame.BackgroundColor3 = UiKit.Colors.ListWell
	frame.BorderSizePixel = 0
	frame.Size = size
	frame.Parent = parent
	UiKit.corner(frame, UiTheme.CornerRadius.Button)
	UiKit.setCardKind(frame, "well")
	return frame
end

local function addRibbon(parent: GuiObject, badge: string)
	local spec = RIBBONS[badge]
	if spec == nil then
		return
	end
	local ribbon = textLabel(parent, "Ribbon", localized(spec.key), 12)
	ribbon.AnchorPoint = Vector2.new(1, 0)
	ribbon.Position = UDim2.new(1, -2, 0, 2)
	ribbon.Size = UDim2.fromOffset(0, 20)
	ribbon.AutomaticSize = Enum.AutomaticSize.X
	ribbon.TextXAlignment = Enum.TextXAlignment.Center
	ribbon.ZIndex = 5
	local sides = Instance.new("UIPadding")
	sides.PaddingLeft = UDim.new(0, 6)
	sides.PaddingRight = UDim.new(0, 6)
	sides.Parent = ribbon
	UiKit.setCardKind(ribbon, "tint", spec.tint)
end

-- CM2-OWNEDART: the owner's check badge at the picture's top-right once its art is ready (today's look until then).
local function addOwnedBadge(picture: GuiObject, compact: boolean)
	if UiAssets.Pieces.art_badge_owned == nil then
		return
	end
	local size = if compact then viewLayout.compactOwnedBadge else viewLayout.ownedBadge
	local inset = viewLayout.ownedBadgeInset
	local badge = Instance.new("ImageLabel")
	badge.Name = "OwnedBadge"
	badge.BackgroundTransparency = 1
	badge.BorderSizePixel = 0
	badge.Active = false
	badge.Interactable = false
	badge.ScaleType = Enum.ScaleType.Fit
	badge.ZIndex = 6
	badge.AnchorPoint = Vector2.new(1, 0)
	badge.Position = UDim2.new(1, -inset, 0, inset)
	badge.Size = UDim2.fromOffset(size, size)
	badge.Visible = false
	badge.Parent = picture
	local function paint()
		local content = UiSkins.content("art_badge_owned")
		badge.Visible = content ~= nil
		badge.Image = content or ""
	end
	paint()
	UiSkins.onReady(paint, badge)
end

-- Hover grows the card a little and back (MouseEnter and MouseLeave only); off with reduced motion.
local function addHover(card: Frame)
	if calm then
		return
	end
	local scale = Instance.new("UIScale")
	scale.Parent = card
	local function to(target: number)
		TweenService:Create(scale, TweenInfo.new(viewLayout.hoverSeconds), { Scale = target }):Play()
	end
	card.MouseEnter:Connect(function()
		to(viewLayout.hoverScale)
	end)
	card.MouseLeave:Connect(function()
		to(1)
	end)
end

-- A soft light band that sweeps over the card now and then (the shine task moves its Offset).
local function addShine(card: Frame)
	if calm then
		return
	end
	local overlay = Instance.new("Frame")
	overlay.Name = "ShineBand"
	overlay.BackgroundColor3 = UiKit.Colors.ArtTint
	overlay.BorderSizePixel = 0
	overlay.Active = false
	overlay.Interactable = false
	overlay.Size = UDim2.new(1, 12, 1, 12)
	overlay.Position = UDim2.fromOffset(-6, -6)
	overlay.ZIndex = 9
	overlay.Parent = card
	UiKit.corner(overlay, UiTheme.CornerRadius.Row)
	local gradient = Instance.new("UIGradient")
	gradient.Name = "Shine"
	gradient.Rotation = 20
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.42, 1),
		NumberSequenceKeypoint.new(0.5, 0.72),
		NumberSequenceKeypoint.new(0.58, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Offset = Vector2.new(-1, 0)
	gradient.Parent = overlay
	table.insert(shines, gradient)
end

local function newCard(
	order: number,
	product: ShopConfig.Product,
	badge: string?,
	bonus: number?,
	owned: boolean
): Frame
	local card = Instance.new("Frame")
	card.Name = "Product_" .. product.key
	card.LayoutOrder = order
	card.BackgroundColor3 = ROW
	card.BorderSizePixel = 0
	UiKit.card(card)
	UiKit.padding(card, viewLayout.pad)
	card:SetAttribute("Badge", badge)
	card:SetAttribute("BonusPercent", bonus)
	card:SetAttribute("Owned", owned)
	addHover(card)
	return card
end

-- The Buy, Owned or Coming soon button of a card, from the catalog state.
local function addAction(parent: GuiObject, entry: any, product: ShopConfig.Product): TextButton
	local state = entry.state
	local text: string
	local color: Color3
	if state == "Buy" then
		local price = if type(entry.price) == "number" then entry.price else product.price
		text = localizedFormat("shopPriceTag", price)
		color = PRIMARY
	elseif state == "Owned" then
		text = localized("shopOwned")
		color = GOLD
	else
		text = localized("shopComingSoon")
		color = SAND
	end
	local action = textButton(parent, "Action", text, color)
	if state == "Buy" then
		UiKit.onActivated(action, function()
			buy(product.key)
		end)
	else
		action.Active = false
	end
	if state == "Owned" then
		UiKit.setButtonKind(action, "owned")
	end
	return action
end

local function textOf(parent: GuiObject, name: string, text: string, size: number, color: Color3?): TextLabel
	local value = textLabel(parent, name, text, size)
	if color ~= nil then
		value.TextColor3 = color
	end
	return value
end

-- CM2-SHOPAPPEAL-b: the fallback icon of each value chip until its art_chip_<chip> is ready.
local CHIP_ICONS: { [string]: string } = { clock = "timer", trend = "cash", multiplier = "treedouglas" }

-- The value line of a card (ShopValue.line): a square chip and a Muted label, at y on the card.
local function addValueRow(card: Frame, line: ShopValue.Line, y: number, height: number, compact: boolean)
	local row = Instance.new("Frame")
	row.Name = "Value"
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.Position = UDim2.fromOffset(0, y)
	row.Size = UDim2.new(1, 0, 0, height)
	row.Parent = card

	local chip = Instance.new("Frame")
	chip.Name = "Chip"
	chip.BackgroundTransparency = 1
	chip.BorderSizePixel = 0
	chip.Size = UDim2.fromOffset(height, height)
	chip.Parent = row
	local badge = UiKit.iconBadge(chip, CHIP_ICONS[line.chip] or "cash", height, "Header")
	local art = "art_chip_" .. line.chip
	if UiAssets.Pieces[art] ~= nil then
		local function paint()
			local content = UiSkins.content(art)
			if content == nil or chip.Parent == nil then
				return
			end
			local found = chip:FindFirstChild("Art")
			local image: ImageLabel
			if found ~= nil and found:IsA("ImageLabel") then
				image = found
			else
				image = Instance.new("ImageLabel")
				image.Name = "Art"
				image.BackgroundTransparency = 1
				image.BorderSizePixel = 0
				image.ScaleType = Enum.ScaleType.Fit
				image.Size = UDim2.fromScale(1, 1)
				image.Parent = chip
			end
			image.Image = content
			image.ImageColor3 = UiKit.Colors.ArtTint
			badge.Visible = false
		end
		paint()
		UiSkins.onReady(paint, chip)
	end

	local text: string
	if line.money ~= nil and line.count ~= nil then
		text = localizedFormat(line.key, UiTheme.formatMoney(line.money), line.count)
	elseif line.money ~= nil then
		text = localizedFormat(line.key, UiTheme.formatMoney(line.money))
	else
		text = localizedFormat(line.key, line.count or 0)
	end
	local left = height + 4
	local label = textOf(row, "Text", text, if compact then 11 else 13, UiKit.Colors.Muted)
	label.Position = UDim2.fromOffset(left, 0)
	label.Size = UDim2.new(1, -left, 1, 0)
	label.TextTruncate = Enum.TextTruncate.AtEnd
end

local function buildCard(
	parent: Frame,
	order: number,
	entry: any,
	product: ShopConfig.Product,
	badge: string?,
	bonus: number?
)
	local compact = compactMode
	local pictureHeight = if compact then viewLayout.compactPicture else viewLayout.picture
	local nameHeight = if compact then viewLayout.compactName else viewLayout.name
	local perkHeight = if compact then viewLayout.compactPerk else viewLayout.perk
	local valueHeight = if compact then viewLayout.compactValue else viewLayout.value
	local card = newCard(order, product, badge, bonus, entry.state == "Owned")

	local picture = newPictureFrame(card, UDim2.new(1, 0, 0, pictureHeight))
	fillPicture(picture, product, pictureHeight)
	if entry.state == "Owned" then
		addOwnedBadge(picture, compact)
	end
	-- Owned grid cards drop the ribbon: the check badge takes that corner.
	if badge ~= nil and entry.state ~= "Owned" then
		addRibbon(picture, badge)
	end

	local name = textOf(card, "Name", localized("shopName" .. product.key), if compact then 12 else 15)
	name.Position = UDim2.fromOffset(0, pictureHeight)
	name.Size = UDim2.new(1, 0, 0, nameHeight)

	local perk = textOf(card, "Perk", perkText(product, bonus), if compact then 11 else 13, UiKit.Colors.Muted)
	perk.Position = UDim2.fromOffset(0, pictureHeight + nameHeight)
	perk.Size = UDim2.new(1, 0, 0, perkHeight)
	perk.TextWrapped = not compact
	perk.TextYAlignment = Enum.TextYAlignment.Top

	-- CM2-SHOPAPPEAL-b: what the product is worth, only with data (ShopValue).
	local line = ShopValue.line(product, entry, stats)
	if line ~= nil then
		addValueRow(card, line, pictureHeight + nameHeight + perkHeight, valueHeight, compact)
	end

	local action = addAction(card, entry, product)
	action.Position = UDim2.fromOffset(0, pictureHeight + nameHeight + perkHeight + valueHeight)
	action.Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT)
	if badge == "BestValue" then
		addShine(card)
	end
	if product.category == "PremiumDecor" then
		-- CM2-DECORECON-b: "+X% customers"
		-- CM2-SHOPAPPEAL-b A4: in the empty perk row, clear of the picture
		local bottomPx, height = ShopView.decorBadgeRow(compact, UiTheme.DecorBadge.height)
		DecorBadge.attach(card, product.key, { bottomPx = bottomPx, height = height })
	end
	card.Parent = parent
end

local function buildHero(parent: Frame, order: number, entry: any, product: ShopConfig.Product, badge: string?)
	local compact = compactMode
	local height = if compact then viewLayout.compactHeroHeight else viewLayout.heroHeight
	local side = height - 2 * viewLayout.pad
	local card = newCard(order, product, badge, nil, entry.state == "Owned")

	local picture = newPictureFrame(card, UDim2.fromOffset(side, side))
	fillPicture(picture, product, side)
	if entry.state == "Owned" then
		addOwnedBadge(picture, compact)
	end

	local left = side + 8
	local nameHeight = if compact then viewLayout.compactName else viewLayout.name
	local name = textOf(card, "Name", localized("shopName" .. product.key), nameHeight - 4)
	name.Position = UDim2.fromOffset(left, 0)
	name.Size = UDim2.new(1, -left, 0, nameHeight)
	if badge ~= nil then
		-- The ribbon sits on the card's top-right corner, clear of the name.
		name.Size = UDim2.new(1, -left - 96, 0, nameHeight)
		addRibbon(card, badge)
	end

	local grant = product.grant
	local cash = if grant ~= nil and grant.cash ~= nil then grant.cash else 0
	local reputation = if grant ~= nil and grant.reputation ~= nil then grant.reputation else 0
	local contents = textOf(
		card,
		"Contents",
		localizedFormat("shopHeroContents", UiTheme.formatMoney(cash), UiTheme.formatMoney(reputation)),
		if compact then 12 else 14,
		GOLD_TEXT
	)
	contents.Position = UDim2.fromOffset(left, nameHeight)
	-- CM2-POLISH (b): on phones the contents line runs under the ribbon (top-right), so it keeps clear of it.
	contents.Size = UDim2.new(1, -left - (if compact and badge ~= nil then 96 else 0), 0, if compact then 14 else 18)

	local multiple = ShopView.starterMultiple(ShopConfig.Products)
	if multiple ~= nil then
		local value = textOf(
			card,
			"Value",
			-- Amendment 3: phones show the short value line (the long one does not fit there).
			if compact
				then localizedFormat("shopHeroValueShort", multiple)
				else localizedFormat("shopHeroValue", multiple, localized("shopNameCashPinecone")),
			if compact then 11 else 12,
			UiKit.Colors.Muted
		)
		value.Position = UDim2.fromOffset(left, nameHeight + (if compact then 14 else 18))
		value.Size = UDim2.new(1, -left, 0, if compact then 14 else 34)
		value.TextWrapped = not compact
		value.TextYAlignment = Enum.TextYAlignment.Top
	end

	local action = addAction(card, entry, product)
	local actionWidth = if compact then 120 else 160
	action.AnchorPoint = Vector2.new(1, 1)
	action.Position = UDim2.fromScale(1, 1)
	action.Size = UDim2.fromOffset(actionWidth, BUTTON_HEIGHT)
	addShine(card)
	card.Parent = parent
end

local function buildSoon(parent: Frame, order: number, product: ShopConfig.Product)
	local compact = compactMode
	local inner = (if compact then viewLayout.compactSoonHeight else viewLayout.soonHeight) - 2 * viewLayout.pad
	local nameHeight = if compact then 26 else 28
	local chipHeight = if compact then 18 else 20
	local pictureHeight = inner - nameHeight - chipHeight - 4
	local card = newCard(order, product, nil, nil, false)

	local picture = newPictureFrame(card, UDim2.new(1, 0, 0, pictureHeight))
	fillPicture(picture, product, pictureHeight)

	local name = textOf(card, "Name", localized("shopName" .. product.key), if compact then 11 else 12)
	name.Position = UDim2.fromOffset(0, pictureHeight + 2)
	name.Size = UDim2.new(1, 0, 0, nameHeight)
	name.TextWrapped = true
	name.TextYAlignment = Enum.TextYAlignment.Top

	local chip = textOf(card, "Chip", localized("shopComingSoon"), if compact then 10 else 11, UiKit.Colors.Muted)
	chip.AnchorPoint = Vector2.new(0, 1)
	chip.Position = UDim2.fromScale(0, 1)
	chip.Size = UDim2.new(1, 0, 0, chipHeight)
	chip.TextXAlignment = Enum.TextXAlignment.Center
	if product.category == "PremiumDecor" then
		-- CM2-DECORECON-b: "+X% customers"; CM2-SHOPAPPEAL-b: at the bottom of the picture
		DecorBadge.attach(card, product.key, { bottomPx = pictureHeight - UiTheme.DecorBadge.bottomGap })
	end
	card.Parent = parent
end

-- Scroll and highlight ----------------------------------------------------------------------

local function setActive(id: string)
	active = id
	panel:SetAttribute("Category", id)
	for _, tabId in ipairs(tabs) do
		local button = categoryButtons[tabId]
		button.BackgroundColor3 = if tabId == active then SELECTED else SAND
		UiKit.setSelected(button, tabId == active)
	end
end

local function insetTop(): number
	local inset = productList:FindFirstChild("ClipInset")
	if inset ~= nil and inset:IsA("UIPadding") then
		return inset.PaddingTop.Offset
	end
	return 0
end

-- Canvas-relative tops of the visible headers, in list order, with their section ids.
local function headerTops(): ({ number }, { string })
	local tops: { number } = {}
	local ids: { string } = {}
	local base = productList.AbsolutePosition.Y - productList.CanvasPosition.Y + insetTop()
	for _, id in ipairs(sectionIds) do
		local header = headers[id]
		if header.Visible then
			table.insert(tops, header.AbsolutePosition.Y - base)
			table.insert(ids, id)
		end
	end
	return tops, ids
end

local function maxY(): number
	return math.max(productList.AbsoluteCanvasSize.Y - productList.AbsoluteWindowSize.Y, 0)
end

local function updateActive()
	if pinned ~= nil then
		setActive(pinned)
		return
	end
	local tops, ids = headerTops()
	if #ids == 0 then
		setActive("Starter")
		return
	end
	local probe = if compactMode then viewLayout.compactHeaderHeight else viewLayout.headerHeight
	setActive(ids[ShopView.activeSection(tops, productList.CanvasPosition.Y, maxY(), probe)])
end

local function setScroll(y: number)
	scrollByCode = true
	productList.CanvasPosition = Vector2.new(0, y)
	scrollByCode = false
end

local function cancelJump()
	jumpToken += 1
	if jumpTween ~= nil then
		local t = jumpTween
		jumpTween = nil
		t:Cancel()
	end
end

-- A jump always ends at its target: the tween's Completed or the safety delay, whichever comes first, sets the
-- final position.
local function jumpTo(id: string, instant: boolean)
	local header = headers[id]
	if header == nil or not header.Visible then
		return
	end
	cancelJump()
	local tops, ids = headerTops()
	local top = tops[table.find(ids, id) :: number]
	local target = ShopView.jumpTarget(top, maxY())
	pinned = id
	setActive(id)
	if instant or calm or reducedMotion() then
		setScroll(target)
	else
		local tween = TweenService:Create(
			productList,
			TweenInfo.new(viewLayout.jumpSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CanvasPosition = Vector2.new(0, target) }
		)
		local token = jumpToken -- cancelJump() at the top of jumpTo already bumped it
		local function land()
			if jumpToken ~= token then
				return
			end
			jumpToken += 1
			local t = jumpTween
			jumpTween = nil
			if t ~= nil then
				t:Cancel()
			end
			setScroll(target)
		end
		jumpTween = tween
		tween.Completed:Connect(land)
		tween:Play()
		task.delay(viewLayout.jumpSeconds + 0.05, land)
	end
end

-- After a render the layout needs a frame (Heartbeat runs even when the window is not rendering): then go to
-- the pending section or back to where the list was; applied twice because the canvas size settles late.
local function restoreScroll(keepY: number)
	local token = openToken
	local jump = pendingJump
	pendingJump = nil
	local function apply()
		if openToken ~= token or not panel.Visible then
			return false
		end
		if jump ~= nil then
			jumpTo(jump, true)
		else
			setScroll(math.min(keepY, maxY()))
		end
		return true
	end
	task.spawn(function()
		RunService.Heartbeat:Wait()
		if not apply() then
			return
		end
		RunService.Heartbeat:Wait()
		if not apply() then
			return
		end
		updateActive()
	end)
end

productList:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
	if scrollByCode or jumpTween ~= nil then
		return
	end
	pinned = nil
	updateActive()
end)

local function render()
	local keepY = productList.CanvasPosition.Y
	clearRows(catalog == nil or not panel.Visible)
	applyGrid()
	if catalog == nil or not panel.Visible then
		return
	end
	calm = reducedMotion()
	local entries: { [string]: any } = {}
	for _, entry in ipairs(catalog) do
		if type(entry) == "table" and type(entry.key) == "string" then
			entries[entry.key] = entry
		end
	end
	local products = ShopConfig.Products
	for _, section in ipairs(sectionList) do
		local id = section.id
		local parent = grids[id]
		local index = 0
		for _, product in ipairs(section.items) do
			local entry = entries[product.key]
			if id == ShopView.SOON then
				index += 1
				buildSoon(parent, index, product)
			elseif entry ~= nil then
				index += 1
				if id == "Starter" then
					buildHero(parent, index, entry, product, ShopView.badge(product, products))
				else
					buildCard(
						parent,
						index,
						entry,
						product,
						ShopView.badge(product, products),
						ShopView.bonusPercent(product, products)
					)
				end
			end
		end
		headers[id].Visible = index >= 1
		parent.Visible = index >= 1
	end
	startEffects()
	restoreScroll(keepY)
end

-- Requests ----------------------------------------------------------------------------------

local function fetchCatalog()
	local response = UiKit.request(shopAction, "Shop.Catalog", {})
	stats = nil
	if response.ok and type(response.data) == "table" and type(response.data.products) == "table" then
		catalog = response.data.products
		stats = ShopValue.clean(response.data.stats) -- CM2-SHOPAPPEAL-b
		status.Text = ""
		UiKit.setStatusError(status, false)
	else
		catalog = nil
		status.Text = localized("shopErrorUnavailable")
		UiKit.setStatusError(status, true)
	end
	local summary = UiKit.request(businessAction, "Company.GetSummary", {})
	local seconds = 0
	if summary.ok and type(summary.data) == "table" and type(summary.data.shop) == "table" then
		local value = summary.data.shop.cashBoostSeconds
		if type(value) == "number" and value > 0 then
			seconds = math.floor(value)
		end
	end
	boostLeft = seconds
	updateBoostLabel()
	render()
end

buy = function(key: string)
	if buyInFlight then
		return
	end
	buyInFlight = true
	local response = UiKit.request(shopAction, "Shop.Prompt", { productKey = key })
	buyInFlight = false
	if response.ok then
		promptTab = active
		status.Text = localized("shopPromptOpen")
		UiKit.setStatusError(status, false)
	else
		local code = response.errorCode
		local errorKey = if type(code) == "string" and ERROR_KEYS[code] ~= nil
			then ERROR_KEYS[code]
			else "shopErrorUnavailable"
		status.Text = localized(errorKey)
		UiKit.setStatusError(status, true)
	end
end

-- Open and close ----------------------------------------------------------------------------

local close: () -> ()

local function startCountdown(token: number)
	task.spawn(function()
		while panel.Visible and openToken == token do
			task.wait(1)
			if panel.Visible and openToken == token and boostLeft > 0 then
				boostLeft -= 1
				updateBoostLabel()
			end
		end
	end)
end

local function open(category: string?)
	UiKit.claimModal("Shop", close)
	openToken += 1
	panel.Visible = true
	pendingJump = if category ~= nil and isTab[category] and category ~= "Starter" then category else nil
	pinned = nil
	cancelJump()
	setScroll(0)
	setActive(pendingJump or "Starter")
	catalog = nil
	boostLeft = 0
	updateBoostLabel()
	status.Text = localized("shopLoading")
	UiKit.setStatusError(status, false)
	render()
	startCountdown(openToken)
	fetchCatalog()
end

close = function()
	promptTab = nil
	UiKit.releaseModal("Shop")
	openToken += 1
	panel.Visible = false
	cancelJump()
	pendingJump = nil
	clearRows(true)
end

-- CM2-POLISH-2: a finished (bought or cancelled) prompt clears its status and brings back the tab it opened on,
-- whatever moved the list meanwhile.
local function promptDone()
	if status.Text == localized("shopPromptOpen") then
		status.Text = ""
		UiKit.setStatusError(status, false)
	end
	if panel.Visible and promptTab ~= nil and active ~= promptTab then
		jumpTo(promptTab, true)
	end
	promptTab = nil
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

for id, button in pairs(categoryButtons) do
	UiKit.onActivated(button, function()
		jumpTo(id, false)
	end)
end

-- Cards follow the screen: cell size at once, a rebuild when the phone state flips.
UiKit.onLayout(gui, function(m)
	if m.compact ~= compactMode then
		compactMode = m.compact
		render()
	else
		applyGrid()
	end
end)
productList:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyGrid)

UiKit.onActivated(closeButton, close)
UiKit.onActivated(shopButton, function()
	if panel.Visible then
		close()
	else
		open()
	end
end)

-- CM2-SHOPAPPEAL-a: another window asks for the shop on a tab (the Get cash button: Cash).
UiKit.onShopRequested(function(category: string?)
	if panel.Visible then
		if category ~= nil then
			jumpTo(category, false)
		end
	else
		open(category)
	end
end)

UiKit.onActivated(gamepassButton, function()
	if panel.Visible and active == "Passes" then
		close()
	elseif panel.Visible then
		jumpTo("Passes", false)
	else
		open("Passes")
	end
end)

local function updateReady()
	local ready = player:GetAttribute("CompanyReady") == true
	shopButton.Visible = ready
	gamepassButton.Visible = ready
	if not ready and panel.Visible then
		close()
	end
end
player:GetAttributeChangedSignal("CompanyReady"):Connect(updateReady)
updateReady()

-- A purchase shows up as a new Robux total or a pass attribute: fetch the catalog again.
local function refetchIfOpen()
	if panel.Visible then
		fetchCatalog()
	end
end
player:GetAttributeChangedSignal("RobuxSpent"):Connect(refetchIfOpen)
for _, product in ipairs(ShopConfig.Products) do
	if product.kind == "Pass" then
		player:GetAttributeChangedSignal("Shop" .. product.key):Connect(refetchIfOpen)
	end
end
