--!strict
-- Return cards (CM2-ONB5, docs/plans/CM2-ONB5.md): "Welcome back!" lists what waits in a returning save
-- (shown once per server session by ReturnHooks.client.lua) and "Come back tomorrow!" lists what the next
-- visit brings (shown from the Saves rail button or the Roblox menu). Read-only: it sends nothing and
-- only presses existing rail buttons; the lines come from shared/ReturnHooks.lua.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReturnHooks = require(Shared:WaitForChild("ReturnHooks"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)

local ReturnPanel = {}

local MODAL_ID = "ReturnPanel"
local BUTTON_HEIGHT = UiTheme.MinTouch
local ROW_HEIGHT = UiTheme.MinTouch
local SIDE_GAP = 3

local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat

local PANEL = UiKit.Colors.Panel
local CREAM = UiKit.Colors.Cream
local GOLD = UiKit.Colors.Gold

ReturnPanel.state = { welcomeShown = false, sessionShown = false }

-- Layout ------------------------------------------------------------------------------------

local gui = UiKit.screenGui("ReturnUI", 15)
ReturnPanel.gui = gui

local panel = Instance.new("Frame")
panel.Name = "ReturnPanel"
panel.BackgroundColor3 = PANEL
panel.BorderSizePixel = 0
panel.Active = true
panel.Visible = false
panel.Parent = gui
UiKit.window(panel)
UiKit.padding(panel, 12)

local title = UiKit.label(panel, "Title", "", 22)
UiKit.headerBand(title, "quests", "center")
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

local footer = Instance.new("Frame")
footer.Name = "Footer"
footer.BackgroundTransparency = 1
footer.BorderSizePixel = 0
footer.Parent = panel

local function footerButton(name: string, color: Color3): TextButton
	local button = UiKit.button(footer, name, "", color)
	button.AnchorPoint = Vector2.new(0, 1)
	button.Visible = false
	return button
end

local goButton = footerButton("Go", GOLD)
local openSavesButton = footerButton("OpenSaves", GOLD)
local stayButton = footerButton("Stay", CREAM)
local okButton = footerButton("Ok", GOLD)
-- CM2-ART22: "Let's go!", OpenSaves and "Come back tomorrow!" OK wear the big wood art (gold art until it is ready).
UiKit.setButtonKind(goButton, "wood")
UiKit.setButtonKind(openSavesButton, "wood")
UiKit.setButtonKind(okButton, "wood")

UiKit.bindDialog(gui, { frame = panel, list = list, footer = footer, rightHeader = title }, UiTheme.Dialogs.Return)

-- State -------------------------------------------------------------------------------------

local shownKind: string? = nil
local onContinueNow: (() -> ())? = nil

local function lineText(line: ReturnHooks.Line): string
	local innerKey = line.innerKey
	if innerKey ~= nil then
		local inner = localizedFormat(innerKey, table.unpack(line.innerArgs or {}))
		return localizedFormat(line.key, inner)
	end
	return localizedFormat(line.key, table.unpack(line.args))
end

local function hide()
	if shownKind == nil and not panel.Visible then
		return
	end
	shownKind = nil
	onContinueNow = nil
	panel.Visible = false
	UiKit.releaseModal(MODAL_ID)
end

local plainRows: { TextLabel } = {}
local compactRows = false

local function clearRows()
	table.clear(plainRows)
	for _, child in ipairs(list:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
end

local function addRow(line: ReturnHooks.Line, order: number)
	local text = lineText(line)
	local rail = line.rail
	if rail ~= nil then
		local row = UiKit.button(list, "Row_" .. line.id, text, CREAM)
		row.LayoutOrder = order
		row.Size = UDim2.new(1, -8, 0, ROW_HEIGHT)
		UiKit.onActivated(row, function()
			hide()
			UiKit.pressRail(rail)
		end)
	else
		local row = UiKit.label(list, "Row_" .. line.id, text, UiTheme.TextSize.Body)
		row.LayoutOrder = order
		row.Size = UDim2.new(1, -8, 0, ROW_HEIGHT)
		row.TextWrapped = true
		row.TextTruncate = Enum.TextTruncate.None
		row.TextSize = if compactRows then UiTheme.ReturnRows.compactTextSize else UiTheme.ReturnRows.textSize
		table.insert(plainRows, row)
	end
end

local function place(button: TextButton, text: string, left: number, widthScale: number)
	button.Text = text
	button.Position = UDim2.new(left, if left > 0 then SIDE_GAP else 0, 1, 0)
	button.Size = UDim2.new(widthScale, if widthScale < 1 then -SIDE_GAP else 0, 0, BUTTON_HEIGHT)
	button.Visible = true
end

UiKit.onLayout(gui, function(m)
	local size = if m.compact then UiTheme.ReturnRows.compactTextSize else UiTheme.ReturnRows.textSize
	compactRows = m.compact
	for _, row in ipairs(plainRows) do
		row.TextSize = size
	end
end)

function ReturnPanel.show(kind: "Welcome" | "Session", lines: { ReturnHooks.Line }, onContinue: (() -> ())?)
	UiKit.claimModal(MODAL_ID, hide)
	shownKind = kind
	onContinueNow = onContinue
	clearRows()
	for index, line in ipairs(lines) do
		addRow(line, index)
	end
	for _, button in { goButton, openSavesButton, stayButton, okButton } do
		button.Visible = false
	end
	if kind == "Welcome" then
		title.Text = localized("returnWelcomeTitle")
		place(goButton, localized("returnGo"), 0, 1)
	else
		title.Text = localized("sessionTitle")
		if onContinue ~= nil then
			place(openSavesButton, localized("sessionOpenSaves"), 0, 0.5)
			place(stayButton, localized("sessionStay"), 0.5, 0.5)
		else
			place(okButton, localized("sessionOk"), 0, 1)
		end
	end
	list.CanvasPosition = Vector2.zero
	panel.Visible = true
end

ReturnPanel.hide = hide

function ReturnPanel.openKind(): string?
	if panel.Visible then
		return shownKind
	end
	return nil
end

-- The six attributes the lines read, plus the summary the caller fetched (nil when it has none).
function ReturnPanel.input(summary: any): ReturnHooks.Input
	return {
		adventPhase = player:GetAttribute("AdventPhase"),
		adventToday = player:GetAttribute("AdventToday"),
		adventClaimable = player:GetAttribute("AdventClaimable"),
		dailyClaimable = player:GetAttribute("DailyClaimable"),
		dailyNext = player:GetAttribute("DailyNext"),
		dailyGroup = player:GetAttribute("DailyGroup"),
		summary = summary,
	}
end

-- No held modal, base layer or open computer.
function ReturnPanel.screenFree(): boolean
	return UiKit.heldModal() == nil and not UiKit.baseLayerOpen() and not UiKit.isComputerOpen()
end

-- "Come back tomorrow!" once per server session, for a returning save. With `onContinue` (the Saves rail
-- button) the card offers it as "Open saves"; without it (the Roblox menu) the card needs a free screen.
-- Whenever the card is not shown, `onContinue` runs at once, so the button keeps working.
function ReturnPanel.offerSession(onContinue: (() -> ())?)
	local function skip()
		if onContinue ~= nil then
			onContinue()
		end
	end
	if
		ReturnPanel.state.sessionShown
		or player:GetAttribute("CompanyReady") ~= true
		or not ReturnHooks.isReturning(player:GetAttribute("TutorialStep"))
	then
		skip()
		return
	end
	local lines = ReturnHooks.sessionLines(ReturnPanel.input(nil))
	if #lines == 0 then
		skip()
		return
	end
	if onContinue == nil and not ReturnPanel.screenFree() then
		return
	end
	ReturnPanel.state.sessionShown = true
	ReturnPanel.show("Session", lines, onContinue)
end

-- Buttons -----------------------------------------------------------------------------------

UiKit.onActivated(goButton, hide)
UiKit.onActivated(okButton, hide)
UiKit.onActivated(stayButton, hide)
UiKit.onActivated(openSavesButton, function()
	local proceed = onContinueNow
	hide()
	if proceed ~= nil then
		proceed()
	end
end)

player:GetAttributeChangedSignal("CompanyReady"):Connect(function()
	if player:GetAttribute("CompanyReady") ~= true then
		hide()
	end
end)

return ReturnPanel
