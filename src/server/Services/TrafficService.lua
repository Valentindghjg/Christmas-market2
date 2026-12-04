--!strict
-- Road traffic in the world (CM2-TRAFFIC, docs/plans/CM2-TRAFFIC.md): the car models of TrafficSim.
-- One Heartbeat connection steps the sim every Traffic.TickSeconds and writes one root CFrame per
-- moving car (the car parts are welded to the anchored root, VehicleWorld.rig); parked cars are not
-- written. Customer cars live where WorldService builds them; ambient cars and waiting leavers in
-- the folder `Traffic` under the world root. A sim error turns traffic off for the server: arriving
-- cars snap onto their pads, the rest go, and every later call answers as if traffic were off.
-- CM2-BUS: while the bus is active (traffic on, Traffic.Bus.Enabled, mode "road") one bus `Bus_<n>`
-- drives the loop under `Traffic`; RespawnSeconds after it leaves the map the next one starts. Its
-- stops and the active flag go to the one onBus listener (CustomerNpcService).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local TrafficPath = require(Shared:WaitForChild("TrafficPath"))
local TrafficSim = require(Shared:WaitForChild("TrafficSim"))

type Plot = TrafficPath.Plot
type Pose = TrafficPath.Pose
type MakeCar = (Instance, string, CFrame, number) -> Model
type MakeBus = (Instance, string, CFrame) -> Model
export type BusListener = { stop: (TrafficPath.BusStop) -> (), active: (boolean) -> () }
type Record = { model: Model, kind: string, plot: Plot?, space: number?, state: string }

local TrafficService = {}

local MAX_DT = 0.2
local AMBIENT_CHECK_SECONDS = 1

local sim: any = nil
local folder: Folder? = nil
local connection: RBXScriptConnection? = nil
local makeCarFn: MakeCar? = nil
local failed = false -- a sim error turned traffic off for good (Amendment 4: sticky)
local worldRootRef: Instance? = nil
local mode = "road"
local nextN = 0
local records: { [string]: Record } = {}
local clock = 0
local lastAmbient = -math.huge
-- CM2-BUS
local makeBusFn: MakeBus? = nil
local busListener: BusListener? = nil
local busN = 0
local nextBusAt = 0
local busRuns = 0
local busActiveSent: boolean? = nil
local busStopWarned = false

local function cframeOf(pose: Pose): CFrame
	local p = Vector3.new(pose.x, pose.y, pose.z)
	return CFrame.lookAt(p, p + Vector3.new(pose.lookX, 0, pose.lookZ))
end

local function place(model: Model, pose: Pose)
	local root = model.PrimaryPart
	if root ~= nil then
		root.CFrame = cframeOf(pose) * root.PivotOffset:Inverse()
	else
		model:PivotTo(cframeOf(pose))
	end
end

local function setState(record: Record, state: string)
	if record.state ~= state then
		record.state = state
		record.model:SetAttribute("TrafficState", state)
	end
end

local function idOf(car: Model): string?
	local id = car:GetAttribute("TrafficId")
	if type(id) == "string" then
		local record = records[id]
		if record ~= nil and record.model == car then
			return id
		end
	end
	return nil
end

local function newId(): (string, number)
	nextN += 1
	return "car:" .. nextN, nextN
end

local function track(id: string, model: Model, kind: string, plot: Plot?, space: number?, state: string)
	records[id] = { model = model, kind = kind, plot = plot, space = space, state = "" }
	model:SetAttribute("TrafficId", id)
	model:SetAttribute("TrafficKind", kind)
	setState(records[id], state)
end

-- Turns traffic off: arriving or parked customer cars snap onto their pads, the rest go, the
-- Traffic folder is destroyed and the records cleared.
local function teardown()
	if connection ~= nil then
		connection:Disconnect()
		connection = nil
	end
	for id, record in records do
		local model = record.model
		local leaving = record.state == "WaitExit" or model.Name == "LeavingCar"
		if record.kind == "Customer" and not leaving and record.plot ~= nil and record.space ~= nil then
			if model.Parent ~= nil then
				pcall(function()
					model:PivotTo(cframeOf(TrafficPath.parkedPose(record.plot :: Plot, record.space :: number)))
					model:SetAttribute("TrafficState", "Parked")
				end)
			end
		else
			model:Destroy()
		end
		records[id] = nil
	end
	sim = nil
	if folder ~= nil then
		folder:Destroy()
		folder = nil
	end
end

-- CM2-BUS: the bus runs while traffic is up, Traffic.Bus.Enabled and the mode is "road".
local function busActive(): boolean
	return not failed
		and sim ~= nil
		and GameConfig.Traffic.Enabled == true
		and GameConfig.Traffic.Bus.Enabled == true
		and mode == "road"
end

-- Tells the listener when the active flag changed; an inactive bus leaves the road at once.
local function syncBus()
	local active = busActive()
	if not active then
		for id, record in records do
			if record.kind == "Bus" then
				if sim ~= nil then
					sim:remove(id)
				end
				record.model:Destroy()
				records[id] = nil
			end
		end
	end
	local listener = busListener
	if listener ~= nil and busActiveSent ~= active then
		busActiveSent = active
		local ok, err = pcall(listener.active, active)
		if not ok then
			warn("[ChristmasMarket2] BusActiveFailed " .. tostring(err))
		end
	end
end

-- A sim error: warns once and turns traffic off for good.
local function disable(reason: string)
	if not failed then
		failed = true
		warn("[ChristmasMarket2] TrafficDisabled " .. reason)
	end
	teardown()
	syncBus()
end

-- Runs `fn` against the sim; an error disables traffic and gives `fallback`.
local function guarded<T>(fallback: T, fn: () -> T): T
	if failed or sim == nil then
		return fallback
	end
	local ok, result = pcall(fn)
	if not ok then
		disable(tostring(result))
		return fallback
	end
	return result
end

local function spawnAmbient()
	local make = makeCarFn
	local parent = folder
	if make == nil or parent == nil then
		return
	end
	local alive = 0
	for _, record in records do
		if record.kind == "Ambient" then
			alive += 1
		end
	end
	if alive >= GameConfig.Traffic.AmbientCount or clock - lastAmbient < GameConfig.Traffic.AmbientSpawnSeconds then
		return
	end
	lastAmbient = clock
	local first = TrafficPath.loop().samples[1]
	local id, n = newId()
	local model = make(parent, "AmbientCar_" .. n, cframeOf(first), 1000 + n)
	if not sim:ambient(id) then
		model:Destroy()
		return
	end
	track(id, model, "Ambient", nil, nil, "Lane")
	place(model, sim:pose(id))
end

-- CM2-BUS: no live bus and its respawn time passed: a new bus at the loop start.
local function spawnBus()
	local make = makeBusFn
	local parent = folder
	if make == nil or parent == nil or not busActive() or clock < nextBusAt then
		return
	end
	for _, record in records do
		if record.kind == "Bus" then
			return
		end
	end
	busN += 1
	local id = "bus:" .. busN
	local first = TrafficPath.loop().samples[1]
	local model = make(parent, "Bus_" .. busN, cframeOf(first))
	if not sim:bus(id) then
		model:Destroy()
		return
	end
	track(id, model, "Bus", nil, nil, "Lane")
	place(model, sim:pose(id))
end

local function stopById(id: string?): TrafficPath.BusStop?
	for _, stop in TrafficPath.busStops() do
		if stop.id == id then
			return stop
		end
	end
	return nil
end

-- CM2-BUS: the listener's stop call runs in its own thread (it enters company sections, which may
-- wait), never inside the traffic tick.
local function notifyStop(stop: TrafficPath.BusStop)
	local listener = busListener
	if listener == nil then
		return
	end
	task.spawn(function()
		local ok, err = pcall(listener.stop, stop)
		if not ok and not busStopWarned then
			busStopWarned = true
			warn("[ChristmasMarket2] BusStopFailed " .. tostring(err))
		end
	end)
end

local function tick(dt: number)
	-- Models removed by others leave the sim; waiting leavers move under Traffic.
	for id, record in records do
		if record.model.Parent == nil then
			sim:remove(id)
			records[id] = nil
		end
	end
	local events = sim:step(dt)
	for _, event in events do
		local record = records[event.id]
		if record ~= nil then
			if event.kind == "Despawn" then
				if record.kind == "Bus" then
					nextBusAt = clock + GameConfig.Traffic.Bus.RespawnSeconds
					if not event.fallback then
						busRuns += 1
					end
				end
				record.model:Destroy()
				records[event.id] = nil
			elseif event.kind == "BusStop" then
				record.model:SetAttribute("BusStop", event.stop)
				local stop = stopById(event.stop)
				if stop ~= nil then
					notifyStop(stop)
				end
			elseif event.kind == "BusLeave" then
				record.model:SetAttribute("BusStop", nil)
			elseif event.kind == "Parked" then
				local pose = sim:pose(event.id)
				if pose ~= nil then
					place(record.model, pose)
				end
				setState(record, "Parked")
			end
		end
	end
	for _, entry in sim:snapshot() do
		local record = records[entry.id]
		if record ~= nil then
			setState(record, entry.state)
			if entry.state == "Lane" then
				place(record.model, sim:pose(entry.id))
			elseif entry.state == "WaitExit" and folder ~= nil and record.model.Parent ~= folder then
				record.model.Parent = folder
			end
		end
	end
end

-- Traffic on: the Traffic folder, a new sim and the Heartbeat driver.
local function bringUp(worldRoot: Instance)
	local existing = worldRoot:FindFirstChild("Traffic")
	if existing ~= nil and existing:IsA("Folder") then
		folder = existing
	else
		local created = Instance.new("Folder")
		created.Name = "Traffic"
		created.Parent = worldRoot
		folder = created
	end
	sim = TrafficSim.new()
	local accumulated = 0
	local sinceAmbient = 0
	connection = RunService.Heartbeat:Connect(function(dt: number)
		accumulated += dt
		if accumulated < GameConfig.Traffic.TickSeconds then
			return
		end
		local step = math.min(accumulated, MAX_DT)
		accumulated = 0
		clock += step
		sinceAmbient += step
		guarded(nil, function()
			if sinceAmbient >= AMBIENT_CHECK_SECONDS then
				sinceAmbient = 0
				spawnAmbient()
				spawnBus()
			end
			tick(step)
			return nil
		end)
	end)
end

-- Remembers `worldRoot`, `makeCar(parent, name, pose, n)` (builds an ambient car) and the optional
-- `makeBus(parent, name, pose)` (CM2-BUS) and starts traffic when Traffic.Enabled; off: no folder,
-- no connection (customer cars keep the old drive).
function TrafficService.start(worldRoot: Instance, makeCar: MakeCar, makeBus: MakeBus?)
	worldRootRef = worldRoot
	makeCarFn = makeCar
	makeBusFn = makeBus
	if GameConfig.Traffic.Enabled == true then
		TrafficService.setEnabled(true)
	end
end

-- CM2-BUS: the one bus listener; it hears active(current) at once, then every change, and
-- stop(busStop) each time the bus dwells at a stop.
function TrafficService.onBus(listener: BusListener)
	busListener = listener
	busActiveSent = nil
	syncBus()
end

-- Amendment 4: turns traffic on (folder, new sim, connection) or off (teardown) at runtime. False
-- only after a sim error (sticky) or before start.
function TrafficService.setEnabled(on: boolean): boolean
	if not on then
		teardown()
		syncBus()
		return true
	end
	if failed or worldRootRef == nil then
		return false
	end
	if connection == nil then
		bringUp(worldRootRef :: Instance)
	end
	syncBus()
	return true
end

-- A customer car drives in from the spawn to `space`; false when traffic refuses it.
function TrafficService.arrive(car: Model, plot: Plot, space: number): boolean
	return guarded(false, function()
		local id = newId()
		if not sim:arrive(id, plot, space, mode == "direct") then
			return false
		end
		track(id, car, "Customer", plot, space, "Lane")
		place(car, sim:pose(id))
		return true
	end)
end

-- A customer car standing on its pad already (built in place).
function TrafficService.parked(car: Model, plot: Plot, space: number)
	guarded(nil, function()
		local id = idOf(car) or newId()
		sim:parked(id, plot, space)
		track(id, car, "Customer", plot, space, "Parked")
		return nil
	end)
end

-- The car backs out and drives off the map; an unknown car (or traffic off) is destroyed.
function TrafficService.depart(car: Model)
	local id = idOf(car)
	local departed = false
	if id ~= nil then
		local known: string = id
		departed = guarded(false, function()
			return sim:depart(known)
		end)
		-- Amendment 4: a leaver moves under Traffic at once (no LeavingCar stays in CustomerOrders).
		if departed and folder ~= nil and car.Parent ~= nil then
			car.Parent = folder
		end
	end
	if not departed then
		car:Destroy()
	end
end

function TrafficService.isParked(car: Model): boolean
	local id = idOf(car)
	if id == nil then
		return true
	end
	return guarded(true, function()
		return sim:isParked(id)
	end)
end

-- Puts a driving-in car on its pad at once.
function TrafficService.forcePark(car: Model): boolean
	local id = idOf(car)
	if id == nil then
		return true
	end
	return guarded(true, function()
		local ok = sim:forcePark(id)
		local pose = sim:pose(id)
		local record = records[id]
		if ok and pose ~= nil and record ~= nil then
			place(car, pose)
			setState(record, "Parked")
		end
		return ok
	end)
end

function TrafficService.padFree(plotId: string, space: number): boolean
	return guarded(true, function()
		return sim:padFree(plotId, space)
	end)
end

-- "road" (from the spawn) or "direct" (from just before the turn); playtests use direct.
function TrafficService.setMode(value: string): boolean
	if value ~= "road" and value ~= "direct" then
		return false
	end
	mode = value
	syncBus()
	return true
end

function TrafficService.snapshot(): { any }
	return guarded({}, function()
		return sim:snapshot()
	end)
end

-- CM2-BUS: the sim stats plus `busRuns` (buses that drove the whole loop).
function TrafficService.stats(): any
	local stats = guarded(
		{ moving = 0, parked = 0, ambient = 0, fallbacks = 0, maxMoving = 0, buses = 0, busStops = 0 },
		function()
			return sim:stats()
		end
	)
	stats.busRuns = busRuns
	return stats
end

return TrafficService
