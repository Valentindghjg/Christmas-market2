--!strict
-- Decor place mode (CM2-DECO3, docs/plans/CM2-DECO3.md): a modal bar that places one crate item on
-- the own lot. A ghost (the model, half transparent, over a green/red footprint) stands
-- GhostDistance in front of the character on the decor Grid; Turn (R), Place! (Enter) and Cancel
-- (Q). The client check is only a preview: the server checks Decor.Place again and decides.
-- bindPickUp enables the `DecorPickUp` prompts of the own plot and sends Decor.PickUp.
-- CM2-32/33a: startMove runs the same ghost for one placed entry and sends Decor.Move.
-- CM2-LAYOUTCAM: with `pointer` the ghost starts on the entry's spot and follows a held click or
-- touch (ScreenPointToRay onto the lot ground) instead of walking with the character.
-- CM2-32/33b: startHqMove runs the ghost for the HQ group (4 footprint plates, no art) and sends
-- Hq.Move; the server checks the spot again and decides.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary"))
local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local HqFrame = require(Shared:WaitForChild("HqFrame")) -- CM2-32/33b
local HqMove = require(Shared:WaitForChild("HqMove")) -- CM2-32/33b
local Stocking = require(Shared:WaitForChild("Stocking"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)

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

-- CM2-32/33b: Hq.Move error codes (and preview refusals) and the sentence shown for each one
-- (else rewardErrorFailed; the preview falls back to decorBlocked).
local HQ_ERROR_KEYS: { [string]: string } = {
	OutsideLot = "stockOutsideLot",
	KeepClear = "stockKeepClear",
	TooClose = "stockTooClose",
	HqUnreachable = "hqUnreachable",
	HqBusy = "hqBusy",
	RateLimited = "shopErrorBusy",
	DuplicateRequest = "shopErrorBusy",
}
DecorPlaceMode.HQ_ERROR_KEYS = HQ_ERROR_KEYS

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
	dragInput: InputObject?, -- CM2-LAYOUTCAM: the button or finger that began off the GUI, while held
	hq: boolean, -- CM2-32/33b: the session moves the HQ group
	hqParts: { [string]: Part }, -- CM2-32/33b: one plate per GroupIds box (HqGhost_<id>)
}

local session: Session? = nil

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
	local ground = plot.PrimaryPart :: BasePart
	return ground.Position.Y + ground.Size.Y / 2
end

local function worldPoint(plot: Model, x: number, z: number): Vector3
	local center = plotCenter(plot)
	return Vector3.new(center.X + x, groundY(plot), center.Z + plotFacing(plot) * z)
end

local function snapGrid(value: number, grid: number?): number
	local step = grid or CONFIG.Grid
	return math.floor(value / step + 0.5) * step
end

-- CM2-32/33b: the grid of the session (the HQ moves on HqMove.Grid).
local function gridOf(current: { hq: boolean }): number
	return if current.hq then GameConfig.HqMove.Grid else CONFIG.Grid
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

-- CM2-32/33b: fades (or restores) the plot's HQ and every checkout counter while the HQ moves.
local function fadeHq(plot: Model, value: number)
	for _, child in plot:GetChildren() do
		if child.Name == "StarterSalesTent" or string.sub(child.Name, 1, 15) == "CheckoutCounter" then
			for _, descendant in child:GetDescendants() do
				if descendant:IsA("BasePart") then
					descendant.LocalTransparencyModifier = value
				end
			end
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
	for _, connection in current.connections do
		connection:Disconnect()
	end
	UiKit.releaseModal(MODAL_ID)
	current.ghostFolder:Destroy()
	current.gui:Destroy()
	local moving = current.moving
	if moving then
		fadeOriginal(current.plot, moving.placementId, 0)
	end
	if current.hq then
		fadeHq(current.plot, 0)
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
		-- CM2-32/33b: the HQ frame the server replicated on the plot.
		hq = HqFrame.fromAttributes(plot:GetAttribute("HqX"), plot:GetAttribute("HqZ"), plot:GetAttribute("HqYaw")),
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
		return UiKit.localized("decorGoodSpot")
	end
	local keys = if current.hq then HQ_ERROR_KEYS else REASON_KEYS
	local key = if current.code then keys[current.code] else nil
	return UiKit.localized(key or "decorBlocked")
end

local function evaluate(current: Session)
	if current.hq then
		current.valid, current.code =
			HqMove.checkInput(current.input, { x = current.x, z = current.z, yaw = current.yaw })
		return
	end
	current.valid, current.code = DecorPlacement.check(current.input, current.itemId, current.x, current.z, current.yaw)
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

-- CM2-LAYOUTCAM: the lot point under the pointer (the camera ray onto the lot ground).
local function followPointer(current: Session)
	local aim = current.aim
	local camera = workspace.CurrentCamera
	if aim == nil or camera == nil then
		return
	end
	local ray = camera:ScreenPointToRay(aim.X, aim.Y)
	if ray.Direction.Y > -1e-3 then
		return
	end
	local plot = current.plot
	local hit = ray.Origin + ray.Direction * ((groundY(plot) - ray.Origin.Y) / ray.Direction.Y)
	local center = plotCenter(plot)
	current.x = snapGrid(hit.X - center.X, gridOf(current))
	current.z = snapGrid((hit.Z - center.Z) * plotFacing(plot), gridOf(current))
end

-- CM2-32/33b: one plate per group box of the HQ frame at the ghost's spot.
local function renderHq(current: Session)
	local plot = current.plot
	local spot: HqFrame.Placement = { x = current.x, z = current.z, yaw = current.yaw }
	for _, box in ipairs(HqFrame.groupBoxes(spot)) do
		local plate = current.hqParts[box.id :: string]
		if plate then
			local base = worldPoint(plot, (box.minX + box.maxX) / 2, (box.minZ + box.maxZ) / 2)
			plate.Size = Vector3.new(box.maxX - box.minX, FOOTPRINT_HEIGHT, box.maxZ - box.minZ)
			plate.CFrame = CFrame.new(base + Vector3.new(0, FOOTPRINT_HEIGHT / 2, 0))
			plate.Color = if current.valid then VALID_COLOR else INVALID_COLOR
		end
	end
	current.header.Text = UiKit.localized("layoutHqTitle")
end

local function render(current: Session)
	if current.hq then
		renderHq(current)
		current.reason.Text = current.result or reasonText(current)
		local hqButtons = current.buttons
		hqButtons.TurnButton.Text = UiKit.localized("decorTurn")
		hqButtons.PlaceButton.Text = UiKit.localized("decorPlaceNow")
		UiKit.setEnabled(hqButtons.PlaceButton, current.valid and not current.inFlight, UiKit.Colors.Primary)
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
	current.header.Text = UiKit.localized("decorName" .. current.itemId)
	current.reason.Text = current.result or reasonText(current)
	local buttons = current.buttons
	buttons.TurnButton.Text = UiKit.localized("decorTurn")
	buttons.PlaceButton.Text = UiKit.localized("decorPlaceNow")
	UiKit.setEnabled(buttons.PlaceButton, current.valid and not current.inFlight, UiKit.Colors.Primary)
	buttons.CancelButton.Text = UiKit.localized("decorCancel")
end

-- Actions --------------------------------------------------------------------------------------

local function turn(current: Session)
	local step = if current.hq then GameConfig.HqMove.YawStep else CONFIG.YawStep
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
	if current.hq then
		-- CM2-32/33b: the server checks the spot again against the saved state.
		response = current.request("Hq.Move", { x = current.x, z = current.z, yaw = current.yaw })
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
		if current.hq then
			exit("moved")
			showToast(UiKit.localized("hqMovedToast"), false)
		elseif moving then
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
	local keys = if current.hq then HQ_ERROR_KEYS elseif moving then MOVE_ERROR_KEYS else PLACE_ERROR_KEYS
	local key = if type(code) == "string" then keys[code] else nil
	current.result = UiKit.localized(key or "rewardErrorFailed")
	render(current)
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
	local order = { "TurnButton", "PlaceButton", "CancelButton" }
	local actions: { [string]: () -> () } = {
		TurnButton = function()
			turn(current)
		end,
		PlaceButton = place,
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
		local model = ArtLibrary.prepareClone(template)
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.Anchored = true
				descendant.CanCollide = false
				descendant.CanQuery = false
				descendant.CanTouch = false
				descendant.CastShadow = false
				if descendant.Transparency < 1 then
					descendant.Transparency = GHOST_TRANSPARENCY
				end
			end
		end
		model.Name = "DecorGhost"
		model.Parent = folder
		art = model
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

-- CM2-32/33b: the HQ ghost, one footprint plate per GroupIds box (HqGhost_<GroupId>), no art.
local function buildHqGhost(folder: Folder): { [string]: Part }
	local plates: { [string]: Part } = {}
	for _, id in ipairs(GameConfig.HqMove.GroupIds) do
		local plate = Instance.new("Part")
		plate.Name = "HqGhost_" .. id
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
	end
	return plates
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
	hqSpot: HqFrame.Placement?
): boolean
	trace("start requested " .. tostring(itemId))
	if session ~= nil or (hqSpot == nil and DecorFootprint.size(itemId) == nil) then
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
	local hqParts: { [string]: Part } = {}
	if hqSpot then
		hqParts = buildHqGhost(ghostFolder)
		footprint = hqParts[GameConfig.HqMove.GroupIds[1]] :: Part
	else
		art, footprint = buildGhost(itemId, ghostFolder)
	end

	local current: Session = {
		plot = plot,
		itemId = itemId,
		x = if hqSpot then hqSpot.x elseif pointer and moving then moving.x else 0,
		z = if hqSpot then hqSpot.z elseif pointer and moving then moving.z else 0,
		yaw = if hqSpot then hqSpot.yaw elseif moving then moving.yaw else 0,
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
		hq = hqSpot ~= nil,
		hqParts = hqParts,
	}
	session = current
	if moving then
		fadeOriginal(plot, moving.placementId, MOVING_FADE)
	end
	if hqSpot then
		fadeHq(plot, MOVING_FADE)
	end
	UiKit.claimModal(MODAL_ID, function()
		exit("claim")
	end)
	buildBar(current)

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
	track(UserInputService.InputBegan:Connect(function(input, processed)
		if processed or session ~= current or UserInputService:GetFocusedTextBox() ~= nil then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard then
			local key = input.KeyCode
			if key == Enum.KeyCode.R then
				turn(current)
			elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
				place()
			elseif key == Enum.KeyCode.Q then
				exit("keyQ")
			end
		end
	end))
	if pointer then
		-- A press that begins off the GUI aims the ghost until it is released; no hover follow.
		track(UserInputService.InputBegan:Connect(function(input, processed)
			if processed or session ~= current or UserInputService:GetFocusedTextBox() ~= nil then
				return
			end
			local kind = input.UserInputType
			if
				(kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch)
				and current.dragInput == nil
			then
				current.dragInput = input
				current.aim = Vector2.new(input.Position.X, input.Position.Y)
			end
		end))
		track(UserInputService.InputChanged:Connect(function(input, processed)
			local drag = current.dragInput
			if processed or session ~= current or drag == nil or UserInputService:GetFocusedTextBox() ~= nil then
				return
			end
			if
				input == drag
				or (
					drag.UserInputType == Enum.UserInputType.MouseButton1
					and input.UserInputType == Enum.UserInputType.MouseMovement
				)
			then
				current.aim = Vector2.new(input.Position.X, input.Position.Y)
			end
		end))
		track(UserInputService.InputEnded:Connect(function(input)
			if session == current and input == current.dragInput then
				current.dragInput = nil
			end
		end))
	end
	track(RunService.RenderStepped:Connect(function()
		if session ~= current or current.inFlight then
			return
		end
		local x, z = current.x, current.z
		if current.pointer then
			followPointer(current)
		else
			follow(current)
		end
		if x ~= current.x or z ~= current.z then
			current.result = nil
		end
		if os.clock() - current.lastPreviewAt >= CONFIG.PreviewSeconds then
			current.lastPreviewAt = os.clock()
			current.input = plotInput(plot, ignoredId(current))
			evaluate(current)
		end
		render(current)
	end))
	if not pointer then
		follow(current)
	end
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
-- deferred with the exit reason ("moved", "cancel", "keyQ", "died", ...). CM2-LAYOUTCAM: `pointer`
-- starts the ghost on the entry's spot and follows a held click or touch; returns false when the
-- mode did not start.
function DecorPlaceMode.startMove(
	entry: MoveEntry,
	request: Request,
	refresh: () -> (),
	onExit: (reason: string) -> (),
	pointer: boolean?
): boolean
	return begin(entry.itemId, request, refresh, entry, onExit, pointer == true, nil)
end

-- CM2-32/33b: moves the HQ group from `spot` with a ghost of its four boxes; Turn adds YawStep and
-- Place! sends Hq.Move {x, z, yaw}. onExit runs deferred with the exit reason; returns false when
-- the mode did not start.
function DecorPlaceMode.startHqMove(
	spot: HqFrame.Placement,
	request: Request,
	refresh: () -> (),
	onExit: (reason: string) -> (),
	pointer: boolean?
): boolean
	if not HqFrame.isPlacement(spot) then
		return false
	end
	return begin("HQ", request, refresh, nil, onExit, pointer == true, {
		x = spot.x,
		z = spot.z,
		yaw = spot.yaw,
	})
end

-- CM2-LAYOUTCAM, Studio only: puts a pointer-mode ghost on the lot spot (x, z) as a held pointer
-- would; false when no pointer session runs or a request is in flight.
function DecorPlaceMode.setPointerSpot(x: number, z: number): boolean
	local current = session
	if current == nil or not current.pointer or current.inFlight then
		return false
	end
	current.aim = nil
	current.x = snapGrid(x, gridOf(current))
	current.z = snapGrid(z, gridOf(current))
	current.result = nil
	evaluate(current)
	render(current)
	return true
end

-- CM2-LAYOUTCAM, Studio only: the ghost's lot spot and whether it is valid, else false.
function DecorPlaceMode.ghostState(): any
	local current = session
	if current == nil then
		return false
	end
	return { x = current.x, z = current.z, valid = current.valid }
end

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
