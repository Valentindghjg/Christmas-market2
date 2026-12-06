--!strict
-- CM2-DECO3: footprints, the spot check, the gate (R1), crate moves, the load-time normalize (R5)
-- and the decor boxes that trees and the break area avoid.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local CocoaMachine = require(Shared:WaitForChild("CocoaMachine")) -- CM2-32/33a
	local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
	local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))
	local EventConfig = require(Shared:WaitForChild("EventConfig"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local HqFrame = require(Shared:WaitForChild("HqFrame")) -- CM2-LAYOUTFREE-b
	local Staff = require(Shared:WaitForChild("Staff"))
	local Stocking = require(Shared:WaitForChild("Stocking"))
	local expect = t.expect

	local GIFT = "MarketGiftPile"
	local LANTERNS = "MarketLanternRow"
	local SQRT_HALF = math.sqrt(0.5)

	-- MODEL_INTEGRATION DECO4a/4b/4c "DECO3 envelopes" (X x Z x H).
	local ENVELOPES = {
		AdventWreath = { 3, 2, 5 },
		AdventStarLantern = { 3, 3, 8 },
		AdventCandyLamp = { 3, 2, 8 },
		AdventSnowman = { 3, 3, 4 },
		AdventGingerbreadHut = { 5, 5, 5 },
		AdventReindeerSleigh = { 3, 10, 6 },
		CandleArch = { 6, 2, 4 },
		CandleLanternPost = { 2, 2, 8 },
		CandleWreathStand = { 3, 3, 4 },
		CandleMiniFir = { 3, 3, 6 },
		CandleStarSled = { 3, 5, 5 },
		FrostSnowflakeArch = { 6, 2, 6 },
		FrostIceLantern = { 2, 2, 6 },
		FrostIgloo = { 5, 5, 3 },
		FrostPolarBear = { 3, 5, 3 },
		FrostCrystalFir = { 3, 3, 7 },
	}

	-- A fake instance with the members ArtLibrary reads (as DecorShop_Test).
	local function node(className: string): any
		local value: any = { children = {} }
		function value:FindFirstChild(name)
			return self.children[name]
		end
		function value:IsA(name)
			return name == className
		end
		function value:GetAttribute(_name)
			return nil
		end
		return value
	end

	local function artRoot(id: string?): any
		local root = node("Folder")
		local folder = node("Folder")
		if id then
			folder.children[id] = node("Model")
		end
		root.children.Decor = folder
		return root
	end

	local function deepCopy(value: any): any
		if type(value) ~= "table" then
			return value
		end
		local copy = {}
		for key, inner in pairs(value) do
			copy[key] = deepCopy(inner)
		end
		return copy
	end

	local function deepEqual(a: any, b: any): boolean
		if type(a) ~= "table" or type(b) ~= "table" then
			return a == b
		end
		for key, value in pairs(a) do
			if not deepEqual(value, b[key]) then
				return false
			end
		end
		for key in pairs(b) do
			if a[key] == nil then
				return false
			end
		end
		return true
	end

	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-9
	end

	local function emptyInput(level: number?): Stocking.LayoutInput
		return { lotExpansion = level or 0, trees = {} }
	end

	local function newState()
		return BusinessState.new("personal:42", 42)
	end

	local function payload(itemId: string, x: number, z: number, yaw: number)
		return { itemId = itemId, x = x, z = z, yaw = yaw }
	end

	t.test("every crate id has a footprint", function()
		local ids = DecorFootprint.ids()
		-- CM2-COCOA1: the 25 crate ids plus the machine, last; CM2-DECORECON-b: + 9 premium ids
		expect.equal(#ids, 39) -- CM2-SEASON2-c: + 4 Winter
		expect.equal(ids[#ids], "CocoaMachine")
		local expected: { string } = {}
		for _, item in ipairs(GameConfig.DecorShop.Items) do
			table.insert(expected, item.id)
		end
		for _, id in ipairs(GameConfig.Advent.DecorItems) do
			table.insert(expected, id)
		end
		for _, event in ipairs(EventConfig.Events) do
			for _, item in ipairs(event.items) do
				for _, decor in ipairs(item.decor) do
					if table.find(expected, decor.id) == nil then
						table.insert(expected, decor.id)
					end
				end
			end
		end
		expect.equal(#expected, 29) -- CM2-SEASON2-c: + 4 Winter
		for _, id in ipairs(expected) do
			expect.truthy(table.find(ids, id) ~= nil)
			expect.truthy(DecorFootprint.size(id) ~= nil)
		end
		for _, id in ipairs(ids) do
			expect.truthy(
				table.find(expected, id) ~= nil
					or id == "CocoaMachine" -- CM2-COCOA1
					or table.find(GameConfig.PremiumDecor.Ids, id) ~= nil -- CM2-DECORECON-b
			)
			expect.equal(DecorFootprint.artPath(id), "Decor/" .. id)
		end
		for index, item in ipairs(GameConfig.DecorShop.Items) do
			expect.equal(ids[index], item.id)
			local size = DecorFootprint.size(item.id) :: any
			expect.equal(size.sizeX, item.sizeX)
			expect.equal(size.sizeZ, item.sizeZ)
			expect.equal(size.height, item.height)
		end
		for id, envelope in pairs(ENVELOPES) do
			local size = DecorFootprint.size(id) :: any
			expect.equal(size.sizeX, envelope[1])
			expect.equal(size.sizeZ, envelope[2])
			expect.equal(size.height, envelope[3])
		end
		expect.equal(DecorFootprint.size("Nope"), nil)
		expect.equal(DecorFootprint.size(5), nil)
	end)

	t.test("footprint turns with yaw", function()
		local gift = DecorFootprint.box(GIFT, 0, 0, 0) :: any
		expect.equal(gift.maxX - gift.minX, 4)
		expect.equal(gift.maxZ - gift.minZ, 4)
		local turned = DecorFootprint.box(LANTERNS, 0, 0, 90) :: any
		expect.equal(turned.maxX - turned.minX, 2)
		expect.equal(turned.maxZ - turned.minZ, 10)
		local back = DecorFootprint.box(LANTERNS, 0, 0, 270) :: any
		expect.equal(back.maxX - back.minX, 2)
		local diagonal = DecorFootprint.box(LANTERNS, 1, 2, 45) :: any
		expect.truthy(near(diagonal.maxX - 1, 6 * SQRT_HALF))
		expect.truthy(near(diagonal.maxZ - 2, 6 * SQRT_HALF))
		expect.truthy(near(1 - diagonal.minX, 6 * SQRT_HALF))
		local other = DecorFootprint.box(LANTERNS, 0, 0, 135) :: any
		expect.truthy(near(other.maxX, 6 * SQRT_HALF))
		expect.equal(DecorFootprint.box("Nope", 0, 0, 0), nil)
	end)

	t.test("lot bounds follow the level", function()
		local ok, code = DecorPlacement.check(emptyInput(0), GIFT, 0, -30, 0)
		expect.falsy(ok)
		expect.equal(code, "OutsideLot")
		expect.truthy(DecorPlacement.check(emptyInput(1), GIFT, 0, -30, 0))
		local _, side = DecorPlacement.check(emptyInput(0), GIFT, 39, -20, 0)
		expect.equal(side, "OutsideLot")
		local _, front = DecorPlacement.check(emptyInput(0), GIFT, -30, 26, 0)
		expect.equal(front, "OutsideLot")
		local _, unknown = DecorPlacement.check(emptyInput(0), "Nope", -30, 0, 0)
		expect.equal(unknown, "UnknownItem")
	end)

	t.test("keep-clear at every lot level", function()
		local boxes = table.clone(GameConfig.Placement.KeepClear) :: { any }
		table.insert(boxes, GameConfig.Customers.Npc.BrowseNettingZone)
		for level = 0, GameConfig.Progression.LotExpansion.maxLevel do
			for _, box in ipairs(boxes) do
				local x, z = (box.minX + box.maxX) / 2, (box.minZ + box.maxZ) / 2
				local ok, code = DecorPlacement.check(emptyInput(level), GIFT, x, z, 0)
				expect.falsy(ok)
				expect.equal(code, "KeepClear")
			end
			expect.truthy(DecorPlacement.check(emptyInput(level), GIFT, -30, 0, 0))
		end
	end)

	t.test("trees, decor, break area block", function()
		local trees: Stocking.LayoutInput = { lotExpansion = 0, trees = { { x = -30, z = 3.5, sizeId = "Small" } } }
		local _, treeCode = DecorPlacement.check(trees, GIFT, -30, 0, 0)
		expect.equal(treeCode, "TooClose")
		local decor: Stocking.LayoutInput =
			{ lotExpansion = 0, trees = {}, decor = { DecorFootprint.box(GIFT, -30, 3, 0) :: any } }
		local _, decorCode = DecorPlacement.check(decor, GIFT, -30, 0, 0)
		expect.equal(decorCode, "TooClose")
		local touching: Stocking.LayoutInput =
			{ lotExpansion = 0, trees = {}, decor = { DecorFootprint.box(GIFT, -30, 4, 0) :: any } }
		expect.truthy(DecorPlacement.check(touching, GIFT, -30, 0, 0))
		local area: Stocking.LayoutInput = { lotExpansion = 0, trees = {}, breakArea = { x = -30, z = 5 } }
		local _, areaCode = DecorPlacement.check(area, GIFT, -30, 0, 0)
		expect.equal(areaCode, "KeepClear")
	end)

	t.test("gate needs a model", function()
		expect.falsy(DecorPlacement.isPlaceable(GIFT, artRoot(nil)))
		expect.falsy(DecorPlacement.isPlaceable(GIFT, nil))
		expect.truthy(DecorPlacement.isPlaceable(GIFT, nil, true))
		expect.truthy(DecorPlacement.isPlaceable(GIFT, artRoot(GIFT)))
		expect.truthy(DecorPlacement.isPlaceable("AdventSnowman", artRoot("AdventSnowman")))
		expect.falsy(DecorPlacement.isPlaceable(GIFT, artRoot(GIFT), false))
		expect.falsy(DecorPlacement.isPlaceable("Nope", artRoot("Nope"), true))
		expect.falsy(DecorPlacement.isPlaceable(5, nil, true))
	end)

	t.test("place moves one out", function()
		local state = newState()
		state.decorInventory[GIFT] = 2
		local ok, result = DecorPlacement.place(state, payload(GIFT, -30, 0, 0), "decor:first_0001", true)
		expect.truthy(ok)
		expect.equal(state.decorInventory[GIFT], 1)
		expect.equal(#state.decorPlacements, 1)
		local entry = state.decorPlacements[1]
		expect.equal(entry.id, "decor:first_0001")
		expect.equal(entry.itemId, GIFT)
		expect.equal(entry.x, -30)
		expect.equal(entry.z, 0)
		expect.equal(entry.yaw, 0)
		expect.equal(result.placementId, "decor:first_0001")
		expect.equal(result.itemId, GIFT)
		expect.equal(result.x, -30)
		expect.equal(result.z, 0)
		expect.equal(result.yaw, 0)
		expect.equal(result.count, 1)
		expect.equal(result.placed, 1)
		local again, second = DecorPlacement.place(state, payload(GIFT, -30, 6, 0), "decor:second_001", true)
		expect.truthy(again)
		expect.equal(state.decorInventory[GIFT], nil)
		expect.equal(second.count, 0)
		expect.equal(second.placed, 2)
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("place refuses unchanged", function()
		local function refused(state, input, placeable: boolean, code: string)
			local before = deepCopy(state)
			local ok, result = DecorPlacement.place(state, input, "decor:refused_01", placeable)
			expect.falsy(ok)
			expect.equal(result, code)
			expect.truthy(deepEqual(state, before))
		end
		local state = newState()
		state.decorInventory[GIFT] = 1
		refused(state, payload(GIFT, -30, 0, 0), false, "UnknownItem")
		refused(state, payload("Nope", -30, 0, 0), true, "UnknownItem")
		refused(state, payload(LANTERNS, -30, 0, 0), true, "NotInCrate")
		refused(state, payload(GIFT, 35, -10, 0), true, "InvalidPlacement")
		for index = 1, GameConfig.DecorPlacement.MaxPlaced do
			table.insert(state.decorPlacements, { id = "decor:p" .. index, itemId = GIFT, x = -30, z = 0, yaw = 0 })
		end
		refused(state, payload(GIFT, -30, 10, 0), true, "DecorLimit")
	end)

	t.test("pick up returns it", function()
		local state = newState()
		state.decorInventory[GIFT] = 1
		expect.truthy(DecorPlacement.place(state, payload(GIFT, -30, 0, 0), "decor:pick_0001", true))
		local ok, result = DecorPlacement.pickUp(state, "decor:pick_0001")
		expect.truthy(ok)
		expect.equal(state.decorInventory[GIFT], 1)
		expect.equal(#state.decorPlacements, 0)
		expect.equal(result.placementId, "decor:pick_0001")
		expect.equal(result.itemId, GIFT)
		expect.equal(result.count, 1)
		expect.equal(result.placed, 0)
		local missing, code = DecorPlacement.pickUp(state, "decor:pick_0001")
		expect.falsy(missing)
		expect.equal(code, "UnknownPlacement")
		table.insert(state.decorPlacements, { id = "decor:full_0001", itemId = GIFT, x = -30, z = 0, yaw = 0 })
		state.decorInventory[GIFT] = GameConfig.Advent.DecorMaxCount
		local before = deepCopy(state)
		local full, fullCode = DecorPlacement.pickUp(state, "decor:full_0001")
		expect.falsy(full)
		expect.equal(fullCode, "DecorFull")
		expect.truthy(deepEqual(state, before))
	end)

	-- CM2-32/33a R1: Decor.Move keeps the id, the list position and the crate.
	t.test("move keeps id and crate", function()
		local state = newState()
		state.decorInventory[GIFT] = 2
		expect.truthy(DecorPlacement.place(state, payload(GIFT, -30, 0, 0), "decor:move_0001", true))
		local ok, result = DecorPlacement.move(state, { placementId = "decor:move_0001", x = -30, z = 6, yaw = 90 })
		expect.truthy(ok)
		expect.equal(#state.decorPlacements, 1)
		local entry = state.decorPlacements[1]
		expect.equal(entry.id, "decor:move_0001")
		expect.equal(entry.x, -30)
		expect.equal(entry.z, 6)
		expect.equal(entry.yaw, 90)
		expect.equal(state.decorInventory[GIFT], 1)
		expect.equal(result.placementId, "decor:move_0001")
		expect.equal(result.itemId, GIFT)
		expect.equal(result.x, -30)
		expect.equal(result.z, 6)
		expect.equal(result.yaw, 90)
		expect.equal(result.placed, 1)
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("move ignores itself", function()
		local state = newState()
		state.decorInventory[GIFT] = 1
		expect.truthy(DecorPlacement.place(state, payload(GIFT, -30, 0, 0), "decor:self_0001", true))
		local ok = DecorPlacement.move(state, { placementId = "decor:self_0001", x = -30, z = 1, yaw = 0 })
		expect.truthy(ok)
		expect.equal(state.decorPlacements[1].z, 1)
	end)

	-- CM2-32/33a A2: turning in place ignores the entry's own box.
	t.test("turn in place", function()
		local state = newState()
		state.decorInventory[GIFT] = 1
		expect.truthy(DecorPlacement.place(state, payload(GIFT, -30, 0, 0), "decor:turn_0001", true))
		expect.truthy(DecorPlacement.move(state, { placementId = "decor:turn_0001", x = -30, z = 0, yaw = 45 }))
		expect.equal(state.decorPlacements[1].yaw, 45)
		expect.truthy(DecorPlacement.move(state, { placementId = "decor:turn_0001", x = -30, z = 0, yaw = 90 }))
		expect.equal(state.decorPlacements[1].yaw, 90)
		local without = emptyInput()
		without.decor = DecorPlacement.boxes(state.decorPlacements, "decor:turn_0001")
		expect.truthy(DecorPlacement.check(without, GIFT, -30, 0, 135))
		local with = emptyInput()
		with.decor = DecorPlacement.boxes(state.decorPlacements)
		local ok, code = DecorPlacement.check(with, GIFT, -30, 0, 135)
		expect.falsy(ok)
		expect.equal(code, "TooClose")
	end)

	t.test("move refuses unchanged", function()
		local function refused(state, input, code: string)
			local before = deepCopy(state)
			local ok, result = DecorPlacement.move(state, input)
			expect.falsy(ok)
			expect.equal(result, code)
			expect.truthy(deepEqual(state, before))
		end
		local state = newState()
		state.decorInventory[GIFT] = 2
		expect.truthy(DecorPlacement.place(state, payload(GIFT, -30, 0, 0), "decor:first_0001", true))
		expect.truthy(DecorPlacement.place(state, payload(GIFT, -30, 8, 0), "decor:second_001", true))
		refused(state, { placementId = "decor:first_0001", x = -30, z = 8, yaw = 0 }, "InvalidPlacement")
		refused(state, { placementId = "decor:first_0001", x = 35, z = -10, yaw = 0 }, "InvalidPlacement")
		refused(
			state,
			{ placementId = "decor:first_0001", x = GameConfig.Placement.LotHalfWidth, z = 0, yaw = 0 },
			"InvalidPlacement"
		)
		refused(state, { placementId = "decor:nope", x = -30, z = 0, yaw = 0 }, "UnknownPlacement")
	end)

	t.test("machine moves as one", function()
		local state = newState()
		state.cocoaMachine = true
		expect.truthy(DecorPlacement.place(state, payload("CocoaMachine", -30, 0, 0), "decor:cocoa_0001", true))
		local ok = DecorPlacement.move(state, { placementId = "decor:cocoa_0001", x = -30, z = 6, yaw = 90 })
		expect.truthy(ok)
		local machines = 0
		for _, entry in ipairs(state.decorPlacements) do
			if entry.itemId == "CocoaMachine" then
				machines += 1
			end
		end
		expect.equal(machines, 1)
		expect.equal(state.cocoaMachine, true)
		expect.equal(CocoaMachine.crateCount(state), 0)
		expect.equal(state.decorInventory.CocoaMachine, nil)
	end)

	t.test("normalize returns bad entries", function()
		local state = newState()
		state.decorInventory[GIFT] = 1
		state.decorPlacements = {
			{ id = "decor:good_0001", itemId = GIFT, x = -30, z = 0, yaw = 0 },
			{ id = "decor:bad_00001", itemId = GIFT, x = 0.3, z = 0, yaw = 0 },
			{ id = "decor:bays_0001", itemId = LANTERNS, x = 35, z = -13, yaw = 0 },
			{ id = "decor:good_0001", itemId = GIFT, x = -30, z = 6, yaw = 0 },
			{ id = "decor:nope_0001", itemId = "Nope", x = -30, z = 6, yaw = 0 },
		}
		expect.equal(DecorPlacement.normalize(state), 3)
		expect.equal(#state.decorPlacements, 1)
		expect.equal(state.decorPlacements[1].id, "decor:good_0001")
		expect.equal(state.decorInventory[GIFT], 3)
		expect.equal(state.decorInventory[LANTERNS], 1)
		expect.equal(state.decorInventory.Nope, nil)
		expect.truthy(BusinessState.validate(state))

		local full = newState()
		for index = 1, GameConfig.DecorPlacement.MaxPlaced + 1 do
			table.insert(full.decorPlacements, { id = "decor:n" .. index, itemId = GIFT, x = -30, z = 0, yaw = 0 })
		end
		expect.equal(DecorPlacement.normalize(full), 1)
		expect.equal(#full.decorPlacements, GameConfig.DecorPlacement.MaxPlaced)
		expect.equal(full.decorInventory[GIFT], 1)

		local broken = newState()
		broken.decorPlacements = "none"
		expect.equal(DecorPlacement.normalize(broken), 0)
		expect.equal(next(broken.decorPlacements), nil)
	end)

	t.test("trees and break area avoid decor", function()
		local state = newState()
		state.decorInventory[GIFT] = 1
		expect.truthy(DecorPlacement.place(state, payload(GIFT, -30, 0, 0), "decor:avoid_001", true))
		local input = Stocking.layoutInput(state)
		expect.equal(#(input.decor :: { any }), 1)
		local _, treeCode = Stocking.check(input, -30, 0, "Small")
		expect.equal(treeCode, "TooClose")
		local _, areaCode = Staff.checkBreakArea(input, -30, 0)
		expect.equal(areaCode, "KeepClear")
		expect.truthy(Stocking.check(input, -30, 6, "Small"))
	end)

	-- CM2-32/33b: the HQ group's keep-clear boxes follow the HQ frame.
	t.test("moved boxes", function()
		local moved: Stocking.LayoutInput =
			{ lotExpansion = 0, trees = {}, hq = HqFrame.migrateLayout({ x = -8, z = -12, yaw = 0 }) }
		local _, defaultCode = DecorPlacement.check(emptyInput(0), GIFT, -12, 23, 0)
		expect.equal(defaultCode, "KeepClear")
		expect.truthy(DecorPlacement.check(moved, GIFT, -12, 23, 0))
		local _, code = DecorPlacement.check(moved, GIFT, -12, 10, 0)
		expect.equal(code, "KeepClear")
	end)

	-- CM2-LAYOUTFREE-b: the netting box and the browse netting zone follow the Netting.
	t.test("decor follows the moved netting zone", function()
		local layout = HqFrame.defaultLayout()
		layout.Netting = { x = 14, z = -10, yaw = 0 }
		local moved: Stocking.LayoutInput = { lotExpansion = 0, trees = {}, hq = layout }
		local _, homeCode = DecorPlacement.check(emptyInput(0), GIFT, 35, 5, 0)
		expect.equal(homeCode, "KeepClear")
		expect.truthy(DecorPlacement.check(moved, GIFT, 35, 5, 0))
		-- The zone's west strip (no machine box) moves along: x 30..32 at home, 8..10 here.
		local _, stripCode = DecorPlacement.check(moved, GIFT, 9, -10, 0)
		expect.equal(stripCode, "KeepClear")
		local _, boxCode = DecorPlacement.check(moved, GIFT, 14, -10, 0)
		expect.equal(boxCode, "KeepClear")
	end)
end
