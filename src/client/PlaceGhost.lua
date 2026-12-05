--!strict
-- CM2-DECORPLACE (docs/plans/CM2-DECORPLACE.md): the client half of the place modes, shared by
-- trees (StockingMode), decor (DecorPlaceMode) and later CM2-PLACEGHOST: camera rays, the hit on
-- the own lot and the half-transparent model ghost. Preview only; the server checks every spot.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary"))
local PlacePointer = require(Shared:WaitForChild("PlacePointer"))

local PlaceGhost = {}

local DEFAULT_TRANSPARENCY = 0.5
local RAY_LENGTH = 500

-- The top of the plot's ground (its PrimaryPart).
function PlaceGhost.groundY(plot: Model): number
	local ground = plot.PrimaryPart :: BasePart
	return ground.Position.Y + ground.Size.Y / 2
end

-- The point where the ray hits the lot ground or the expansion pad; when it misses and `plane`
-- is true, where it meets the ground plane (nil when it does not point down).
function PlaceGhost.lotHit(plot: Model, ray: Ray, plane: boolean): Vector3?
	local include: { Instance } = { plot.PrimaryPart :: BasePart }
	local visuals = plot:FindFirstChild("ProgressionVisuals")
	local pad = visuals and visuals:FindFirstChild("LotExpansionPad")
	if pad then
		table.insert(include, pad)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = include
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

return PlaceGhost
