--!strict
-- CM2-PEDS: the passers-by paths, count, assignment and stepping (shared/Passersby.lua).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local MapLayout = require(Shared:WaitForChild("MapLayout"))
	local NpcPath = require(Shared:WaitForChild("NpcPath"))
	local Passersby = require(Shared:WaitForChild("Passersby"))
	local expect = t.expect

	local Config = GameConfig.Passersby
	local EXPECTED_ENDS = { { -188, -138 }, { -59, -28 }, { 51, 82 }, { 161, 188 } }

	local function byId(id: string): any
		for _, path in Passersby.paths() do
			if path.id == id then
				return path
			end
		end
		error("no path " .. id)
	end

	local function inflate(box: any, by: number): any
		return {
			id = box.id,
			minX = box.minX - by,
			maxX = box.maxX + by,
			minZ = box.minZ - by,
			maxZ = box.maxZ + by,
		}
	end

	-- Every segment of every path, the closing edge of a loop included.
	local function allClear(boxes: { any })
		for _, path in Passersby.paths() do
			local points = path.points
			local edges = if path.loop then #points else #points - 1
			for index = 1, edges do
				local a, b = points[index], points[index % #points + 1]
				expect.truthy(NpcPath.segmentClear(a, b, boxes))
			end
		end
	end

	t.test("config values", function()
		expect.equal(Config.Enabled, true)
		expect.equal(Config.MaxCount, 6)
		expect.equal(Config.LowQualityCount, 3)
		expect.equal(Config.LowQualityBelow, 4)
		expect.equal(Config.WalkSpeed, 6)
		expect.equal(Config.EndPauseSeconds, 2)
		expect.equal(Config.TemplateCount, 4)
		expect.equal(Config.SidewalkZ, 18)
		expect.equal(Config.SidewalkY, 0.45)
		expect.equal(Config.SpanX, 188)
		expect.equal(Config.Clearance, 2)
		expect.equal(Config.MinPathLength, 20)
		expect.equal(Config.WalkerHalfWidth, 1)
		expect.equal(Config.CullDistance, 300)
		expect.equal(Config.Square.y, 0.35)
		expect.equal(#Config.Square.points, 4)
		expect.equal(#Config.LookSeeds, Config.TemplateCount)
		for index, seed in ipairs({ 101, 202, 303, 404 }) do
			expect.equal(Config.LookSeeds[index], seed)
		end
		expect.equal(#Config.Order, 9)
		local seen: { [string]: boolean } = {}
		for _, id in ipairs(Config.Order) do
			expect.falsy(seen[id])
			seen[id] = true
		end
	end)

	t.test("count by quality", function()
		expect.equal(Passersby.countFor(0), 6)
		expect.equal(Passersby.countFor(1), 3)
		expect.equal(Passersby.countFor(3), 3)
		expect.equal(Passersby.countFor(4), 6)
		expect.equal(Passersby.countFor(10), 6)
	end)

	t.test("path layout", function()
		local paths = Passersby.paths()
		expect.equal(#paths, 9)
		local ids = { "S1", "S2", "S3", "S4", "N1", "N2", "N3", "N4", "Square" }
		for index, id in ipairs(ids) do
			expect.equal(paths[index].id, id)
		end
		for side, prefix in ipairs({ "S", "N" }) do
			for index, ends in ipairs(EXPECTED_ENDS) do
				local path = byId(prefix .. index)
				expect.equal(path.loop, false)
				expect.equal(path.y, Config.SidewalkY)
				expect.equal(path.points[1].x, ends[1])
				expect.equal(path.points[2].x, ends[2])
				expect.equal(path.points[1].z, side == 1 and -18 or 18)
				expect.equal(path.points[2].z, side == 1 and -18 or 18)
				expect.truthy(Passersby.length(path) >= 20)
			end
		end
		local square = byId("Square")
		expect.equal(square.loop, true)
		expect.equal(square.y, Config.Square.y)
		-- CM2-TRAFFIC Amendment 2: the square loop by the traffic switch.
		expect.equal(Passersby.length(square), if GameConfig.Traffic.Enabled then 100 else 196)
		expect.equal(Passersby.length(byId("S2")), 31)
	end)

	t.test("clear of keep-out", function()
		local boxes = {}
		for _, box in ipairs(MapLayout.keepOut()) do
			table.insert(boxes, inflate(box, 1))
		end
		allClear(boxes)
	end)

	t.test("clear of props and lanes", function()
		local boxes = {}
		for _, piece in ipairs(MapLayout.pieces()) do
			table.insert(boxes, inflate(MapLayout.footprint(piece), 1))
		end
		local lanes = 0
		for _, top in ipairs(MapLayout.surfaceTops()) do
			if string.sub(top.id, 1, 10) == "TruckLane_" then
				lanes += 1
				table.insert(boxes, inflate(top, 1))
			end
		end
		expect.equal(lanes, 6)
		allClear(boxes)
	end)

	t.test("assign order", function()
		local three = Passersby.assign(3)
		expect.equal(#three, 3)
		expect.equal(three[1], "Square")
		expect.equal(three[2], "N2")
		expect.equal(three[3], "S3")
		local six = Passersby.assign(6)
		expect.equal(#six, 6)
		local seen: { [string]: boolean } = {}
		for _, id in ipairs(six) do
			expect.falsy(seen[id])
			seen[id] = true
		end
		expect.equal(#Passersby.assign(-1), 0)
		expect.equal(#Passersby.assign(99), 9)
	end)

	t.test("ping-pong with pause", function()
		local path = byId("S2")
		local walker = { pathId = "S2", distance = 0, direction = 1, pause = 0 }
		Passersby.step(walker, path, 6)
		expect.equal(walker.distance, 31)
		expect.equal(walker.direction, -1)
		expect.equal(walker.pause, 2)
		Passersby.step(walker, path, 1)
		expect.equal(walker.distance, 31)
		expect.equal(walker.pause, 1)
		Passersby.step(walker, path, 1)
		expect.equal(walker.distance, 31)
		expect.equal(walker.pause, 0)
		Passersby.step(walker, path, 1)
		expect.equal(walker.distance, 25)
		expect.equal(walker.direction, -1)
	end)

	t.test("loop wraps and heading", function()
		local path = byId("Square")
		-- CM2-TRAFFIC Amendment 2: traffic on walks the 100-stud loop north of the car ring.
		local traffic = GameConfig.Traffic.Enabled
		local walker = { pathId = "Square", distance = if traffic then 94 else 190, direction = 1, pause = 0 }
		Passersby.step(walker, path, 2)
		expect.equal(walker.distance, 6)
		local x, z, hx, hz, walking = Passersby.pose(walker, path)
		expect.equal(x, if traffic then 218 else 220)
		expect.equal(z, if traffic then 27 else 28)
		expect.equal(hx, 1)
		expect.equal(hz, 0)
		expect.equal(walking, true)
	end)
end
