--!strict
-- CM2-LAYOUTCAM (docs/plans/CM2-LAYOUTCAM.md): owns the camera and the player controls while layout
-- mode shows the own lot from above. The state machine and the maths are LayoutView's; this module
-- runs the actions: save, tween, lock/unlock controls and restore. Every exit path ends in `restore`
-- and `unlockControls` (exit tweens back, `exit(false)` is instant).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LayoutView = require(Shared:WaitForChild("LayoutView"))
local Stocking = require(Shared:WaitForChild("Stocking"))

local LayoutCamera = {}

local player = Players.LocalPlayer :: Player

type Saved = { cframe: CFrame, cameraType: Enum.CameraType, subject: Instance? }

local state: LayoutView.State = "Idle"
local saved: Saved? = nil
-- Studio probe (CM2-LAYOUTFIX P2): the camera type the last restore set; nil since the last save.
local restoredType: string? = nil
local plot: Model? = nil
local bottomPx = 0
local locked = false
local token = 0
local tween: Tween? = nil

-- The PlayerModule's controls object, else nil (same lookup as PlotPicker).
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

local function currentView(camera: Camera): LayoutView.View
	return {
		width = camera.ViewportSize.X,
		height = camera.ViewportSize.Y,
		fov = camera.FieldOfView,
		insetBottom = bottomPx,
	}
end

local function plotLevel(model: Model): number
	local level = model:GetAttribute("LotExpansionLevel")
	return if type(level) == "number" then level else 0
end

-- The overhead camera CFrame over the plot: straight down, screen up = lot back.
local function goal(camera: Camera): CFrame?
	local model = plot
	local primary = if model then model.PrimaryPart else nil
	if model == nil or primary == nil then
		return nil
	end
	local frame = LayoutView.frame(plotLevel(model), currentView(camera))
	local center = primary.Position
	local groundY = center.Y + primary.Size.Y / 2
	local facing = Stocking.facing(center.Z)
	local target = Vector3.new(center.X + frame.centerX, groundY, center.Z + facing * frame.centerZ)
	return CFrame.lookAt(target + Vector3.new(0, frame.height, 0), target, Vector3.new(0, 0, -facing))
end

local apply: (event: LayoutView.Event) -> ()

local function startTween(camera: Camera, target: CFrame)
	token += 1
	local own = token
	camera.CameraType = Enum.CameraType.Scriptable
	local created = TweenService:Create(
		camera,
		TweenInfo.new(LayoutView.CONFIG.TweenSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = target }
	)
	tween = created
	created.Completed:Connect(function(playback: Enum.PlaybackState)
		if playback == Enum.PlaybackState.Completed and own == token then
			tween = nil
			apply("tweenDone")
		end
	end)
	created:Play()
end

local ACTIONS: { [string]: (camera: Camera?) -> () } = {
	save = function(camera)
		if camera then
			saved = { cframe = camera.CFrame, cameraType = camera.CameraType, subject = camera.CameraSubject }
			restoredType = nil
		end
	end,
	lockControls = function()
		locked = true
		setControlsEnabled(false)
	end,
	unlockControls = function()
		locked = false
		setControlsEnabled(true)
	end,
	tweenIn = function(camera)
		local target = if camera then goal(camera) else nil
		if camera and target then
			startTween(camera, target)
		end
	end,
	tweenOut = function(camera)
		local keep = saved
		if camera and keep then
			startTween(camera, keep.cframe)
		end
	end,
	cancelTween = function()
		token += 1
		if tween then
			tween:Cancel()
			tween = nil
		end
	end,
	restore = function(camera)
		local keep = saved
		saved = nil
		if camera == nil or keep == nil then
			return
		end
		camera.CFrame = keep.cframe
		camera.CameraType = keep.cameraType
		restoredType = keep.cameraType.Name
		local subject = keep.subject
		if subject == nil or not subject:IsDescendantOf(workspace) then
			local character = player.Character
			subject = character and character:FindFirstChildOfClass("Humanoid")
		end
		if subject then
			camera.CameraSubject = subject :: any
		end
	end,
}

apply = function(event: LayoutView.Event)
	local nextState, actions = LayoutView.step(state, event)
	state = nextState
	local camera = workspace.CurrentCamera
	for _, name in ipairs(actions) do
		ACTIONS[name](camera)
	end
	if event == "tweenDone" and state == "Overhead" and camera then
		-- The bar may have changed size during the swing: land on the current goal.
		local target = goal(camera)
		if target then
			camera.CFrame = target
		end
	end
end

-- Swings the camera over `model` (the own plot) and locks the controls.
function LayoutCamera.enter(model: Model)
	plot = model
	apply("enter")
end

-- Swings back (animate) or restores at once (false).
function LayoutCamera.exit(animate: boolean)
	apply(if animate then "exit" else "exitNow")
end

-- Pixels at the bottom of the screen the bar covers; the overhead view keeps the lot above it.
function LayoutCamera.setBottomInset(px: number)
	bottomPx = if px == px and px > 0 then px else 0
	if state == "Overhead" then
		local camera = workspace.CurrentCamera
		local target = if camera then goal(camera) else nil
		if camera and target then
			camera.CFrame = target
		end
	end
end

-- True while the camera is over the lot or swinging there.
function LayoutCamera.isActive(): boolean
	return state == "Entering" or state == "Overhead"
end

function LayoutCamera.state(): string
	return state
end

function LayoutCamera.controlsLocked(): boolean
	return locked
end

-- Studio probe (CM2-LAYOUTFIX P2): the camera type name the last restore set, or nil.
function LayoutCamera.restoredType(): string?
	return restoredType
end

-- True when all four lot corners are on screen (Studio check).
function LayoutCamera.cornersInView(): boolean
	local camera = workspace.CurrentCamera
	local model = plot
	local primary = if model then model.PrimaryPart else nil
	if camera == nil or model == nil or primary == nil or state == "Idle" then
		return false
	end
	local bounds = LayoutView.bounds(plotLevel(model))
	local center = primary.Position
	local groundY = center.Y + primary.Size.Y / 2
	local facing = Stocking.facing(center.Z)
	local size = camera.ViewportSize
	for _, x in ipairs({ bounds.minX, bounds.maxX }) do
		for _, z in ipairs({ bounds.minZ, bounds.maxZ }) do
			local point, onScreen =
				camera:WorldToViewportPoint(Vector3.new(center.X + x, groundY, center.Z + facing * z))
			if not onScreen or point.X < 0 or point.X > size.X or point.Y < 0 or point.Y > size.Y then
				return false
			end
		end
	end
	return true
end

return LayoutCamera
