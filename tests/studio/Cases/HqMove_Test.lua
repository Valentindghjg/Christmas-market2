--!strict
-- CM2-32/33b: the HQ move spot check (H3, H5) and the move on the save (H6, H7).
-- CM2-LAYOUTFREE-b: Fixture.Move per fixture (the Stand alone, a checkout, the Netting, busy codes).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local HqFrame = require(Shared:WaitForChild("HqFrame"))
	local HqMove = require(Shared:WaitForChild("HqMove"))
	local GameConfig = require(Shared:WaitForChild("GameConfig")) -- CM2-LAYOUTFREE-b
	local expect = t.expect

	local V0 = { x = -8, z = -12, yaw = 0 }
	local V270 = { x = -11, z = -4, yaw = 270 }
	local V90 = { x = -9, z = -4, yaw = 90 }

	-- A test save: break area at candidate 3 (candidate 1 sits in V270's Checkout3).
	local function stateAt(lotExpansion: number, hqLevel: number?)
		local state = BusinessState.new("personal:77", 77)
		state.breakArea = { x = 25.5, z = -22, rotation = 0 }
		state.progression.lotExpansion = lotExpansion
		state.progression.hqLevel = hqLevel or 1
		return state
	end

	-- The code of the Stand at `spot` (CM2-LAYOUTFREE-b: the HQ alone), or of fixture `id`.
	local function codeAt(state, spot, id: string?): string
		local ok, code = HqMove.check(state, id or "Stand", spot)
		return if ok then "ok" else tostring(code)
	end

	local function deepEqual(a: any, b: any): boolean
		if type(a) ~= "table" or type(b) ~= "table" then
			return a == b or (a ~= a and b ~= b)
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

	t.test("valid", function()
		for level = 0, 6 do
			for hqLevel = 1, 4 do
				expect.equal(codeAt(stateAt(level, hqLevel), HqFrame.defaultOf("Stand")), "ok")
			end
		end
		expect.equal(codeAt(stateAt(0), V0), "ok")
		-- CM2-LAYOUTFREE-b: the Stand turned alone closes the aisle to the default counters (H5).
		expect.equal(codeAt(stateAt(0), V270), "HqUnreachable")
		expect.equal(codeAt(stateAt(1, 2), V90), "HqUnreachable")
		-- CM2-LAYOUTFREE-b: a migrated group passes fixture by fixture.
		for _, p in ipairs({ V0, V270, V90 }) do
			local state = stateAt(1)
			state.fixtures = HqFrame.migrateLayout(p)
			for _, id in ipairs({ "Stand", "Checkout", "Checkout2", "Checkout3", "Netting" }) do
				expect.equal(codeAt(state, state.fixtures[id], id), "ok")
			end
		end
	end)

	t.test("blocked", function()
		expect.equal(codeAt(stateAt(0), { x = -8, z = 2, yaw = 0 }), "KeepClear")
		expect.equal(codeAt(stateAt(0), { x = -8, z = -20, yaw = 0 }), "OutsideLot")
		expect.equal(codeAt(stateAt(1), { x = -8, z = -20, yaw = 0 }), "ok")
		expect.equal(codeAt(stateAt(3), { x = 5, z = -36, yaw = 0 }), "KeepClear")
		expect.equal(codeAt(stateAt(0), { x = -8, z = -4, yaw = 45 }), "InvalidPlacement")
		local withTree = stateAt(0)
		withTree.layout.placements.p1 = {
			speciesId = "DouglasFir",
			sizeId = "Small",
			transform = { x = -8, y = 0, z = -22, rotation = 0 },
		}
		expect.equal(codeAt(withTree, V0), "TooClose")
		local withDecor = stateAt(0)
		withDecor.decorPlacements = { { id = "decor:g_000001", itemId = "MarketGiftPile", x = -8, z = -22, yaw = 0 } }
		expect.equal(codeAt(withDecor, V0), "TooClose")
		local withArea = stateAt(0)
		withArea.breakArea = { x = -8, z = -22, rotation = 0 }
		expect.equal(codeAt(withArea, V0), "KeepClear")
	end)

	local function stand(spot)
		return { fixtureId = "Stand", x = spot.x, z = spot.z, yaw = spot.yaw }
	end

	t.test("move", function()
		local state = stateAt(0)
		local ok, data = HqMove.move(state, stand(V0), false)
		expect.truthy(ok)
		expect.equal(state.fixtures.Stand.x, V0.x)
		expect.equal(state.fixtures.Stand.z, V0.z)
		expect.equal(state.fixtures.Stand.yaw, 0)
		expect.truthy(data ~= state.fixtures.Stand)
		expect.truthy(deepEqual(data, state.fixtures.Stand))
		expect.truthy(BusinessState.validate(state))
		-- The own spot passes again.
		expect.truthy((HqMove.move(state, stand(V0), false)))
		local before = deepCopy(state)
		local busy, busyCode = HqMove.move(state, stand(V270), true)
		expect.falsy(busy)
		expect.equal(busyCode, "HqBusy")
		expect.truthy(deepEqual(state, before))
		local blocked, blockedCode = HqMove.move(state, stand({ x = -8, z = 2, yaw = 0 }), false)
		expect.falsy(blocked)
		expect.equal(blockedCode, "KeepClear")
		expect.truthy(deepEqual(state, before))
		local bad, badCode = HqMove.move(state, stand({ x = 0.5, z = -4, yaw = 0 }), false)
		expect.falsy(bad)
		expect.equal(badCode, "InvalidPlacement")
		expect.truthy(deepEqual(state, before))
	end)

	-- CM2-LAYOUTFREE-b ---------------------------------------------------------------------------

	local CHECKOUT2_FREE = { x = 12, z = 18, yaw = 0 }

	t.test("each fixture fits at its default spot", function()
		local input = { lotExpansion = 0, trees = {}, decor = {}, hq = HqFrame.defaultLayout() }
		for _, id in ipairs(GameConfig.HqMove.FixtureIds) do
			local ok, code = HqMove.checkInput(input, id, HqFrame.defaultOf(id))
			expect.equal(if ok then "ok" else tostring(code), "ok")
		end
	end)

	t.test("a checkout moves alone", function()
		local state = stateAt(0)
		local before = deepCopy(state)
		local ok, data = HqMove.move(state, {
			fixtureId = "Checkout2",
			x = CHECKOUT2_FREE.x,
			z = CHECKOUT2_FREE.z,
			yaw = CHECKOUT2_FREE.yaw,
		}, false)
		expect.truthy(ok)
		expect.truthy(deepEqual(data, CHECKOUT2_FREE))
		before.fixtures.Checkout2 = deepCopy(CHECKOUT2_FREE)
		expect.truthy(deepEqual(state, before))
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("refusals per fixture", function()
		local state = stateAt(0)
		local before = deepCopy(state)
		local function code(payload): string
			local ok, result = HqMove.move(state, payload, false)
			return if ok then "ok" else tostring(result)
		end
		expect.equal(code({ fixtureId = "Bays", x = 36, z = -13, yaw = 0 }), "UnknownFixture")
		expect.equal(code({ fixtureId = "Checkout2", x = 12, z = 19, yaw = 45 }), "InvalidPlacement")
		expect.equal(code({ fixtureId = "Checkout", x = -8, z = -4, yaw = 0 }), "KeepClear")
		state.layout.placements.p1 = {
			speciesId = "DouglasFir",
			sizeId = "Small",
			transform = { x = 12, y = 0, z = 20, rotation = 0 },
		}
		before.layout.placements.p1 = deepCopy(state.layout.placements.p1)
		expect.equal(
			code({ fixtureId = "Checkout2", x = CHECKOUT2_FREE.x, z = CHECKOUT2_FREE.z, yaw = CHECKOUT2_FREE.yaw }),
			"TooClose"
		)
		expect.truthy(deepEqual(state, before))
	end)

	t.test("netting only home inside the work yard", function()
		local state = stateAt(0)
		expect.equal(codeAt(state, { x = 28, z = -20, yaw = 0 }, "Netting"), "KeepClear")
		expect.equal(codeAt(state, HqFrame.defaultOf("Netting"), "Netting"), "ok")
		local yard = GameConfig.HqMove.WorkYard
		local found: { x: number, z: number, yaw: number }? = nil
		for x = -40, 40, 2 do
			for z = -26, 26, 2 do
				local spot = { x = x, z = z, yaw = 0 }
				if found == nil and codeAt(state, spot, "Netting") == "ok" then
					found = spot
				end
			end
		end
		expect.truthy(found ~= nil)
		local spot = found :: { x: number, z: number, yaw: number }
		local inYard = spot.x > yard.minX and spot.x < yard.maxX and spot.z > yard.minZ and spot.z < yard.maxZ
		expect.falsy(inYard)
	end)

	t.test("busy codes", function()
		local state = stateAt(0)
		local before = deepCopy(state)
		local netting, nettingCode = HqMove.move(state, { fixtureId = "Netting", x = 36, z = 5, yaw = 0 }, true)
		expect.falsy(netting)
		expect.equal(nettingCode, "NetBusy")
		local hq, hqCode = HqMove.move(state, stand(V0), true)
		expect.falsy(hq)
		expect.equal(hqCode, "HqBusy")
		expect.truthy(deepEqual(state, before))
	end)
end
