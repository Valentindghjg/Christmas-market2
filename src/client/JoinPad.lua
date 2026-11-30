--!strict
-- Join a friend by code (CM2-KID1): a big number pad for the 5-digit invite code. The pad only
-- collects digits; the caller sends Save.Join and the server validates the code. Mobile first;
-- every key is at least MinTouch * 1.25 px. The pad is a claimed modal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)

local JoinPad = {}

local MODAL_ID = "JoinPad"
local DIGITS = GameConfig.Start.JoinPadDigits
local CELL = math.ceil(UiTheme.MinTouch * 1.25)
local GAP = 8
local PAD = 12
local HEADER = 40
local LEFT_WIDTH = 190
local GRID_WIDTH = CELL * 3 + GAP * 2
local GRID_HEIGHT = CELL * 4 + GAP * 3
local PANEL_WIDTH = PAD + LEFT_WIDTH + PAD + GRID_WIDTH + PAD
local PANEL_HEIGHT = PAD + HEADER + GAP + GRID_HEIGHT + PAD

local localized = UiKit.localized
local PANEL = UiKit.Colors.Panel
local PRIMARY = UiKit.Colors.Primary
local SAND = UiKit.Colors.Sand

-- Layout ------------------------------------------------------------------------------------

local gui = UiKit.screenGui("JoinPadUI", 30)

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.BackgroundColor3 = PANEL
panel.BorderSizePixel = 0
panel.Active = true
panel.Visible = false
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(PANEL_WIDTH, PANEL_HEIGHT)
panel.Parent = gui
UiKit.window(panel, { dim = true })
UiKit.padding(panel, PAD)

local title = UiKit.label(panel, "Title", localized("joinPadTitle"), UiTheme.TextSize.Title)
UiKit.headerBand(title, "team", "center")
title.Size = UDim2.fromOffset(LEFT_WIDTH, 30)

local display = UiKit.label(panel, "Display", "", 32, true)
display.Position = UDim2.fromOffset(0, HEADER + GAP)
display.Size = UDim2.fromOffset(LEFT_WIDTH, 56)
display.TextXAlignment = Enum.TextXAlignment.Center

local errorLabel = UiKit.label(panel, "Error", "", UiTheme.TextSize.Small)
errorLabel.Position = UDim2.fromOffset(0, HEADER + GAP + 56 + GAP)
errorLabel.Size = UDim2.fromOffset(LEFT_WIDTH, 60)
errorLabel.TextWrapped = true
errorLabel.TextColor3 = UiKit.Colors.Red

local closeButton = UiKit.button(panel, "CloseButton", localized("saveCancel"), SAND, 16)
closeButton.AnchorPoint = Vector2.new(0, 1)
closeButton.Position = UDim2.fromScale(0, 1)
closeButton.Size = UDim2.fromOffset(LEFT_WIDTH, UiTheme.MinTouch)
UiKit.setButtonKind(closeButton, "close")
UiKit.setIcon(closeButton, "close", "left")

local keys = Instance.new("Frame")
keys.Name = "Keys"
keys.BackgroundTransparency = 1
keys.BorderSizePixel = 0
keys.AnchorPoint = Vector2.new(1, 0)
keys.Position = UDim2.new(1, 0, 0, HEADER + GAP)
keys.Size = UDim2.fromOffset(GRID_WIDTH, GRID_HEIGHT)
keys.Parent = panel
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(CELL, CELL)
grid.CellPadding = UDim2.fromOffset(GAP, GAP)
grid.FillDirectionMaxCells = 3
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = keys

local digitButtons: { [number]: TextButton } = {}
for digit = 1, 9 do
	local key = UiKit.button(keys, "Key_" .. digit, tostring(digit), SAND, 24)
	key.LayoutOrder = digit
	key.AutoLocalize = false
	digitButtons[digit] = key
end
local deleteButton = UiKit.button(keys, "Delete", localized("joinPadDelete"), SAND, 24)
deleteButton.LayoutOrder = 10
local zeroButton = UiKit.button(keys, "Key_0", "0", SAND, 24)
zeroButton.LayoutOrder = 11
zeroButton.AutoLocalize = false
digitButtons[0] = zeroButton
local goButton = UiKit.button(keys, "Go", localized("joinPadGo"), PRIMARY, 20)
goButton.LayoutOrder = 12

-- CM2-KID1 amendment 2: desktop keeps the 3-column pad; a phone gets 6 columns in two rows so the
-- pad fits a short landscape screen at full touch size.
local function applyLayout(m: UiTheme.Metrics)
	local displayHeight: number, errorHeight: number, cell: number, columns: number
	local keysWidth: number, keysHeight: number, panelWidth: number, panelHeight: number
	if not m.compact then
		displayHeight, errorHeight = 56, 60
		cell, columns = CELL, 3
		keysWidth, keysHeight = GRID_WIDTH, GRID_HEIGHT
		panelWidth, panelHeight = PANEL_WIDTH, PANEL_HEIGHT
		for digit = 1, 9 do
			digitButtons[digit].LayoutOrder = digit
		end
		deleteButton.LayoutOrder = 10
	else
		displayHeight, errorHeight = 44, 32
		cell = math.clamp(
			math.floor((m.width - 2 * m.margin - 3 * PAD - LEFT_WIDTH - 5 * GAP) / 6),
			UiTheme.MinTouch,
			CELL
		)
		columns = 6
		keysWidth, keysHeight = 6 * cell + 5 * GAP, 2 * cell + GAP
		panelWidth, panelHeight = 3 * PAD + LEFT_WIDTH + keysWidth, 2 * PAD + 184
		for digit = 1, 5 do
			digitButtons[digit].LayoutOrder = digit
		end
		deleteButton.LayoutOrder = 6
		for digit = 6, 9 do
			digitButtons[digit].LayoutOrder = digit + 1
		end
	end
	zeroButton.LayoutOrder = 11
	goButton.LayoutOrder = 12
	grid.CellSize = UDim2.fromOffset(cell, cell)
	grid.FillDirectionMaxCells = columns
	keys.Size = UDim2.fromOffset(keysWidth, keysHeight)
	display.Size = UDim2.fromOffset(LEFT_WIDTH, displayHeight)
	errorLabel.Position = UDim2.fromOffset(0, HEADER + GAP + displayHeight + GAP)
	errorLabel.Size = UDim2.fromOffset(LEFT_WIDTH, errorHeight)
	panel.Size = UDim2.fromOffset(panelWidth, panelHeight)
end
UiKit.onLayout(gui, applyLayout)

UiKit.cornerClose(closeButton)

-- State -------------------------------------------------------------------------------------

local code = ""
local isShown = false
local onSubmit: ((code: string) -> ())? = nil

local closedEvent = Instance.new("BindableEvent")
closedEvent.Name = "Closed"
closedEvent.Parent = gui
JoinPad.onClosed = closedEvent

local function redraw()
	local slots = {}
	for index = 1, DIGITS do
		slots[index] = if index <= #code then string.sub(code, index, index) else "_"
	end
	display.Text = table.concat(slots, " ")
	local ready = #code == DIGITS
	goButton.Active = ready
	UiKit.setEnabled(goButton, ready, PRIMARY)
	gui:SetAttribute("Code", code)
end

local function press(digit: number)
	if not isShown or #code >= DIGITS then
		return
	end
	code ..= tostring(digit)
	errorLabel.Text = ""
	redraw()
end

for digit, button in pairs(digitButtons) do
	UiKit.onActivated(button, function()
		press(digit)
	end)
end

UiKit.onActivated(deleteButton, function()
	if not isShown or #code == 0 then
		return
	end
	code = string.sub(code, 1, #code - 1)
	errorLabel.Text = ""
	redraw()
end)

UiKit.onActivated(goButton, function()
	local submit = onSubmit
	if not isShown or #code ~= DIGITS or submit == nil then
		return
	end
	submit(code)
end)

-- API ---------------------------------------------------------------------------------------

function JoinPad.close()
	if not isShown then
		return
	end
	isShown = false
	onSubmit = nil
	code = ""
	errorLabel.Text = ""
	panel.Visible = false
	gui:SetAttribute("Open", false)
	UiKit.releaseModal(MODAL_ID)
	closedEvent:Fire()
end

function JoinPad.open(submit: (code: string) -> ())
	code = ""
	errorLabel.Text = ""
	onSubmit = submit
	UiKit.claimModal(MODAL_ID, JoinPad.close)
	isShown = true
	panel.Visible = true
	gui:SetAttribute("Open", true)
	redraw()
end

function JoinPad.isOpen(): boolean
	return isShown
end

function JoinPad.showError(text: string)
	errorLabel.Text = text
end

UiKit.onActivated(closeButton, JoinPad.close)
redraw()

return JoinPad
