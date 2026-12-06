--!strict
-- CM2-32/33b: the HQ frame (turn, inverse, boxes, keep-clear list, placement shape, mirror).
-- CM2-LAYOUTFREE-b: the fixture layout (each fixture alone, migration, attributes).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local HqFrame = require(Shared:WaitForChild("HqFrame"))
	local NpcPath = require(Shared:WaitForChild("NpcPath")) -- CM2-LAYOUTFREE-b
	local expect = t.expect

	local V0 = { x = -8, z = -12, yaw = 0 }
	local V270 = { x = -11, z = -4, yaw = 270 }
	local YAWS = { 0, 90, 180, 270 }

	local function near(actual: number, expected: number)
		expect.truthy(math.abs(actual - expected) < 1e-6)
	end

	local function sameBox(actual, minX: number, maxX: number, minZ: number, maxZ: number)
		near(actual.minX, minX)
		near(actual.maxX, maxX)
		near(actual.minZ, minZ)
		near(actual.maxZ, maxZ)
	end

	local function keepClearBox(id: string)
		for _, box in ipairs(GameConfig.Placement.KeepClear) do
			if box.id == id then
				return box
			end
		end
		error("no box " .. id)
	end

	t.test("rotate", function()
		local rows = {
			[0] = { 3, 5 },
			[90] = { 5, -3 },
			[180] = { -3, -5 },
			[270] = { -5, 3 },
		}
		for _, yaw in ipairs(YAWS) do
			local x, z = HqFrame.rotate(3, 5, yaw)
			near(x, rows[yaw][1])
			near(z, rows[yaw][2])
		end
		for _, yaw in ipairs(YAWS) do
			local hq = HqFrame.migrateLayout({ x = -9, z = -4, yaw = yaw })
			for _, p in ipairs({ { 0, 0 }, { -14, 16.5 }, { 7, -3 }, { -8, -4 } }) do
				local x, z = HqFrame.memberPoint(hq, "Stand", p[1], p[2])
				local bx, bz = HqFrame.memberInverse(hq, "Stand", x, z)
				near(bx, p[1])
				near(bz, p[2])
			end
		end
		local nx, nz = HqFrame.memberPoint(nil, "Stand", 4, 5)
		near(nx, 4)
		near(nz, 5)
		local checkout = HqFrame.memberBox(HqFrame.migrateLayout(V270), "Checkout", keepClearBox("Checkout") :: any)
		sameBox(checkout, -40, -28, -14, -1.5)
		expect.equal(checkout.id, "Checkout")
	end)

	t.test("keepClear", function()
		local config = GameConfig.Placement.KeepClear
		expect.equal(HqFrame.keepClear(nil), config)
		local default = HqFrame.keepClear(HqFrame.defaultLayout())
		expect.equal(#default, #config)
		for index, box in ipairs(config) do
			expect.equal(default[index].id, box.id)
			sameBox(default[index], box.minX, box.maxX, box.minZ, box.maxZ)
		end
		local moved = HqFrame.keepClear(HqFrame.migrateLayout(V0))
		expect.equal(#moved, #config)
		for index, box in ipairs(config) do
			expect.equal(moved[index].id, box.id)
			local shift = if HqFrame.isFixtureId(box.id) and box.id ~= "Netting" then -8 else 0
			sameBox(moved[index], box.minX, box.maxX, box.minZ + shift, box.maxZ + shift)
		end
		for _, id in ipairs(GameConfig.HqMove.FixtureIds) do
			local boxes = HqFrame.memberBoxes(HqFrame.migrateLayout(V0), id)
			expect.equal(boxes[1].id, id)
			expect.equal(#boxes, if id == "Netting" then 2 else 1)
		end
	end)

	t.test("isPlacement", function()
		expect.truthy(HqFrame.isPlacement({ x = -8, z = -4, yaw = 0 }))
		expect.truthy(HqFrame.isPlacement({ x = 200, z = -200, yaw = 270 }))
		expect.falsy(HqFrame.isPlacement({ x = -8, z = -4, yaw = 45 }))
		expect.falsy(HqFrame.isPlacement({ x = -8, z = -4, yaw = 360 }))
		expect.falsy(HqFrame.isPlacement({ x = 0.5, z = -4, yaw = 0 }))
		expect.falsy(HqFrame.isPlacement({ x = 0 / 0, z = -4, yaw = 0 }))
		expect.falsy(HqFrame.isPlacement({ x = 201, z = -4, yaw = 0 }))
		expect.falsy(HqFrame.isPlacement({ x = -8, z = -4, yaw = 0, extra = 1 }))
		expect.falsy(HqFrame.isPlacement({ x = -8, z = -4 }))
		expect.falsy(HqFrame.isPlacement("hq"))
		local anchor = HqFrame.defaultOf("Stand")
		local fallback = HqFrame.placementOf(HqFrame.layoutOf({}), "Stand")
		expect.equal(fallback.x, anchor.x)
		expect.equal(fallback.z, anchor.z)
		expect.equal(fallback.yaw, 0)
		local saved = { fixtures = HqFrame.migrateLayout({ x = -9, z = -4, yaw = 90 }) }
		local copy = HqFrame.layoutOf(saved)
		expect.equal(copy.Stand.yaw, 90)
		expect.truthy(copy.Stand ~= saved.fixtures.Stand)
		expect.equal(HqFrame.placementOrDefault({ x = -11, z = -4, yaw = 270 }).x, -11)
		expect.equal(HqFrame.placementOrDefault(nil).x, anchor.x)
	end)

	-- CM2-LAYOUTFREE-b: a schema-33 group spot P keeps every station point where it stood.
	t.test("migrateLayout keeps the group geometry", function()
		local stand = HqFrame.defaultOf("Stand")
		local function oldPoint(p, q): (number, number)
			local rx, rz = HqFrame.rotate(q.x - stand.x, q.z - stand.z, p.yaw)
			return rx + p.x, rz + p.z
		end
		local function samePoint(actual, x: number, z: number)
			near(actual.x, x)
			near(actual.z, z)
		end
		for _, p in ipairs({ { x = -8, z = -4, yaw = 0 }, { x = -2, z = -10, yaw = 90 }, { x = 4, z = -6, yaw = 270 } }) do
			local layout = HqFrame.migrateLayout(p)
			expect.truthy(HqFrame.isLayout(layout))
			for station = 1, 3 do
				for index = 1, 4 do
					samePoint(NpcPath.queueSlot(index, station, layout), oldPoint(p, NpcPath.queueSlot(index, station)))
				end
				samePoint(NpcPath.staffPoint(station, layout), oldPoint(p, NpcPath.staffPoint(station)))
			end
			for k = 1, 4 do
				samePoint(NpcPath.counterApproach(k, layout), oldPoint(p, NpcPath.counterApproach(k)))
			end
		end
	end)

	t.test("isLayout needs exactly the five fixtures", function()
		expect.truthy(HqFrame.isLayout(HqFrame.defaultLayout()))
		local missing = HqFrame.defaultLayout()
		missing.Netting = nil
		expect.falsy(HqFrame.isLayout(missing))
		local extra = HqFrame.defaultLayout()
		extra.Bays = { x = 0, z = 0, yaw = 0 }
		expect.falsy(HqFrame.isLayout(extra))
		local turned = HqFrame.defaultLayout()
		turned.Checkout2.yaw = 45
		expect.falsy(HqFrame.isLayout(turned))
		local nan = HqFrame.defaultLayout()
		nan.Stand.x = 0 / 0
		expect.falsy(HqFrame.isLayout(nan))
		expect.falsy(HqFrame.isLayout(nil))
	end)

	t.test("layoutFrom defaults per fixture", function()
		local attributes = {}
		local spots = {
			Stand = { x = -2, z = -10, yaw = 90 },
			Checkout = { x = -12, z = 21, yaw = 0 },
			Checkout2 = { x = 14, z = 19, yaw = 180 },
			Checkout3 = { x = -24, z = 17, yaw = 270 },
			Netting = { x = 30, z = -30, yaw = 90 },
		}
		for id, spot in pairs(spots) do
			attributes[HqFrame.attributeName(id, "X")] = spot.x
			attributes[HqFrame.attributeName(id, "Z")] = spot.z
			attributes[HqFrame.attributeName(id, "Yaw")] = spot.yaw
		end
		expect.equal(HqFrame.attributeName("Checkout2", "Yaw"), "FixtureCheckout2Yaw")
		attributes.FixtureCheckout3Yaw = 45
		local layout = HqFrame.layoutFrom(function(name: string): unknown
			return attributes[name]
		end)
		local default3 = HqFrame.defaultOf("Checkout3")
		expect.equal(layout.Checkout3.x, default3.x)
		expect.equal(layout.Checkout3.z, default3.z)
		expect.equal(layout.Checkout3.yaw, 0)
		for _, id in ipairs({ "Stand", "Checkout", "Checkout2", "Netting" }) do
			expect.equal(layout[id].x, spots[id].x)
			expect.equal(layout[id].z, spots[id].z)
			expect.equal(layout[id].yaw, spots[id].yaw)
		end
	end)

	t.test("keepClear turns each fixture alone", function()
		local layout = HqFrame.defaultLayout()
		layout.Checkout2 = { x = 14, z = 17, yaw = 0 }
		local moved = HqFrame.keepClear(layout)
		for index, box in ipairs(GameConfig.Placement.KeepClear) do
			local shiftX, shiftZ = 0, 0
			if box.id == "Checkout2" then
				shiftX, shiftZ = 2, -2
			end
			sameBox(moved[index], box.minX + shiftX, box.maxX + shiftX, box.minZ + shiftZ, box.maxZ + shiftZ)
		end
	end)

	t.test("mirror", function()
		-- CFrame.Angles(0, a, 0) turns (x, z) to (x cos a + z sin a, -x sin a + z cos a).
		local function turned(x: number, z: number, a: number): (number, number)
			return x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)
		end
		for _, facing in ipairs({ 1, -1 }) do
			for _, yaw in ipairs(YAWS) do
				for _, d in ipairs({ { 3, 5 }, { -6, 20.5 }, { 16, -12 } }) do
					local rx, rz = HqFrame.rotate(d[1], d[2], yaw)
					local wx, wz = turned(d[1], facing * d[2], HqFrame.worldTurn(facing, yaw))
					near(wx, rx)
					near(wz, facing * rz)
				end
			end
		end
	end)
end
