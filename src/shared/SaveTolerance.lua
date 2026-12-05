--!strict
-- Save tolerance (CM2-SAVETOLERANT, docs/plans/CM2-SAVETOLERANT.md). A save from a newer build
-- (known schema, unknown ids) keeps loading: `hold` moves the entries this build does not know
-- into the opaque save field `unknownHeld`, `restore` puts back what this build knows again.
-- Pure, never errors on any shape; values move by reference and are never rebuilt or computed
-- (except the crate count sum). `unknownHeld` is never read at runtime nor sent by a client.
local AdventCalendar = require(script.Parent.AdventCalendar)
local DecorFootprint = require(script.Parent.DecorFootprint)
local GameConfig = require(script.Parent.GameConfig)
local GoalLadder = require(script.Parent.GoalLadder)
local Purchases = require(script.Parent.Purchases)
local Receiving = require(script.Parent.Receiving)
local Tutorial = require(script.Parent.Tutorial)

local SaveTolerance = {}

-- Older saves cannot hold future ids; their chain steps reshape fields.
SaveTolerance.MIN_SCHEMA = 29

local MAX_BAY_QUANTITY = 1000
local PROGRESSION_FIELDS = { "lotExpansion", "parkingTier", "hqLevel", "electricNetter" }
-- CM2-REBIRTH A7: the held parts a rebirth resets.
local REBIRTH_RESET_PARTS = { "trees", "stock", "customerOrders", "supplierOrders", "progression" }

local function isFiniteInteger(value: unknown): boolean
	return type(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and value == math.floor(value)
end

local function progressionMax(field: string): number
	local config = GameConfig.Progression
	if field == "lotExpansion" then
		return config.LotExpansion.maxLevel
	elseif field == "parkingTier" then
		return config.Parking.maxTier
	elseif field == "hqLevel" then
		return config.HQ.maxLevel
	end
	return 1 -- electricNetter
end

-- Predicates (step 1) --------------------------------------------------------------------------

local function unknownDecor(id: unknown): boolean
	return type(id) == "string" and not AdventCalendar.isDecorItem(id)
end

local function unknownPlaced(entry: unknown): boolean
	return type(entry) == "table"
		and type((entry :: any).itemId) == "string"
		and DecorFootprint.size((entry :: any).itemId) == nil
end

local function unknownSpecies(speciesId: unknown): boolean
	return type(speciesId) == "string" and speciesId ~= "" and GameConfig.Trees[speciesId] == nil
end

local function unknownSize(sizeId: unknown): boolean
	return type(sizeId) == "string" and not GameConfig.isValidSize(sizeId)
end

-- A placed tree or an order (customer or supplier) with an unknown species or size.
local function unknownEntry(value: unknown): boolean
	return type(value) == "table" and (unknownSpecies((value :: any).speciesId) or unknownSize((value :: any).sizeId))
end

local function knownSpecies(speciesId: unknown): boolean
	return type(speciesId) == "string" and GameConfig.Trees[speciesId] ~= nil
end

local function knownEntry(value: unknown): boolean
	return type(value) == "table"
		and knownSpecies((value :: any).speciesId)
		and GameConfig.isValidSize((value :: any).sizeId)
end

-- Helpers --------------------------------------------------------------------------------------

-- The held sub-table `name`, created on first use; nil when the stored field is not a table
-- (a corrupt `unknownHeld` stays as it is, so validate keeps refusing it).
local function bucket(state: any, name: string): any
	local held = state.unknownHeld
	if held == nil then
		held = {}
		state.unknownHeld = held
	elseif type(held) ~= "table" then
		return nil
	end
	local sub = held[name]
	if sub == nil then
		sub = {}
		held[name] = sub
	elseif type(sub) ~= "table" then
		return nil
	end
	return sub
end

-- The root may hold scalar parts (goalStep); nil when the root is not a table.
local function root(state: any): any
	local held = state.unknownHeld
	if held == nil then
		held = {}
		state.unknownHeld = held
	elseif type(held) ~= "table" then
		return nil
	end
	return held
end

local function sortedKeys(map: { [any]: any }): { any }
	local keys = {}
	for key in pairs(map) do
		table.insert(keys, key)
	end
	table.sort(keys, function(a, b)
		return tostring(a) < tostring(b)
	end)
	return keys
end

-- Moves every counts pair of `bay` into held.stock as { bay = index, ... }; `onlyUnknownSizes`
-- moves only the pairs with an unknown size. Returns the pairs moved.
local function holdBayPairs(state: any, index: number, bay: any, onlyUnknownSizes: boolean): number
	local counts = bay.counts
	if type(counts) ~= "table" then
		return 0
	end
	local moved = 0
	for _, sizeId in ipairs(sortedKeys(counts)) do
		if not onlyUnknownSizes or unknownSize(sizeId) then
			local stock = bucket(state, "stock")
			if stock == nil then
				return moved
			end
			table.insert(stock, { bay = index, speciesId = bay.speciesId, sizeId = sizeId, quantity = counts[sizeId] })
			counts[sizeId] = nil
			moved += 1
		end
	end
	return moved
end

-- Moves the map entries of `source` matching `predicate` into held[name][key]; the live value
-- replaces a held one on a key clash.
local function holdMap(state: any, source: unknown, name: string, predicate: (unknown) -> boolean): number
	if type(source) ~= "table" then
		return 0
	end
	local moved = 0
	for _, key in ipairs(sortedKeys(source :: any)) do
		local value = (source :: any)[key]
		if predicate(value) then
			local target = bucket(state, name)
			if target == nil then
				return moved
			end
			target[key] = value;
			(source :: any)[key] = nil
			moved += 1
		end
	end
	return moved
end

-- Step 2: moves the unknown entries into unknownHeld; returns the count moved.
function SaveTolerance.hold(state: any): number
	if type(state) ~= "table" then
		return 0
	end
	if state.unknownHeld ~= nil and type(state.unknownHeld) ~= "table" then
		return 0
	end
	local moved = 0

	-- Crate decor.
	local crate = state.decorInventory
	if type(crate) == "table" then
		for _, id in ipairs(sortedKeys(crate)) do
			if unknownDecor(id) then
				local decor = bucket(state, "decor")
				if decor == nil then
					break
				end
				local live = crate[id]
				local previous = decor[id]
				if isFiniteInteger(previous) and isFiniteInteger(live) then
					decor[id] = previous + live
				else
					decor[id] = live
				end
				crate[id] = nil
				moved += 1
			end
		end
	end

	-- Placed decor (removed in place, so the live order and any other keys stay).
	local placements = state.decorPlacements
	if type(placements) == "table" then
		local indices = {}
		for index, entry in ipairs(placements) do
			if unknownPlaced(entry) then
				table.insert(indices, index)
			end
		end
		if #indices > 0 then
			local placed = bucket(state, "placedDecor")
			if placed ~= nil then
				for _, index in ipairs(indices) do
					table.insert(placed, placements[index])
				end
				for position = #indices, 1, -1 do
					table.remove(placements, indices[position])
				end
				moved += #indices
			end
		end
	end

	-- Bays.
	local bays = state.bays
	if type(bays) == "table" then
		local extra = {}
		for key, bay in pairs(bays) do
			if isFiniteInteger(key) and (key < 1 or key > Receiving.BayCount) and type(bay) == "table" then
				table.insert(extra, key)
			end
		end
		table.sort(extra)
		for _, key in ipairs(extra) do
			local bay = bays[key]
			moved += holdBayPairs(state, key, bay, false)
			-- Removed once every pair is held (a corrupt held stock keeps the bay, so validate refuses).
			if type(bay.counts) ~= "table" or next(bay.counts) == nil then
				bays[key] = nil
			end
		end
		for index = 1, Receiving.BayCount do
			local bay = bays[index]
			if type(bay) == "table" then
				if unknownSpecies(bay.speciesId) then
					moved += holdBayPairs(state, index, bay, false)
					if type(bay.counts) ~= "table" or next(bay.counts) == nil then
						bays[index] = { speciesId = "", counts = {} }
					end
				elseif knownSpecies(bay.speciesId) then
					moved += holdBayPairs(state, index, bay, true)
				end
			end
		end
	end

	-- Placed trees, customer and supplier orders.
	local layout = state.layout
	if type(layout) == "table" then
		moved += holdMap(state, layout.placements, "trees", unknownEntry)
	end
	moved += holdMap(state, state.customerOrders, "customerOrders", unknownEntry)
	moved += holdMap(state, state.pendingOrders, "supplierOrders", unknownEntry)

	-- Boosts.
	local purchases = state.purchases
	if type(purchases) == "table" then
		local boosts = purchases.boosts
		if type(boosts) == "table" then
			for _, key in ipairs(sortedKeys(boosts)) do
				if Purchases.BOOST_KEYS[key] == nil then
					local held = bucket(state, "boosts")
					if held == nil then
						break
					end
					held[key] = boosts[key]
					boosts[key] = nil
					moved += 1
				end
			end
		end
	end

	-- Tutorial step.
	local tutorial = state.tutorial
	if type(tutorial) == "table" and type(tutorial.step) == "string" and not Tutorial.isStep(tutorial.step) then
		local held = root(state)
		if held ~= nil then
			held.tutorial = tutorial
			state.tutorial = Tutorial.new(false)
			moved += 1
		end
	end

	-- Progression levels above this build's maxima.
	local progression = state.progression
	if type(progression) == "table" then
		for _, field in ipairs(PROGRESSION_FIELDS) do
			local value = progression[field]
			local maximum = progressionMax(field)
			if isFiniteInteger(value) and value > maximum then
				local held = bucket(state, "progression")
				if held == nil then
					break
				end
				local previous = held[field]
				held[field] = math.max(if isFiniteInteger(previous) then previous else value, value)
				progression[field] = maximum
				moved += 1
			end
		end
	end

	-- Goal ladder step above the ladder.
	local onboarding = state.onboarding
	if type(onboarding) == "table" then
		local step = onboarding.goalStep
		if isFiniteInteger(step) and step > GoalLadder.count() then
			local held = root(state)
			if held ~= nil then
				local previous = held.goalStep
				held.goalStep = math.max(if isFiniteInteger(previous) then previous else step, step)
				onboarding.goalStep = GoalLadder.count()
				moved += 1
			end
		end
	end

	return moved
end

-- Restore helpers --------------------------------------------------------------------------------

local function isEmptyBay(bay: any): boolean
	return type(bay) == "table" and bay.speciesId == "" and type(bay.counts) == "table" and next(bay.counts) == nil
end

local function bayAccepts(bay: any, speciesId: string): boolean
	return type(bay) == "table" and type(bay.counts) == "table" and (bay.speciesId == speciesId or isEmptyBay(bay))
end

local function targetBay(bays: any, entry: any): number?
	local wanted = entry.bay
	if
		isFiniteInteger(wanted)
		and wanted >= 1
		and wanted <= Receiving.BayCount
		and bayAccepts(bays[wanted], entry.speciesId)
	then
		return wanted
	end
	for index = 1, Receiving.BayCount do
		local bay = bays[index]
		if type(bay) == "table" and type(bay.counts) == "table" and bay.speciesId == entry.speciesId then
			return index
		end
	end
	for index = 1, Receiving.BayCount do
		if isEmptyBay(bays[index]) then
			return index
		end
	end
	return nil
end

local function usesParkingSpace(orders: any, space: unknown): boolean
	for _, order in pairs(orders) do
		if type(order) == "table" and order.parkingSpace == space then
			return true
		end
	end
	return false
end

local function countOf(map: any): number
	local count = 0
	for _ in pairs(map) do
		count += 1
	end
	return count
end

-- Empty sub-tables and an empty root become nil.
local function prune(state: any)
	local held = state.unknownHeld
	if type(held) ~= "table" then
		return
	end
	for _, key in ipairs(sortedKeys(held)) do
		local value = held[key]
		if type(value) == "table" and next(value) == nil then
			held[key] = nil
		end
	end
	if next(held) == nil then
		state.unknownHeld = nil
	end
end

-- Step 3: puts back the held entries this build knows; returns the count restored.
function SaveTolerance.restore(state: any): number
	if type(state) ~= "table" or type(state.unknownHeld) ~= "table" then
		return 0
	end
	local held = state.unknownHeld
	local restored = 0

	-- Crate decor.
	local decor = held.decor
	local crate = state.decorInventory
	if type(decor) == "table" and type(crate) == "table" then
		for _, id in ipairs(sortedKeys(decor)) do
			local count = decor[id]
			if AdventCalendar.isDecorItem(id) and isFiniteInteger(count) and count >= 1 then
				local live = crate[id]
				local base = if isFiniteInteger(live) then live else 0
				crate[id] = math.min(base + count, GameConfig.Advent.DecorMaxCount)
				decor[id] = nil
				restored += 1
			end
		end
	end

	-- Placed decor: appended; DecorPlacement.normalize returns a misfit to the crate.
	local placedDecor = held.placedDecor
	if type(placedDecor) == "table" and type(state.decorPlacements) == "table" then
		local kept = {}
		for _, entry in ipairs(placedDecor) do
			if type(entry) == "table" and DecorFootprint.size(entry.itemId) ~= nil then
				table.insert(state.decorPlacements, entry)
				restored += 1
			else
				table.insert(kept, entry)
			end
		end
		held.placedDecor = kept
	end

	-- Placed trees become stock entries (never back on the lot: the spot may be taken).
	local trees = held.trees
	if type(trees) == "table" then
		for _, id in ipairs(sortedKeys(trees)) do
			local tree = trees[id]
			if knownEntry(tree) then
				if held.stock == nil then
					held.stock = {}
				end
				if type(held.stock) == "table" then
					table.insert(
						held.stock,
						{ bay = nil, speciesId = tree.speciesId, sizeId = tree.sizeId, quantity = 1 }
					)
					trees[id] = nil
				end
			end
		end
	end

	-- Stock into bays.
	local stock = held.stock
	local bays = state.bays
	if type(stock) == "table" and type(bays) == "table" then
		local kept = {}
		for _, entry in ipairs(stock) do
			local target = if knownEntry(entry)
					and isFiniteInteger(entry.quantity)
					and entry.quantity >= 1
				then targetBay(bays, entry)
				else nil
			if target ~= nil then
				local bay = bays[target]
				local current = bay.counts[entry.sizeId]
				local have = if isFiniteInteger(current) then current else 0
				local add = math.max(0, math.min(entry.quantity, MAX_BAY_QUANTITY - have))
				if add > 0 then
					bay.counts[entry.sizeId] = have + add
					bay.speciesId = entry.speciesId
					restored += 1
				end
				if add < entry.quantity then
					entry.quantity -= add
					table.insert(kept, entry)
				end
			else
				table.insert(kept, entry)
			end
		end
		held.stock = kept
	end

	-- Customer orders.
	local customerOrders = held.customerOrders
	local liveCustomers = state.customerOrders
	if type(customerOrders) == "table" and type(liveCustomers) == "table" then
		for _, key in ipairs(sortedKeys(customerOrders)) do
			local order = customerOrders[key]
			if
				knownEntry(order)
				and liveCustomers[key] == nil
				and countOf(liveCustomers) < GameConfig.Customers.MaxOpenCustomerOrders
				and not usesParkingSpace(liveCustomers, order.parkingSpace)
			then
				liveCustomers[key] = order
				customerOrders[key] = nil
				restored += 1
			end
		end
	end

	-- Supplier orders (Receiving.normalize assigns a bay).
	local supplierOrders = held.supplierOrders
	local pending = state.pendingOrders
	if type(supplierOrders) == "table" and type(pending) == "table" then
		for _, key in ipairs(sortedKeys(supplierOrders)) do
			local order = supplierOrders[key]
			if knownEntry(order) and pending[key] == nil then
				pending[key] = order
				supplierOrders[key] = nil
				restored += 1
			end
		end
	end

	-- Boosts.
	local boosts = held.boosts
	local liveBoosts = if type(state.purchases) == "table" then state.purchases.boosts else nil
	if type(boosts) == "table" and type(liveBoosts) == "table" then
		for _, key in ipairs(sortedKeys(boosts)) do
			if Purchases.BOOST_KEYS[key] ~= nil and liveBoosts[key] == nil then
				liveBoosts[key] = boosts[key]
				boosts[key] = nil
				restored += 1
			end
		end
	end

	-- Tutorial.
	local tutorial = held.tutorial
	if type(tutorial) == "table" and Tutorial.isStep(tutorial.step) then
		state.tutorial = tutorial
		held.tutorial = nil
		restored += 1
	end

	-- Progression levels this build reaches again.
	local progression = held.progression
	local liveProgression = state.progression
	if type(progression) == "table" and type(liveProgression) == "table" then
		for _, field in ipairs(PROGRESSION_FIELDS) do
			local value = progression[field]
			if isFiniteInteger(value) and value <= progressionMax(field) then
				local live = liveProgression[field]
				liveProgression[field] = if isFiniteInteger(live) then math.max(live, value) else value
				progression[field] = nil
				restored += 1
			end
		end
	end

	-- Goal ladder step.
	local goalStep = held.goalStep
	if isFiniteInteger(goalStep) and goalStep <= GoalLadder.count() and type(state.onboarding) == "table" then
		local live = state.onboarding.goalStep
		state.onboarding.goalStep = math.max(if isFiniteInteger(live) then live else 0, goalStep)
		held.goalStep = nil
		restored += 1
	end

	prune(state)
	return restored
end

-- CM2-REBIRTH A7: a rebirth resets the market, so the held parts it resets go too (trees, stock,
-- customer and supplier orders, progression); held placed decor with a string item id goes back to
-- the held crate (+1 each, RB5); the held crate, boosts, tutorial, goal step and every unnamed key
-- stay. A no-op unless `unknownHeld` is a table.
function SaveTolerance.afterRebirth(state: any)
	if type(state) ~= "table" or type(state.unknownHeld) ~= "table" then
		return
	end
	local held = state.unknownHeld
	for _, key in ipairs(REBIRTH_RESET_PARTS) do
		held[key] = nil
	end

	-- Placed decor into the held crate; a non-table held crate keeps them placed.
	local placedDecor = held.placedDecor
	if type(placedDecor) == "table" and (held.decor == nil or type(held.decor) == "table") then
		local kept = {}
		for _, entry in ipairs(placedDecor) do
			local itemId = if type(entry) == "table" then entry.itemId else nil
			local decor = held.decor
			local previous = if type(itemId) == "string" and type(decor) == "table" then decor[itemId] else nil
			if type(itemId) == "string" and (previous == nil or isFiniteInteger(previous)) then
				if decor == nil then
					decor = {}
					held.decor = decor
				end
				decor[itemId] = (if previous == nil then 0 else previous) + 1
			else
				table.insert(kept, entry)
			end
		end
		held.placedDecor = kept
	end

	prune(state)
end

-- Step 4: opaque; never deep-checked, so it can never lock a save.
function SaveTolerance.isValid(value: unknown): boolean
	return value == nil or type(value) == "table"
end

return SaveTolerance
