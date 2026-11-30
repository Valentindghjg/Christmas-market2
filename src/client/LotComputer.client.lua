--!strict
-- The lot computer (CM2-KID2, docs/plans/CM2-KID2.md): enables the HQ's ComputerPrompt for the owner
-- and the team of the lot only, opens the computer tray when it is used and closes the tray once the
-- player walks away. It sends no requests; the tray's buttons belong to their own scripts.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)

local player = Players.LocalPlayer :: Player

local WATCH_SECONDS = 0.5
-- Studs beyond InteractDistance before the tray closes.
local LEAVE_SLACK = 4

-- Strong keys: a weak Instance key is dropped once no Luau reference remains (CM2-UVF2-D1); syncAll
-- prunes the prompts that left workspace.
local prompts: { [ProximityPrompt]: boolean } = {}

local function isComputerPrompt(instance: Instance): boolean
	return instance:IsA("ProximityPrompt") and instance:GetAttribute("PromptKind") == "Computer"
end

local function sync(prompt: ProximityPrompt)
	prompt.Enabled = player:GetAttribute("CompanyReady") == true
		and prompt:GetAttribute("PlotId") == player:GetAttribute("PlotId")
end

local function track(instance: Instance)
	if isComputerPrompt(instance) then
		local prompt = instance :: ProximityPrompt
		prompts[prompt] = true
		sync(prompt)
	end
end

local function syncAll()
	for prompt in pairs(prompts) do
		if prompt:IsDescendantOf(workspace) then
			sync(prompt)
		else
			prompts[prompt] = nil
		end
	end
end

-- Streaming and HQ upgrades add world parts at any time.
workspace.DescendantAdded:Connect(track)
for _, descendant in workspace:GetDescendants() do
	track(descendant)
end
player:GetAttributeChangedSignal("CompanyReady"):Connect(syncAll)
player:GetAttributeChangedSignal("PlotId"):Connect(syncAll)

local watchToken = 0

local function tooFar(spot: Instance?): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart") and spot and spot:IsA("BasePart")) then
		return true
	end
	return (root.Position - spot.Position).Magnitude > GameConfig.Customers.InteractDistance + LEAVE_SLACK
end

-- Closes the tray when the player leaves the computer; a newer use replaces the older watch.
local function watch(spot: Instance?)
	watchToken += 1
	local token = watchToken
	task.spawn(function()
		while token == watchToken and UiKit.isComputerOpen() do
			if tooFar(spot) then
				UiKit.setComputerOpen(false)
				return
			end
			task.wait(WATCH_SECONDS)
		end
	end)
end

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, triggeredBy: Player)
	if triggeredBy ~= player or not isComputerPrompt(prompt) or not prompt.Enabled then
		return
	end
	local spot = prompt.Parent
	UiKit.closeModals()
	UiKit.setComputerOpen(true)
	watch(spot)
end)
