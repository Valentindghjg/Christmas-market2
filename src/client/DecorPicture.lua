--!strict
-- The picture of a decor model for a UI cell (CM2-DECO3, docs/plans/CM2-DECO3.md): a ViewportFrame
-- named `Picture` (or the owner's ImageLabel `Picture`, CM2-DECOPICS) with a clone of `ArtAssets/Decor/<id>` (the same framing as DECO1's shop cells).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary"))
local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
local UiSkins = require(script.Parent:WaitForChild("UiSkins") :: ModuleScript)

local DecorPicture = {}

-- Fills `parent` with the picture; false (nothing added) when the model is missing.
function DecorPicture.fill(parent: GuiObject, id: string): boolean
	-- CM2-DECOPICS: the owner's picture first (when uploaded), else the viewport.
	local content = UiSkins.content("art_decor_" .. id)
	if content ~= nil then
		local image = Instance.new("ImageLabel")
		image.Name = "Picture"
		image.BackgroundTransparency = 1
		image.BorderSizePixel = 0
		image.Size = UDim2.fromScale(1, 1)
		image.Image = content
		image.ScaleType = Enum.ScaleType.Fit
		image.Parent = parent
		return true
	end
	local template = ArtLibrary.find(ArtLibrary.root(ReplicatedStorage), DecorFootprint.artPath(id))
	if template == nil then
		return false
	end
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Picture"
	viewport.BackgroundTransparency = 1
	viewport.BorderSizePixel = 0
	viewport.Size = UDim2.fromScale(1, 1)
	local world = Instance.new("WorldModel")
	world.Parent = viewport
	local model = ArtLibrary.prepareClone(template)
	model.Parent = world
	local boxCFrame, size = model:GetBoundingBox()
	local center = boxCFrame.Position
	local maxSize = math.max(size.X, size.Y, size.Z)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(center + Vector3.new(1, 0.7, 1).Unit * (maxSize * 1.6), center)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	viewport.Parent = parent
	return true
end

return DecorPicture
