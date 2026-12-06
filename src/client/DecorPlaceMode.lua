--!strict
-- Decor place mode (CM2-DECO3, docs/plans/CM2-DECO3.md): a modal bar that places one crate item on
-- the own lot. CM2-DECORPLACE (docs/plans/CM2-DECORPLACE.md): it works like tree placement. A ghost
-- (the model, half transparent, over a green/red footprint) starts GhostDistance in front of the
-- character (a move: on the entry's spot), then follows the mouse on the lot (desktop) or jumps
-- to a tapped lot point (touch), snapped to the decor Grid. Turn (R), a click on the lot, Place!
-- or Enter confirm; Cancel (Q) closes. A confirm counts only after the arm window, and Place! only
-- for a press that began on it after the mode opened (PlacePointer.confirmAllowed). The client
-- check is only a preview: the server checks Decor.Place again and decides.
-- bindPickUp enables the `DecorPickUp` prompts of the own plot and sends Decor.PickUp.
-- CM2-32/33a: startMove runs the same ghost for one placed entry and sends Decor.Move.
-- CM2-LAYOUTCAM: with `pointer` a held touch also drags the ghost over the lot.
-- CM2-LAYOUTFREE-b2: startFixtureMove runs the ghost for one fixture (footprint plates, no art) and
-- sends Fixture.Move; the server checks the spot again and decides.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GamepadFocus = require(Shared:WaitForChild("GamepadFocus")) -- CM2-GAMEPAD
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary"))
local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))
local DecorShop = require(Shared:WaitForChild("DecorShop")) -- CM2-DECORECON-b A3: nameKey
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local HqFrame = require(Shared:WaitForChild("HqFrame")) -- CM2-32/33b
local HqMove = require(Shared:WaitForChild("HqMove")) -- CM2-32/33b
local LayoutView = require(Shared:WaitForChild("LayoutView")) -- CM2-LAYOUTFREE-b2: fixture titles and models
local PlacePointer = require(Shared:WaitForChild("PlacePointer")) -- CM2-DECORPLACE
local Stocking = require(Shared:WaitForChild("Stocking"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local PlaceGhost = require(script.Parent:WaitForChild("PlaceGhost") :: ModuleScript) -- CM2-DECORPLACE
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local GamepadNav = require(script.Parent:WaitForChild("GamepadNav") :: ModuleScript) -- CM2-GAMEPAD

local DecorPlaceMode = {}

local player = Players.LocalPlayer :: Player

local MODAL_ID = "DecorPlace"
local CONFIG = GameConfig.DecorPlacement
local VALID_COLOR = UiKit.Colors.Valid
local INVALID_COLOR = UiKit.Colors.Red
local GHOST_TRANSPARENCY = 0.5
local FOOTPRINT_HEIGHT = 0.2
local BAR_PADDING = 8
local BAR_GAP = 6
local BUTTON_MAX_WIDTH = 160
local TOAST_SECONDS = 2.8

-- Refusal codes of DecorPlacement.check and the sentence that explains each one (else decorBlocked).
local REASON_KEYS: { [string]: string } = {
	OutsideLot = "stockOutsideLot",
	KeepClear = "stockKeepClear",
}

-- Decor.Place error codes and the sentence shown for each one (else rewardErrorFailed).
local PLACE_ERROR_KEYS: { [string]: string } = {
	NotInCrate = "decorNoneLeft",
	DecorLimit = "decorLimit",
	InvalidPlacement = "decorBlocked",
	RateLimited = "shopErrorBusy",
	DuplicateRequest = "shopErrorBusy",
}

local PICK_UP_ERROR_KEYS: { [string]: string } = {
	DecorFull = "decorErrorFull",
}

-- CM2-32/33a: Decor.Move error codes and the sentence shown for each one (else rewardErrorFailed).
local MOVE_ERROR_KEYS: { [string]: string } = {
	InvalidPlacement = "decorBlocked",
	UnknownPlacement = "layoutGone",
	RateLimited = "shopErrorBusy",
	DuplicateRequest = "shopErrorBusy",
}

-- CM2-LAYOUTFREE-b2: Fixture.Move error codes (and preview refusals) and the sentence shown for each
-- one (else rewardErrorFailed; the preview falls back to decorBlocked).
local FIXTURE_ERROR_KEYS: { [string]: string } = {
	OutsideLot = "stockOutsideLot",
	KeepClear = "stockKeepClear",
	TooClose = "stockTooClose",
	HqUnreachable = "hqUnreachable",
	NetUnreachable = "netUnreachable",
	HqBusy = "hqBusy",
	NetBusy = "netBusy",
	UnknownFixture = "layoutGone",
	RateLimited = "shopErrorBusy",
	DuplicateRequest = "shopErrorBusy",
}
DecorPlaceMode.FIXTURE_ERROR_KEYS = FIXTURE_ERROR_KEYS

-- The faded original while it is being moved (CM2-32/33a).
local MOVING_FADE = 0.6

type Request = (action: string, payload: { [string]: any }) -> any

export type MoveEntry = { placementId: string, itemId: string, x: number, z: number, yaw: number }

type Session = {
	plot: Model,
	itemId: string,
	x: number,
	z: number,
	yaw: number,
	input: Stocking.LayoutInput,
	valid: boolean,
	code: string?,
	lastPreviewAt: number,
	inFlight: boolean,
	result: string?,
	request: Request,
	refresh: () -> (),
	connections: { RBXScriptConnection },
	gui: ScreenGui,
	ghostFolder: Folder,
	art: Model?,
	footprint: Part,
	header: TextLabel,
	reason: TextLabel,
	buttons: { [string]: TextButton },
	moving: MoveEntry?, -- CM2-32/33a
	onExit: ((reason: string) -> ())?, -- CM2-32/33a
	pointer: boolean, -- CM2-LAYOUTCAM: the ghost follows a held click or touch
	aim: Vector2?, -- CM2-LAYOUTCAM: the last pointer position
	dragInput: InputObject?, -- CM2-LAYOUTCAM: the finger that began off the GUI, while held
	startedAt: number, -- CM2-DECORPLACE: os.clock() when the mode opened (arm window)
	placePressAt: number?, -- CM2-DECORPLACE: when the last press on Place! began
	bar: Frame?, -- CM2-DECORPLACE Amendment 2: the bar frame; the mouse over it keeps the ghost
	holdMouse: Vector2?, -- CM2-DECORPLACE Amendment 1: the mouse location when a spot was set
	fixtureId: string?, -- CM2-LAYOUTFREE-b2: the fixture the session moves, else nil
	fixtureParts: { [string]: Part }, -- CM2-LAYOUTFREE-b2: one plate per member box (FixtureGhost_<id>)
}

local session: Session? = nil
local unbindPad: (() -> ())? = nil -- CM2-GAMEPAD

local function padKey(name: string): Enum.KeyCode
	return (Enum.KeyCode :: any)[name]
end

-- CM2-DECORPLACE: the last confirm source that placed and the count of refused confirms; they
-- survive exit and are read by the Studio action.
local lastConfirm: string = ""
local ignoredConfirms = 0

-- Lot frame helpers (same code as BreakAreaMode) -----------------------------------------------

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

local function plotCenter(plot: Model): Vector3
	return (plot.PrimaryPart :: BasePart).Position
end

local function plotFacing(plot: Model): number
	return Stocking.facing(plotCenter(plot).Z)
end

local function groundY(plot: Model): number
	return PlaceGhost.groundY(plot)
end

local function worldPoint(plot: Model, x: number, z: number): Vector3
	local center = plotCenter(plot)
	return Vector3.new(center.X + x, groundY(plot), center.Z + plotFacing(plot) * z)
end

local function snapGrid(value: number, grid: number?): number
	return PlacePointer.snap(value, grid or CONFIG.Grid)
end

-- CM2-32/33b: the grid of the session (a fixture moves on HqMove.Grid).
local function gridOf(current: { fixtureId: string? }): number
	return if current.fixtureId ~= nil then GameConfig.HqMove.Grid else CONFIG.Grid
end

-- Toast ----------------------------------------------------------------------------------------

local toastGui: ScreenGui? = nil
local toastLabel: TextLabel? = nil
local toastBox: UiTheme.Box = { x = 0, y = 0, w = 0, h = 0 }
local toastToken = 0

local function showToast(text: string, isError: boolean)
	if toastGui == nil then
		local gui = UiKit.screenGui("DecorToastUI", 30)
		local label = Instance.new("TextLabel")
		label.Name = "Toast"
		label.BackgroundColor3 = UiKit.Colors.Toast
		label.TextColor3 = UiKit.Colors.DarkText
		label.FontFace = UiTheme.fontFace("Body")
		label.TextSize = UiTheme.TextSize.Body
		label.TextWrapped = true
		label.Visible = false
		label.Parent = gui
		UiKit.card(label)
		UiKit.setCardKind(label, "pill")
		UiKit.onLayout(gui, function(m)
			local box = UiTheme.hudLayout(m, 0).toast
			toastBox = box
			label.Position = UDim2.fromOffset(box.x, box.y)
			label.Size = UDim2.fromOffset(box.w, box.h)
		end)
		toastGui = gui
		toastLabel = label
	end
	local label = toastLabel :: TextLabel
	label.Text = text
	UiKit.setStatusError(label, isError)
	label.Visible = true
	UiKit.animateToast(label, toastBox, true)
	toastToken += 1
	local token = toastToken
	task.delay(TOAST_SECONDS, function()
		if toastToken == token then
			UiKit.animateToast(label, toastBox, false)
		end
	end)
	task.delay(TOAST_SECONDS + 0.2, function()
		if toastToken == token then
			label.Visible = false
		end
	end)
end

-- CM2-32/33a: the toast for other modes (LayoutMode).
function DecorPlaceMode.toast(text: string, isError: boolean)
	showToast(text, isError)
end

-- Exit -----------------------------------------------------------------------------------------

-- CM2-32/33a: fades (or restores) the original model of the entry being moved, when it exists.
local function fadeOriginal(plot: Model, placementId: string, value: number)
	local folder = plot:FindFirstChild("Decor")
	local model = folder and folder:FindFirstChild("Decor_" .. placementId)
	if model == nil then
		return
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.LocalTransparencyModifier = value
		end
	end
end

-- CM2-LAYOUTFREE-b2: fades (or restores) only the plot model of the fixture being moved.
local function fadeFixture(plot: Model, fixtureId: string, value: number)
	local name = LayoutView.fixtureModelName(fixtureId)
	local model = if name then plot:FindFirstChild(name) else nil
	if model == nil then
		return
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.LocalTransparencyModifier = value
		end
	end
end

local function trace(message: string)
	if RunService:IsStudio() then
		print("[DECOR] " .. message)
	end
end

local function exit(reason: string)
	local current = session
	if current == nil then
		return
	end
	trace("exit " .. reason)
	session = nil
	UiKit.holdPrompts("DecorPlace", false)
	for _, connection in current.connections do
		connection:Disconnect()
	end
	if unbindPad then
		unbindPad()
		unbindPad = nil
	end
	UiKit.releaseModal(MODAL_ID)
	current.ghostFolder:Destroy()
	current.gui:Destroy()
	local moving = current.moving
	if moving then
		fadeOriginal(current.plot, moving.placementId, 0)
	end
	local fixtureId = current.fixtureId
	if fixtureId ~= nil then
		fadeFixture(current.plot, fixtureId, 0)
	end
	local onExit = current.onExit
	if onExit then
		task.defer(onExit, reason)
	end
end

-- Preview --------------------------------------------------------------------------------------

-- The plot's trees, level, break area and placed decor, read from the replicated world. The Decor
-- model whose PlacementId is `ignoreId` is skipped (CM2-32/33a: the entry being moved).
local function plotInput(plot: Model, ignoreId: string?): Stocking.LayoutInput
	local trees: { Stocking.Tree } = {}
	local display = plot:FindFirstChild("DisplayedTrees")
	if display then
		for _, model in display:GetChildren() do
			local x, z, sizeId = model:GetAttribute("LotX"), model:GetAttribute("LotZ"), model:GetAttribute("SizeId")
			if type(x) == "number" and type(z) == "number" and type(sizeId) == "string" then
				table.insert(trees, { x = x, z = z, sizeId = sizeId })
			end
		end
	end
	local decor: { Stocking.Box } = {}
	local folder = plot:FindFirstChild("Decor")
	if folder then
		for _, model in folder:GetChildren() do
			local x, z, yaw = model:GetAttribute("LotX"), model:GetAttribute("LotZ"), model:GetAttribute("Yaw")
			local skip = ignoreId ~= nil and model:GetAttribute("PlacementId") == ignoreId
			if not skip and type(x) == "number" and type(z) == "number" and type(yaw) == "number" then
				local box = DecorFootprint.box(model:GetAttribute("ItemId"), x, z, yaw)
				if box then
					table.insert(decor, box)
				end
			end
		end
	end
	local level = plot:GetAttribute("LotExpansionLevel")
	local areaX, areaZ = plot:GetAttribute("BreakAreaX"), plot:GetAttribute("BreakAreaZ")
	return {
		lotExpansion = if type(level) == "number" then level else 0,
		trees = trees,
		breakArea = if type(areaX) == "number" and type(areaZ) == "number" then { x = areaX, z = areaZ } else nil,
		decor = decor,
		-- CM2-32/33b, CM2-LAYOUTFREE-b: the fixture layout the server replicated on the plot.
		hq = HqFrame.layoutFrom(function(name: string): unknown
			return plot:GetAttribute(name)
		end),
	}
end

DecorPlaceMode.plotInput = plotInput -- CM2-32/33a

-- The placement id to leave out of the preview input (the entry being moved), else nil.
local function ignoredId(current: Session): string?
	local moving = current.moving
	return if moving then moving.placementId else nil
end

local function reasonText(current: Session): string
	if current.valid then
		-- CM2-DECORPLACE: a tap only moves the ghost; a click on the lot places.
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		return UiKit.localized(if touch then "decorGoodSpotTap" else "decorGoodSpotClick")
	end
	local keys = if current.fixtureId ~= nil then FIXTURE_ERROR_KEYS else REASON_KEYS
	local key = if current.code then keys[current.code] else nil
	return UiKit.localized(key or "decorBlocked")
end

-- The preview check of the lot spot (x, z) at the session's turn (CM2-LAYOUTFREE-b2: HqMove for a
-- fixture).
local function checkSpot(current: Session, x: number, z: number): (boolean, string?)
	if current.fixtureId ~= nil then
		return HqMove.checkInput(current.input, current.fixtureId, { x = x, z = z, yaw = current.yaw })
	end
	return DecorPlacement.check(current.input, current.itemId, x, z, current.yaw)
end

local function evaluate(current: Session)
	current.valid, current.code = checkSpot(current, current.x, current.z)
end

-- The lot point GhostDistance plus half the turned footprint in front of the character.
local function follow(current: Session)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return
	end
	local box = DecorFootprint.box(current.itemId, 0, 0, current.yaw)
	local half = if box then math.max(box.maxX, box.maxZ) else 0
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then
		return
	end
	local point = root.Position + flat.Unit * (CONFIG.GhostDistance + half)
	local center = plotCenter(current.plot)
	current.x = snapGrid(point.X - center.X, gridOf(current))
	current.z = snapGrid((point.Z - center.Z) * plotFacing(current.plot), gridOf(current))
end

-- CM2-DECORPLACE: puts the ghost on the snapped lot point the camera ray hits (the lot ground,
-- else its plane); a changed spot clears the last request result. DECORPLACE A3: `plane` false (the
-- mouse hover only) aims on the lot ground alone, off it the last spot holds. BARPATH: a hover on
-- a red spot keeps a held green spot (PlacePointer.hoverMoves); a click or tap still moves there.
local function aimAt(current: Session, ray: Ray?, plane: boolean?)
	if ray == nil then
		return
	end
	local plot = current.plot
	local hit = PlaceGhost.lotHit(plot, ray, plane ~= false)
	if hit == nil then
		return
	end
	local x, z = PlacePointer.lotSpot(plotCenter(plot), plotFacing(plot), hit, gridOf(current))
	if x ~= current.x or z ~= current.z then
		if plane == false then
			local spotValid, spotCode = checkSpot(current, x, z)
			if not PlacePointer.hoverMoves(current.valid, spotValid) then
				return
			end
			current.valid, current.code = spotValid, spotCode
		end
		current.x = x
		current.z = z
		current.result = nil
	end
end

-- CM2-LAYOUTFREE-b2: one plate per member box of the fixture at the ghost's spot.
local function renderFixture(current: Session, fixtureId: string)
	local plot = current.plot
	local spot: HqFrame.Placement = { x = current.x, z = current.z, yaw = current.yaw }
	for _, box in ipairs(HqFrame.memberBoxes({ [fixtureId] = spot }, fixtureId)) do
		local plate = current.fixtureParts[box.id :: string]
		if plate then
			local base = worldPoint(plot, (box.minX + box.maxX) / 2, (box.minZ + box.maxZ) / 2)
			plate.Size = Vector3.new(box.maxX - box.minX, FOOTPRINT_HEIGHT, box.maxZ - box.minZ)
			plate.CFrame = CFrame.new(base + Vector3.new(0, FOOTPRINT_HEIGHT / 2, 0))
			plate.Color = if current.valid then VALID_COLOR else INVALID_COLOR
		end
	end
	local key, number = LayoutView.titleKey(fixtureId)
	current.header.Text = if number ~= nil then UiKit.localizedFormat(key, number) else UiKit.localized(key)
end

-- CM2-LAYOUTCAM: the lot point under the held touch.
local function followPointer(current: Session)
	local aim = current.aim
	if aim == nil then
		return
	end
	aimAt(current, PlaceGhost.screenRay(aim.X, aim.Y))
end

local function render(current: Session)
	local fixtureId = current.fixtureId
	if fixtureId ~= nil then
		renderFixture(current, fixtureId)
		current.reason.Text = current.result or reasonText(current)
		local hqButtons = current.buttons
		hqButtons.TurnButton.Text = UiKit.localized("decorTurn")
		hqButtons.PlaceButton.Text = UiKit.localized("decorPlaceNow")
		UiKit.setEnabled(hqButtons.PlaceButton, current.valid and not current.inFlight, UiKit.Colors.Primary)
		hqButtons.PlaceButton.Active = current.valid and not current.inFlight -- CM2-DECORPLACE
		UiKit.setStatusError(current.reason, (not current.valid) or current.result ~= nil)
		hqButtons.CancelButton.Text = UiKit.localized("decorCancel")
		return
	end
	local plot = current.plot
	local base = worldPoint(plot, current.x, current.z)
	local pivot = CFrame.new(base) * CFrame.Angles(0, DecorPlacement.worldYaw(plotFacing(plot), current.yaw), 0)
	local art = current.art
	if art then
		art:PivotTo(pivot)
	end
	local box = DecorFootprint.box(current.itemId, current.x, current.z, current.yaw)
	if box then
		local footprint = current.footprint
		footprint.Size = Vector3.new(box.maxX - box.minX, FOOTPRINT_HEIGHT, box.maxZ - box.minZ)
		footprint.CFrame = CFrame.new(base + Vector3.new(0, FOOTPRINT_HEIGHT / 2, 0))
		footprint.Color = if current.valid then VALID_COLOR else INVALID_COLOR
	end
	current.header.Text = UiKit.localized(DecorShop.nameKey(current.itemId))
	current.reason.Text = current.result or reasonText(current)
	local buttons = current.buttons
	buttons.TurnButton.Text = UiKit.localized("decorTurn")
	buttons.PlaceButton.Text = UiKit.localized("decorPlaceNow")
	UiKit.setEnabled(buttons.PlaceButton, current.valid and not current.inFlight, UiKit.Colors.Primary)
	buttons.PlaceButton.Active = current.valid and not current.inFlight -- CM2-DECORPLACE
	UiKit.setStatusError(current.reason, (not current.valid) or current.result ~= nil)
	buttons.CancelButton.Text = UiKit.localized("decorCancel")
end

-- Actions --------------------------------------------------------------------------------------

local function turn(current: Session)
	local step = if current.fixtureId ~= nil then GameConfig.HqMove.YawStep else CONFIG.YawStep
	current.yaw = (current.yaw + step) % 360
	current.result = nil
	evaluate(current)
	render(current)
end

local function place()
	local current = session
	if current == nil or current.inFlight then
		return
	end
	current.input = plotInput(current.plot, ignoredId(current))
	evaluate(current)
	if not current.valid then
		render(current)
		return
	end
	current.inFlight = true
	render(current)
	local moving = current.moving
	local response
	if current.fixtureId ~= nil then
		-- CM2-LAYOUTFREE-b2: the server checks the spot again against the saved state.
		response = current.request(
			"Fixture.Move",
			{ fixtureId = current.fixtureId, x = current.x, z = current.z, yaw = current.yaw }
		)
	elseif moving then
		-- CM2-32/33a: the moved entry keeps its id; the server checks the spot again.
		response = current.request("Decor.Move", {
			placementId = moving.placementId,
			x = current.x,
			z = current.z,
			yaw = current.yaw,
		})
	else
		response = current.request("Decor.Place", {
			itemId = current.itemId,
			x = current.x,
			z = current.z,
			yaw = current.yaw,
		})
	end
	if session ~= current then
		return
	end
	current.inFlight = false
	if type(response) == "table" and response.ok == true then
		if current.fixtureId ~= nil or moving then
			-- CM2-LAYOUTFREE-b2 A1.1: a fixture move shows the same neutral toast as a decor move.
			exit("moved")
			showToast(UiKit.localized("layoutMovedToast"), false)
		else
			exit("placed")
			showToast(UiKit.localized("decorPlacedToast"), false)
		end
		current.refresh()
		return
	end
	local code = if type(response) == "table" then response.errorCode else nil
	local keys = if current.fixtureId ~= nil
		then FIXTURE_ERROR_KEYS
		elseif moving then MOVE_ERROR_KEYS
		else PLACE_ERROR_KEYS
	local key = if type(code) == "string" then keys[code] else nil
	current.result = UiKit.localized(key or "rewardErrorFailed")
	render(current)
end

-- CM2-DECORPLACE: every place request goes through here. A confirm inside the arm window, or a
-- Place! press that did not begin on the button after the mode opened, is counted and ignored.
local function confirm(source: PlacePointer.Source)
	local current = session
	if current == nil or current.inFlight then
		return
	end
	if not PlacePointer.confirmAllowed(source, current.startedAt, os.clock(), current.placePressAt) then
		ignoredConfirms += 1
		trace("confirm ignored " .. source)
		return
	end
	current.placePressAt = nil
	lastConfirm = source
	trace("confirm " .. source)
	place()
end

-- Bar ------------------------------------------------------------------------------------------

local function placeBox(item: GuiObject, x: number, y: number, w: number, h: number)
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(w, h)
end

local function buildBar(current: Session)
	local gui = current.gui
	local frame = Instance.new("Frame")
	frame.Name = "DecorPlaceBar"
	frame:SetAttribute("GamepadFocus", false) -- CM2-GAMEPAD: the bar is reached with the D-pad up shortcut
	frame:SetAttribute("GamepadBar", true)
	frame.BackgroundColor3 = UiKit.Colors.Panel
	frame.BackgroundTransparency = 0.05
	frame.Active = true
	frame.Parent = gui
	UiKit.window(frame)
	local header = UiKit.label(frame, "Header", "", UiTheme.TextSize.Body)
	UiKit.headerBand(header, "decor", "left")
	local reason = UiKit.label(frame, "Reason", "", UiTheme.TextSize.Small)
	reason.TextColor3 = UiKit.Colors.Muted
	current.header = header
	current.reason = reason
	current.bar = frame
	local order = { "TurnButton", "PlaceButton", "CancelButton" }
	local actions: { [string]: (input: any?) -> () } = {
		TurnButton = function()
			turn(current)
		end,
		-- CM2-DECORPLACE: a real activation passes its InputObject (an Instance: typeof says "Instance",
		-- DECORPLACE A3); the Studio press hook passes none.
		PlaceButton = function(input: any?)
			confirm(if typeof(input) == "Instance" and (input :: Instance):IsA("InputObject") then "button" else "hook")
		end,
		CancelButton = function()
			exit("cancel")
		end,
	}
	for _, id in ipairs(order) do
		local color = if id == "PlaceButton" then UiKit.Colors.Primary else UiKit.Colors.Sand
		local button = UiKit.button(frame, id, "", color, UiTheme.TextSize.Small)
		UiKit.onActivated(button, actions[id])
		current.buttons[id] = button
	end
	-- CM2-DECORPLACE: Place! confirms only a press that began on it. Amendment 2: the mouse over the
	-- bar (a rect test in RenderStepped) keeps the ghost.
	table.insert(
		current.connections,
		current.buttons.PlaceButton.InputBegan:Connect(function(input)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
				current.placePressAt = os.clock()
			end
		end)
	)
	UiKit.setIcon(current.buttons.TurnButton, UiTheme.StockingIcons.Rotate, "left")
	UiKit.setIcon(current.buttons.PlaceButton, "place", "left")
	UiKit.setIcon(current.buttons.CancelButton, "close", "left")
	-- The stocking bar's frame, header and reason boxes; one row of three buttons.
	table.insert(
		current.connections,
		UiKit.onLayout(gui, function(m)
			local layout = UiTheme.stockingBarLayout(m)
			local box = layout.frame
			local first = layout.controls.SizeSmall
			local buttonY = first.y
			local height = buttonY + first.h + BAR_PADDING
			placeBox(frame, box.x, box.y + box.h - height, box.w, height)
			placeBox(header, layout.header.x, layout.header.y, layout.header.w, layout.header.h)
			placeBox(reason, layout.reason.x, layout.reason.y, layout.reason.w, layout.reason.h)
			local width =
				math.min(BUTTON_MAX_WIDTH, math.floor((box.w - 2 * BAR_PADDING - (#order - 1) * BAR_GAP) / #order))
			for index, id in ipairs(order) do
				placeBox(current.buttons[id], BAR_PADDING + (index - 1) * (width + BAR_GAP), buttonY, width, first.h)
			end
		end)
	)
end

-- The ghost: the model clone (half transparent, never solid) and the footprint plate.
local function buildGhost(itemId: string, folder: Folder): (Model?, Part)
	local art: Model? = nil
	local template = ArtLibrary.find(ArtLibrary.root(ReplicatedStorage), DecorFootprint.artPath(itemId))
	if template then
		art = PlaceGhost.modelGhost(template, folder, "DecorGhost", GHOST_TRANSPARENCY)
	end
	local footprint = Instance.new("Part")
	footprint.Name = "Footprint"
	footprint.Size = Vector3.new(1, FOOTPRINT_HEIGHT, 1)
	footprint.Anchored = true
	footprint.CanCollide = false
	footprint.CanQuery = false
	footprint.CanTouch = false
	footprint.CastShadow = false
	footprint.Transparency = GHOST_TRANSPARENCY
	footprint.Material = Enum.Material.SmoothPlastic
	footprint.Color = VALID_COLOR
	footprint.Parent = folder
	return art, footprint
end

-- CM2-LAYOUTFREE-b2: the fixture ghost, one footprint plate per member box (FixtureGhost_<box id>),
-- no art; the first plate stands in for the footprint.
local function buildFixtureGhost(folder: Folder, fixtureId: string, spot: HqFrame.Placement): ({ [string]: Part }, Part)
	local plates: { [string]: Part } = {}
	local first: Part? = nil
	for _, box in ipairs(HqFrame.memberBoxes({ [fixtureId] = spot }, fixtureId)) do
		local id = box.id :: string
		local plate = Instance.new("Part")
		plate.Name = "FixtureGhost_" .. id
		plate.Size = Vector3.new(1, FOOTPRINT_HEIGHT, 1)
		plate.Anchored = true
		plate.CanCollide = false
		plate.CanQuery = false
		plate.CanTouch = false
		plate.CastShadow = false
		plate.Transparency = GHOST_TRANSPARENCY
		plate.Material = Enum.Material.SmoothPlastic
		plate.Color = VALID_COLOR
		plate.Parent = folder
		plates[id] = plate
		first = first or plate
	end
	if first == nil then
		-- No member box (never for a fixture id): a hidden stand-in footprint. It is not in `plates`,
		-- so renderFixture never colours it, and it neither collides nor takes rays (no blocking).
		local plate = Instance.new("Part")
		plate.Name = "FixtureGhost"
		plate.Anchored = true
		plate.CanCollide = false
		plate.CanQuery = false
		plate.CanTouch = false
		plate.CastShadow = false
		plate.Transparency = 1
		plate.Parent = folder
		first = plate
	end
	return plates, first :: Part
end

-- Entry ----------------------------------------------------------------------------------------

-- Opens the mode for one crate item (or, CM2-32/33a, one placed entry `moving`) on the player's
-- own plot. request sends one business action; refresh asks for a new summary after a change;
-- onExit runs deferred with the exit reason.
local function begin(
	itemId: string,
	request: Request,
	refresh: () -> (),
	moving: MoveEntry?,
	onExit: ((reason: string) -> ())?,
	pointer: boolean,
	fixture: { id: string, spot: HqFrame.Placement }?
): boolean
	trace("start requested " .. tostring(itemId))
	local fixtureSpot = if fixture then fixture.spot else nil
	if session ~= nil or (fixtureSpot == nil and DecorFootprint.size(itemId) == nil) then
		return false
	end
	if player:GetAttribute("CompanyReady") ~= true then
		return false
	end
	local plot = plotModel(player:GetAttribute("PlotId"))
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if plot == nil or character == nil or humanoid == nil then
		trace("start skipped noPlot/noCharacter")
		return false
	end

	local gui = UiKit.screenGui("DecorPlaceUI", 20)
	local ghostFolder = Instance.new("Folder")
	ghostFolder.Name = "DecorGhostFolder"
	ghostFolder.Parent = workspace.CurrentCamera
	local art: Model? = nil
	local footprint: Part
	local fixtureParts: { [string]: Part } = {}
	if fixture then
		fixtureParts, footprint = buildFixtureGhost(ghostFolder, fixture.id, fixture.spot)
	else
		art, footprint = buildGhost(itemId, ghostFolder)
	end

	local current: Session = {
		plot = plot,
		itemId = itemId,
		x = if fixtureSpot then fixtureSpot.x elseif moving then moving.x else 0,
		z = if fixtureSpot then fixtureSpot.z elseif moving then moving.z else 0,
		yaw = if fixtureSpot then fixtureSpot.yaw elseif moving then moving.yaw else 0,
		input = plotInput(plot, if moving then moving.placementId else nil),
		valid = false,
		code = nil,
		lastPreviewAt = 0,
		inFlight = false,
		result = nil,
		request = request,
		refresh = refresh,
		connections = {},
		gui = gui,
		ghostFolder = ghostFolder,
		art = art,
		footprint = footprint,
		header = nil :: any,
		reason = nil :: any,
		buttons = {},
		moving = moving,
		onExit = onExit,
		pointer = pointer,
		aim = nil,
		dragInput = nil,
		startedAt = os.clock(),
		placePressAt = nil,
		bar = nil,
		holdMouse = nil,
		fixtureId = if fixture then fixture.id else nil,
		fixtureParts = fixtureParts,
	}
	session = current
	UiKit.holdPrompts("DecorPlace", true)
	if moving then
		fadeOriginal(plot, moving.placementId, MOVING_FADE)
	end
	if fixture then
		fadeFixture(plot, fixture.id, MOVING_FADE)
	end
	UiKit.claimModal(MODAL_ID, function()
		exit("claim")
	end)
	buildBar(current)
	if not pointer then
		-- CM2-GAMEPAD: the centre reticle aims.
		local keys = GamepadFocus.ModeKeys.DecorPlace
		unbindPad = GamepadNav.bindMode("DecorPlace", {
			[padKey(keys.Place)] = place,
			[padKey(keys.Turn)] = function()
				turn(current)
			end,
		}, true)
	end

	local function track(connection: RBXScriptConnection)
		table.insert(current.connections, connection)
	end
	track((humanoid :: Humanoid).Died:Connect(function()
		exit("died")
	end))
	track(player.CharacterRemoving:Connect(function()
		exit("character")
	end))
	track(player:GetAttributeChangedSignal("CompanyReady"):Connect(function()
		if player:GetAttribute("CompanyReady") ~= true then
			exit("company")
		end
	end))
	track(player:GetAttributeChangedSignal("ActiveSaveId"):Connect(function()
		exit("save")
	end))
	track(player:GetAttributeChangedSignal("PlotId"):Connect(function()
		exit("plot")
	end))
	-- CM2-DECORPLACE: like trees, a click on the lot aims and confirms, a tap only aims; with
	-- `pointer` a held touch drags the ghost. Mouse hover aims every frame (not over the bar).
	local touchStarts: { [InputObject]: { at: number, position: Vector3 } } = {}
	track(UserInputService.InputBegan:Connect(function(input, processed)
		if processed or session ~= current or UserInputService:GetFocusedTextBox() ~= nil then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Keyboard then
			local key = input.KeyCode
			if key == Enum.KeyCode.R then
				turn(current)
			elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
				confirm("key")
			elseif key == Enum.KeyCode.Q then
				exit("keyQ")
			end
		elseif kind == Enum.UserInputType.MouseButton1 then
			current.holdMouse = nil -- Amendment 1: a ground click always aims at the cursor
			aimAt(current, PlaceGhost.mouseRay())
			evaluate(current)
			render(current)
			confirm("click")
		elseif kind == Enum.UserInputType.Touch then
			touchStarts[input] = { at = os.clock(), position = input.Position }
			if current.pointer and current.dragInput == nil then
				current.dragInput = input
				current.aim = Vector2.new(input.Position.X, input.Position.Y)
			end
		end
	end))
	track(UserInputService.InputChanged:Connect(function(input, processed)
		if processed or session ~= current or UserInputService:GetFocusedTextBox() ~= nil then
			return
		end
		if input == current.dragInput then
			current.aim = Vector2.new(input.Position.X, input.Position.Y)
		end
	end))
	track(UserInputService.InputEnded:Connect(function(input, processed)
		if session ~= current then
			return
		end
		if input == current.dragInput then
			current.dragInput = nil
		end
		if input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local began = touchStarts[input]
		touchStarts[input] = nil
		if processed or began == nil or UserInputService:GetFocusedTextBox() ~= nil then
			return
		end
		if PlacePointer.isTap(os.clock() - began.at, (input.Position - began.position).Magnitude) then
			aimAt(current, PlaceGhost.screenRay(input.Position.X, input.Position.Y))
			evaluate(current)
			render(current)
		end
	end))
	track(RunService.RenderStepped:Connect(function()
		if session ~= current or current.inFlight then
			return
		end
		if current.dragInput and current.aim then
			followPointer(current)
		elseif not current.pointer and GamepadNav.isGamepad() then
			aimAt(current, GamepadNav.aimRay(), false)
		elseif
			UserInputService.PreferredInput ~= Enum.PreferredInput.Touch and not PlaceGhost.mouseOverGui(current.bar)
		then
			-- Amendment 1: a set spot holds until the mouse moves; over the bar the hold is kept.
			local hold = current.holdMouse
			if hold == nil or PlacePointer.mouseMoved(hold, UserInputService:GetMouseLocation()) then
				current.holdMouse = nil
				aimAt(current, PlaceGhost.mouseRay(), false)
			end
		end
		if os.clock() - current.lastPreviewAt >= CONFIG.PreviewSeconds then
			current.lastPreviewAt = os.clock()
			current.input = plotInput(plot, ignoredId(current))
			evaluate(current)
		end
		render(current)
	end))
	if moving == nil and fixtureSpot == nil then
		follow(current)
	end
	current.holdMouse = UserInputService:GetMouseLocation() -- Amendment 1
	evaluate(current)
	render(current)
	trace("start ok")
	return true
end

-- Opens the mode for one crate item on the player's own plot.
function DecorPlaceMode.start(itemId: string, request: Request, refresh: () -> ())
	begin(itemId, request, refresh, nil, nil, false, nil)
end

-- CM2-32/33a: moves one placed entry with the same ghost; Place! sends Decor.Move. onExit runs
-- deferred with the exit reason ("moved", "cancel", "keyQ", "died", ...). The ghost starts on the
-- entry's spot; CM2-LAYOUTCAM: `pointer` lets a held touch drag it; returns false when the mode
-- did not start.
function DecorPlaceMode.startMove(
	entry: MoveEntry,
	request: Request,
	refresh: () -> (),
	onExit: (reason: string) -> (),
	pointer: boolean?
): boolean
	return begin(entry.itemId, request, refresh, entry, onExit, pointer == true, nil)
end

-- CM2-LAYOUTFREE-b2: moves one fixture from `spot` with a ghost of its member boxes; Turn adds YawStep
-- and Place! sends Fixture.Move {fixtureId, x, z, yaw}. onExit runs deferred with the exit reason;
-- returns false when the mode did not start (also for an unknown fixture id or a bad spot).
function DecorPlaceMode.startFixtureMove(
	fixtureId: string,
	spot: HqFrame.Placement,
	request: Request,
	refresh: () -> (),
	onExit: (reason: string) -> (),
	pointer: boolean?
): boolean
	if not HqFrame.isFixtureId(fixtureId) or not HqFrame.isPlacement(spot) then
		return false
	end
	return begin(fixtureId, request, refresh, nil, onExit, pointer == true, {
		id = fixtureId,
		spot = { x = spot.x, z = spot.z, yaw = spot.yaw },
	})
end

-- CM2-LAYOUTCAM, Studio only: puts the ghost on the lot spot (x, z) as a pointer would; false
-- when no session runs or a request is in flight (CM2-DECORPLACE: every session aims).
function DecorPlaceMode.setPointerSpot(x: number, z: number): boolean
	local current = session
	if current == nil or current.inFlight then
		return false
	end
	current.aim = nil
	current.holdMouse = UserInputService:GetMouseLocation() -- Amendment 1
	current.x = snapGrid(x, gridOf(current))
	current.z = snapGrid(z, gridOf(current))
	current.result = nil
	evaluate(current)
	render(current)
	return true
end

-- CM2-LAYOUTCAM, Studio only: the ghost's lot spot, turn and whether it is valid, else false.
function DecorPlaceMode.ghostState(): any
	local current = session
	if current == nil then
		return false
	end
	return { x = current.x, z = current.z, yaw = current.yaw, valid = current.valid }
end

-- CM2-DECORPLACE, Studio only: `state`; `key R|Return|Q` (as the keyboard); `aim <vx> <vy>` (the
-- viewport point's camera ray); `spot <x> <z>` (setPointerSpot); `place` (a hook confirm). Every
-- success returns the mode state (fields false while closed).
local function studioState(): { [string]: any }
	local current = session
	if current == nil then
		return {
			ok = true,
			open = false,
			itemId = false,
			moving = false,
			x = false,
			z = false,
			yaw = false,
			valid = false,
			reason = false,
			placeActive = false,
			placeDisabled = false,
			ghostModel = false,
			held = false,
			overBar = false,
			lastConfirm = lastConfirm,
			ignored = ignoredConfirms,
			promptsOn = UiKit.promptsEnabled(),
		}
	end
	local placeButton = current.buttons.PlaceButton
	return {
		ok = true,
		open = true,
		itemId = current.itemId,
		moving = current.moving ~= nil,
		x = current.x,
		z = current.z,
		yaw = current.yaw,
		valid = current.valid,
		reason = current.reason.Text,
		placeActive = placeButton.Active,
		placeDisabled = placeButton:GetAttribute("KitDisabled") == true,
		ghostModel = current.art ~= nil,
		held = current.holdMouse ~= nil,
		overBar = PlaceGhost.mouseOverGui(current.bar),
		lastConfirm = lastConfirm,
		ignored = ignoredConfirms,
		promptsOn = UiKit.promptsEnabled(),
	}
end

UiKit.setStudioAction("decorplace", function(arg: string)
	if arg == "state" then
		return studioState()
	end
	local keyName = string.match(arg, "^key (%a+)$")
	local ax, ay = string.match(arg, "^aim (%-?[%d%.]+) (%-?[%d%.]+)$")
	local sx, sz = string.match(arg, "^spot (%-?[%d%.]+) (%-?[%d%.]+)$")
	local known = (keyName == "R" or keyName == "Return" or keyName == "Q")
		or (tonumber(ax) ~= nil and tonumber(ay) ~= nil)
		or (tonumber(sx) ~= nil and tonumber(sz) ~= nil)
		or arg == "place"
	if not known then
		return { ok = false, errorCode = "BadArgument" }
	end
	local current = session
	if current == nil then
		return { ok = false, errorCode = "NotOpen" }
	end
	if keyName == "R" then
		turn(current)
	elseif keyName == "Return" then
		confirm("key")
	elseif keyName == "Q" then
		exit("keyQ")
	elseif ax ~= nil then
		local camera = workspace.CurrentCamera
		local ray = if camera then camera:ViewportPointToRay(tonumber(ax) :: number, tonumber(ay) :: number) else nil
		aimAt(current, ray)
		current.holdMouse = UserInputService:GetMouseLocation() -- Amendment 1
		evaluate(current)
		render(current)
	elseif sx ~= nil then
		DecorPlaceMode.setPointerSpot(tonumber(sx) :: number, tonumber(sz) :: number)
	else
		confirm("hook")
	end
	return studioState()
end)

-- Pick up --------------------------------------------------------------------------------------

local bound = false

-- Enables the DecorPickUp prompts on the player's own plot only (cosmetic: the server checks
-- membership again) and sends Decor.PickUp when one is triggered. Call once.
function DecorPlaceMode.bindPickUp(request: Request, refresh: () -> ())
	if bound then
		return
	end
	bound = true
	local prompts: { [ProximityPrompt]: boolean } = setmetatable({}, { __mode = "k" }) :: any

	local function apply(prompt: ProximityPrompt)
		local own = player:GetAttribute("PlotId")
		prompt.Enabled = type(own) == "string" and prompt:GetAttribute("PlotId") == own
	end

	local function visit(instance: Instance)
		if instance:IsA("ProximityPrompt") and instance:GetAttribute("PromptKind") == "DecorPickUp" then
			if not prompts[instance] then
				prompts[instance] = true
				instance:GetAttributeChangedSignal("PlotId"):Connect(function()
					apply(instance)
				end)
			end
			apply(instance)
		end
	end

	for _, descendant in workspace:GetDescendants() do
		visit(descendant)
	end
	workspace.DescendantAdded:Connect(visit)
	player:GetAttributeChangedSignal("PlotId"):Connect(function()
		for prompt in pairs(prompts) do
			if prompt.Parent then
				apply(prompt)
			end
		end
	end)

	local inFlight = false
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, triggeredBy: Player)
		if triggeredBy ~= player or prompt:GetAttribute("PromptKind") ~= "DecorPickUp" or inFlight then
			return
		end
		local placementId = prompt:GetAttribute("PlacementId")
		if type(placementId) ~= "string" or prompt:GetAttribute("PlotId") ~= player:GetAttribute("PlotId") then
			return
		end
		inFlight = true
		local response = request("Decor.PickUp", { placementId = placementId })
		inFlight = false
		if type(response) == "table" and response.ok == true then
			showToast(UiKit.localized("decorBackInCrate"), false)
			refresh()
		else
			local code = if type(response) == "table" then response.errorCode else nil
			local key = if type(code) == "string" then PICK_UP_ERROR_KEYS[code] else nil
			showToast(UiKit.localized(key or "rewardErrorFailed"), true)
		end
	end)
end

return DecorPlaceMode
