--!strict
-- Layout mode (CM2-32/33a, docs/plans/CM2-32-33a.md): the Layout tile [L] opens a modal bar on the
-- own lot. Tap (or click) a placed decoration or the Cocoa Machine to select it; Move starts the
-- DecorPlaceMode ghost for it (Decor.Move), Turn sends Decor.Move with yaw + YawStep, Put away sends
-- Decor.PickUp; Done (or L, Q) leaves. Only the plot's Decor folder can be picked: display trees,
-- the netting machine and the HQ stay fixed. The client check is only a preview; the server
-- checks every move again. Gamepad selection is out of scope (R6).
-- CM2-LAYOUTCAM (docs/plans/CM2-LAYOUTCAM.md): while the mode is open the camera hangs over the own
-- lot (LayoutCamera); a tap or click on a decoration selects it and starts its pointer move ghost
-- at once; leaving swings the camera back (instantly for the INSTANT exit reasons).
-- CM2-32/33b (H10): the HQ and every checkout counter are pickable too (selection id "hq"): Move
-- starts the HQ ghost (Hq.Move), Turn sends Hq.Move with yaw + 90; the HQ has no Put away.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local HqFrame = require(Shared:WaitForChild("HqFrame")) -- CM2-32/33b
local HqMove = require(Shared:WaitForChild("HqMove")) -- CM2-32/33b
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local DecorPlaceMode = require(script.Parent:WaitForChild("DecorPlaceMode") :: ModuleScript)
local LayoutCamera = require(script.Parent:WaitForChild("LayoutCamera") :: ModuleScript)

local LayoutMode = {}

local player = Players.LocalPlayer :: Player

local MODAL_ID = "Layout"
local TAP_SECONDS = 0.3
local TAP_PIXELS = 12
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

-- CM2-32/33b: Hq.Move error codes (and turn refusals) and the sentence for each one; a copy of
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
}

local mode: Mode? = nil
local bound = false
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
-- the plot's HQ model (StarterSalesTent).
local function findModel(plot: Model, placementId: string): Model?
	if placementId == HQ_ID then
		local hq = plot:FindFirstChild("StarterSalesTent")
		return if hq and hq:IsA("Model") then hq else nil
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

-- CM2-32/33b: the HQ frame the server replicated on the plot.
local function hqSpot(plot: Model): HqFrame.Placement
	return HqFrame.fromAttributes(plot:GetAttribute("HqX"), plot:GetAttribute("HqZ"), plot:GetAttribute("HqYaw"))
end

local function render(current: Mode)
	local model = if current.selected then findModel(current.plot, current.selected) else nil
	local isHq = model ~= nil and current.selected == HQ_ID
	local itemId = if model and not isHq then model:GetAttribute("ItemId") else nil
	current.header.Text = if isHq
		then UiKit.localized("layoutHqTitle")
		elseif type(itemId) == "string" then UiKit.localized("decorName" .. itemId)
		else UiKit.localized("layoutTitle")
	-- CM2-32/33b: the HQ is always there to pick, so layoutEmpty is no longer shown.
	current.reason.Text = current.result or UiKit.localized("layoutPick")
	local buttons = current.buttons
	buttons.MoveButton.Text = UiKit.localized("layoutMove")
	buttons.TurnButton.Text = UiKit.localized("decorTurn")
	buttons.PutAwayButton.Text = UiKit.localized("layoutPutAway")
	buttons.DoneButton.Text = UiKit.localized("layoutDone")
	local enabled = model ~= nil and not current.inFlight
	UiKit.setEnabled(buttons.MoveButton, enabled, UiKit.Colors.Primary)
	UiKit.setEnabled(buttons.TurnButton, enabled, UiKit.Colors.Sand)
	UiKit.setEnabled(buttons.PutAwayButton, enabled and not isHq, UiKit.Colors.Sand)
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
	render(current)
end

local move: (current: Mode) -> ()

-- Selects the placement and, when it exists, starts its move ghost (CM2-LAYOUTCAM C1).
local function choose(current: Mode, placementId: string?)
	setSelection(current, placementId)
	if current.selected then
		move(current)
	end
end

-- Picks the Decor model under a screen ray; a miss clears the selection. CM2-32/33b: a hit in the
-- HQ or a checkout counter selects "hq".
local function pick(current: Mode, ray: Ray)
	local plot = current.plot
	local folder = plot:FindFirstChild("Decor")
	local targets: { Instance } = {}
	if folder then
		table.insert(targets, folder)
	end
	for _, child in plot:GetChildren() do
		if child.Name == "StarterSalesTent" or string.sub(child.Name, 1, 15) == "CheckoutCounter" then
			table.insert(targets, child)
		end
	end
	if #targets == 0 then
		setSelection(current, nil)
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = targets
	local result = workspace:Raycast(ray.Origin, ray.Direction.Unit * PICK_DISTANCE, params)
	local node: Instance? = if result then result.Instance else nil
	while node ~= nil and node.Parent ~= folder and node.Parent ~= plot do
		node = node.Parent
	end
	if node ~= nil and node.Parent == plot then
		choose(current, HQ_ID)
		return
	end
	local id = if node and node:IsA("Model") then node:GetAttribute("PlacementId") else nil
	choose(current, if type(id) == "string" then id else nil)
end

-- Close ----------------------------------------------------------------------------------------

local function close(reason: string)
	local current = mode
	if current == nil then
		return
	end
	mode = nil
	for _, connection in current.connections do
		connection:Disconnect()
	end
	if current.highlight then
		(current.highlight :: Highlight):Destroy()
	end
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

-- CM2-32/33b: turns the HQ group by 90 degrees on its spot (Hq.Move).
local function turnHq(current: Mode)
	local spot = hqSpot(current.plot)
	local turned = { x = spot.x, z = spot.z, yaw = (spot.yaw + GameConfig.HqMove.YawStep) % 360 }
	local fits, code = HqMove.checkInput(DecorPlaceMode.plotInput(current.plot), turned)
	if not fits then
		current.result = UiKit.localized(HQ_ERROR_KEYS[code or ""] or "decorBlocked")
		render(current)
		return
	end
	current.inFlight = true
	current.result = nil
	render(current)
	local response = request("Hq.Move", turned)
	if mode ~= current then
		return
	end
	current.inFlight = false
	if not (type(response) == "table" and response.ok == true) then
		current.result = UiKit.localized(errorKey(response, HQ_ERROR_KEYS))
	end
	render(current)
end

local function turn(current: Mode)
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
	if id == nil or id == HQ_ID or current.inFlight then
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

move = function(current: Mode)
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
	frame.BackgroundColor3 = UiKit.Colors.Panel
	frame.BackgroundTransparency = 0.05
	frame.Active = true
	frame.Parent = gui
	UiKit.window(frame)
	local header = UiKit.label(frame, "Header", "", UiTheme.TextSize.Body)
	UiKit.headerBand(header, "layout", "left")
	local reason = UiKit.label(frame, "Reason", "", UiTheme.TextSize.Small)
	reason.TextColor3 = UiKit.Colors.Muted
	current.header = header
	current.reason = reason
	local order = { "MoveButton", "TurnButton", "PutAwayButton", "DoneButton" }
	local actions: { [string]: () -> () } = {
		MoveButton = function()
			move(current)
		end,
		TurnButton = function()
			turn(current)
		end,
		PutAwayButton = function()
			putAway(current)
		end,
		DoneButton = function()
			close("done")
		end,
	}
	for _, id in ipairs(order) do
		local color = if id == "MoveButton" then UiKit.Colors.Primary else UiKit.Colors.Sand
		local button = UiKit.button(frame, id, "", color, UiTheme.TextSize.Small)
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
			local width =
				math.min(BUTTON_MAX_WIDTH, math.floor((box.w - 2 * BAR_PADDING - (#order - 1) * BAR_GAP) / #order))
			for index, id in ipairs(order) do
				placeBox(current.buttons[id], BAR_PADDING + (index - 1) * (width + BAR_GAP), buttonY, width, first.h)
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
	}
	mode = current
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
	-- CM2-32/33b: so is the HQ model on every move.
	track(plot.ChildAdded:Connect(function(child)
		if mode ~= current or (child.Name ~= "Decor" and child.Name ~= "StarterSalesTent") then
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
			local mouse = UserInputService:GetMouseLocation()
			pick(current, workspace.CurrentCamera:ViewportPointToRay(mouse.X, mouse.Y))
		elseif input.UserInputType == Enum.UserInputType.Keyboard then
			if input.KeyCode == Enum.KeyCode.R then
				turn(current)
			elseif input.KeyCode == Enum.KeyCode.Q then
				close("keyQ")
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
		if os.clock() - began.at >= TAP_SECONDS or moved >= TAP_PIXELS then
			return
		end
		pick(current, workspace.CurrentCamera:ScreenPointToRay(input.Position.X, input.Position.Y))
	end))
	render(current)
	if selectId ~= nil then
		setSelection(current, selectId)
	end
end

-- Bind -----------------------------------------------------------------------------------------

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

-- Adds the Layout tile and the global L key. request sends one business action; refresh asks for
-- a new summary after a change. Call once.
function LayoutMode.bind(requestFn: Request, refreshFn: () -> ())
	if bound then
		return
	end
	bound = true
	request = requestFn
	refresh = refreshFn
	tile = UiKit.addActionTile("LayoutTile", "layoutTile", 10, "layout", Enum.KeyCode.L)

	local function update()
		local shown = player:GetAttribute("CompanyReady") == true and type(player:GetAttribute("PlotId")) == "string"
		tile.Visible = shown
	end
	player:GetAttributeChangedSignal("CompanyReady"):Connect(update)
	player:GetAttributeChangedSignal("PlotId"):Connect(update)
	update()
	UiKit.onActivated(tile, toggle)

	-- L toggles layout mode; never while typing, inside a game-processed input or over another modal.
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed or input.KeyCode ~= Enum.KeyCode.L or UserInputService:GetFocusedTextBox() ~= nil then
			return
		end
		local held = UiKit.heldModal()
		if held ~= nil and held ~= MODAL_ID and not LayoutCamera.isActive() then
			return
		end
		toggle()
	end)

	-- Studio only (CM2-32/33a Amendment 1): `settle` closes other windows, `toggle` stands in for
	-- key L, `select <id>` selects a placement; every success returns the layout state.
	UiKit.setStudioAction("layout", function(arg: string)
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
			-- CM2-LAYOUTCAM: the tap path (select and start the move ghost).
			local current = mode
			if current == nil then
				return { ok = false, errorCode = "NotOpen" }
			end
			choose(current, string.sub(arg, 6))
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
		}
	end)
end

return LayoutMode
