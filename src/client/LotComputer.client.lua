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

local triggerCount = 0

local function onPromptTriggered(prompt: ProximityPrompt, triggeredBy: Player)
	if triggeredBy ~= player or not isComputerPrompt(prompt) or not prompt.Enabled then
		return
	end
	triggerCount += 1
	local spot = prompt.Parent
	UiKit.closeModals()
	UiKit.setComputerOpen(true)
	watch(spot)
end

ProximityPromptService.PromptTriggered:Connect(onPromptTriggered)

local shown: { [ProximityPrompt]: boolean } = {}
ProximityPromptService.PromptShown:Connect(function(p: ProximityPrompt)
	shown[p] = true
end)
ProximityPromptService.PromptHidden:Connect(function(p: ProximityPrompt)
	shown[p] = nil
end)

-- CM2-UIOPEN: Studio hook "usecomputer": real hold first, then the PromptTriggered handler when the engine
-- does not trigger an unshown prompt (playtest 2026-12-01).
UiKit.setStudioAction("usecomputer", function(_: string)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return { ok = false, errorCode = "NoCharacter" }
	end
	local best: ProximityPrompt? = nil
	local bestDistance = math.huge
	for prompt in pairs(prompts) do
		local spot = prompt.Parent
		if prompt.Enabled and spot and spot:IsA("BasePart") and prompt:IsDescendantOf(workspace) then
			local distance = (root.Position - spot.Position).Magnitude
			if distance < bestDistance then
				best, bestDistance = prompt, distance
			end
		end
	end
	if not best then
		return { ok = false, errorCode = "NoPrompt" }
	end
	if bestDistance > best.MaxActivationDistance then
		return { ok = false, errorCode = "TooFar", distance = bestDistance }
	end
	local wasShown = shown[best] == true
	local otherShown: string? = nil
	for other in pairs(shown) do
		if other ~= best and other.KeyboardKeyCode == best.KeyboardKeyCode and other:IsDescendantOf(workspace) then
			otherShown = other.Name
			break
		end
	end
	local before = triggerCount
	best:InputHoldBegin()
	local deadline = os.clock() + best.HoldDuration + 0.5
	while triggerCount == before and os.clock() < deadline do
		task.wait(0.05)
	end
	best:InputHoldEnd()
	local path = "engine"
	if triggerCount == before then
		path = "handler"
		onPromptTriggered(best, player)
	end
	local camera = workspace.CurrentCamera
	local viewport = if camera then string.format("%dx%d", camera.ViewportSize.X, camera.ViewportSize.Y) else "none"
	local open = UiKit.isComputerOpen()
	return {
		ok = open,
		errorCode = if open then nil else "NotOpened",
		distance = bestDistance,
		shown = wasShown,
		otherShown = otherShown,
		path = path,
		viewport = viewport,
		open = open,
	}
end)
