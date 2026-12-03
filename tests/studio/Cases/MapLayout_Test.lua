-- Map layout contract (CM2-10W): clearance, reserve, budget, hide levels, zones, determinism and
-- the art plan. Pure data; the plan tests use fake nodes, so this runs in Studio and headless.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ArtLibrary = require(Shared:WaitForChild("ArtLibrary"))
	local ArtPalette = require(Shared:WaitForChild("ArtPalette"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Localization = require(Shared:WaitForChild("Localization"))
	local LotArt = require(Shared:WaitForChild("LotArt"))
	local MapLayout = require(Shared:WaitForChild("MapLayout"))
	local expect = t.expect

	-- The contract's 298 models left out the 4 benches; its triangle and MeshPart totals include them.
	-- CM2-10DW adds the 110 dressing pieces (302 -> 412 models, 149700 -> 179700, 1051 -> 1351 budget);
	-- CM2-10IW adds the 77 infrastructure pieces (412 -> 489 models, 179260 -> 203580 triangles, 1335 -> 1572 MeshParts).
	-- CM2-VIBE2 trades 46 firs and 10 small clusters for 100 tall clusters (489 -> 533 models,
	-- 203580 -> 285540 triangles, 1572 -> 1794 MeshParts); CM2-VIBE3W adds the 52 roadside greenery pieces
	-- (533 -> 585 models, 285540 -> 292980 triangles, 1794 -> 1886 MeshParts) and 6 x 16 lot greenery slots
	-- on top (world 681 / 308220 / 2054); CM2-VIBE2B mixes the reserve (A / B / Fir) and thins the gap
	-- strips to 15 firs (585 -> 573 models, 292980 -> 269220 triangles, 1886 -> 1832 MeshParts; world
	-- 669 / 284460 / 2000); CM2-VIBE2C turns the walls and zones freely, mixes the back wall and fills the
	-- BK zones (573 -> 586 models, 269220 -> 275920 triangles, 1832 -> 1884 MeshParts; world 682 / 291160 /
	-- 2052); the caps are 310000 / 2100 / 700 (PROVISIONAL deviation).
	-- CM2-VIBE2D: 60 gap firs -> 24 firs + 36 fill (map 586 / 274160 / 1852; world 682 / 289400 / 2020).
	-- CM2-ONB7: the fifth board adds 1 model, 1500 triangles, 8 MeshParts (map 587 / 275660 / 1860; world 683 / 290900 / 2028).
	local MAX_TRIANGLES, MAX_MESHPARTS, MAX_MODELS = 310000, 2100, 700

	local function inside(box, zone)
		return box.minX >= zone.minX - 1e-9
			and box.maxX <= zone.maxX + 1e-9
			and box.minZ >= zone.minZ - 1e-9
			and box.maxZ <= zone.maxZ + 1e-9
	end

	-- A fake ArtAssets tree like ArtLibrary_Test's: every named path holds a Model.
	local function node(className)
		local value = { children = {} }
		function value:FindFirstChild(name)
			return self.children[name]
		end
		function value:IsA(name)
			return name == className
		end
		function value:GetAttribute()
			return nil
		end
		return value
	end

	local function fakeRoot(paths)
		local root = node("Folder")
		for _, path in ipairs(paths) do
			local current = root
			local segments = {}
			for segment in string.gmatch(path, "[^/]+") do
				table.insert(segments, segment)
			end
			for index, segment in ipairs(segments) do
				if current.children[segment] == nil then
					current.children[segment] = node(index == #segments and "Model" or "Folder")
				end
				current = current.children[segment]
			end
		end
		return root
	end

	local function allPaths()
		local paths = {}
		for path in pairs(MapLayout.ART) do
			table.insert(paths, path)
		end
		table.sort(paths)
		return paths
	end

	t.test("keeps every map piece 3 studs from every keep-out box on all 6 plots", function()
		local boxes = MapLayout.keepOut()
		expect.equal(#boxes, 19)
		for _, piece in ipairs(MapLayout.pieces()) do
			local footprint = MapLayout.footprint(piece)
			for _, box in ipairs(boxes) do
				local exempt = (piece.id == "CoveredBridge" and box.id == "Road")
					or (piece.group == "Reserve" and box.id == "Lot_" .. tostring(piece.plot))
				if not exempt then
					local distance = MapLayout.distance(footprint, box)
					assert(distance >= 3 - 1e-9, string.format("%s is %.3f from %s", piece.id, distance, box.id))
				end
			end
		end
	end)

	-- CM2-LOTLAY: the Cars box is the parking apron outside the front fence (plots stand at |z| 75).
	t.test("the Cars keep-out box is the parking apron", function()
		local apron = GameConfig.Placement.CarPark.Apron
		local plot = MapLayout.PLOTS[2]
		local cars
		for _, box in ipairs(MapLayout.keepOut()) do
			if box.id == "Cars_2" then
				cars = box
			end
		end
		expect.truthy(cars ~= nil)
		expect.equal(cars.minX, plot.x + apron.minX)
		expect.equal(cars.maxX, plot.x + apron.maxX)
		expect.equal(cars.minZ, -48)
		expect.equal(cars.maxZ, -16)
	end)

	t.test("keeps the 96 reserve trees inside their plot's reserve", function()
		local perPlot, artPerPlot = {}, {}
		for _, piece in ipairs(MapLayout.pieces()) do
			if piece.group == "Reserve" then
				local art = piece.artPath
				assert(
					art == "Environment/ForestClusterA"
						or art == "Environment/ForestClusterB"
						or art == "Environment/ForestFir",
					piece.id .. " has art " .. art
				)
				local plot = MapLayout.PLOTS[piece.plot]
				perPlot[piece.plot] = (perPlot[piece.plot] or 0) + 1
				artPerPlot[piece.plot] = artPerPlot[piece.plot] or {}
				artPerPlot[piece.plot][art] = (artPerPlot[piece.plot][art] or 0) + 1
				if piece.row == 4 then
					expect.equal(art, "Environment/ForestFir")
				end
				local footprint = MapLayout.footprint(piece)
				assert(
					footprint.minX >= plot.x - 40 - 1e-9 and footprint.maxX <= plot.x + 40 + 1e-9,
					piece.id .. " outside x"
				)
				local near = plot.facing * (footprint.minZ - plot.z)
				local far = plot.facing * (footprint.maxZ - plot.z)
				assert(math.min(near, far) >= -75 and math.max(near, far) <= -30, piece.id .. " outside depth")
			end
		end
		for index = 1, 6 do
			expect.equal(perPlot[index], 16)
			expect.equal(artPerPlot[index]["Environment/ForestClusterA"], 5)
			expect.equal(artPerPlot[index]["Environment/ForestClusterB"], 4)
			expect.equal(artPerPlot[index]["Environment/ForestFir"], 7)
		end
	end)

	t.test("footprint covers any yaw (CM2-VIBE2B)", function()
		local function piece(yaw)
			return {
				id = "Probe",
				artPath = "Environment/ForestClusterA",
				group = "Forest",
				x = 0,
				y = 0,
				z = 0,
				yaw = yaw,
				scale = 1,
			}
		end
		local turned = MapLayout.footprint(piece(30))
		assert(math.abs(turned.maxX - 14.584) < 1e-3, "halfX " .. turned.maxX)
		assert(math.abs(turned.maxZ - 14.355) < 1e-3, "halfZ " .. turned.maxZ)
		local right = MapLayout.footprint(piece(90))
		expect.equal(right.maxX, MapLayout.ART["Environment/ForestClusterA"].l / 2)
		expect.equal(right.maxZ, MapLayout.ART["Environment/ForestClusterA"].w / 2)
	end)

	t.test("reserve, gaps and back wall vary like a forest (CM2-VIBE2B)", function()
		local bands, yaws = {}, {}
		for _, piece in ipairs(MapLayout.pieces()) do
			if piece.group == "Reserve" then
				local key = piece.plot * 10 + piece.row
				bands[key] = bands[key] or {}
				table.insert(bands[key], piece)
				yaws[piece.plot] = yaws[piece.plot] or {}
				yaws[piece.plot][piece.yaw] = true
			end
		end
		for key, list in pairs(bands) do
			table.sort(list, function(a, b)
				return a.x < b.x
			end)
			expect.equal(#list, 4)
			local minZ, maxZ = math.huge, -math.huge
			for index, piece in ipairs(list) do
				minZ = math.min(minZ, piece.z)
				maxZ = math.max(maxZ, piece.z)
				local before = list[index - 1]
				if before and key % 10 <= 3 then
					assert(before.artPath ~= piece.artPath, piece.id .. " repeats its neighbour's art")
				end
				if before and before.artPath == piece.artPath then
					assert(
						math.abs(before.scale - piece.scale) >= MapLayout.SAME_ART_SCALE_GAP - 1e-9,
						piece.id .. " matches its neighbour's scale"
					)
				end
			end
			assert(maxZ - minZ >= 1.0, string.format("band %d spread %.3f", key, maxZ - minZ))
		end
		for plot, set in pairs(yaws) do
			local distinct, turned = 0, false
			for yaw in pairs(set) do
				distinct += 1
				turned = turned or yaw % 90 ~= 0
			end
			assert(distinct >= 3, "plot " .. plot .. " turns its trees too evenly")
			assert(turned, "plot " .. plot .. " has no yaw off a right angle")
		end
	end)

	-- CM2-VIBE2C: walls, zones and gap strips read as a natural forest.
	t.test("the whole forest varies like a natural forest (CM2-VIBE2C)", function()
		local CLUSTER_A = "Environment/ForestClusterA"
		local CLUSTER_B = "Environment/ForestClusterB"
		local groups, zonePieces, clusters, strips = {}, {}, {}, {}
		for _, piece in ipairs(MapLayout.pieces()) do
			local wall = string.match(piece.id, "^(Wall%a+_%a)_")
			if wall then
				groups[wall] = groups[wall] or {}
				table.insert(groups[wall], piece)
			end
			if string.find(piece.id, "^Forest[AB]_") then
				table.insert(zonePieces, piece)
			end
			if piece.group == "Forest" and (piece.artPath == CLUSTER_A or piece.artPath == CLUSTER_B) then
				table.insert(clusters, piece)
			end
			if string.find(piece.id, "^GapFir_") then
				local strip = math.ceil(tonumber(string.sub(piece.id, 8)) / 6)
				strips[strip] = strips[strip] or {}
				table.insert(strips[strip], piece)
			end
		end
		local names = { "WallBack_S", "WallBack_N", "WallWest_S", "WallWest_N", "WallEast_S", "WallEast_N" }
		expect.equal(#groups.WallBack_S, 12)
		expect.equal(#groups.WallBack_N, 11)
		expect.equal(#zonePieces, 60)
		for _, name in ipairs(names) do
			local list = groups[name]
			local back = string.find(name, "^WallBack") ~= nil
			table.sort(list, function(a, b)
				return a.id < b.id
			end)
			local minH, maxH, minD, maxD = math.huge, -math.huge, math.huge, -math.huge
			local minStep, maxStep = math.huge, -math.huge
			local hasA, hasB = false, false
			for index, piece in ipairs(list) do
				if not string.find(piece.id, "^WallEast_%a_0$") then
					assert(piece.yaw % 90 ~= 0, piece.id .. " keeps a right angle")
				end
				local height = MapLayout.ART[piece.artPath].h * piece.scale
				local depth = if back then math.abs(piece.z) else math.abs(piece.x)
				minH, maxH = math.min(minH, height), math.max(maxH, height)
				minD, maxD = math.min(minD, depth), math.max(maxD, depth)
				hasA = hasA or piece.artPath == CLUSTER_A
				hasB = hasB or piece.artPath == CLUSTER_B
				if index > 1 then
					local step = piece.x - list[index - 1].x
					minStep, maxStep = math.min(minStep, step), math.max(maxStep, step)
				end
				if back and index > 2 then
					local zLow = math.min(math.abs(piece.z), math.abs(list[index - 1].z), math.abs(list[index - 2].z))
					local zHigh = math.max(math.abs(piece.z), math.abs(list[index - 1].z), math.abs(list[index - 2].z))
					assert(zHigh - zLow >= 2, piece.id .. " stands in a straight row")
				end
			end
			assert(maxH - minH >= 1.5, name .. " height spread " .. (maxH - minH))
			assert(maxD - minD >= 2, name .. " depth spread " .. (maxD - minD))
			if back then
				assert(hasA and hasB, name .. " is not mixed")
				assert(maxH - minH >= 12, name .. " height spread " .. (maxH - minH))
				assert(maxD - minD >= 10, name .. " depth spread " .. (maxD - minD))
				assert(maxStep - minStep >= 15, name .. " x steps are too even")
			end
		end
		local minScale, maxScale = math.huge, -math.huge
		for _, piece in ipairs(zonePieces) do
			assert(piece.yaw % 90 ~= 0, piece.id .. " keeps a right angle")
			minScale, maxScale = math.min(minScale, piece.scale), math.max(maxScale, piece.scale)
		end
		assert(maxScale - minScale >= 0.3, "zone scales are too even")
		for first = 1, #clusters do
			for second = first + 1, #clusters do
				local a, b = clusters[first], clusters[second]
				if a.artPath == b.artPath and math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) <= 60 then
					local turn = math.abs(a.yaw - b.yaw) % 360
					turn = math.min(turn, 360 - turn)
					assert(
						math.abs(a.scale - b.scale) >= 0.03 or turn >= 5,
						string.format("%s and %s are twins", a.id, b.id)
					)
				end
			end
		end
		for strip, list in pairs(strips) do
			table.sort(list, function(a, b)
				return math.abs(a.z) < math.abs(b.z)
			end)
			local minStep, maxStep = math.huge, -math.huge
			for index = 2, #list do
				local step = math.abs(list[index].z) - math.abs(list[index - 1].z)
				minStep, maxStep = math.min(minStep, step), math.max(maxStep, step)
			end
			assert(maxStep - minStep >= 2, "gap strip " .. strip .. " step spread")
		end
	end)

	t.test("gap strips read as a forest edge, not a row (CM2-VIBE2D)", function()
		local firs, greens = {}, {}
		for _, piece in ipairs(MapLayout.pieces()) do
			if string.find(piece.id, "^GapFir_") then
				local strip = math.ceil(tonumber(string.sub(piece.id, 8)) / 6)
				firs[strip] = firs[strip] or {}
				table.insert(firs[strip], piece)
			elseif string.find(piece.id, "^GapGreen_") then
				local strip = math.ceil(tonumber(string.sub(piece.id, 10)) / 9)
				greens[strip] = greens[strip] or {}
				table.insert(greens[strip], piece)
			end
		end
		local order = {
			"Environment/BushA",
			"Environment/BushB",
			"Environment/BushC",
			"Environment/Stump",
			"Environment/RockCluster",
			"Environment/GrassTuftA",
			"Environment/GrassTuftB",
			"Environment/GrassTuftA",
			"Environment/GrassTuftB",
		}
		for strip = 1, 4 do
			local list, fill = firs[strip], greens[strip]
			expect.equal(#list, 6)
			expect.equal(#fill, 9)
			local trees = {}
			for _, piece in ipairs(list) do
				table.insert(trees, { x = piece.x, z = piece.z, scale = piece.scale })
			end
			local issues = MapLayout.gapStripIssues(trees)
			assert(#issues == 0, string.format("strip %d breaks %s", strip, table.concat(issues, ",")))
			table.sort(list, function(a, b)
				return a.scale > b.scale
			end)
			assert(
				math.abs(list[1].z) >= 90 and math.abs(list[2].z) >= 90,
				"strip " .. strip .. " large firs not at the back"
			)
			local firIntervals, allIntervals = {}, {}
			for _, piece in ipairs(list) do
				local box = MapLayout.footprint(piece)
				local half = MapLayout.CANOPY * (box.maxZ - box.minZ) / 2
				table.insert(firIntervals, { math.abs(piece.z) - half, math.abs(piece.z) + half })
				table.insert(allIntervals, { math.abs(piece.z) - half, math.abs(piece.z) + half })
			end
			for index, piece in ipairs(fill) do
				expect.equal(piece.artPath, order[index])
				expect.equal(piece.group, "Greenery")
				local box = MapLayout.footprint(piece)
				local found = false
				for _, zone in ipairs(MapLayout.GAP_ZONES) do
					found = found or inside(box, zone)
				end
				assert(found, piece.id .. " is outside every gap zone")
				local from, to = math.abs(box.minZ), math.abs(box.maxZ)
				table.insert(allIntervals, { math.min(from, to), math.max(from, to) })
			end
			local open = MapLayout.sightGap(firIntervals, 53, 150)
			assert(open >= 6, string.format("strip %d keeps only a %.2f stud open stretch", strip, open))
			local bare = MapLayout.sightGap(allIntervals, 53, 150)
			assert(bare <= 12, string.format("strip %d has a %.2f stud bare stretch", strip, bare))
		end

		-- The rejected CM2-VIBE2C row breaks every rule.
		local row = {}
		for i = 0, 14 do
			table.insert(row, {
				x = -50.5 + (if i % 2 == 0 then 0.3 else -0.3),
				z = -(58.5 + 87 * i / 14),
				scale = 1.60 + 0.1 * i / 14,
			})
		end
		local issues = MapLayout.gapStripIssues(row)
		expect.equal(table.concat(issues, ","), "count,crowns,scales,tall,lateral,bend,rhythm")
	end)

	t.test("places the contract counts within the map budget", function()
		local counts = {}
		local pieces = MapLayout.pieces()
		for _, piece in ipairs(pieces) do
			counts[piece.artPath] = (counts[piece.artPath] or 0) + 1
		end
		for path, count in pairs(MapLayout.COUNTS) do
			expect.equal(counts[path], count)
		end
		for path in pairs(counts) do
			expect.truthy(MapLayout.COUNTS[path] ~= nil)
		end
		local triangles, meshParts, models = MapLayout.budget(pieces)
		expect.equal(models, #pieces)
		expect.truthy(triangles <= MAX_TRIANGLES)
		expect.truthy(meshParts <= MAX_MESHPARTS)
		expect.truthy(models <= MAX_MODELS)
		expect.equal(meshParts, 1860)
		expect.equal(models, 587)
		expect.equal(triangles, 275660)
	end)

	t.test("hides reserve rows only where the lot reaches them, levels 0-6", function()
		local levels = {}
		for row = 1, 4 do
			table.insert(levels, MapLayout.hideLevel(row))
		end
		expect.equal(table.concat(levels, ","), "1,2,3,4")
		local hidden = {}
		for level = 0, MapLayout.MAX_LEVEL do
			table.insert(hidden, MapLayout.hiddenRowCount(level))
		end
		expect.equal(table.concat(hidden, ","), "0,1,2,3,4,4,4")
		expect.equal(MapLayout.hiddenRowCount(2.9), 2)
		for _, piece in ipairs(MapLayout.pieces()) do
			if piece.group == "Reserve" then
				local plot = MapLayout.PLOTS[piece.plot]
				local footprint = MapLayout.footprint(piece)
				local nearEdge =
					math.max(plot.facing * (footprint.minZ - plot.z), plot.facing * (footprint.maxZ - plot.z))
				for level = 0, MapLayout.MAX_LEVEL do
					if (piece.row :: number) > MapLayout.hiddenRowCount(level) then
						assert(nearEdge <= -(27 + 8 * level) - 3 + 1e-9, piece.id .. " too close at level " .. level)
					end
				end
			end
		end
	end)

	local function isZonePiece(piece)
		return string.find(piece.id, "^ForestA_") ~= nil
			or string.find(piece.id, "^ForestB_") ~= nil
			or string.find(piece.id, "^Rock_") ~= nil
	end

	local function isNearPiece(piece)
		return piece.group == "Reserve" or (piece.group == "Forest" and not isZonePiece(piece))
	end

	t.test("keeps forest pieces inside their zones and apart", function()
		local zonePieces, forest = {}, {}
		for _, piece in ipairs(MapLayout.pieces()) do
			local footprint = MapLayout.footprint(piece)
			local zones = nil
			if isZonePiece(piece) then
				zones = MapLayout.ZONES
				table.insert(zonePieces, footprint)
			elseif string.find(piece.id, "^GapFir_") then
				zones = MapLayout.GAP_ZONES
			end
			if zones then
				local found = false
				for _, zone in ipairs(zones) do
					found = found or inside(footprint, zone)
				end
				assert(found, piece.id .. " is outside every zone")
			end
			if piece.group == "Forest" or piece.group == "Rocks" or piece.group == "Reserve" then
				table.insert(forest, footprint)
			end
		end
		expect.equal(#zonePieces, 32 + 28 + 24)
		expect.equal(#forest, 84 + 96 + 24 + 23 + 10 + 10 + 8)
		-- Zone pieces keep strictly apart from every forest piece, near walls included.
		for _, a in ipairs(zonePieces) do
			for _, b in ipairs(forest) do
				if a.id ~= b.id then
					local depth = math.min(
						math.min(a.maxX, b.maxX) - math.max(a.minX, b.minX),
						math.min(a.maxZ, b.maxZ) - math.max(a.minZ, b.minZ)
					)
					assert(depth <= 1e-9, string.format("%s overlaps %s by %.2f", a.id, b.id, depth))
				end
			end
		end
		-- Near pieces overlap by design (the wall closes ranks) but keep their centres apart.
		local near = {}
		for _, piece in ipairs(MapLayout.pieces()) do
			if isNearPiece(piece) then
				table.insert(near, { piece = piece, box = MapLayout.footprint(piece) })
			end
		end
		expect.equal(#near, 96 + 24 + 23 + 10 + 10 + 8)
		for first = 1, #near do
			for second = first + 1, #near do
				local a, b = near[first], near[second]
				local distance = math.sqrt((a.piece.x - b.piece.x) ^ 2 + (a.piece.z - b.piece.z) ^ 2)
				local meanWidth = ((a.box.maxX - a.box.minX) + (b.box.maxX - b.box.minX)) / 2
				assert(
					distance >= MapLayout.NEAR_SPACING * meanWidth - 1e-9,
					string.format("%s and %s stand %.2f apart", a.piece.id, b.piece.id, distance)
				)
			end
		end
	end)

	t.test("near trees are tall and clear of fixed pieces (CM2-VIBE2)", function()
		local obstacles, forest = {}, {}
		for _, piece in ipairs(MapLayout.pieces()) do
			local group = piece.group
			if group == "Forest" or group == "Rocks" or group == "Reserve" then
				table.insert(forest, piece)
			elseif group ~= "Mountains" then
				table.insert(obstacles, MapLayout.footprint(piece))
			end
			if isNearPiece(piece) and not string.find(piece.id, "^GapFir_") then
				local height = (MapLayout.ART[piece.artPath].h :: number) * piece.scale
				assert(height >= MapLayout.NEAR_MIN_HEIGHT - 1e-9, string.format("%s is %.2f tall", piece.id, height))
			end
		end
		for _, piece in ipairs(forest) do
			local footprint = MapLayout.footprint(piece)
			for _, box in ipairs(obstacles) do
				local distance = MapLayout.distance(footprint, box)
				assert(
					distance >= MapLayout.FIXED_CLEARANCE - 1e-9,
					string.format("%s is %.3f from %s", piece.id, distance, tostring(box.id))
				)
			end
		end
	end)

	t.test("sightGap measures the largest uncovered stretch", function()
		expect.equal(MapLayout.sightGap({}, 0, 10), 10)
		expect.equal(MapLayout.sightGap({ { -5, 15 } }, 0, 10), 0)
		expect.equal(MapLayout.sightGap({ { 6, 12 }, { -2, 3 } }, 0, 10), 3)
		expect.equal(MapLayout.sightGap({ { 1, 4 }, { 2, 3 } }, 0, 10), 6)
		expect.equal(MapLayout.sightGap({ { 2, 5 } }, 0, 10), 5)
	end)

	t.test("no view through the back of any plot (CM2-VIBE2)", function()
		for index, plot in ipairs(MapLayout.PLOTS) do
			local side = if plot.z < 0 then "S" else "N"
			for level = 0, MapLayout.MAX_LEVEL do
				local hidden = MapLayout.hiddenRowCount(level)
				local intervals = {}
				for _, piece in ipairs(MapLayout.pieces()) do
					local wall = string.find(piece.id, "^WallBack_" .. side .. "_") ~= nil
					local reserve = piece.group == "Reserve" and piece.plot == index and (piece.row :: number) > hidden
					if wall or reserve then
						local box = MapLayout.footprint(piece)
						local half = MapLayout.CANOPY * (box.maxX - box.minX) / 2
						table.insert(intervals, { piece.x - half, piece.x + half })
					end
				end
				local gap = MapLayout.sightGap(intervals, plot.x - 44, plot.x + 53)
				assert(
					gap < MapLayout.SIGHT_GAP,
					string.format("plot %d level %d keeps a %.2f stud view through the back", index, level, gap)
				)
			end
		end
	end)

	t.test("no view through the plot sides (CM2-VIBE2)", function()
		-- The inner strips (the plot gaps) follow gapStripIssues instead (CM2-VIBE2D).
		local strips = { { -194, -153 }, { 162, 191 } }
		for stripIndex, strip in ipairs(strips) do
			for _, sign in ipairs({ 1, -1 }) do
				local intervals = {}
				for _, piece in ipairs(MapLayout.pieces()) do
					if
						isNearPiece(piece)
						and piece.group ~= "Reserve"
						and piece.x >= strip[1]
						and piece.x <= strip[2]
					then
						if piece.z * sign > 0 then
							local box = MapLayout.footprint(piece)
							local half = MapLayout.CANOPY * (box.maxZ - box.minZ) / 2
							table.insert(intervals, { math.abs(piece.z) - half, math.abs(piece.z) + half })
						end
					end
					if stripIndex == 2 then
						local building = if sign > 0 then "Buildings/VillageShop" else "Buildings/FireStation"
						if piece.artPath == building then
							local box = MapLayout.footprint(piece)
							local from, to = math.abs(box.minZ), math.abs(box.maxZ)
							table.insert(intervals, { math.min(from, to), math.max(from, to) })
						end
					end
				end
				local gap = MapLayout.sightGap(intervals, 53, 150)
				assert(
					gap < MapLayout.SIGHT_GAP,
					string.format("strip %d side %d keeps a %.2f stud view", stripIndex, sign, gap)
				)
			end
		end
	end)

	t.test("far zones are twice as dense (CM2-VIBE2)", function()
		for _, piece in ipairs(MapLayout.pieces()) do
			if isZonePiece(piece) then
				assert(piece.scale >= 1.45 - 1e-9, piece.id .. " is smaller than the far scales")
			end
		end
		-- The pre-VIBE2 rectangles with their old cluster counts; the footprint areas are the old a / b units.
		local rects = {
			{ id = "W_N", minX = -410, maxX = -242, minZ = 22, maxZ = 260, a = 6, b = 5 },
			{ id = "W_S", minX = -410, maxX = -242, minZ = -260, maxZ = -22, a = 6, b = 5 },
			{ id = "C_N", minX = -194, maxX = 410, minZ = 156, maxZ = 260, a = 9, b = 6 },
			{ id = "C_S", minX = -194, maxX = 410, minZ = -260, maxZ = -156, a = 9, b = 6 },
			{ id = "SP_N", minX = -194, maxX = -156, minZ = 52, maxZ = 156, a = 1, b = 1 },
			{ id = "SP_S", minX = -194, maxX = -156, minZ = -156, maxZ = -52, a = 1, b = 1 },
			{ id = "NE", minX = 165, maxX = 410, minZ = 78, maxZ = 156, a = 3, b = 2 },
			{ id = "SE", minX = 165, maxX = 410, minZ = -156, maxZ = -78, a = 3, b = 2 },
			{ id = "E", minX = 286, maxX = 410, minZ = -80, maxZ = 80, a = 2, b = 2 },
		}
		for _, rect in ipairs(rects) do
			local area = 0
			for _, piece in ipairs(MapLayout.pieces()) do
				if
					piece.group == "Forest"
					and piece.x >= rect.minX
					and piece.x <= rect.maxX
					and piece.z >= rect.minZ
					and piece.z <= rect.maxZ
				then
					local art = MapLayout.ART[piece.artPath]
					area += art.w * art.l * piece.scale ^ 2
				end
			end
			local old = rect.a * 448.41 + rect.b * 188.52
			assert(area >= 2 * old, string.format("%s holds %.0f, needs %.0f", rect.id, area, 2 * old))
		end
	end)

	t.test("foreground trees frame the views (CM2-VIBE2)", function()
		local count = 0
		local boxes = {}
		for _, box in ipairs(MapLayout.keepOut()) do
			if string.find(box.id, "^Lot_") or string.find(box.id, "^Cars_") then
				table.insert(boxes, box)
			end
		end
		for _, piece in ipairs(MapLayout.pieces()) do
			if string.find(piece.id, "^Foreground_") then
				count += 1
				expect.equal(piece.scale, 2.2)
				local footprint = MapLayout.footprint(piece)
				for _, box in ipairs(boxes) do
					local distance = MapLayout.distance(footprint, box)
					assert(distance >= 40, string.format("%s is %.1f from %s", piece.id, distance, box.id))
				end
			end
		end
		expect.equal(count, 8)
	end)

	t.test("the lot ground is warm straw (CM2-VIBE2)", function()
		local straw = ArtPalette.LotStraw
		expect.truthy(straw ~= nil)
		local r, g, b = straw.rgb[1], straw.rgb[2], straw.rgb[3]
		expect.truthy(r > g and g > b)
		expect.truthy(r >= 180)
		expect.equal(straw.material, "Sand")
	end)

	t.test("generates the same layout on every call", function()
		local first = MapLayout.generate()
		local second = MapLayout.generate()
		expect.equal(#first, #second)
		for index, piece in ipairs(first) do
			local other = second[index]
			expect.equal(piece.id, other.id)
			expect.equal(piece.x, other.x)
			expect.equal(piece.z, other.z)
			expect.equal(piece.yaw, other.yaw)
			expect.equal(piece.scale, other.scale)
		end
		expect.equal(#MapLayout.pieces(), #first)
	end)

	t.test("plan uses art when the library has it", function()
		local root = fakeRoot(allPaths())
		local placements, missing = MapLayout.plan(root, ArtLibrary.find)
		expect.equal(#placements, #MapLayout.pieces())
		expect.equal(#missing, 0)
		for _, placement in ipairs(placements) do
			expect.equal(placement.mode, "Art")
			expect.truthy(placement.template ~= nil)
		end
	end)

	t.test("plan falls back or skips missing art and reports each path once", function()
		local placements, missing = MapLayout.plan(nil, ArtLibrary.find)
		local fallback, skip = {}, {}
		for _, placement in ipairs(placements) do
			local path = placement.piece.artPath
			if placement.mode == "Fallback" then
				fallback[path] = true
			elseif placement.mode == "Skip" then
				skip[path] = true
			else
				error("unexpected mode " .. placement.mode)
			end
		end
		local function size(set)
			local count = 0
			for _ in pairs(set) do
				count += 1
			end
			return count
		end
		expect.equal(size(fallback), 18)
		expect.equal(size(skip), 20)
		expect.equal(#missing, 38)
		local seen = {}
		for _, entry in ipairs(missing) do
			expect.equal(entry.code, "MissingArtAsset")
			expect.falsy(seen[entry.path])
			seen[entry.path] = true
		end

		local partial, partialMissing = MapLayout.plan(fakeRoot({ "Environment/ForestFir" }), ArtLibrary.find)
		expect.equal(#partialMissing, 37)
		for _, placement in ipairs(partial) do
			if placement.piece.artPath == "Environment/ForestFir" then
				expect.equal(placement.mode, "Art")
			else
				expect.truthy(placement.mode ~= "Art")
			end
		end
	end)

	t.test("places the 110 dressing pieces from the contract (CM2-10DW)", function()
		local byId = {}
		local lamps = 0
		for _, piece in ipairs(MapLayout.pieces()) do
			if piece.group == "Dressing" then
				expect.falsy(byId[piece.id])
				byId[piece.id] = piece
				if piece.artPath == "Props/LampPost" then
					lamps += 1
				end
			end
		end
		expect.equal(#MapLayout.DRESSING, 55)
		local total = 0
		for _ in pairs(byId) do
			total += 1
		end
		expect.equal(total, 110)
		expect.equal(lamps, 10)
		for nn = 1, 55 do
			local north = byId[string.format("Dress_%02d_N", nn)]
			local south = byId[string.format("Dress_%02d_S", nn)]
			expect.truthy(north ~= nil and south ~= nil)
			expect.equal(south.artPath, north.artPath)
			expect.equal(south.x, north.x)
			expect.equal(south.z, -north.z)
			expect.equal(south.yaw, (north.yaw + 180) % 360)
		end

		local new = {
			"Props/SnowPileA",
			"Props/SnowPileB",
			"Props/Snowman",
			"Props/Sled",
			"Props/WoodStack",
			"Props/FirBarrel",
		}
		local isNew = {}
		for _, path in ipairs(new) do
			isNew[path] = true
		end
		local paths = {}
		for _, path in ipairs(allPaths()) do
			if not isNew[path] then
				table.insert(paths, path)
			end
		end
		local placements = MapLayout.plan(fakeRoot(paths), ArtLibrary.find)
		local fallback, skip = 0, 0
		for _, placement in ipairs(placements) do
			if placement.piece.group == "Dressing" then
				local path = placement.piece.artPath
				if isNew[path] then
					local wantsFallback = path == "Props/SnowPileA"
						or path == "Props/SnowPileB"
						or path == "Props/FirBarrel"
					expect.equal(placement.mode, wantsFallback and "Fallback" or "Skip")
					if wantsFallback then
						fallback += 1
					else
						skip += 1
					end
				else
					expect.equal(placement.mode, "Art")
				end
			end
		end
		expect.equal(fallback, 62)
		expect.equal(skip, 20)
	end)

	t.test("places the 52 roadside greenery pieces (CM2-VIBE3W)", function()
		local byId = {}
		local total = 0
		for _, piece in ipairs(MapLayout.pieces()) do
			if piece.group == "Greenery" and string.find(piece.id, "^Green_") then
				expect.falsy(byId[piece.id])
				byId[piece.id] = piece
				total += 1
			end
		end
		expect.equal(#MapLayout.GREENERY, 26)
		expect.equal(total, 52)
		local bushes = {}
		for nn, entry in ipairs(MapLayout.GREENERY) do
			local north = byId[string.format("Green_%02d_N", nn)]
			local south = byId[string.format("Green_%02d_S", nn)]
			expect.truthy(north ~= nil and south ~= nil)
			expect.equal(north.artPath, MapLayout.GREENERY_CODES[entry.code])
			expect.equal(south.artPath, north.artPath)
			expect.equal(south.x, north.x)
			expect.equal(south.z, -north.z)
			expect.equal(north.yaw, 0)
			expect.equal(south.yaw, 180)
			expect.equal(north.scale, 1)
			expect.equal(north.y, 0)
			local low, high = 21.5, 28
			if north.x <= -240 then
				low, high = 18.5, 26
			end
			assert(
				math.abs(north.z) >= low and math.abs(north.z) <= high,
				string.format("%s at z %.2f outside %.1f-%.1f", north.id, north.z, low, high)
			)
			if entry.code == "BB" or entry.code == "BC" then
				table.insert(bushes, north)
				table.insert(bushes, south)
			end
		end
		expect.equal(#bushes, 16)
		for i = 1, #bushes do
			for j = i + 1, #bushes do
				local dx, dz = bushes[i].x - bushes[j].x, bushes[i].z - bushes[j].z
				expect.truthy(math.sqrt(dx * dx + dz * dz) >= 8)
			end
		end
	end)

	-- The lot greenery (LotArt.GREENERY) in world boxes on a plot.
	local function lotGreeneryBoxes(plot)
		local boxes = {}
		for nn, slot in ipairs(LotArt.GREENERY) do
			local box = LotArt.greeneryBox(slot)
			local z1, z2 = plot.z + plot.facing * box.minZ, plot.z + plot.facing * box.maxZ
			table.insert(boxes, {
				id = string.format("Greenery_%02d", nn),
				minX = plot.x + box.minX,
				maxX = plot.x + box.maxX,
				minZ = math.min(z1, z2),
				maxZ = math.max(z1, z2),
			})
		end
		return boxes
	end

	t.test("lot greenery clears the map on all 6 plots (CM2-VIBE3W)", function()
		expect.equal(#LotArt.GREENERY, 16)
		local isTree = {
			["Environment/ForestFir"] = true,
			["Environment/ForestClusterA"] = true,
			["Environment/ForestClusterB"] = true,
		}
		for index, plot in ipairs(MapLayout.PLOTS) do
			local boxes = lotGreeneryBoxes(plot)
			for _, piece in ipairs(MapLayout.pieces()) do
				if piece.group ~= "Mountains" then
					local footprint = MapLayout.footprint(piece)
					for _, box in ipairs(boxes) do
						if isTree[piece.artPath] then
							local centre = { minX = piece.x, maxX = piece.x, minZ = piece.z, maxZ = piece.z }
							local distance = MapLayout.distance(box, centre)
							assert(
								distance >= 1.5 - 1e-9,
								string.format(
									"plot %d %s is %.3f from the centre of %s",
									index,
									box.id,
									distance,
									piece.id
								)
							)
						else
							local distance = MapLayout.distance(box, footprint)
							assert(
								distance >= 1.0 - 1e-9,
								string.format("plot %d %s is %.3f from %s", index, box.id, distance, piece.id)
							)
						end
					end
				end
			end
		end
	end)

	t.test("world budget with lot greenery (CM2-VIBE3W)", function()
		local triangles, meshParts, models = MapLayout.budget(MapLayout.pieces())
		local lotTriangles, lotMeshParts, lotModels = LotArt.greeneryBudget()
		expect.equal(lotTriangles, 2540)
		expect.equal(lotMeshParts, 28)
		expect.equal(lotModels, 16)
		local plots = #MapLayout.PLOTS
		triangles += plots * lotTriangles
		meshParts += plots * lotMeshParts
		models += plots * lotModels
		expect.equal(triangles, 290900)
		expect.equal(meshParts, 2028)
		expect.equal(models, 683)
		expect.truthy(triangles <= MAX_TRIANGLES)
		expect.truthy(meshParts <= MAX_MESHPARTS)
		expect.truthy(models <= MAX_MODELS)
	end)

	t.test("places the 77 infrastructure pieces from the contract (CM2-10IW)", function()
		expect.equal(#MapLayout.INFRA_PAIRS, 36)
		expect.equal(#MapLayout.INFRA_SINGLES, 5)
		local byId = {}
		local total = 0
		for _, piece in ipairs(MapLayout.pieces()) do
			if piece.group == "Infrastructure" then
				expect.falsy(byId[piece.id])
				byId[piece.id] = piece
				total += 1
			end
		end
		expect.equal(total, 77)
		for nn = 1, 36 do
			local north = byId[string.format("Infra_%02d_N", nn)]
			local south = byId[string.format("Infra_%02d_S", nn)]
			expect.truthy(north ~= nil and south ~= nil)
			expect.equal(south.artPath, north.artPath)
			expect.equal(south.x, north.x)
			expect.equal(south.z, -north.z)
			expect.equal(south.yaw, (north.yaw + 180) % 360)
		end
		for nn = 37, 41 do
			expect.truthy(byId[string.format("Infra_%02d", nn)] ~= nil)
		end

		-- Footprints stay >= 1.0 from the sidewalks, approach road, square and the stream channel.
		local near = {}
		for _, top in ipairs(MapLayout.surfaceTops()) do
			if top.id == "Sidewalk_N" or top.id == "Sidewalk_S" or top.id == "ApproachRoad" or top.id == "Square" then
				table.insert(near, top)
			end
		end
		expect.equal(#near, 4)
		table.insert(near, { id = "ChannelN", minX = -236, maxX = -200, minZ = 0, maxZ = 380 })
		table.insert(near, { id = "ChannelS", minX = -236, maxX = -200, minZ = -380, maxZ = 0 })
		for _, piece in pairs(byId) do
			local footprint = MapLayout.footprint(piece)
			for _, box in ipairs(near) do
				local distance = MapLayout.distance(footprint, box)
				assert(distance >= 1.0 - 1e-9, string.format("%s is %.3f from %s", piece.id, distance, box.id))
			end
		end

		-- Signs: RS says the limit on both; RD reads Bridge on top on the north board, Village Square on the south.
		local signs = 0
		for id, piece in pairs(byId) do
			if piece.signs ~= nil then
				signs += 1
				for _, sign in ipairs(piece.signs) do
					expect.truthy(Localization.Strings.en[sign.textKey] ~= nil)
				end
			end
			if piece.artPath == "Props/RoadSignSpeed" then
				expect.equal(#piece.signs, 1)
				expect.equal(piece.signs[1].attachment, "SignFront")
				expect.equal(piece.signs[1].textKey, "mapSignSpeed")
			elseif piece.artPath == "Props/RoadSignDirection" then
				local top = if string.sub(id, -2) == "_N" then "mapSignBridge" else "mapSignVillageSquare"
				local bottom = if string.sub(id, -2) == "_N" then "mapSignVillageSquare" else "mapSignBridge"
				expect.equal(#piece.signs, 2)
				expect.equal(piece.signs[1].attachment, "SignTop")
				expect.equal(piece.signs[1].textKey, top)
				expect.equal(piece.signs[2].attachment, "SignBottom")
				expect.equal(piece.signs[2].textKey, bottom)
			else
				expect.falsy(piece.signs)
			end
		end
		expect.equal(signs, 4)

		-- A library without the 13 paths: UP, GR, ST, UB fall back (52), the other 25 are skipped.
		local isInfra = {}
		for _, path in pairs(MapLayout.INFRA_CODES) do
			isInfra[path] = true
		end
		local paths = {}
		for _, path in ipairs(allPaths()) do
			if not isInfra[path] then
				table.insert(paths, path)
			end
		end
		local placements = MapLayout.plan(fakeRoot(paths), ArtLibrary.find)
		local fallback, skip = 0, 0
		for _, placement in ipairs(placements) do
			if placement.piece.group == "Infrastructure" then
				if placement.mode == "Fallback" then
					fallback += 1
				elseif placement.mode == "Skip" then
					skip += 1
				else
					error("unexpected mode " .. placement.mode)
				end
			end
		end
		expect.equal(fallback, 52)
		expect.equal(skip, 25)
	end)

	t.test("wires neighbouring poles on each side (CM2-10IW)", function()
		local byId = {}
		for _, piece in ipairs(MapLayout.pieces()) do
			byId[piece.id] = piece
		end
		local wires = MapLayout.wires()
		expect.equal(#wires, 36)
		local seen = {}
		for _, wire in ipairs(wires) do
			local from, to = byId[wire.from], byId[wire.to]
			expect.truthy(from ~= nil and to ~= nil)
			expect.equal(from.artPath, "Props/UtilityPole")
			expect.equal(to.artPath, "Props/UtilityPole")
			local fromNn, fromSide = string.match(wire.from, "^Infra_(%d+)_([NS])$")
			local toNn, toSide = string.match(wire.to, "^Infra_(%d+)_([NS])$")
			expect.equal(fromSide, toSide)
			expect.equal(tonumber(toNn), tonumber(fromNn) + 1)
			local key = wire.from .. "/" .. wire.attachment
			expect.falsy(seen[key])
			seen[key] = true
		end
	end)

	-- CM2-FLICK: coplanar flat surfaces z-fight.
	local function flat(id, minX, maxX, minZ, maxZ, top)
		return { id = id, minX = minX, maxX = maxX, minZ = minZ, maxZ = maxZ, top = top }
	end
	local TOLERANCE, MIN_AREA = MapLayout.COPLANAR_TOLERANCE, MapLayout.COPLANAR_MIN_AREA

	-- Every flat surface of the built world: MapLayout.surfaces() plus the grounds WorldService.build adds.
	local function worldTops()
		local tops = MapLayout.surfaceTops()
		-- Values from WorldService.build: MainRoad 380 x 0.3 x 32 at y 0.2; LotGround 80 x 0.5 x 54 at y 0.3.
		table.insert(tops, flat("MainRoad", -190, 190, -16, 16, 0.35))
		for index = 1, 6 do
			local side = index <= 3 and -1 or 1
			local cx = (((index - 1) % 3) - 1) * 110
			local cz = side * 75
			table.insert(tops, flat("LotGround_" .. index, cx - 40, cx + 40, cz - 27, cz + 27, 0.55))
		end
		return tops
	end

	t.test("coplanarPairs reports only overlaps within the tolerance", function()
		local a = flat("A", 0, 10, 0, 10, 0)
		local b = flat("B", 5, 15, 5, 15, 0.01)
		local pairsFound = MapLayout.coplanarPairs({ a, b }, TOLERANCE, MIN_AREA)
		expect.equal(#pairsFound, 1)
		expect.equal(pairsFound[1].a, "A")
		expect.equal(pairsFound[1].b, "B")
		expect.equal(pairsFound[1].area, 25)
		expect.equal(math.abs(pairsFound[1].gap - 0.01) < 1e-9, true)

		local c = flat("C", 0, 10, 0, 10, 0.03)
		expect.equal(#MapLayout.coplanarPairs({ a, c }, TOLERANCE, MIN_AREA), 0)
		local d = flat("D", 10, 20, 0, 10, 0)
		expect.equal(#MapLayout.coplanarPairs({ a, d }, TOLERANCE, MIN_AREA), 0)
		local e = flat("E", 9.9, 10.9, 9.9, 10.9, 0)
		expect.equal(#MapLayout.coplanarPairs({ a, e }, TOLERANCE, MIN_AREA), 0)

		local input = { b, a }
		MapLayout.coplanarPairs(input, TOLERANCE, MIN_AREA)
		expect.equal(input[1].id, "B")
		expect.equal(input[2].id, "A")
	end)

	t.test("surfaceTops lists every Part surface", function()
		local tops = MapLayout.surfaceTops()
		expect.equal(#tops, 13)
		local byId = {}
		for _, entry in ipairs(tops) do
			byId[entry.id] = entry
		end
		expect.equal(math.abs(byId.Ground_East.top) < 1e-9, true)
		expect.falsy(byId.MainRoad)
		expect.equal(math.abs(byId.Sidewalk_N.top - 0.45) < 1e-9, true)
		expect.equal(math.abs(byId.TruckLane_Plot_01.top - 0.05) < 1e-9, true)
		expect.falsy(byId.Bank_West)
	end)

	t.test("map surfaces and world grounds have no coplanar pair", function()
		expect.equal(#MapLayout.coplanarPairs(worldTops(), TOLERANCE, MIN_AREA), 0)
	end)

	t.test("the template Baseplate would z-fight with the snow ground", function()
		local tops = worldTops()
		table.insert(tops, flat("Baseplate", -1024, 1024, -1024, 1024, 0))
		local found = {}
		for _, pair in ipairs(MapLayout.coplanarPairs(tops, TOLERANCE, MIN_AREA)) do
			if pair.a == "Baseplate" then
				found[pair.b .. "/Baseplate"] = true
			elseif pair.b == "Baseplate" then
				found[pair.a .. "/Baseplate"] = true
			end
		end
		expect.truthy(found["Ground_West/Baseplate"])
		expect.truthy(found["Ground_East/Baseplate"])
	end)

	-- CM2-ONB7: the village board stands on the square, faces the village tree and clears every piece.
	t.test("village board stands on the square facing the tree", function()
		local board
		local pieces = MapLayout.pieces()
		for _, piece in ipairs(pieces) do
			if piece.id == "Board_Village" then
				board = piece
			end
		end
		expect.truthy(board)
		expect.equal(board.boardKey, "Village")
		expect.equal(board.textKey, "boardVillage")
		expect.equal(board.group, "Square")
		-- CFrame.Angles(0, yaw, 0).LookVector = (-sin yaw, 0, -cos yaw)
		local yaw = math.rad(board.yaw)
		local dot = -math.sin(yaw) * (235 - board.x) + -math.cos(yaw) * -board.z
		expect.equal(dot > 0, true)
		local box = MapLayout.footprint(board)
		for _, piece in ipairs(pieces) do
			if piece ~= board then
				expect.equal(MapLayout.distance(box, MapLayout.footprint(piece)) > 0, true)
			end
		end
	end)
end
