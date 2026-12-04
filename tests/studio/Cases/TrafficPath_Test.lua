--!strict
-- CM2-TRAFFIC: the road traffic geometry (shared/TrafficPath.lua): the loop, the legs into and out of
-- every parking space, their clearance from the map, the car park and the walk area.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local LotArt = require(Shared:WaitForChild("LotArt"))
	local MapLayout = require(Shared:WaitForChild("MapLayout"))
	local ParkingArt = require(Shared:WaitForChild("ParkingArt"))
	local Progression = require(Shared:WaitForChild("Progression"))
	local TrafficPath = require(Shared:WaitForChild("TrafficPath"))
	local expect = t.expect

	local Traffic = GameConfig.Traffic
	local CarPark = GameConfig.Placement.CarPark
	local GROW = 0.3
	local EDGE_STEP = 0.5

	type Box = { minX: number, maxX: number, minZ: number, maxZ: number }

	local function plots(): { any }
		local list = {}
		for index, spot in ipairs(MapLayout.PLOTS) do
			table.insert(list, {
				id = string.format("Plot_%02d", index),
				cx = spot.x,
				cz = spot.z,
				facing = spot.facing,
				padY = 0.82,
				index = index,
			})
		end
		return list
	end

	local function keepOutBox(id: string): Box
		for _, box in ipairs(MapLayout.keepOut()) do
			if box.id == id then
				return box
			end
		end
		error("no keep-out box " .. id)
	end

	local function surfaceBox(id: string): Box
		for _, top in ipairs(MapLayout.surfaceTops()) do
			if top.id == id then
				return top
			end
		end
		error("no surface " .. id)
	end

	local function inside(p: { x: number, z: number }, box: Box, grow: number): boolean
		return p.x >= box.minX - grow and p.x <= box.maxX + grow and p.z >= box.minZ - grow and p.z <= box.maxZ + grow
	end

	-- A point inside the vehicle rectangle at `pose` (default the car; CM2-BUS: `size` {length,
	-- halfWidth}), grown by `grow`.
	local function insideCar(p: { x: number, z: number }, pose: any, grow: number, size: any?): boolean
		local length = math.sqrt(pose.lookX * pose.lookX + pose.lookZ * pose.lookZ)
		local fx, fz = pose.lookX / length, pose.lookZ / length
		local dx, dz = p.x - pose.x, p.z - pose.z
		local along = dx * fx + dz * fz
		local side = -dx * fz + dz * fx
		local half = if size then size.length / 2 else Traffic.CarLength / 2
		local halfWidth = if size then size.halfWidth else Traffic.CarHalfWidth
		return math.abs(along) <= half + grow and math.abs(side) <= halfWidth + grow
	end

	-- The vehicle rectangle's corners and its boundary points every EDGE_STEP.
	local function boundary(pose: any, size: any?): { { x: number, z: number } }
		local corners = if size
			then TrafficPath.corners(pose, size.length, size.halfWidth)
			else TrafficPath.corners(pose)
		local points = {}
		for index = 1, 4 do
			local a, b = corners[index], corners[index % 4 + 1]
			local length = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
			local n = math.max(1, math.ceil(length / EDGE_STEP))
			for k = 0, n - 1 do
				table.insert(points, { x = a.x + (b.x - a.x) * k / n, z = a.z + (b.z - a.z) * k / n })
			end
		end
		return points
	end

	-- "Clear": no box corner or centre inside the grown car and no car boundary point inside the grown box.
	local function clear(pose: any, box: Box, size: any?): boolean
		local probes = {
			{ x = box.minX, z = box.minZ },
			{ x = box.maxX, z = box.minZ },
			{ x = box.maxX, z = box.maxZ },
			{ x = box.minX, z = box.maxZ },
			{ x = (box.minX + box.maxX) / 2, z = (box.minZ + box.maxZ) / 2 },
		}
		for _, p in probes do
			if insideCar(p, pose, GROW, size) then
				return false
			end
		end
		for _, p in boundary(pose, size) do
			if inside(p, box, GROW) then
				return false
			end
		end
		return true
	end

	-- The map piece footprints minus CoveredBridge (the road runs through it) and VillageTree: its
	-- square footprint (29.89) overstates the round tree; the ring's 20.1-stud check covers it.
	local pieceBoxes: { any }? = nil
	local function mapBoxes(): { any }
		if pieceBoxes == nil then
			local list = {}
			for _, piece in ipairs(MapLayout.pieces()) do
				if piece.id ~= "CoveredBridge" and piece.id ~= "VillageTree" then
					table.insert(list, MapLayout.footprint(piece))
				end
			end
			pieceBoxes = list
		end
		return pieceBoxes :: any
	end

	local REACH = 6
	local function clearOf(pose: any, boxes: { any }, size: any?): string?
		local reach = if size then size.length / 2 + size.halfWidth else REACH
		for _, box in boxes do
			if
				pose.x >= box.minX - reach
				and pose.x <= box.maxX + reach
				and pose.z >= box.minZ - reach
				and pose.z <= box.maxZ + reach
				and not clear(pose, box, size)
			then
				return tostring(box.id)
			end
		end
		return nil
	end

	-- A lot-frame box of `plot` in the world.
	local function toWorld(plot: any, box: any): any
		local z1, z2 = plot.cz + plot.facing * box.minZ, plot.cz + plot.facing * box.maxZ
		return {
			id = box.id,
			minX = plot.cx + box.minX,
			maxX = plot.cx + box.maxX,
			minZ = math.min(z1, z2),
			maxZ = math.max(z1, z2),
		}
	end

	local function near(a: number, b: number, tolerance: number?): boolean
		return math.abs(a - b) <= (tolerance or 1e-6)
	end

	local function samePose(sample: any, pose: any)
		expect.truthy(near(sample.x, pose.x) and near(sample.y, pose.y) and near(sample.z, pose.z))
		expect.truthy(near(sample.lookX, pose.lookX) and near(sample.lookZ, pose.lookZ))
	end

	-- Every leg of every plot and space: {plot, space, samples, kind}.
	local function legs(): { any }
		local list = {}
		for _, plot in plots() do
			for space = 1, #CarPark.X do
				table.insert(list, { plot = plot, space = space, samples = TrafficPath.arrival(plot, space).samples })
				table.insert(list, { plot = plot, space = space, samples = TrafficPath.exit(plot, space).samples })
			end
		end
		return list
	end

	t.test("the loop runs entry, ring, exit on the road", function()
		local loop = TrafficPath.loop()
		local samples = loop.samples
		local first, last = samples[1], samples[#samples]
		expect.truthy(near(first.x, Traffic.SpawnX) and near(first.z, Traffic.LaneZ))
		expect.truthy(near(first.lookX, 1) and near(first.lookZ, 0))
		expect.truthy(near(last.x, Traffic.SpawnX) and near(last.z, -Traffic.LaneZ))
		expect.truthy(near(last.lookX, -1) and near(last.lookZ, 0))
		expect.truthy(math.abs(loop.length - 1501.8) <= 0.5)
		expect.truthy(near(last.sigma :: number, loop.length))
		local road, approach, square = keepOutBox("Road"), surfaceBox("ApproachRoad"), surfaceBox("Square")
		local bridge = { minX = -246, maxX = -190, minZ = -8, maxZ = 8 }
		local boxes = mapBoxes()
		for index, sample in samples do
			local onRoad = inside(sample, road, 0)
				or inside(sample, approach, 0)
				or inside(sample, square, 0)
				or inside(sample, bridge, 0)
			if not onRoad then
				error(string.format("loop sample %d (%.2f, %.2f) is off the road", index, sample.x, sample.z))
			end
			local hit = clearOf(sample, boxes)
			if hit ~= nil then
				error(string.format("loop sample %d (%.2f, %.2f) hits %s", index, sample.x, sample.z, hit))
			end
			local dx, dz = sample.x - Traffic.RingCenterX, sample.z
			expect.truthy(math.sqrt(dx * dx + dz * dz) >= 20.1)
			expect.truthy(near(sample.y, 0.35))
		end
	end)

	t.test("legs stay on the road and the car park", function()
		local road = keepOutBox("Road")
		local boxes = mapBoxes()
		for _, plot in plots() do
			local cars = keepOutBox("Cars_" .. plot.index)
			local obstacles = table.clone(boxes)
			for _, list in { Progression.fenceBoxes(6), LotArt.gatePostBoxes(), ParkingArt.footprints() } do
				for _, box in list do
					table.insert(obstacles, toWorld(plot, box))
				end
			end
			local dn = -plot.facing
			for space = 1, #CarPark.X do
				local arrival = TrafficPath.arrival(plot, space)
				local exit = TrafficPath.exit(plot, space)
				expect.equal(arrival.kind, if plot.facing == -1 then "Right" else "Left")
				local parked = TrafficPath.parkedPose(plot, space)
				samePose(arrival.samples[#arrival.samples], parked)
				samePose(exit.samples[1], parked)
				local tail = exit.samples[#exit.samples]
				local xm = plot.cx + CarPark.X[space] - dn * Traffic.RightTurnRadius
				expect.truthy(near(tail.x, xm) and near(tail.z, plot.cz + plot.facing * 70))
				expect.truthy(near(tail.lookX, dn) and near(tail.lookZ, 0))
				local arcEnd = arrival.samples[arrival.arcEnd]
				expect.truthy(near(arcEnd.x, plot.cx + CarPark.X[space]))
				expect.truthy(near(arcEnd.z, plot.cz + plot.facing * Traffic.StraightDepth))
				for _, samples in { arrival.samples, exit.samples } do
					for index, sample in samples do
						if not (inside(sample, road, 0) or inside(sample, cars, 0)) then
							error(
								string.format("%s space %d sample %d off the road and car park", plot.id, space, index)
							)
						end
						local hit = clearOf(sample, obstacles)
						if hit ~= nil then
							error(string.format("%s space %d sample %d hits %s", plot.id, space, index, hit))
						end
					end
				end
			end
		end
	end)

	t.test("cars stay out of the walk area and the gate corridor", function()
		for _, leg in legs() do
			local plot = leg.plot
			for _, sample in leg.samples do
				for _, corner in TrafficPath.corners(sample) do
					local depth = (corner.z - plot.cz) * plot.facing
					local lx = corner.x - plot.cx
					expect.truthy(depth >= 35.5 - 1e-6)
					if depth < 59 then
						expect.truthy(math.abs(lx) >= 10 - 1e-6)
					end
				end
			end
		end
	end)

	-- CM2-BUS ------------------------------------------------------------------------------------
	local Bus = Traffic.Bus
	local BUS_SIZE = { length = Bus.Length, halfWidth = Bus.HalfWidth }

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

	-- The lane of a loop distance: "E" up to the ring join, "W" from the ring exit on, else "Ring".
	local function laneOf(sigma: number): string
		if sigma <= TrafficPath.sigmaE(Traffic.RingJoinX) + 1e-6 then
			return "E"
		elseif sigma >= TrafficPath.sigmaW(Traffic.RingJoinX) - 1e-6 then
			return "W"
		end
		return "Ring"
	end

	t.test("bus stops leave room before every merge and crossing", function()
		local carSep = Traffic.CarLength + Traffic.Gap
		local busSep = (Bus.Length + Traffic.CarLength) / 2 + Traffic.Gap
		local room = busSep + carSep -- two cars queued behind the dwelling bus: 28.5
		expect.truthy(math.abs(room - 28.5) < 1e-6)
		local stops = TrafficPath.busStops()
		expect.equal(#stops, 2)
		for _, stop in stops do
			local lane = laneOf(stop.sigma)
			expect.equal(lane, if stop.id == "E" then "E" else "W")
			local pose = { x = stop.x, y = 0.35, z = stop.z, lookX = stop.lookX, lookZ = 0 }
			local busRect = TrafficPath.corners(pose, Bus.Length, Bus.HalfWidth)
			for _, plot in plots() do
				for space = 1, #CarPark.X do
					local arrival = TrafficPath.arrival(plot, space)
					local exit = TrafficPath.exit(plot, space)
					if laneOf(arrival.sigmaT) == lane then
						expect.truthy(arrival.sigmaT < stop.sigma)
					end
					local windows = { exit.sigmaMerge }
					if arrival.sigmaCross ~= nil then
						table.insert(windows, arrival.sigmaCross :: number)
					end
					for _, sigma in windows do
						if laneOf(sigma) == lane and stop.sigma - room <= sigma + carSep then
							error(
								string.format(
									"stop %s (%.1f) leaves no room after %s space %d (%.1f)",
									stop.id,
									stop.sigma,
									plot.id,
									space,
									sigma
								)
							)
						end
					end
					for _, samples in { arrival.samples, exit.samples } do
						for index, sample in samples do
							if overlap(busRect, TrafficPath.corners(sample), 0) then
								error(
									string.format(
										"stop %s bus hits %s space %d sample %d",
										stop.id,
										plot.id,
										space,
										index
									)
								)
							end
						end
					end
				end
			end
		end
	end)

	-- As for the cars (CM2-TRAFFIC Amendment 3, ruling 3), VillageTree's square footprint is left out:
	-- the bus's inner ring corners (19.97 from the centre) stay further out than a car's (19.04).
	t.test("the bus on the loop is clear of the map", function()
		local boxes = mapBoxes()
		for index, sample in TrafficPath.loop().samples do
			local hit = clearOf(sample, boxes, BUS_SIZE)
			if hit ~= nil then
				error(string.format("bus at loop sample %d (%.2f, %.2f) hits %s", index, sample.x, sample.z, hit))
			end
		end
	end)

	t.test("passers-by square loop is clear of the car loop", function()
		local passers = GameConfig.Passersby
		local grow = passers.WalkerHalfWidth + passers.Clearance
		local box = { minX = math.huge, maxX = -math.huge, minZ = math.huge, maxZ = -math.huge }
		for _, p in passers.Square.trafficPoints do
			box.minX, box.maxX = math.min(box.minX, p.x), math.max(box.maxX, p.x)
			box.minZ, box.maxZ = math.min(box.minZ, p.z), math.max(box.maxZ, p.z)
		end
		for _, sample in TrafficPath.loop().samples do
			for _, corner in TrafficPath.corners(sample) do
				expect.falsy(inside(corner, box, grow))
			end
		end
	end)
end
