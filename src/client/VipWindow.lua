--!strict
-- VIP window (CM2-HOTFIX1-B, docs/plans/CM2-HOTFIX1-B.md): the waiting VIP guest's one "Talk"
-- prompt opens this small window on the player's own plot. "Let him shop" only requests the
-- purchase prompt (Shop.Prompt VipGuest; the server prompts and grants only in the receipt
-- handler); "Send away" sends Vip.Dismiss. The server checks everything; the window is UX only
-- and never prompts a purchase itself.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shopAction = remotes:WaitForChild("ShopAction") :: RemoteFunction
local businessAction = remotes:WaitForChild("BusinessAction") :: RemoteFunction

local VipWindow = {}

local MODAL_ID = "Vip"
local BUTTON_HEIGHT = UiTheme.MinTouch
local SIDE_GAP = 3
local PORTRAIT_HEIGHT = 72

local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat

local PANEL = UiKit.Colors.Panel
local CREAM = UiKit.Colors.Cream
local GOLD = UiKit.Colors.Gold
local SAND = UiKit.Colors.Sand

local SHOP_ERROR_KEYS: { [string]: string } = {
	VipGone = "vipGone",
	RateLimited = "shopErrorBusy",
	NoActiveSave = "shopErrorNoSave",
	ComingSoon = "shopErrorComingSoon",
}

local DISMISS_ERROR_KEYS: { [string]: string } = {
	VipPaid = "vipPaidStays",
	RateLimited = "saveErrorRateLimited",
	VipGone = "vipGone",
}

-- Layout ------------------------------------------------------------------------------------

local gui = UiKit.screenGui("VipUI", 14)
VipWindow.gui = gui

local panel = Instance.new("Frame")
panel.Name = "VipPanel"
panel.BackgroundColor3 = PANEL
panel.BorderSizePixel = 0
panel.Active = true
panel.Visible = false
panel.Parent = gui
UiKit.window(panel)
UiKit.padding(panel, 12)

local title = UiKit.label(panel, "Title", localized("vipWindowTitle"), 22)
UiKit.headerBand(title, nil, "center")
title.Size = UDim2.new(1, 0, 0, 30)

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.ScrollBarThickness = 6
UiKit.clipInset(list)
list.Parent = panel
local listLayout = Instance.new("UIListLayout")
listLayout.FillDirection = Enum.FillDirection.Vertical
listLayout.Padding = UDim.new(0, 8)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

local portrait = UiKit.label(list, "Portrait", "", UiTheme.TextSize.Body)
portrait.LayoutOrder = 1
portrait.Size = UDim2.new(1, -8, 0, PORTRAIT_HEIGHT)
portrait:SetAttribute("IconSize", UiTheme.VipPortraitIcon) -- CM2-ART22: the Batch 23 portrait, not a small glyph
UiKit.setIcon(portrait, "vipportrait", "top")

local pays = UiKit.label(
	list,
	"Pays",
	localizedFormat("vipWindowPays", GameConfig.VipGuest.PriceMultiplier),
	UiTheme.TextSize.Body
)
pays.LayoutOrder = 2
pays.Size = UDim2.new(1, -8, 0, BUTTON_HEIGHT)
pays.TextWrapped = true

local footer = Instance.new("Frame")
footer.Name = "Footer"
footer.BackgroundTransparency = 1
footer.BorderSizePixel = 0
footer.Parent = panel

local function footerButton(name: string, text: string, color: Color3, left: number): TextButton
	local button = UiKit.button(footer, name, text, color)
	button.AnchorPoint = Vector2.new(0, 1)
	button.Position = UDim2.new(left, if left > 0 then SIDE_GAP else 0, 1, 0)
	button.Size = UDim2.new(0.5, -SIDE_GAP, 0, BUTTON_HEIGHT)
	return button
end

local shopButton = footerButton("Shop", "", GOLD, 0)
UiKit.setButtonKind(shopButton, "go")
UiKit.setIcon(shopButton, "vipshop", "left")

local sendAwayButton = footerButton("SendAway", localized("vipSendAwayAction"), CREAM, 0.5)
UiKit.setIcon(sendAwayButton, "vipsendaway", "left")

local closeButton = UiKit.button(panel, "Close", localized("closeGlyph"), SAND)
UiKit.setButtonKind(closeButton, "close")
UiKit.setIcon(closeButton, "close", "left")
UiKit.cornerClose(closeButton)

UiKit.bindDialog(gui, { frame = panel, list = list, footer = footer, rightHeader = title }, UiTheme.Dialogs.Vip)

-- State -------------------------------------------------------------------------------------

local openPrompt: ProximityPrompt? = nil
local openPlotId: string? = nil
local promptConnections: { RBXScriptConnection } = {}
local toastFn: ((text: string, isError: boolean) -> ())? = nil
local shopInFlight = false
local sendAwayInFlight = false

local function disconnectPrompt()
	for _, connection in ipairs(promptConnections) do
		connection:Disconnect()
	end
	table.clear(promptConnections)
end

local function close()
	panel.Visible = false
	disconnectPrompt()
	UiKit.releaseModal(MODAL_ID)
	openPrompt = nil
	openPlotId = nil
end

local function toast(key: string, isError: boolean)
	local show = toastFn
	if show ~= nil then
		show(localized(key), isError)
	end
end

function VipWindow.open(prompt: ProximityPrompt, showToast: (text: string, isError: boolean) -> ())
	local plotId = prompt:GetAttribute("PlotId")
	if type(plotId) ~= "string" or plotId ~= player:GetAttribute("PlotId") then
		return
	end
	if openPrompt == prompt and panel.Visible then
		return
	end
	disconnectPrompt()
	UiKit.claimModal(MODAL_ID, close)
	openPrompt = prompt
	openPlotId = plotId
	toastFn = showToast
	table.insert(promptConnections, prompt.Destroying:Connect(close))
	table.insert(
		promptConnections,
		prompt.AncestryChanged:Connect(function()
			if prompt.Parent == nil then
				close()
			end
		end)
	)
	local product = ShopConfig.byKey("VipGuest")
	shopButton.Text = localizedFormat("vipWindowShop", if product then product.price else 0)
	pays.Text = localizedFormat("vipWindowPays", GameConfig.VipGuest.PriceMultiplier)
	sendAwayButton.Text = localized("vipSendAwayAction")
	-- Q1: both buttons are active at once.
	shopButton.Active = true
	sendAwayButton.Active = true
	list.CanvasPosition = Vector2.zero
	panel.Visible = true
end

VipWindow.close = close

-- Buttons -----------------------------------------------------------------------------------

UiKit.onActivated(shopButton, function()
	if shopInFlight or not panel.Visible then
		return
	end
	shopInFlight = true
	local response = UiKit.request(shopAction, "Shop.Prompt", { productKey = "VipGuest" })
	shopInFlight = false
	if response.ok then
		-- The Roblox purchase dialog takes over; the grant comes only from the receipt.
		close()
		return
	end
	local code = response.errorCode
	local key = if type(code) == "string" and SHOP_ERROR_KEYS[code] ~= nil
		then SHOP_ERROR_KEYS[code]
		else "shopErrorUnavailable"
	toast(key, true)
	if code == "VipGone" then
		close()
	end
end)

UiKit.onActivated(sendAwayButton, function()
	local plotId = openPlotId
	if sendAwayInFlight or not panel.Visible or plotId == nil then
		return
	end
	sendAwayInFlight = true
	local response = UiKit.request(businessAction, "Vip.Dismiss", { plotId = plotId })
	sendAwayInFlight = false
	if response.ok then
		toast("vipSentAway", false)
		close()
		return
	end
	local code = response.errorCode
	if code == "Forbidden" then
		close()
		return
	end
	local key = if type(code) == "string" and DISMISS_ERROR_KEYS[code] ~= nil
		then DISMISS_ERROR_KEYS[code]
		else "vipGone"
	toast(key, true)
	if code == "VipGone" then
		close()
	end
end)

UiKit.onActivated(closeButton, close)

return VipWindow
