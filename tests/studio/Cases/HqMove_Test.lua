--!strict
-- CM2-32/33b: the HQ move spot check (H3, H5) and Hq.Move on the save (H6, H7).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local HqFrame = require(Shared:WaitForChild("HqFrame"))
	local HqMove = require(Shared:WaitForChild("HqMove"))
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

	local function codeAt(state, spot): string
		local ok, code = HqMove.check(state, spot)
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
				expect.equal(codeAt(stateAt(level, hqLevel), HqFrame.default()), "ok")
			end
		end
		expect.equal(codeAt(stateAt(0), V0), "ok")
		expect.equal(codeAt(stateAt(0), V270), "ok")
		expect.equal(codeAt(stateAt(1, 2), V90), "ok")
	end)

	t.test("blocked", function()
		expect.equal(codeAt(stateAt(0), { x = -6, z = -4, yaw = 0 }), "KeepClear")
		expect.equal(codeAt(stateAt(0), { x = -8, z = -20, yaw = 0 }), "OutsideLot")
		expect.equal(codeAt(stateAt(1), { x = -8, z = -20, yaw = 0 }), "ok")
		expect.equal(codeAt(stateAt(3), { x = 4, z = -36, yaw = 0 }), "KeepClear")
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

	t.test("move", function()
		local state = stateAt(0)
		local ok, data = HqMove.move(state, { x = V0.x, z = V0.z, yaw = V0.yaw }, false)
		expect.truthy(ok)
		expect.equal(state.hqPlacement.x, V0.x)
		expect.equal(state.hqPlacement.z, V0.z)
		expect.equal(state.hqPlacement.yaw, 0)
		expect.truthy(data ~= state.hqPlacement)
		expect.truthy(deepEqual(data, state.hqPlacement))
		expect.truthy(BusinessState.validate(state))
		-- The own spot passes again.
		expect.truthy((HqMove.move(state, { x = V0.x, z = V0.z, yaw = V0.yaw }, false)))
		local before = deepCopy(state)
		local busy, busyCode = HqMove.move(state, { x = V270.x, z = V270.z, yaw = V270.yaw }, true)
		expect.falsy(busy)
		expect.equal(busyCode, "HqBusy")
		expect.truthy(deepEqual(state, before))
		local blocked, blockedCode = HqMove.move(state, { x = -6, z = -4, yaw = 0 }, false)
		expect.falsy(blocked)
		expect.equal(blockedCode, "KeepClear")
		expect.truthy(deepEqual(state, before))
		local bad, badCode = HqMove.move(state, { x = 0.5, z = -4, yaw = 0 }, false)
		expect.falsy(bad)
		expect.equal(badCode, "InvalidPlacement")
		expect.truthy(deepEqual(state, before))
	end)
end
