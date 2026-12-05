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
				local sim = TrafficSim.new({ Enabled = true, Bus = { Enabled = true } })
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
		local sim = TrafficSim.new({ Enabled = true, Bus = { Enabled = true } })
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
		local sim = TrafficSim.new({ Enabled = true, Bus = { Enabled = true } })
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
		local sim = TrafficSim.new({ Enabled = true, Bus = { Enabled = true } })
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
		local sim = TrafficSim.new({ Enabled = true, Bus = { Enabled = true } })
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
		local sim = TrafficSim.new({ Enabled = true, MaxMovingCars = 2, Bus = { Enabled = true } })
		expect.truthy(sim:arrive("car:1", plotOf(1), 1))
		expect.truthy(sim:arrive("car:2", plotOf(4), 1))
		expect.falsy(sim:arrive("car:3", plotOf(2), 1))
		expect.falsy(sim:ambient("amb:1"))
	end)

	-- CM2-BUS ------------------------------------------------------------------------------------
	local Bus = Traffic.Bus
	local BUS_ON = { Enabled = true, Bus = { Enabled = true } }

	local function stopNamed(id: string): any
		for _, stop in TrafficPath.busStops() do
			if stop.id == id then
				return stop
			end
		end
		error("no bus stop " .. id)
	end

	-- Separating-axis test of two rectangles (corner lists): true when they overlap by more than `slack`.
	local function overlap(a: { any }, b: { any }, slack: number): boolean
		for _, poly in { a, b } do
			for index = 1, 2 do
				local p, q = poly[index], poly[index + 1]
				local ax, az = q.x - p.x, q.z - p.z
				local norm = math.sqrt(ax * ax + az * az)
				ax, az = ax / norm, az / norm
				local minA, maxA, minB, maxB = math.huge, -math.huge, math.huge, -math.huge
				for _, c in a do
					local d = c.x * ax + c.z * az
					minA, maxA = math.min(minA, d), math.max(maxA, d)
				end
				for _, c in b do
					local d = c.x * ax + c.z * az
					minB, maxB = math.min(minB, d), math.max(maxB, d)
				end
				if maxA - minB <= slack or maxB - minA <= slack then
					return false
				end
			end
		end
		return true
	end

	-- Consecutive vehicles on the loop keep (length a + length b) / 2 + Gap; the bus rectangle never
	-- overlaps a car's.
	local function checkBusSpacing(sim: any, clock: number)
		local onLoop = {}
		for _, car in pairs(sim._cars) do
			if car.sigma ~= nil and (car.state == "Lane" or car.state == "Dwell") then
				table.insert(onLoop, car)
			end
		end
		table.sort(onLoop, function(a, b)
			return a.sigma < b.sigma
		end)
		for index = 2, #onLoop do
			local a, b = onLoop[index - 1], onLoop[index]
			local sep = (a.length + b.length) / 2 + Traffic.Gap
			if b.sigma - a.sigma < sep - 0.01 then
				error(
					string.format("t=%.2f: %s and %s only %.3f apart on the loop", clock, a.id, b.id, b.sigma - a.sigma)
				)
			end
		end
		for _, bus in pairs(sim._cars) do
			if bus.kind == "Bus" then
				local busRect = TrafficPath.corners(sim:pose(bus.id) :: any, Bus.Length, Bus.HalfWidth)
				for id, car in pairs(sim._cars) do
					if car.kind ~= "Bus" and overlap(busRect, TrafficPath.corners(sim:pose(id) :: any), 0.01) then
						error(string.format("t=%.2f: the bus overlaps %s", clock, id))
					end
				end
			end
		end
	end

	t.test("the bus stops at both stops and leaves the map", function()
		local sim = TrafficSim.new(BUS_ON)
		expect.truthy(sim:bus("bus:1"))
		local stopE, stopW = stopNamed("E"), stopNamed("W")
		local seen: { [string]: number } = {}
		local clock = 0
		local despawnedAt: number? = nil
		local lastPose: any = nil
		while despawnedAt == nil and clock < 120 do
			clock += DT
			lastPose = sim:pose("bus:1") or lastPose
			for _, event in sim:step(DT) do
				expect.equal(event.id, "bus:1")
				expect.equal(event.fallback, false)
				if event.kind == "BusStop" then
					local pose = sim:pose("bus:1") :: any
					local stop = if event.stop == "E" then stopE else stopW
					expect.truthy(near(pose.x, stop.x, 0.05) and near(pose.z, stop.z, 0.05))
					seen["stop" .. tostring(event.stop)] = clock
				elseif event.kind == "BusLeave" then
					seen["leave" .. tostring(event.stop)] = clock
				elseif event.kind == "Despawn" then
					despawnedAt = clock
				end
			end
		end
		expect.truthy(near(stopE.x, 176) and near(stopE.z, 5))
		expect.truthy(near(stopW.x, -176) and near(stopW.z, -5))
		for _, id in { "E", "W" } do
			local stopped, left = seen["stop" .. id], seen["leave" .. id]
			if stopped == nil or left == nil then
				error("the bus did not stop and leave at " .. id)
			end
			expect.truthy(math.abs((left :: number) - (stopped :: number) - Bus.DwellSeconds) <= DT + 1e-6)
		end
		expect.truthy((seen.stopE :: number) < (seen.stopW :: number))
		if despawnedAt == nil then
			error("the bus did not leave the map within 120 s")
		end
		expect.truthy(near(lastPose.x, Traffic.SpawnX, Traffic.CruiseSpeed * DT + 0.01))
		expect.truthy(near(lastPose.z, -Traffic.LaneZ, 0.01))
		expect.equal(sim:stats().fallbacks, 0)
		expect.equal(sim:stats().busStops, 2)
	end)

	t.test("a busy road with the bus keeps spacing and drains", function()
		local sim = TrafficSim.new(BUS_ON)
		type Plan = { id: string, plot: any, space: number, at: number }
		local arrivals: { Plan } = {}
		for index = 1, #MapLayout.PLOTS do
			for space = 1, 4 do
				table.insert(arrivals, {
					id = string.format("p%d:%d", index, space),
					plot = plotOf(index),
					space = space,
					at = 6 * Traffic.LoadSpawnSeconds * (space - 1) + Traffic.LoadSpawnSeconds * (index - 1),
				})
			end
		end
		local spawnedAt: { [string]: number } = {}
		local parkedAt: { [string]: number } = {}
		local departAt: { [string]: number } = {}
		local despawned: { [string]: boolean } = {}
		local ambientNext, ambients = 0, 0
		local busNext: number? = 0
		local buses, busRuns = 0, 0
		local clock = 0
		for _ = 1, math.floor(300 / DT) do
			clock += DT
			if ambients < 4 and clock >= ambientNext and sim:ambient("amb:" .. ambients + 1) then
				ambients += 1
				ambientNext += 8
			end
			-- The bus at t 0 and 5 s after each Despawn; refused, it retries each tick.
			if busNext ~= nil and clock >= (busNext :: number) and sim:bus("bus:" .. buses + 1) then
				buses += 1
				busNext = nil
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
				elseif event.kind == "Despawn" then
					despawned[event.id] = true
					if string.sub(event.id, 1, 4) == "bus:" then
						busRuns += 1
						busNext = clock + Bus.RespawnSeconds
					end
				end
			end
			checkBusSpacing(sim, clock)
		end
		for _, plan in arrivals do
			if parkedAt[plan.id] == nil then
				error(plan.id .. " never parked")
			end
			if not despawned[plan.id] then
				error(plan.id .. " did not drive off within 300 s")
			end
		end
		expect.truthy(busRuns >= 2)
		expect.equal(sim:stats().fallbacks, 0)
	end)

	t.test("the bus switch off adds nothing", function()
		local sim = TrafficSim.new({ Enabled = true, Bus = { Enabled = false } })
		expect.falsy(sim:bus("bus:1"))
		expect.equal(sim:stats().buses, 0)
	end)

	-- CM2-BUS Amendment 1 ------------------------------------------------------------------------
	local function fallbackText(log: { any }): string
		local parts = {}
		for _, entry in log do
			table.insert(
				parts,
				string.format(
					"%s:%s:%s@%s/%s t=%.1f bus=%s/%s",
					tostring(entry.reason),
					tostring(entry.kind),
					tostring(entry.id),
					tostring(entry.plotId),
					tostring(entry.space),
					entry.t,
					entry.busState or "-",
					if entry.busLeftAgo ~= nil then string.format("%.1f", entry.busLeftAgo) else "-"
				)
			)
		end
		return table.concat(parts, " ")
	end

	t.test("a dwelling bus pauses the wait timers", function()
		local sim = TrafficSim.new(BUS_ON)
		expect.truthy(sim:bus("bus:1"))
		local clock = 0
		local atW = false
		while not atW and clock < 120 do
			clock += DT
			for _, event in sim:step(DT) do
				if event.kind == "BusStop" and event.stop == "W" then
					atW = true
				end
			end
		end
		if not atW then
			error("the bus did not reach stop W within 120 s")
		end
		local plot = plotOf(1)
		sim:parked("A", plot, 3)
		sim:holdDrivewayForTest(plot.id, true)
		expect.truthy(sim:depart("A"))
		local departedAt = clock
		local goneAt: number? = nil
		while goneAt == nil and clock < departedAt + 40 do
			clock += DT
			for _, event in sim:step(DT) do
				if event.id == "A" and event.kind == "Despawn" then
					goneAt = clock
				end
			end
		end
		if goneAt == nil then
			error("A did not despawn within 40 s")
		end
		local waited = (goneAt :: number) - departedAt
		if math.abs(waited - (Bus.DwellSeconds + Traffic.GrantTimeoutSeconds)) > 0.2 then
			error(string.format("A despawned %.2f s after depart", waited))
		end
		local log = sim:stats().fallbackLog
		expect.equal(#log, 1)
		local entry = log[1]
		expect.equal(entry.id, "A")
		expect.equal(entry.reason, "WaitExit")
		expect.equal(entry.kind, "Customer")
		expect.equal(entry.busState, nil)
		expect.truthy(entry.busLeftAgo ~= nil and math.abs((entry.busLeftAgo :: number) - 10) <= 0.2)
	end)

	-- The trafficLoad schedule (StudioTestService): one arrival per LoadSpawnSeconds for 60 s, plots
	-- round-robin on the lowest free space (a full plot skips its turn), each car departs 20 s after it
	-- parks; then at most 120 s to drain. Ambient cars as TrafficService (AmbientCount alive, one per
	-- AmbientSpawnSeconds); the bus first at `phase`, then RespawnSeconds after each Despawn.
	t.test("the bus under the trafficLoad schedule causes no fallback", function()
		local plotIds = GameConfig.PersonalPlotIds
		local maxPerPlot = GameConfig.Customers.Npc.MaxPerPlot
		for _, phase in { 0, 4, 8, 12, 16, 20 } do
			local sim = TrafficSim.new(BUS_ON)
			local loadIds: { string } = {}
			local despawned: { [string]: boolean } = {}
			local departAt: { [string]: number } = {}
			local ambientAlive: { [string]: boolean } = {}
			local ambients, lastAmbient = 0, -math.huge
			local busNext: number? = phase
			local buses = 0
			local nextSpawn, turn, n = 0, 0, 0
			local clock = 0
			local function failWith(message: string)
				error(
					string.format(
						"phase %d t=%.2f: %s; fallbacks %s",
						phase,
						clock,
						message,
						fallbackText(sim:stats().fallbackLog)
					)
				)
			end
			local loadEnd = 60
			local drainEnd = loadEnd + 120
			local drained = false
			while clock < drainEnd and not drained do
				clock += DT
				if clock < loadEnd and clock >= nextSpawn then
					nextSpawn += Traffic.LoadSpawnSeconds
					turn += 1
					local plotIndex = (turn - 1) % #plotIds + 1
					for space = 1, maxPerPlot do
						if sim:padFree(plotIds[plotIndex], space) then
							n += 1
							local id = "load:" .. n
							if not sim:arrive(id, plotOf(plotIndex), space) then
								failWith("arrive refused " .. id)
							end
							table.insert(loadIds, id)
							break
						end
					end
				end
				local alive = 0
				for _ in ambientAlive do
					alive += 1
				end
				if alive < Traffic.AmbientCount and clock - lastAmbient >= Traffic.AmbientSpawnSeconds then
					lastAmbient = clock
					if sim:ambient("amb:" .. ambients + 1) then
						ambients += 1
						ambientAlive["amb:" .. ambients] = true
					end
				end
				if busNext ~= nil and clock >= (busNext :: number) and sim:bus("bus:" .. buses + 1) then
					buses += 1
					busNext = nil
				end
				for _, id in loadIds do
					if departAt[id] ~= nil and clock >= departAt[id] then
						departAt[id] = nil
						expect.truthy(sim:depart(id))
					end
				end
				for _, event in sim:step(DT) do
					if event.fallback then
						failWith(string.format("%s %s fallback", event.id, event.kind))
					end
					if event.kind == "Parked" then
						departAt[event.id] = clock + 20
					elseif event.kind == "Despawn" then
						despawned[event.id] = true
						ambientAlive[event.id] = nil
						if string.sub(event.id, 1, 4) == "bus:" then
							busNext = clock + Bus.RespawnSeconds
						end
					end
				end
				checkBusSpacing(sim, clock)
				if clock >= loadEnd then
					drained = true
					for _, id in loadIds do
						if not despawned[id] then
							drained = false
							break
						end
					end
				end
			end
			if sim:stats().fallbacks ~= 0 then
				failWith("fallbacks")
			end
			for _, id in loadIds do
				if not despawned[id] then
					failWith(id .. " did not drive off within the drain")
				end
			end
			expect.truthy(#loadIds > 0)
		end
	end)
end
