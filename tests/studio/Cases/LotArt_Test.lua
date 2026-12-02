-- Lot and HQ art in the world: paths, yaws, fence layout and bundle maths (CM2-13W). Uses fake
-- nodes, so it runs in Studio and headless.
return function(t)
	local Shared = game:GetService("ReplicatedStorage").Shared
	local ArtLibrary = require(Shared.ArtLibrary)
	local ArtPalette = require(Shared.ArtPalette)
	local GameConfig = require(Shared.GameConfig)
	local LotArt = require(Shared.LotArt)
	local MapLayout = require(Shared.MapLayout)
	local Progression = require(Shared.Progression)
	local NpcPath = require(Shared.NpcPath)
	local ParkingArt = require(Shared.ParkingArt)
	local Stocking = require(Shared.Stocking)
	local expect = t.expect

	local function near(actual, expected, tolerance)
		expect.truthy(math.abs(actual - expected) < (tolerance or 1e-9))
	end

	-- A fake instance with the members ArtLibrary.find reads.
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

	local function keepClear(id)
		for _, box in ipairs(GameConfig.Placement.KeepClear) do
			if box.id == id then
				return box
			end
		end
		error("KeepClear has no " .. id)
	end

	local function overlaps(a, b)
		return a.minX < b.maxX and b.minX < a.maxX and a.minZ < b.maxZ and b.minZ < a.maxZ
	end

	t.test("maps HQ levels to the CM2-13a building paths", function()
		local ids = { "SalesTent", "TimberPavilion", "AlpineHut", "MountainChalet" }
		for level, id in ipairs(ids) do
			expect.equal(LotArt.hqPath(level), "Buildings/" .. id)
			expect.truthy(ArtLibrary.isValidPath(LotArt.hqPath(level)))
			local cx, cz = LotArt.hqCentre(level)
			near(cx, -8)
			near(cz, -4)
		end
		expect.equal(LotArt.hqLevel(0), 1)
		expect.equal(LotArt.hqLevel(9), 4)
		expect.equal(LotArt.hqLevel(0 / 0), 1)
		expect.equal(LotArt.hqLevel("x"), 1)
		expect.equal(LotArt.hqLevel(2.7), 2)
	end)

	t.test("turns fronts toward the road on every plot", function()
		expect.equal(#MapLayout.PLOTS, 6)
		for _, p in ipairs(MapLayout.PLOTS) do
			expect.equal(Stocking.facing(p.z), p.facing)
			local yaw = LotArt.roadYaw(p.facing)
			expect.truthy(math.abs(math.sin(yaw)) < 1e-9)
			-- CFrame.Angles(0, yaw, 0).LookVector.Z = -cos(yaw): model -Z points at the road.
			local lookZ = -math.cos(yaw)
			expect.truthy(lookZ * -p.z > 0)
		end
		expect.equal(LotArt.roadYaw(1), math.pi)
		expect.equal(LotArt.roadYaw(-1), 0)
	end)

	t.test("puts the counter's queue and cashier points on the config path", function()
		local queue, staff = NpcPath.queueSlot(1), NpcPath.staffPoint()
		near(LotArt.COUNTER.x, -14)
		near(LotArt.COUNTER.z, 16.5)
		for _, facing in ipairs({ 1, -1 }) do
			local yaw = LotArt.roadYaw(facing)
			local function lotPoint(modelX, modelZ)
				local wx = modelX * math.cos(yaw) + modelZ * math.sin(yaw)
				local wz = -modelX * math.sin(yaw) + modelZ * math.cos(yaw)
				return wx + LotArt.COUNTER.x, wz * facing + LotArt.COUNTER.z
			end
			local qx, qz = lotPoint(0, -3)
			near(qx, queue.x)
			near(qz, queue.z)
			local sx, sz = lotPoint(0, 2.5)
			near(sx, staff.x)
			near(sz, staff.z)
		end
	end)

	t.test("yaws fence segments along their run", function()
		for _, facing in ipairs({ 1, -1 }) do
			for _, dir in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
				local yaw = LotArt.runYaw(dir[1], dir[2], facing)
				-- Model -X after CFrame.Angles(0, yaw, 0) points along (-cos yaw, sin yaw).
				near(-math.cos(yaw), dir[1])
				near(math.sin(yaw), dir[2] * facing)
			end
		end
	end)

	t.test("lays the lot fence inside the fence boxes at every level", function()
		expect.equal(GameConfig.Placement.BackDepthPerLevel, LotArt.RAIL_LENGTH)
		for level = 0, GameConfig.Progression.LotExpansion.maxLevel do
			local pieces = LotArt.fenceSegments(level)
			expect.equal(#pieces, 27 + 2 * level)
			local boxes = {}
			for _, box in ipairs(Progression.fenceBoxes(level)) do
				boxes[box.id] = box
			end
			local posts = 0
			local points = {}
			for _, piece in ipairs(pieces) do
				local box = boxes[piece.box]
				expect.truthy(box ~= nil)
				local own = LotArt.pieceBox(piece)
				expect.truthy(own.minX >= box.minX - 0.35 and own.maxX <= box.maxX + 0.35)
				expect.truthy(own.minZ >= box.minZ - 0.35 and own.maxZ <= box.maxZ + 0.35)
				if piece.kind == "Post" then
					posts += 1
					table.insert(points, { piece.x, piece.z })
				else
					table.insert(points, { piece.x - 4 * piece.dirX, piece.z - 4 * piece.dirZ })
				end
			end
			expect.equal(posts, 2)
			for i = 1, #points do
				for j = i + 1, #points do
					local dx, dz = points[i][1] - points[j][1], points[i][2] - points[j][2]
					expect.truthy(math.sqrt(dx * dx + dz * dz) >= 0.6)
				end
			end
		end
		expect.equal(#LotArt.fenceSegments(0 / 0), 27)
		expect.equal(#LotArt.fenceSegments("x"), 27)
	end)

	t.test("leaves a centred gate gap and keeps the right side open", function()
		local lane = { minX = 43, maxX = 49, minZ = -150, maxZ = 66 }
		local opening = { minX = -8.15, maxX = 8.15, minZ = 26, maxZ = 30 }
		for level = 0, GameConfig.Progression.LotExpansion.maxLevel do
			local boxes = {}
			for _, box in ipairs(Progression.fenceBoxes(level)) do
				boxes[box.id] = box
			end
			near(boxes.FrontLeft.maxX, -9.65)
			near(boxes.FrontRight.minX, 9.65)
			near(boxes.FrontLeft.maxX, -boxes.FrontRight.minX)
			expect.equal(boxes.Left ~= nil, true)
			expect.equal(boxes.Right ~= nil, level >= 1)
			-- Amendment 1: the front runs and boxes touch the gate posts but never overlap them.
			local function overlapArea(a, b)
				local width = math.min(a.maxX, b.maxX) - math.max(a.minX, b.minX)
				local depth = math.min(a.maxZ, b.maxZ) - math.max(a.minZ, b.minZ)
				return math.max(0, width) * math.max(0, depth)
			end
			for _, post in ipairs(LotArt.gatePostBoxes()) do
				expect.truthy(overlapArea(boxes.FrontLeft, post) <= 1e-9)
				expect.truthy(overlapArea(boxes.FrontRight, post) <= 1e-9)
				for _, piece in ipairs(LotArt.fenceSegments(level)) do
					if piece.box == "FrontLeft" or piece.box == "FrontRight" then
						expect.truthy(overlapArea(LotArt.pieceBox(piece), post) <= 1e-9)
					end
				end
			end
			for _, piece in ipairs(LotArt.fenceSegments(level)) do
				local box = LotArt.pieceBox(piece)
				expect.falsy(overlaps(box, opening))
				expect.falsy(overlaps(box, lane))
				expect.falsy(overlaps(box, keepClear("Bays")))
				-- nothing stands on the right edge across the lot's depth (the delivery side)
				expect.falsy(box.maxX > 40.2 and box.maxZ > -27 + 1e-6 and box.minZ < 27)
			end
		end
	end)

	t.test("keeps decorative fences within their radius and out of the keep-clear boxes", function()
		local radius = GameConfig.Placement.DecorFenceRadius
		for _, fence in ipairs(GameConfig.Placement.DecorFences) do
			for _, piece in ipairs(LotArt.decorPieces(fence.x, fence.z)) do
				local box = LotArt.pieceBox(piece)
				for _, x in ipairs({ box.minX, box.maxX }) do
					for _, z in ipairs({ box.minZ, box.maxZ }) do
						local dx, dz = x - fence.x, z - fence.z
						expect.truthy(math.sqrt(dx * dx + dz * dz) <= radius)
					end
				end
				for _, id in ipairs({ "Sign", "Checkout", "Gate", "Spawn" }) do
					expect.falsy(overlaps(box, keepClear(id)))
				end
			end
		end
	end)

	t.test("stacks bundles three per row on the deck", function()
		local rises = { 0, 0, 0, 1, 1, 1, 2, 2, 2 }
		local offsets = { -1.2, 0, 1.2 }
		for k = 0, 8 do
			local rise, dz = LotArt.bundleOffset(k)
			near(rise, rises[k + 1])
			near(dz, offsets[k % 3 + 1])
		end
	end)

	t.test("chooses art when present and the primitive otherwise", function()
		local root = node("Folder")
		local props = node("Folder")
		root.children.Props = props
		local leaf = node("Model")
		props.children.CheckoutCounter = leaf
		local art = LotArt.choose(root, ArtLibrary.find, LotArt.PATHS.Counter)
		expect.equal(art.mode, "Art")
		expect.equal(art.template, leaf)
		expect.equal(art.code, nil)
		local missing = LotArt.choose(root, ArtLibrary.find, LotArt.PATHS.Bay)
		expect.equal(missing.mode, "Primitive")
		expect.equal(missing.code, "MissingArtAsset")
		expect.equal(missing.template, nil)
		local none = LotArt.choose(nil, ArtLibrary.find, LotArt.PATHS.Counter)
		expect.equal(none.mode, "Primitive")
		expect.equal(none.code, "MissingArtAsset")
		for _, artPath in pairs(LotArt.PATHS) do
			expect.truthy(ArtLibrary.isValidPath(artPath))
		end
	end)

	-- Euclidean gap between two lot-frame boxes (0 when they touch or overlap).
	local function gap(a, b)
		local gx = math.max(0, a.minX - b.maxX, b.minX - a.maxX)
		local gz = math.max(0, a.minZ - b.maxZ, b.minZ - a.maxZ)
		return math.sqrt(gx * gx + gz * gz)
	end

	t.test("places the gate on the road edge facing the road", function()
		local x, z = LotArt.gatePose()
		near(x, 0)
		near(z, 28)
		expect.equal(z, GameConfig.Placement.LotHalfDepth + LotArt.GATE_OFFSET)
		for _, facing in ipairs({ 1, -1 }) do
			local yaw = LotArt.roadYaw(facing)
			expect.equal(-math.cos(yaw) * facing, 1)
			near(math.sin(yaw), 0)
		end
	end)

	t.test("keeps the gate posts 2 studs clear of pads, truck and walk areas", function()
		local placement = GameConfig.Placement
		local obstacles = {
			{ minX = 43, maxX = 49, minZ = -26, maxZ = 66 }, -- truck lane
			keepClear("Sign"),
			keepClear("Spawn"),
			keepClear("Checkout"),
			keepClear("Gate"),
		}
		for i = 1, 4 do
			table.insert(obstacles, NpcPath.parkingPad(i))
		end
		local posts = LotArt.gatePostBoxes()
		expect.equal(#posts, 2)
		near(posts[1].minX, -9.65)
		near(posts[2].maxX, 9.65)
		for _, post in ipairs(posts) do
			expect.truthy(post.minZ >= placement.LotHalfDepth)
			for _, obstacle in ipairs(obstacles) do
				expect.truthy(gap(post, obstacle) >= 2)
			end
		end
	end)

	t.test("chooses the gate art or the fallback", function()
		local root = node("Folder")
		local props = node("Folder")
		root.children.Props = props
		props.children.LotGate = node("Model")
		local art = LotArt.choose(root, ArtLibrary.find, LotArt.PATHS.Gate)
		expect.equal(art.path, "Props/LotGate")
		expect.equal(art.mode, "Art")
		local missing = LotArt.choose(node("Folder"), ArtLibrary.find, LotArt.PATHS.Gate)
		expect.equal(missing.mode, "Primitive")
		expect.equal(missing.code, "MissingArtAsset")
	end)

	t.test("sizes fence pieces to the v3 post", function()
		near(LotArt.PIECE_HALF, 0.45)
		near(LotArt.RAIL_BEHIND, 4.45)
		near(LotArt.RAIL_AHEAD, 3.95)
		local post = LotArt.pieceBox({ box = "Decor", kind = "Post", x = 10, z = 5, dirX = 1, dirZ = 0 })
		near(post.maxX - post.minX, 0.9)
		near(post.maxZ - post.minZ, 0.9)
		local rail = LotArt.pieceBox({ box = "Decor", kind = "Rail", x = 10, z = 5, dirX = 1, dirZ = 0 })
		near(rail.maxX - rail.minX, 8.4)
		near(rail.maxZ - rail.minZ, 0.9)
	end)

	local function boxGap(a, b)
		local dx = math.max(0, a.minX - b.maxX, b.minX - a.maxX)
		local dz = math.max(0, a.minZ - b.maxZ, b.minZ - a.maxZ)
		return math.sqrt(dx * dx + dz * dz)
	end

	t.test("greenery hugs the level-0 fence (CM2-VIBE3W)", function()
		local corridor = { minX = -10, maxX = 10, minZ = -1000, maxZ = 1000 }
		local lane = { minX = 43, maxX = 49, minZ = -26, maxZ = 66 }
		local obstacles = {}
		for _, box in ipairs(LotArt.gatePostBoxes()) do
			table.insert(obstacles, box)
		end
		for _, box in ipairs(ParkingArt.footprints()) do
			table.insert(obstacles, box)
		end
		for space = 1, 4 do
			table.insert(obstacles, NpcPath.parkingPad(space))
		end
		for nn, slot in ipairs(LotArt.GREENERY) do
			local box = LotArt.greeneryBox(slot)
			local label = string.format("Greenery_%02d", nn)
			near((box.minX + box.maxX) / 2, slot.x)
			near((box.minZ + box.maxZ) / 2, slot.z)
			if slot.run == "Front" then
				expect.truthy(box.minZ - 27.45 >= 0.6 - 1e-9)
				near(LotArt.greeneryYaw(slot, 1), math.pi)
				near(LotArt.greeneryYaw(slot, -1), 0)
			else
				expect.truthy(-40.45 - box.maxX >= 0.6 - 1e-9)
				near(LotArt.greeneryYaw(slot, 1), math.pi / 2)
				near(LotArt.greeneryYaw(slot, -1), math.pi / 2)
			end
			expect.falsy(overlaps(box, corridor))
			expect.truthy(boxGap(box, lane) >= 2)
			for _, obstacle in ipairs(obstacles) do
				assert(boxGap(box, obstacle) >= 0.6 - 1e-9, label .. " is too close to an obstacle")
			end
			for level = 0, GameConfig.Progression.LotExpansion.maxLevel do
				for _, x in ipairs({ box.minX, box.maxX }) do
					for _, z in ipairs({ box.minZ, box.maxZ }) do
						expect.falsy(NpcPath.inLot({ x = x, z = z }, level))
					end
				end
				for _, fence in ipairs(Progression.fenceBoxes(level)) do
					assert(boxGap(box, fence) >= 0.6 - 1e-9, label .. " is too close to the fence at level " .. level)
				end
			end
		end
	end)

	t.test("colliding greenery stays off customer routes (CM2-VIBE3W)", function()
		local solid = {}
		for _, slot in ipairs(LotArt.GREENERY) do
			if slot.code == "BA" or slot.code == "BB" or slot.code == "BC" or slot.code == "ST" then
				local box = LotArt.greeneryBox(slot)
				table.insert(solid, {
					minX = box.minX - 2.1,
					maxX = box.maxX + 2.1,
					minZ = box.minZ - 2.1,
					maxZ = box.maxZ + 2.1,
				})
			end
		end
		expect.equal(#solid, 6)
		local function walk(from, to)
			local previous = from
			for _, waypoint in ipairs(NpcPath.route(from, to, 0)) do
				expect.truthy(NpcPath.segmentClear(previous, waypoint, solid))
				previous = waypoint
			end
		end
		for space = 1, 4 do
			walk(NpcPath.door(space), NpcPath.aisle(space))
			walk(NpcPath.aisle(space), NpcPath.door(space))
		end
	end)

	t.test("rail bulbs follow the fence at every level (CM2-VIBE3W)", function()
		local config = GameConfig.StringLights
		for _, key in ipairs(config.Colors) do
			expect.truthy(ArtPalette[key] ~= nil)
			expect.equal(ArtPalette[key].material, "SmoothPlastic")
		end
		for level = 0, GameConfig.Progression.LotExpansion.maxLevel do
			local bulbs = LotArt.railBulbs(level)
			expect.equal(#bulbs, 125 + 10 * level)
			local boxes = {}
			for _, box in ipairs(Progression.fenceBoxes(level)) do
				boxes[box.id] = box
			end
			local avoid = {}
			for _, piece in ipairs(LotArt.fenceSegments(level)) do
				if piece.kind == "Post" then
					table.insert(avoid, { piece.x, piece.z })
				else
					table.insert(avoid, { piece.x - 4 * piece.dirX, piece.z - 4 * piece.dirZ })
				end
			end
			local counts, lit, litBoxes = {}, 0, {}
			for _, bulb in ipairs(bulbs) do
				local box = boxes[bulb.box]
				expect.truthy(box ~= nil)
				if box.maxX - box.minX < box.maxZ - box.minZ then
					near(bulb.x, (box.minX + box.maxX) / 2, 0.01)
					expect.truthy(bulb.z >= box.minZ - 0.35 and bulb.z <= box.maxZ + 0.35)
				else
					near(bulb.z, (box.minZ + box.maxZ) / 2, 0.01)
					expect.truthy(bulb.x >= box.minX - 0.35 and bulb.x <= box.maxX + 0.35)
				end
				for _, point in ipairs(avoid) do
					local dx, dz = bulb.x - point[1], bulb.z - point[2]
					expect.truthy(math.sqrt(dx * dx + dz * dz) >= 0.4)
				end
				counts[bulb.box] = (counts[bulb.box] or 0) + 1
				expect.equal(bulb.color, config.Colors[(counts[bulb.box] - 1) % 4 + 1])
				if bulb.lit then
					lit += 1
					litBoxes[bulb.box] = counts[bulb.box]
				end
			end
			expect.equal(lit, 2)
			for _, id in ipairs(config.LitRuns) do
				expect.equal(litBoxes[id], math.ceil(counts[id] / 2))
			end
		end
	end)

	t.test("gate bulbs hang between the posts (CM2-VIBE3W)", function()
		local config = GameConfig.StringLights
		local bulbs = LotArt.gateBulbs()
		expect.equal(#bulbs, 13)
		for index, bulb in ipairs(bulbs) do
			expect.truthy(math.abs(bulb.x) <= 7.2 + 1e-9)
			expect.truthy(math.abs(bulb.x) < 8.15 - config.BulbDiameter / 2)
			near(bulb.x, -bulbs[14 - index].x)
			expect.equal(bulb.color, config.Colors[(index - 1) % 4 + 1])
		end
	end)

	-- CM2-NET1: the CM2-NET2 art slots and the net look numbers.
	t.test("netting art slots are declared", function()
		expect.truthy(ArtLibrary.isValidPath(LotArt.PATHS.NettingMachine))
		expect.truthy(ArtLibrary.isValidPath(LotArt.PATHS.TreeNet))
		expect.equal(LotArt.PATHS.NettingMachine, "Props/NettingMachineManual")
		expect.equal(LotArt.PATHS.TreeNet, "Props/TreeNet")
		expect.equal(LotArt.NETTING.x, GameConfig.Netting.Machine.x)
		expect.equal(LotArt.NETTING.z, GameConfig.Netting.Machine.z)
	end)

	t.test("net look constants", function()
		expect.equal(LotArt.NET_SQUEEZE, 0.5)
		expect.equal(LotArt.netScale(10), 1)
		expect.equal(LotArt.netScale(5), 0.5)
		expect.falsy(pcall(LotArt.netScale, 0))
	end)
end
