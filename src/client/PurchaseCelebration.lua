--!strict
-- Buyer's purchase celebration (CM2-SHOPAPPEAL-c, docs/plans/CM2-SHOPAPPEAL-c.md): after the server granted a
-- premium decor, special or event tree, the event decor crate or a pass, the buyer hears the Notice sound,
-- sees sparkles and confetti and a short card "You got <item>!" with "Place it now" (decor) or "Order it now"
-- (trees). The card hides after showSeconds, on its X or after an action. Nothing here buys or grants: the
-- server sent the moment after the grant (SocialToast remote). Art: the owner's art_fx_* and art_product_<Key>
-- pictures once ready, today's UiKit look until then (no self-drawn images).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OfferRotation = require(Shared:WaitForChild("OfferRotation"))
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
local SocialToast = require(Shared:WaitForChild("SocialToast"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiSkins = require(script.Parent:WaitForChild("UiSkins") :: ModuleScript)
local Effects = require(script.Parent:WaitForChild("Effects") :: ModuleScript)

local CONFIG = UiTheme.PurchaseCelebration

local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat

local PurchaseCelebration = {}

local rng = Random.new()

-- Layout ------------------------------------------------------------------------------------

local gui = UiKit.screenGui("CelebrateUI", CONFIG.displayOrder)

-- Sparkles and confetti fly over everything here; non-interactive.
local overlay = Instance.new("Frame")
overlay.Name = "Pieces"
overlay.Size = UDim2.fromScale(1, 1)
overlay.BackgroundTransparency = 1
overlay.BorderSizePixel = 0
overlay.ClipsDescendants = true
overlay.Active = false
overlay.Interactable = false
overlay.Parent = gui

local card = Instance.new("Frame")
card.Name = "Card"
card.BorderSizePixel = 0
card.Active = true
card.Visible = false
card.Parent = gui
UiKit.card(card)
UiKit.padding(card, CONFIG.pad)

local burst = Instance.new("ImageLabel")
burst.Name = "Burst"
burst.BackgroundTransparency = 1
burst.BorderSizePixel = 0
burst.Active = false
burst.Interactable = false
burst.ScaleType = Enum.ScaleType.Fit
burst.Visible = false
burst.ZIndex = 2 -- behind the picture
burst.Parent = card

local picture = Instance.new("Frame")
picture.Name = "Picture"
picture.BackgroundTransparency = 1
picture.BorderSizePixel = 0
picture.Active = false
picture.Interactable = false
picture.ZIndex = 3
picture.Parent = card

local title = UiKit.label(card, "Title", "", UiTheme.TextSize.Title)
title.TextWrapped = true
title.TextYAlignment = Enum.TextYAlignment.Center

local actionButton = UiKit.button(card, "Action", "", UiKit.Colors.Primary)
actionButton.Visible = false

local closeButton = UiKit.button(card, "Close", localized("closeGlyph"), UiKit.Colors.Sand)
UiKit.setButtonKind(closeButton, "close")
UiKit.setIcon(closeButton, "close", "left")
UiKit.glyphClose(closeButton) -- CM2-SHOPAPPEAL-c Amendment 2: the red X alone, no "X" text beside it

local layout: UiTheme.CelebrationLayout? = nil
local shownProduct: ShopConfig.Product? = nil
local shownAction: string? = nil
local shownItem: string? = nil
local token = 0

local function setBox(item: GuiObject, placed: UiTheme.Box)
	item.AnchorPoint = Vector2.new(0, 0)
	item.Position = UDim2.fromOffset(placed.x, placed.y)
	item.Size = UDim2.fromOffset(placed.w, placed.h)
end

-- The picture: the owner's art_product_<Key>, else art_toast_star, else today's badge with the category icon.
local function fillPicture(product: ShopConfig.Product, px: number)
	picture:ClearAllChildren()
	local content = UiSkins.content("art_product_" .. product.key) or UiSkins.content("art_toast_star")
	if content ~= nil then
		local image = Instance.new("ImageLabel")
		image.Name = "Art"
		image.BackgroundTransparency = 1
		image.BorderSizePixel = 0
		image.Active = false
		image.Interactable = false
		image.ScaleType = Enum.ScaleType.Fit
		image.Image = content
		image.Size = UDim2.fromScale(1, 1)
		image.Parent = picture
	else
		UiKit.iconBadge(picture, OfferRotation.icon(product.category), px, "Header", "Cream")
	end
	picture:SetAttribute("PicturePx", px)
end

local function updateBurst()
	local content = UiSkins.content("art_fx_burst")
	burst.Visible = content ~= nil
	if content ~= nil then
		burst.Image = content
	end
end

local function hide()
	token += 1
	card.Visible = false
	shownProduct = nil
	shownAction = nil
	shownItem = nil
end

local function applyLayout(placed: UiTheme.CelebrationLayout)
	setBox(card, placed.frame)
	setBox(picture, placed.picture)
	setBox(burst, placed.burst)
	setBox(title, placed.title)
	setBox(closeButton, placed.close)
	setBox(actionButton, placed.action)
	local product = shownProduct
	if product ~= nil and picture:GetAttribute("PicturePx") ~= placed.picture.w then
		fillPicture(product, placed.picture.w)
	end
end

UiKit.onLayout(gui, function(m)
	title.TextSize = if m.compact then UiTheme.TextSize.Body else UiTheme.TextSize.Title
	layout = UiTheme.celebrationLayout(m)
	local placed = layout
	if placed == nil then
		hide()
	else
		applyLayout(placed)
	end
end)
UiSkins.onReady(updateBurst, burst)

-- Pieces ------------------------------------------------------------------------------------

-- One sparkle or confetti piece: the owner's art when it is ready, else a plain coloured frame.
local function piece(artName: string): GuiObject
	local sizeRange = CONFIG.pieceSize
	local size = rng:NextInteger(sizeRange[1], sizeRange[2])
	local content = UiSkins.content(artName)
	local made: GuiObject
	if content ~= nil then
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.ScaleType = Enum.ScaleType.Fit
		image.Image = content
		made = image
	else
		local frame = Instance.new("Frame")
		local names = CONFIG.colorNames
		frame.BackgroundColor3 = UiKit.Colors[names[rng:NextInteger(1, #names)]]
		made = frame
	end
	made.Name = artName
	made.AnchorPoint = Vector2.new(0.5, 0.5)
	made.Size = UDim2.fromOffset(size, size)
	made.BorderSizePixel = 0
	made.Active = false
	made.Interactable = false
	made.Parent = overlay
	return made
end

local function play(item: GuiObject, goal: { [string]: any })
	local tween = TweenService:Create(item, TweenInfo.new(CONFIG.seconds, Enum.EasingStyle.Quad), goal)
	tween.Completed:Once(function()
		item:Destroy()
	end)
	tween:Play()
end

-- Sparkles burst out from the screen centre and fade; confetti falls from the top edge.
local function spawnPieces()
	for _ = 1, CONFIG.sparkles do
		local sparkle = piece("art_fx_sparkle")
		sparkle.Position = UDim2.fromScale(0.5, 0.4)
		local angle = rng:NextNumber(0, 2 * math.pi)
		local distance = rng:NextNumber(60, 160)
		local goal: { [string]: any } = {
			Position = UDim2.new(0.5, math.cos(angle) * distance, 0.4, math.sin(angle) * distance),
			Rotation = 180,
		}
		if sparkle:IsA("ImageLabel") then
			goal.ImageTransparency = 1
		else
			goal.BackgroundTransparency = 1
		end
		play(sparkle, goal)
	end
	for _ = 1, CONFIG.confetti do
		local confetti = piece("art_fx_confetti")
		local x = rng:NextNumber()
		confetti.Position = UDim2.fromScale(x, 0)
		play(confetti, {
			Position = UDim2.fromScale(x, 1),
			Rotation = if rng:NextInteger(0, 1) == 0 then -360 else 360,
		})
	end
end

-- Card --------------------------------------------------------------------------------------

-- Amendment 1: the pointer on the card or its action button holds the card open, for at most
-- holdMaxSeconds past its own time.
local cardHovered = false
local actionHovered = false
card.MouseEnter:Connect(function()
	cardHovered = true
end)
card.MouseLeave:Connect(function()
	cardHovered = false
end)
actionButton.MouseEnter:Connect(function()
	actionHovered = true
end)
actionButton.MouseLeave:Connect(function()
	actionHovered = false
end)

local function hideLater(seconds: number)
	local mine = token
	local deadline = os.clock() + seconds + CONFIG.holdMaxSeconds
	local function check()
		if token ~= mine then
			return
		end
		if (cardHovered or actionHovered) and os.clock() < deadline then
			task.delay(0.5, check)
		else
			hide()
		end
	end
	task.delay(seconds, check)
end

-- The sound, the pieces and (where the card has room) the card; a new play replaces the shown card.
function PurchaseCelebration.play(product: ShopConfig.Product)
	Effects.play("Notice")
	spawnPieces()
	local placed = layout
	if placed == nil then
		return
	end
	token += 1
	shownProduct = product
	local action, item = SocialToast.action(product)
	shownAction = action
	shownItem = item
	title.Text = localizedFormat("celebrateGot", localized((ShopConfig.textKeys(product))))
	if action == "Place" then
		actionButton.Text = localized("celebratePlace")
	elseif action == "Order" then
		actionButton.Text = localized("celebrateOrder")
	end
	actionButton.Visible = action ~= nil
	updateBurst()
	fillPicture(product, placed.picture.w)
	applyLayout(placed)
	card.Visible = true
	hideLater(CONFIG.showSeconds)
end

UiKit.onActivated(closeButton, hide)
UiKit.onActivated(actionButton, function()
	local action = shownAction
	if not card.Visible or not actionButton.Visible or action == nil then
		return
	end
	if action == "Place" then
		local item = shownItem
		UiKit.closeModals()
		UiKit.requestDecorPlace(item)
		hide()
	elseif action == "Order" then
		if UiKit.isComputerOpen() then
			UiKit.requestSupplier()
			hide()
		else
			token += 1
			title.Text = localized("tutorialComputer")
			actionButton.Visible = false
			hideLater(CONFIG.hintSeconds)
		end
	end
end)

-- Studio report: whether the card shows and its action ("Place", "Order"; nil without a button).
function PurchaseCelebration.report(): { shown: boolean, action: string? }
	return {
		shown = card.Visible,
		action = if card.Visible and actionButton.Visible then shownAction else nil,
	}
end

return PurchaseCelebration
