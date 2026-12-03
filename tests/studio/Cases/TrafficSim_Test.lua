--!strict
-- CM2-TRAFFIC: road traffic kinematics and right of way (shared/TrafficSim.lua), headless with dt 1/30.
-- Every sim passes Enabled = true, so the tests run with either value of GameConfig.Traffic.Enabled.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local MapLayout = require(Shared:WaitForChild("MapLayout"))
	local TrafficPath = require(Shared:WaitForChild("TrafficPath"))
	local TrafficSim = require(Shared:WaitForChild("TrafficSim"))
	local expect = t.expect

	local Traffic = GameConfig.Traffic
	local DT = 1 / 30
	local MIN_SPACING = 8.99

	local function plotOf(index: number): any
		local spot = MapLayout.PLOTS[index]
		return {
			id = string.format("Plot_%02d", index),
			cx = spot.x,
			cz = spot.z,
			facing = spot.facing,
			padY = 0.82,
		}
	end

	local function near(a: number, b: number, tolerance: number?): boolean
		return math.abs(a - b) <= (tolerance or 1e-6)
	end

	local function atPose(pose: any, want: any): boolean
		return near(pose.x, want.x) and near(pose.y, want.y) and near(pose.z, want.z)
	end

	-- Every pair of cars not both on a pad stays MIN_SPACING apart.
	local function checkSpacing(sim: any, label: string)
		local cars = sim:snapshot()
		for i = 1, #cars do
			for j = i + 1, #cars do
				local a, b = cars[i], cars[j]
				local aParked = a.state ~= "Lane"
				local bParked = b.state ~= "Lane"
				if not (aParked and bParked) then
					local distance = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
					if distance < MIN_SPACING then
						error(string.format("%s: %s and %s only %.3f apart", label, a.id, b.id, distance))
					end
				end
			end
		end
	end

	t.test("a free-road arrival parks within 22 s", function()
		for index = 1, #MapLayout.PLOTS do
			local plot = plotOf(index)
			for space = 1, #GameConfig.Placement.CarPark.X do
				local sim = TrafficSim.new({ Enabled = true })
				expect.truthy(sim:arrive("car:1", plot, space))
				local parkedAt: number? = nil
				local elapsed = 0
				while parkedAt == nil and elapsed < 22 do
					elapsed += DT
					for _, event in sim:step(DT) do
						expect.equal(event.id, "car:1")
						expect.equal(event.kind, "Parked")
						expect.equal(event.fallback, false)
						parkedAt = elapsed
					end
				end
				if parkedAt == nil then
					error(string.format("%s space %d not parked within 22 s", plot.id, space))
				end
				expect.truthy(atPose(sim:pose("car:1"), TrafficPath.parkedPose(plot, space)))
				expect.equal(sim:stats().fallbacks, 0)
			end
		end
	end)

	t.test("a busy road keeps spacing and drains", function()
		local sim = TrafficSim.new({ Enabled = true })
		type Plan = { id: string, plot: any, space: number, at: number }
		local arrivals: { Plan } = {}
		for index = 1, #MapLayout.PLOTS do
			for space = 1, 4 do
				table.insert(arrivals, {
					id = string.format("p%d:%d", index, space),
					plot = plotOf(index),
					space = space,
					-- Amendment 3: the design burst, t = 6 S (k - 1) + S (i - 1), S = LoadSpawnSeconds.
					at = 6 * Traffic.LoadSpawnSeconds * (space - 1) + Traffic.LoadSpawnSeconds * (index - 1),
				})
			end
		end
		local spawnedAt: { [string]: number } = {}
		local parkedAt: { [string]: number } = {}
		local departAt: { [string]: number } = {}
		local despawned: { [string]: boolean } = {}
		local lastPose: { [string]: any } = {}
		local ambientNext, ambients = 0, 0
		local clock = 0
		local endX, endZ = Traffic.SpawnX, -Traffic.LaneZ
		for _ = 1, math.floor(300 / DT) do
			clock += DT
			-- Ambient k is due at 8 (k - 1) s; refused (moving cap headroom) it retries, as TrafficService does.
			if ambients < 4 and clock >= ambientNext and sim:ambient("amb:" .. ambients + 1) then
				ambients += 1
				ambientNext += 8
				spawnedAt["amb:" .. ambients] = clock
			end
			for _, plan in arrivals do
				if spawnedAt[plan.id] == nil and clock >= plan.at then
					if not sim:arrive(plan.id, plan.plot, plan.space) then
						error("arrive refused " .. plan.id)
					end
					spawnedAt[plan.id] = clock
				end
				if departAt[plan.id] ~= nil and clock >= departAt[plan.id] then
					departAt[plan.id] = nil
					expect.truthy(sim:depart(plan.id))
				end
			end
			for _, entry in sim:snapshot() do
				lastPose[entry.id] = entry
			end
			for _, event in sim:step(DT) do
				if event.fallback then
					error(string.format("%s %s fallback at %.2f", event.id, event.kind, clock))
				end
				if event.kind == "Parked" then
					parkedAt[event.id] = clock
					departAt[event.id] = clock + 20
					if clock - spawnedAt[event.id] > GameConfig.Customers.Npc.CarArriveCapSeconds then
						error(string.format("%s parked %.2f s after its spawn", event.id, clock - spawnedAt[event.id]))
					end
				else
					despawned[event.id] = true
					local last = lastPose[event.id]
					local reach = Traffic.CruiseSpeed * DT + 0.01
					if math.sqrt((last.x - endX) ^ 2 + (last.z - endZ) ^ 2) > reach then
						error(string.format("%s despawned at (%.2f, %.2f)", event.id, last.x, last.z))
					end
				end
			end
			checkSpacing(sim, string.format("t=%.2f", clock))
			expect.truthy(sim:stats().moving <= Traffic.MaxMovingCars)
		end
		for _, plan in arrivals do
			if parkedAt[plan.id] == nil then
				error(plan.id .. " never parked")
			end
			if not despawned[plan.id] then
				error(plan.id .. " did not drive off within 300 s")
			end
		end
		for k = 1, 4 do
			if not despawned["amb:" .. k] then
				error("amb:" .. k .. " did not finish its loop")
			end
		end
		expect.equal(sim:stats().fallbacks, 0)
		expect.equal(#sim:snapshot(), 0)
	end)

	-- CM2-TRAFFIC Amendment 4: every car of every pad departs at once (step 73, the trafficLoad drain).
	t.test("a burst departure drains", function()
		local sim = TrafficSim.new({ Enabled = true })
		local ids: { string } = {}
		for index = 1, #MapLayout.PLOTS do
			for space = 1, 4 do
				local id = string.format("p%d:%d", index, space)
				sim:parked(id, plotOf(index), space)
				table.insert(ids, id)
			end
		end
		sim:step(0)
		for _, id in ids do
			expect.truthy(sim:depart(id))
		end
		local despawned: { [string]: boolean } = {}
		local lastPose: { [string]: any } = {}
		local ambients, ambientNext, clock = 0, 0, 0
		local endX, endZ = Traffic.SpawnX, -Traffic.LaneZ
		for _ = 1, math.floor(240 / DT) do
			clock += DT
			if ambients < 4 and clock >= ambientNext and sim:ambient("amb:" .. ambients + 1) then
				ambients += 1
				ambientNext += 8
			end
			for _, entry in sim:snapshot() do
				lastPose[entry.id] = entry
			end
			for _, event in sim:step(DT) do
				if event.kind == "Despawn" then
					if event.fallback then
						local log = sim:stats().fallbackLog
						local last = log[#log]
						error(string.format("%s fallback %s at %.2f", event.id, last and last.reason or "?", clock))
					end
					despawned[event.id] = true
					local last = lastPose[event.id]
					local reach = Traffic.CruiseSpeed * DT + 0.01
					if math.sqrt((last.x - endX) ^ 2 + (last.z - endZ) ^ 2) > reach then
						error(string.format("%s despawned at (%.2f, %.2f)", event.id, last.x, last.z))
					end
				end
			end
			checkSpacing(sim, string.format("t=%.2f", clock))
		end
		for _, id in ids do
			if not despawned[id] then
				error(id .. " did not drive off within 240 s")
			end
		end
		expect.equal(sim:stats().fallbacks, 0)
	end)

	t.test("a left turn yields to oncoming traffic", function()
		local sim = TrafficSim.new({ Enabled = true })
		local plot = plotOf(2)
		local leg = TrafficPath.arrival(plot, 1)
		expect.equal(leg.kind, "Left")
		local tx = plot.cx + GameConfig.Placement.CarPark.X[1] - Traffic.LeftTurnRadius
		expect.truthy(sim:arrive("car:1", plot, 1, true))
		local elapsed = 0
		while (sim:pose("car:1") :: any).x < tx - 1e-6 and elapsed < 10 do
			elapsed += DT
			sim:step(DT)
		end
		expect.truthy(near((sim:pose("car:1") :: any).x, tx))
		local sigmaCross = leg.sigmaCross :: number
		expect.truthy(sim:ambientAtForTest("amb:1", sigmaCross - 50))
		local waited, parked = 0, false
		while not parked and elapsed < 40 do
			elapsed += DT
			for _, event in sim:step(DT) do
				if event.id == "car:1" and event.kind == "Parked" then
					parked = true
				end
			end
			checkSpacing(sim, string.format("t=%.2f", elapsed))
			local car = sim:pose("car:1") :: any
			local ambient = sim:pose("amb:1")
			if near(car.x, tx) and near(car.z, plot.cz + plot.facing * 80) then
				waited += 1
			elseif ambient ~= nil then
				expect.truthy(TrafficPath.sigmaW(ambient.x) > sigmaCross + Traffic.CarLength + Traffic.Gap)
			end
		end
		expect.truthy(parked)
		expect.truthy(waited > 0)
		expect.equal(sim:stats().fallbacks, 0)
	end)

	t.test("blocked waits fall back", function()
		local sim = TrafficSim.new({ Enabled = true })
		local plot = plotOf(5)
		sim:parked("A", plot, 1)
		expect.truthy(sim:depart("A"))
		sim:holdDrivewayForTest(plot.id, true)
		expect.truthy(sim:arrive("B", plot, 1, true))
		local aGone: number?, bParked: number? = nil, nil
		local elapsed = 0
		while elapsed < 22 and bParked == nil do
			elapsed += DT
			for _, event in sim:step(DT) do
				if event.id == "A" and event.kind == "Despawn" then
					aGone = elapsed
				elseif event.id == "B" and event.kind == "Parked" then
					bParked = elapsed
				end
			end
		end
		expect.truthy(aGone ~= nil and (aGone :: number) <= 10.5)
		expect.truthy(bParked ~= nil and (bParked :: number) <= 22)
		expect.truthy(atPose(sim:pose("B"), TrafficPath.parkedPose(plot, 1)))
		expect.equal(sim:stats().fallbacks, 2)
	end)

	t.test("the moving cap refuses arrivals", function()
		local sim = TrafficSim.new({ Enabled = true, MaxMovingCars = 2 })
		expect.truthy(sim:arrive("car:1", plotOf(1), 1))
		expect.truthy(sim:arrive("car:2", plotOf(4), 1))
		expect.falsy(sim:arrive("car:3", plotOf(2), 1))
		expect.falsy(sim:ambient("amb:1"))
	end)
end
