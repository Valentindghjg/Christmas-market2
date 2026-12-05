--!strict
-- Clones the CM2-13a HQ art and the CM2-13b lot props into a plot (CM2-13W, docs/archive/plans/CM2-13W.md):
-- HQ, checkout counter, receiving bays, tree bundles and decorative fences, fronts facing the
-- road. Every builder returns nil (or false) when the art is missing, so WorldService can build
-- today's primitive. `ctx` comes from WorldService.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local LotArt = require(Shared:WaitForChild("LotArt"))
local LotFenceWorld = require(script.Parent:WaitForChild("LotFenceWorld"))
local MapWorld = require(script.Parent:WaitForChild("MapWorld"))

local LotArtWorld = {}

export type Ctx = {
	lotPosition: (Model, number, number, number) -> Vector3,
	lotTop: (Model) -> number,
	facing: (Model) -> number,
	setCollisionGroup: (Instance, string) -> (),
	group: string,
	reportMissing: (string, string) -> (),
}

-- A prepared clone of the art at `path`, or nil after reporting the missing path.
local function cloneArt(path: string, ctx: Ctx): Model?
	local choice = LotArt.choose(ArtLibrary.root(ReplicatedStorage), ArtLibrary.find, path)
	if choice.mode ~= "Art" then
		ctx.reportMissing(path, choice.code or "MissingArtAsset")
		return nil
	end
	return ArtLibrary.prepareClone(choice.template)
end

-- The HQ tier's art, centred on its footprint with its front toward the road, shrunk uniformly
-- when it exceeds the footprint.
function LotArtWorld.hq(plot: Model, level: number, ctx: Ctx): Model?
	local path = LotArt.hqPath(level)
	local model = cloneArt(path, ctx)
	if model == nil then
		return nil
	end
	model.Name = "StarterSalesTent"
	local cx, cz = LotArt.hqCentre(level)
	model:PivotTo(
		CFrame.new(ctx.lotPosition(plot, cx, cz, ctx.lotTop(plot)))
			* CFrame.Angles(0, LotArt.roadYaw(ctx.facing(plot)), 0)
	)
	model.Parent = plot
	local footprint = GameConfig.Progression.HQ.tiers[LotArt.hqLevel(level)].footprint
	local sizeX, sizeZ = LotFenceWorld.worldExtents(model)
	local scale = ArtLibrary.fitScale(sizeX, sizeZ, footprint.maxX - footprint.minX, footprint.maxZ - footprint.minZ)
	if scale < 1 then
		model:ScaleTo(model:GetScale() * scale)
	end
	model:SetAttribute("FitScale", scale)
	model:SetAttribute("HqArtMode", "Art")
	model:SetAttribute("HqArtPath", path)
	ctx.setCollisionGroup(model, ctx.group)
	return model
end

-- The checkout counter art at station `station`'s lot position (default 1; CM2-G9d-b), named
-- CheckoutCounter (station 1) or CheckoutCounter_<k>.
function LotArtWorld.counter(plot: Model, ctx: Ctx, station: number?): Model?
	local model = cloneArt(LotArt.PATHS.Counter, ctx)
	if model == nil then
		return nil
	end
	local at = LotArt.counterAt(station)
	model.Name = if station == nil or station == 1 then "CheckoutCounter" else "CheckoutCounter_" .. station
	model:PivotTo(
		CFrame.new(ctx.lotPosition(plot, at.x, at.z, ctx.lotTop(plot)))
			* CFrame.Angles(0, LotArt.roadYaw(ctx.facing(plot)), 0)
	)
	model.Parent = plot
	return model
end

-- The receiving bay art on its base point (the deck's foot on the lot ground).
function LotArtWorld.bay(folder: Instance, plot: Model, index: number, base: Vector3, ctx: Ctx): Model?
	local model = cloneArt(LotArt.PATHS.Bay, ctx)
	if model == nil then
		return nil
	end
	model.Name = "BayArt_" .. index
	model:PivotTo(CFrame.new(base) * CFrame.Angles(0, LotArt.roadYaw(ctx.facing(plot)), 0))
	model.Parent = folder
	return model
end

-- `count` tree bundles on the bay's deck in rows of three; false (nothing built) without the art.
function LotArtWorld.bundles(model: Model, bay: BasePart, count: number, ctx: Ctx): boolean
	local choice = LotArt.choose(ArtLibrary.root(ReplicatedStorage), ArtLibrary.find, LotArt.PATHS.Bundle)
	if choice.mode ~= "Art" then
		ctx.reportMissing(LotArt.PATHS.Bundle, choice.code or "MissingArtAsset")
		return false
	end
	local deckTop = bay.Position.Y + bay.Size.Y / 2
	for k = 0, count - 1 do
		local rise, dz = LotArt.bundleOffset(k)
		local bundle = ArtLibrary.prepareClone(choice.template)
		bundle.Name = "Bundle"
		bundle:PivotTo(CFrame.new(bay.Position.X, deckTop + rise, bay.Position.Z + dz))
		bundle.Parent = model
		for _, descendant in bundle:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.CanCollide = false
				descendant.CanQuery = false
			end
		end
	end
	return true
end

-- A decorative fence at a lot-frame point: one rail and its end post in a Model `DecorFence`.
function LotArtWorld.decorFence(plot: Model, x: number, z: number, ctx: Ctx): Model?
	local root = ArtLibrary.root(ReplicatedStorage)
	local rail = LotArt.choose(root, ArtLibrary.find, LotArt.PATHS.Rail)
	local post = LotArt.choose(root, ArtLibrary.find, LotArt.PATHS.Post)
	if rail.mode ~= "Art" or post.mode ~= "Art" then
		for _, choice in { rail, post } do
			if choice.mode ~= "Art" then
				ctx.reportMissing(choice.path, choice.code or "MissingArtAsset")
			end
		end
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "DecorFence"
	model:SetAttribute("LotArtMode", "Art")
	local facing = ctx.facing(plot)
	local top = ctx.lotTop(plot)
	for _, piece in LotArt.decorPieces(x, z) do
		local choice = if piece.kind == "Rail" then rail else post
		local clone = ArtLibrary.prepareClone(choice.template)
		clone.Name = if piece.kind == "Rail" then "Segment_1" else "EndPost"
		clone:PivotTo(
			CFrame.new(ctx.lotPosition(plot, piece.x, piece.z, top))
				* CFrame.Angles(0, LotArt.runYaw(piece.dirX, piece.dirZ, facing), 0)
		)
		clone.Parent = model
	end
	model.Parent = plot
	return model
end

-- The lot greenery (CM2-VIBE3W): Model `LotGreenery` in the plot with `Greenery_<nn>` per LotArt.GREENERY
-- slot, standing on the ground outside the level-0 fence. A bush without art becomes the Part bush;
-- any other missing model is left out. Grass tufts do not collide; nothing casts a shadow.
function LotArtWorld.greenery(plot: Model, ctx: Ctx): Model
	local model = Instance.new("Model")
	model.Name = "LotGreenery"
	local root = ArtLibrary.root(ReplicatedStorage)
	local facing = ctx.facing(plot)
	local baseY = ctx.lotTop(plot) - LotArt.FENCE_BASE_DROP
	for nn, slot in LotArt.GREENERY do
		local path = LotArt.GREENERY_CODES[slot.code]
		local art = LotArt.GREENERY_ART[path]
		local pivot = CFrame.new(ctx.lotPosition(plot, slot.x, slot.z, baseY))
			* CFrame.Angles(0, LotArt.greeneryYaw(slot, facing), 0)
		local name = string.format("Greenery_%02d", nn)
		local piece: Model? = nil
		local choice = LotArt.choose(root, ArtLibrary.find, path)
		if choice.mode == "Art" then
			local clone = ArtLibrary.prepareClone(choice.template)
			clone.Name = name
			clone:PivotTo(pivot)
			clone.Parent = model
			piece = clone
		else
			ctx.reportMissing(path, choice.code or "MissingArtAsset")
			if art.fallback == "Bush" then
				piece = MapWorld.bushFallback(model, name, pivot, art.w, art.h)
			end
		end
		if piece ~= nil then
			piece:SetAttribute("GreeneryCode", slot.code)
			if string.sub(slot.code, 1, 1) == "T" then
				MapWorld.softenTuft(piece)
			end
			for _, descendant in piece:GetDescendants() do
				if descendant:IsA("BasePart") then
					descendant.CastShadow = false
				end
			end
		end
	end
	ctx.setCollisionGroup(model, ctx.group)
	model.Parent = plot
	return model
end

return LotArtWorld
