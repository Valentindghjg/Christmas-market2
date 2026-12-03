--!strict
-- CM2-COCOA1: the vending machine as a placement item (R1), its flag crate, the load-time
-- normalize and validate (R7), the stand and face points (R3) and the buyer roll (R4).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local CocoaMachine = require(Shared:WaitForChild("CocoaMachine"))
	local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
	local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))
	local expect = t.expect

	local ID = "CocoaMachine"
	local EPS = 1e-9

	local function newState()
		return BusinessState.new("save:cocoa", 42)
	end

	local function entry(id: string, x: number, z: number, yaw: number)
		return { id = id, itemId = ID, x = x, z = z, yaw = yaw }
	end

	local function near(a: number, b: number)
		expect.truthy(math.abs(a - b) < EPS)
	end

	t.test("footprint", function()
		local size = DecorFootprint.size(ID)
		expect.truthy(size ~= nil)
		local s = size :: DecorFootprint.Size
		expect.equal(s.sizeX, 4)
		expect.equal(s.sizeZ, 6)
		expect.equal(s.height, 7)
		expect.truthy(table.find(DecorFootprint.ids(), ID) ~= nil)
		expect.equal(CocoaMachine.ID, ID)
		expect.truthy(CocoaMachine.isMachine(ID))
		expect.falsy(CocoaMachine.isMachine("MarketGiftPile"))
	end)

	t.test("crate count", function()
		local state = newState()
		expect.equal(CocoaMachine.crateCount(state), 0)
		state.cocoaMachine = true
		expect.equal(CocoaMachine.crateCount(state), 1)
		table.insert(state.decorPlacements, entry("decor:c1", -30, 0, 0))
		expect.equal(CocoaMachine.crateCount(state), 0)
		expect.truthy(CocoaMachine.placed(state) ~= nil)
	end)

	t.test("place and pick up", function()
		local state = newState()
		expect.equal(DecorPlacement.place(state, { itemId = ID, x = -30, z = 0, yaw = 0 }, "decor:c1", true), false)
		state.cocoaMachine = true
		local ok, result = DecorPlacement.place(state, { itemId = ID, x = -30, z = 0, yaw = 0 }, "decor:c1", true)
		expect.truthy(ok)
		expect.equal(result.count, 0)
		expect.equal(state.decorInventory[ID], nil)
		expect.equal(#state.decorPlacements, 1)
		local again, code = DecorPlacement.place(state, { itemId = ID, x = -30, z = 12, yaw = 0 }, "decor:c2", true)
		expect.falsy(again)
		expect.equal(code, "NotInCrate")
		local picked, back = DecorPlacement.pickUp(state, "decor:c1")
		expect.truthy(picked)
		expect.equal(back.count, 1)
		expect.equal(back.itemId, ID)
		expect.equal(#state.decorPlacements, 0)
		expect.equal(state.decorInventory[ID], nil)
		expect.equal(CocoaMachine.crateCount(state), 1)
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("normalize", function()
		local unowned = newState()
		unowned.decorInventory.MarketGiftPile = 2
		unowned.decorPlacements = { entry("decor:c1", -30, 0, 0) }
		DecorPlacement.normalize(unowned)
		expect.equal(#unowned.decorPlacements, 0)
		expect.equal(unowned.decorInventory[ID], nil)
		expect.equal(unowned.decorInventory.MarketGiftPile, 2)
		expect.truthy(BusinessState.validate(unowned))

		local two = newState()
		two.cocoaMachine = true
		two.decorPlacements = { entry("decor:c1", -30, 0, 0), entry("decor:c2", -30, 12, 0) }
		DecorPlacement.normalize(two)
		expect.equal(#two.decorPlacements, 1)
		expect.equal(two.decorPlacements[1].id, "decor:c1")
		expect.equal(two.decorInventory[ID], nil)
		expect.equal(next(two.decorInventory), nil)
		expect.truthy(BusinessState.validate(two))
	end)

	t.test("isValid", function()
		local state = newState()
		expect.truthy(CocoaMachine.isValid(state))
		state.cocoaMachine = 1 :: any
		expect.falsy(CocoaMachine.isValid(state))
		expect.falsy(BusinessState.validate(state))
		state.cocoaMachine = true
		state.decorPlacements = { entry("decor:c1", -30, 0, 0), entry("decor:c2", -30, 12, 0) }
		expect.falsy(CocoaMachine.isValid(state))
		state.decorPlacements = { entry("decor:c1", -30, 0, 0) }
		expect.truthy(CocoaMachine.isValid(state))
		state.cocoaMachine = false
		expect.falsy(CocoaMachine.isValid(state))
		expect.falsy(BusinessState.validate(state))
	end)

	t.test("spots", function()
		local half = math.sqrt(0.5)
		for _, facing in ipairs({ 1, -1 }) do
			local stand, face = CocoaMachine.spots(entry("decor:c1", 10, 4, 0), facing)
			near(stand.x, 10)
			near(stand.z, 5.5)
			near(face.x, 10)
			near(face.z, 3)
			stand, face = CocoaMachine.spots(entry("decor:c1", 10, 4, 90), facing)
			near(stand.x, 10 + facing * 1.5)
			near(stand.z, 4)
			near(face.x, 10 - facing * 1.0)
			near(face.z, 4)
			stand, face = CocoaMachine.spots(entry("decor:c1", 10, 4, 45), facing)
			near(stand.x, 10 + facing * half * 1.5)
			near(stand.z, 4 + half * 1.5)
			near(face.x, 10 - facing * half * 1.0)
			near(face.z, 4 - half * 1.0)
		end
	end)

	t.test("isBuyer", function()
		expect.truthy(CocoaMachine.isBuyer(0.2499))
		expect.falsy(CocoaMachine.isBuyer(0.25))
	end)
end
