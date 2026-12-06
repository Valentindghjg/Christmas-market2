--!strict
-- Layout mode (CM2-32/33a, docs/plans/CM2-32-33a.md): the Layout tile opens a modal bar on the
-- own lot. Tap (or click) a placed decoration or the Cocoa Machine to select it; Move starts the
-- DecorPlaceMode ghost for it (Decor.Move), Turn sends Decor.Move with yaw + YawStep, Put away sends
-- Decor.PickUp; Done leaves (CM2-LAYOUTFIX: no L or Q key). Only the plot's Decor folder can be
-- picked: display trees and the netting machine stay fixed (CM2-32/33b H10/H12: the HQ and the checkout
-- counters are selectable). The client check is only a preview; the server
-- checks every move again. Gamepad selection is out of scope (R6).
-- CM2-LAYOUTCAM (docs/plans/CM2-LAYOUTCAM.md): while the mode is open the camera hangs over the own
-- lot (LayoutCamera); leaving swings the camera back (instantly for the INSTANT exit reasons).
-- CM2-LAYOUT5 (docs/plans/CM2-LAYOUT5.md, R4): select first, mouse and touch alike. A tap on an own
-- decoration selects it (outline, bar Move/Turn/Put away/Done); only Move starts the ghost. Any other
-- tap clears the selection and names the reason. The own decorations glow and pulse (R6).
-- CM2-32/33b (H10): the HQ and every checkout counter are selectable too (selection id "hq"): Move
-- starts the HQ ghost (Fixture.Move of the Stand), Turn sends it with yaw + 90; the HQ has no Put away.
-- CM2-LAYOUTFREE-a: the break area (selection id "breakArea") is selectable: Move starts BreakAreaMode, Turn sends Staff.MoveBreakArea with rotation + 90; no Put away.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))
local DecorShop = require(Shared:WaitForChild("DecorShop")) -- CM2-DECORECON-b A3: nameKey
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local HqFrame = require(Shared:WaitForChild("HqFrame")) -- CM2-32/33b
local HqMove = require(Shared:WaitForChild("HqMove")) -- CM2-32/33b
local LayoutView = require(Shared:WaitForChild("LayoutView"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local PlacePointer = require(Shared:WaitForChild("PlacePointer")) -- CM2-LAYOUT5
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local PlaceGhost = require(script.Parent:WaitForChild("PlaceGhost") :: ModuleScript) -- CM2-LAYOUT5
local DecorPlaceMode = require(script.Parent:WaitForChild("DecorPlaceMode") :: ModuleScript)
local GamepadNav = require(script.Parent:WaitForChild("GamepadNav") :: ModuleScript) -- CM2-GAMEPAD
local LayoutCamera = require(script.Parent:WaitForChild("LayoutCamera") :: ModuleScript)
local BreakAreaMode = require(script.Parent:WaitForChild("BreakAreaMode") :: ModuleScript) -- CM2-LAYOUTFREE-a

local LayoutMode = {}

local player = Players.LocalPlayer :: Player

local MODAL_ID = "Layout"
local PICK_DISTANCE = 1000
local BAR_PADDING = 8
local BAR_GAP = 6
local BUTTON_MAX_WIDTH = 160
-- Exit reasons that restore the camera at once; every other reason swings it back.
local INSTANT: { [string]: boolean } = { died = true, character = true, company = true, save = true, plot = true }

-- Decor.Move error codes and the sentence shown for each one (else rewardErrorFailed); a copy of
-- DecorPlaceMode's map.
local MOVE_ERROR_KEYS: { [string]: string } = {
	InvalidPlacement = "decorBlocked",
	UnknownPlacement = "layoutGone",
	RateLimited = "shopErrorBusy",
	DuplicateRequest = "shopErrorBusy",
}

-- Refusal codes of DecorPlacement.check and the sentence shown for a blocked turn (else
-- decorBlocked); a copy of DecorPlaceMode's REASON_KEYS.
local TURN_REASON_KEYS: { [string]: string } = {
	OutsideLot = "stockOutsideLot",
	KeepClear = "stockKeepClear",
}

-- CM2-32/33b: Fixture.Move error codes (and turn refusals) and the sentence for each one; a copy of
-- DecorPlaceMode's HQ_ERROR_KEYS.
local HQ_ID = "hq"
local HQ_ERROR_KEYS: { [string]: string } = {
	OutsideLot = "stockOutsideLot",
	KeepClear = "stockKeepClear",
	TooClose = "stockTooClose",
	HqUnreachable = "hqUnreachable",
	HqBusy = "hqBusy",
	RateLimited = "shopErrorBusy",
	DuplicateRequest = "shopErrorBusy",
}

-- CM2-LAYOUTFREE-a: the break area's selection id and the Staff.MoveBreakArea error codes (and turn
-- refusals) with the sentence for each one.
local BREAK_ID = "breakArea"
local BREAK_ERROR_KEYS: { [string]: string } = {
	OutsideLot = "stockOutsideLot",
	KeepClear = "stockKeepClear",
	TooClose = "breakAreaTrees",
	RateLimited = "shopErrorBusy",
	DuplicateRequest = "shopErrorBusy",
}

local PICK_UP_ERROR_KEYS: { [string]: string } = {
	DecorFull = "decorErrorFull",
}

type Request = (action: string, payload: { [string]: any }) -> any

type Mode = {
	plot: Model,
	selected: string?,
	result: string?,
	inFlight: boolean,
	connections: { RBXScriptConnection },
	gui: ScreenGui,
	highlight: Highlight?,
	header: TextLabel,
	reason: TextLabel,
	buttons: { [string]: TextButton },
	-- CM2-LAYOUT5: the pulsing glows, the open time (pulse phase) and the kind of the last tap.
	glows: { Highlight },
	openedAt: number,
	lastKind: string?,
}

local mode: Mode? = nil
local refreshGlow: (current: Mode) -> ()
local bound = false
-- Studio probe (CM2-LAYOUTFIX F4, F4'): the last real press and real tile and Done activations.
local lastPress: { x: number, y: number, processed: boolean }? = nil
local lastGuiAt: { string } = {}
local tileClicks = 0
local doneClicks = 0
local request: Request = nil :: any
local refresh: () -> () = function() end
local tile: TextButton = nil :: any

-- Lot helpers ----------------------------------------------------------------------------------

local function plotModel(plotId: unknown): Model?
	if type(plotId) ~= "string" then
		return nil
	end
	local world = workspace:FindFirstChild("ChristmasMarketWorld")
	local plots = world and world:FindFirstChild("Plots")
	local plot = plots and plots:FindFirstChild(plotId)
	if plot and plot:IsA("Model") and plot.PrimaryPart then
		return plot
	end
	return nil
end

-- The placed model with `placementId` in the plot's Decor folder, else nil. CM2-32/33b: "hq" is
-- the plot's HQ model (StarterSalesTent). CM2-LAYOUTFREE-a: "breakArea" is the plot's BreakArea model.
local function findModel(plot: Model, placementId: string): Model?
	if placementId == HQ_ID then
		local hq = plot:FindFirstChild("StarterSalesTent")
		return if hq and hq:IsA("Model") then hq else nil
	end
	if placementId == BREAK_ID then
		local area = plot:FindFirstChild("BreakArea")
		return if area and area:IsA("Model") then area else nil
	end
	local folder = plot:FindFirstChild("Decor")
	if folder == nil then
		return nil
	end
	for _, child in folder:GetChildren() do
		if child:IsA("Model") and child:GetAttribute("PlacementId") == placementId then
			return child
		end
	end
	return nil
end

-- The selected model's entry from its attributes, else nil.
local function entryOf(model: Model): DecorPlaceMode.MoveEntry?
	local id, itemId = model:GetAttribute("PlacementId"), model:GetAttribute("ItemId")
	local x, z, yaw = model:GetAttribute("LotX"), model:GetAttribute("LotZ"), model:GetAttribute("Yaw")
	if
		type(id) ~= "string"
		or type(itemId) ~= "string"
		or type(x) ~= "number"
		or type(z) ~= "number"
		or type(yaw) ~= "number"
	then
		return nil
	end
	return { placementId = id, itemId = itemId, x = x, z = z, yaw = yaw }
end

-- Render ---------------------------------------------------------------------------------------

-- CM2-32/33b: the HQ spot the server replicated on the plot (CM2-LAYOUTFREE-b: the Stand's).
local function hqSpot(plot: Model): HqFrame.Placement
	local layout = HqFrame.layoutFrom(function(name: string): unknown
		return plot:GetAttribute(name)
	end)
	return HqFrame.placementOf(layout, "Stand")
end

local function render(current: Mode)
	local model = if current.selected then findModel(current.plot, current.selected) else nil
	local isHq = model ~= nil and current.selected == HQ_ID
	local isBreak = model ~= nil and current.selected == BREAK_ID -- CM2-LAYOUTFREE-a
	local itemId = if model and not isHq then model:GetAttribute("ItemId") else nil
	current.header.Text = if isHq
		then UiKit.localized("layoutHqTitle")
		elseif isBreak then UiKit.localized("breakAreaTitle")
		elseif type(itemId) == "string" then UiKit.localized(DecorShop.nameKey(itemId))
		else UiKit.localized("layoutTitle")
	-- CM2-LAYOUT5 R5: the hint names the action and Done; the input kind is read now, not cached.
	-- CM2-32/33b: the HQ is always there to pick, so the lot never counts as empty (no layoutEmpty).
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	current.reason.Text = current.result
		or UiKit.localized(LayoutView.hintKey(model ~= nil, false, touch, isHq or isBreak))
	UiKit.setStatusError(current.reason, current.result ~= nil)
	local buttons = current.buttons
	buttons.MoveButton.Text = UiKit.localized("layoutMove")
	buttons.TurnButton.Text = UiKit.localized("decorTurn")
	buttons.PutAwayButton.Text = UiKit.localized("layoutPutAway")
	buttons.DoneButton.Text = UiKit.localized("layoutDone")
	local enabled = model ~= nil and not current.inFlight
	UiKit.setEnabled(buttons.MoveButton, enabled, UiKit.Colors.Primary)
	UiKit.setEnabled(buttons.TurnButton, enabled, UiKit.Colors.Sand)
	local canPutAway = LayoutView.canPutAway(current.selected) -- CM2-LAYOUTFREE-a
	UiKit.setEnabled(buttons.PutAwayButton, enabled and canPutAway, UiKit.Colors.Sand)
	buttons.MoveButton.Active = enabled
	buttons.TurnButton.Active = enabled
	buttons.PutAwayButton.Active = enabled and canPutAway
end

-- Glow -----------------------------------------------------------------------------------------

local function destroyGlows(current: Mode)
	for _, glow in current.glows do
		glow:Destroy()
	end
	table.clear(current.glows)
end

-- CM2-32/33b: whether a direct plot child is the HQ model or a checkout counter.
local function isHqGroupModel(child: Instance): boolean
	return child.Name == "StarterSalesTent" or string.sub(child.Name, 1, 15) == "CheckoutCounter"
end

-- CM2-LAYOUT5 R6: a pulsing Highlight on each own decoration but the selected one (at most GlowMax,
-- by PlacementId). CM2-32/33b Amendment 2 B2: the HQ group glows too, first (StarterSalesTent, then
-- each CheckoutCounter* by Name), unless the HQ is selected; all within GlowMax.
refreshGlow = function(current: Mode)
	destroyGlows(current)
	local models: { Model } = {}
	if current.selected ~= HQ_ID then
		local tent = current.plot:FindFirstChild("StarterSalesTent")
		if tent ~= nil and tent:IsA("Model") then
			table.insert(models, tent)
		end
		local counters: { Model } = {}
		for _, child in current.plot:GetChildren() do
			if child:IsA("Model") and child.Name ~= "StarterSalesTent" and isHqGroupModel(child) then
				table.insert(counters, child)
			end
		end
		table.sort(counters, function(a, b)
			return a.Name < b.Name
		end)
		for _, counter in counters do
			table.insert(models, counter)
		end
	end
	-- CM2-LAYOUTFREE-a: the break area glows after the HQ group, unless it is selected.
	if current.selected ~= BREAK_ID then
		local area = current.plot:FindFirstChild("BreakArea")
		if area ~= nil and area:IsA("Model") then
			table.insert(models, area)
		end
	end
	local folder = current.plot:FindFirstChild("Decor")
	local decor: { Model } = {}
	if folder ~= nil then
		for _, child in folder:GetChildren() do
			local id = child:GetAttribute("PlacementId")
			if child:IsA("Model") and type(id) == "string" and id ~= current.selected then
				table.insert(decor, child)
			end
		end
	end
	table.sort(decor, function(a, b)
		return (a:GetAttribute("PlacementId") :: string) < (b:GetAttribute("PlacementId") :: string)
	end)
	for _, model in decor do
		table.insert(models, model)
	end
	local config = LayoutView.CONFIG
	local color = Color3.fromRGB(config.GlowColor[1], config.GlowColor[2], config.GlowColor[3])
	local fill = LayoutView.glowFill(os.clock() - current.openedAt)
	for index, model in ipairs(models) do
		if index > config.GlowMax then
			break
		end
		local glow = Instance.new("Highlight")
		glow.Name = "LayoutGlow"
		glow.Adornee = model
		glow.FillColor = color
		glow.OutlineColor = color
		glow.FillTransparency = fill
		glow.OutlineTransparency = config.GlowOutline
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.Parent = workspace.CurrentCamera
		table.insert(current.glows, glow)
	end
end

-- Selection ------------------------------------------------------------------------------------

local function setSelection(current: Mode, placementId: string?)
	local model = if placementId then findModel(current.plot, placementId) else nil
	current.selected = if model then placementId else nil
	current.result = nil
	if model then
		local highlight = current.highlight
		if highlight == nil then
			local created = Instance.new("Highlight")
			created.Name = "LayoutSelection"
			created.FillTransparency = 0.75
			created.OutlineColor = UiKit.Colors.Valid
			created.Parent = workspace.CurrentCamera
			current.highlight = created
			highlight = created
		end
		(highlight :: Highlight).Adornee = model
	elseif current.highlight then
		(current.highlight :: Highlight):Destroy()
		current.highlight = nil
	end
	refreshGlow(current)
	render(current)
end

-- What a tap hit (CM2-LAYOUT5 R4, A2): an own decoration (with its id), a fixed thing on the own lot, the
-- own lot's ground, another player's lot, or nothing on any lot. `part`: the hit part (nil: nothing).
local function classify(current: Mode, part: Instance?): (LayoutView.PickKind, string?)
	if part == nil then
		return "Outside", nil
	end
	local plot = current.plot
	local folder = plot:FindFirstChild("Decor")
	if folder ~= nil and part:IsDescendantOf(folder) then
		local node: Instance = part
		while node.Parent ~= folder and node.Parent ~= nil do
			node = node.Parent :: Instance
		end
		local id = if node:IsA("Model") then node:GetAttribute("PlacementId") else nil
		if type(id) == "string" then
			return "Own", id
		end
		return "Fixed", nil
	end
	if part:IsDescendantOf(plot) then
		-- CM2-32/33b (H10): a hit in the HQ or a checkout counter selects the HQ group ("hq").
		-- CM2-LAYOUTFREE-a: a hit in the break area selects it ("breakArea").
		local node: Instance = part
		while node.Parent ~= plot and node.Parent ~= nil do
			node = node.Parent :: Instance
		end
		local fixture = if node ~= part then LayoutView.fixtureId(node.Name) else nil
		if fixture then
			return "Own", fixture
		end
		-- CM2-LAYOUT5 A3 D2: the expansion pad is ground too; fence and parking stay Fixed.
		if
			part == plot.PrimaryPart
			or part.Parent == plot
			or table.find(PlaceGhost.groundParts(plot), part :: BasePart) ~= nil
		then
			return "Ground", nil
		end
		return "Fixed", nil
	end
	local plots = plot.Parent
	if plots ~= nil and part:IsDescendantOf(plots) then
		return "Other", nil
	end
	return "Outside", nil
end

-- CM2-LAYOUT5 A2: shows what a tap hit: an own decoration is selected, anything else names the reason.
local function showKind(current: Mode, kind: LayoutView.PickKind, id: string?)
	current.lastKind = kind
	if kind == "Own" then
		setSelection(current, id)
		return
	end
	setSelection(current, nil)
	current.result = UiKit.localized(LayoutView.pickReason(kind) :: string)
	render(current)
end

-- CM2-LAYOUT5 R4: while a request is in flight a tap only names the wait; returns whether it did.
local function showBusy(current: Mode): boolean
	if not current.inFlight then
		return false
	end
	current.lastKind = "Busy"
	current.result = UiKit.localized(LayoutView.pickReason("Busy") :: string)
	render(current)
	return true
end

-- CM2-LAYOUT5 R4: a tap along `ray` selects an own decoration or names why nothing was selected.
local function tapAt(current: Mode, ray: Ray?)
	if ray == nil then
		return
	end
	if showBusy(current) then
		return
	end
	local exclude: { Instance } = {}
	if player.Character then
		table.insert(exclude, player.Character)
	end
	if workspace.CurrentCamera then
		table.insert(exclude, workspace.CurrentCamera)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	local result = workspace:Raycast(ray.Origin, ray.Direction.Unit * PICK_DISTANCE, params)
	showKind(current, classify(current, result and result.Instance))
end

-- Close ----------------------------------------------------------------------------------------

local function close(reason: string)
	local current = mode
	if current == nil then
		return
	end
	mode = nil
	UiKit.holdPrompts("Layout", false)
	for _, connection in current.connections do
		connection:Disconnect()
	end
	if current.highlight then
		(current.highlight :: Highlight):Destroy()
	end
	destroyGlows(current)
	current.gui:Destroy()
	UiKit.releaseModal(MODAL_ID)
	if reason ~= "move" then
		LayoutCamera.exit(not INSTANT[reason])
	end
end

-- Actions --------------------------------------------------------------------------------------

local function errorKey(response: any, keys: { [string]: string }): string
	local code = if type(response) == "table" then response.errorCode else nil
	local key = if type(code) == "string" then keys[code] else nil
	return key or "rewardErrorFailed"
end

-- CM2-32/33b: turns the HQ by 90 degrees on its spot (CM2-LAYOUTFREE-b: Fixture.Move of the Stand).
local function turnHq(current: Mode)
	local spot = hqSpot(current.plot)
	local turned = { x = spot.x, z = spot.z, yaw = (spot.yaw + GameConfig.HqMove.YawStep) % 360 }
	local fits, code = HqMove.checkInput(DecorPlaceMode.plotInput(current.plot), "Stand", turned)
	if not fits then
		current.result = UiKit.localized(HQ_ERROR_KEYS[code or ""] or "decorBlocked")
		render(current)
		return
	end
	current.inFlight = true
	current.result = nil
	render(current)
	local response = request("Fixture.Move", { fixtureId = "Stand", x = turned.x, z = turned.z, yaw = turned.yaw })
	if mode ~= current then
		return
	end
	current.inFlight = false
	if not (type(response) == "table" and response.ok == true) then
		current.result = UiKit.localized(errorKey(response, HQ_ERROR_KEYS))
	end
	render(current)
end

-- CM2-LAYOUTFREE-a: turns the break area by 90 degrees on its spot (Staff.MoveBreakArea).
local function turnBreak(current: Mode)
	local plot = current.plot
	local x, z = plot:GetAttribute("BreakAreaX"), plot:GetAttribute("BreakAreaZ")
	local rotation = plot:GetAttribute("BreakAreaRotation")
	if type(x) ~= "number" or type(z) ~= "number" or type(rotation) ~= "number" then
		current.result = UiKit.localized("layoutGone")
		render(current)
		return
	end
	current.inFlight = true
	current.result = nil
	render(current)
	local response = request("Staff.MoveBreakArea", { x = x, z = z, rotation = (rotation + 90) % 360 })
	if mode ~= current then
		return
	end
	current.inFlight = false
	if not (type(response) == "table" and response.ok == true) then
		current.result = UiKit.localized(errorKey(response, BREAK_ERROR_KEYS))
	end
	render(current)
end

local function turn(current: Mode)
	if current.selected == BREAK_ID then
		if current.inFlight or findModel(current.plot, BREAK_ID) == nil then
			return
		end
		turnBreak(current)
		return
	end
	if current.selected == HQ_ID then
		if current.inFlight or findModel(current.plot, HQ_ID) == nil then
			return
		end
		turnHq(current)
		return
	end
	local id = current.selected
	local model = if id then findModel(current.plot, id) else nil
	local entry = if model then entryOf(model) else nil
	if id == nil or entry == nil or current.inFlight then
		return
	end
	local newYaw = (entry.yaw + GameConfig.DecorPlacement.YawStep) % 360
	local fits, code =
		DecorPlacement.check(DecorPlaceMode.plotInput(current.plot, id), entry.itemId, entry.x, entry.z, newYaw)
	if not fits then
		current.result = UiKit.localized(TURN_REASON_KEYS[code or ""] or "decorBlocked")
		render(current)
		return
	end
	current.inFlight = true
	current.result = nil
	render(current)
	local response = request("Decor.Move", { placementId = id, x = entry.x, z = entry.z, yaw = newYaw })
	if mode ~= current then
		return
	end
	current.inFlight = false
	if not (type(response) == "table" and response.ok == true) then
		current.result = UiKit.localized(errorKey(response, MOVE_ERROR_KEYS))
	end
	render(current)
end

local function putAway(current: Mode)
	local id = current.selected
	if not LayoutView.canPutAway(id) or current.inFlight then
		return
	end
	current.inFlight = true
	current.result = nil
	render(current)
	local response = request("Decor.PickUp", { placementId = id })
	if mode ~= current then
		return
	end
	current.inFlight = false
	if type(response) == "table" and response.ok == true then
		setSelection(current, nil)
		DecorPlaceMode.toast(UiKit.localized("decorBackInCrate"), false)
		refresh()
		return
	end
	current.result = UiKit.localized(errorKey(response, PICK_UP_ERROR_KEYS))
	render(current)
end

local open: (selectId: string?) -> ()

local move: (current: Mode) -> ()

-- CM2-32/33b: the HQ ghost from the replicated spot; layout mode reopens with "hq" after it.
local function moveHq(current: Mode)
	if current.inFlight or findModel(current.plot, HQ_ID) == nil then
		return
	end
	local spot = hqSpot(current.plot)
	close("move")
	local started = DecorPlaceMode.startHqMove(spot, request, refresh, function(reason: string)
		if reason == "moved" or reason == "cancel" or reason == "keyQ" then
			open(HQ_ID)
		end
		if mode == nil then
			LayoutCamera.exit(not INSTANT[reason])
		end
	end, true)
	if not started then
		open(HQ_ID)
		if mode == nil then
			LayoutCamera.exit(true)
		end
	end
end
-- CM2-LAYOUTFREE-a: the break-area ghost (BreakAreaMode); layout mode reopens with "breakArea" after it.
local function moveBreak(current: Mode)
	if current.inFlight or findModel(current.plot, BREAK_ID) == nil then
		return
	end
	local plotId = player:GetAttribute("PlotId")
	if type(plotId) ~= "string" then
		return
	end
	close("move")
	local started = BreakAreaMode.start(plotId, request, refresh, function(reason: string)
		if reason == "placed" or reason == "cancel" or reason == "keyQ" then
			open(BREAK_ID)
		end
		if mode == nil then
			LayoutCamera.exit(not INSTANT[reason])
		end
	end)
	if not started then
		open(BREAK_ID)
		if mode == nil then
			LayoutCamera.exit(true)
		end
	end
end
move = function(current: Mode)
	if current.selected == BREAK_ID then
		moveBreak(current)
		return
	end
	if current.selected == HQ_ID then
		moveHq(current)
		return
	end
	local id = current.selected
	local model = if id then findModel(current.plot, id) else nil
	local entry = if model then entryOf(model) else nil
	if entry == nil or current.inFlight then
		return
	end
	close("move")
	local placementId = entry.placementId
	local started = DecorPlaceMode.startMove(entry, request, refresh, function(reason: string)
		if reason == "moved" or reason == "cancel" or reason == "keyQ" then
			open(placementId)
		end
		if mode == nil then
			LayoutCamera.exit(not INSTANT[reason])
		end
	end, true)
	if not started then
		open(placementId)
		if mode == nil then
			LayoutCamera.exit(true)
		end
	end
end

-- Bar ------------------------------------------------------------------------------------------

local function placeBox(item: GuiObject, x: number, y: number, w: number, h: number)
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(w, h)
end

-- Laid out like DecorPlaceMode's bar: the stocking bar's frame, header and reason boxes; one row.
local function buildBar(current: Mode)
	local gui = current.gui
	local frame = Instance.new("Frame")
	frame.Name = "LayoutBar"
	frame:SetAttribute("GamepadFocus", false) -- CM2-GAMEPAD: layout mode is out of scope on a gamepad (R6)
	frame:SetAttribute("GamepadBar", true)
	frame.BackgroundColor3 = UiKit.Colors.Panel
	frame.BackgroundTransparency = 0.05
	frame.Active = true
	frame.Parent = gui
	UiKit.window(frame)
	local header = UiKit.label(frame, "Header", "", UiTheme.TextSize.Body)
	UiKit.headerBand(header, "layout", "left")
	local reason = UiKit.label(frame, "Reason", "", UiTheme.TextSize.Small)
	reason.TextColor3 = UiKit.Colors.DarkText
	reason.TextWrapped = false
	current.header = header
	current.reason = reason
	local order = { "MoveButton", "TurnButton", "PutAwayButton", "DoneButton" }
	local actions: { [string]: (input: InputObject?) -> () } = {
		MoveButton = function()
			move(current)
		end,
		TurnButton = function()
			turn(current)
		end,
		PutAwayButton = function()
			putAway(current)
		end,
		-- Studio probe (CM2-LAYOUTFIX F4'): a real activation passes the input; the press hook none.
		DoneButton = function(input: InputObject?)
			if input ~= nil then
				doneClicks += 1
			end
			close("done")
		end,
	}
	for _, id in ipairs(order) do
		-- CM2-LAYOUT5: Done is the big green button.
		local color = if id == "MoveButton"
			then UiKit.Colors.Primary
			elseif id == "DoneButton" then UiKit.Colors.Valid
			else UiKit.Colors.Sand
		local textSize = if id == "DoneButton" then UiTheme.TextSize.Body else UiTheme.TextSize.Small
		local button = UiKit.button(frame, id, "", color, textSize)
		UiKit.onActivated(button, actions[id])
		current.buttons[id] = button
	end
	UiKit.setIcon(current.buttons.MoveButton, "layout", "left")
	UiKit.setIcon(current.buttons.TurnButton, UiTheme.StockingIcons.Rotate, "left")
	UiKit.setIcon(current.buttons.PutAwayButton, UiTheme.StockingIcons.Store, "left")
	UiKit.setIcon(current.buttons.DoneButton, UiTheme.StockingIcons.Done, "left")
	table.insert(
		current.connections,
		UiKit.onLayout(gui, function(m)
			local layout = UiTheme.stockingBarLayout(m)
			local box = layout.frame
			local first = layout.controls.SizeSmall
			local buttonY = first.y
			local height = buttonY + first.h + BAR_PADDING
			placeBox(frame, box.x, box.y + box.h - height, box.w, height)
			LayoutCamera.setBottomInset(m.height - (box.y + box.h - height))
			placeBox(header, layout.header.x, layout.header.y, layout.header.w, layout.header.h)
			placeBox(reason, layout.reason.x, layout.reason.y, layout.reason.w, layout.reason.h)
			reason.TextSize = if m.compact then UiTheme.TextSize.Small else UiTheme.TextSize.Body
			-- CM2-LAYOUT5: three equal buttons and a Done 1.5 times as wide.
			local unit, done = LayoutView.barButtons(box.w - 2 * BAR_PADDING, BAR_GAP, BUTTON_MAX_WIDTH)
			for index, id in ipairs(order) do
				local width = if index == 4 then done else unit
				placeBox(current.buttons[id], BAR_PADDING + (index - 1) * (unit + BAR_GAP), buttonY, width, first.h)
			end
		end)
	)
end

-- Open -----------------------------------------------------------------------------------------

open = function(selectId: string?)
	if mode ~= nil or player:GetAttribute("CompanyReady") ~= true then
		return
	end
	local plot = plotModel(player:GetAttribute("PlotId"))
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if plot == nil or character == nil or humanoid == nil then
		return
	end
	local current: Mode = {
		plot = plot,
		selected = nil,
		result = nil,
		inFlight = false,
		connections = {},
		gui = UiKit.screenGui("LayoutModeUI", 20),
		highlight = nil,
		header = nil :: any,
		reason = nil :: any,
		buttons = {},
		glows = {},
		openedAt = os.clock(),
		lastKind = nil,
	}
	mode = current
	UiKit.holdPrompts("Layout", true)
	UiKit.claimModal(MODAL_ID, function()
		close("claim")
	end)
	buildBar(current)
	LayoutCamera.enter(plot)

	local function track(connection: RBXScriptConnection)
		table.insert(current.connections, connection)
	end
	track((humanoid :: Humanoid).Died:Connect(function()
		close("died")
	end))
	track(player.CharacterRemoving:Connect(function()
		close("character")
	end))
	track(player:GetAttributeChangedSignal("CompanyReady"):Connect(function()
		if player:GetAttribute("CompanyReady") ~= true then
			close("company")
		end
	end))
	track(player:GetAttributeChangedSignal("ActiveSaveId"):Connect(function()
		close("save")
	end))
	track(player:GetAttributeChangedSignal("PlotId"):Connect(function()
		close("plot")
	end))
	-- The Decor folder is rebuilt on every change: find the selection again by its id.
	-- CM2-32/33b: so is the HQ model on every move (Amendment 2 B2: and a counter, for its glow).
	-- CM2-LAYOUTFREE-a: and the break area on every move.
	track(plot.ChildAdded:Connect(function(child)
		if mode ~= current or (child.Name ~= "Decor" and child.Name ~= "BreakArea" and not isHqGroupModel(child)) then
			return
		end
		local id = current.selected
		if id ~= nil and findModel(plot, id) ~= nil then
			local result = current.result
			setSelection(current, id)
			current.result = result
			render(current)
		else
			setSelection(current, nil)
		end
	end))
	local touchStarts: { [InputObject]: { at: number, position: Vector3 } } = {}
	track(UserInputService.InputBegan:Connect(function(input, processed)
		if processed or mode ~= current or UserInputService:GetFocusedTextBox() ~= nil then
			return
		end
		if input.UserInputType == Enum.UserInputType.Touch then
			touchStarts[input] = { at = os.clock(), position = input.Position }
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			tapAt(current, PlaceGhost.mouseRay())
		elseif input.UserInputType == Enum.UserInputType.Keyboard then
			if input.KeyCode == Enum.KeyCode.R then
				turn(current)
			end
		end
	end))
	track(UserInputService.InputEnded:Connect(function(input, processed)
		if input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local began = touchStarts[input]
		touchStarts[input] = nil
		if processed or began == nil or mode ~= current then
			return
		end
		local moved = (input.Position - began.position).Magnitude
		if not PlacePointer.isTap(os.clock() - began.at, moved) then
			return
		end
		tapAt(current, PlaceGhost.screenRay(input.Position.X, input.Position.Y))
	end))
	-- CM2-LAYOUT5 R6: one pulse for all glows.
	track(RunService.RenderStepped:Connect(function()
		local fill = LayoutView.glowFill(os.clock() - current.openedAt)
		for _, glow in current.glows do
			glow.FillTransparency = fill
		end
	end))
	render(current)
	refreshGlow(current)
	if selectId ~= nil then
		setSelection(current, selectId)
	end
end

-- Bind -----------------------------------------------------------------------------------------

-- Studio hook targets: the plot the hooks use (the open layout's, else the own lot).
local function hookPlot(): Model?
	local current = mode
	return if current then current.plot else plotModel(player:GetAttribute("PlotId"))
end

-- Studio hook target `fixed`: a part of the first fixed model on the lot (by name), or nil.
-- CM2-32/33b Amendment 2 B1: the HQ and the checkout counters are selectable, not fixed.
-- CM2-LAYOUTFREE-a: so is the break area.
local function fixedPart(plot: Model): BasePart?
	local models: { Model } = {}
	for _, child in plot:GetChildren() do
		if child:IsA("Model") and child.Name ~= "Decor" and child.Name ~= "BreakArea" and not isHqGroupModel(child) then
			table.insert(models, child)
		end
	end
	table.sort(models, function(a, b)
		return a.Name < b.Name
	end)
	return if models[1] then models[1]:FindFirstChildWhichIsA("BasePart", true) else nil
end

-- Studio hook target `other`: the PrimaryPart of the nearest other lot, or nil.
local function otherPart(plot: Model): BasePart?
	local primary = plot.PrimaryPart :: BasePart
	local best: BasePart? = nil
	local bestDistance = math.huge
	for _, other in (plot.Parent :: Instance):GetChildren() do
		if other ~= plot and other:IsA("Model") and other.PrimaryPart ~= nil then
			local part = other.PrimaryPart :: BasePart
			local distance = (part.Position - primary.Position).Magnitude
			if distance < bestDistance then
				best, bestDistance = part, distance
			end
		end
	end
	return best
end

-- Studio hook target `pad` (CM2-LAYOUT5 A3): the expansion pad and a point 4 studs inside its back edge
-- (the side away from the lot centre); nil without a pad or while it is not grown (NoPad).
local function padTarget(plot: Model): (BasePart?, Vector3?)
	local primary = plot.PrimaryPart :: BasePart
	local visuals = plot:FindFirstChild("ProgressionVisuals")
	local pad = visuals and visuals:FindFirstChild("LotExpansionPad")
	if pad == nil or not pad:IsA("BasePart") then
		return nil, nil
	end
	local side = math.sign(pad.Position.Z - primary.Position.Z)
	if side == 0 then
		return nil, nil
	end
	local z = pad.Position.Z + side * (pad.Size.Z / 2 - 4)
	return pad, Vector3.new(pad.Position.X, pad.Position.Y + pad.Size.Y / 2, z)
end

-- Studio hook targets (CM2-LAYOUT5 step 9): the world point of a placementId, `lot` (top centre of the
-- own lot), `fixed` (a fixed thing on the own lot), `other` (the nearest other lot) or `sky`; else nil.
local function targetPoint(target: string): Vector3?
	local camera = workspace.CurrentCamera
	if target == "sky" then
		return if camera then camera.CFrame.Position + Vector3.new(0, 500, 0) else nil
	end
	local plot = hookPlot()
	if plot == nil then
		return nil
	end
	local primary = plot.PrimaryPart :: BasePart
	if target == "lot" then
		return primary.Position + Vector3.new(0, primary.Size.Y / 2, 0)
	elseif target == "fixed" then
		local part = fixedPart(plot)
		return if part then part.Position else nil
	elseif target == "other" then
		local part = otherPart(plot)
		return if part then part.Position else nil
	elseif target == "pad" then
		local _, point = padTarget(plot)
		return point
	end
	local model = findModel(plot, target)
	if model == nil then
		return nil
	end
	local box = model:GetBoundingBox()
	return box.Position
end

-- Studio hook `hit <t>` (CM2-LAYOUT5 A2): the part a target stands for, with no ray: a placementId's first
-- part, `lot` (the PrimaryPart), `fixed`, `other` or `sky` (nil part). `found` is false for an unknown target.
local function targetPart(target: string): (boolean, Instance?)
	if target == "sky" then
		return true, nil
	end
	local plot = hookPlot()
	if plot == nil then
		return false, nil
	end
	local part: BasePart? = nil
	if target == "lot" then
		part = plot.PrimaryPart
	elseif target == "fixed" then
		part = fixedPart(plot)
	elseif target == "other" then
		part = otherPart(plot)
	elseif target == "pad" then
		part = padTarget(plot)
	else
		local model = findModel(plot, target)
		part = if model then model:FindFirstChildWhichIsA("BasePart", true) else nil
	end
	return part ~= nil, part
end

-- Studio probe (CM2-LAYOUT5): whether the status line shows its red error badge.
local function errorBadgeShown(label: TextLabel): boolean
	local badge = label:FindFirstChild("ErrorBadge")
	return badge ~= nil and badge:IsA("GuiObject") and badge.Visible
end

local function toggle()
	if mode ~= nil then
		close("toggle")
	elseif LayoutCamera.isActive() then
		-- A move ghost is running over the overhead camera: closing it swings the camera back.
		UiKit.closeModals()
	elseif tile.Visible then
		open(nil)
	end
end

-- Adds the Layout tile (no key, CM2-LAYOUTFIX). request sends one business action; refresh asks
-- for a new summary after a change. Call once.
function LayoutMode.bind(requestFn: Request, refreshFn: () -> ())
	if bound then
		return
	end
	bound = true
	request = requestFn
	refresh = refreshFn
	tile = UiKit.addActionTile("LayoutTile", "layoutTile", 10, "layout")

	local function update()
		local shown = player:GetAttribute("CompanyReady") == true and type(player:GetAttribute("PlotId")) == "string"
		tile.Visible = shown and not GamepadNav.isGamepad() -- CM2-GAMEPAD
	end
	GamepadNav.onModeChanged(update) -- CM2-GAMEPAD Amendment 2: force and PreferredInput changes
	player:GetAttributeChangedSignal("CompanyReady"):Connect(update)
	player:GetAttributeChangedSignal("PlotId"):Connect(update)
	update()
	-- Studio probe (CM2-LAYOUTFIX F4'): a real activation (also through the tap area) passes the
	-- input; the press hook passes none.
	UiKit.onActivated(tile, function(input: InputObject?)
		if input ~= nil then
			tileClicks += 1
		end
		toggle()
	end)

	-- Studio probe (CM2-LAYOUTFIX F4, read-only): the last real mouse or touch press with the top
	-- three GUI objects under it.
	if RunService:IsStudio() then
		UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
			local kind = input.UserInputType
			if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
				return
			end
			local x = math.floor(input.Position.X + 0.5)
			local y = math.floor(input.Position.Y + 0.5)
			lastPress = { x = x, y = y, processed = processed }
			local names = {}
			local playerGui = player:FindFirstChildOfClass("PlayerGui")
			if playerGui ~= nil then
				for index, object in ipairs(playerGui:GetGuiObjectsAtPosition(x, y)) do
					if index > 3 then
						break
					end
					table.insert(names, object.Name)
				end
			end
			lastGuiAt = names
		end)
	end

	-- Studio only (CM2-32/33a Amendment 1): `settle` closes other windows, `toggle` stands in for
	-- a tile click, `select <id>` and `pick <id>` select a placement, `where <t>` and `tapat <t>`
	-- (CM2-LAYOUT5) locate or tap a target, `hit <t>` (A2) classifies a target with no ray; every success
	-- returns the layout state.
	UiKit.setStudioAction("layout", function(arg: string)
		local at: { x: number, y: number, onScreen: boolean }? = nil
		if arg == "settle" then
			UiKit.closeModals()
			UiKit.setComputerOpen(false)
		elseif arg == "toggle" then
			toggle()
		elseif string.sub(arg, 1, 7) == "select " then
			local current = mode
			if current == nil then
				return { ok = false, errorCode = "NotOpen" }
			end
			setSelection(current, string.sub(arg, 8))
		elseif string.sub(arg, 1, 5) == "pick " then
			-- CM2-LAYOUT5 R4: the tap result for a placement (select only; Move starts the ghost).
			local current = mode
			if current == nil then
				return { ok = false, errorCode = "NotOpen" }
			end
			setSelection(current, string.sub(arg, 6))
		elseif string.sub(arg, 1, 6) == "where " or string.sub(arg, 1, 6) == "tapat " then
			-- CM2-LAYOUT5: `where <t>` reports the screen point of a target, `tapat <t>` taps along the
			-- camera ray to it.
			local point = targetPoint(string.sub(arg, 7))
			local camera = workspace.CurrentCamera
			if point == nil and string.sub(arg, 7) == "pad" then
				return { ok = false, errorCode = "NoPad" }
			end
			if point == nil or camera == nil then
				return { ok = false, errorCode = "BadTarget" }
			end
			if string.sub(arg, 1, 6) == "where " then
				local screen, onScreen = camera:WorldToScreenPoint(point)
				at = { x = math.floor(screen.X + 0.5), y = math.floor(screen.Y + 0.5), onScreen = onScreen }
			else
				local current = mode
				if current == nil then
					return { ok = false, errorCode = "NotOpen" }
				end
				-- CM2-LAYOUT5 A2: the ray needs the entered overhead camera.
				if LayoutCamera.state() ~= "Overhead" then
					return { ok = false, errorCode = "CameraNotReady" }
				end
				local origin = camera.CFrame.Position
				tapAt(current, Ray.new(origin, point - origin))
			end
		elseif string.sub(arg, 1, 4) == "hit " then
			local current = mode
			if current == nil then
				return { ok = false, errorCode = "NotOpen" }
			end
			local found, part = targetPart(string.sub(arg, 5))
			if not found then
				return { ok = false, errorCode = if string.sub(arg, 5) == "pad" then "NoPad" else "BadTarget" }
			end
			if not showBusy(current) then
				showKind(current, classify(current, part))
			end
		elseif string.sub(arg, 1, 6) == "ghost " then
			local gx, gz = string.match(arg, "^ghost (%-?[%d%.]+) (%-?[%d%.]+)$")
			local x, z = tonumber(gx), tonumber(gz)
			if x == nil or z == nil or not DecorPlaceMode.setPointerSpot(x, z) then
				return { ok = false, errorCode = "NoGhost" }
			end
		end
		local current = mode
		local camera = workspace.CurrentCamera
		return {
			ok = true,
			ready = player:GetAttribute("CompanyReady") == true,
			plot = type(player:GetAttribute("PlotId")) == "string",
			tile = tile.Visible,
			modal = UiKit.heldModal() or false,
			computer = UiKit.isComputerOpen(),
			open = current ~= nil,
			selected = current and current.selected or false,
			header = current and current.header.Text or false,
			reason = current and current.reason.Text or false,
			camera = LayoutCamera.state(),
			cameraType = if camera then camera.CameraType.Name else false,
			zoom = if camera
				then math.floor((camera.CFrame.Position - camera.Focus.Position).Magnitude * 10 + 0.5) / 10
				else false,
			moveOff = LayoutCamera.controlsLocked(),
			corners = LayoutCamera.cornersInView(),
			ghost = DecorPlaceMode.ghostState(),
			lastPress = lastPress or false,
			guiAt = lastGuiAt,
			tileClicks = tileClicks,
			doneClicks = doneClicks,
			restoredType = LayoutCamera.restoredType() or false,
			-- CM2-LAYOUT5 probes.
			tilesShown = UiKit.actionTilesShown(),
			outsideCloses = UiKit.outsideCloseCount(),
			promptsOn = UiKit.promptsEnabled(),
			doneWidth = if current then current.buttons.DoneButton.AbsoluteSize.X else false,
			moveWidth = if current then current.buttons.MoveButton.AbsoluteSize.X else false,
			reasonFits = if current then current.reason.TextFits else false,
			reasonError = if current then errorBadgeShown(current.reason) else false,
			glow = if current then #current.glows else 0,
			pickKind = current and current.lastKind or false,
			at = at,
		}
	end)
end

return LayoutMode
