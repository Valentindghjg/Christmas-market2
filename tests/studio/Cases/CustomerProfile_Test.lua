--!strict
return function(t)
	local CustomerProfile = require(game:GetService("ReplicatedStorage").Shared.CustomerProfile)
	local expect = t.expect

	t.test("creates deterministic server customer preferences", function()
		local first = CustomerProfile.create(1)
		local repeatFirst = CustomerProfile.create(1)
		expect.equal(first.id, "npc:1")
		expect.equal(first.preferredSpeciesId, repeatFirst.preferredSpeciesId)
		expect.equal(first.budget, repeatFirst.budget)
		expect.truthy(first.patienceSeconds >= 12)
	end)

	t.test("requires budget compatibility for any known tree (CM2-SALE2)", function()
		local profile = CustomerProfile.create(1)
		expect.truthy(CustomerProfile.canPurchase(profile, { speciesId = "FrasierFir", sizeId = "Small" }, 65))
		expect.truthy(CustomerProfile.canPurchase(profile, { speciesId = "NobleFir", sizeId = "Small" }, 150))
		expect.falsy(CustomerProfile.canPurchase(profile, { speciesId = "NobleFir", sizeId = "Small" }, 151))
		expect.falsy(CustomerProfile.canPurchase(profile, { speciesId = "FrasierFir", sizeId = "Small" }, 999))
		expect.falsy(CustomerProfile.canPurchase(profile, { speciesId = "Pine", sizeId = "Small" }, 1))
	end)

	t.test("budgetFor scales the budget percent to any tree's benchmark (CM2-SALE2)", function()
		local p8 = CustomerProfile.create(8)
		expect.equal(p8.budgetPercent, 150)
		expect.equal(CustomerProfile.budgetFor(p8, "NobleFir", "Large"), 359)
		expect.equal(CustomerProfile.budgetFor(p8, "Pine", "Medium"), nil)
		expect.equal(CustomerProfile.budgetFor(nil, "DouglasFir", "Medium"), nil)
		expect.equal(CustomerProfile.create(5).budgetPercent, 99)
		for number = 1, 71 do
			local profile = CustomerProfile.create(number)
			expect.equal(
				CustomerProfile.budgetFor(profile, profile.preferredSpeciesId, profile.preferredSizeId),
				profile.budget
			)
		end
	end)

	t.test("interestIn grades species and size matches (CM2-SALE2)", function()
		local p8 = CustomerProfile.create(8)
		expect.equal(CustomerProfile.interestIn(p8, { speciesId = "DouglasFir", sizeId = "Medium" }), 1)
		expect.equal(CustomerProfile.interestIn(p8, { speciesId = "DouglasFir", sizeId = "Large" }), 0.85)
		expect.equal(CustomerProfile.interestIn(p8, { speciesId = "FrasierFir", sizeId = "Medium" }), 0.75)
		expect.equal(CustomerProfile.interestIn(p8, { speciesId = "FrasierFir", sizeId = "Large" }), 0.65)
		expect.equal(CustomerProfile.interestIn(p8, nil), 0)
	end)

	t.test("cycles customer preferences through all four starter species", function()
		local expected = { "FrasierFir", "NobleFir", "BlueSpruce", "DouglasFir" }
		for number, speciesId in ipairs(expected) do
			local profile = CustomerProfile.create(number)
			expect.equal(profile.preferredSpeciesId, speciesId)
			expect.equal(profile.preferredSizeId, "Small")
		end
		local five = CustomerProfile.create(5)
		expect.equal(five.preferredSpeciesId, "FrasierFir")
		expect.equal(five.preferredSizeId, "Medium")
		local eight = CustomerProfile.create(8)
		expect.equal(eight.preferredSpeciesId, "DouglasFir")
		expect.equal(eight.preferredSizeId, "Medium")
	end)

	-- CM2-G7: budgets are 85-155 % of the benchmark of the preferred species and size.
	t.test("budgets follow the size benchmark", function()
		local Economy = require(game:GetService("ReplicatedStorage").Shared.Economy)
		expect.equal(CustomerProfile.create(1).budget, 131)
		expect.equal(CustomerProfile.create(8).budget, 210)
		expect.equal(CustomerProfile.create(12).budget, 268)
		for number = 1, 71 do
			local profile = CustomerProfile.create(number)
			local typical = Economy.typicalPrice(profile.preferredSpeciesId, profile.preferredSizeId) :: number
			expect.truthy(profile.budget >= math.floor(typical * 0.85))
			expect.truthy(profile.budget <= math.ceil(typical * 1.55))
		end
	end)

	-- CM2-G9d D6: HQ 2 appends its species to the cycle; HQ 1 profiles stay unchanged.
	t.test("HQ 2 widens the cycle", function()
		for n = 1, 12 do
			local plain = CustomerProfile.create(n)
			local hqOne = CustomerProfile.create(n, 1)
			expect.equal(plain.preferredSpeciesId, hqOne.preferredSpeciesId)
			expect.equal(plain.preferredSizeId, hqOne.preferredSizeId)
			expect.equal(plain.budget, hqOne.budget)
			expect.equal(plain.budgetPercent, hqOne.budgetPercent)
			expect.equal(plain.patienceSeconds, hqOne.patienceSeconds)
		end
		expect.equal(CustomerProfile.create(5, 2).preferredSpeciesId, "BalsamFir")
		expect.equal(CustomerProfile.create(8, 2).preferredSpeciesId, "ConcolorFir")
	end)

	-- CM2-G9d-c: HQ 3 appends its species; HQ 2 profiles stay unchanged.
	t.test("HQ 3 widens the cycle", function()
		expect.equal(CustomerProfile.create(9, 3).preferredSpeciesId, "SerbianSpruce")
		expect.equal(CustomerProfile.create(12, 3).preferredSpeciesId, "SpanishFir")
		for n = 1, 8 do
			local two = CustomerProfile.create(n, 2)
			local three = CustomerProfile.create(n, 3)
			expect.equal(two.preferredSpeciesId, three.preferredSpeciesId)
		end
	end)

	-- CM2-G9d-c: HQ 4 appends its species; HQ 3 profiles stay unchanged.
	t.test("HQ 4 widens the cycle", function()
		expect.equal(CustomerProfile.create(13, 4).preferredSpeciesId, "GoldenSpruce")
		expect.equal(CustomerProfile.create(16, 4).preferredSpeciesId, "GiantNobleFir")
		for n = 1, 12 do
			local three = CustomerProfile.create(n, 3)
			local four = CustomerProfile.create(n, 4)
			expect.equal(three.preferredSpeciesId, four.preferredSpeciesId)
		end
	end)

	-- CM2-V2-SPT R4: every customer wants a special tree like an exact match.
	t.test("a special tree interests every customer", function()
		local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
		for number = 1, 12 do
			local profile = CustomerProfile.create(number, 4)
			for _, sizeId in ipairs({ "Small", "Medium", "Large" }) do
				for _, speciesId in ipairs({ "FrostcrownFir", "HollyberrySpruce" }) do
					local placement = { speciesId = speciesId, sizeId = sizeId }
					expect.equal(CustomerProfile.interestIn(profile, placement), GameConfig.SpecialTrees.Interest)
					expect.equal(CustomerProfile.interestIn(profile, placement), 1)
				end
			end
			expect.falsy(GameConfig.isSpecial(profile.preferredSpeciesId))
		end
	end)
end
