--!strict
-- Tutorial trail (CM2-ONB3B, docs/plans/CM2-ONB3B.md): one Beam along the ground from the player's
-- feet to the part the tutorial's world arrow points at. Tutorial.client.lua calls setTarget with the
-- same part it gives the world arrow. Visual only; no remote, no state. PROVISIONAL design.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)

local CONFIG = UiTheme.TutorialTrail
local ROOT_ATTACHMENT = "TutorialTrailFrom"
local TARGET_ATTACHMENT = "TutorialTrailTo"

local TutorialTrail = {}

local player = Players.LocalPlayer :: Player

local wanted: BasePart? = nil -- the part the tutorial wants (nil = no trail)
local beam: Beam? = nil
local rootAttachment: Attachment? = nil
local attachedPart: BasePart? = nil -- the part the target attachment sits in

-- The character's root and humanoid when both exist now.
local function characterParts(): (BasePart?, Humanoid?)
	local character = player.Character
	if character == nil then
		return nil, nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root ~= nil and root:IsA("BasePart") and humanoid ~= nil then
		return root, humanoid
	end
	return nil, nil
end

-- The Beam and the root attachment in this character (one Beam, reused until the character goes).
local function build(root: BasePart, humanoid: Humanoid)
	if beam ~= nil then
		beam:Destroy()
	end
	if rootAttachment ~= nil then
		rootAttachment:Destroy()
	end
	local from = Instance.new("Attachment")
	from.Name = ROOT_ATTACHMENT
	from.Position = Vector3.new(0, -(root.Size.Y / 2 + humanoid.HipHeight) + CONFIG.lift, 0)
	from.Parent = root

	local newBeam = Instance.new("Beam")
	newBeam.Name = "TutorialTrail"
	newBeam.Attachment0 = from
	newBeam.FaceCamera = true
	newBeam.Width0 = CONFIG.width
	newBeam.Width1 = CONFIG.width
	newBeam.Segments = CONFIG.segments
	newBeam.CurveSize0 = 0
	newBeam.CurveSize1 = 0
	newBeam.LightEmission = CONFIG.lightEmission
	newBeam.LightInfluence = 0
	newBeam.Color = ColorSequence.new(UiKit.Colors[CONFIG.colorName])
	newBeam.Transparency = NumberSequence.new(CONFIG.transparency)
	newBeam.Enabled = false
	newBeam.Parent = root

	rootAttachment = from
	beam = newBeam
	attachedPart = nil
end

-- The target attachment in `part`, moved to the part's ground point below its centre.
local function targetAttachment(part: BasePart): Attachment
	local existing = part:FindFirstChild(TARGET_ATTACHMENT)
	local attachment: Attachment
	if existing ~= nil and existing:IsA("Attachment") then
		attachment = existing
	else
		attachment = Instance.new("Attachment")
		attachment.Name = TARGET_ATTACHMENT
		attachment.Parent = part
	end
	local p = part.Position
	attachment.WorldPosition = Vector3.new(p.X, part.Position.Y - part.Size.Y / 2 + CONFIG.lift, p.Z)
	return attachment
end

local function apply()
	local root, humanoid = characterParts()
	if root == nil or humanoid == nil then
		if beam ~= nil then
			beam.Enabled = false
		end
		return
	end
	if beam == nil or beam.Parent ~= root then
		build(root, humanoid)
	end
	local current = beam
	if current == nil then
		return
	end
	local part = wanted
	if part == nil or part.Parent == nil then
		current.Enabled = false
		return
	end
	if part == attachedPart and current.Attachment1 ~= nil and current.Attachment1.Parent == part then
		current.Enabled = true
		return
	end
	-- The target changed: the old attachment goes with its part's trail use, the new one is placed.
	local old = current.Attachment1
	local attachment = targetAttachment(part)
	current.Attachment1 = attachment
	if old ~= nil and old ~= attachment then
		old:Destroy()
	end
	attachedPart = part
	current.Enabled = true
end

-- Sets the part the trail leads to; nil, a streamed-out part or no character hides it. Idempotent.
function TutorialTrail.setTarget(part: BasePart?)
	wanted = part
	apply()
end

function TutorialTrail.report(): { enabled: boolean, target: string? }
	local enabled = beam ~= nil and beam.Enabled
	local target: string? = nil
	if enabled and attachedPart ~= nil then
		target = attachedPart.Name
	end
	return { enabled = enabled, target = target }
end

-- A new character gets a new Beam; the current target is applied again once its parts exist.
player.CharacterAdded:Connect(function(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if root == nil or humanoid == nil or not root:IsA("BasePart") or not humanoid:IsA("Humanoid") then
		return
	end
	if character ~= player.Character then
		return
	end
	build(root, humanoid)
	apply()
end)

return TutorialTrail
