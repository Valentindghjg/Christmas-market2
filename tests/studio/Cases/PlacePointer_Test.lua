--!strict
-- CM2-DECORPLACE: the pure pointer maths and the confirm guard of the place modes.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local PlacePointer = require(Shared:WaitForChild("PlacePointer"))
	local expect = t.expect

	-- Studio has Vector3 and Vector2; the headless runner has no Roblox datatypes, so small
	-- stand-ins (X/Y/Z, + and * by a number; X/Y, - and Magnitude) cover what PlacePointer uses.
	local vector: any = Vector3
	local vector2: any = Vector2
	if vector2 == nil then
		local meta2: any = {}
		local function new2(x: number, y: number): any
			return setmetatable({ X = x, Y = y, Magnitude = math.sqrt(x * x + y * y) }, meta2)
		end
		meta2.__sub = function(a: any, b: any): any
			return new2(a.X - b.X, a.Y - b.Y)
		end
		vector2 = { new = new2 }
	end
	if vector == nil then
		local meta: any = {}
		local function new(x: number, y: number, z: number): any
			return setmetatable({ X = x, Y = y, Z = z }, meta)
		end
		meta.__add = function(a: any, b: any): any
			return new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
		end
		meta.__mul = function(a: any, b: number): any
			return new(a.X * b, a.Y * b, a.Z * b)
		end
		vector = { new = new }
	end

	t.test("lot spot snaps and follows facing", function()
		local center = vector.new(100, 0, 50)
		local hit = vector.new(103.26, 0, 47.9)
		local x, z = PlacePointer.lotSpot(center, -1, hit, 0.5)
		expect.equal(x, 3.5)
		expect.equal(z, 2)
		x, z = PlacePointer.lotSpot(center, 1, hit, 0.5)
		expect.equal(x, 3.5)
		expect.equal(z, -2)
	end)

	t.test("plane hit", function()
		local hit = PlacePointer.planeHit(vector.new(0, 20, 0), vector.new(0, -1, 1), 5)
		expect.truthy(hit ~= nil)
		local point = hit :: any
		expect.equal(point.X, 0)
		expect.equal(point.Y, 5)
		expect.equal(point.Z, 15)
		expect.equal(PlacePointer.planeHit(vector.new(0, 20, 0), vector.new(1, 0, 0), 5), nil)
		expect.equal(PlacePointer.planeHit(vector.new(0, 20, 0), vector.new(0, 0.5, 1), 5), nil)
	end)

	t.test("tap rule", function()
		expect.equal(PlacePointer.isTap(0.1, 5), true)
		expect.equal(PlacePointer.isTap(0.3, 0), false)
		expect.equal(PlacePointer.isTap(0.1, 12), false)
	end)

	t.test("mouse hold threshold", function()
		local held = vector2.new(100, 100)
		expect.equal(PlacePointer.mouseMoved(held, vector2.new(103, 100)), false)
		expect.equal(PlacePointer.mouseMoved(held, vector2.new(105.9, 100)), false)
		expect.equal(PlacePointer.mouseMoved(held, vector2.new(106, 100)), true)
		expect.equal(PlacePointer.mouseMoved(held, vector2.new(100, 94)), true)
	end)

	t.test("point inside rect", function()
		local position = vector2.new(100, 600)
		local size = vector2.new(400, 120)
		expect.equal(PlacePointer.insideRect(vector2.new(100, 600), position, size), true)
		expect.equal(PlacePointer.insideRect(vector2.new(499.9, 719.9), position, size), true)
		expect.equal(PlacePointer.insideRect(vector2.new(500, 650), position, size), false)
		expect.equal(PlacePointer.insideRect(vector2.new(300, 720), position, size), false)
		expect.equal(PlacePointer.insideRect(vector2.new(99.9, 650), position, size), false)
		expect.equal(PlacePointer.insideRect(vector2.new(300, 599), position, size), false)
		expect.equal(PlacePointer.insideRect(vector2.new(100, 600), position, vector2.new(0, 0)), false)
	end)

	t.test("hover keeps a held green spot (CM2-DECORPLACE-BARPATH)", function()
		-- valid then red hover keeps the valid spot; valid then valid moves; a held red spot follows.
		expect.equal(PlacePointer.hoverMoves(true, false), false)
		expect.equal(PlacePointer.hoverMoves(true, true), true)
		expect.equal(PlacePointer.hoverMoves(false, false), true)
		expect.equal(PlacePointer.hoverMoves(false, true), true)
	end)

	t.test("arm window", function()
		expect.equal(PlacePointer.armed(10, 10.29), false)
		expect.equal(PlacePointer.armed(10, 10.31), true)
	end)

	t.test("button needs its own press", function()
		expect.equal(PlacePointer.confirmAllowed("button", 10, 11, nil), false)
		expect.equal(PlacePointer.confirmAllowed("button", 10, 11, 9.9), false)
		expect.equal(PlacePointer.confirmAllowed("button", 10, 11, 10.5), true)
		expect.equal(PlacePointer.confirmAllowed("button", 10, 10.1, 10.05), false)
	end)

	t.test("click, key and hook only need the arm", function()
		local sources: { PlacePointer.Source } = { "click", "key", "hook" }
		for _, source in sources do
			expect.equal(PlacePointer.confirmAllowed(source, 10, 10.1, nil), false)
			expect.equal(PlacePointer.confirmAllowed(source, 10, 10.5, nil), true)
		end
	end)

	-- CM2-HOTFIX1-A: a left click places once armed; a right click also has to be a tap.
	t.test("mouseConfirm", function()
		expect.equal(PlacePointer.mouseConfirm("left", 10, 10.1, 0, 0), false)
		expect.equal(PlacePointer.mouseConfirm("left", 10, 10.5, 0, 0), true)
		expect.equal(PlacePointer.mouseConfirm("right", 10, 10.5, 0.1, 5), true)
		expect.equal(PlacePointer.mouseConfirm("right", 10, 10.5, 0.3, 0), false)
		expect.equal(PlacePointer.mouseConfirm("right", 10, 10.5, 0.1, 12), false)
		expect.equal(PlacePointer.mouseConfirm("right", 10, 10.1, 0.1, 5), false)
	end)
end
