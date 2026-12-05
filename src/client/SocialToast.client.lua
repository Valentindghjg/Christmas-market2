--!strict
-- Server-wide purchase toast (CM2-SHOPAPPEAL-c, docs/plans/CM2-SHOPAPPEAL-c.md): "<DisplayName> got <item>!"
-- top-centre for showSeconds when the server announces a real grant (at most one per gapSeconds per server,
-- paced by SocialToastService). The newest toast waits up to waitSeconds while the storm banner (same slot) or
-- another toast shows. Non-interactive. The buyer's own Celebrate message plays PurchaseCelebration.
-- Art: the owner's art_toast_plate / art_toast_star / art_product_<Key> once ready, today's UiKit look until then.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local OfferRotation = require(Shared:WaitForChild("OfferRotation"))
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiSkins = require(script.Parent:WaitForChild("UiSkins") :: ModuleScript)
local PurchaseCelebration = require(script.Parent:WaitForChild("PurchaseCelebration") :: ModuleScript)
local socialToast = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SocialToast") :: RemoteEvent

local CONFIG = UiTheme.SocialToast

-- Layout ------------------------------------------------------------------------------------

local gui = UiKit.screenGui("SocialToastUI", CONFIG.displayOrder)

local frame = Instance.new("Frame")
frame.Name = "Toast"
frame.BorderSizePixel = 0
frame.Active = false
frame.Interactable = false
frame.Visible = false
frame.Parent = gui
UiKit.card(frame)

local icon = Instance.new("Frame")
icon.Name = "Icon"
icon.BackgroundTransparency = 1
icon.BorderSizePixel = 0
icon.Active = false
icon.Interactable = false
icon.Parent = frame

-- The text holds a player's display name: never auto-translated (it is localized already).
local text = UiKit.label(frame, "Text", "", CONFIG.textSize, true)
text.TextWrapped = true
text.TextTruncate = Enum.TextTruncate.AtEnd

local layout: { frame: UiTheme.Box, icon: UiTheme.Box, text: UiTheme.Box }? = nil
local shownProduct: ShopConfig.Product? = nil
local token = 0
local plated = false

local function setBox(item: GuiObject, placed: UiTheme.Box)
	item.AnchorPoint = Vector2.new(0, 0)
	item.Position = UDim2.fromOffset(placed.x, placed.y)
	item.Size = UDim2.fromOffset(placed.w, placed.h)
end

-- The icon: the owner's art_product_<Key>, else art_toast_star, else today's badge with the category icon.
local function fillIcon(product: ShopConfig.Product, px: number)
	icon:ClearAllChildren()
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
		image.Parent = icon
	else
		UiKit.iconBadge(icon, OfferRotation.icon(product.category), px, "Header", "Cream")
	end
	icon:SetAttribute("IconPx", px)
end

UiKit.onLayout(gui, function(m)
	local placed = UiTheme.socialToastLayout(m)
	layout = placed
	setBox(frame, placed.frame)
	setBox(icon, placed.icon)
	setBox(text, placed.text)
	text.TextSize = if m.compact then CONFIG.compactTextSize else CONFIG.textSize
	local product = shownProduct
	if product ~= nil and icon:GetAttribute("IconPx") ~= placed.icon.w then
		fillIcon(product, placed.icon.w)
	end
end)

-- The owner's toast plate replaces today's card look once it is ready.
UiSkins.onReady(function()
	if not plated and UiSkins.content("art_toast_plate") ~= nil then
		plated = true
		UiKit.skin(frame, "art_toast_plate")
	end
end, frame)

-- Messages ----------------------------------------------------------------------------------

local pending: { text: string, key: string, untilAt: number }? = nil

socialToast.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local product = ShopConfig.byKey(payload.productKey)
	if product == nil then
		return
	end
	if payload.kind == "Celebrate" then
		PurchaseCelebration.play(product)
	elseif payload.kind == "Toast" then
		local name = payload.name
		if type(name) ~= "string" or #name > ShopConfig.SocialToast.nameMaxBytes then
			return
		end
		-- The newest toast wins.
		pending = {
			text = UiKit.localizedFormat("socialToastGot", name, UiKit.localized((ShopConfig.textKeys(product)))),
			key = product.key,
			untilAt = os.clock() + CONFIG.waitSeconds,
		}
	end
end)

-- The storm banner uses the same slot: a toast waits while it shows.
local function stormShown(): boolean
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	local storm = if playerGui then playerGui:FindFirstChild("StormUI") else nil
	local banner = if storm then storm:FindFirstChild("Banner") else nil
	return banner ~= nil and banner:IsA("GuiObject") and banner.Visible
end

local function show(waiting: { text: string, key: string, untilAt: number })
	local product = ShopConfig.byKey(waiting.key)
	local placed = layout
	if product == nil or placed == nil then
		return
	end
	shownProduct = product
	text.Text = waiting.text
	fillIcon(product, placed.icon.w)
	frame.Visible = true
	token += 1
	local mine = token
	task.delay(ShopConfig.SocialToast.showSeconds, function()
		if token == mine then
			frame.Visible = false
			shownProduct = nil
		end
	end)
end

-- Studio hook "socialtoast": the toast and the buyer's card as shown now.
UiKit.setStudioAction("socialtoast", function(_: string)
	local celebration = PurchaseCelebration.report()
	return {
		ok = true,
		toastShown = frame.Visible,
		toastText = text.Text,
		celebrateShown = celebration.shown,
		celebrateAction = celebration.action,
	}
end)

while true do
	task.wait(0.25)
	local waiting = pending
	if waiting ~= nil then
		if os.clock() > waiting.untilAt then
			pending = nil
		elseif not frame.Visible and not stormShown() then
			pending = nil
			show(waiting)
		end
	end
end
