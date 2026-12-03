--!strict
-- The manual netting machine in a plot and the netted tree look (CM2-NET1, docs/plans/CM2-NET1.md
-- with Amendment 1). The machine uses the CM2-NET2 art `Props/NettingMachineManual` when ArtAssets
-- has it, else a Part primitive; both expose `MachineBase` with the `NetTree` prompt, the `NetHint`
-- billboard and the attachments `Mouth` and `Exit`. `ctx` comes from WorldService.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local LotArt = require(Shared:WaitForChild("LotArt"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))

local NettingWorld = {}

export type Ctx = {
	lotPosition: (Model, number, number, number) -> Vector3,
	lotTop: (Model) -> number,
	facing: (Model) -> number,
	setCollisionGroup: (Instance, string) -> (),
	group: string,
	reportMissing: (string, string) -> (),
}

local MACHINE = GameConfig.Netting.Machine
local METAL = Color3.fromRGB(163, 162, 165)
local NET_COLOR = Color3.fromRGB(236, 236, 228)
local NET_TRANSPARENCY = 0.45
local HINT_SIZE = UDim2.fromOffset(160, 90)
local HINT_MAX_DISTANCE = 80
local HINT_OFFSET_Y = 4
local ART_COLLIDER = "Collider_Body" -- the art pipeline's name for the collider box `Body`
-- CM2-NET4: the electric machine, its racks and their attachments (MODEL_INTEGRATION "Netting machine art").
local ELECTRIC = GameConfig.Netting.ElectricMachine
local ELECTRIC_SIZE = Vector3.new(4, 4.2, 4.8)
local RACK_SIZE = Vector3.new(8, 1, 1.8)
local RACK_COLLIDER = "Collider_Rack"
local ELECTRIC_ATTACHMENTS = {
	InputRack = Vector3.new(0, 0, 3.9),
	OutputRack = Vector3.new(0, 0, -3.9),
	PathIn = Vector3.new(0, 1.6, 2.4),
	PathOut = Vector3.new(0, 1.6, -2.4),
	Lamp = Vector3.new(1.5, 4.95, -1.3),
}
local RACK_SLOT_X = { 3.2, 1.6, 0, -1.6, -3.2 }
local RACK_SLOT_Y = 1.0
local WORKING_PARTS = { StatusLamp = true, Leds = true }

local reportedNet = false

local function machinePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	local value = Instance.new("Part")
	value.Name = name
	value.Anchored = true
	value.CanCollide = false
	value.Size = size
	value.CFrame = cframe
	value.Color = color
	value.Material = material
	value.TopSurface = Enum.SurfaceType.Smooth
	value.BottomSurface = Enum.SurfaceType.Smooth
	value.Parent = parent
	return value
end

local function attachment(parent: BasePart, name: string, position: Vector3)
	local value = Instance.new("Attachment")
	value.Name = name
	value.Position = position
	value.Parent = parent
end

-- The primitive machine (7 parts): the invisible collidable anchor, 4 legs, the lying funnel and the net roll.
local function primitive(model: Model, pivot: CFrame): BasePart
	local half = Vector3.new(MACHINE.sizeX, MACHINE.height, MACHINE.sizeZ) / 2
	local base = machinePart(
		model,
		"MachineBase",
		Vector3.new(MACHINE.sizeX, MACHINE.height, MACHINE.sizeZ),
		pivot * CFrame.new(0, half.Y, 0),
		METAL,
		Enum.Material.Metal
	)
	base.Transparency = 1
	base.CanCollide = true
	-- Mouth at the top back centre (bay side, +Z), Exit at the bottom front centre (road side, -Z).
	attachment(base, "Mouth", Vector3.new(0, half.Y, half.Z))
	attachment(base, "Exit", Vector3.new(0, -half.Y, -half.Z))
	for _, corner in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		machinePart(
			model,
			"Leg",
			Vector3.new(0.3, 2.4, 0.3),
			pivot * CFrame.new(corner[1] * (half.X - 0.4), 1.2, corner[2] * (half.Z - 0.4)),
			METAL,
			Enum.Material.Metal
		)
	end
	-- Cylinder axis = part X; turned along the flow (model Z).
	local funnel = machinePart(
		model,
		"Funnel",
		Vector3.new(3, 2.2, 2.2),
		pivot * CFrame.new(0, 3, 0) * CFrame.Angles(0, math.pi / 2, 0),
		METAL,
		Enum.Material.Metal
	)
	funnel.Shape = Enum.PartType.Cylinder
	local roll = machinePart(
		model,
		"NetRoll",
		Vector3.new(2.4, 0.8, 0.8),
		pivot * CFrame.new(0, 1.6, -(half.Z - 0.4)),
		NET_COLOR,
		Enum.Material.Fabric
	)
	roll.Shape = Enum.PartType.Cylinder
	model.PrimaryPart = base
	return base
end

local function hintLabel(gui: BillboardGui, name: string, text: string, top: number, height: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0, top)
	label.Size = UDim2.fromScale(1, height)
	label.FontFace = UiTheme.fontFace("Title")
	label.TextColor3 = Color3.fromRGB(table.unpack(UiTheme.Colors.PlaqueText))
	label.TextStrokeColor3 = Color3.fromRGB(table.unpack(UiTheme.Colors.TextStroke))
	label.TextStrokeTransparency = 0
	label.TextScaled = false
	label.Text = text
	label.Parent = gui
	return label
end

-- CM2-NET4: the first Attachment called `name` under `root`, or nil.
local function findAttachment(root: Instance, name: string): Attachment?
	for _, descendant in root:GetDescendants() do
		if descendant.Name == name and descendant:IsA("Attachment") then
			return descendant
		end
	end
	return nil
end

-- CM2-NET4: the primitive electric machine: the invisible collidable anchor with the art's attachments.
local function electricPrimitive(model: Model, pivot: CFrame): BasePart
	local half = ELECTRIC_SIZE / 2
	local base =
		machinePart(model, "MachineBase", ELECTRIC_SIZE, pivot * CFrame.new(0, half.Y, 0), METAL, Enum.Material.Metal)
	base.CanCollide = true
	for name, position in ELECTRIC_ATTACHMENTS do
		attachment(base, name, position - Vector3.new(0, half.Y, 0))
	end
	model.PrimaryPart = base
	return base
end

-- CM2-NET4: one rack (`InputRack` or `OutputRack`) of the electric machine, pivoted at `pivot`;
-- the NettingRack art when ArtAssets has it, else a Part with the art's Slot attachments.
local function rack(machine: Model, name: string, pivot: CFrame, ctx: Ctx): BasePart
	local choice = LotArt.choose(ArtLibrary.root(ReplicatedStorage), ArtLibrary.find, LotArt.PATHS.NettingRack)
	if choice.mode == "Art" then
		local model = ArtLibrary.prepareClone(choice.template)
		local collider = model:FindFirstChild(RACK_COLLIDER, true)
		if collider and collider:IsA("BasePart") then
			model.Name = name
			model:PivotTo(pivot)
			model.Parent = machine
			collider.Name = "RackBase"
			collider.Transparency = 1
			collider.Anchored = true
			collider.CanCollide = true
			model:SetAttribute("LotArtMode", "Art")
			return collider
		end
		model:Destroy()
	else
		ctx.reportMissing(choice.path, choice.code or "MissingArtAsset")
	end
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = machine
	local half = RACK_SIZE / 2
	local base = machinePart(model, "RackBase", RACK_SIZE, pivot * CFrame.new(0, half.Y, 0), METAL, Enum.Material.Metal)
	base.CanCollide = true
	for index, x in RACK_SLOT_X do
		attachment(base, "Slot" .. index, Vector3.new(x, RACK_SLOT_Y - half.Y, 0))
	end
	model.PrimaryPart = base
	model:SetAttribute("LotArtMode", "Primitive")
	return base
end

-- The machine on the plot at Machine (x, z), front toward the road. CM2-NET4: `electric` builds the
-- electric machine at ElectricMachine (x, z) with its input and output racks and the DropTree prompt.
function NettingWorld.machine(plot: Model, ctx: Ctx, electric: boolean?): Model
	local isElectric = electric == true
	local yaw = LotArt.roadYaw(ctx.facing(plot))
	local centre = if isElectric then ELECTRIC else MACHINE
	local pivot = CFrame.new(ctx.lotPosition(plot, centre.x, centre.z, ctx.lotTop(plot))) * CFrame.Angles(0, yaw, 0)
	local artPath = if isElectric then LotArt.PATHS.NettingElectric else LotArt.PATHS.NettingMachine
	local choice = LotArt.choose(ArtLibrary.root(ReplicatedStorage), ArtLibrary.find, artPath)
	local model: Model
	local base: BasePart? = nil
	if choice.mode == "Art" then
		model = ArtLibrary.prepareClone(choice.template)
		local collider = model:FindFirstChild(ART_COLLIDER, true)
		if collider and collider:IsA("BasePart") then
			base = collider
		else
			model:Destroy()
		end
	else
		ctx.reportMissing(choice.path, choice.code or "MissingArtAsset")
	end
	if base ~= nil then
		model.Name = "NettingMachine"
		model:PivotTo(pivot)
		model.Parent = plot
		base.Name = "MachineBase"
		base.Transparency = 1
		base.Anchored = true
		base.CanCollide = true
		model:SetAttribute("LotArtMode", "Art")
	else
		model = Instance.new("Model")
		model.Name = "NettingMachine"
		model.Parent = plot
		base = if isElectric then electricPrimitive(model, pivot) else primitive(model, pivot)
		model:SetAttribute("LotArtMode", "Primitive")
	end
	local anchor = base :: BasePart
	-- CM2-NET4
	model:SetAttribute("Electric", isElectric)
	model:SetAttribute("Working", false)
	model:SetAttribute("CycleStart", 0)
	model:SetAttribute("CycleSeconds", GameConfig.Netting.ElectricCycleSeconds)
	if isElectric then
		local rotation = CFrame.Angles(0, yaw, 0)
		local function rackPivot(name: string, turn: number): CFrame
			local point = findAttachment(model, name)
			local position = if point then point.WorldPosition else pivot:PointToWorldSpace(ELECTRIC_ATTACHMENTS[name])
			return CFrame.new(position) * rotation * CFrame.Angles(0, turn, 0)
		end
		local inputBase = rack(model, "InputRack", rackPivot("InputRack", 0), ctx)
		rack(model, "OutputRack", rackPivot("OutputRack", math.pi), ctx)
		local drop = Instance.new("ProximityPrompt")
		drop.Name = "DropTree"
		drop.ActionText = "Drop tree"
		drop.ObjectText = ""
		drop.KeyboardKeyCode = Enum.KeyCode.E
		drop.HoldDuration = 0
		drop.MaxActivationDistance = GameConfig.Customers.InteractDistance - 2
		drop.RequiresLineOfSight = false
		drop:SetAttribute("PromptKind", "DropTree")
		drop.Parent = inputBase
	else
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "NetTree"
		prompt.ActionText = "Net tree!"
		prompt.ObjectText = ""
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = GameConfig.Netting.ManualPushSeconds
		prompt.MaxActivationDistance = GameConfig.Customers.InteractDistance - 2
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("PromptKind", "NetTree")
		prompt.Parent = anchor
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "NetHint"
	gui.Enabled = false
	gui.AlwaysOnTop = true
	gui.MaxDistance = HINT_MAX_DISTANCE
	gui.Size = HINT_SIZE
	gui.StudsOffset = Vector3.new(0, HINT_OFFSET_Y, 0)
	gui.Adornee = anchor
	gui.Parent = anchor
	local arrow = hintLabel(gui, "Arrow", "▼", 0.45, 0.55)
	arrow.TextSize = UiTheme.TextSize.WorldArrow
	local text = hintLabel(gui, "Text", "Net tree!", 0, 0.45)
	text.TextSize = UiTheme.TextSize.Title
	text:SetAttribute("HintKey", "netHint")
	ctx.setCollisionGroup(model, ctx.group)
	return model
end

-- The machine's anchor part on a plot, or nil.
function NettingWorld.base(plot: Model): BasePart?
	local machine = plot:FindFirstChild("NettingMachine")
	local base = machine and machine:FindFirstChild("MachineBase", true)
	if base and base:IsA("BasePart") then
		return base
	end
	return nil
end

-- CM2-NET4: the world position of rack slot `slot` ("Input" or "Output" rack), or nil.
function NettingWorld.slotPosition(plot: Model, kind: string, slot: number?): Vector3?
	local machine = plot:FindFirstChild("NettingMachine")
	local rackModel = machine and machine:FindFirstChild(kind .. "Rack")
	if rackModel == nil or not rackModel:IsA("Model") or type(slot) ~= "number" then
		return nil
	end
	local point = findAttachment(rackModel, "Slot" .. slot)
	return if point then point.WorldPosition else nil
end

-- CM2-NET4: the world position of a machine attachment (`PathIn`, `PathOut`), or nil.
function NettingWorld.pathPosition(plot: Model, name: string): Vector3?
	local machine = plot:FindFirstChild("NettingMachine")
	local point = machine and findAttachment(machine, name)
	return if point then point.WorldPosition else nil
end

-- CM2-NET4: the machine's working state for NettingFx; the lamp and LEDs glow while it works.
function NettingWorld.setWorking(plot: Model, working: boolean, cycleStart: number?)
	local machine = plot:FindFirstChild("NettingMachine")
	if machine == nil then
		return
	end
	machine:SetAttribute("Working", working)
	machine:SetAttribute("CycleStart", if type(cycleStart) == "number" then cycleStart else 0)
	for _, descendant in machine:GetDescendants() do
		if WORKING_PARTS[descendant.Name] and descendant:IsA("BasePart") then
			descendant.Material = if working then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
end

-- Shows or hides the machine's arrow hint.
function NettingWorld.setHint(plot: Model, visible: boolean)
	local base = NettingWorld.base(plot)
	local gui = base and base:FindFirstChild("NetHint")
	if gui and gui:IsA("BillboardGui") then
		gui.Enabled = visible
	end
end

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

-- Squeezes a tree to NET_SQUEEZE width around its trunk axis (each BasePart's Size X/Z and its offset);
-- idempotent. CM2-NET4: extracted from applyNetLook; rack and machine trees use it without a net.
function NettingWorld.squeeze(model: Model)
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

-- Marks a tree netted or not; a netted tree is squeezed to NET_SQUEEZE width and gets the TreeNet art
-- (or the NetOverlay primitive). Idempotent; a netted look is never undone.
function NettingWorld.applyNetLook(model: Model, netted: boolean)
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
	NettingWorld.squeeze(model)
	local _, yaw = pivot:ToEulerAnglesYXZ()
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

return NettingWorld
