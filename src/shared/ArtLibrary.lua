--!strict
-- Lookup and cloning of art models under ReplicatedStorage.ArtAssets (CM2-AP).
-- An art path is 1-4 segments of PascalCase names, for example "Buildings/SalesTent".
local ArtLibrary = {}

local MAX_SEGMENTS = 4

function ArtLibrary.isValidPath(path: string): boolean
	if type(path) ~= "string" or path == "" then
		return false
	end
	local count = 0
	for segment in string.gmatch(path .. "/", "([^/]*)/") do
		count += 1
		if count > MAX_SEGMENTS or string.match(segment, "^%u%w*$") == nil then
			return false
		end
	end
	return count >= 1
end

-- True when the folder holds at least one Model or MeshPart at any depth (CM2-ART2).
-- Folders alone do not count, so a leftover tree of empty subfolders is ignored.
function ArtLibrary.hasAssets(folder: Instance): boolean
	return folder:FindFirstChildWhichIsA("Model", true) ~= nil or folder:FindFirstChildWhichIsA("MeshPart", true) ~= nil
end

-- Returns the art root under a container: the first child named ArtAssets that holds assets
-- (hasAssets), else the first child named ArtAssets, else nil. A Studio place can hold a
-- leftover ArtAssets with only empty subfolders next to the synced folder (CM2-10W, CM2-ART2).
function ArtLibrary.root(container: Instance?): Instance?
	if container == nil then
		return nil
	end
	local firstNamed: Instance? = nil
	for _, child in (container :: Instance):GetChildren() do
		if child.Name == "ArtAssets" then
			if ArtLibrary.hasAssets(child) then
				return child
			end
			if firstNamed == nil then
				firstNamed = child
			end
		end
	end
	return firstNamed
end

-- Returns the template Model, or nil and one of InvalidArtPath, MissingArtAsset,
-- InvalidArtAsset. Blender art (ArtSource "blender") needs a PrimaryPart.
function ArtLibrary.find(root: Instance?, artPath: string): (Model?, string?)
	if not ArtLibrary.isValidPath(artPath) then
		return nil, "InvalidArtPath"
	end
	local current: Instance? = root
	if current == nil then
		return nil, "MissingArtAsset"
	end
	for segment in string.gmatch(artPath .. "/", "([^/]*)/") do
		current = (current :: Instance):FindFirstChild(segment)
		if current == nil then
			return nil, "MissingArtAsset"
		end
	end
	local leaf = current :: Instance
	if not leaf:IsA("Model") then
		return nil, "InvalidArtAsset"
	end
	local model = leaf :: Model
	if model:GetAttribute("ArtSource") == "blender" and model.PrimaryPart == nil then
		-- Rojo live-sync drops the PrimaryPart Ref of newly synced models; fall back to ArtRoot.
		local artRoot = model:FindFirstChild("ArtRoot")
		if artRoot ~= nil and artRoot:IsA("BasePart") then
			model.PrimaryPart = artRoot
		else
			return nil, "InvalidArtAsset"
		end
	end
	return model, nil
end

-- Clones a template for placement. Blender art keeps its authored collision; legacy
-- models collide everywhere, as before.
function ArtLibrary.prepareClone(template: Model): Model
	local model = template:Clone()
	local keepCollision = template:GetAttribute("ArtSource") == "blender"
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			if not keepCollision then
				descendant.CanCollide = true
			end
		end
	end
	model:SetAttribute("ArtAssetId", template.Name)
	return model
end

-- Returns the Y rotation in radians that turns a part with this RightVector to the
-- nearest half turn (CM2-N1 fix round 2). A half turn keeps the part's local X along
-- lot X, the axis KeepClear `Stand` was drawn for. CFrame.Angles(0, θ, 0).RightVector
-- is (cos θ, 0, -sin θ).
function ArtLibrary.levelYaw(rightX: number, rightZ: number): number
	if math.sqrt(rightX * rightX + rightZ * rightZ) < 1e-3 then
		return 0
	end
	local yaw = math.atan2(-rightZ, rightX)
	return math.floor(yaw / math.pi + 0.5) * math.pi - yaw
end

-- Uniform scale (<= 1) that fits a sizeX x sizeZ footprint into maxX x maxZ (CM2-G9a A2); 1 when
-- the art already fits or any argument is non-finite or <= 0.
function ArtLibrary.fitScale(sizeX: number, sizeZ: number, maxX: number, maxZ: number): number
	for _, value in { sizeX, sizeZ, maxX, maxZ } do
		if type(value) ~= "number" or value ~= value or value == math.huge or value <= 0 then
			return 1
		end
	end
	return math.min(1, maxX / sizeX, maxZ / sizeZ)
end

return ArtLibrary
