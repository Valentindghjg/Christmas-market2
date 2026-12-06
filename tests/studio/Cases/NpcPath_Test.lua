--!strict
-- CM2-N1: lot-frame points, obstacles and routes of walking customers.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local LotArt = require(Shared:WaitForChild("LotArt"))
	local NpcPath = require(Shared:WaitForChild("NpcPath"))
	local Staff = require(Shared:WaitForChild("Staff"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CustomerNpcService = require(Services:WaitForChild("CustomerNpcService"))
	local expect = t.expect

	local function near(actual: number, expected: number)
		expect.truthy(math.abs(actual - expected) < 1e-6)
	end

	local function samePoint(actual, x: number, z: number)
		expect.truthy(actual ~= nil)
		near(actual.x, x)
		near(actual.z, z)
	end

	t.test("door, aisle and queue points follow the layout", function()
		samePoint(NpcPath.door(1), -10, 33)
		samePoint(NpcPath.door(4), 26, 33)
		samePoint(NpcPath.parkingSpot(1), -13.5, 40)
		samePoint(NpcPath.parkingSpot(4), 22.5, 40)
		local entryX = { -1.5, 1.5, -3.5, 3.5 }
		for space = 1, 4 do
			near(NpcPath.aisle(space).z, 20)
			near(NpcPath.aisle(space).x, entryX[space])
		end
		samePoint(NpcPath.queueSlot(1), -14, 19.5)
		samePoint(NpcPath.queueSlot(2), -14, 23)
		samePoint(NpcPath.queueSlot(3), -10.5, 23)
		samePoint(NpcPath.queueSlot(4), -7, 23)
		samePoint(NpcPath.staffPoint(), -14, 14)
	end)

	-- CM2-UVF3: queued customers carry their tree in front, so the spots keep a clear gap,
	-- and every spot stays inside the Checkout keep-clear box (no tree is stocked there).
	t.test("queue spots keep a 3-stud gap", function()
		local checkout
		for _, box in ipairs(GameConfig.Placement.KeepClear) do
			if box.id == "Checkout" then
				checkout = box
			end
		end
		expect.truthy(checkout ~= nil)
		for index = 1, 3 do
			expect.truthy(NpcPath.distance(NpcPath.queueSlot(index), NpcPath.queueSlot(index + 1)) >= 3)
		end
		-- CM2-LOTLAY: the L stays 1 stud off the entrance path (KeepClear Gate) and nears the gate.
		local gate
		for _, box in ipairs(GameConfig.Placement.KeepClear) do
			if box.id == "Gate" then
				gate = box
			end
		end
		expect.truthy(gate ~= nil)
		local previous = math.huge
		for index = 1, 4 do
			local slot = NpcPath.queueSlot(index)
			expect.truthy(slot.x - 1 >= checkout.minX and slot.x + 1 <= checkout.maxX)
			expect.truthy(slot.z - 1 >= checkout.minZ and slot.z + 1 <= checkout.maxZ)
			local dx = math.max(gate.minX - slot.x, 0, slot.x - gate.maxX)
			local dz = math.max(gate.minZ - slot.z, 0, slot.z - gate.maxZ)
			expect.truthy(math.max(dx, dz) >= 1)
			local toGate = NpcPath.distance(slot, { x = 0, z = 27 })
			expect.truthy(toGate < previous)
			previous = toGate
		end
	end)

	t.test("route is direct when nothing is in the way", function()
		local route = NpcPath.route(NpcPath.aisle(1), NpcPath.aisle(4), 0)
		expect.equal(#route, 1)
		samePoint(route[1], NpcPath.aisle(4).x, NpcPath.aisle(4).z)
	end)

	t.test("route bends around the sales stand", function()
		local from = { x = -35, z = -5 }
		local to = NpcPath.queueSlot(4)
		local route = NpcPath.route(from, to, 0)
		expect.truthy(#route >= 2)
		local boxes = NpcPath.obstacles()
		local previous = from
		for _, p in ipairs(route) do
			expect.truthy(NpcPath.segmentClear(previous, p, boxes))
			previous = p
		end
		samePoint(route[#route], to.x, to.z)
	end)

	t.test("route never leaves the walk area", function()
		for _, x in ipairs({ -35, -10, 25 }) do
			for _, z in ipairs({ -24, -20, 0, 8 }) do
				local p = { x = x, z = z }
				for space = 1, 4 do
					for _, point in ipairs(NpcPath.route(NpcPath.door(space), p, 0)) do
						expect.truthy(NpcPath.inWalkArea(point, 0))
					end
				end
				for _, point in ipairs(NpcPath.route(p, NpcPath.queueSlot(4), 0)) do
					expect.truthy(NpcPath.inWalkArea(point, 0))
				end
			end
		end
	end)

	t.test("an end inside an obstacle is pushed to its edge", function()
		local route = NpcPath.route(NpcPath.aisle(1), { x = -8, z = 5 }, 0)
		samePoint(route[#route], -8, 11.01)
	end)

	t.test("a start inside an obstacle walks out first", function()
		local direct = NpcPath.route({ x = -8, z = 9 }, { x = -8, z = 20 }, 0)
		expect.equal(#direct, 2)
		samePoint(direct[1], -8, 11.01)
		samePoint(direct[2], -8, 20)

		local slot = NpcPath.queueSlot(1)
		local around = NpcPath.route({ x = -8, z = 9 }, slot, 0)
		expect.truthy(#around >= 3)
		samePoint(around[1], -8, 11.01)
		samePoint(around[#around], slot.x, slot.z)
		local boxes = NpcPath.obstacles()
		for index = 2, #around do
			expect.truthy(NpcPath.segmentClear(around[index - 1], around[index], boxes))
		end
	end)

	t.test("approach sits beside the tree", function()
		samePoint(NpcPath.approach({ x = -30, z = -20, sizeId = "Medium" }, 0), -30, -16.4)
		expect.equal(NpcPath.approach({ sizeId = "Medium" }, 0), nil)
	end)

	t.test("lot to world mirrors depth on plots 4-6", function()
		local south = { x = 0, z = -75 }
		local north = { x = 110, z = 75 }
		local slot = NpcPath.queueSlot(1)
		samePoint(NpcPath.toWorld(south, slot), -14, -55.5)
		samePoint(NpcPath.toWorld(north, slot), 96, 55.5)
		for _, c in ipairs({ south, north }) do
			local w = NpcPath.toWorld(c, slot)
			samePoint(NpcPath.fromWorld(c, w.x, w.z), slot.x, slot.z)
		end
	end)

	-- CM2-25/26 Amendment 3: the queue legs end on the slots; from the lower left the route to slot 2
	-- passes the Stand corner first (the counter sits at the HQ front since CM2-LOTLAY).
	t.test("routes end exactly at queue slots 1 and 2", function()
		local starts = { { -35, -9.4 }, { 25.5, -11.4 }, { 26.4, -22 }, { 11.5, 9.6 }, { 25.5, 2.6 } }
		for _, from in ipairs(starts) do
			for slotIndex = 1, 2 do
				local slot = NpcPath.queueSlot(slotIndex)
				local route = NpcPath.route({ x = from[1], z = from[2] }, slot, 0)
				samePoint(route[#route], slot.x, slot.z)
			end
		end
		-- CM2-G9d-b Amendment 1 (A5): one built station, the pre-task corner.
		local left = NpcPath.route({ x = -35, z = -9.4 }, NpcPath.queueSlot(2), 0, 1)
		expect.truthy(#left >= 2)
		samePoint(left[#left - 1], -27, 11)
	end)

	-- CM2-G9d-b Amendment 1 (A5): with three built stations the route skirts the inflated Counter3
	-- (x -26..-18, z 14..19) past the Stand corner.
	t.test("routes skirt counter 3 at three stations", function()
		local left = NpcPath.route({ x = -35, z = -9.4 }, NpcPath.queueSlot(2), 0, 3)
		expect.truthy(#left >= 4)
		samePoint(left[#left - 3], -27, 11)
		samePoint(left[#left - 2], -18, 14)
		samePoint(left[#left - 1], -18, 19)
	end)

	-- CM2-G9d-b Amendment 1 (A3): the counters of stations 2 and 3 are obstacles only once built.
	t.test("obstacles per station count", function()
		local function ids(stations: number?): string
			local list = {}
			for _, box in ipairs(NpcPath.obstacles(stations)) do
				table.insert(list, box.id)
			end
			return table.concat(list, ",")
		end
		local base = "Stand,Counter,Bays,Netting,FenceLeft,FenceRight"
		expect.equal(ids(1), base)
		expect.equal(ids(2), base .. ",Counter2")
		expect.equal(ids(3), base .. ",Counter2,Counter3")
		expect.equal(ids(nil), base .. ",Counter2,Counter3")
	end)

	-- Raw (uninflated) geometry a customer must not cross: the fence pieces, the gate posts, Stand,
	-- Bays and the counter body.
	local function rawObstacles(level: number): { any }
		local list: { any } = {}
		for _, piece in ipairs(LotArt.fenceSegments(level)) do
			table.insert(list, LotArt.pieceBox(piece))
		end
		for _, post in ipairs(LotArt.gatePostBoxes()) do
			table.insert(list, post)
		end
		for _, box in ipairs(GameConfig.Placement.KeepClear) do
			if box.id == "Stand" or box.id == "Bays" then
				table.insert(list, box)
			end
		end
		table.insert(list, GameConfig.Customers.Npc.Path.Counter)
		return list
	end

	-- CM2-LOTLAY: door -> entry -> trees -> queue 4..1 -> door, and the Lot Worker's pickup -> door.
	t.test("every leg goes through the gate and crosses no fence", function()
		local trees = {
			{ x = -30, z = 20, sizeId = "Large" },
			{ x = 30, z = 20, sizeId = "Medium" },
			{ x = -30, z = -20, sizeId = "Small" },
		}
		for _, level in ipairs({ 0, 6 }) do
			local raw = rawObstacles(level)
			local function walk(from, to)
				local previous = from
				for _, p in ipairs(NpcPath.route(from, to, level)) do
					expect.truthy(NpcPath.segmentClear(previous, p, raw))
					previous = p
				end
			end
			for space = 1, 4 do
				local chain = { NpcPath.door(space), NpcPath.aisle(space) }
				for _, tree in ipairs(trees) do
					table.insert(chain, NpcPath.approach(tree, level))
				end
				for slot = 4, 1, -1 do
					table.insert(chain, NpcPath.queueSlot(slot))
				end
				table.insert(chain, NpcPath.door(space))
				for index = 2, #chain do
					walk(chain[index - 1], chain[index])
				end
				walk(Staff.pickupApproach(space), NpcPath.door(space))
			end
		end
	end)

	-- CM2-LOTLAY: the cars stand outside the front fence, the doors on the apron side of the pads.
	t.test("parking pads lie outside the fence and their doors are walkable", function()
		local apron = GameConfig.Placement.CarPark.Apron
		local postMaxZ = LotArt.gatePostBoxes()[1].maxZ
		local obstacles = NpcPath.obstacles()
		local pads = {}
		for space = 1, 4 do
			local pad = NpcPath.parkingPad(space)
			pads[space] = pad
			expect.equal(pad.id, "Pad" .. space)
			expect.truthy(pad.minX >= apron.minX and pad.maxX <= apron.maxX)
			expect.truthy(pad.minZ >= apron.minDepth and pad.maxZ <= apron.maxDepth)
			expect.truthy(pad.minZ >= postMaxZ + 5)
			local door = NpcPath.door(space)
			expect.truthy(door.z < pad.minZ)
			expect.truthy(door.z <= GameConfig.Placement.LotHalfDepth + GameConfig.Placement.FrontApronDepth)
			for _, box in ipairs(obstacles) do
				expect.falsy(door.x > box.minX and door.x < box.maxX and door.z > box.minZ and door.z < box.maxZ)
			end
		end
		for first = 1, 4 do
			for second = first + 1, 4 do
				local a, b = pads[first], pads[second]
				local gapX = math.max(a.minX - b.maxX, b.minX - a.maxX)
				local gapZ = math.max(a.minZ - b.maxZ, b.minZ - a.maxZ)
				expect.truthy(math.max(gapX, gapZ) >= 2)
			end
		end
	end)

	-- CM2-BROWSE: browse spots stay inside the lot and outside every keep-clear box, the netting
	-- zone and the obstacles, at every lot level and tree size.
	t.test("browse spots avoid every keep-out at every lot level", function()
		local placement = GameConfig.Placement
		local boxes = NpcPath.obstacles()
		for _, box in ipairs(NpcPath.browseKeepOut()) do
			table.insert(boxes, box)
		end
		local truckMinX = 43 -- MapLayout "Truck" lane offset from the plot centre
		local checked = 0
		for level = 0, GameConfig.Progression.LotExpansion.maxLevel do
			local backDepth = placement.LotHalfDepth + placement.BackDepthPerLevel * level
			for sizeId in pairs(placement.FootprintRadius) do
				for x = -placement.LotHalfWidth, placement.LotHalfWidth, 2 do
					for z = -backDepth, placement.LotHalfDepth, 2 do
						local spot = NpcPath.browseSpot({ x = x, z = z, sizeId = sizeId }, level)
						if spot ~= nil then
							checked += 1
							expect.truthy(NpcPath.inLot(spot, level))
							expect.truthy(spot.x < truckMinX)
							for _, box in ipairs(boxes) do
								expect.falsy(
									spot.x > box.minX and spot.x < box.maxX and spot.z > box.minZ and spot.z < box.maxZ
								)
							end
						end
					end
				end
			end
		end
		expect.truthy(checked > 0)
		expect.equal(NpcPath.browseSpot({ sizeId = "Medium" }, 0), nil)
		local keepOut = NpcPath.browseKeepOut()
		expect.equal(#keepOut, #placement.KeepClear + 1)
		expect.equal(keepOut[#keepOut].id, "Netting")
	end)

	t.test("browseRoute orders stops and caps them", function()
		local start = { x = -30, z = -20.4 }
		expect.equal(#CustomerNpcService.browseRoute(start, {}, nil, 3, 0), 0)
		local trees = {
			{ placementId = "t_a", x = -10, z = -24, sizeId = "Medium" },
			{ placementId = "t_b", x = 0, z = -24, sizeId = "Medium" },
			{ placementId = "t_c", x = 10, z = -24, sizeId = "Medium" },
		}
		-- No pick: every tree once, nearest first.
		local stops = CustomerNpcService.browseRoute(start, trees, nil, 4, 0)
		expect.equal(#stops, 3)
		expect.equal(stops[1].placementId, "t_a")
		expect.equal(stops[2].placementId, "t_b")
		expect.equal(stops[3].placementId, "t_c")
		samePoint(stops[1].spot, -10, -20.4)
		samePoint(stops[1].tree, -10, -24)
		-- A chosen tree comes last and once; the cap counts it.
		local picked = CustomerNpcService.browseRoute(start, trees, "t_a", 2, 0)
		expect.equal(#picked, 2)
		expect.equal(picked[2].placementId, "t_a")
		expect.truthy(picked[1].placementId ~= "t_a")
		local all = CustomerNpcService.browseRoute(start, trees, "t_c", 4, 0)
		expect.equal(#all, 3)
		local count = 0
		for _, stop in ipairs(all) do
			if stop.placementId == "t_c" then
				count += 1
			end
		end
		expect.equal(count, 1)
		expect.equal(all[3].placementId, "t_c")
		-- Ties go to the lower placementId (t_a and t_b both cost 40 toward t_c from start).
		expect.equal(all[1].placementId, "t_a")
		local mirrored = {
			{ placementId = "t_z", x = -10, z = -24, sizeId = "Medium" },
			{ placementId = "t_y", x = 10, z = -24, sizeId = "Medium" },
		}
		local tie = CustomerNpcService.browseRoute({ x = 0, z = -20.4 }, mirrored, nil, 1, 0)
		expect.equal(#tie, 1)
		expect.equal(tie[1].placementId, "t_y")
		-- A count below 1 counts as 1.
		expect.equal(#CustomerNpcService.browseRoute(start, trees, nil, 0, 0), 1)
	end)

	-- CM2-NET1: the Lot Worker's points stay outside every obstacle, the netting machine included.
	t.test("staff points stay outside the netting obstacle", function()
		local obstacles = NpcPath.obstacles()
		local ids = {}
		for _, box in ipairs(obstacles) do
			table.insert(ids, box.id)
		end
		expect.equal(table.concat(ids, ","), "Stand,Counter,Bays,Netting,FenceLeft,FenceRight,Counter2,Counter3")
		local points = {}
		for index = 1, 4 do
			table.insert(points, Staff.pickupApproach(index))
			table.insert(points, Staff.bayApproach(index))
		end
		local post = GameConfig.Staff.LotWorkerPost
		local post2 = GameConfig.Staff.LotWorker2Post -- CM2-STAFF2
		local approach = GameConfig.Staff.NettingApproach
		table.insert(points, post)
		table.insert(points, post2)
		table.insert(points, approach)
		for _, p in ipairs(points) do
			for _, box in ipairs(obstacles) do
				local inside = p.x > box.minX and p.x < box.maxX and p.z > box.minZ and p.z < box.maxZ
				expect.falsy(inside)
			end
		end
		for _, start in ipairs({ post, post2 }) do
			local from = { x = start.x, z = start.z }
			for _, waypoint in ipairs(NpcPath.route(from, { x = approach.x, z = approach.z }, 0)) do
				expect.truthy(NpcPath.segmentClear(from, waypoint, obstacles))
				from = waypoint
			end
			samePoint(from, approach.x, approach.z)
		end
	end)

	-- CM2-G9d-b: checkout stations 2 and 3 (D1/D2): slots, staff points, counters and routes.
	t.test("station geometry", function()
		samePoint(NpcPath.queueSlot(1, 1), -14, 19.5)
		samePoint(NpcPath.queueSlot(1, 2), 14, 19.5)
		samePoint(NpcPath.queueSlot(2, 2), 14, 23)
		samePoint(NpcPath.queueSlot(3, 2), 10.5, 23)
		samePoint(NpcPath.queueSlot(4, 2), 7, 23)
		samePoint(NpcPath.queueSlot(1, 3), -22, 19.5)
		samePoint(NpcPath.queueSlot(2, 3), -22, 23)
		samePoint(NpcPath.queueSlot(3, 3), -25.5, 23)
		samePoint(NpcPath.queueSlot(4, 3), -29, 23)
		samePoint(NpcPath.staffPoint(1), -14, 14)
		samePoint(NpcPath.staffPoint(2), 14, 14)
		samePoint(NpcPath.staffPoint(3), -22, 14)
		local box2 = NpcPath.counterBox(2)
		near(box2.minX, 11.5)
		near(box2.maxX, 16.5)
		local ok = pcall(NpcPath.staffPoint, 4)
		expect.falsy(ok)
		local obstacles = NpcPath.obstacles()
		local count = #obstacles
		expect.equal(obstacles[count - 1].id, "Counter2")
		expect.equal(obstacles[count].id, "Counter3")
		for station = 1, 3 do
			local slot = NpcPath.queueSlot(1, station)
			local inflated = obstacles[if station == 1 then 2 else count - 3 + station]
			expect.equal(inflated.id, if station == 1 then "Counter" else "Counter" .. station)
			local inside = slot.x > inflated.minX
				and slot.x < inflated.maxX
				and slot.z > inflated.minZ
				and slot.z < inflated.maxZ
			expect.falsy(inside)
			local tail = NpcPath.queueSlot(4, station)
			for space = 1, 4 do
				local from = NpcPath.aisle(space)
				local route = NpcPath.route(from, tail, 0)
				local previous = from
				for _, p in ipairs(route) do
					expect.truthy(NpcPath.segmentClear(previous, p, obstacles))
					previous = p
				end
				samePoint(previous, tail.x, tail.z)
			end
		end
	end)

	-- CM2-32/33b: checkout points, counters and obstacles in the HQ frame; the H5 route check.
	t.test("frame", function()
		local HqFrame = require(Shared:WaitForChild("HqFrame"))
		-- CM2-LAYOUTFREE-b: the schema-33 group spots as migrated layouts; the Stand frame is the old group frame.
		local V0 = HqFrame.migrateLayout({ x = -8, z = -12, yaw = 0 })
		local V270 = HqFrame.migrateLayout({ x = -11, z = -4, yaw = 270 })
		for station = 1, 3 do
			for index = 1, 4 do
				local slot = NpcPath.queueSlot(index, station)
				local x, z = HqFrame.memberPoint(V270, "Stand", slot.x, slot.z)
				samePoint(NpcPath.queueSlot(index, station, V270), x, z)
			end
			local post = NpcPath.staffPoint(station)
			local px, pz = HqFrame.memberPoint(V270, "Stand", post.x, post.z)
			samePoint(NpcPath.staffPoint(station, V270), px, pz)
			local box = HqFrame.memberBox(V270, "Stand", NpcPath.counterBox(station))
			local turned = NpcPath.counterBox(station, V270)
			near(turned.minX, box.minX)
			near(turned.maxX, box.maxX)
			near(turned.minZ, box.minZ)
			near(turned.maxZ, box.maxZ)
		end
		local plain = NpcPath.obstacles(3)
		local moved = NpcPath.obstacles(3, V0)
		expect.equal(#moved, #plain)
		local shifted = { Stand = true, Counter = true, Counter2 = true, Counter3 = true }
		for index, box in ipairs(plain) do
			expect.equal(moved[index].id, box.id)
			local dz = if shifted[box.id :: string] then -8 else 0
			near(moved[index].minX, box.minX)
			near(moved[index].maxX, box.maxX)
			near(moved[index].minZ, box.minZ + dz)
			near(moved[index].maxZ, box.maxZ + dz)
		end
		for station = 1, 3 do
			expect.truthy(NpcPath.routeFound(NpcPath.aisle(1), NpcPath.queueSlot(4, station, V0), 0, 3, V0))
			expect.truthy(NpcPath.routeFound(NpcPath.aisle(1), NpcPath.staffPoint(station, V0), 0, 3, V0))
		end
		-- A goal walled in by the netting machine and the bays at the lot edge.
		expect.falsy(NpcPath.routeFound(NpcPath.aisle(1), { x = 42, z = 3 }, 0, 3, V0))
	end)

	-- CM2-CHECKOUTCARRY: the counter pickup spots and their staff approaches.
	local function keepClear(id: string)
		for _, box in ipairs(GameConfig.Placement.KeepClear) do
			if box.id == id then
				return box
			end
		end
		return nil
	end

	local function within(p, box): boolean
		return p.x >= box.minX and p.x <= box.maxX and p.z >= box.minZ and p.z <= box.maxZ
	end

	local function strictlyIn(p, box): boolean
		return p.x > box.minX and p.x < box.maxX and p.z > box.minZ and p.z < box.maxZ
	end

	t.test("counter spots lie next to the counter, clear of the queue", function()
		local checkout, gate = keepClear("Checkout"), keepClear("Gate")
		expect.truthy(checkout ~= nil and gate ~= nil)
		local obstacles = NpcPath.obstacles()
		for k = 1, 4 do
			local spot = NpcPath.counterSpot(k)
			local gap = NpcPath.counterGap(spot)
			expect.truthy(gap <= 6)
			expect.truthy(gap > 0)
			expect.truthy(within(spot, checkout))
			expect.falsy(within(spot, gate))
			for _, box in ipairs(obstacles) do
				expect.falsy(strictlyIn(spot, box))
			end
			for index = 1, 4 do
				expect.truthy(NpcPath.distance(spot, NpcPath.queueSlot(index)) >= 4.5)
			end
			for other = k + 1, 4 do
				expect.truthy(NpcPath.distance(spot, NpcPath.counterSpot(other)) >= 3)
			end
			expect.truthy(NpcPath.inLot(spot, 1))
		end
		local first, last = NpcPath.counterSpot(1), NpcPath.counterSpot(4)
		samePoint(NpcPath.counterSpot(0), first.x, first.z)
		samePoint(NpcPath.counterSpot(9), last.x, last.z)
		samePoint(NpcPath.counterSpot(0 / 0), first.x, first.z)
	end)

	t.test("counter approaches are walkable", function()
		local obstacles = NpcPath.obstacles()
		for k = 1, 4 do
			local approach = NpcPath.counterApproach(k)
			for _, box in ipairs(obstacles) do
				expect.falsy(strictlyIn(approach, box))
			end
			expect.truthy(NpcPath.inWalkArea(approach, 1))
			expect.truthy(#NpcPath.route(approach, NpcPath.door(k), 1) > 0)
		end
	end)

	-- CM2-32/33b Amendment 2 B3: the counter pickup spots and approaches turn with the HQ frame.
	t.test("counter pickup follows the HQ (A2)", function()
		local HqFrame = require(Shared:WaitForChild("HqFrame"))
		local V270 = HqFrame.migrateLayout({ x = -11, z = -4, yaw = 270 }) -- CM2-LAYOUTFREE-b
		local pickup = GameConfig.Customers.CounterPickup
		for k = 1, 4 do
			local spot, approach = pickup.Spots[k], pickup.Approach[k]
			local sx, sz = HqFrame.memberPoint(V270, "Stand", spot.x, spot.z)
			samePoint(NpcPath.counterSpot(k, V270), sx, sz)
			local ax, az = HqFrame.memberPoint(V270, "Stand", approach.x, approach.z)
			samePoint(NpcPath.counterApproach(k, V270), ax, az)
			samePoint(NpcPath.counterSpot(k), spot.x, spot.z)
			samePoint(NpcPath.counterApproach(k), approach.x, approach.z)
			near(NpcPath.counterGap(NpcPath.counterSpot(k, V270), V270), NpcPath.counterGap(NpcPath.counterSpot(k)))
		end
	end)

	-- CM2-LAYOUTFREE-b: a station's points follow only its own fixture.
	t.test("a station follows only its own fixture", function()
		local HqFrame = require(Shared:WaitForChild("HqFrame"))
		local layout = HqFrame.defaultLayout()
		layout.Checkout3 = { x = -26, z = 17, yaw = 0 }
		for station = 1, 3 do
			local before = NpcPath.staffPoint(station)
			local after = NpcPath.staffPoint(station, layout)
			local dx, dz = if station == 3 then -2 else 0, if station == 3 then -2 else 0
			samePoint(after, before.x + dx, before.z + dz)
			local slot = NpcPath.queueSlot(1, station)
			samePoint(NpcPath.queueSlot(1, station, layout), slot.x + dx, slot.z + dz)
		end
		local approach = NpcPath.counterApproach(1)
		samePoint(NpcPath.counterApproach(1, layout), approach.x, approach.z)
	end)
end
