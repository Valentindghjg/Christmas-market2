--!strict
-- CM2-DECORPLACE (docs/plans/CM2-DECORPLACE.md): the client half of the place modes, shared by
-- trees (StockingMode), decor (DecorPlaceMode) and later CM2-PLACEGHOST: camera rays, the hit on
-- the own lot and the half-transparent model ghost. Preview only; the server checks every spot.
-- CM2-PLACEGHOST (docs/plans/CM2-PLACEGHOST.md): the pooled tree ghost: strip effects, count
-- parts, record the base colours, tint, pose and show without redundant writes.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary"))
local PlacePointer = require(Shared:WaitForChild("PlacePointer"))

local PlaceGhost = {}

export type Ghost = { model: Model, parts: { BasePart }, base: { Color3 }, tint: string, pivot: CFrame? }

local DEFAULT_TRANSPARENCY = 0.5
local RAY_LENGTH = 500

-- The top of the plot's ground (its PrimaryPart).
function PlaceGhost.groundY(plot: Model): number
	local ground = plot.PrimaryPart :: BasePart
	return ground.Position.Y + ground.Size.Y / 2
end

-- CM2-LAYOUT5 A3: the lot's ground parts: its PrimaryPart and, once built, the expansion pad
-- (ProgressionVisuals.LotExpansionPad, not a direct plot child).
function PlaceGhost.groundParts(plot: Model): { BasePart }
	local parts: { BasePart } = { plot.PrimaryPart :: BasePart }
	local visuals = plot:FindFirstChild("ProgressionVisuals")
	local pad = visuals and visuals:FindFirstChild("LotExpansionPad")
	if pad and pad:IsA("BasePart") then
		table.insert(parts, pad)
	end
	return parts
end

-- The point where the ray hits the lot ground or the expansion pad; when it misses and `plane`
-- is true, where it meets the ground plane (nil when it does not point down).
function PlaceGhost.lotHit(plot: Model, ray: Ray, plane: boolean): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = PlaceGhost.groundParts(plot)
	local result = workspace:Raycast(ray.Origin, ray.Direction.Unit * RAY_LENGTH, params)
	if result then
		return result.Position
	end
	if plane then
		return PlacePointer.planeHit(ray.Origin, ray.Direction.Unit, PlaceGhost.groundY(plot))
	end
	return nil
end

-- The camera ray under the mouse; nil without a camera.
function PlaceGhost.mouseRay(): Ray?
	local camera = workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	local mouse = UserInputService:GetMouseLocation()
	return camera:ViewportPointToRay(mouse.X, mouse.Y)
end

-- Amendment 2: true when the mouse is over `root` or any visible GuiObject inside it (a rect
-- test each frame). GetMouseLocation() is viewport pixels, AbsolutePosition is GUI space, which
-- starts below the GuiService:GetGuiInset() top-left. False for a nil, unparented or hidden root.
function PlaceGhost.mouseOverGui(root: GuiObject?): boolean
	if root == nil or root.Parent == nil or not root.Visible then
		return false
	end
	local inset = GuiService:GetGuiInset()
	local point = UserInputService:GetMouseLocation() - inset
	if PlacePointer.insideRect(point, root.AbsolutePosition, root.AbsoluteSize) then
		return true
	end
	for _, descendant in root:GetDescendants() do
		if
			descendant:IsA("GuiObject")
			and descendant.Visible
			and PlacePointer.insideRect(point, descendant.AbsolutePosition, descendant.AbsoluteSize)
		then
			return true
		end
	end
	return false
end

-- The camera ray through an input position (InputObject.Position); nil without a camera.
function PlaceGhost.screenRay(x: number, y: number): Ray?
	local camera = workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	return camera:ScreenPointToRay(x, y)
end

-- A half-transparent, never solid clone of `template`, named `name` and parented to `parent`.
function PlaceGhost.modelGhost(template: Model, parent: Instance, name: string, transparency: number?): Model
	local value = transparency or DEFAULT_TRANSPARENCY
	local model = ArtLibrary.prepareClone(template)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.CastShadow = false
			if descendant.Transparency < 1 then
				descendant.Transparency = value
			end
		end
	end
	model.Name = name
	model.Parent = parent
	return model
end

-- CM2-PLACEGHOST: the effect classes a ghost clone loses (scripts, sounds, particles, lights,
-- prompts, GUIs).
local EFFECT_CLASSES = {
	"LuaSourceContainer",
	"Sound",
	"ParticleEmitter",
	"Fire",
	"Smoke",
	"Sparkles",
	"Light",
	"Beam",
	"Trail",
	"ProximityPrompt",
	"ClickDetector",
	"LayerCollector",
	"Highlight",
}

local function isEffect(instance: Instance): boolean
	for _, className in EFFECT_CLASSES do
		if instance:IsA(className) then
			return true
		end
	end
	return false
end

-- Destroys every effect descendant of `model` (collected first, then destroyed).
function PlaceGhost.stripEffects(model: Model)
	local doomed: { Instance } = {}
	for _, descendant in model:GetDescendants() do
		if isEffect(descendant) then
			table.insert(doomed, descendant)
		end
	end
	for _, instance in doomed do
		instance:Destroy()
	end
end

-- The number of BasePart descendants of `model`.
function PlaceGhost.partCount(model: Model): number
	local n = 0
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

-- A pool entry for `model`: its visible parts and their base colours, untinted and unposed.
function PlaceGhost.record(model: Model): Ghost
	local parts: { BasePart } = {}
	local base: { Color3 } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.Transparency < 1 then
			table.insert(parts, descendant)
			table.insert(base, descendant.Color)
		end
	end
	return { model = model, parts = parts, base = base, tint = "", pivot = nil }
end

-- Lerps every part's base colour toward `color` by `amount`; skipped when `name` is already set.
function PlaceGhost.tint(ghost: Ghost, name: string, color: Color3, amount: number)
	if ghost.tint == name then
		return
	end
	for index, part in ghost.parts do
		part.Color = ghost.base[index]:Lerp(color, amount)
	end
	ghost.tint = name
end

-- Pivots the ghost to `foot`, turned `yawDegrees` about Y; skipped when the pivot is unchanged.
function PlaceGhost.pose(ghost: Ghost, foot: Vector3, yawDegrees: number)
	local cf = CFrame.new(foot) * CFrame.Angles(0, math.rad(yawDegrees), 0)
	if ghost.pivot == cf then
		return
	end
	ghost.model:PivotTo(cf)
	ghost.pivot = cf
end

-- Parents the ghost to `parent` (nil hides it); skipped when already there.
function PlaceGhost.show(ghost: Ghost, parent: Instance?)
	if ghost.model.Parent ~= parent then
		ghost.model.Parent = parent
	end
end

return PlaceGhost
