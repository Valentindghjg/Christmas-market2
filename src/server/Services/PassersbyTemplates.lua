--!strict
-- The static template figures of the passers-by (CM2-PEDS, docs/plans/CM2-PEDS.md). Roblox only:
-- never required by headless tests. CreateHumanoidModelFromDescription is server-only, so the
-- server builds TemplateCount figures once into ReplicatedStorage.PassersbyTemplates; every
-- client clones and animates its own walkers from them. No logic, no remote, no server walkers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local NpcLook = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("NpcLook"))
local NpcAvatar = require(script.Parent:WaitForChild("NpcAvatar"))

local PassersbyTemplates = {}

local FOLDER_NAME = "PassersbyTemplates"
local ROOT_NAME = "HumanoidRootPart"

local folder: Folder? = nil
local failedWarned = false

-- Static, non-colliding presentation figure: only the root stays anchored.
local function prepare(model: Model): boolean
	local root = model:FindFirstChild(ROOT_NAME)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and humanoid) then
		return false
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
			descendant.CastShadow = false
			descendant.Anchored = descendant.Name == ROOT_NAME
		end
	end
	model.PrimaryPart = root
	humanoid.EvaluateStateMachine = false
	return true
end

-- Builds ReplicatedStorage.PassersbyTemplates (nil when Passersby are disabled).
function PassersbyTemplates.build(): Folder?
	local config = GameConfig.Passersby
	if not config.Enabled then
		return nil
	end
	if folder ~= nil then
		folder:Destroy()
		folder = nil
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	for index = 1, config.TemplateCount do
		local model = NpcAvatar.build(NpcLook.forVisit(config.LookSeeds[index]))
		if model ~= nil and not prepare(model) then
			model:Destroy()
			model = nil
		end
		if model == nil then
			if not failedWarned then
				failedWarned = true
				warn("[ChristmasMarket2] PassersbyTemplateFailed")
			end
		else
			model.Name = "Passerby_" .. index
			model.Parent = created
		end
	end
	created.Parent = ReplicatedStorage
	folder = created
	return created
end

function PassersbyTemplates.shutdown()
	if folder ~= nil then
		folder:Destroy()
		folder = nil
	end
end

return PassersbyTemplates
