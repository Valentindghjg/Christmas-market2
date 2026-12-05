--!strict
-- CM2-GAMEPAD: gamepad focus and mode bindings. Every window gets an entry control and B closes one layer;
-- D-pad shortcuts reach the rail, the action tiles and the stocking bar; the modes bind pad keys with a centre
-- reticle. Client only: no remote, no saved state. Pure rules live in shared/GamepadFocus.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GamepadFocus = require(Shared:WaitForChild("GamepadFocus"))
local ModalCoordinator = require(Shared:WaitForChild("ModalCoordinator"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)

local GamepadNav = {}

local HINT_GAP_PX = 4
local BACK_ACTION = "CM2PadBack"
-- Amendment 2: a D-pad press that moved the selection within this time was a move, not an edge.
local EDGE_SETTLE_S = 0.1

type WindowInfo = { frame: Frame, shownAt: number }
type Mode = { actions: { [Enum.KeyCode]: () -> () }, reticle: boolean }

local started = false
local forced: boolean? = nil
local windows: { WindowInfo } = {}
local owner: GuiObject? = nil
local ownerKind: string? = nil
local opener: GuiObject? = nil
local refocusPending = false
local modes: { [string]: Mode } = {}
local reticleCount = 0
local reticle: Frame? = nil
local railHint: ImageLabel? = nil
local tilesHint: ImageLabel? = nil
local selectionChangedAt = 0
local modeListeners: { () -> () } = {}

local function playerGui(): Instance?
	local player = Players.LocalPlayer
	return if player then player:FindFirstChild("PlayerGui") else nil
end

function GamepadNav.isGamepad(): boolean
	return GamepadFocus.isGamepad(UserInputService.PreferredInput.Name, forced)
end

-- The selection when it lives in the PlayerGui (nothing else is ours to clear).
local function playerSelection(): GuiObject?
	local selected = GuiService.SelectedObject
	local root = playerGui()
	if selected ~= nil and root ~= nil and selected:IsDescendantOf(root) then
		return selected
	end
	return nil
end

-- Visible with every GuiObject ancestor and an enabled ScreenGui.
local function shown(object: GuiObject): boolean
	local node: Instance? = object
	while node ~= nil do
		if node:IsA("GuiObject") then
			if not node.Visible then
				return false
			end
		elseif node:IsA("LayerCollector") then
			return node.Enabled
		end
		node = node.Parent
	end
	return false
end

local function isOptOut(frame: Frame): boolean
	return frame:GetAttribute("GamepadFocus") == false
end

local function displayOrder(frame: Frame): number
	local gui = frame:FindFirstAncestorWhichIsA("ScreenGui")
	return if gui then gui.DisplayOrder else 0
end

local function inGroup(object: GuiObject, frame: GuiObject?): boolean
	return frame ~= nil and (object == frame or object:IsDescendantOf(frame))
end

-- Amendment 2: the selection sits in the window owner while that owner is a light panel.
local function selectionInLight(): boolean
	local held = UiKit.heldModal()
	local selected = playerSelection()
	return held ~= nil
		and ModalCoordinator.Light[held] == true
		and ownerKind == "window"
		and selected ~= nil
		and inGroup(selected, owner)
end

local function inAnyWindow(object: GuiObject): boolean
	for _, info in ipairs(windows) do
		if inGroup(object, info.frame) then
			return true
		end
	end
	return false
end

local function inBar(object: GuiObject): boolean
	for _, info in ipairs(windows) do
		if isOptOut(info.frame) and inGroup(object, info.frame) then
			return true
		end
	end
	return false
end

-- The visible opt-out frame that carries GamepadBar (the stocking bar, the break and decor bars).
local function barFrame(): Frame?
	for _, info in ipairs(windows) do
		if info.frame:GetAttribute("GamepadBar") == true and shown(info.frame) then
			return info.frame
		end
	end
	return nil
end

local function setGroup(frame: GuiObject)
	frame.SelectionGroup = true
	frame.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	frame.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	frame.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	frame.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
end

-- Select the entry control of a frame: the top-left visible selectable button.
local function focusFrame(frame: GuiObject): boolean
	setGroup(frame)
	local buttons: { GuiButton } = {}
	local candidates: { GamepadFocus.Candidate } = {}
	for _, descendant in ipairs(frame:GetDescendants()) do
		if
			descendant:IsA("GuiButton")
			and descendant.Selectable
			and descendant.Interactable
			and descendant.AbsoluteSize.X > 0
			and descendant.AbsoluteSize.Y > 0
			and shown(descendant)
		then
			table.insert(buttons, descendant)
			table.insert(candidates, {
				x = descendant.AbsolutePosition.X,
				y = descendant.AbsolutePosition.Y,
				close = descendant:GetAttribute("CornerClose") == true,
			})
		end
	end
	local index = GamepadFocus.pickEntry(candidates)
	if index == nil then
		return false
	end
	GuiService.SelectedObject = buttons[index]
	return true
end

local function clearSelection()
	if playerSelection() ~= nil then
		GuiService.SelectedObject = nil
	end
end

-- Focus ------------------------------------------------------------------------------------

local function computeOwner(): (GuiObject?, string?)
	local live: { WindowInfo } = {}
	local entries: { { displayOrder: number, shownAt: number } } = {}
	local tray = UiKit.hudFrames().tray
	for _, info in ipairs(windows) do
		local frame = info.frame
		if frame ~= tray and not isOptOut(frame) and shown(frame) then
			table.insert(live, info)
			table.insert(entries, { displayOrder = displayOrder(frame), shownAt = info.shownAt })
		end
	end
	local top = GamepadFocus.topWindow(entries)
	if top ~= nil then
		return live[top].frame, "window"
	end
	if UiKit.isComputerOpen() and tray ~= nil and shown(tray) then
		return tray, "tray"
	end
	return nil, nil
end

local function leaveOwner(old: GuiObject?)
	local back = opener
	opener = nil
	if back ~= nil and back.Parent ~= nil and shown(back) then
		GuiService.SelectedObject = back
		return
	end
	local selected = playerSelection()
	if selected ~= nil and (not shown(selected) or inGroup(selected, old)) then
		GuiService.SelectedObject = nil
	end
end

local function refocus()
	if not GamepadNav.isGamepad() then
		clearSelection()
		owner = nil
		ownerKind = nil
		opener = nil
		return
	end
	local newOwner, kind = computeOwner()
	if newOwner ~= owner then
		local old = owner
		owner = newOwner
		ownerKind = kind
		if newOwner ~= nil then
			local selected = playerSelection()
			if opener == nil and selected ~= nil and not inAnyWindow(selected) then
				opener = selected
			end
			focusFrame(newOwner)
		else
			leaveOwner(old)
		end
	elseif owner ~= nil then
		local selected = playerSelection()
		if selected == nil or not shown(selected) or not inGroup(selected, owner) then
			focusFrame(owner)
		end
	end
end

local function scheduleRefocus()
	if refocusPending then
		return
	end
	refocusPending = true
	task.defer(function()
		refocusPending = false
		refocus()
	end)
end

local function registerWindow(frame: Frame)
	local info: WindowInfo = { frame = frame, shownAt = if frame.Visible then os.clock() else 0 }
	table.insert(windows, info)
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then
			info.shownAt = os.clock()
		end
		scheduleRefocus()
	end)
	frame.Destroying:Connect(function()
		local index = table.find(windows, info)
		if index then
			table.remove(windows, index)
		end
		scheduleRefocus()
	end)
	if frame.Visible then
		scheduleRefocus()
	end
end

-- Back ---------------------------------------------------------------------------------------

-- Runs the back step; returns what it did.
local function runBack(): string
	local selected = playerSelection()
	local action = GamepadFocus.backAction({
		selected = selected ~= nil,
		selectedInBar = selected ~= nil and inBar(selected),
		held = UiKit.heldModal(),
	})
	if action == "clearSelection" then
		clearSelection()
	elseif action == "closeModals" then
		UiKit.closeModals()
	end
	return action
end

-- Shortcuts ---------------------------------------------------------------------------------------

local function shortcutState(): GamepadFocus.ShortcutState
	local hud = UiKit.hudFrames()
	local held = UiKit.heldModal()
	return {
		held = held,
		-- Amendment 2026-12-05: the action tiles stay reachable under a light panel.
		heldLight = held ~= nil and ModalCoordinator.Light[held] == true,
		selectedInLight = selectionInLight(),
		selected = playerSelection() ~= nil,
		textBox = UserInputService:GetFocusedTextBox() ~= nil,
		barShown = barFrame() ~= nil,
		railShown = hud.rail ~= nil and shown(hud.rail),
		tilesShown = hud.tiles ~= nil and shown(hud.tiles),
		cashPlusShown = hud.cashPlus ~= nil and shown(hud.cashPlus), -- CM2-SHOPAPPEAL-b
		modeBound = next(modes) ~= nil,
	}
end

local function runShortcut(keyName: string): boolean
	if not GamepadNav.isGamepad() or not GamepadFocus.shortcutAllowed(keyName, shortcutState()) then
		return false
	end
	if keyName == GamepadFocus.Shortcuts.Cash then
		-- CM2-SHOPAPPEAL-b: the HUD "+" opens the shop on the Cash tab.
		UiKit.requestShop("Cash")
		return true
	end
	local hud = UiKit.hudFrames()
	local frame: GuiObject? = nil
	if keyName == GamepadFocus.Shortcuts.Bar then
		frame = barFrame()
	elseif keyName == GamepadFocus.Shortcuts.Rail then
		frame = hud.rail
	elseif keyName == GamepadFocus.Shortcuts.Tiles then
		frame = hud.tiles
	end
	return frame ~= nil and focusFrame(frame)
end

-- Mode bindings ------------------------------------------------------------------------------

-- Binds pad keys for a mode (stocking, break area, decor placing). While a control is selected the keys pass
-- through to the UI. Returns the unbind function. `reticle` shows the centre aim point while bound.
function GamepadNav.bindMode(name: string, actions: { [Enum.KeyCode]: () -> () }, withReticle: boolean): () -> ()
	local keys: { Enum.KeyCode } = {}
	for key in pairs(actions) do
		assert(not GamepadFocus.Forbidden[key.Name], "gamepad mode key is reserved: " .. key.Name)
		table.insert(keys, key)
	end
	local actionName = "CM2Pad" .. name
	local mode: Mode = { actions = actions, reticle = withReticle }
	modes[name] = mode
	if withReticle then
		reticleCount += 1
	end
	ContextActionService:BindActionAtPriority(
		actionName,
		function(_, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult?
			if playerSelection() ~= nil then
				return Enum.ContextActionResult.Pass
			end
			if state == Enum.UserInputState.Begin then
				local run = actions[input.KeyCode]
				if run then
					run()
				end
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		Enum.ContextActionPriority.High.Value,
		table.unpack(keys)
	)
	local bound = true
	return function()
		if not bound then
			return
		end
		bound = false
		ContextActionService:UnbindAction(actionName)
		if modes[name] == mode then
			modes[name] = nil
		end
		if withReticle then
			reticleCount = math.max(0, reticleCount - 1)
		end
	end
end

function GamepadNav.keyText(key: Enum.KeyCode): string
	local text = UserInputService:GetStringForKeyCode(key)
	if text ~= "" then
		return text
	end
	return (string.gsub(key.Name, "^Button", ""))
end

-- A ray from the screen centre, where the reticle sits.
function GamepadNav.aimRay(): Ray
	local camera = workspace.CurrentCamera :: Camera
	local size = camera.ViewportSize
	return camera:ViewportPointToRay(size.X / 2, size.Y / 2)
end

-- Reticle and hints ------------------------------------------------------------------------

local function buildGui()
	local gui = UiKit.screenGui("GamepadUI", 5)
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ClipToDeviceSafeArea = false
	gui.ResetOnSpawn = false

	local dot = Instance.new("Frame")
	dot.Name = "Reticle"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(GamepadFocus.RETICLE_PX, GamepadFocus.RETICLE_PX)
	dot.BackgroundColor3 = Color3.new(1, 1, 1)
	dot.BorderSizePixel = 0
	dot.Active = false
	dot.Interactable = false
	dot.Visible = false
	dot.Parent = gui
	UiKit.corner(dot, GamepadFocus.RETICLE_PX)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(30, 30, 30)
	stroke.Parent = dot
	reticle = dot

	local function newHint(name: string, key: Enum.KeyCode): ImageLabel
		local hint = Instance.new("ImageLabel")
		hint.Name = name
		hint.AnchorPoint = Vector2.new(0, 1)
		hint.Size = UDim2.fromOffset(GamepadFocus.HINT_PX, GamepadFocus.HINT_PX)
		hint.BackgroundTransparency = 1
		hint.BorderSizePixel = 0
		hint.Active = false
		hint.Interactable = false
		hint.Image = UserInputService:GetImageForKeyCode(key)
		hint.Visible = false
		hint.Parent = gui
		return hint
	end
	railHint = newHint("RailHint", Enum.KeyCode.DPadLeft)
	tilesHint = newHint("TilesHint", Enum.KeyCode.DPadDown)
end

local function placeHint(hint: ImageLabel?, topLeft: Vector2?, visible: boolean)
	if hint == nil then
		return
	end
	if visible and topLeft ~= nil then
		local inset = GuiService:GetGuiInset()
		local position = topLeft + inset
		hint.Position = UDim2.fromOffset(position.X, position.Y - HINT_GAP_PX)
		hint.Visible = true
	else
		hint.Visible = false
	end
end

local function updateGui()
	local gamepad = GamepadNav.isGamepad()
	if reticle then
		reticle.Visible = gamepad and reticleCount > 0
	end
	local hud = UiKit.hudFrames()
	local held = UiKit.heldModal()
	local idle = gamepad and held == nil and playerSelection() == nil
	local railTopLeft = if hud.rail ~= nil and shown(hud.rail) then hud.rail.AbsolutePosition else nil
	placeHint(railHint, railTopLeft, idle)
	-- Amendment 2: anchored on the visible tiles; a selection inside a light panel keeps the hint.
	local tilesTopLeft: Vector2? = nil
	if hud.tiles ~= nil and shown(hud.tiles) then
		tilesTopLeft = UiKit.actionTilesRect()
	end
	placeHint(
		tilesHint,
		tilesTopLeft,
		gamepad and ModalCoordinator.tilesShown(held) and (playerSelection() == nil or selectionInLight())
	)
end

-- Mode signal ---------------------------------------------------------------------------------

-- Amendment 2: listeners run when the gamepad mode may have changed (Studio force, PreferredInput).
function GamepadNav.onModeChanged(listener: () -> ())
	table.insert(modeListeners, listener)
end

local function fireModeChanged()
	for _, listener in ipairs(modeListeners) do
		task.spawn(listener)
	end
end

-- Studio hook -------------------------------------------------------------------------------

local function areaName(): string?
	local selected = playerSelection()
	if selected == nil then
		return nil
	end
	local hud = UiKit.hudFrames()
	if inBar(selected) then
		return "bar"
	elseif inGroup(selected, owner) then
		return ownerKind
	elseif inGroup(selected, hud.rail) then
		return "rail"
	elseif inGroup(selected, hud.tiles) then
		return "tiles"
	end
	return nil
end

local function stateReply(ran: boolean?, ok: boolean?): { [string]: any }
	local selected = playerSelection()
	return {
		ok = ok ~= false,
		gamepad = GamepadNav.isGamepad(),
		held = UiKit.heldModal(),
		owner = if owner then owner.Name else nil,
		selected = if selected then selected:GetFullName() else nil,
		area = areaName(),
		reticle = reticle ~= nil and reticle.Visible,
		ran = ran,
	}
end

local function studioRun(arg: string): { [string]: any }
	local command, rest = string.match(arg, "^(%S+)%s*(.*)$")
	local performed = true
	local ran: boolean? = nil
	if command == "force" then
		forced = rest == "on"
		refocus()
		fireModeChanged()
		updateGui()
	elseif command == "back" then
		runBack()
		refocus()
	elseif command == "rail" then
		performed = runShortcut(GamepadFocus.Shortcuts.Rail)
	elseif command == "tiles" then
		performed = runShortcut(GamepadFocus.Shortcuts.Tiles)
	elseif command == "bar" then
		performed = runShortcut(GamepadFocus.Shortcuts.Bar)
	elseif command == "cash" then
		performed = runShortcut(GamepadFocus.Shortcuts.Cash) -- CM2-SHOPAPPEAL-b
	elseif command == "press" then
		ran = false
		if GamepadNav.isGamepad() and playerSelection() == nil then
			local found, key = pcall(function()
				return (Enum.KeyCode :: any)[rest]
			end)
			if found and key ~= nil then
				for _, mode in pairs(modes) do
					local run = mode.actions[key]
					if run then
						run()
						ran = true
						break
					end
				end
			end
		end
	elseif command ~= "state" then
		performed = false
	end
	updateGui()
	return stateReply(ran, performed)
end

-- Start ----------------------------------------------------------------------------------

function GamepadNav.start()
	if started then
		return
	end
	started = true
	buildGui()
	UiKit.onWindow(registerWindow)
	UiKit.onModalsChanged(scheduleRefocus)
	UiKit.onComputerToggled(scheduleRefocus)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		scheduleRefocus()
		fireModeChanged()
	end)
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		selectionChangedAt = os.clock()
	end)

	ContextActionService:BindActionAtPriority(
		BACK_ACTION,
		function(_, state: Enum.UserInputState): Enum.ContextActionResult?
			if state ~= Enum.UserInputState.Begin then
				return Enum.ContextActionResult.Pass
			end
			if runBack() == "pass" then
				return Enum.ContextActionResult.Pass
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		Enum.ContextActionPriority.High.Value,
		Enum.KeyCode.ButtonB
	)

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		local key = input.KeyCode.Name
		if processed then
			-- Amendment 2: GUI navigation processes the D-pad; at a light panel's bottom edge the selection does
			-- not move, so D-pad down then jumps to the tiles.
			if key == GamepadFocus.Shortcuts.Tiles and GamepadNav.isGamepad() and selectionInLight() then
				RunService.Heartbeat:Once(function()
					if os.clock() - selectionChangedAt >= EDGE_SETTLE_S then
						runShortcut(key)
					end
				end)
			end
			return
		end
		if
			key == GamepadFocus.Shortcuts.Bar
			or key == GamepadFocus.Shortcuts.Rail
			or key == GamepadFocus.Shortcuts.Tiles
			or key == GamepadFocus.Shortcuts.Cash -- CM2-SHOPAPPEAL-b
		then
			runShortcut(key)
		end
	end)

	RunService.RenderStepped:Connect(updateGui)
	UiKit.setStudioAction("gamepad", studioRun)
	scheduleRefocus()
end

return GamepadNav
