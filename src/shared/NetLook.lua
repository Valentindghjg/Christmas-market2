--!strict
-- The netted tree look, shared by the server (NettingWorld, CM2-NET1/NET4) and the client (NettingFx,
-- CM2-NETANIM). `squeeze` and `applyNetLook` moved here unchanged from NettingWorld; `addNet` adds the
-- net to an already squeezed tree.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ArtLibrary = require(script.Parent.ArtLibrary)
local LotArt = require(script.Parent.LotArt)
local MarketGoods = require(script.Parent.MarketGoods) -- CM2-SEASON2-a

local NetLook = {}

local NET_COLOR = Color3.fromRGB(236, 236, 228)
local NET_TRANSPARENCY = 0.45

local reportedNet = false

local function isNetPart(instance: Instance, model: Model): boolean
	local current: Instance? = instance
	while current ~= nil and current ~= model do
		if current.Name == "NetOverlay" or current.Name == "TreeNet" then
			return true
		end
		current = current.Parent
	end
	return false
end

-- The squeezed size: part axes lying in the pivot's X/Z plane shrink, the axis along the pivot's Y keeps.
local function squeezedSize(size: Vector3, rotation: CFrame): Vector3
	local factor = LotArt.NET_SQUEEZE
	local function axis(vector: Vector3): number
		return if math.abs(vector.Y) > 0.7 then 1 else factor
	end
	return Vector3.new(
		size.X * axis(rotation.RightVector),
		size.Y * axis(rotation.UpVector),
		size.Z * axis(rotation.LookVector)
	)
end

-- The part the net follows: the PrimaryPart, else the first tree part.
local function referencePart(model: Model): BasePart?
	if model.PrimaryPart then
		return model.PrimaryPart
	end
	return model:FindFirstChildWhichIsA("BasePart", true)
end

-- Makes the net parts non-interactive, massless, anchored like the PrimaryPart and welded to it when loose.
local function settleNet(root: Instance, primary: BasePart?)
	local parts: { BasePart } = {}
	if root:IsA("BasePart") then
		table.insert(parts, root)
	end
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(parts, descendant)
		end
	end
	local anchored = if primary then primary.Anchored else true
	for _, value in parts do
		value.CanCollide = false
		value.CanQuery = false
		value.CanTouch = false
		value.Massless = true
		value.Anchored = anchored
		if primary and not anchored then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = primary
			weld.Part1 = value
			weld.Parent = value
		end
	end
end

-- CM2-SEASON2-a: a good is wrapped instead of netted; shows its WrapOverlay parts.
local function showWrap(model: Model)
	local function reveal(part: BasePart)
		local shown = part:GetAttribute("WrapTransparency")
		part.Transparency = if type(shown) == "number" then shown else 0
	end
	for _, overlay in model:GetDescendants() do
		if overlay.Name == "WrapOverlay" then
			if overlay:IsA("BasePart") then
				reveal(overlay)
			end
			for _, descendant in overlay:GetDescendants() do
				if descendant:IsA("BasePart") then
					reveal(descendant)
				end
			end
		end
	end
end

-- Squeezes a tree to NET_SQUEEZE width around its trunk axis (each BasePart's Size X/Z and its offset);
-- idempotent. CM2-NET4: extracted from applyNetLook; rack and machine trees use it without a net.
function NetLook.squeeze(model: Model)
	if MarketGoods.isGoodModel(model) then
		model:SetAttribute("NetSqueezed", true)
		return
	end
	if model:GetAttribute("NetSqueezed") == true then
		return
	end
	local pivot = model:GetPivot()
	local primary = model.PrimaryPart
	local axisLocal = if primary then pivot:PointToObjectSpace(primary.Position) else Vector3.zero
	local ax, az = axisLocal.X, axisLocal.Z
	local factor = LotArt.NET_SQUEEZE
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and not isNetPart(descendant, model) then
			local relative = pivot:ToObjectSpace(descendant.CFrame)
			local offset = relative.Position
			local moved = Vector3.new(ax + (offset.X - ax) * factor, offset.Y, az + (offset.Z - az) * factor)
			descendant.Size = squeezedSize(descendant.Size, relative.Rotation)
			descendant.CFrame = pivot * (CFrame.new(moved) * relative.Rotation)
		end
	end
	model:SetAttribute("NetSqueezed", true)
end

-- The net on a tree: the TreeNet art (or the NetOverlay primitive) at `foot`, sized to `treeHeight`.
local function attachNet(model: Model, foot: Vector3, treeHeight: number, yaw: number)
	local choice = LotArt.choose(ArtLibrary.root(ReplicatedStorage), ArtLibrary.find, LotArt.PATHS.TreeNet)
	if choice.mode == "Art" and treeHeight > 0 then
		local net = ArtLibrary.prepareClone(choice.template)
		net.Name = "TreeNet"
		net:ScaleTo(LotArt.netScale(treeHeight))
		local target = CFrame.new(foot) * CFrame.Angles(0, yaw, 0)
		net:PivotTo(target)
		local netBase = net:FindFirstChild("NetBase", true)
		if netBase and netBase:IsA("Attachment") then
			net:PivotTo(target + (foot - netBase.WorldPosition))
		end
		local reference = referencePart(model)
		net.Parent = model
		settleNet(net, reference)
		return
	end
	if not reportedNet then
		reportedNet = true
		warn(string.format("[ART] %s %s", choice.code or "MissingArtAsset", LotArt.PATHS.TreeNet))
	end
	local squeezedFrame, squeezedSize3 = model:GetBoundingBox()
	local diameter = 0.75 * math.min(squeezedSize3.X, squeezedSize3.Z)
	local overlay = Instance.new("Part")
	overlay.Name = "NetOverlay"
	overlay.Shape = Enum.PartType.Cylinder
	-- Cylinder axis = part X; turned upright.
	overlay.Size = Vector3.new(treeHeight, diameter, diameter)
	overlay.CFrame = CFrame.new(squeezedFrame.Position) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, math.pi / 2)
	overlay.Color = NET_COLOR
	overlay.Material = Enum.Material.Fabric
	overlay.Transparency = NET_TRANSPARENCY
	overlay.TopSurface = Enum.SurfaceType.Smooth
	overlay.BottomSurface = Enum.SurfaceType.Smooth
	local reference = referencePart(model)
	overlay.Parent = model
	settleNet(overlay, reference)
end

-- Marks a tree netted or not; a netted tree is squeezed to NET_SQUEEZE width and gets the TreeNet art
-- (or the NetOverlay primitive). Idempotent; a netted look is never undone.
function NetLook.applyNetLook(model: Model, netted: boolean)
	if MarketGoods.isGoodModel(model) then
		model:SetAttribute("Netted", netted)
		if netted then
			showWrap(model)
		end
		return
	end
	model:SetAttribute("Netted", netted)
	if not netted or model:GetAttribute("NetSqueezed") == true then
		return
	end
	local pivot = model:GetPivot()
	local bboxFrame, bboxSize = model:GetBoundingBox()
	local treeHeight = bboxSize.Y
	local primary = model.PrimaryPart
	local axisLocal = if primary then pivot:PointToObjectSpace(primary.Position) else Vector3.zero
	local ax, az = axisLocal.X, axisLocal.Z
	local minY = pivot:PointToObjectSpace(bboxFrame.Position).Y - bboxSize.Y / 2
	local foot = pivot:PointToWorldSpace(Vector3.new(ax, minY, az))
	NetLook.squeeze(model)
	local _, yaw = pivot:ToEulerAnglesYXZ()
	attachNet(model, foot, treeHeight, yaw)
end

-- CM2-NETANIM: puts the net on a tree that is already squeezed (the electric machine's MachineTree at
-- mid-cycle) without squeezing it or marking it `Netted`; does nothing when a net is already there.
function NetLook.addNet(model: Model)
	if MarketGoods.isGoodModel(model) then
		showWrap(model)
		return
	end
	if model:FindFirstChild("TreeNet") ~= nil or model:FindFirstChild("NetOverlay") ~= nil then
		return
	end
	local pivot = model:GetPivot()
	local bboxFrame, bboxSize = model:GetBoundingBox()
	local primary = model.PrimaryPart
	local axisLocal = if primary then pivot:PointToObjectSpace(primary.Position) else Vector3.zero
	local minY = pivot:PointToObjectSpace(bboxFrame.Position).Y - bboxSize.Y / 2
	local foot = pivot:PointToWorldSpace(Vector3.new(axisLocal.X, minY, axisLocal.Z))
	local _, yaw = pivot:ToEulerAnglesYXZ()
	attachNet(model, foot, bboxSize.Y, yaw)
end

return NetLook
