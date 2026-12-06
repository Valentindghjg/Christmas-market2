--!strict
-- The netting machines' motion, client only, nothing is replicated. CM2-NET4 (docs/plans/CM2-NET4.md):
-- while an electric machine works (attributes `Electric` and `Working`), the `MachineTree` moves locally
-- from the `PathIn` to the `PathOut` attachment over the cycle (`CycleStart`, `CycleSeconds`, server time)
-- and the `Motor` part shakes on its X axis; idle, the motor goes back to rest.
-- CM2-NETANIM (docs/plans/CM2-NETANIM.md): the `MachineTree` gets its net at mid-cycle, and at the
-- manual machine a local copy of the carried tree slides lying from `Mouth` to `Exit` during the hold,
-- bare before the middle and netted after it.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local NetLook = require(Shared:WaitForChild("NetLook"))
local NetSlide = require(Shared:WaitForChild("NetSlide"))

local player = Players.LocalPlayer

local SHAKE_STUDS = 0.03
local SHAKE_HZ = 12

-- Shapes of the machine trees this client poses and rest poses of the motors it shakes (weak keys:
-- destroyed instances drop out). CM2-HOTFIX1-B: length and pivot-to-centre offset from the server's
-- upright pose, read on first sight.
type TreeShape = { length: number, centreOffset: Vector3 }
local treeShape: { [Model]: TreeShape } = setmetatable({}, { __mode = "k" }) :: any
local motorRest: { [BasePart]: CFrame } = setmetatable({}, { __mode = "k" }) :: any

local function findAttachment(root: Instance, name: string): Attachment?
	for _, descendant in root:GetDescendants() do
		if descendant.Name == name and descendant:IsA("Attachment") then
			return descendant
		end
	end
	return nil
end

local function plots(): { Instance }
	local world = workspace:FindFirstChild("ChristmasMarketWorld")
	local folder = world and world:FindFirstChild("Plots")
	return if folder then folder:GetChildren() else {}
end

-- CM2-HOTFIX1-B: a tree lying along `flow`, trunk first (the manual slide's rotation).
local function lyingRotation(flow: Vector3): CFrame
	return CFrame.lookAt(Vector3.zero, flow) * CFrame.Angles(math.rad(90), 0, 0)
end

-- CM2-HOTFIX1-B: the electric machine's tree passes lying, trunk first, posed each frame from
-- PathIn/PathOut (no cached world pose, so a turned or moved HQ stays right). The net is added
-- once, with the tree briefly upright at PathIn so NetLook sizes it along the trunk.
local function poseMachineTree(machine: Instance, alpha: number)
	local tree = machine:FindFirstChild("MachineTree")
	if tree == nil or not tree:IsA("Model") then
		return
	end
	local pathIn = findAttachment(machine, "PathIn")
	local pathOut = findAttachment(machine, "PathOut")
	if pathIn == nil or pathOut == nil then
		return
	end
	local travel = pathOut.WorldPosition - pathIn.WorldPosition
	if travel.Magnitude <= 0 then
		return
	end
	local flow = travel.Unit
	local shape = treeShape[tree]
	if shape == nil then
		local boxFrame, boxSize = tree:GetBoundingBox()
		shape = {
			length = boxSize.Y,
			centreOffset = tree:GetPivot():ToObjectSpace(boxFrame).Position,
		}
		treeShape[tree] = shape
	end
	local known = shape :: TreeShape
	if
		NetSlide.isNetted(alpha)
		and tree:FindFirstChild("TreeNet") == nil
		and tree:FindFirstChild("NetOverlay") == nil
	then
		tree:PivotTo(CFrame.new(pathIn.WorldPosition) * CFrame.lookAt(Vector3.zero, flow))
		NetLook.addNet(tree)
	end
	tree:PivotTo(
		CFrame.new(pathIn.WorldPosition + flow * NetSlide.travel(alpha, known.length, travel.Magnitude))
			* lyingRotation(flow)
			* CFrame.new(-known.centreOffset)
	)
end

local function shakeMotor(machine: Instance, working: boolean, now: number)
	local motor = machine:FindFirstChild("Motor", true)
	if motor == nil or not motor:IsA("BasePart") then
		return
	end
	local rest = motorRest[motor]
	if rest == nil then
		rest = motor.CFrame
		motorRest[motor] = rest
	end
	if working then
		motor.CFrame = rest * CFrame.new(SHAKE_STUDS * math.sin(2 * math.pi * SHAKE_HZ * now), 0, 0)
	elseif motor.CFrame ~= rest then
		motor.CFrame = rest
	end
end

-- Manual machine: the local slide copy -------------------------------------------------------

type Slide = {
	token: number,
	phase: string, -- "holding" or "done"
	startedAt: number,
	doneAt: number,
	hold: number,
	original: Model,
	hidden: { [BasePart]: number },
	bare: Model,
	netted: Model,
	mouth: Vector3,
	flow: Vector3,
	gap: number,
	length: number,
	centreOffset: Vector3,
}

local slide: Slide? = nil
local slideCounter = 0
local fxFolder: Folder? = nil

local function localFolder(): Folder
	local existing = fxFolder
	if existing ~= nil and existing.Parent ~= nil then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "NettingFxLocal"
	folder.Parent = workspace
	fxFolder = folder
	return folder
end

-- Ends the slide (cancel and finish are the same): drops both copies and shows the carried tree again.
local function endSlide()
	local current = slide
	if current == nil then
		return
	end
	slide = nil
	current.bare:Destroy()
	current.netted:Destroy()
	for part, transparency in current.hidden do
		if part.Parent ~= nil then
			part.Transparency = transparency
		end
	end
end

local function isNetPrompt(prompt: ProximityPrompt, who: Player): boolean
	return who == player and prompt:GetAttribute("PromptKind") == "NetTree"
end

-- A copy for the slide: no joints, anchored, no collision, standing at the mouth.
local function makeCopy(original: Model, mouth: Vector3): Model
	local copy = original:Clone()
	copy.Name = "NetSlideTree"
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("JointInstance") or descendant:IsA("WeldConstraint") then
			descendant:Destroy()
		end
	end
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
		end
	end
	copy.Parent = localFolder()
	copy:PivotTo(CFrame.new(mouth))
	return copy
end

local function beginSlide(prompt: ProximityPrompt)
	endSlide()
	local machine = prompt:FindFirstAncestor("NettingMachine")
	-- CM2-NETSELF: the electric machine has no Mouth/Exit; its PathIn/PathOut carry the slide
	local mouth = if machine then findAttachment(machine, "Mouth") or findAttachment(machine, "PathIn") else nil
	local exit = if machine then findAttachment(machine, "Exit") or findAttachment(machine, "PathOut") else nil
	local character = player.Character
	local original = if character then character:FindFirstChild("CarriedTree") else nil
	if mouth == nil or exit == nil or original == nil or not original:IsA("Model") then
		return
	end
	local travelVector = exit.WorldPosition - mouth.WorldPosition
	if travelVector.Magnitude <= 0 then
		return
	end
	local bare = makeCopy(original, mouth.WorldPosition)
	local boxFrame, boxSize = bare:GetBoundingBox()
	local centreOffset = bare:GetPivot():ToObjectSpace(boxFrame).Position
	local netted = bare:Clone()
	netted.Parent = localFolder()
	netted:PivotTo(CFrame.new(mouth.WorldPosition))
	NetLook.applyNetLook(netted, true)
	netted.Parent = nil
	local hidden: { [BasePart]: number } = {}
	for _, descendant in original:GetDescendants() do
		if descendant:IsA("BasePart") then
			hidden[descendant] = descendant.Transparency
			descendant.Transparency = 1
		end
	end
	slideCounter += 1
	local hold = prompt.HoldDuration
	slide = {
		token = slideCounter,
		phase = "holding",
		startedAt = os.clock(),
		doneAt = 0,
		hold = if hold > 0 then hold else GameConfig.Netting.ManualPushSeconds,
		original = original,
		hidden = hidden,
		bare = bare,
		netted = netted,
		mouth = mouth.WorldPosition,
		flow = travelVector.Unit,
		gap = travelVector.Magnitude,
		length = boxSize.Y,
		centreOffset = centreOffset,
	}
end

local function stepSlide(current: Slide)
	local now = os.clock()
	if current.phase == "holding" and current.original.Parent == nil then
		endSlide()
		return
	end
	if current.phase == "done" then
		local character = player.Character
		local carried = if character then character:FindFirstChild("CarriedTree") else nil
		if
			(carried ~= nil and carried ~= current.original and carried:GetAttribute("Netted") == true)
			or now - current.doneAt >= NetSlide.RESULT_TIMEOUT
		then
			endSlide()
			return
		end
	end
	local alpha = if current.phase == "done" then 1 else NetSlide.holdAlpha(now - current.startedAt, current.hold)
	local shown = current.bare
	if NetSlide.isNetted(alpha) then
		shown = current.netted
		current.bare.Parent = nil
	end
	shown.Parent = localFolder()
	local flow = current.flow
	local rotation = lyingRotation(flow)
	local centre = current.mouth + flow * NetSlide.travel(alpha, current.length, current.gap)
	shown:PivotTo(CFrame.new(centre) * rotation * CFrame.new(-current.centreOffset))
end

ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt: ProximityPrompt, who: Player)
	if isNetPrompt(prompt, who) then
		beginSlide(prompt)
	end
end)

ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt: ProximityPrompt, who: Player)
	local current = slide
	if current == nil or not isNetPrompt(prompt, who) then
		return
	end
	local token = current.token
	task.delay(NetSlide.CANCEL_GRACE, function()
		local latest = slide
		if latest ~= nil and latest.token == token and latest.phase == "holding" then
			endSlide()
		end
	end)
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
	local current = slide
	if current ~= nil and isNetPrompt(prompt, who) and current.phase == "holding" then
		current.phase = "done"
		current.doneAt = os.clock()
	end
end)

RunService.RenderStepped:Connect(function()
	local current = slide
	if current ~= nil then
		stepSlide(current)
	end
	-- CycleStart is business time (server clock plus the runner's offset), so compare in business time.
	local businessNow =
		NetSlide.businessNow(workspace:GetServerTimeNow(), workspace:GetAttribute("BusinessClockOffset"))
	local clockNow = os.clock()
	for _, plot in plots() do
		local machine = plot:FindFirstChild("NettingMachine")
		if machine ~= nil and machine:GetAttribute("Electric") == true then
			local working = machine:GetAttribute("Working") == true
			if working then
				local alpha = NetSlide.cycleAlpha(
					businessNow,
					machine:GetAttribute("CycleStart"),
					machine:GetAttribute("CycleSeconds")
				)
				if alpha ~= nil then
					poseMachineTree(machine, alpha)
				end
			end
			shakeMotor(machine, working, clockNow)
		end
	end
end)
