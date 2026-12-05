--!strict
-- Rotating offer popup (CM2-OFFERPOP): 5 minutes after a save loads, and every 5 minutes after that, one buyable
-- Robux product shows for 20 seconds in the festive window style; the products take turns. Kid-safe: no pressure
-- wording, and a slot is skipped during the tutorial or while a window is open. Buy only asks the server for the
-- Roblox prompt (Shop.Prompt); the server owns prices, states and every grant. The client never calls
-- MarketplaceService.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local OfferRotation = require(Shared:WaitForChild("OfferRotation"))
local SpawnPopups = require(Shared:WaitForChild("SpawnPopups"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shopAction = remotes:WaitForChild("ShopAction") :: RemoteFunction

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

local priceLabel = UiKit.label(panel, "Price", "", 15)
priceLabel.TextWrapped = true

local buyButton = UiKit.button(panel, "Buy", localized("shopBuy"), PRIMARY)

local closeButton = UiKit.button(panel, "Close", localized("closeGlyph"), SAND)
UiKit.setButtonKind(closeButton, "close")
UiKit.setIcon(closeButton, "close", "left")
UiKit.cornerClose(closeButton)

local badge: Frame? = nil
local shownProduct: ShopConfig.Product? = nil
local layout: UiTheme.OfferPopupLayout? = nil

local function setBox(item: GuiObject, placed: UiTheme.Box)
	item.AnchorPoint = Vector2.new(0, 0)
	item.Position = UDim2.fromOffset(placed.x, placed.y)
	item.Size = UDim2.fromOffset(placed.w, placed.h)
end

-- State -------------------------------------------------------------------------------------

local lastKey: string? = nil
local shownKey: string? = nil
local token = 0
local buyInFlight = false
local nextAt: number? = nil

local function setState(value: string)
	gui:SetAttribute("OfferState", value)
end
setState("Waiting")

local function hide()
	if not panel.Visible then
		return
	end
	token += 1
	shownKey = nil
	panel.Visible = false
	UiKit.releaseModal("Offer")
end

-- The picture badge is destroyed and rebuilt for every offer (its icon depends on the product).
local function buildBadge(product: ShopConfig.Product, placed: UiTheme.Box)
	if badge ~= nil then
		badge:Destroy()
		badge = nil
	end
	local built = UiKit.iconBadge(panel, OfferRotation.icon(product.category), placed.w, "Header", "Cream")
	setBox(built, placed)
	badge = built
end

local function applyLayout(placed: UiTheme.OfferPopupLayout)
	setBox(panel, placed.frame)
	setBox(fromLabel, placed.from)
	setBox(nameLabel, placed.name)
	setBox(descriptionLabel, placed.description)
	descriptionLabel.Visible = placed.showDescription
	setBox(priceLabel, placed.price)
	setBox(buyButton, placed.buy)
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

local function currentGate(): string
	return OfferRotation.gate({
		companyReady = player:GetAttribute("CompanyReady") == true,
		hasPlot = type(player:GetAttribute("PlotId")) == "string",
		tutorialStep = player:GetAttribute("TutorialStep"),
		modal = UiKit.heldModal(),
		baseLayer = UiKit.baseLayerOpen(),
		computerOpen = UiKit.isComputerOpen(),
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

local function showOffer(key: string, entry: any, product: ShopConfig.Product, placed: UiTheme.OfferPopupLayout)
	nameLabel.Text = localized((ShopConfig.textKeys(product)))
	descriptionLabel.Text = describe(entry, product)
	local price = if type(entry.price) == "number" then entry.price else product.price
	priceLabel.Text = localizedFormat("shopPrice", price)
	shownProduct = product
	buildBadge(product, placed.picture)
	UiKit.claimModal("Offer", hide)
	token += 1
	local mine = token
	shownKey = key
	panel.Visible = true
	lastKey = key
	setState("Shown")
	gui:SetAttribute("OfferKey", key)
	task.delay(showSeconds(), function()
		if token == mine then
			hide()
		end
	end)
end

local function runSlot()
	if panel.Visible then
		return
	end
	local reason = currentGate()
	if reason ~= "Show" then
		setState(reason)
		return
	end
	if layout == nil then
		setState("NoRoom")
		return
	end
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
	local key = OfferRotation.nextKey(OfferRotation.candidates(ShopConfig.Products, data.products), lastKey)
	if key == nil then
		setState("NoOffers")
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
	showOffer(key, entry, product, placed)
end

-- Buttons ------------------------------------------------------------------------------------

UiKit.onActivated(closeButton, hide)
UiKit.onActivated(buyButton, function()
	local key = shownKey
	if buyInFlight or key == nil then
		return
	end
	buyInFlight = true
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
		priceLabel.Text = localized(errorKey)
	end
end)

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
			runSlot()
		end
	end
end)
