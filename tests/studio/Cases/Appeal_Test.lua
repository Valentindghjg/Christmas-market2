--!strict
-- CM2-35a: lot appeal target, slow advance, the 5 s step cap, the price tolerance and validation.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Appeal = require(Shared:WaitForChild("Appeal"))
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local expect = t.expect

	local EPS = 1e-9

	local function near(a: number, b: number)
		if math.abs(a - b) >= EPS then
			error(string.format("expected %.12f, got %.12f", b, a))
		end
	end

	-- 4 trees in 3 kinds (species x size) on the Starter Lot: target 31.25.
	local function fourTrees()
		local state = BusinessState.new("personal:42", 42)
		state.layout.placements.a = { speciesId = "FrasierFir", sizeId = "Small" }
		state.layout.placements.b = { speciesId = "FrasierFir", sizeId = "Small" }
		state.layout.placements.c = { speciesId = "FrasierFir", sizeId = "Medium" }
		state.layout.placements.d = { speciesId = "DouglasFir", sizeId = "Medium" }
		return state
	end

	t.test("target from display and kinds", function()
		local state = fourTrees()
		local displayed, kinds = Appeal.counts(state)
		expect.equal(displayed, 4)
		expect.equal(kinds, 3)
		expect.equal(Appeal.target(state), 31.25)
		expect.equal(Appeal.target(BusinessState.new("personal:42", 42)), 0)
		local full = BusinessState.new("personal:42", 42)
		local species = { "FrasierFir", "DouglasFir", "NobleFir", "BlueSpruce" }
		local sizes = { "Small", "Medium" }
		for index = 1, 16 do
			local speciesId = species[(index - 1) % 4 + 1]
			local sizeId = sizes[(index - 1) // 8 + 1]
			full.layout.placements["p" .. index] = { speciesId = speciesId, sizeId = sizeId }
		end
		local _, fullKinds = Appeal.counts(full)
		expect.equal(fullKinds, 8)
		expect.equal(Appeal.target(full), 100)
	end)

	t.test("display cap grows with land", function()
		local state = BusinessState.new("personal:42", 42)
		expect.equal(Appeal.displayCap(state), 16)
		state.progression.lotExpansion = 1
		expect.equal(Appeal.displayCap(state), 24)
		state.progression.lotExpansion = 6
		expect.equal(Appeal.displayCap(state), 64)
	end)

	t.test("builds slowly toward the target", function()
		local state = fourTrees()
		for _ = 1, 12 do
			Appeal.advance(state, 5)
		end
		near(state.appeal.lot, 2)
		for _ = 1, 1000 do
			Appeal.advance(state, 5)
		end
		expect.equal(state.appeal.lot, 31.25)
	end)

	t.test("falls when stock goes", function()
		local state = BusinessState.new("personal:42", 42)
		state.appeal.lot = 50
		-- 15 s in three 5 s ticks (one advance counts at most MaxStepSeconds): 4 x 15 / 60 = 1 point.
		expect.truthy(Appeal.advance(state, 5))
		Appeal.advance(state, 5)
		Appeal.advance(state, 5)
		near(state.appeal.lot, 49)
	end)

	t.test("one step counts at most 5 s", function()
		local state = fourTrees()
		expect.falsy(Appeal.advance(state, 3600))
		near(state.appeal.lot, 1 / 6)
		local lot = state.appeal.lot
		expect.falsy(Appeal.advance(state, 0))
		expect.falsy(Appeal.advance(state, -1))
		expect.falsy(Appeal.advance(state, 0 / 0))
		expect.equal(state.appeal.lot, lot)
	end)

	t.test("tolerance", function()
		local state = BusinessState.new("personal:42", 42)
		near(Appeal.priceTolerance(state), 1)
		state.appeal.lot = 50
		near(Appeal.priceTolerance(state), 1.01)
		state.appeal.lot = 100
		near(Appeal.priceTolerance(state), 1.02)
		state.appeal.lot = 49.9
		expect.equal(Appeal.percent(state), 49)
	end)

	t.test("validation", function()
		expect.truthy(Appeal.isValid({ lot = 0 }))
		expect.truthy(Appeal.isValid({ lot = 100 }))
		expect.falsy(Appeal.isValid({ lot = -1 }))
		expect.falsy(Appeal.isValid({ lot = 101 }))
		expect.falsy(Appeal.isValid({ lot = 0 / 0 }))
		expect.falsy(Appeal.isValid({}))
		expect.falsy(Appeal.isValid(nil))
		local state = BusinessState.new("personal:42", 42)
		state.appeal = { lot = 0 / 0 }
		expect.falsy(BusinessState.validate(state))
	end)
end
