--!strict
-- Playtest step 95 (full mode): the passers-by templates (CM2-PEDS, docs/plans/CM2-PEDS.md).
-- Installed by RunPlaytest.execute after Steps/Netting.
-- `95 PEDS_TEMPLATES` (needs none; server side): ReplicatedStorage.PassersbyTemplates holds
-- GameConfig.Passersby.TemplateCount Models `Passerby_1..n`, each with a Humanoid whose
-- EvaluateStateMachine is false and an anchored HumanoidRootPart as PrimaryPart; every BasePart has
-- CanCollide, CanTouch and CanQuery false. The server Workspace has no `PassersbyLocal` and no Model
-- named `Passerby_*` (the walkers are client-only). The client count check is done by hand
-- (docs/plans/CM2-PEDS.md, Playtest 2).
return function(ctx: any)
	local GameConfig = ctx.GameConfig
	local ReplicatedStorage = ctx.ReplicatedStorage
	local addStep = ctx.addStep
	local check = ctx.check

	addStep("95", "PEDS_TEMPLATES", {}, function()
		local count = GameConfig.Passersby.TemplateCount
		local folder = ReplicatedStorage:FindFirstChild("PassersbyTemplates")
		check(folder ~= nil, "ReplicatedStorage.PassersbyTemplates missing")
		for index = 1, count do
			local model = (folder :: Instance):FindFirstChild("Passerby_" .. index)
			check(model ~= nil and model:IsA("Model"), "Passerby_" .. index .. " missing")
			local figure = model :: Model
			local humanoid = figure:FindFirstChildOfClass("Humanoid")
			check(humanoid ~= nil, "Passerby_" .. index .. " has no Humanoid")
			check(
				(humanoid :: Humanoid).EvaluateStateMachine == false,
				"Passerby_" .. index .. " Humanoid.EvaluateStateMachine is on"
			)
			local root = figure:FindFirstChild("HumanoidRootPart")
			check(root ~= nil and root:IsA("BasePart"), "Passerby_" .. index .. " has no HumanoidRootPart")
			check(figure.PrimaryPart == root, "Passerby_" .. index .. " PrimaryPart is not the root")
			check((root :: BasePart).Anchored, "Passerby_" .. index .. " root is not anchored")
			for _, descendant in figure:GetDescendants() do
				if descendant:IsA("BasePart") then
					check(
						not descendant.CanCollide and not descendant.CanTouch and not descendant.CanQuery,
						"Passerby_" .. index .. "." .. descendant.Name .. " collides, touches or is queryable"
					)
				end
			end
		end
		check(
			#(folder :: Instance):GetChildren() == count,
			"PassersbyTemplates holds other than " .. count .. " models"
		)
		local world = game:GetService("Workspace")
		check(world:FindFirstChild("PassersbyLocal", true) == nil, "server Workspace has PassersbyLocal")
		for _, descendant in world:GetDescendants() do
			if descendant:IsA("Model") and string.sub(descendant.Name, 1, 9) == "Passerby_" then
				check(false, "server Workspace has " .. descendant:GetFullName())
			end
		end
		return "templates ok"
	end)
end
