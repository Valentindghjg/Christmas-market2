--!strict
-- Lot picker (CM2-PP, CM2-SPAWN): the player browses the lots from a camera view over the map
-- ("Lot N of 6", prev/next); the shown lot carries a dashed outline and a label. Join mode
-- (openJoin) lists the lots with Save.Lots and holds the picked one with Save.Hold; switch mode
-- (open) plays a save on it with Save.Play. Nothing is reserved while browsing, and the server
-- refuses a taken lot. frame() keeps the camera, outline and label under the save panel.
-- Mobile first. Keyboard A/D or Left/Right, gamepad L1/R1 browse; Enter or A picks; B goes
-- back in switch mode.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Localization = require(Shared:WaitForChild("Localization"))
local LotChoice = require(Shared:WaitForChild("LotChoice"))
local MapLayout = require(Shared:WaitForChild("MapLayout"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)

local PlotPicker = {}

export type Request = (action: string, payload: { [string]: any }) -> any -- nil while another request is in flight
export type Callbacks = { onBack: () -> (), onFailed: (errorCode: string) -> () }
export type JoinCallbacks = { onHeld: (data: any) -> (), preferPlotId: string? }

type Row = { plotId: string, number: number, side: string, free: boolean, name: string? }
-- join is set in join mode; saveId and callbacks are set in switch mode.
type State = {
	rows: { Row },
	total: number,
	index: number,
	request: Request,
	busy: boolean,
	join: JoinCallbacks?,
	saveId: string?,
	callbacks: Callbacks?,
	animateFirst: boolean,
}
type Parts = {
	title: TextLabel,
	number: TextLabel,
	prev: TextButton,
	nextButton: TextButton,
	card: Frame,
	status: TextLabel,
	line: TextLabel,
	pick: TextButton,
	hint: TextLabel,
	toast: TextLabel,
	back: TextButton?,
}

local CONFIG = UiTheme.PlotPicker
local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat
local Colors = UiKit.Colors
local PINE = Colors.Pine
local CREAM = Colors.Cream
local GOLD_LIGHT = Color3.fromRGB(CONFIG.dashColor[1], CONFIG.dashColor[2], CONFIG.dashColor[3])

local ACTION_PREV = "PlotPickerPrev"
local ACTION_NEXT = "PlotPickerNext"
local ACTION_ACCEPT = "PlotPickerAccept"
local ACTION_CANCEL = "PlotPickerCancel"

-- Mockup px at 1920x1080 that UiTheme.PlotPicker does not name.
local TITLE_TOP = 30
local NUMBER_GAP = 6
local STACK_GAP = 10
local CARD_TOP = 36
local SNOW_HEIGHT = 38
local BACK_HEIGHT = 80
local LABEL_TEXT = 40
local TITLE_STROKE = 5
local TEXT_STROKE = 3
local MIN_TEXT = 14

local TOAST_SECONDS = 2
local TOAST_WIDTH = 300
local TOAST_HEIGHT = 36
local TOAST_HEIGHT_SCALE = 0.33

local DASH_HEIGHT = 0.2
local DASH_LIFT = 0.15
local OVERVIEW = CFrame.lookAt(Vector3.new(0, 120, 120), Vector3.zero)
local BEHIND_ROOT = CFrame.new(0, 6, 14)
local ROOT_WAIT_SECONDS = 10
local ROOT_POLL_SECONDS = 0.1
local FIRST_LIST_RETRY_SECONDS = 0.5
local MARK_TRIES = 20
local MARK_RETRY_SECONDS = 0.5

local gui = UiKit.screenGui("PlotPickerUI", CONFIG.displayOrder)
gui:SetAttribute("Open", false)

local state: State? = nil
local parts: Parts? = nil
local metrics: UiTheme.Metrics? = nil
local toastToken = 0

-- Scale -------------------------------------------------------------------------------------

local function scale(): number
	local m = metrics
	if not m then
		return 1
	end
	return math.clamp(math.min(m.width / 1920, m.height / 1080), 0.5, 1)
end

local function px(value: number): number
	return math.floor(value * scale() + 0.5)
end

local function textPx(value: number): number
	return math.max(MIN_TEXT, px(value))
end

local function buttonPx(value: number): number
	return math.max(UiTheme.MinTouch, px(value))
end

-- Camera and controls -----------------------------------------------------------------------

-- True while the picker (browsing or framing) holds the camera, controls and rail.
local owned = false
-- A pending ease back to the character stops when this changes.
local cameraToken = 0
local tween: Tween? = nil

local function controls(): any
	local playerScripts = player:FindFirstChild("PlayerScripts")
	local module = playerScripts and playerScripts:FindFirstChild("PlayerModule")
	if not (module and module:IsA("ModuleScript")) then
		return nil
	end
	local required, playerModule = pcall(require, module :: any)
	if not required or type(playerModule) ~= "table" then
		return nil
	end
	local got, value = pcall(function()
		return (playerModule :: any):GetControls()
	end)
	return if got then value else nil
end

local function setControlsEnabled(enabled: boolean)
	local value = controls()
	if value == nil then
		return
	end
	pcall(function()
		if enabled then
			value:Enable()
		else
			value:Disable()
		end
	end)
end

local function cancelTween()
	if tween then
		tween:Cancel()
		tween = nil
	end
end

local function aim(goal: CFrame, animate: boolean, seconds: number?)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	cancelTween()
	if animate then
		local value = TweenService:Create(
			camera,
			TweenInfo.new(seconds or CONFIG.tweenSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CFrame = goal }
		)
		tween = value
		value:Play()
	else
		camera.CFrame = goal
	end
end

local function takeOver()
	cameraToken += 1
	if owned then
		return
	end
	owned = true
	UiKit.setRailHidden(true)
	setControlsEnabled(false)
end

local function releaseCamera()
	cancelTween()
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
	setControlsEnabled(true)
end

local function plotView(number: number): (Vector3?, Vector3?)
	local spot = MapLayout.PLOTS[number]
	if not spot then
		return nil, nil
	end
	local center = Vector3.new(spot.x, 0, spot.z)
	return center, center + Vector3.new(0, CONFIG.cameraHeight, spot.facing * CONFIG.cameraBack)
end

-- Outline and label -------------------------------------------------------------------------

local wantedPlotId: string? = nil
local wantedText = ""
local markToken = 0
local outlineFolder: Folder? = nil
local outlinePlotId: string? = nil
local lotLabel: BillboardGui? = nil

local function lotGround(plotId: string): BasePart?
	local world = workspace:FindFirstChild("ChristmasMarketWorld")
	local plots = world and world:FindFirstChild("Plots")
	local plot = plots and plots:FindFirstChild(plotId)
	local ground = plot and plot:FindFirstChild("LotGround")
	if ground and ground:IsA("BasePart") then
		return ground
	end
	return nil
end

local function destroyOutline()
	if outlineFolder then
		outlineFolder:Destroy()
		outlineFolder = nil
	end
	outlinePlotId = nil
end

local function destroyLabel()
	if lotLabel then
		lotLabel:Destroy()
		lotLabel = nil
	end
end

-- Client-only neon dashes on the four top edges of the lot ground.
local function buildOutline(ground: BasePart, parent: Instance): Folder
	local folder = Instance.new("Folder")
	folder.Name = "LotOutline"
	local size = ground.Size
	local height = size.Y / 2 + DASH_LIFT
	local function edge(length: number, alongX: boolean, offset: number)
		local start = -length / 2
		while start < length / 2 do
			local dashLength = math.min(CONFIG.dashLength, length / 2 - start)
			local middle = start + dashLength / 2
			local dash = Instance.new("Part")
			dash.Name = "Dash"
			dash.Anchored = true
			dash.CanCollide = false
			dash.CanQuery = false
			dash.CanTouch = false
			dash.CastShadow = false
			dash.Material = Enum.Material.Neon
			dash.Color = GOLD_LIGHT
			dash.Size = if alongX
				then Vector3.new(dashLength, DASH_HEIGHT, CONFIG.dashWidth)
				else Vector3.new(CONFIG.dashWidth, DASH_HEIGHT, dashLength)
			local localPosition = if alongX
				then Vector3.new(middle, height, offset)
				else Vector3.new(offset, height, middle)
			dash.CFrame = ground.CFrame * CFrame.new(localPosition)
			dash.Parent = folder
			start += CONFIG.dashLength + CONFIG.dashGap
		end
	end
	edge(size.X, true, size.Z / 2)
	edge(size.X, true, -size.Z / 2)
	edge(size.Z, false, size.X / 2)
	edge(size.Z, false, -size.X / 2)
	folder.Parent = parent
	return folder
end

local function addStroke(label: TextLabel, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.Name = "TextOutline"
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Color = Colors.TextStroke
	stroke.Thickness = thickness
	stroke:SetAttribute("KitTextOutline", true)
	stroke.Parent = label
end

local function buildLabel(ground: BasePart, parent: Instance): BillboardGui
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "LotLabel"
	billboard.Adornee = ground
	billboard.AlwaysOnTop = true
	billboard.ResetOnSpawn = false
	billboard.Size = UDim2.fromOffset(px(CONFIG.labelSize[1]), px(CONFIG.labelSize[2]))
	billboard.StudsOffsetWorldSpace = Vector3.new(0, CONFIG.labelOffset, 0)
	local text = UiKit.label(billboard, "Text", "", textPx(LABEL_TEXT))
	text.Size = UDim2.fromScale(1, 1)
	text.TextXAlignment = Enum.TextXAlignment.Center
	text.TextColor3 = Colors.Snow
	addStroke(text, math.max(UiTheme.Skin.textOutline, px(TEXT_STROKE)))
	billboard.Parent = parent
	return billboard
end

-- False while the wanted lot has not streamed in yet.
local function applyMarks(): boolean
	local plotId = wantedPlotId
	if plotId == nil then
		return true
	end
	local ground = lotGround(plotId)
	local camera = workspace.CurrentCamera
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if not (ground and camera and playerGui) then
		destroyOutline()
		destroyLabel()
		return false
	end
	if outlinePlotId ~= plotId or outlineFolder == nil or outlineFolder.Parent == nil then
		destroyOutline()
		outlineFolder = buildOutline(ground, camera)
		outlinePlotId = plotId
	end
	local billboard = lotLabel
	if billboard == nil or billboard.Adornee ~= ground then
		destroyLabel()
		billboard = buildLabel(ground, playerGui)
		lotLabel = billboard
	end
	local text = (billboard :: BillboardGui):FindFirstChild("Text")
	if text and text:IsA("TextLabel") then
		text.Text = wantedText
	end
	return true
end

local function showMarks(plotId: string, text: string)
	wantedPlotId = plotId
	wantedText = text
	applyMarks()
end

local function clearMarks()
	wantedPlotId = nil
	markToken += 1
	destroyOutline()
	destroyLabel()
end

-- StreamingEnabled: the lot around the camera must stream in before it can be marked.
local function stream(center: Vector3)
	markToken += 1
	local token = markToken
	task.spawn(function()
		pcall(player.RequestStreamAroundAsync, player, center)
		for _ = 1, MARK_TRIES do
			if markToken ~= token or applyMarks() then
				return
			end
			task.wait(MARK_RETRY_SECONDS)
		end
	end)
end

-- Screen ------------------------------------------------------------------------------------

local function layout()
	local m, ui = metrics, parts
	if not (m and ui) then
		return
	end
	local titleHeight = textPx(CONFIG.titleText) + 8
	ui.title.TextSize = textPx(CONFIG.titleText)
	ui.title.Position = UDim2.fromOffset(0, px(TITLE_TOP))
	ui.title.Size = UDim2.new(1, 0, 0, titleHeight)
	ui.number.TextSize = textPx(CONFIG.numberText)
	ui.number.Position = UDim2.fromOffset(0, px(TITLE_TOP) + titleHeight + px(NUMBER_GAP))
	ui.number.Size = UDim2.new(1, 0, 0, textPx(CONFIG.numberText) + 4)

	local arrowWidth = buttonPx(CONFIG.arrowSize[1])
	local arrowHeight = buttonPx(CONFIG.arrowSize[2])
	ui.prev.TextSize = textPx(CONFIG.numberText)
	ui.prev.AnchorPoint = Vector2.new(0, 0.5)
	ui.prev.Position = UDim2.new(0, px(CONFIG.arrowInset), 0.5, 0)
	ui.prev.Size = UDim2.fromOffset(arrowWidth, arrowHeight)
	ui.nextButton.TextSize = textPx(CONFIG.numberText)
	ui.nextButton.AnchorPoint = Vector2.new(1, 0.5)
	ui.nextButton.Position = UDim2.new(1, -px(CONFIG.arrowInset), 0.5, 0)
	ui.nextButton.Size = UDim2.fromOffset(arrowWidth, arrowHeight)

	local cardWidth = px(CONFIG.cardSize[1])
	local cardHeight = px(CONFIG.cardSize[2])
	if m.compact then
		cardWidth = math.min(cardWidth, math.floor(0.7 * m.width))
		cardHeight = math.min(cardHeight, math.floor(0.8 * m.height))
	end
	ui.card.AnchorPoint = Vector2.new(0.5, 1)
	ui.card.Position = UDim2.new(0.5, 0, 1, -px(CONFIG.cardBottom))
	ui.card.Size = UDim2.fromOffset(cardWidth, cardHeight)
	UiKit.snowCap(ui.card, px(SNOW_HEIGHT))

	local statusHeight = textPx(CONFIG.statusText) + 4
	local lineHeight = textPx(CONFIG.lineText) + 4
	local pickHeight = buttonPx(CONFIG.pickSize[2])
	local hintHeight = textPx(CONFIG.hintText) + 4
	local gap = px(STACK_GAP)
	local total = statusHeight + lineHeight + pickHeight + hintHeight + 3 * gap
	local y = math.max(0, math.min(math.max((cardHeight - total) // 2, px(CARD_TOP)), cardHeight - total))
	local function row(item: GuiObject, height: number)
		item.AnchorPoint = Vector2.new(0.5, 0)
		item.Position = UDim2.new(0.5, 0, 0, y)
		item.Size = UDim2.new(1, -16, 0, height)
		y += height + gap
	end
	ui.status.TextSize = textPx(CONFIG.statusText)
	row(ui.status, statusHeight)
	ui.line.TextSize = textPx(CONFIG.lineText)
	row(ui.line, lineHeight)
	ui.pick.TextSize = textPx(CONFIG.pickText)
	row(ui.pick, pickHeight)
	ui.pick.Size = UDim2.fromOffset(math.min(px(CONFIG.pickSize[1]), cardWidth - 24), pickHeight)
	ui.hint.TextSize = textPx(CONFIG.hintText)
	row(ui.hint, hintHeight)

	local back = ui.back
	if back then
		back.TextSize = textPx(CONFIG.lineText)
		back.AnchorPoint = Vector2.new(0, 1)
		back.Position = UDim2.new(0, px(CONFIG.arrowInset), 1, -px(CONFIG.cardBottom))
		back.Size = UDim2.fromOffset(arrowWidth, buttonPx(BACK_HEIGHT))
	end
end

UiKit.onLayout(gui, function(m)
	metrics = m
	layout()
end)

local function centered(parent: Instance, name: string, text: string, textSize: number, color: Color3): TextLabel
	local value = UiKit.label(parent, name, text, textSize)
	value.TextXAlignment = Enum.TextXAlignment.Center
	value.TextColor3 = color
	return value
end

local function cardButton(parent: Instance, name: string, text: string): TextButton
	local value = UiKit.button(parent, name, text, CREAM, textPx(CONFIG.numberText))
	UiKit.setButtonKind(value, "card")
	return value
end

-- CM2-AUDITFIX1c (C-07): the control hint for the player's preferred input.
local function hintText(): string
	return localized(UiTheme.plotPickerHintKey(UserInputService.PreferredInput.Name))
end

local function buildScreen(withBack: boolean): Parts
	local title = centered(gui, "Title", localized("plotPickerTitle"), textPx(CONFIG.titleText), Colors.PlaqueText)
	addStroke(title, math.max(UiTheme.Skin.textOutline, px(TITLE_STROKE)))
	local number = centered(gui, "Number", "", textPx(CONFIG.numberText), GOLD_LIGHT)
	addStroke(number, math.max(UiTheme.Skin.textOutline, px(TEXT_STROKE)))
	local prev = cardButton(gui, "Prev", localized("plotPickerPrev"))
	local nextButton = cardButton(gui, "Next", localized("plotPickerNext"))
	UiKit.setArtImage(prev, "arrowleft")
	UiKit.setArtImage(nextButton, "arrowright")

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.BackgroundColor3 = Colors.Panel
	card.BorderSizePixel = 0
	card.Active = true
	card.Parent = gui
	card:SetAttribute("GamepadFocus", false) -- CM2-GAMEPAD: the card has its own gamepad keys
	UiKit.window(card)
	local status = centered(card, "Status", "", textPx(CONFIG.statusText), PINE)
	local line = centered(card, "Line", "", textPx(CONFIG.lineText), Colors.Muted)
	local pick = UiKit.button(card, "Pick", localized("plotPickerPick"), PINE, textPx(CONFIG.pickText))
	UiKit.setButtonKind(pick, "go") -- CM2-HOTFIX1-B: green art
	pick.TextColor3 = CREAM
	local hint = centered(card, "Hint", hintText(), textPx(CONFIG.hintText), Colors.Muted)

	local toast = centered(gui, "Toast", "", UiTheme.TextSize.Chip, Colors.DarkText)
	toast.BackgroundColor3 = Colors.Toast
	toast.TextWrapped = true
	toast.ZIndex = 5
	toast.Visible = false
	UiKit.card(toast)

	return {
		title = title,
		number = number,
		prev = prev,
		nextButton = nextButton,
		card = card,
		status = status,
		line = line,
		pick = pick,
		hint = hint,
		toast = toast,
		back = if withBack then cardButton(gui, "Back", localized("plotPickerBack")) else nil,
	}
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	local ui = parts
	if ui then
		ui.hint.Text = hintText()
	end
end)

local function showToast(text: string)
	local m, ui = metrics, parts
	if not (m and ui) then
		return
	end
	local toast = ui.toast
	local width = math.min(TOAST_WIDTH, m.width - 2 * m.margin)
	local box: UiTheme.Box = {
		x = (m.width - width) // 2,
		y = math.floor(m.height * TOAST_HEIGHT_SCALE),
		w = width,
		h = TOAST_HEIGHT,
	}
	toast.Size = UDim2.fromOffset(box.w, box.h)
	toast.Text = text
	toast.Visible = true
	UiKit.animateToast(toast, box, true)
	toastToken += 1
	local token = toastToken
	task.delay(TOAST_SECONDS, function()
		if toastToken == token then
			UiKit.animateToast(toast, box, false)
		end
	end)
	task.delay(TOAST_SECONDS + UiTheme.Motion.toastTime, function()
		if toastToken == token then
			toast.Visible = false
		end
	end)
end

-- Removes the browsing screen; the camera, outline and label stay.
local function teardownScreen()
	ContextActionService:UnbindAction(ACTION_PREV)
	ContextActionService:UnbindAction(ACTION_NEXT)
	ContextActionService:UnbindAction(ACTION_ACCEPT)
	ContextActionService:UnbindAction(ACTION_CANCEL)
	local current = state
	state = nil
	if current and current.callbacks then
		UiKit.setBaseLayer(nil)
	end
	toastToken += 1
	local ui = parts
	parts = nil
	if ui then
		for _, item in { ui.title, ui.number, ui.prev, ui.nextButton, ui.card, ui.toast } :: { Instance } do
			item:Destroy()
		end
		if ui.back then
			ui.back:Destroy()
		end
	end
	gui:SetAttribute("Open", false)
	gui:SetAttribute("SelectedPlotId", nil)
end

-- Browsing ----------------------------------------------------------------------------------

local function anyFree(rows: { Row }): boolean
	for _, row in ipairs(rows) do
		if row.free then
			return true
		end
	end
	return false
end

local function setPick(button: TextButton, text: string, enabled: boolean)
	button.Text = text
	button.Active = enabled
	UiKit.setEnabled(button, enabled, PINE)
	if enabled then
		button.TextColor3 = CREAM
	end
end

local function redraw()
	local current, ui = state, parts
	if not (current and ui) then
		return
	end
	local row = current.rows[current.index]
	if not row then
		ui.number.Text = ""
		ui.status.Text = ""
		UiKit.setStatusError(ui.status, false)
		ui.line.Text = ""
		setPick(ui.pick, localized("plotPickerPick"), false)
		return
	end
	ui.number.Text = localizedFormat("plotPickerNumber", row.number, current.total)
	local full = current.join ~= nil and not anyFree(current.rows)
	local statusKey, lineKey: string? = "plotPickerTaken", "plotPickerTakenLine"
	if full then
		statusKey, lineKey = "plotPickerFull", nil
	elseif row.free then
		statusKey, lineKey = "plotPickerFree", "plotPickerFreeLine"
	end
	ui.status.Text = localized(statusKey)
	ui.status.TextColor3 = if row.free and not full then PINE else Colors.Red
	UiKit.setStatusError(ui.status, not (row.free and not full))
	ui.line.Text = if lineKey then localized(lineKey) else ""
	local pickKey = if current.busy then "plotPickerMoving" elseif full then "plotPickerElsewhere" else "plotPickerPick"
	setPick(ui.pick, localized(pickKey), full or row.free)
	gui:SetAttribute("SelectedPlotId", row.plotId)
	showMarks(row.plotId, localized(if row.free then "plotPickerFree" else "plotPickerTaken"))
end

-- Shows a row and moves the camera over its lot.
local function focus(index: number, animate: boolean)
	local current = state
	if not current then
		return
	end
	current.index = index
	redraw()
	local row = current.rows[index]
	if not row then
		return
	end
	local center, eye = plotView(row.number)
	if center and eye then
		aim(CFrame.lookAt(eye, center), animate)
		stream(center)
	end
end

local function browse(delta: number)
	local current = state
	if not current or current.busy or #current.rows == 0 then
		return
	end
	focus(LotChoice.step(current.index, delta, current.total), true)
end

local function back()
	local current = state
	if not current or current.busy or not current.callbacks then
		return
	end
	local callbacks = current.callbacks :: Callbacks
	PlotPicker.close()
	callbacks.onBack()
end

-- Join mode ---------------------------------------------------------------------------------

-- The first list picks the start lot; later lists keep the shown one.
local function fetchLots(current: State)
	if state ~= current or current.busy then
		return
	end
	local response = current.request("Save.Lots", {})
	if state ~= current or response == nil or not response.ok then
		return
	end
	local data = response.data
	if type(data) ~= "table" or type(data.plots) ~= "table" or #data.plots == 0 then
		return
	end
	local first = #current.rows == 0
	current.rows = data.plots
	current.total = if type(data.total) == "number" then data.total else #data.plots
	if not first then
		current.index = math.min(current.index, #current.rows)
		redraw()
		return
	end
	local index = if type(data.startIndex) == "number" then data.startIndex else 1
	local join = current.join
	if join and join.preferPlotId ~= nil then
		for position, row in ipairs(current.rows) do
			if row.plotId == join.preferPlotId and row.free then
				index = position
				break
			end
		end
	end
	focus(math.clamp(index, 1, #current.rows), current.animateFirst)
end

local function pickJoin(current: State, join: JoinCallbacks)
	local row = current.rows[current.index]
	if not row then
		return
	end
	if not anyFree(current.rows) then
		join.onHeld({ plotId = nil, elsewhere = true })
		return
	end
	if not row.free then
		return
	end
	current.busy = true
	redraw()
	local response = current.request("Save.Hold", { plotId = row.plotId })
	if state ~= current then
		return
	end
	current.busy = false
	if response == nil then
		redraw()
		return
	end
	if response.ok then
		PlotPicker.frame(row.plotId)
		join.onHeld(response.data)
		return
	end
	redraw()
	showToast(
		localized(
			if response.errorCode == "PlotTaken"
				then "plotPickerTakenToast"
				else Localization.saveErrorKey(response.errorCode)
		)
	)
	fetchLots(current)
end

-- Switch mode -------------------------------------------------------------------------------

local function failed(current: State, errorCode: unknown)
	local callbacks = current.callbacks :: Callbacks
	PlotPicker.close()
	callbacks.onFailed(if type(errorCode) == "string" then errorCode else "InternalError")
end

-- Someone took the chosen lot first: reload the list, or play without a lot when the save no
-- longer needs a pick (attach or the automatic path).
local function plotTaken(current: State)
	showToast(localized("plotPickerTakenToast"))
	local response = current.request("Save.Plots", { saveId = current.saveId })
	if state ~= current then
		return
	end
	if response == nil then
		current.busy = false
		redraw()
		return
	end
	if not response.ok then
		failed(current, response.errorCode)
		return
	end
	local data = response.data
	if type(data) == "table" and data.pick == true and type(data.plots) == "table" and #data.plots > 0 then
		current.rows = data.plots
		current.total = if type(data.total) == "number" then data.total else #data.plots
		current.index = math.min(current.index, #current.rows)
		current.busy = false
		redraw()
		return
	end
	local played = current.request("Save.Play", { saveId = current.saveId })
	if state ~= current then
		return
	end
	if played == nil then
		current.busy = false
		redraw()
		return
	end
	if played.ok then
		PlotPicker.exitToCharacter()
	else
		failed(current, played.errorCode)
	end
end

local function pickSwitch(current: State)
	local row = current.rows[current.index]
	if not (row and row.free) then
		return
	end
	current.busy = true
	redraw()
	local response = current.request("Save.Play", { saveId = current.saveId, plotId = row.plotId })
	if state ~= current then
		return
	end
	if response == nil then
		current.busy = false
		redraw()
		return
	end
	if response.ok then
		PlotPicker.exitToCharacter()
	elseif response.errorCode == "PlotTaken" then
		plotTaken(current)
	else
		failed(current, response.errorCode)
	end
end

local function pick()
	local current = state
	if not current or current.busy then
		return
	end
	local join = current.join
	if join then
		pickJoin(current, join)
	else
		pickSwitch(current)
	end
end

-- Input -------------------------------------------------------------------------------------

local function handler(callback: () -> ())
	return function(_: string, inputState: Enum.UserInputState, _: InputObject): Enum.ContextActionResult
		if inputState == Enum.UserInputState.Begin then
			callback()
		end
		return Enum.ContextActionResult.Sink
	end
end

local function bind(action: string, callback: () -> (), ...: Enum.KeyCode)
	ContextActionService:BindActionAtPriority(
		action,
		handler(callback),
		false,
		Enum.ContextActionPriority.High.Value,
		...
	)
end

local function showScreen(canGoBack: boolean)
	local ui = buildScreen(canGoBack)
	parts = ui
	layout()
	UiKit.onActivated(ui.prev, function()
		browse(-1)
	end)
	UiKit.onActivated(ui.nextButton, function()
		browse(1)
	end)
	UiKit.onActivated(ui.pick, pick)
	bind(ACTION_PREV, function()
		browse(-1)
	end, Enum.KeyCode.A, Enum.KeyCode.Left, Enum.KeyCode.ButtonL1)
	bind(ACTION_NEXT, function()
		browse(1)
	end, Enum.KeyCode.D, Enum.KeyCode.Right, Enum.KeyCode.ButtonR1)
	bind(ACTION_ACCEPT, pick, Enum.KeyCode.Return, Enum.KeyCode.ButtonA)
	if ui.back then
		UiKit.onActivated(ui.back, back)
		bind(ACTION_CANCEL, back, Enum.KeyCode.ButtonB)
	end
	gui:SetAttribute("Open", true)
	redraw()
end

-- API ---------------------------------------------------------------------------------------

-- Join from the air: no save is chosen yet; callbacks.onHeld receives the Save.Hold data, or
-- { elsewhere = true } when every lot is taken.
function PlotPicker.openJoin(request: Request, callbacks: JoinCallbacks)
	local wasOwned = owned
	teardownScreen()
	clearMarks()
	takeOver()
	UiKit.closeModals()
	local current: State = {
		rows = {},
		total = 0,
		index = 1,
		request = request,
		busy = false,
		join = callbacks,
		saveId = nil,
		callbacks = nil,
		animateFirst = wasOwned,
	}
	state = current
	if not wasOwned then
		aim(OVERVIEW, false)
	end
	showScreen(false)
	task.spawn(function()
		while state == current do
			fetchLots(current)
			if state ~= current then
				return
			end
			task.wait(if #current.rows == 0 then FIRST_LIST_RETRY_SECONDS else GameConfig.Start.LotRefreshSeconds)
		end
	end)
end

-- In-game switch to a save that needs a lot; choices is the Save.Plots data with pick == true.
function PlotPicker.open(saveId: string, choices: any, request: Request, callbacks: Callbacks)
	teardownScreen()
	local rows: { Row } = if type(choices) == "table" and type(choices.plots) == "table" then choices.plots else {}
	if #rows == 0 then
		PlotPicker.close()
		callbacks.onBack()
		return
	end
	local index = nil
	for position, row in ipairs(rows) do
		if row.plotId == choices.preselectId then
			index = position
			break
		end
	end
	if index == nil then
		for position, row in ipairs(rows) do
			if row.free then
				index = position
				break
			end
		end
	end
	takeOver()
	UiKit.closeModals()
	state = {
		rows = rows,
		total = if type(choices.total) == "number" then choices.total else #rows,
		index = index or 1,
		request = request,
		busy = false,
		join = nil,
		saveId = saveId,
		callbacks = callbacks,
		animateFirst = false,
	}
	UiKit.setBaseLayer(back)
	showScreen(true)
	focus(index or 1, false)
end

-- Removes everything the picker built and gives the camera back at once.
function PlotPicker.close()
	teardownScreen()
	clearMarks()
	if owned then
		owned = false
		cameraToken += 1
		UiKit.setRailHidden(false)
		releaseCamera()
	end
end

-- True while the browsing screen shows.
function PlotPicker.isOpen(): boolean
	return state ~= nil
end

-- Under the save panel: no browsing screen; the camera looks at the lot, which sits left of
-- the panel. nil: the view over the village, nothing marked.
function PlotPicker.frame(plotId: string?)
	local wasOwned = owned
	teardownScreen()
	takeOver()
	local number = if plotId ~= nil then tonumber(UiTheme.plotNumber(plotId)) else nil
	if plotId == nil or number == nil then
		clearMarks()
		aim(OVERVIEW, wasOwned)
		return
	end
	showMarks(plotId, localizedFormat("plotPickerLotLabel", number))
	local center, eye = plotView(number)
	if center and eye then
		local shifted = center + CFrame.lookAt(eye, center).RightVector * CONFIG.panelShift
		aim(CFrame.lookAt(eye, shifted), wasOwned)
		stream(center)
	end
end

local function characterRoot(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- A save is running: eases the camera behind the character, then hands it back. Does nothing
-- unless the picker holds the camera.
function PlotPicker.exitToCharacter()
	if not owned then
		return
	end
	teardownScreen()
	clearMarks()
	owned = false
	cameraToken += 1
	local token = cameraToken
	UiKit.setRailHidden(false)
	task.spawn(function()
		local deadline = os.clock() + ROOT_WAIT_SECONDS
		local root = characterRoot()
		while root == nil and token == cameraToken and os.clock() < deadline do
			task.wait(ROOT_POLL_SECONDS)
			root = characterRoot()
		end
		if token ~= cameraToken then
			return
		end
		if root then
			local eye = (root.CFrame * BEHIND_ROOT).Position
			aim(CFrame.lookAt(eye, root.Position), true, CONFIG.easeSeconds)
			task.wait(CONFIG.easeSeconds)
			if token ~= cameraToken then
				return
			end
		end
		releaseCamera()
	end)
end

-- CM2-G11: Save.Play activates the save before its response; the switch picker closes as soon
-- as this save is ready (the pick then returns on state ~= current).
player:GetAttributeChangedSignal("CompanyReady"):Connect(function()
	local current = state
	if
		current
		and current.saveId ~= nil
		and player:GetAttribute("CompanyReady") == true
		and player:GetAttribute("ActiveSaveId") == current.saveId
	then
		PlotPicker.exitToCharacter()
	end
end)

return PlotPicker
