--!strict
-- Rotating offer popup (CM2-OFFERPOP): 5 minutes after a save loads, and every 5 minutes after that, one buyable
-- Robux product shows for 20 seconds in the festive window style; the products take turns. Kid-safe: no pressure
-- wording, and a slot is skipped during the tutorial or while a window is open. Buy only asks the server for the
-- Roblox prompt (Shop.Prompt); the server owns prices, states and every grant. The client never calls
-- MarketplaceService.
-- CM2-SHOPAPPEAL-a: offers come at the moment of need. The server pushes its moments (OfferMoment), the client
-- notes its own (UiKit.noteOfferMoment); a moment waits up to pendingSeconds for a free screen. Every slot asks
-- the server (Shop.OfferAsk), which keeps the budget and picks the product; the rotation only fills gaps.
-- "Not now" mutes the moment for the session; "Get cash" follows every "Not enough cash" (not budgeted).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local OfferRotation = require(Shared:WaitForChild("OfferRotation"))
local SpawnPopups = require(Shared:WaitForChild("SpawnPopups"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiSkins = require(script.Parent:WaitForChild("UiSkins") :: ModuleScript)
local DecorBadge = require(script.Parent:WaitForChild("DecorBadge") :: ModuleScript) -- CM2-SHOPAPPEAL-b
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shopAction = remotes:WaitForChild("ShopAction") :: RemoteFunction
local offerMoment = remotes:WaitForChild("OfferMoment") :: RemoteEvent

local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat

local PANEL = UiKit.Colors.Panel
local PRIMARY = UiKit.Colors.Primary
local SAND = UiKit.Colors.Sand
local MUTED = UiKit.Colors.Muted

-- Copy of the ShopPanel map: the same server error codes read the same here.
local ERROR_KEYS: { [string]: string } = {
	ComingSoon = "shopErrorComingSoon",
	AlreadyOwned = "shopErrorOwned",
	NoActiveSave = "shopErrorNoSave",
	BoostFull = "shopErrorBoostFull",
	DecorFull = "decorErrorFull", -- CM2-DECORECON-b
	RateLimited = "shopErrorBusy",
}

-- Layout ------------------------------------------------------------------------------------

local gui = UiKit.screenGui("OfferUI", 14)

local panel = Instance.new("Frame")
panel.Name = "OfferPopup"
panel.BackgroundColor3 = PANEL
panel.BorderSizePixel = 0
panel.Active = true
panel.Visible = false
panel.Parent = gui
UiKit.window(panel, { garland = false }) -- CM2-OFFERFIX: no garland over the "From the shop" row
UiKit.padding(panel, UiTheme.OfferPopup.pad)

local fromLabel = UiKit.label(panel, "From", localized("offerFrom"), UiTheme.TextSize.Small)
fromLabel.TextColor3 = MUTED

local nameLabel = UiKit.label(panel, "Name", "", 18)

local descriptionLabel = UiKit.label(panel, "Description", "", UiTheme.TextSize.Small)
descriptionLabel.TextWrapped = true
descriptionLabel.TextYAlignment = Enum.TextYAlignment.Top
descriptionLabel.TextTruncate = Enum.TextTruncate.AtEnd

-- CM2-SHOPAPPEAL-b: a premium decor offer shows its "+X% customers" chip (DecorBadge) in this box.
local customersChip = Instance.new("Frame")
customersChip.Name = "CustomersChip"
customersChip.BackgroundTransparency = 1
customersChip.BorderSizePixel = 0
customersChip.Visible = false
customersChip.Parent = panel

local priceLabel = UiKit.label(panel, "Price", "", 15)
priceLabel.TextWrapped = true

local buyButton = UiKit.button(panel, "Buy", localized("shopBuy"), PRIMARY)

-- CM2-SHOPAPPEAL-a: "Not now" mutes this moment for the session; the X only hides.
local notNowButton = UiKit.button(panel, "NotNow", localized("offerNotNow"), SAND)

local closeButton = UiKit.button(panel, "Close", localized("closeGlyph"), SAND)
UiKit.setButtonKind(closeButton, "close")
UiKit.setIcon(closeButton, "close", "left")
UiKit.cornerClose(closeButton)

-- CM2-SHOPAPPEAL-a: "Get cash" under the toast row after a "Not enough cash"; opens the shop on Cash.
local getCashButton = UiKit.button(gui, "GetCash", localized("offerGetCash"), PRIMARY)
getCashButton.Visible = false

local badge: GuiObject? = nil
local shownProduct: ShopConfig.Product? = nil
local layout: UiTheme.OfferPopupLayout? = nil
local getCashBox: UiTheme.Box? = nil
local getCashMetrics: UiTheme.Metrics? = nil

local function setBox(item: GuiObject, placed: UiTheme.Box)
	item.AnchorPoint = Vector2.new(0, 0)
	item.Position = UDim2.fromOffset(placed.x, placed.y)
	item.Size = UDim2.fromOffset(placed.w, placed.h)
end

-- State -------------------------------------------------------------------------------------

local shownKey: string? = nil
local shownTrigger: string? = nil
local token = 0
local buyInFlight = false
local nextAt: number? = nil
-- CM2-SHOPAPPEAL-a: the newest moment waiting for a free screen.
local pending: { trigger: string, untilAt: number }? = nil
local getCashToken = 0
local getCashShown = false
-- CM2-SHOPAPPEAL-b A2: a buy error shows in the From line; on phones it takes that line back from the chip.
local fromError = false

local function setState(value: string)
	gui:SetAttribute("OfferState", value)
end
setState("Waiting")

local function updateGetCash()
	local placed = getCashBox
	local visible = getCashShown and placed ~= nil and not panel.Visible
	if visible and placed ~= nil then
		setBox(getCashButton, placed)
	end
	getCashButton.Visible = visible
end

-- CM2-RC10-FIX4: Get cash follows the open window (Lot Manager header, hidden over any other window).
local function placeGetCash()
	getCashBox = if getCashMetrics
		then UiTheme.getCashBox(getCashMetrics, UiKit.heldModal() or (if UiKit.baseLayerOpen() then "Base" else nil))
		else nil
	-- CM2-POLISH-2 B7: over the decor shop (DecorUI is 15) Get cash draws on top.
	gui.DisplayOrder = if getCashBox ~= nil and UiKit.heldModal() == "Decor" then 16 else 14
	updateGetCash()
end

local function hideGetCash()
	getCashToken += 1
	getCashShown = false
	updateGetCash()
end

local function hide()
	if not panel.Visible then
		return
	end
	token += 1
	shownKey = nil
	shownTrigger = nil
	panel.Visible = false
	-- CM2-POLISH-2: a closed offer reads "Closed"; "Prompted" (and other states) stay.
	if gui:GetAttribute("OfferState") == "Shown" then
		setState("Closed")
	end
	UiKit.releaseModal("Offer")
	updateGetCash()
end

-- The owner's product picture (art_product_<Key>; Shortfall: art_offer_cash), or nil while it is not ready.
local function pictureContent(product: ShopConfig.Product, trigger: string?): string?
	local name = if trigger == "Shortfall" then "art_offer_cash" else "art_product_" .. product.key
	return UiSkins.content(name)
end

-- The picture is destroyed and rebuilt for every offer (it depends on the product): the owner's picture when it
-- is ready, else today's badge with the category icon.
local function buildBadge(product: ShopConfig.Product, placed: UiTheme.Box)
	if badge ~= nil then
		badge:Destroy()
		badge = nil
	end
	local content = pictureContent(product, shownTrigger)
	local built: GuiObject
	if content ~= nil then
		local image = Instance.new("ImageLabel")
		image.Name = "Badge"
		image.BackgroundTransparency = 1
		image.BorderSizePixel = 0
		image.Active = false
		image.Interactable = false
		image.ScaleType = Enum.ScaleType.Fit
		image.Image = content
		image.Parent = panel
		built = image
	else
		built = UiKit.iconBadge(panel, OfferRotation.icon(product.category), placed.w, "Header", "Cream")
	end
	setBox(built, placed)
	badge = built
end

-- CM2-SHOPAPPEAL-b: the decor chip for the shown product (rebuilt, so it follows the chip box); it takes the
-- description (chipInFrom false) or the From line (true). Other products: hidden, both lines as before.
local function updateChip(placed: UiTheme.OfferPopupLayout)
	for _, child in ipairs(customersChip:GetChildren()) do
		child:Destroy()
	end
	local product = shownProduct
	local built: Frame? = nil
	if product ~= nil and product.category == "PremiumDecor" and not (fromError and placed.chipInFrom) then
		built = DecorBadge.attach(customersChip, product.key, { bottomPx = placed.chip.h, height = placed.chip.h })
	end
	local shown = built ~= nil
	customersChip.Visible = shown
	fromLabel.Visible = not (shown and placed.chipInFrom)
	descriptionLabel.Visible = placed.showDescription and not (shown and not placed.chipInFrom)
end

local function applyLayout(placed: UiTheme.OfferPopupLayout)
	setBox(panel, placed.frame)
	setBox(fromLabel, placed.from)
	setBox(nameLabel, placed.name)
	setBox(descriptionLabel, placed.description)
	descriptionLabel.Visible = placed.showDescription
	setBox(customersChip, placed.chip)
	updateChip(placed)
	setBox(priceLabel, placed.price)
	setBox(buyButton, placed.buy)
	setBox(notNowButton, placed.notNow)
	setBox(closeButton, placed.close)
	local current = badge
	if current ~= nil then
		local product = shownProduct
		if current.Size.X.Offset ~= placed.picture.w and product ~= nil then
			buildBadge(product, placed.picture)
		else
			setBox(current, placed.picture)
		end
	end
end

UiKit.onLayout(gui, function(m)
	layout = UiTheme.offerPopupLayout(m)
	local placed = layout
	if placed == nil then
		hide()
	else
		applyLayout(placed)
	end
	getCashMetrics = m
	placeGetCash()
end)

-- Content ------------------------------------------------------------------------------------

-- Same text as the ShopPanel row.
local function describe(entry: any, product: ShopConfig.Product): string
	local _, descKey = ShopConfig.textKeys(product)
	if descKey == "shopDescCash" then
		local grant = entry.grant
		local cash = if type(grant) == "table" and type(grant.cash) == "number" then grant.cash else 0
		return localizedFormat(descKey, UiTheme.formatMoney(cash))
	end
	return localized(descKey)
end

-- The offer's top line: why it shows now (CM2-SHOPAPPEAL-a); the rotation keeps "From the shop".
local WHY_KEYS: { [string]: string } = {
	Shortfall = "offerWhyShortfall",
	Busy = "offerWhyBusy",
	Tired = "offerWhyTired",
	Starter = "offerWhyStarter",
}

local function whyText(trigger: string, product: ShopConfig.Product): string
	if trigger == "OrderList" then
		local grant = product.grant
		local species = if grant ~= nil then grant.species else nil
		local typical = if species ~= nil then GameConfig.Pricing.TypicalMediumOverride[species] else nil
		if type(typical) == "number" then
			return localizedFormat("offerWhySpecial", UiTheme.formatMoney(typical))
		end
		return localized("offerFrom")
	end
	local key = WHY_KEYS[trigger]
	return localized(if key ~= nil then key else "offerFrom")
end

-- A mode bar (layout, decor place, stocking, break area) shows: a visible GuiObject with GamepadBar in an
-- enabled ScreenGui.
local function modeBarShown(): boolean
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return false
	end
	for _, screen in ipairs(playerGui:GetChildren()) do
		if screen:IsA("ScreenGui") and screen.Enabled then
			for _, item in ipairs(screen:GetDescendants()) do
				if item:IsA("GuiObject") and item.Visible and item:GetAttribute("GamepadBar") == true then
					return true
				end
			end
		end
	end
	return false
end

local function currentGate(): string
	return OfferRotation.gate({
		companyReady = player:GetAttribute("CompanyReady") == true,
		hasPlot = type(player:GetAttribute("PlotId")) == "string",
		tutorialStep = player:GetAttribute("TutorialStep"),
		modal = UiKit.heldModal(),
		baseLayer = UiKit.baseLayerOpen(),
		computerOpen = UiKit.isComputerOpen(),
		modeBar = modeBarShown(),
	})
end

-- Same rule as the gate: any step but Done or Skipped (nil included) is an active tutorial.
local function tutorialActive(): boolean
	local step = player:GetAttribute("TutorialStep")
	return step ~= "Done" and step ~= "Skipped"
end

-- Studio only: the playtest shortens the timings with these ScreenGui attributes (a number >= 1).
local function configured(attribute: string, default: number): number
	if RunService:IsStudio() then
		local override = gui:GetAttribute(attribute)
		if type(override) == "number" and override >= 1 then
			return override
		end
	end
	return default
end

local function interval(): number
	return configured("StudioIntervalSeconds", ShopConfig.Offer.intervalSeconds)
end

local function showSeconds(): number
	return configured("StudioShowSeconds", ShopConfig.Offer.showSeconds)
end

local function showOffer(
	trigger: string,
	key: string,
	entry: any,
	product: ShopConfig.Product,
	placed: UiTheme.OfferPopupLayout
)
	fromLabel.Text = whyText(trigger, product)
	nameLabel.Text = localized((ShopConfig.textKeys(product)))
	descriptionLabel.Text = describe(entry, product)
	local price = if type(entry.price) == "number" then entry.price else product.price
	priceLabel.Text = localizedFormat("shopPrice", price)
	shownProduct = product
	shownTrigger = trigger
	buildBadge(product, placed.picture)
	fromError = false
	updateChip(placed)
	UiKit.claimModal("Offer", hide)
	token += 1
	local mine = token
	shownKey = key
	panel.Visible = true
	updateGetCash()
	setState("Shown")
	gui:SetAttribute("OfferKey", key)
	task.delay(showSeconds(), function()
		if token == mine then
			hide()
		end
	end)
end

-- One offer slot for `trigger`: the gate, then the server's pick (Shop.OfferAsk), then the catalog entry.
local function runSlot(trigger: string)
	if panel.Visible then
		return
	end
	gui:SetAttribute("OfferTrigger", trigger)
	local reason = currentGate()
	if reason ~= "Show" then
		setState(reason)
		return
	end
	if layout == nil then
		setState("NoRoom")
		return
	end
	local asked = UiKit.request(shopAction, "Shop.OfferAsk", { trigger = trigger })
	local askedData = asked.data
	if not asked.ok or type(askedData) ~= "table" or type(askedData.productKey) ~= "string" then
		setState(if type(asked.errorCode) == "string" then asked.errorCode else "Unavailable")
		return
	end
	local key: string = askedData.productKey
	local response = UiKit.request(shopAction, "Shop.Catalog", {})
	local data = response.data
	if not response.ok or type(data) ~= "table" or type(data.products) ~= "table" then
		setState("Unavailable")
		return
	end
	reason = currentGate()
	if reason ~= "Show" then
		setState(reason)
		return
	end
	local placed = layout
	if placed == nil or panel.Visible then
		setState("NoRoom")
		return
	end
	local product = ShopConfig.byKey(key)
	local entry: any = nil
	for _, candidate in ipairs(data.products) do
		if type(candidate) == "table" and candidate.key == key then
			entry = candidate
			break
		end
	end
	if product == nil or entry == nil then
		setState("NoOffers")
		return
	end
	showOffer(trigger, key, entry, product, placed)
end

-- Buttons ------------------------------------------------------------------------------------

UiKit.onActivated(closeButton, hide)
UiKit.onActivated(notNowButton, function()
	local trigger = shownTrigger
	if buyInFlight or trigger == nil then
		return
	end
	buyInFlight = true
	UiKit.request(shopAction, "Shop.OfferAnswer", { trigger = trigger, answer = "NotNow" })
	buyInFlight = false
	setState("Muted")
	hide()
end)
UiKit.onActivated(buyButton, function()
	local key = shownKey
	local trigger = shownTrigger
	if buyInFlight or key == nil or trigger == nil then
		return
	end
	buyInFlight = true
	UiKit.request(shopAction, "Shop.OfferAnswer", { trigger = trigger, answer = "Tapped" })
	local response = UiKit.request(shopAction, "Shop.Prompt", { productKey = key })
	buyInFlight = false
	if response.ok then
		setState("Prompted")
		hide()
	else
		local code = response.errorCode
		local errorKey = if type(code) == "string" and ERROR_KEYS[code] ~= nil
			then ERROR_KEYS[code]
			else "shopErrorUnavailable"
		fromLabel.Text = localized(errorKey)
		fromError = true
		if layout ~= nil then
			updateChip(layout)
		end
	end
end)

-- Get cash (R6): shown getCashSeconds after every "Not enough cash" (a repeat restarts the time).
local GET_CASH_ART_INSET = 44 -- 6 + 32 art + 6 gap
UiKit.setIcon(getCashButton, "cash", "left")
-- The owner's art_offer_cash icon replaces the cash icon once it is ready (today's look until then).
local function applyGetCashArt()
	local content = UiSkins.content("art_offer_cash")
	local found = getCashButton:FindFirstChild("OfferArt")
	if content == nil then
		if found then
			found:Destroy()
		end
		if getCashButton:GetAttribute("IconHidden") == true then
			getCashButton:SetAttribute("IconHidden", nil)
			UiKit.setIcon(getCashButton, "cash", "left")
			local pad = getCashButton:FindFirstChildWhichIsA("UIPadding")
			if pad then
				pad.PaddingRight = UDim.new(0, 0)
			end
			getCashButton.TextXAlignment = Enum.TextXAlignment.Left -- CM2-POLISH-2
		end
		return
	end
	if getCashButton:GetAttribute("IconHidden") ~= true then
		getCashButton:SetAttribute("IconHidden", true)
		UiKit.setIcon(getCashButton, "cash", "left")
	end
	-- The art sits in the padding's left inset; the text centres in the rest (CM2-POLISH A3 G1).
	local pad = getCashButton:FindFirstChildWhichIsA("UIPadding")
	if not pad then
		pad = Instance.new("UIPadding")
		pad.Name = "IconInset"
		pad.Parent = getCashButton
		getCashButton:SetAttribute("IconOwnPad", true)
	end
	pad.PaddingLeft = UDim.new(0, GET_CASH_ART_INSET)
	pad.PaddingRight = UDim.new(0, 6)
	getCashButton.TextXAlignment = Enum.TextXAlignment.Center
	local image: ImageLabel
	if found and found:IsA("ImageLabel") then
		image = found
	else
		if found then
			found:Destroy()
		end
		image = Instance.new("ImageLabel")
		image.Name = "OfferArt"
		image.BackgroundTransparency = 1
		image.BorderSizePixel = 0
		image.Active = false
		image.Interactable = false
		image.ScaleType = Enum.ScaleType.Fit
		image.AnchorPoint = Vector2.new(0, 0.5)
		image.Size = UDim2.fromOffset(32, 32)
		image.Parent = getCashButton
	end
	image.Position = UDim2.new(0, 6 - GET_CASH_ART_INSET, 0.5, 0)
	image.Image = content
end
applyGetCashArt()
UiSkins.onReady(applyGetCashArt, getCashButton)

UiKit.onShortfall(function()
	getCashToken += 1
	local mine = getCashToken
	getCashShown = true
	updateGetCash()
	task.delay(ShopConfig.Offer.getCashSeconds, function()
		if getCashToken == mine then
			getCashShown = false
			updateGetCash()
		end
	end)
end)
UiKit.onModalsChanged(placeGetCash)
UiKit.onActivated(getCashButton, function()
	hideGetCash()
	UiKit.requestShop("Cash")
end)

-- Moments ------------------------------------------------------------------------------------

-- The newest moment wins; it waits up to pendingSeconds for a free screen.
local function notePending(trigger: unknown)
	if type(trigger) ~= "string" or table.find(ShopConfig.Offer.triggers, trigger) == nil then
		return
	end
	pending = { trigger = trigger, untilAt = os.clock() + ShopConfig.Offer.pendingSeconds }
end
offerMoment.OnClientEvent:Connect(function(message: any)
	if type(message) == "table" then
		notePending(message.trigger)
	end
end)
UiKit.onOfferMoment(notePending)

-- Timer --------------------------------------------------------------------------------------

if RunService:IsStudio() then
	for _, attribute in ipairs({ "StudioIntervalSeconds", "StudioShowSeconds" }) do
		gui:GetAttributeChangedSignal(attribute):Connect(function()
			if nextAt ~= nil then
				nextAt = os.clock() + interval()
			end
		end)
	end
end

local function updateReady()
	if player:GetAttribute("CompanyReady") == true then
		nextAt = os.clock() + SpawnPopups.delay(interval())
	else
		nextAt = nil
		hide()
	end
end
player:GetAttributeChangedSignal("CompanyReady"):Connect(updateReady)
updateReady()

-- While the popup shows, an opened computer tray or an active tutorial closes it. Other windows close it through
-- the modal coordinator.
UiKit.onComputerToggled(function(open: boolean)
	if open then
		hide()
	end
end)
player:GetAttributeChangedSignal("TutorialStep"):Connect(function()
	if panel.Visible and tutorialActive() then
		hide()
	end
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		local due = nextAt
		if due ~= nil and os.clock() >= due then
			local now = os.clock()
			local following = due + interval()
			if following <= now then
				following = now + interval()
			end
			nextAt = following
			runSlot("Rotation")
		end
		local waiting = pending
		if waiting ~= nil then
			if os.clock() > waiting.untilAt then
				pending = nil
			elseif not panel.Visible and layout ~= nil and currentGate() == "Show" then
				pending = nil
				runSlot(waiting.trigger)
			end
		end
	end
end)
