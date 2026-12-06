--!strict
-- The Roblox world adapter of the walking customers (CM2-N1): maps visit IDs to an avatar
-- (NpcAvatar), a visit car and a carried tree (WorldService). CustomerNpcService calls it
-- through `deps.world`; every point is in the lot frame and converted with NpcPath, so the
-- mirrored plots 4-6 are correct by construction. Unknown visit IDs are a no-op.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary")) -- CM2-COCOA1
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Localization = require(Shared:WaitForChild("Localization"))
local NpcLook = require(Shared:WaitForChild("NpcLook"))
local NpcPath = require(Shared:WaitForChild("NpcPath"))
local ShopConfig = require(Shared:WaitForChild("ShopConfig")) -- CM2-VIP
local Stocking = require(Shared:WaitForChild("Stocking")) -- CM2-COCOA1
local TreeHeight = require(Shared:WaitForChild("TreeHeight"))
local NpcAvatar = require(script.Parent:WaitForChild("NpcAvatar"))
local WorldService = require(script.Parent:WaitForChild("WorldService"))

local Npc = GameConfig.Customers.Npc

local CustomerNpcWorld = {}
CustomerNpcWorld.__index = CustomerNpcWorld

type Point = NpcPath.Point

-- deps (CM2-VIP, optional): onVipPrompt(player, plotId) runs when a player triggers a VIP prompt.
function CustomerNpcWorld.new(deps)
	local self = setmetatable({}, CustomerNpcWorld)
	self._onVipPrompt = if type(deps) == "table" then deps.onVipPrompt else nil
	-- visitId -> plot ID; the avatar and the visit car, while they exist.
	self._plots = {} :: { [string]: string }
	self._avatars = {} :: { [string]: Model }
	self._cars = {} :: { [string]: Model }
	return self
end

-- Player characters pass through walking customers (collision group PlayerCharacter).
-- Idempotent per character (attribute NpcGroupAssigned), so the CharacterAdded handler and
-- the already-spawned character (Fix round 1, F6) never connect twice.
function CustomerNpcWorld.assignPlayerCharacter(character: Model)
	if character:GetAttribute("NpcGroupAssigned") then
		return
	end
	character:SetAttribute("NpcGroupAssigned", true)
	local group = Npc.CollisionGroups.Player
	local function assign(instance: Instance)
		if instance:IsA("BasePart") then
			instance.CollisionGroup = group
		end
	end
	for _, descendant in character:GetDescendants() do
		assign(descendant)
	end
	character.DescendantAdded:Connect(assign)
end

local function centerPoint(plotId: string): (Vector3?, Point?)
	local center = WorldService.plotCenter(plotId)
	if center == nil then
		return nil, nil
	end
	return center, { x = center.X, z = center.Z }
end

-- A lot-frame point of the visit's plot at ground height, or nil.
function CustomerNpcWorld:_world(visitId: string, p: Point): Vector3?
	local plotId = self._plots[visitId]
	if plotId == nil then
		return nil
	end
	local center, c = centerPoint(plotId)
	if center == nil or c == nil then
		return nil
	end
	local w = NpcPath.toWorld(c, p)
	return Vector3.new(w.x, center.Y, w.z)
end

function CustomerNpcWorld:_avatar(visitId: string): Model?
	local model = self._avatars[visitId]
	if model and model.Parent then
		return model
	end
	return nil
end

function CustomerNpcWorld:spawnCar(plotId: string, visitId: string, space: number, seq: number, vip: boolean?): boolean
	self._plots[visitId] = plotId
	local visitCar = WorldService.spawnVisitCar(plotId, seq, space, vip) -- CM2-VIP: the sports car
	if visitCar == nil then
		return false
	end
	self._cars[visitId] = visitCar
	return true
end

-- CM2-TRAFFIC: true once the visit car stands on its pad (traffic off, no car or a removed car: true).
function CustomerNpcWorld:carParked(visitId: string): boolean
	if GameConfig.Traffic.Enabled ~= true then
		return true
	end
	local visitCar = self._cars[visitId]
	if visitCar == nil or visitCar.Parent == nil then
		return true
	end
	return WorldService.visitCarParked(visitCar)
end

-- CM2-TRAFFIC: the arrival cap ran out; the visit car is put on its pad at once.
function CustomerNpcWorld:forceParkCar(_plotId: string, visitId: string)
	local visitCar = self._cars[visitId]
	if visitCar ~= nil and visitCar.Parent ~= nil then
		WorldService.forceParkVisitCar(visitCar)
	end
end

function CustomerNpcWorld:adoptCar(_plotId: string, visitId: string, orderNumber: number)
	local visitCar = self._cars[visitId]
	if visitCar then
		self._cars[visitId] = nil
		WorldService.adoptVisitCar(visitCar, orderNumber)
	end
end

function CustomerNpcWorld:dismissCar(_plotId: string, visitId: string)
	local visitCar = self._cars[visitId]
	if visitCar then
		self._cars[visitId] = nil
		WorldService.dismissVisitCar(visitCar)
	end
	self:_forgetIfEmpty(visitId)
end

function CustomerNpcWorld:destroyCar(_plotId: string, visitId: string)
	local visitCar = self._cars[visitId]
	if visitCar then
		self._cars[visitId] = nil
		WorldService.destroyVisitCar(visitCar)
	end
	self:_forgetIfEmpty(visitId)
end

function CustomerNpcWorld:_forgetIfEmpty(visitId: string)
	if self._cars[visitId] == nil and self._avatars[visitId] == nil then
		self._plots[visitId] = nil
	end
end

-- `Customer_<seq>` (load tests: `LoadNpc_<seq>`) at the door, facing the lot. vip (CM2-VIP): the
-- VIP look (NpcLook.vip) and attribute VipGuest.
function CustomerNpcWorld:spawnAvatar(plotId: string, visitId: string, seq: number, door: Point, vip: boolean?): boolean
	self._plots[visitId] = plotId
	local center, c = centerPoint(plotId)
	local folder = WorldService.customersFolder(plotId)
	if center == nil or c == nil or folder == nil then
		return false
	end
	local model = NpcAvatar.build(if vip == true then NpcLook.vip() else NpcLook.forVisit(seq))
	if model == nil then
		return false
	end
	local isLoad = string.sub(visitId, 1, 5) == "load:"
	model.Name = (if isLoad then "LoadNpc_" else "Customer_") .. seq
	model:SetAttribute("NpcVisitId", visitId)
	if vip == true then
		model:SetAttribute("VipGuest", true)
	end
	local w = NpcPath.toWorld(c, door)
	local position = Vector3.new(w.x, center.Y, w.z)
	-- Facing the lot: the lot frame's -z.
	local inward = NpcPath.toWorld(c, { x = door.x, z = door.z - 1 })
	local look = Vector3.new(inward.x, center.Y, inward.z)
	model:PivotTo(CFrame.lookAt(position, look))
	NpcAvatar.snapTo(model, position)
	model.Parent = folder
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
	NpcAvatar.startAnimations(model)
	self._avatars[visitId] = model
	return true
end

function CustomerNpcWorld:moveTo(visitId: string, p: Point)
	local model = self:_avatar(visitId)
	local target = self:_world(visitId, p)
	if model and target then
		NpcAvatar.moveTo(model, target)
	end
end

function CustomerNpcWorld:snapTo(visitId: string, p: Point)
	local model = self:_avatar(visitId)
	local target = self:_world(visitId, p)
	if model and target then
		NpcAvatar.snapTo(model, target)
	end
end

-- The avatar's lot-frame position; nil when it is gone, unknown or dead.
function CustomerNpcWorld:position(visitId: string): Point?
	local model = self:_avatar(visitId)
	local plotId = self._plots[visitId]
	if model == nil or plotId == nil then
		return nil
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not (humanoid and humanoid.Health > 0 and root and root:IsA("BasePart")) then
		return nil
	end
	local _, c = centerPoint(plotId)
	if c == nil then
		return nil
	end
	return NpcPath.fromWorld(c, root.Position.X, root.Position.Z)
end

function CustomerNpcWorld:holdTree(visitId: string, sizeId: string?, speciesId: string?)
	local model = self:_avatar(visitId)
	if model then
		WorldService.attachNpcTree(model, sizeId, speciesId)
	end
end

function CustomerNpcWorld:dropTree(visitId: string)
	local model = self:_avatar(visitId)
	if model then
		WorldService.detachNpcTree(model)
	end
end

-- CM2-COCOA1: the plot's facing (Stocking.facing of the centre Z), or nil.
function CustomerNpcWorld:plotFacing(plotId: string): number?
	local _, c = centerPoint(plotId)
	if c == nil then
		return nil
	end
	return Stocking.facing(c.z)
end

local CUP_NAME = "CocoaCup"
local cupWarned = false

-- CM2-COCOA1: the fallback cup, a cylinder with a cocoa-coloured top disc.
local function fallbackCup(): Model
	local model = Instance.new("Model")
	local body = Instance.new("Part")
	body.Name = "Cup"
	body.Shape = Enum.PartType.Cylinder
	body.Size = Vector3.new(0.6, 0.45, 0.45)
	body.Color = Color3.fromRGB(240, 236, 228)
	body.CFrame = CFrame.Angles(0, 0, math.rad(90))
	body.Parent = model
	local top = Instance.new("Part")
	top.Name = "Cocoa"
	top.Shape = Enum.PartType.Cylinder
	top.Size = Vector3.new(0.05, 0.38, 0.38)
	top.Color = Color3.fromRGB(92, 58, 38)
	top.CFrame = CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.rad(90))
	top.Parent = model
	model.PrimaryPart = body
	return model
end

-- CM2-COCOA1: the avatar holds a cup (Props/CocoaCup, else the fallback) welded to its root.
-- Every part is unanchored, Massless and never collides, queries or touches (the art pipeline
-- makes MeshParts collide).
function CustomerNpcWorld:holdCup(visitId: string)
	local model = self:_avatar(visitId)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if model == nil or not (root and root:IsA("BasePart")) then
		return
	end
	self:dropCup(visitId)
	local template = ArtLibrary.find(ArtLibrary.root(ReplicatedStorage), "Props/CocoaCup")
	local cup: Model
	if template ~= nil then
		cup = template:Clone()
	else
		if not cupWarned then
			cupWarned = true
			warn("[ChristmasMarket2] Props/CocoaCup missing; customers hold a primitive cup")
		end
		cup = fallbackCup()
	end
	cup.Name = CUP_NAME
	for _, descendant in cup:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.Massless = true
		end
	end
	cup:PivotTo(root.CFrame * CFrame.new(0.7, 0.1, -0.9))
	for _, descendant in cup:GetDescendants() do
		if descendant:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = descendant
			weld.Parent = descendant
		end
	end
	cup.Parent = model
end

function CustomerNpcWorld:dropCup(visitId: string)
	local model = self:_avatar(visitId)
	local existing = model and model:FindFirstChild(CUP_NAME)
	if existing then
		existing:Destroy()
	end
end

-- "Thanks so much!" above the head (the client localizes LabelKind NpcThanks).
function CustomerNpcWorld:say(visitId: string)
	local model = self:_avatar(visitId)
	local head = model and model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		WorldService.speech(head, "NpcThanks", Localization.get("en", "npcThanks"), Npc.ThanksSeconds)
	end
end

-- The counter prompt of the plot shows the tree of the customer at the counter; nil hides
-- it (CM2-N2). The height is the displayed tree's stable height (TreeHeight).
-- CM2-G9d-b: `station` (default 1) names the checkout counter whose prompt shows or hides.
function CustomerNpcWorld:showCheckout(plotId: string, info, station: number?)
	if info == nil then
		WorldService.setCheckoutPrompt(plotId, nil, station)
		return
	end
	WorldService.setCheckoutPrompt(plotId, {
		speciesId = info.speciesId,
		sizeId = info.sizeId,
		heightTenths = TreeHeight.tenthsFor(info.placementId, info.sizeId) or 0,
		price = info.price,
	}, station)
end

local VIP_PROMPT = "VipPrompt"
local VIP_DISMISS_PROMPT = "VipDismissPrompt" -- CM2-VIPDISMISS
local VIP_BADGE = "VipBadge"
local VIP_BADGE_HEIGHT = 3.5

-- CM2-VIP: on shows the VIP's payment prompt on his root part and the badge above his head;
-- off (or a gone avatar) removes both. A trigger calls deps.onVipPrompt(player, plotId).
-- CM2-VIPDISMISS: a second prompt "Send away" (F / ButtonY); the client sends Vip.Dismiss, the
-- server decides (no Triggered connection here).
function CustomerNpcWorld:showVipPrompt(plotId: string, visitId: string, on: boolean)
	local model = self:_avatar(visitId)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	local head = model and model:FindFirstChild("Head")
	if root then
		local prompt = root:FindFirstChild(VIP_PROMPT)
		if prompt then
			prompt:Destroy()
		end
		local dismissPrompt = root:FindFirstChild(VIP_DISMISS_PROMPT)
		if dismissPrompt then
			dismissPrompt:Destroy()
		end
	end
	if head then
		local badge = head:FindFirstChild(VIP_BADGE)
		if badge then
			badge:Destroy()
		end
	end
	if not on or model == nil or not (root and root:IsA("BasePart")) then
		return
	end
	local product = ShopConfig.byKey("VipGuest")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = VIP_PROMPT
	prompt.ActionText = Localization.get("en", "vipPromptAction")
	prompt.ObjectText = Localization.format("en", "vipPromptObject", if product then product.price else 0)
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = GameConfig.VipGuest.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player: Player)
		local onVipPrompt = self._onVipPrompt
		if type(onVipPrompt) == "function" then
			onVipPrompt(player, plotId)
		end
	end)
	prompt.Parent = root
	local dismissPrompt = Instance.new("ProximityPrompt")
	dismissPrompt.Name = VIP_DISMISS_PROMPT
	dismissPrompt.ActionText = Localization.get("en", "vipSendAwayAction")
	dismissPrompt.ObjectText = Localization.get("en", "vipSendAwayObject")
	dismissPrompt.KeyboardKeyCode = Enum.KeyCode.F
	dismissPrompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	dismissPrompt.HoldDuration = 0
	dismissPrompt.MaxActivationDistance = GameConfig.VipGuest.PromptDistance
	dismissPrompt.RequiresLineOfSight = false
	dismissPrompt:SetAttribute("PromptKind", "VipDismiss")
	dismissPrompt:SetAttribute("PlotId", plotId)
	dismissPrompt.Parent = root
	if head and head:IsA("BasePart") then
		WorldService.vipBadge(head, Localization.get("en", "vipBadge"), VIP_BADGE_HEIGHT)
	end
end

-- Turns the avatar upright toward a lot-frame point (CM2-N2, CM2-UVF3).
function CustomerNpcWorld:face(visitId: string, p: Point)
	local model = self:_avatar(visitId)
	local target = self:_world(visitId, p)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if target == nil or not (root and root:IsA("BasePart")) then
		return
	end
	local position = root.Position
	local dx, dz = target.X - position.X, target.Z - position.Z
	if math.sqrt(dx * dx + dz * dz) < 0.1 then
		return
	end
	root.AssemblyAngularVelocity = Vector3.zero
	root.CFrame = CFrame.lookAt(position, Vector3.new(target.X, position.Y, target.Z))
end

-- CM2-BUS: a world x/z as a lot-frame point of the plot (NpcPath.fromWorld of its centre), or nil.
function CustomerNpcWorld:toLot(plotId: string, x: number, z: number): Point?
	local _, c = centerPoint(plotId)
	if c == nil then
		return nil
	end
	return NpcPath.fromWorld(c, x, z)
end

-- CM2-BUS: marks the avatar as a bus passenger (attribute NpcPassenger).
function CustomerNpcWorld:setPassenger(visitId: string)
	local model = self:_avatar(visitId)
	if model then
		model:SetAttribute("NpcPassenger", true)
	end
end

function CustomerNpcWorld:despawn(visitId: string)
	local model = self._avatars[visitId]
	if model then
		self._avatars[visitId] = nil
		WorldService.detachNpcTree(model) -- CM2-BUS: a held tree goes with the avatar
		model:Destroy()
	end
	self:_forgetIfEmpty(visitId)
end

return CustomerNpcWorld
