--!strict
-- Layout mode (CM2-32/33a, docs/plans/CM2-32-33a.md): the Layout tile opens a modal bar on the
-- own lot. Tap (or click) a placed decoration or the Cocoa Machine to select it; Move starts the
-- DecorPlaceMode ghost for it (Decor.Move), Turn sends Decor.Move with yaw + YawStep, Put away sends
-- Decor.PickUp; Done leaves (CM2-LAYOUTFIX: no L or Q key). Only the plot's Decor folder can be
-- picked: display trees, the netting machine and the HQ stay fixed. The client check is only a preview; the server
-- checks every move again. Gamepad selection is out of scope (R6).
-- CM2-LAYOUTCAM (docs/plans/CM2-LAYOUTCAM.md): while the mode is open the camera hangs over the own
-- lot (LayoutCamera); a tap or click on a decoration selects it and starts its pointer move ghost
-- at once; leaving swings the camera back (instantly for the INSTANT exit reasons).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local LayoutView = require(Shared:WaitForChild("LayoutView"))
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

-- The placed model with `placementId` in the plot's Decor folder, else nil.
local function findModel(plot: Model, placementId: string): Model?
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

local function render(current: Mode)
	local model = if current.selected then findModel(current.plot, current.selected) else nil
	local itemId = if model then model:GetAttribute("ItemId") else nil
	current.header.Text = if type(itemId) == "string"
		then UiKit.localized("decorName" .. itemId)
		else UiKit.localized("layoutTitle")
	local folder = current.plot:FindFirstChild("Decor")
	local empty = folder == nil or #folder:GetChildren() == 0
	-- CM2-LAYOUT5 R5: the hint names the action and Done; the input kind is read now, not cached.
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	current.reason.Text = current.result or UiKit.localized(LayoutView.hintKey(model ~= nil, empty, touch))
	UiKit.setStatusError(current.reason, current.result ~= nil)
	local buttons = current.buttons
	buttons.MoveButton.Text = UiKit.localized("layoutMove")
	buttons.TurnButton.Text = UiKit.localized("decorTurn")
	buttons.PutAwayButton.Text = UiKit.localized("layoutPutAway")
	buttons.DoneButton.Text = UiKit.localized("layoutDone")
	local enabled = model ~= nil and not current.inFlight
	UiKit.setEnabled(buttons.MoveButton, enabled, UiKit.Colors.Primary)
	UiKit.setEnabled(buttons.TurnButton, enabled, UiKit.Colors.Sand)
	UiKit.setEnabled(buttons.PutAwayButton, enabled, UiKit.Colors.Sand)
	buttons.MoveButton.Active = enabled
	buttons.TurnButton.Active = enabled
	buttons.PutAwayButton.Active = enabled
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

-- Picks the Decor model under a screen ray; a miss clears the selection.
local function pick(current: Mode, ray: Ray)
	local folder = current.plot:FindFirstChild("Decor")
	if folder == nil then
		setSelection(current, nil)
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	local result = workspace:Raycast(ray.Origin, ray.Direction.Unit * PICK_DISTANCE, params)
	local node: Instance? = if result then result.Instance else nil
	while node ~= nil and node.Parent ~= folder do
		node = node.Parent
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

local function turn(current: Mode)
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
	if id == nil or current.inFlight then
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

move = function(current: Mode)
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
	track(plot.ChildAdded:Connect(function(child)
		if mode ~= current or child.Name ~= "Decor" then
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
		tile.Visible = shown
	end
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
	-- a tile click, `select <id>` selects a placement; every success returns the layout state.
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
			lastPress = lastPress or false,
			guiAt = lastGuiAt,
			tileClicks = tileClicks,
			doneClicks = doneClicks,
			restoredType = LayoutCamera.restoredType() or false,
			-- CM2-LAYOUT5 probes.
			tilesShown = UiKit.actionTilesShown(),
			outsideCloses = UiKit.outsideCloseCount(),
			doneWidth = if current then current.buttons.DoneButton.AbsoluteSize.X else false,
			moveWidth = if current then current.buttons.MoveButton.AbsoluteSize.X else false,
			reasonFits = if current then current.reason.TextFits else false,
			reasonError = if current then errorBadgeShown(current.reason) else false,
		}
	end)
end

return LayoutMode
