--!strict
-- The picture of a decor model for a UI cell (CM2-DECO3, docs/plans/CM2-DECO3.md): a ViewportFrame
-- named `Picture` with a clone of `ArtAssets/Decor/<id>` (the same framing as DECO1's shop cells).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary"))
local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))

local DecorPicture = {}

-- Fills `parent` with the picture; false (nothing added) when the model is missing.
function DecorPicture.fill(parent: GuiObject, id: string): boolean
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
