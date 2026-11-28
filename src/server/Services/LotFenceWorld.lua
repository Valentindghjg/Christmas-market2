--!strict
-- The lot fence of a plot (CM2-G9a, docs/archive/plans/CM2-G9a.md): ProgressionVisuals.LotFence, built
-- from Progression.fenceBoxes so it moves back with every lot expansion level. FenceRail8 and
-- FencePost art (CM2-13W) or, without it, Parts; the helpers (part, lotPosition, lotTop, facing,
-- paletteColor, setCollisionGroup, group, reportMissing) come from WorldService.
-- Also holds WorldService's lot-frame helpers for fitting the HQ art (Amendment 1), which keep
-- WorldService under its 1500-line cap.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ArtLibrary = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ArtLibrary"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local LotArt = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LotArt"))
local Progression = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Progression"))
local MapWorld = require(script.Parent:WaitForChild("MapWorld"))

local LotFenceWorld = {}

local RAIL_HEIGHTS = { 1.4, 2.4 }
local POST_SIZE = Vector3.new(0.5, 3, 0.5)
local POST_Y = 2.05
local POST_SPACING = 8

-- One string-light bulb (CM2-VIBE3W): a small ball in its daytime material, tagged NightGlow so the client
-- switches it to Neon at night. Shared with LotGateWorld.
function LotFenceWorld.bulb(parent: Instance, name: string, cframe: CFrame, colorKey: string): Part
	local config = GameConfig.StringLights
	local bulb = Instance.new("Part")
	bulb.Name = name
	bulb.Shape = Enum.PartType.Ball
	bulb.Size = Vector3.one * config.BulbDiameter
	bulb.CFrame = cframe
	bulb.Color = MapWorld.paletteColor(colorKey)
	bulb.Material = Enum.Material[config.DayMaterial]
	bulb.Anchored = true
	bulb.CanCollide = false
	bulb.CanQuery = false
	bulb.CanTouch = false
	bulb.CastShadow = false
	bulb.Parent = parent
	CollectionService:AddTag(bulb, GameConfig.DayCycle.NightGlowTag)
	return bulb
end

-- The Part fallback: per box a Model named by its id with Rail_1/Rail_2 over the whole box and
-- posts Post_k at both ends and evenly every <= 8 studs.
local function buildPrimitive(plot: Model, fence: Model, growth: number, helpers)
	local smooth = Enum.Material.SmoothPlastic
	local railColor, postColor = helpers.paletteColor("WoodWarm"), helpers.paletteColor("WoodWarmShade")
	for _, box in Progression.fenceBoxes(growth) do
		local side = Instance.new("Model")
		side.Name = box.id
		side.Parent = fence
		local sx, sz = box.maxX - box.minX, box.maxZ - box.minZ
		local cx, cz = (box.minX + box.maxX) / 2, (box.minZ + box.maxZ) / 2
		local railSize = Vector3.new(sx, 0.3, sz)
		for index, y in RAIL_HEIGHTS do
			helpers.part(side, "Rail_" .. index, railSize, helpers.lotPosition(plot, cx, cz, y), railColor, smooth)
		end
		local alongX = sx >= sz
		local gaps = math.max(1, math.ceil(math.max(sx, sz) / POST_SPACING))
		for k = 0, gaps do
			local x = if alongX then box.minX + k * sx / gaps else cx
			local z = if alongX then cz else box.minZ + k * sz / gaps
			helpers.part(
				side,
				"Post_" .. (k + 1),
				POST_SIZE,
				helpers.lotPosition(plot, x, z, POST_Y),
				postColor,
				smooth
			)
		end
	end
	for _, descendant in fence:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = true
			descendant.CastShadow = false
		end
	end
end

-- The art branch (CM2-13W): per box a Model named by its id with Segment_<k> (FenceRail8) and
-- EndPost (FencePost) clones from LotArt.fenceSegments, standing on the ground, run along the fence.
local function buildArt(plot: Model, fence: Model, growth: number, helpers, rail: LotArt.Choice, post: LotArt.Choice)
	local pieces = LotArt.fenceSegments(growth)
	local facing = helpers.facing(plot)
	local baseY = helpers.lotTop(plot) - LotArt.FENCE_BASE_DROP
	for _, box in Progression.fenceBoxes(growth) do
		local side = Instance.new("Model")
		side.Name = box.id
		side.Parent = fence
		local segment = 0
		for _, piece in pieces do
			if piece.box == box.id then
				local choice = if piece.kind == "Rail" then rail else post
				local clone = ArtLibrary.prepareClone(choice.template)
				if piece.kind == "Rail" then
					segment += 1
					clone.Name = "Segment_" .. segment
				else
					clone.Name = "EndPost"
				end
				clone:PivotTo(
					CFrame.new(helpers.lotPosition(plot, piece.x, piece.z, baseY))
						* CFrame.Angles(0, LotArt.runYaw(piece.dirX, piece.dirZ, facing), 0)
				)
				clone.Parent = side
			end
		end
	end
	for _, descendant in fence:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CastShadow = false
		end
	end
	-- CM2-VIBE3W: the string lights along the top rails; the lit bulbs of the front runs carry a PointLight.
	local lights = Instance.new("Model")
	lights.Name = "StringLights"
	local bulbY = baseY + GameConfig.StringLights.RailBulbY
	local bulbs = LotArt.railBulbs(growth)
	for index, entry in bulbs do
		local bulb = LotFenceWorld.bulb(
			lights,
			"Bulb_" .. index,
			CFrame.new(helpers.lotPosition(plot, entry.x, entry.z, bulbY)),
			entry.color
		)
		if entry.lit then
			MapWorld.nightLight(bulb, GameConfig.DayCycle.StringLight)
		end
	end
	lights:SetAttribute("BulbCount", #bulbs)
	lights.Parent = fence
end

-- Rebuilds `visuals.LotFence` for expansion level `growth`: the FenceRail8 / FencePost art when
-- ArtAssets has both, else the Part fallback.
function LotFenceWorld.build(plot: Model, visuals: Instance, growth: number, helpers)
	local existing = visuals:FindFirstChild("LotFence")
	if existing then
		existing:Destroy()
	end
	local fence = Instance.new("Model")
	fence.Name = "LotFence"
	fence:SetAttribute("LotExpansionLevel", growth)
	local root = ArtLibrary.root(ReplicatedStorage)
	local rail = LotArt.choose(root, ArtLibrary.find, LotArt.PATHS.Rail)
	local post = LotArt.choose(root, ArtLibrary.find, LotArt.PATHS.Post)
	if rail.mode == "Art" and post.mode == "Art" then
		buildArt(plot, fence, growth, helpers, rail, post)
		fence:SetAttribute("LotArtMode", "Art")
	else
		for _, choice in { rail, post } do
			if choice.mode ~= "Art" then
				helpers.reportMissing(choice.path, choice.code or "MissingArtAsset")
			end
		end
		buildPrimitive(plot, fence, growth, helpers)
		fence:SetAttribute("LotArtMode", "Primitive")
	end
	helpers.setCollisionGroup(fence, helpers.group)
	fence.Parent = visuals
end

-- A KeepClear box of the lot frame by id (GameConfig.Placement.KeepClear); errors if missing.
function LotFenceWorld.keepClearBox(id: string)
	for _, box in GameConfig.Placement.KeepClear do
		if box.id == id then
			return box
		end
	end
	error("KeepClear has no " .. id .. " box")
end

-- World X and Z size of the AABB over every BasePart's 8 corners. The lot axes are the world
-- axes (WorldService lotPosition), so this is also the lot-frame size.
function LotFenceWorld.worldExtents(model: Model): (number, number)
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local offset = Vector3.new(sx, sy, sz) * descendant.Size / 2
						local corner = descendant.CFrame:PointToWorldSpace(offset)
						minX, maxX = math.min(minX, corner.X), math.max(maxX, corner.X)
						minZ, maxZ = math.min(minZ, corner.Z), math.max(maxZ, corner.Z)
					end
				end
			end
		end
	end
	return maxX - minX, maxZ - minZ
end

return LotFenceWorld
