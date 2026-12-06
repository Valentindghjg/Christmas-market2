--!strict
-- CM2-SAVETOLERANT: saves keep unknown ids in unknownHeld instead of failing to load.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local GoalLadder = require(Shared:WaitForChild("GoalLadder"))
	local Receiving = require(Shared:WaitForChild("Receiving"))
	local SaveTolerance = require(Shared:WaitForChild("SaveTolerance"))
	local Tutorial = require(Shared:WaitForChild("Tutorial"))
	local expect = t.expect

	local COMPANY_ID = "save:x"
	local LOT_MAX = GameConfig.Progression.LotExpansion.maxLevel

	local function fresh(): any
		return BusinessState.new(COMPANY_ID, 42)
	end

	local function load(state: any): any
		local migrated, reason = BusinessState.migrate(state, COMPANY_ID, 42)
		expect.equal(reason, nil)
		expect.truthy(migrated)
		return migrated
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

	local function futureTree(): any
		return { speciesId = "FutureFir", sizeId = "Medium", transform = { x = 0, y = 0, z = 0, rotation = 0 } }
	end

	local function customerOrder(number: number, speciesId: string, parkingSpace: number): any
		return {
			orderNumber = number,
			speciesId = speciesId,
			sizeId = "Small",
			heightTenths = 55,
			salePrice = 66,
			soldAt = 100,
			expiresAt = 220,
			parkingSpace = parkingSpace,
			queueSeconds = 0,
		}
	end

	local function supplierOrder(speciesId: string, sizeId: string): any
		return { speciesId = speciesId, sizeId = sizeId, quantity = 1, status = "Pending", dueAt = 0, createdAt = 0 }
	end

	-- A state with one unknown entry of every held part.
	local function futureState(): any
		local state = fresh()
		state.decorInventory = { FutureDecor = 2, MarketGiftPile = 1 }
		state.decorPlacements = { { id = "decor:f_000001", itemId = "FutureDecor", x = 0, z = 0, yaw = 0 } }
		state.bays[2] = { speciesId = "FutureFir", counts = { Medium = 3 } }
		state.layout.placements["placement:f"] = futureTree()
		state.customerOrders["1"] = customerOrder(1, "FutureFir", 1)
		state.nextOrderNumber = 2
		state.pendingOrders["order:f"] = supplierOrder("FutureFir", "Medium")
		state.purchases.boosts.FutureBoost = 30
		state.tutorial = { step = "FutureStep", skipped = false }
		state.progression.lotExpansion = LOT_MAX + 1
		state.onboarding.goalStep = GoalLadder.count() + 2
		return state
	end

	t.test("holds unknown decor", function()
		local state = fresh()
		state.decorInventory = { FutureDecor = 2, MarketGiftPile = 1 }
		local future = { id = "decor:f_000001", itemId = "FutureDecor", x = 0, z = 0, yaw = 0 }
		local known = { id = "decor:a_000001", itemId = "MarketGiftPile", x = -30, z = 0, yaw = 0 }
		state.decorPlacements = { future, known }
		local loaded = load(state)
		expect.truthy(BusinessState.validate(loaded))
		local held = loaded.unknownHeld
		expect.equal(held.decor.FutureDecor, 2)
		expect.truthy(deepEqual(held.placedDecor[1], future))
		expect.equal(#held.placedDecor, 1)
		expect.equal(#loaded.decorPlacements, 1)
		expect.equal(loaded.decorPlacements[1].itemId, "MarketGiftPile")
		expect.equal(loaded.decorInventory.FutureDecor, nil)
		expect.equal(loaded.decorInventory.MarketGiftPile, 1)
	end)

	t.test("holds unknown species and sizes", function()
		local state = fresh()
		state.bays[1] = { speciesId = "DouglasFir", counts = { Medium = 2, Huge = 1 } }
		state.bays[2] = { speciesId = "FutureFir", counts = { Medium = 3 } }
		state.layout.placements["placement:f"] = futureTree()
		state.customerOrders["1"] = customerOrder(1, "FutureFir", 1)
		state.nextOrderNumber = 2
		state.pendingOrders["order:f"] = supplierOrder("FutureFir", "Medium")
		local loaded = load(state)
		expect.truthy(BusinessState.validate(loaded))
		local held = loaded.unknownHeld
		expect.equal(#held.stock, 2)
		expect.equal(held.stock[1].bay, 1)
		expect.equal(held.stock[1].sizeId, "Huge")
		expect.equal(held.stock[1].quantity, 1)
		expect.equal(held.stock[2].bay, 2)
		expect.equal(held.stock[2].speciesId, "FutureFir")
		expect.equal(held.stock[2].quantity, 3)
		expect.equal(held.trees["placement:f"].speciesId, "FutureFir")
		expect.equal(held.customerOrders["1"].speciesId, "FutureFir")
		expect.equal(held.supplierOrders["order:f"].speciesId, "FutureFir")
		expect.equal(loaded.bays[2].speciesId, "")
		expect.equal(next(loaded.bays[2].counts), nil)
		expect.equal(loaded.bays[1].speciesId, "DouglasFir")
		expect.equal(loaded.bays[1].counts.Medium, 2)
		expect.equal(loaded.bays[1].counts.Huge, nil)
		expect.equal(loaded.layout.placements["placement:f"], nil)
		expect.equal(loaded.customerOrders["1"], nil)
		expect.equal(loaded.pendingOrders["order:f"], nil)
	end)

	t.test("holds an extra bay", function()
		local state = fresh()
		state.bays[Receiving.BayCount + 1] = { speciesId = "DouglasFir", counts = { Medium = 1 } }
		local loaded = load(state)
		expect.truthy(BusinessState.validate(loaded))
		expect.equal(loaded.unknownHeld.stock[1].bay, Receiving.BayCount + 1)
		expect.equal(loaded.unknownHeld.stock[1].quantity, 1)
		expect.equal(loaded.bays[Receiving.BayCount + 1], nil)
	end)

	t.test("holds boost, step, levels", function()
		local state = fresh()
		state.purchases.boosts.FutureBoost = 30
		state.tutorial = { step = "FutureStep", skipped = false }
		state.progression.lotExpansion = LOT_MAX + 1
		state.onboarding.goalStep = GoalLadder.count() + 2
		local loaded = load(state)
		expect.truthy(BusinessState.validate(loaded))
		local held = loaded.unknownHeld
		expect.equal(held.boosts.FutureBoost, 30)
		expect.equal(held.tutorial.step, "FutureStep")
		expect.equal(held.progression.lotExpansion, LOT_MAX + 1)
		expect.equal(held.goalStep, GoalLadder.count() + 2)
		expect.equal(loaded.purchases.boosts.FutureBoost, nil)
		expect.equal(loaded.tutorial.step, "Done")
		expect.equal(loaded.progression.lotExpansion, LOT_MAX)
		expect.equal(loaded.onboarding.goalStep, GoalLadder.count())
	end)

	t.test("format-only parts stay in place", function()
		local state = fresh()
		state.purchases.owned.FutureProduct = 1
		state.eventPurchases.FutureEvent = { FutureItem = 1 }
		state.mediumPrices.FutureFir = 50
		state.supplier.stock["FutureFir:Medium"] = 5
		state.staff.FutureRole = 1
		state.futureField = { note = "x" }
		local loaded = load(state)
		expect.truthy(BusinessState.validate(loaded))
		expect.equal(loaded.purchases.owned.FutureProduct, 1)
		expect.equal(loaded.eventPurchases.FutureEvent.FutureItem, 1)
		expect.equal(loaded.mediumPrices.FutureFir, 50)
		expect.equal(loaded.supplier.stock["FutureFir:Medium"], 5)
		expect.equal(loaded.staff.FutureRole, 1)
		expect.equal(loaded.futureField.note, "x")
		expect.equal(loaded.unknownHeld, nil)
	end)

	t.test("round trip at the current schema", function()
		local first = load(futureState())
		expect.truthy(BusinessState.validate(first))
		local heldFirst = deepCopy(first.unknownHeld)
		first.cash += 10
		local cash = first.cash
		local second = load(deepCopy(first))
		local third = load(second)
		expect.truthy(BusinessState.validate(third))
		expect.truthy(deepEqual(third.unknownHeld, heldFirst))
		expect.equal(#third.unknownHeld.stock, 1)
		expect.equal(#third.unknownHeld.placedDecor, 1)
		expect.equal(third.cash, cash)
		expect.equal(third.decorInventory.MarketGiftPile, 1)
		expect.equal(third.decorInventory.FutureDecor, nil)
		expect.equal(third.progression.lotExpansion, LOT_MAX)
		expect.equal(third.tutorial.step, "Done")
	end)

	t.test("restore puts known entries back", function()
		local state = fresh()
		local maxCount = GameConfig.Advent.DecorMaxCount
		state.decorInventory.MarketGiftPile = maxCount - 2
		state.purchases.boosts.CashX2 = nil
		state.progression.lotExpansion = 0
		state.unknownHeld = {
			decor = { MarketGiftPile = 5 },
			stock = { { bay = 3, speciesId = "DouglasFir", sizeId = "Medium", quantity = 4 } },
			trees = {
				["placement:t"] = {
					speciesId = "DouglasFir",
					sizeId = "Large",
					transform = { x = 0, y = 0, z = 0, rotation = 0 },
				},
			},
			supplierOrders = { ["order:s"] = supplierOrder("DouglasFir", "Small") },
			boosts = { CashX2 = 120 },
			tutorial = { step = Tutorial.Steps[2], skipped = false },
			progression = { lotExpansion = LOT_MAX },
			goalStep = GoalLadder.count(),
		}
		local loaded = load(state)
		expect.truthy(BusinessState.validate(loaded))
		expect.equal(loaded.unknownHeld, nil)
		expect.equal(loaded.decorInventory.MarketGiftPile, maxCount)
		expect.equal(loaded.bays[3].speciesId, "DouglasFir")
		expect.equal(loaded.bays[3].counts.Medium, 4)
		expect.equal(loaded.bays[3].counts.Large, 1)
		expect.equal(loaded.layout.placements["placement:t"], nil)
		expect.truthy(loaded.pendingOrders["order:s"])
		expect.equal(loaded.purchases.boosts.CashX2, 120)
		expect.equal(loaded.tutorial.step, Tutorial.Steps[2])
		expect.equal(loaded.progression.lotExpansion, LOT_MAX)
		expect.equal(loaded.onboarding.goalStep, GoalLadder.count())
	end)

	t.test("restore keeps what does not fit", function()
		local state = fresh()
		for index = 1, Receiving.BayCount do
			state.bays[index] = { speciesId = "FrasierFir", counts = { Small = 1 } }
		end
		state.customerOrders["1"] = customerOrder(1, "FrasierFir", 1)
		state.nextOrderNumber = 3
		state.unknownHeld = {
			stock = { { bay = 1, speciesId = "DouglasFir", sizeId = "Medium", quantity = 2 } },
			customerOrders = { ["2"] = customerOrder(2, "DouglasFir", 1) },
		}
		local loaded = load(state)
		expect.truthy(BusinessState.validate(loaded))
		expect.equal(#loaded.unknownHeld.stock, 1)
		expect.equal(loaded.unknownHeld.stock[1].quantity, 2)
		expect.equal(loaded.unknownHeld.customerOrders["2"].orderNumber, 2)
		expect.equal(loaded.customerOrders["2"], nil)
		for index = 1, Receiving.BayCount do
			expect.equal(loaded.bays[index].speciesId, "FrasierFir")
			expect.equal(loaded.bays[index].counts.Medium, nil)
		end
	end)

	-- CM2-REBIRTH A7: a rebirth drops the held parts it resets and keeps the rest.
	t.test("afterRebirth", function()
		local state = fresh()
		local placedKnown = { id = "decor:f_000001", itemId = "X", x = 0, z = 0, yaw = 0 }
		local placedOdd = { itemId = 5 }
		state.unknownHeld = {
			decor = { X = 2 },
			placedDecor = { placedKnown, placedOdd },
			trees = { ["placement:f"] = futureTree() },
			stock = { { bay = 1, speciesId = "FutureFir", sizeId = "Medium", quantity = 3 } },
			customerOrders = { ["1"] = customerOrder(1, "FutureFir", 1) },
			supplierOrders = { ["order:f"] = supplierOrder("FutureFir", "Medium") },
			progression = { lotExpansion = LOT_MAX + 1 },
			boosts = { FutureBoost = 30 },
			tutorial = { step = "FutureStep", skipped = false },
			goalStep = GoalLadder.count() + 2,
			futureThing = { note = "x" },
		}
		SaveTolerance.afterRebirth(state)
		local held = state.unknownHeld
		expect.equal(held.trees, nil)
		expect.equal(held.stock, nil)
		expect.equal(held.customerOrders, nil)
		expect.equal(held.supplierOrders, nil)
		expect.equal(held.progression, nil)
		local expected = {
			decor = { X = 3 },
			placedDecor = { { itemId = 5 } },
			boosts = { FutureBoost = 30 },
			tutorial = { step = "FutureStep", skipped = false },
			goalStep = GoalLadder.count() + 2,
			futureThing = { note = "x" },
		}
		expect.truthy(deepEqual(held, expected))
		expect.equal(held.placedDecor[1], placedOdd)

		-- Only reset parts: the field goes.
		local resetOnly = fresh()
		resetOnly.unknownHeld = {
			trees = { ["placement:f"] = futureTree() },
			stock = { { bay = 1, speciesId = "FutureFir", sizeId = "Medium", quantity = 3 } },
			progression = { hqLevel = 9 },
		}
		SaveTolerance.afterRebirth(resetOnly)
		expect.equal(resetOnly.unknownHeld, nil)

		-- Nothing held or a corrupt field: unchanged, no error.
		local none = fresh()
		SaveTolerance.afterRebirth(none)
		expect.equal(none.unknownHeld, nil)
		local corrupt = fresh()
		corrupt.unknownHeld = "bad"
		SaveTolerance.afterRebirth(corrupt)
		expect.equal(corrupt.unknownHeld, "bad")
		SaveTolerance.afterRebirth(nil)

		-- A non-table held crate keeps the placed decor.
		local oddCrate = fresh()
		oddCrate.unknownHeld = { decor = "bad", placedDecor = { { itemId = "X" } } }
		SaveTolerance.afterRebirth(oddCrate)
		expect.equal(oddCrate.unknownHeld.decor, "bad")
		expect.equal(#oddCrate.unknownHeld.placedDecor, 1)
	end)

	t.test("clean save has no field", function()
		local loaded = load(fresh())
		expect.equal(loaded.unknownHeld, nil)
		expect.falsy(SaveTolerance.isValid(5))
		expect.truthy(SaveTolerance.isValid(nil))
		expect.truthy(SaveTolerance.isValid({}))
	end)
end
