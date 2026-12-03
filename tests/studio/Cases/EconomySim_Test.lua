--!strict
-- CM2-28 economy pacing simulation: 2 h of customer visits per HQ tier at its gate minimum (fixed rolls),
-- and the hours that income needs to fund the next HQ. Bands are PROVISIONAL (DECISION_LOG CM2-28).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Appeal = require(Shared:WaitForChild("Appeal"))
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local CustomerProfile = require(Shared:WaitForChild("CustomerProfile"))
	local CustomerSelection = require(Shared:WaitForChild("CustomerSelection"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local expect = t.expect

	local RUN_SECONDS = 7200 -- PROVISIONAL (CM2-28 model)
	local SALE_VISIT_SECONDS = 90 -- PROVISIONAL (CM2-28 model)
	local WALKOUT_SECONDS = 35 -- PROVISIONAL (CM2-28 model)
	local STARS = 4 -- PROVISIONAL (CM2-28 model): rep per sale = Reviews.ReputationByStars[STARS]
	local TARGET_HOURS = { { 0.5, 2.5 }, { 2, 6 }, { 10, 30 } } -- PROVISIONAL (CM2-28 model): index k = HQ k -> k + 1
	local LADDER = 1.25 -- PROVISIONAL (CM2-28 model)
	local SIZES = { "Small", "Medium", "Large" }

	local Progression = GameConfig.Progression

	local function simulate(hq: number)
		local tier = Progression.HQ.tiers[hq]
		local lot = tier.requiredLotExpansion
		local spaces = Progression.Parking.tiers[tier.requiredParkingTier].spaces
		local state = BusinessState.new("personal:42", 42)
		state.progression = { lotExpansion = lot, parkingTier = tier.requiredParkingTier, hqLevel = hq }
		state.reputation = if hq == 1 then GameConfig.StartingReputation else tier.requiredReputation
		local startReputation = state.reputation
		local unlocked = GameConfig.unlockedSpecies(hq)
		for _, speciesId in ipairs(unlocked) do
			state.mediumPrices[speciesId] = GameConfig.typicalMediumFor(speciesId)
		end

		-- Display: species outer loop, sizes inner, round-robin until the display cap.
		local combos = {}
		for _, speciesId in ipairs(unlocked) do
			for _, sizeId in ipairs(SIZES) do
				table.insert(combos, { speciesId = speciesId, sizeId = sizeId })
			end
		end
		local cap = Appeal.displayCap(state)
		for index = 1, cap do
			local combo = combos[((index - 1) % #combos) + 1]
			state.layout.placements[string.format("t_%03d", index)] =
				{ speciesId = combo.speciesId, sizeId = combo.sizeId }
		end

		local rep = GameConfig.Reviews.ReputationByStars[STARS]
		local cash, repGained, elapsed, visits, sales = 0, 0, 0, 0, 0
		local index = 0
		while elapsed < RUN_SECONDS * spaces do
			index += 1
			visits += 1
			local profile = CustomerProfile.create(index, hq)
			local candidate = CustomerSelection.choose(state, profile)
			local roll = (0.1 + index * 0.61803398875) % 1
			if candidate ~= nil and roll <= candidate.conversionScore then
				local placement = state.layout.placements[candidate.placementId]
				cash += candidate.salePrice - (GameConfig.wholesaleFor(placement.speciesId, placement.sizeId) :: number)
				state.reputation += rep
				repGained += rep
				sales += 1
				elapsed += SALE_VISIT_SECONDS
			else
				elapsed += WALKOUT_SECONDS
			end
		end
		local hours = RUN_SECONDS / 3600
		return {
			visits = visits,
			sales = sales,
			cashPerHour = cash / hours,
			repPerHour = repGained / hours,
			spaces = spaces,
			cap = cap,
			startReputation = startReputation,
		}
	end

	-- Cash and reputation the step from HQ k to HQ k + 1 asks for (HQ card, lot levels, parking tiers).
	local function need(k: number, startReputation: number): (number, number)
		local tiers = Progression.HQ.tiers
		local from, to = tiers[k], tiers[k + 1]
		local cash = to.cashCost
		local reputation = to.requiredReputation
		for level = from.requiredLotExpansion + 1, to.requiredLotExpansion do
			local lotLevel = Progression.LotExpansion.levels[level]
			cash += lotLevel.cashCost
			reputation = math.max(reputation, lotLevel.requiredReputation)
		end
		for tierIndex = from.requiredParkingTier + 1, to.requiredParkingTier do
			cash += Progression.Parking.tiers[tierIndex].cashCost
		end
		return cash, math.max(0, reputation - startReputation)
	end

	local results = {}
	local function run(hq: number)
		if results[hq] == nil then
			local result = simulate(hq)
			results[hq] = result
			local conv = result.sales / result.visits
			if hq < Progression.HQ.maxLevel then
				local cashNeed, repNeed = need(hq, result.startReputation)
				result.hoursCash = cashNeed / result.cashPerHour
				result.hoursRep = repNeed / result.repPerHour
				print(
					string.format(
						"[ECON] hq=%d spaces=%d display=%d visits=%d sales=%d conv=%.3f cashPerHour=%d repPerHour=%d need=%d hoursCash=%.2f hoursRep=%.2f",
						hq,
						result.spaces,
						result.cap,
						result.visits,
						result.sales,
						conv,
						result.cashPerHour,
						result.repPerHour,
						cashNeed,
						result.hoursCash,
						result.hoursRep
					)
				)
			else
				print(
					string.format(
						"[ECON] hq=%d spaces=%d display=%d visits=%d sales=%d conv=%.3f cashPerHour=%d repPerHour=%d",
						hq,
						result.spaces,
						result.cap,
						result.visits,
						result.sales,
						conv,
						result.cashPerHour,
						result.repPerHour
					)
				)
			end
		end
		return results[hq]
	end

	for k = 1, 3 do
		t.test(string.format("HQ %d funds HQ %d within the target hours (CM2-28 S%d)", k, k + 1, k), function()
			local result = run(k)
			expect.truthy(result.sales > 0)
			expect.truthy(result.hoursCash >= TARGET_HOURS[k][1])
			expect.truthy(result.hoursCash <= TARGET_HOURS[k][2])
			expect.truthy(result.hoursRep <= TARGET_HOURS[k][2])
		end)
	end

	t.test("cash per hour rises with every HQ (CM2-28 S4)", function()
		for k = 1, 2 do
			expect.truthy(run(k + 1).cashPerHour >= LADDER * run(k).cashPerHour)
		end
	end)

	t.test("HQ 4 out-earns HQ 3 (CM2-28 S5)", function()
		if #GameConfig.speciesAtHqLevel(4) == 0 then
			print("[ECON] hq=4 skipped: no HQ 4 species")
			return
		end
		expect.truthy(run(4).cashPerHour >= LADDER * run(3).cashPerHour)
	end)

	t.test("costs rise with every level (CM2-28 S6)", function()
		local levels = Progression.LotExpansion.levels
		expect.equal(#levels, 6)
		for level = 2, 6 do
			expect.truthy(levels[level].cashCost >= levels[level - 1].cashCost)
			expect.truthy(levels[level].requiredReputation >= levels[level - 1].requiredReputation)
		end
		local tiers = Progression.HQ.tiers
		for tier = 2, 4 do
			expect.truthy(tiers[tier].cashCost > tiers[tier - 1].cashCost)
		end
	end)
end
