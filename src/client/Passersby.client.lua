--!strict
-- Passers-by on the sidewalks and around the square (CM2-PEDS, docs/plans/CM2-PEDS.md). Client-only
-- scenery: each client clones the static templates the server built into
-- ReplicatedStorage.PassersbyTemplates and moves its own walkers along fixed polylines
-- (shared/Passersby.lua). No pathfinding, no collisions, no remote, no economy effect.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Passersby = require(Shared:WaitForChild("Passersby"))

local Config = GameConfig.Passersby
if not Config.Enabled then
	return
end

local templateFolder = ReplicatedStorage:WaitForChild("PassersbyTemplates", 30)
if templateFolder == nil then
	warn("[ChristmasMarket2] PassersbyTemplatesMissing")
	return
end

local templates: { Model } = {}
for _, child in templateFolder:GetChildren() do
	if child:IsA("Model") then
		table.insert(templates, child)
	end
end
table.sort(templates, function(a: Model, b: Model)
	return a.Name < b.Name
end)
if #templates == 0 then
	warn("[ChristmasMarket2] PassersbyTemplatesMissing")
	return
end

local gameSettings = UserSettings():GetService("UserGameSettings")
local animations = GameConfig.Customers.Npc.Animations

local pathsById: { [string]: Passersby.Path } = {}
for _, path in Passersby.paths() do
	pathsById[path.id] = path
end

local localFolder = Instance.new("Folder")
localFolder.Name = "PassersbyLocal"
localFolder.Parent = workspace

type Tracks = { walk: AnimationTrack, idle: AnimationTrack }
type Figure = {
	model: Model,
	path: Passersby.Path,
	state: Passersby.Walker,
	rootY: number,
	tracks: Tracks?,
	shownWalking: boolean?,
}

local figures: { Figure } = {}
local animationWarned = false

local function loadTracks(model: Model): Tracks?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if animator == nil then
		return nil
	end
	local ok, result = pcall(function()
		local walk = Instance.new("Animation")
		walk.AnimationId = animations.Walk
		local idle = Instance.new("Animation")
		idle.AnimationId = animations.Idle
		local walkTrack = animator:LoadAnimation(walk)
		local idleTrack = animator:LoadAnimation(idle)
		walkTrack.Looped = true
		idleTrack.Looped = true
		return { walk = walkTrack, idle = idleTrack }
	end)
	if not ok or type(result) ~= "table" then
		if not animationWarned then
			animationWarned = true
			warn("[ChristmasMarket2] PassersbyAnimationFailed: " .. tostring(result))
		end
		return nil
	end
	return result :: Tracks
end

-- Walker k: template ((k - 1) % n) + 1 on the k-th path of the assignment.
local function spawn(k: number, pathId: string)
	local path = pathsById[pathId]
	local source = templates[((k - 1) % #templates) + 1]
	local model = source:Clone()
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if path == nil or humanoid == nil or root == nil or not root:IsA("BasePart") then
		model:Destroy()
		return
	end
	local figure: Figure = {
		model = model,
		path = path,
		state = Passersby.start(k, path),
		rootY = path.y + humanoid.HipHeight + root.Size.Y / 2,
		tracks = nil,
		shownWalking = nil,
	}
	figure.tracks = loadTracks(model)
	model.Parent = localFolder
	table.insert(figures, figure)
end

local function apply()
	local ids = Passersby.assign(Passersby.countFor(gameSettings.SavedQualityLevel.Value))
	for k = #figures + 1, #ids do
		spawn(k, ids[k])
	end
	while #figures > #ids do
		local figure = table.remove(figures) :: Figure
		figure.model:Destroy()
	end
end

local function show(figure: Figure, walking: boolean)
	local tracks = figure.tracks
	if tracks == nil or figure.shownWalking == walking then
		return
	end
	figure.shownWalking = walking
	if walking then
		tracks.idle:Stop(0.2)
		tracks.walk:Play(0.2)
	else
		tracks.walk:Stop(0.2)
		tracks.idle:Play(0.2)
	end
end

apply()
local connections: { RBXScriptConnection } = {}
table.insert(connections, gameSettings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(apply))

local cullSquared = Config.CullDistance * Config.CullDistance
table.insert(
	connections,
	RunService.Heartbeat:Connect(function(dt: number)
		dt = math.min(dt, 0.1)
		local camera = workspace.CurrentCamera
		local cameraPosition = if camera then camera.CFrame.Position else nil
		for _, figure in figures do
			Passersby.step(figure.state, figure.path, dt)
			local x, z, hx, hz, walking = Passersby.pose(figure.state, figure.path)
			show(figure, walking)
			if cameraPosition ~= nil then
				local dx, dy, dz = x - cameraPosition.X, figure.rootY - cameraPosition.Y, z - cameraPosition.Z
				if dx * dx + dy * dy + dz * dz <= cullSquared then
					local position = Vector3.new(x, figure.rootY, z)
					figure.model:PivotTo(CFrame.lookAt(position, position + Vector3.new(hx, 0, hz)))
				end
			end
		end
	end)
)

script.Destroying:Connect(function()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(figures)
	localFolder:Destroy()
end)
