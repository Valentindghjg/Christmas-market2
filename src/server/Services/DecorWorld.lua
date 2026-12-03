--!strict
-- Placed decor in a plot (CM2-DECO3, docs/plans/CM2-DECO3.md): rebuilds the plot's `Decor` folder
-- from the save's decorPlacements. Each placement clones `ArtAssets/Decor/<itemId>` (R1); only its
-- `Collider_Body` collides (players walk around it, NPCs pass through: the stand's collision group,
-- R3). Without art (the Studio override only) a red Part `Collider_Body` of the envelope stands in.
-- Every collider carries the `DecorPickUp` prompt; the client enables it only on the own plot and
-- the server checks Decor.PickUp again. `ctx` comes from WorldService.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary"))
local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))
local LotArt = require(Shared:WaitForChild("LotArt"))
local LotArtWorld = require(script.Parent:WaitForChild("LotArtWorld"))

local DecorWorld = {}

local FOLDER = "Decor"
local COLLIDER = "Collider_Body"
local PRIMITIVE_COLOR = Color3.fromRGB(176, 58, 46)
local PROMPT_HOLD = 0.3
local PROMPT_DISTANCE = 10

local function colliderPart(name: string, size: Vector3, cframe: CFrame): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

-- The art clone with only its collider solid, or nil when the model is missing.
local function artModel(entry, size: DecorFootprint.Size, pivot: CFrame, ctx: LotArtWorld.Ctx): (Model?, BasePart?)
	local path = DecorFootprint.artPath(entry.itemId)
	local choice = LotArt.choose(ArtLibrary.root(ReplicatedStorage), ArtLibrary.find, path)
	if choice.mode ~= "Art" then
		ctx.reportMissing(path, choice.code or "MissingArtAsset")
		return nil, nil
	end
	local model = ArtLibrary.prepareClone(choice.template)
	model:PivotTo(pivot)
	local collider: BasePart? = nil
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			if descendant.Name == COLLIDER and collider == nil then
				collider = descendant
				descendant.Transparency = 1
				descendant.CanCollide = true
				descendant.CanQuery = true
			else
				descendant.CanCollide = false
				descendant.CanQuery = false
				descendant.CanTouch = false
			end
		end
	end
	if collider == nil then
		-- Art without a collider still gets an invisible one of the envelope for collision and the prompt.
		local part = colliderPart(
			COLLIDER,
			Vector3.new(size.sizeX, size.height, size.sizeZ),
			pivot * CFrame.new(0, size.height / 2, 0)
		)
		part.Transparency = 1
		part.CanCollide = true
		part.CanQuery = true
		part.Parent = model
		collider = part
	end
	return model, collider
end

local function primitiveModel(size: DecorFootprint.Size, pivot: CFrame): (Model, BasePart)
	local model = Instance.new("Model")
	local part = colliderPart(
		COLLIDER,
		Vector3.new(size.sizeX, size.height, size.sizeZ),
		pivot * CFrame.new(0, size.height / 2, 0)
	)
	part.Color = PRIMITIVE_COLOR
	part.CanCollide = true
	part.CanQuery = true
	part.Parent = model
	model.PrimaryPart = part
	return model, part
end

local function addPrompt(collider: BasePart, entry, plot: Model)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "DecorPickUp"
	prompt.ActionText = "Pick up"
	prompt.ObjectText = ""
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = PROMPT_HOLD
	prompt.MaxActivationDistance = PROMPT_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("PromptKind", "DecorPickUp")
	prompt:SetAttribute("PlacementId", entry.id)
	prompt:SetAttribute("ItemId", entry.itemId)
	prompt:SetAttribute("PlotId", plot.Name)
	prompt.Parent = collider
end

-- Rebuilds the plot's Decor folder from `placements` (a list of DecorPlacement entries).
function DecorWorld.sync(plot: Model, placements: { DecorPlacement.Entry }?, ctx: LotArtWorld.Ctx)
	local existing = plot:FindFirstChild(FOLDER)
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	local facing = ctx.facing(plot)
	for _, entry in ipairs(placements or {}) do
		local size = DecorFootprint.size(entry.itemId)
		if size ~= nil then
			local pivot = CFrame.new(ctx.lotPosition(plot, entry.x, entry.z, ctx.lotTop(plot)))
				* CFrame.Angles(0, DecorPlacement.worldYaw(facing, entry.yaw), 0)
			local model, collider = artModel(entry, size, pivot, ctx)
			local mode = "Art"
			if model == nil then
				model, collider = primitiveModel(size, pivot)
				mode = "Primitive"
			end
			local built = model :: Model
			built.Name = "Decor_" .. entry.id
			built:SetAttribute("LotArtMode", mode)
			built:SetAttribute("PlacementId", entry.id)
			built:SetAttribute("ItemId", entry.itemId)
			built:SetAttribute("LotX", entry.x)
			built:SetAttribute("LotZ", entry.z)
			built:SetAttribute("Yaw", entry.yaw)
			addPrompt(collider :: BasePart, entry, plot)
			ctx.setCollisionGroup(built, ctx.group)
			built.Parent = folder
		end
	end
	folder.Parent = plot
end

return DecorWorld
