--!strict
-- Chimney smoke and warm interior light at the HQ art (CM2-HQFX). Client only: a periodic scan over
-- the (streamed) HQ models creates the effects under the art's `ChimneySmoke` / `WarmLight` attachments
-- and gates them by distance and graphics quality, as Snow (GameConfig.hqFxOn). Nothing is cached:
-- streamed-out parts vanish, so every scan looks the models up again.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local Config = GameConfig.HqFx
if not Config.Enabled then
	return
end

local gameSettings = UserSettings():GetService("UserGameSettings")

local function ensureSmoke(attachment: Attachment): ParticleEmitter
	local existing = attachment:FindFirstChild("HqSmoke")
	if existing and existing:IsA("ParticleEmitter") then
		return existing
	end
	local smoke = Config.Smoke
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "HqSmoke"
	emitter.Texture = smoke.Texture
	emitter.Color = ColorSequence.new(Color3.fromRGB(table.unpack(smoke.Color)))
	emitter.Rate = smoke.Rate
	emitter.Lifetime = NumberRange.new(smoke.LifetimeMin, smoke.LifetimeMax)
	emitter.Speed = NumberRange.new(smoke.SpeedMin, smoke.SpeedMax)
	emitter.Size = NumberSequence.new(smoke.SizeStart, smoke.SizeEnd)
	emitter.Transparency = NumberSequence.new(smoke.TransparencyStart, 1)
	emitter.Acceleration = Vector3.new(0, smoke.Rise, 0)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.SpreadAngle = Vector2.new(smoke.SpreadAngle, smoke.SpreadAngle)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-20, 20)
	emitter.LightEmission = 0
	emitter.LockedToPart = false
	emitter.Enabled = false
	emitter.Parent = attachment
	return emitter
end

local function ensureLight(attachment: Attachment): PointLight
	local existing = attachment:FindFirstChild("HqWarmLight")
	if existing and existing:IsA("PointLight") then
		return existing
	end
	local light = Instance.new("PointLight")
	light.Name = "HqWarmLight"
	light.Range = Config.Light.Range
	light.Brightness = Config.Light.Brightness
	light.Color = Color3.fromRGB(table.unpack(Config.Light.Color))
	light.Shadows = false
	light.Enabled = false
	light.Parent = attachment
	return light
end

local function scan()
	local emitters, lights = 0, 0
	local q = gameSettings.SavedQualityLevel.Value
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	-- Studio-only toggle for the FPS comparison; ignored outside Studio.
	local studioOff = RunService:IsStudio() and workspace:GetAttribute("HqFxStudioOff") == true
	local world = workspace:FindFirstChild("ChristmasMarketWorld")
	local plots = world and world:FindFirstChild("Plots")
	if not plots then
		return
	end
	local cameraPosition = camera.CFrame.Position
	for _, plot in ipairs(plots:GetChildren()) do
		local hq = plot:FindFirstChild("StarterSalesTent")
		if hq and hq:IsA("Model") then
			for _, descendant in ipairs(hq:GetDescendants()) do
				if descendant:IsA("Attachment") then
					if descendant.Name == "ChimneySmoke" then
						local emitter = ensureSmoke(descendant)
						local want = not studioOff
							and GameConfig.hqFxOn(q, (descendant.WorldPosition - cameraPosition).Magnitude)
							and emitters < Config.MaxEmitters
						if want then
							emitters += 1
						end
						emitter.Enabled = want
					elseif descendant.Name == "WarmLight" then
						local light = ensureLight(descendant)
						local want = not studioOff
							and GameConfig.hqFxOn(q, (descendant.WorldPosition - cameraPosition).Magnitude)
							and lights < Config.MaxLights
						if want then
							lights += 1
						end
						light.Enabled = want
					end
				end
			end
		end
	end
end

scan()
task.spawn(function()
	while true do
		task.wait(Config.ScanSeconds)
		scan()
	end
end)
gameSettings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(scan)
