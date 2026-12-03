--!strict
-- The electric netting machine's motion (CM2-NET4, docs/plans/CM2-NET4.md), client only. While a
-- machine works (attributes `Electric` and `Working`), the `MachineTree` moves locally from the
-- `PathIn` to the `PathOut` attachment over the cycle (`CycleStart`, `CycleSeconds`, server time)
-- and the `Motor` part shakes on its X axis; idle, the motor goes back to rest. Nothing is replicated.
local RunService = game:GetService("RunService")

local SHAKE_STUDS = 0.03
local SHAKE_HZ = 12

-- Rest poses of the trees and motors this client moved (weak keys: destroyed instances drop out).
local treeRest: { [Model]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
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

local function moveTree(machine: Instance, alpha: number)
	local tree = machine:FindFirstChild("MachineTree")
	if tree == nil or not tree:IsA("Model") then
		return
	end
	local pathIn = findAttachment(machine, "PathIn")
	local pathOut = findAttachment(machine, "PathOut")
	if pathIn == nil or pathOut == nil then
		return
	end
	local rest = treeRest[tree]
	if rest == nil then
		rest = tree:GetPivot()
		treeRest[tree] = rest
	end
	tree:PivotTo(rest + (pathOut.WorldPosition - pathIn.WorldPosition) * alpha)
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

RunService.RenderStepped:Connect(function()
	local serverNow = workspace:GetServerTimeNow()
	local clockNow = os.clock()
	for _, plot in plots() do
		local machine = plot:FindFirstChild("NettingMachine")
		if machine ~= nil and machine:GetAttribute("Electric") == true then
			local working = machine:GetAttribute("Working") == true
			if working then
				local start = machine:GetAttribute("CycleStart")
				local seconds = machine:GetAttribute("CycleSeconds")
				if type(start) == "number" and type(seconds) == "number" and seconds > 0 then
					moveTree(machine, math.clamp((serverNow - start) / seconds, 0, 1))
				end
			end
			shakeMotor(machine, working, clockNow)
		end
	end
end)
