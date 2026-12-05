--!strict
-- CM2-32/33b: the HQ frame (turn, inverse, boxes, keep-clear list, placement shape, mirror).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local HqFrame = require(Shared:WaitForChild("HqFrame"))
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
			local hq = { x = -9, z = -4, yaw = yaw }
			for _, p in ipairs({ { 0, 0 }, { -14, 16.5 }, { 7, -3 }, { -8, -4 } }) do
				local x, z = HqFrame.point(hq, p[1], p[2])
				local bx, bz = HqFrame.inverse(hq, x, z)
				near(bx, p[1])
				near(bz, p[2])
			end
		end
		local nx, nz = HqFrame.point(nil, 4, 5)
		near(nx, 4)
		near(nz, 5)
		local checkout = HqFrame.box(V270, keepClearBox("Checkout") :: any)
		sameBox(checkout, -40, -28, -14, -1.5)
		expect.equal(checkout.id, "Checkout")
	end)

	t.test("keepClear", function()
		local config = GameConfig.Placement.KeepClear
		expect.equal(HqFrame.keepClear(nil), config)
		local default = HqFrame.keepClear(HqFrame.default())
		expect.equal(#default, #config)
		for index, box in ipairs(config) do
			expect.equal(default[index].id, box.id)
			sameBox(default[index], box.minX, box.maxX, box.minZ, box.maxZ)
		end
		local moved = HqFrame.keepClear(V0)
		expect.equal(#moved, #config)
		for index, box in ipairs(config) do
			expect.equal(moved[index].id, box.id)
			local shift = if HqFrame.isGroupId(box.id) then -8 else 0
			sameBox(moved[index], box.minX, box.maxX, box.minZ + shift, box.maxZ + shift)
		end
		local group = HqFrame.groupBoxes(V0)
		expect.equal(#group, #GameConfig.HqMove.GroupIds)
		for index, id in ipairs(GameConfig.HqMove.GroupIds) do
			expect.equal(group[index].id, id)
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
		local fallback = HqFrame.of({})
		expect.equal(fallback.x, GameConfig.HqMove.Anchor.x)
		expect.equal(fallback.z, GameConfig.HqMove.Anchor.z)
		expect.equal(fallback.yaw, 0)
		local saved = { hqPlacement = { x = -9, z = -4, yaw = 90 } }
		local copy = HqFrame.of(saved)
		expect.equal(copy.yaw, 90)
		expect.truthy(copy ~= saved.hqPlacement)
		local attr = HqFrame.fromAttributes(-11, -4, 270)
		expect.equal(attr.x, -11)
		expect.equal(HqFrame.fromAttributes(nil, -4, 270).x, GameConfig.HqMove.Anchor.x)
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
