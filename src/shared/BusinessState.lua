--!strict
local AdventCalendar = require(script.Parent.AdventCalendar)
local Appeal = require(script.Parent.Appeal) -- CM2-35a
local CocoaMachine = require(script.Parent.CocoaMachine) -- CM2-COCOA1
local DayCycle = require(script.Parent.DayCycle)
local DecorFootprint = require(script.Parent.DecorFootprint) -- CM2-G9d-b
local DecorPlacement = require(script.Parent.DecorPlacement) -- CM2-DECO3
local EventCalendar = require(script.Parent.EventCalendar)
local GameConfig = require(script.Parent.GameConfig)
local GoalLadder = require(script.Parent.GoalLadder)
local HqFrame = require(script.Parent.HqFrame) -- CM2-32/33b
local Inventory = require(script.Parent.Inventory)
local Progression = require(script.Parent.Progression)
local Purchases = require(script.Parent.Purchases)
local QuestBoard = require(script.Parent.QuestBoard)
local Rebirth = require(script.Parent.Rebirth) -- CM2-REBIRTH
local Receiving = require(script.Parent.Receiving)
local Reviews = require(script.Parent.Reviews)
local SalesStats = require(script.Parent.SalesStats) -- CM2-35a
local SaveProfile = require(script.Parent.SaveProfile)
local SaveSummary = require(script.Parent.SaveSummary)
local SaveTolerance = require(script.Parent.SaveTolerance) -- CM2-SAVETOLERANT
local Staff = require(script.Parent.Staff)
local Stocking = require(script.Parent.Stocking)
local SupplierCart = require(script.Parent.SupplierCart)
local Tutorial = require(script.Parent.Tutorial)

local BusinessState = {}
BusinessState.SCHEMA_VERSION = 34 -- CM2-LAYOUTFREE-b

local SAVE_SIZES = { Solo = true, Duo = true, Trio = true, Quad = true }
local MEMBER_ROLES = { Owner = true, Member = true }

local function defaultSaveName(): string
	return string.format(GameConfig.Saves.DefaultNameFormat, 1)
end

-- Schema 11: a save name of 1 to NameMaxLength code points in valid UTF-8.
local function isValidSaveName(value: unknown): boolean
	if type(value) ~= "string" then
		return false
	end
	local length = utf8.len(value)
	return length ~= nil and length >= 1 and length <= GameConfig.Saves.NameMaxLength
end

local function isFiniteInteger(value: unknown): boolean
	return type(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and value == math.floor(value)
end

local function inRange(value: unknown, minimum: number, maximum: number): boolean
	return isFiniteInteger(value) and (value :: number) >= minimum and (value :: number) <= maximum
end

-- Schema 19 (CM2-G9a): the ladder levels, each an integer in its configured range.
local function validProgression(progression): boolean
	local config = GameConfig.Progression
	return type(progression) == "table"
		and inRange(progression.lotExpansion, 0, config.LotExpansion.maxLevel)
		and inRange(progression.parkingTier, 1, config.Parking.maxTier)
		and inRange(progression.hqLevel, 1, config.HQ.maxLevel)
		-- CM2-NET4: optional, nil = the manual machine
		and (progression.electricNetter == nil or inRange(progression.electricNetter, 0, 1))
end

-- Schema 12 member map with only the owner. A record without a valid owner ID gets an empty
-- map, which validate() then rejects.
local function ownerOnlyMembers(ownerUserId: unknown): { [string]: string }
	if not isFiniteInteger(ownerUserId) then
		return {}
	end
	return { [SaveProfile.userIdText(ownerUserId :: number)] = "Owner" }
end

-- Supplier stock starts at the configured base so a fresh company can order at once;
-- the first server refresh then rolls real availability.
function BusinessState.newSupplier()
	local stock = {}
	for speciesId in pairs(GameConfig.Trees) do
		for _, sizeId in ipairs(GameConfig.SizeIds) do
			stock[Inventory.key(speciesId, sizeId)] = GameConfig.Supplier.BaseStock[sizeId]
		end
	end
	return { refreshAt = 0, stock = stock, demand = {} }
end

-- Fields added in schema 10 (customer pickup orders, parking, supplier stock pool).
local function addSchema10Fields(state)
	state.customerOrders = {}
	state.nextOrderNumber = 1
	state.loadedOrders = 0
	state.missedPickups = 0
	state.drivePastCustomers = 0
	state.supplier = BusinessState.newSupplier()
end

-- Config limits can shrink between builds; trim instead of locking the player out.
local function normalizeSchema10(state)
	if type(state.supplier) == "table" and type(state.supplier.stock) == "table" then
		for key, quantity in pairs(state.supplier.stock) do
			if type(quantity) == "number" and quantity == quantity then
				state.supplier.stock[key] = math.clamp(math.floor(quantity), 0, 1000)
			end
		end
	end
	if type(state.customerOrders) == "table" then
		local numbers = {}
		for _, order in pairs(state.customerOrders) do
			if type(order) == "table" and type(order.orderNumber) == "number" then
				table.insert(numbers, order.orderNumber)
			end
		end
		table.sort(numbers)
		for index = GameConfig.Customers.MaxOpenCustomerOrders + 1, #numbers do
			state.customerOrders[tostring(numbers[index])] = nil
		end
	end
end

-- Nobody carries a tree in a freshly loaded session.
function BusinessState.clearCarried(state)
	if type(state.customerOrders) ~= "table" then
		return
	end
	for _, order in pairs(state.customerOrders) do
		if type(order) == "table" then
			order.carriedBy = nil
		end
	end
end

-- No customer NPC survives a reload (CM2-N1), so a freshly loaded session holds no reservation.
function BusinessState.clearReservations(state)
	if type(state.reservations) == "table" then
		state.reservations = {}
	end
end

-- Every configured species starts at its catalog default (validate() requires one price per species).
local function defaultMediumPrices(): { [string]: number }
	local prices = {}
	for speciesId in pairs(GameConfig.Trees) do
		prices[speciesId] = GameConfig.typicalMediumFor(speciesId) :: number
	end
	return prices
end

-- Envelope fields (_session, _deletedAt, _migratedTo, _migratedAt, _migratedFrom) belong to
-- PersistenceService; validate() ignores them.
function BusinessState.new(companyId: string?, ownerUserId: number?, saveName: string?)
	local resolvedCompanyId = companyId or "personal:0"
	local resolvedOwnerUserId = ownerUserId or 0
	return {
		schemaVersion = BusinessState.SCHEMA_VERSION,
		companyId = resolvedCompanyId,
		ownerUserId = resolvedOwnerUserId,
		saveName = saveName or defaultSaveName(),
		saveSize = "Solo",
		mode = "personal",
		members = { [SaveProfile.userIdText(resolvedOwnerUserId)] = "Owner" },
		inviteCode = nil,
		revision = 0,
		cash = GameConfig.StartingCash,
		reputation = GameConfig.StartingReputation,
		bays = Receiving.newBays(),
		pendingOrders = {},
		sales = 0,
		customerVisits = 0,
		abandonedCustomers = 0,
		walkedOutCustomers = 0,
		revenue = 0,
		spent = 0,
		history = {},
		mediumPrices = defaultMediumPrices(),
		autoPricing = false,
		recentRequests = {},
		updatedAt = 0,
		layout = { placements = {} },
		reservations = {},
		staff = { Cashier = 0, LotWorker = 0, LotManager = 0 },
		staffEnergy = Staff.newEnergy(),
		breakArea = Staff.defaultBreakArea({ layout = { placements = {} } }),
		progression = Progression.new(),
		quests = QuestBoard.new(0),
		customerOrders = {},
		nextOrderNumber = 1,
		loadedOrders = 0,
		missedPickups = 0,
		drivePastCustomers = 0,
		supplier = BusinessState.newSupplier(),
		reviews = Reviews.newReviews(),
		likes = Reviews.newLikes(),
		purchases = Purchases.new(),
		tutorial = Tutorial.new(false),
		dayCycle = DayCycle.new(),
		decorInventory = {},
		eventPurchases = {},
		-- Schema 25 (CM2-ONB3): only PersistenceService grants the starter trees.
		-- Schema 26 (CM2-NET1): netHintDone until the first tree is netted.
		onboarding = { starterGranted = false, firstDeliveryInstant = false, netHintDone = false, goalStep = 0 },
		decorPlacements = {}, -- Schema 27 (CM2-DECO3): placed decor in the lot frame
		cocoaMachine = false, -- Schema 28 (CM2-COCOA1): the vending machine is owned
		appeal = Appeal.new(), -- Schema 29 (CM2-35a): lot appeal 0..100
		salesStats = SalesStats.new(), -- Schema 29 (CM2-35a): bounded sales stats
		fixtures = HqFrame.defaultLayout(), -- Schema 34 (CM2-LAYOUTFREE-b): one spot per fixture
		rebirth = Rebirth.new(), -- Schema 33 (CM2-REBIRTH): rebirths done and paid cash
	}
end

local function isValidLegacyV1(state): boolean
	return type(state) == "table"
		and state.schemaVersion == 1
		and isFiniteInteger(state.cash)
		and state.cash >= 0
		and isFiniteInteger(state.reputation)
		and state.reputation >= 0
		and type(state.stock) == "table"
		and type(state.pendingOrders) == "table"
		and type(state.history) == "table"
		and isFiniteInteger(state.sales)
		and state.sales >= 0
		and isFiniteInteger(state.revenue)
		and state.revenue >= 0
		and isFiniteInteger(state.spent)
		and state.spent >= 0
end

-- `validate(state) and nil or "InvalidState"` always yields "InvalidState", so the
-- result pair is spelled out explicitly.
local function validated(state)
	if BusinessState.validate(state) then
		return state, nil
	end
	return nil, "InvalidState"
end

local function sales(state): number
	return if isFiniteInteger(state.sales) and state.sales > 0 then state.sales else 0
end

-- Restores any missing or corrupt per-species medium price from the catalog default.
local function backfillMediumPrices(state)
	if type(state.mediumPrices) ~= "table" then
		state.mediumPrices = {}
	end
	for speciesId in pairs(GameConfig.Trees) do
		local price = state.mediumPrices[speciesId]
		if not isFiniteInteger(price) or price < 1 then
			state.mediumPrices[speciesId] = GameConfig.typicalMediumFor(speciesId) :: number
		end
	end
end

-- CM2-G9d: a missing supplier stock key (a species added after the save) starts at the base stock.
local function backfillSupplierStock(state)
	if type(state.supplier) ~= "table" or type(state.supplier.stock) ~= "table" then
		return
	end
	local stock = state.supplier.stock
	for speciesId in pairs(GameConfig.Trees) do
		for _, sizeId in ipairs(GameConfig.SizeIds) do
			local key = Inventory.key(speciesId, sizeId)
			if stock[key] == nil then
				stock[key] = GameConfig.Supplier.BaseStock[sizeId]
			end
		end
	end
end

-- Schema 13 (CM2-G14): stored stock and pending orders move into the receiving bays; trees
-- and orders that do not fit are refunded at wholesale, so no tree value is lost.
local function applyStockMigration(state)
	local refund = Receiving.migrateStock(state)
	if refund > 0 and type(state.cash) == "number" and type(state.history) == "table" then
		state.cash += refund
		BusinessState.record(state, "MigrationRefund", refund)
	end
end

-- Migrates the original scaffold record without changing balances or stock.
local function boxesOverlap(a: Stocking.Box, b: Stocking.Box): boolean
	return a.minX < b.maxX and a.maxX > b.minX and a.minZ < b.maxZ and a.maxZ > b.minZ
end

-- CM2-LAYOUTFREE-b: the KeepClear box `id` in the save's fixture layout (older chain steps: the default).
local function framedKeepClearBox(state, id: string): Stocking.Box
	for _, framed in ipairs(HqFrame.keepClear(HqFrame.layoutOf(state))) do
		if framed.id == id then
			return { minX = framed.minX, maxX = framed.maxX, minZ = framed.minZ, maxZ = framed.maxZ }
		end
	end
	error("BusinessState: unknown KeepClear id " .. tostring(id))
end

-- Every displayed tree whose circle reaches into the KeepClear box `id` goes back to its bay, or
-- is refunded at wholesale when no bay or storage is left; a break area on the box moves to the
-- default. Returns the number of trees moved (CM2-NET1; extracted for CM2-G9d-b).
local function clearKeepClearBox(state, id: string): number
	local box = framedKeepClearBox(state, id)
	local layout = state.layout
	local placements = if type(layout) == "table" and type(layout.placements) == "table" then layout.placements else {}
	local ids: { string } = {}
	for placementId, placement in pairs(placements) do
		local transform = if type(placement) == "table" then placement.transform else nil
		if
			type(placementId) == "string"
			and type(transform) == "table"
			and type(transform.x) == "number"
			and type(transform.z) == "number"
			and Stocking.hitsBox(transform.x, transform.z, Stocking.radius(placement.sizeId), box)
		then
			table.insert(ids, placementId)
		end
	end
	table.sort(ids)
	for _, placementId in ipairs(ids) do
		local placement = placements[placementId]
		placements[placementId] = nil
		if type(state.reservations) == "table" then
			state.reservations[placementId] = nil
		end
		local speciesId, sizeId = placement.speciesId, placement.sizeId
		local bay = Receiving.storeBay(state, speciesId)
		local stored = bay ~= nil
			and BusinessState.storageUsed(state) + 1 <= BusinessState.storageCapacity(state)
			and Receiving.add(state, bay, speciesId, sizeId, 1)
		if not stored then
			local refund = GameConfig.wholesaleFor(speciesId, sizeId) or 0
			state.cash += refund
			if refund > 0 then
				BusinessState.record(state, "MigrationRefund", refund)
			end
		end
	end
	local breakBox = Stocking.breakAreaBox(state.breakArea)
	if breakBox ~= nil and boxesOverlap(breakBox, box) then
		state.breakArea = Staff.defaultBreakArea(state)
	end
	return #ids
end

-- Schema 26 (CM2-NET1): clears the KeepClear box "Netting" (clearKeepClearBox).
function BusinessState.clearNettingBox(state): number
	return clearKeepClearBox(state, "Netting")
end

-- CM2-G9d-b Amendment 1 (A2): moves a decor entry to the first free spot, x -38..38 (outer) then
-- z -25..25 (inner), both ascending in steps of 2; id and yaw stay. False when no spot is free.
local function moveDecorToFreeSpot(state, entry): boolean
	local input = Stocking.layoutInput(state)
	input.decor = DecorPlacement.boxes(state.decorPlacements, entry.id)
	for x = -38, 38, 2 do
		for z = -25, 25, 2 do
			if DecorPlacement.check(input, entry.itemId, x, z, entry.yaw) then
				entry.x = x
				entry.z = z
				return true
			end
		end
	end
	return false
end

-- Schema 31 (CM2-G9d-b): clears the KeepClear boxes "Checkout2" then "Checkout3": trees and the
-- break area as clearKeepClearBox, then every placed decor whose footprint overlaps the box goes
-- back into its crate (ids sorted); with a full crate it moves to the first free spot instead
-- (Amendment 1 A2; no free spot leaves it in place). Returns the trees moved plus the decor
-- picked up or moved.
function BusinessState.clearCheckoutBoxes(state): number
	local total = 0
	for _, id in ipairs({ "Checkout2", "Checkout3" }) do
		total += clearKeepClearBox(state, id)
		local box = Stocking.keepClearBox(id)
		local hits: { string } = {}
		if type(state.decorPlacements) == "table" then
			for _, entry in ipairs(state.decorPlacements) do
				if type(entry) == "table" and type(entry.id) == "string" then
					local footprint = if type(entry.x) == "number"
							and type(entry.z) == "number"
							and type(entry.yaw) == "number"
						then DecorFootprint.box(entry.itemId, entry.x, entry.z, entry.yaw)
						else nil
					if footprint ~= nil and boxesOverlap(footprint, box) then
						table.insert(hits, entry.id)
					end
				end
			end
		end
		table.sort(hits)
		for _, placementId in ipairs(hits) do
			local picked, code = DecorPlacement.pickUp(state, placementId)
			if picked then
				total += 1
			elseif code == "DecorFull" then
				for _, entry in ipairs(state.decorPlacements) do
					if entry.id == placementId then
						if moveDecorToFreeSpot(state, entry) then
							total += 1
						end
						break
					end
				end
			end
		end
	end
	return total
end

function BusinessState.migrate(state, companyId: string?, ownerUserId: number?)
	if type(state) ~= "table" then
		return nil, "InvalidState"
	end
	-- CM2-SAVETOLERANT: unknown ids of a newer build move into unknownHeld before the chain steps
	-- (so clearCheckoutBoxes never meets an unknown decor id). A higher schemaVersion reaches
	-- neither hold nor restore: it stays "UnsupportedSchema", load errors inside UpdateAsync and
	-- nothing is written (LoadFailed:MigrationFailed:UnsupportedSchema).
	if
		isFiniteInteger(state.schemaVersion)
		and state.schemaVersion >= SaveTolerance.MIN_SCHEMA
		and state.schemaVersion < BusinessState.SCHEMA_VERSION
	then
		SaveTolerance.hold(state)
	end
	if state.schemaVersion ~= 1 then
		backfillMediumPrices(state)
		backfillSupplierStock(state)
	end
	if state.schemaVersion == 2 then
		state.schemaVersion = 3
		state.layout = { placements = {} }
	end
	if state.schemaVersion == 3 then
		state.schemaVersion = 4
		state.staff = { Cashier = 0, LotWorker = 0 }
	end
	if state.schemaVersion == 4 then
		state.schemaVersion = 5
		state.reservations = {}
	end
	if state.schemaVersion == 5 then
		state.schemaVersion = 6
		state.autoPricing = false
	end
	if state.schemaVersion == 6 then
		state.schemaVersion = 7
		state.progression = { lotExpansion = 0, parkingSpaces = 0, hqTier = nil }
	end
	if state.schemaVersion == 7 then
		state.schemaVersion = 8
		-- validate() requires visits >= sales; records with past sales must stay loadable.
		state.customerVisits =
			math.max(isFiniteInteger(state.customerVisits) and state.customerVisits or 0, sales(state))
		state.abandonedCustomers = 0
	end
	if state.schemaVersion == 8 then
		state.schemaVersion = 9
		state.questClaims = {}
	end
	if state.schemaVersion == 9 then
		state.schemaVersion = 10
		addSchema10Fields(state)
	end
	if state.schemaVersion == 10 then
		state.schemaVersion = 11
		if not isValidSaveName(state.saveName) then
			state.saveName = defaultSaveName()
		end
		state.saveSize = "Solo"
	end
	if state.schemaVersion == 11 then
		state.schemaVersion = 12
		-- Other roles were never writable in production, so only the owner is kept.
		state.members = ownerOnlyMembers(state.ownerUserId)
		state.inviteCode = nil
	end
	if state.schemaVersion == 12 then
		state.schemaVersion = 13
		applyStockMigration(state)
	end
	if state.schemaVersion == 13 then
		state.schemaVersion = 14
		state.walkedOutCustomers = 0
	end
	if state.schemaVersion == 14 then
		state.schemaVersion = 15
		-- Schema 15 (CM2-G15): customer reviews, lot likes and the queue time of open orders.
		state.reviews = Reviews.newReviews()
		state.likes = Reviews.newLikes()
		if type(state.customerOrders) == "table" then
			for _, order in pairs(state.customerOrders) do
				if type(order) == "table" then
					order.queueSeconds = 0
				end
			end
		end
	end
	if state.schemaVersion == 15 then
		state.schemaVersion = 16
		-- Schema 16 (CM2-25/26): the Lot Manager slot, staff energy and the break area.
		if type(state.staff) == "table" then
			state.staff.LotManager = 0
		end
		state.staffEnergy = Staff.newEnergy()
		state.breakArea = Staff.defaultBreakArea(state)
	end
	if state.schemaVersion == 16 then
		state.schemaVersion = 17
		-- Schema 17 (CM2-46a): Robux purchase receipts, owned counts and boost time.
		state.purchases = Purchases.new()
	end
	if state.schemaVersion == 17 then
		state.schemaVersion = 18
		-- Schema 18 (CM2-49): tutorial progress; existing saves count as finished.
		state.tutorial = Tutorial.new(false)
	end
	if state.schemaVersion == 18 then
		state.schemaVersion = 19
		-- Schema 19 (CM2-G9a): the ladder { lotExpansion, parkingTier, hqLevel }; no money moves.
		state.progression = Progression.migrate18(state.progression)
	end
	if state.schemaVersion == 19 then
		state.schemaVersion = 20
		-- Schema 20 (CM2-G12a): the save's game day
		state.dayCycle = DayCycle.new()
	end
	if state.schemaVersion == 20 then
		state.schemaVersion = 21
		-- Schema 21 (CM2-G11): the rotating quest board replaces the scaffold quest claims.
		state.questClaims = nil
		state.quests = QuestBoard.new(0)
	end
	if state.schemaVersion == 21 then
		state.schemaVersion = 22
		-- Schema 22 (CM2-A1): the decor crate filled by the Advent calendar.
		state.decorInventory = {}
	end
	if state.schemaVersion == 22 then
		state.schemaVersion = 23
		-- Schema 23 (CM2-45): event shop purchases per save.
		state.eventPurchases = {}
	end
	if state.schemaVersion == 23 then
		state.schemaVersion = 24
		-- Schema 24 (CM2-PARK): parking tiers 1 to 4 with 1 to 4 spaces; old tiers keep every space.
		state.progression = Progression.migrate23(state.progression)
	end
	if state.schemaVersion == 24 then
		state.schemaVersion = 25
		-- Schema 25 (CM2-ONB3): onboarding record; a save still on the old first step "Order"
		-- gets the starter trees and starts at "Stock" (hands-on order).
		state.onboarding = { starterGranted = true, firstDeliveryInstant = false }
		if type(state.tutorial) == "table" and state.tutorial.step == "Order" and state.tutorial.skipped ~= true then
			state.onboarding.starterGranted = false
			if BusinessState.grantStarter(state) then
				state.tutorial.step = "Stock"
			end
			state.onboarding.starterGranted = true
		end
	end
	if state.schemaVersion == 25 then
		state.schemaVersion = 26
		-- Schema 26 (CM2-NET1): open orders count as netted by hand (expiresAt unchanged), the net
		-- hint starts unseen and the netting machine's KeepClear box is cleared.
		if type(state.customerOrders) == "table" then
			for _, order in pairs(state.customerOrders) do
				if type(order) == "table" then
					order.netStage = "netted"
					order.netMethod = "manual"
				end
			end
		end
		if type(state.onboarding) == "table" then
			state.onboarding.netHintDone = false
		end
		BusinessState.clearNettingBox(state)
	end
	if state.schemaVersion == 26 then
		state.schemaVersion = 27
		-- Schema 27 (CM2-DECO3): decor placed from the crate on the own lot.
		state.decorPlacements = {}
	end
	if state.schemaVersion == 27 then
		state.schemaVersion = 28
		-- Schema 28 (CM2-COCOA1): the hot chocolate vending machine is not owned yet.
		state.cocoaMachine = false
	end
	if state.schemaVersion == 28 then
		state.schemaVersion = 29
		-- Schema 29 (CM2-35a): lot appeal and sales stats start empty (no backfill).
		state.appeal = Appeal.new()
		state.salesStats = SalesStats.new()
	end
	-- Schema 31 (CM2-G9d-b): 30 is skipped (lane R5 reserved it; D4). The KeepClear boxes of
	-- checkout stations 2 and 3 are cleared.
	if state.schemaVersion == 29 then
		state.schemaVersion = 31
		BusinessState.clearCheckoutBoxes(state)
	end
	-- Schema 32 (CM2-32/33b): the HQ stands at today's spot.
	if state.schemaVersion == 31 then
		state.schemaVersion = 32
		state.hqPlacement = HqFrame.defaultOf("Stand")
	end
	-- Schema 33 (CM2-REBIRTH): no rebirth yet, paid cash backfilled (RB4).
	if state.schemaVersion == 32 then
		state.schemaVersion = 33
		state.rebirth = Rebirth.migrated(state)
	end
	-- Schema 34 (CM2-LAYOUTFREE-b): each fixture gets the spot the schema-33 group frame gave it.
	if state.schemaVersion == 33 then
		state.schemaVersion = 34
		state.fixtures = HqFrame.migrateLayout(HqFrame.placementOrDefault(state.hqPlacement))
		state.hqPlacement = nil
	end
	if state.schemaVersion == BusinessState.SCHEMA_VERSION then
		-- CM2-SAVETOLERANT: put back what this build knows again, then hold what it does not.
		SaveTolerance.restore(state)
		SaveTolerance.hold(state)
		if type(state.pendingOrders) == "table" then
			BusinessState.pruneCompletedOrders(state)
		end
		Receiving.normalize(state)
		BusinessState.clearCarried(state)
		-- CM2-NET3: a missing optional role energy (the Netter) loads as full energy.
		if type(state.staffEnergy) == "table" then
			for role in pairs(GameConfig.Staff.OptionalRoles) do
				if state.staffEnergy[role] == nil then
					state.staffEnergy[role] = GameConfig.Staff.Energy.Max
				end
			end
		end
		BusinessState.clearReservations(state)
		normalizeSchema10(state)
		Reviews.normalize(state)
		Purchases.normalize(state)
		DayCycle.normalize(state)
		BusinessState.clearNettingBox(state) -- CM2-NET4: the widened Netting box (idempotent)
		GoalLadder.normalize(state)
		Tutorial.reconcile(state) -- CM2-TUT5: Net/Load without an order resumes at Checkout
		DecorPlacement.normalize(state) -- CM2-DECO3 R5: invalid placements go back into the crate
		Rebirth.normalize(state) -- CM2-REBIRTH: a missing record loads as no rebirth
		return validated(state)
	end
	if not isValidLegacyV1(state) then
		return nil, "UnsupportedSchema"
	end
	state.schemaVersion = BusinessState.SCHEMA_VERSION
	state.companyId = companyId or "personal:0"
	state.ownerUserId = ownerUserId or 0
	state.saveName = defaultSaveName()
	state.saveSize = "Solo"
	state.mode = "personal"
	state.members = ownerOnlyMembers(state.ownerUserId)
	state.inviteCode = nil
	state.revision = 0
	state.autoPricing = false
	state.recentRequests = {}
	state.updatedAt = 0
	state.layout = { placements = {} }
	state.reservations = {}
	state.staff = { Cashier = 0, LotWorker = 0, LotManager = 0 }
	state.progression = Progression.migrate23(Progression.new()) -- the v1 save had the old 2 spaces
	state.customerVisits = sales(state)
	state.abandonedCustomers = 0
	state.walkedOutCustomers = 0
	state.questClaims = nil
	state.quests = QuestBoard.new(0)
	addSchema10Fields(state)
	state.reviews = Reviews.newReviews()
	state.likes = Reviews.newLikes()
	backfillMediumPrices(state)
	backfillSupplierStock(state)
	applyStockMigration(state)
	state.staffEnergy = Staff.newEnergy()
	state.breakArea = Staff.defaultBreakArea(state)
	state.purchases = Purchases.new()
	state.tutorial = Tutorial.new(false)
	state.dayCycle = DayCycle.new()
	state.decorInventory = {}
	state.eventPurchases = {}
	state.onboarding = { starterGranted = true, firstDeliveryInstant = false, netHintDone = false }
	state.decorPlacements = {} -- CM2-DECO3
	state.cocoaMachine = false -- CM2-COCOA1
	state.appeal = Appeal.new() -- CM2-35a
	state.salesStats = SalesStats.new() -- CM2-35a
	state.fixtures = HqFrame.defaultLayout() -- CM2-LAYOUTFREE-b
	state.rebirth = Rebirth.new() -- CM2-REBIRTH
	GoalLadder.normalize(state)
	return validated(state)
end

local DEMAND_TAGS = { High = true, Low = true }
-- Schema 26 (CM2-NET1): CM2-NET1 writes only "netted" / "manual"; the rest is reserved for NET3/NET4.
local NET_STAGES = { queued = true, netting = true, netted = true }
local NET_METHODS = { manual = true, electric = true }
local BREAK_AREA_ROTATIONS = { [0] = true, [90] = true, [180] = true, [270] = true }

-- Schema 16 (CM2-25/26): hired counts 0..maxCount and whole-number energy 0..Max per role.
local function validStaff(state): boolean
	if type(state.staff) ~= "table" or type(state.staffEnergy) ~= "table" then
		return false
	end
	for _, role in ipairs(GameConfig.Staff.Roles) do
		local count = state.staff[role]
		local energy = state.staffEnergy[role]
		-- CM2-NET3: optional roles may be absent (nil = 0 hired, full energy).
		if GameConfig.Staff.OptionalRoles[role] then
			if count == nil then
				count = 0
			end
			if energy == nil then
				energy = GameConfig.Staff.Energy.Max
			end
		end
		if
			not isFiniteInteger(count)
			or count < 0
			or count > GameConfig.Employees[role].maxCount
			or not isFiniteInteger(energy)
			or energy < 0
			or energy > GameConfig.Staff.Energy.Max
		then
			return false
		end
	end
	return true
end

-- The break area is not re-checked against the layout here; a save is never locked out.
local function validBreakArea(area): boolean
	local limit = GameConfig.Placement.CoordinateLimit
	return type(area) == "table"
		and type(area.x) == "number"
		and type(area.z) == "number"
		and area.x == area.x
		and area.z == area.z
		and math.abs(area.x) <= limit
		and math.abs(area.z) <= limit
		and BREAK_AREA_ROTATIONS[area.rotation] == true
end

local function validSupplier(supplier): boolean
	if
		type(supplier) ~= "table"
		or not isFiniteInteger(supplier.refreshAt)
		or supplier.refreshAt < 0
		or type(supplier.stock) ~= "table"
		or type(supplier.demand) ~= "table"
	then
		return false
	end
	for key, quantity in pairs(supplier.stock) do
		if type(key) ~= "string" or not isFiniteInteger(quantity) or quantity < 0 or quantity > 1000 then
			return false
		end
	end
	for key, tag in pairs(supplier.demand) do
		if type(key) ~= "string" or not DEMAND_TAGS[tag] then
			return false
		end
	end
	return true
end

-- CM2-NET4: optional queue times, each nil or an integer >= 0; a queued tree has queuedAt, a tree
-- in the machine queuedAt and netStartedAt, a tree on the output rack is netted electrically.
local function optionalTime(value: unknown): boolean
	return value == nil or (isFiniteInteger(value) and (value :: number) >= 0)
end

local function validElectricOrder(order): boolean
	if
		not optionalTime(order.queuedAt)
		or not optionalTime(order.netStartedAt)
		or not optionalTime(order.rackOutAt)
		or not optionalTime(order.netWaitSeconds)
	then
		return false
	end
	if order.netStage == "queued" and order.queuedAt == nil then
		return false
	end
	if order.netStage == "netting" and (order.queuedAt == nil or order.netStartedAt == nil) then
		return false
	end
	if order.rackOutAt ~= nil and (order.netStage ~= "netted" or order.netMethod ~= "electric") then
		return false
	end
	return true
end

local function validCustomerOrders(state): boolean
	if type(state.customerOrders) ~= "table" or not isFiniteInteger(state.nextOrderNumber) then
		return false
	end
	if state.nextOrderNumber < 1 then
		return false
	end
	local count = 0
	for key, order in pairs(state.customerOrders) do
		count += 1
		if
			type(key) ~= "string"
			or type(order) ~= "table"
			or not isFiniteInteger(order.orderNumber)
			or key ~= tostring(order.orderNumber)
			or order.orderNumber < 1
			or order.orderNumber >= state.nextOrderNumber
			or not GameConfig.Trees[order.speciesId]
			or not GameConfig.isValidSize(order.sizeId)
			or not isFiniteInteger(order.heightTenths)
			or not isFiniteInteger(order.salePrice)
			or order.salePrice < 0
			or not isFiniteInteger(order.soldAt)
			or not isFiniteInteger(order.expiresAt)
			or order.expiresAt < order.soldAt
			or not isFiniteInteger(order.parkingSpace)
			or order.parkingSpace < 1
			or (order.carriedBy ~= nil and not isFiniteInteger(order.carriedBy))
			-- Schema 26 (CM2-NET1): optional net stage and method
			or (order.netStage ~= nil and not NET_STAGES[order.netStage])
			or (order.netMethod ~= nil and not NET_METHODS[order.netMethod])
			or not isFiniteInteger(order.queueSeconds)
			or order.queueSeconds < 0
			or order.queueSeconds > GameConfig.Reviews.MaxQueueSeconds
			-- CM2-STORM: optional, any integer 1..10 (nil on orders saved before the storm = 1)
			or (order.stormMultiplier ~= nil and (not isFiniteInteger(order.stormMultiplier) or order.stormMultiplier < 1 or order.stormMultiplier > 10))
			or not validElectricOrder(order) -- CM2-NET4
		then
			return false
		end
	end
	return count <= GameConfig.Customers.MaxOpenCustomerOrders
end

-- Co-op saves (schema 12, CM2-S2) ------------------------------------------------------------

-- A 5-digit invite code without a leading zero.
function BusinessState.isInviteCode(value: unknown): boolean
	return type(value) == "string" and string.match(value, "^[1-9]%d%d%d%d$") ~= nil
end

function BusinessState.seatsFor(size: unknown): number?
	if type(size) ~= "string" then
		return nil
	end
	return GameConfig.Saves.Seats[size]
end

function BusinessState.memberCount(state): number
	local count = 0
	for _ in pairs(state.members) do
		count += 1
	end
	return count
end

-- code == nil is for trusted server callers only; Save.Join always passes the typed code.
function BusinessState.addMember(state, userId: number, code: string?)
	local key = SaveProfile.userIdText(userId)
	if state.members[key] ~= nil then
		return true, { outcome = "AlreadyMember", size = state.saveSize }
	end
	if code ~= nil and (state.saveSize == "Solo" or state.inviteCode ~= code) then
		return false, "InviteCodeInvalid"
	end
	local seats = BusinessState.seatsFor(state.saveSize) or 0
	if BusinessState.memberCount(state) >= seats then
		return false, "SaveFull"
	end
	state.members[key] = "Member"
	return true, { outcome = "Joined", size = state.saveSize }
end

function BusinessState.removeMember(state, userId: number)
	local key = SaveProfile.userIdText(userId)
	local role = state.members[key]
	if role == "Owner" then
		return false, "OwnerCannotLeave"
	end
	if role == nil then
		return false, "NotAMember"
	end
	state.members[key] = nil
	return true
end

-- expected is the code the caller saw; a different current code means someone changed it.
function BusinessState.setInviteCode(state, code: string?, expected: string?)
	if code ~= nil and state.saveSize == "Solo" then
		return false, "SoloHasNoCode"
	end
	if state.inviteCode ~= expected then
		return false, "CodeChanged"
	end
	state.inviteCode = code
	return true
end

-- Returns the cleared code when the save becomes Solo, so the caller can release it.
function BusinessState.setSaveSize(state, size: unknown)
	local seats = BusinessState.seatsFor(size)
	if seats == nil then
		return false, "InvalidSize"
	end
	if size == state.saveSize then
		return true, nil
	end
	if BusinessState.memberCount(state) > seats then
		return false, "SizeTooSmall"
	end
	state.saveSize = size
	if size == "Solo" then
		local previousCode = state.inviteCode
		state.inviteCode = nil
		return true, previousCode
	end
	return true, nil
end

-- Exactly one Owner at the owner's ID, only Owner/Member roles, decimal user-ID keys, at most
-- the seats of the save size; an invite code only on Duo or larger saves.
local function validMembers(state): boolean
	if type(state.members) ~= "table" then
		return false
	end
	local owners = 0
	local count = 0
	for key, role in pairs(state.members) do
		if type(key) ~= "string" or #key < 1 or #key > 19 or string.match(key, "^%d+$") == nil then
			return false
		end
		if not MEMBER_ROLES[role] then
			return false
		end
		if role == "Owner" then
			owners += 1
		end
		count += 1
	end
	if owners ~= 1 or state.members[SaveProfile.userIdText(state.ownerUserId)] ~= "Owner" then
		return false
	end
	local seats = BusinessState.seatsFor(state.saveSize)
	if seats == nil or count > seats then
		return false
	end
	if state.inviteCode ~= nil then
		if state.saveSize == "Solo" or not BusinessState.isInviteCode(state.inviteCode) then
			return false
		end
	end
	return true
end

-- Schema 13 (CM2-G14): exactly BayCount bays {speciesId, counts}. Capacity is enforced only on
-- mutation, never here, so no save gets locked out.
local function validBays(state): boolean
	local bays = state.bays
	if type(bays) ~= "table" then
		return false
	end
	local entries = 0
	for key in pairs(bays) do
		if not isFiniteInteger(key) or key < 1 or key > Receiving.BayCount then
			return false
		end
		entries += 1
	end
	if entries ~= Receiving.BayCount then
		return false
	end
	for index = 1, Receiving.BayCount do
		local bay = bays[index]
		if type(bay) ~= "table" or type(bay.speciesId) ~= "string" or type(bay.counts) ~= "table" then
			return false
		end
		if bay.speciesId ~= "" and not GameConfig.Trees[bay.speciesId] then
			return false
		end
		for sizeId, quantity in pairs(bay.counts) do
			if
				not GameConfig.isValidSize(sizeId)
				or not isFiniteInteger(quantity)
				or quantity < 1
				or quantity > 1000
			then
				return false
			end
		end
		if bay.speciesId == "" and next(bay.counts) ~= nil then
			return false
		end
	end
	return true
end

function BusinessState.validate(state)
	if type(state) ~= "table" or state.schemaVersion ~= BusinessState.SCHEMA_VERSION then
		return false
	end
	if type(state.companyId) ~= "string" or #state.companyId < 1 or #state.companyId > 128 then
		return false
	end
	if not isFiniteInteger(state.ownerUserId) or state.ownerUserId < 0 then
		return false
	end
	if not isValidSaveName(state.saveName) or not SAVE_SIZES[state.saveSize] then
		return false
	end
	if state.mode ~= "personal" and state.mode ~= "shared" then
		return false
	end
	if not validMembers(state) then
		return false
	end
	if not isFiniteInteger(state.revision) or state.revision < 0 then
		return false
	end
	if not isFiniteInteger(state.cash) or state.cash < 0 then
		return false
	end
	if not isFiniteInteger(state.reputation) or state.reputation < 0 then
		return false
	end
	if not validBays(state) or type(state.pendingOrders) ~= "table" or type(state.history) ~= "table" then
		return false
	end
	if type(state.recentRequests) ~= "table" or not isFiniteInteger(state.updatedAt) or state.updatedAt < 0 then
		return false
	end
	if type(state.autoPricing) ~= "boolean" then
		return false
	end
	if type(state.mediumPrices) ~= "table" then
		return false
	end
	for speciesId in pairs(GameConfig.Trees) do
		local price = state.mediumPrices[speciesId]
		if not isFiniteInteger(price) or price < 1 then
			return false
		end
	end
	if not validProgression(state.progression) then
		return false
	end
	if not QuestBoard.isValid(state.quests) then
		return false
	end
	if type(state.layout) ~= "table" or type(state.layout.placements) ~= "table" then
		return false
	end
	if type(state.reservations) ~= "table" then
		return false
	end
	if not validStaff(state) or not validBreakArea(state.breakArea) then
		return false
	end
	if #state.recentRequests > GameConfig.MaxHistoryEntries then
		return false
	end
	for _, request in ipairs(state.recentRequests) do
		if
			type(request) ~= "table"
			or type(request.requestId) ~= "string"
			or type(request.action) ~= "string"
			or type(request.result) ~= "string"
			or not isFiniteInteger(request.at)
			or request.at < 0
		then
			return false
		end
	end
	if not isFiniteInteger(state.sales) or state.sales < 0 then
		return false
	end
	if
		not isFiniteInteger(state.customerVisits)
		or state.customerVisits < state.sales
		or not isFiniteInteger(state.abandonedCustomers)
		or state.abandonedCustomers < 0
	then
		return false
	end
	if not isFiniteInteger(state.walkedOutCustomers) or state.walkedOutCustomers < 0 then
		return false
	end
	if not isFiniteInteger(state.revenue) or state.revenue < 0 then
		return false
	end
	for _, counter in ipairs({ state.loadedOrders, state.missedPickups, state.drivePastCustomers }) do
		if not isFiniteInteger(counter) or counter < 0 then
			return false
		end
	end
	if not validSupplier(state.supplier) or not validCustomerOrders(state) then
		return false
	end
	if not isFiniteInteger(state.spent) or state.spent < 0 then
		return false
	end
	if not Reviews.isValid(state) or not Purchases.isValid(state) then
		return false
	end
	if not Tutorial.isValid(state.tutorial) then
		return false
	end
	if not BusinessState.isOnboarding(state.onboarding) then
		return false
	end
	if not DayCycle.isValid(state.dayCycle) then
		return false
	end
	if not AdventCalendar.isDecorInventory(state.decorInventory) then
		return false
	end
	if not DecorPlacement.isPlacements(state.decorPlacements) then -- CM2-DECO3
		return false
	end
	if not CocoaMachine.isValid(state) then -- CM2-COCOA1 R7
		return false
	end
	if not Appeal.isValid(state.appeal) or not SalesStats.isValid(state.salesStats) then -- CM2-35a
		return false
	end
	if not HqFrame.isLayout(state.fixtures) then -- CM2-LAYOUTFREE-b
		return false
	end
	if not Rebirth.isValid(state.rebirth) then -- CM2-REBIRTH
		return false
	end
	if not EventCalendar.isPurchases(state.eventPurchases) then
		return false
	end
	if not SaveTolerance.isValid(state.unknownHeld) then -- CM2-SAVETOLERANT
		return false
	end
	for placementId, reservation in pairs(state.reservations) do
		if
			type(placementId) ~= "string"
			or type(reservation) ~= "table"
			or type(reservation.customerId) ~= "string"
			or #reservation.customerId < 1
			or #reservation.customerId > 128
			or not isFiniteInteger(reservation.expiresAt)
			or reservation.expiresAt < 0
			or not isFiniteInteger(reservation.salePrice)
			or reservation.salePrice < 1
			or type(state.layout.placements[placementId]) ~= "table"
		then
			return false
		end
	end
	return true
end

-- Schema 25 (CM2-ONB3): `onboarding = { starterGranted, firstDeliveryInstant }`, booleans only;
-- schema 26 (CM2-NET1) adds `netHintDone`. CM2-ONB4: optional goalStep, no bump (nil or an
-- integer 0..#GameConfig.Goals.Ladder; filled on load by `GoalLadder.normalize`).
function BusinessState.isOnboarding(value: unknown): boolean
	return type(value) == "table"
		and type((value :: any).starterGranted) == "boolean"
		and type((value :: any).firstDeliveryInstant) == "boolean"
		and type((value :: any).netHintDone) == "boolean"
		and GoalLadder.isStep((value :: any).goalStep)
end

-- CM2-ONB3: puts the starter trees into the first free bay, once per save record. No cash,
-- no `spent`, no history entry; the first supplier order afterwards arrives at once.
function BusinessState.grantStarter(state): (boolean, string?)
	if state.onboarding.starterGranted then
		return false, "AlreadyGranted"
	end
	local starter = GameConfig.Onboarding.StarterTrees
	local bay = Receiving.freeBay(state)
	if bay == nil then
		return false, "NoFreeBay"
	end
	if BusinessState.storageUsed(state) + starter.count > BusinessState.storageCapacity(state) then
		return false, "StorageFull"
	end
	if not Receiving.add(state, bay, starter.speciesId, starter.sizeId, starter.count) then
		return false, "InvalidStarter"
	end
	state.onboarding.starterGranted = true
	state.onboarding.firstDeliveryInstant = true
	return true, nil
end

-- Delivery seconds for the next supplier order: 0 with Express Sleigh or a new save's first order.
function BusinessState.deliverySecondsFor(state, perkInstant: boolean): number
	if perkInstant or state.onboarding.firstDeliveryInstant == true then
		return 0
	end
	return GameConfig.DeliverySeconds
end

-- CM2-ONB3: the first customer waits while the save has sold nothing, has trees in the bays
-- and shows no unreserved tree on the lot.
function BusinessState.holdsFirstCustomer(state): boolean
	if state.sales ~= 0 or Receiving.storedTotal(state) <= 0 then
		return false
	end
	for placementId in pairs(state.layout.placements) do
		if state.reservations[placementId] == nil then
			return false
		end
	end
	return true
end

function BusinessState.record(state, eventType: string, amount: number)
	local history = state.history
	table.insert(history, { kind = eventType, amount = amount, at = os.time() })
	while #history > GameConfig.MaxHistoryEntries do
		table.remove(history, 1)
	end
end

-- Places a server-priced supplier cart (CM2-SUP) as one atomic order: every check runs before
-- the first change, then one debit and one ledger entry. The cart is packed one species per
-- bay, at most BayCapacity trees each; each (group, size) becomes one pending record of the
-- usual shape, all sharing requestId, createdAt and dueAt. The trees land in their bays by
-- themselves at dueAt (reconcileDeliveries); costs always come from GameConfig.
-- deliverySeconds (CM2-46a) replaces GameConfig.DeliverySeconds (0 with Express Sleigh).
-- specials (CM2-V2-SPT): the save's runtime set of unlocked special tree species; nil = none.
function BusinessState.placeCart(
	state,
	requestId: string,
	lines: unknown,
	timestamp: number,
	deliverySeconds: number?,
	specials: { [string]: boolean }?
)
	if not BusinessState.validate(state) then
		return false, "InvalidState"
	end
	if type(requestId) ~= "string" or #requestId < 8 then
		return false, "InvalidOrderId"
	end
	local cart, cartError = SupplierCart.normalize(lines)
	if cart == nil then
		return false, cartError
	end
	if not isFiniteInteger(timestamp) or timestamp < 0 then
		return false, "InvalidTime"
	end
	-- CM2-G9d: species locked at this HQ level are refused before anything changes.
	-- CM2-V2-SPT: a special species without its unlock is refused the same way.
	local hq = Progression.hqLevel(state)
	for _, line in ipairs(cart) do
		if GameConfig.isSpecial(line.speciesId) and not (specials ~= nil and specials[line.speciesId] == true) then
			return false, "SpecialLocked"
		end
		if not GameConfig.speciesUnlocked(line.speciesId, hq, specials) then
			return false, "SpeciesLocked"
		end
	end
	local orderId = "order:" .. requestId
	if state.pendingOrders[orderId] then
		return false, "DuplicateOrder"
	end
	local groups = SupplierCart.pack(cart)
	local records = 0
	for _, group in ipairs(groups) do
		records += #group.lines
	end
	if BusinessState.openOrderCount(state) + records > GameConfig.MaxOpenOrders then
		return false, "TooManyOpenOrders"
	end
	-- One species per bay (OBSERVED "Bays n/4"); a bay is busy while it holds trees or an order.
	local freeBays = {}
	for index = 1, Receiving.BayCount do
		if not Receiving.isBusy(state, index) then
			table.insert(freeBays, index)
		end
	end
	if #groups > #freeBays then
		return false, "NoFreeBay"
	end
	local total = SupplierCart.total(cart)
	if BusinessState.storageUsed(state) + total > BusinessState.storageCapacity(state) then
		return false, "StorageFull"
	end
	for _, line in ipairs(cart) do
		if Inventory.count(state.supplier.stock, Inventory.key(line.speciesId, line.sizeId)) < line.quantity then
			return false, "SupplierOutOfStock"
		end
	end
	local cost = SupplierCart.cost(cart)
	if state.cash < cost then
		return false, "InsufficientFunds"
	end
	for _, line in ipairs(cart) do
		local supplierKey = Inventory.key(line.speciesId, line.sizeId)
		state.supplier.stock[supplierKey] -= line.quantity
	end
	state.cash -= cost
	state.spent += cost
	SalesStats.noteSupplierOrder(state, SupplierCart.total(cart), cost) -- CM2-35a
	-- CM2-ONB3: a new save's first supplier order arrives at once.
	local dueIn = if state.onboarding.firstDeliveryInstant == true
		then 0
		else deliverySeconds or GameConfig.DeliverySeconds
	local orderIds = {}
	local bays = {}
	for groupIndex, group in ipairs(groups) do
		local bay = freeBays[groupIndex]
		table.insert(bays, bay)
		for _, groupLine in ipairs(group.lines) do
			local k = #orderIds + 1
			local recordId = if k == 1 then orderId else orderId .. ":" .. k
			table.insert(orderIds, recordId)
			state.pendingOrders[recordId] = {
				orderId = recordId,
				requestId = requestId,
				speciesId = group.speciesId,
				sizeId = groupLine.sizeId,
				quantity = groupLine.quantity,
				createdAt = timestamp,
				dueAt = timestamp + dueIn,
				status = "Pending",
				bay = bay,
			}
		end
		state.bays[bay].speciesId = group.speciesId
	end
	state.onboarding.firstDeliveryInstant = false
	BusinessState.record(state, "OrderPlaced", -cost)
	Tutorial.advance(state, "Ordered")
	QuestBoard.note(state, timestamp, "OrderTrees", total)
	return true,
		{
			orderId = orderId,
			orderIds = orderIds,
			cost = cost,
			bay = bays[1],
			bays = bays,
			quantity = total,
			dueIn = dueIn,
		}
end

-- A single-line order; kept for callers and tests from before the cart (CM2-SUP).
function BusinessState.placeOrder(
	state,
	requestId: string,
	species: string,
	size: string,
	quantity: number,
	timestamp: number,
	deliverySeconds: number?
)
	return BusinessState.placeCart(
		state,
		requestId,
		{ { speciesId = species, sizeId = size, quantity = quantity } },
		timestamp,
		deliverySeconds,
		nil
	)
end

local function isBayIndex(value: unknown): boolean
	return isFiniteInteger(value) and (value :: number) >= 1 and (value :: number) <= Receiving.BayCount
end

-- Due orders land in their bay by themselves (OBSERVED: "The player does not unload"). An
-- order without a usable bay stays pending. A completed order leaves the open-order map so
-- the saved record stays bounded; the persisted request IDs keep replay protection and the
-- history ledger keeps the audit trail.
function BusinessState.reconcileDeliveries(state, timestamp: number)
	if not BusinessState.validate(state) or not isFiniteInteger(timestamp) then
		return false, "InvalidState"
	end
	local due = {}
	for orderId, order in pairs(state.pendingOrders) do
		if type(order) == "table" and isFiniteInteger(order.dueAt) and order.dueAt <= timestamp then
			table.insert(due, { orderId = orderId, order = order })
		end
	end
	table.sort(due, function(a, b)
		if a.order.dueAt ~= b.order.dueAt then
			return a.order.dueAt < b.order.dueAt
		end
		return a.orderId < b.orderId
	end)
	local delivered = 0
	for _, entry in ipairs(due) do
		local order = entry.order
		local bay = if isBayIndex(order.bay) then order.bay else Receiving.freeBay(state)
		if bay ~= nil and Receiving.add(state, bay, order.speciesId, order.sizeId, order.quantity) then
			state.pendingOrders[entry.orderId] = nil
			BusinessState.record(state, "OrderUnloaded", 0)
			delivered += 1
		end
	end
	return true, delivered
end

function BusinessState.openOrderCount(state): number
	local count = 0
	for _ in pairs(state.pendingOrders) do
		count += 1
	end
	return count
end

-- Delivery storage grows with each lot expansion (OBSERVED 30, +10 per level).
function BusinessState.storageCapacity(state): number
	local level = if type(state.progression) == "table" then state.progression.lotExpansion else 0
	return GameConfig.Receiving.BaseStorage + level * GameConfig.Receiving.StoragePerLotExpansion
end

-- Trees waiting in the bays plus trees already ordered count against storage.
function BusinessState.storageUsed(state): number
	local used = Receiving.storedTotal(state)
	for _, order in pairs(state.pendingOrders) do
		if type(order) == "table" and isFiniteInteger(order.quantity) then
			used += order.quantity
		end
	end
	return used
end

function BusinessState.receivingSummary(state, now: number?)
	return {
		baysUsed = Receiving.usedCount(state),
		bayCount = GameConfig.Receiving.BayCount,
		bayCapacity = GameConfig.Receiving.BayCapacity,
		storageUsed = BusinessState.storageUsed(state),
		storageCapacity = BusinessState.storageCapacity(state),
		bays = Receiving.view(state, now or 0),
	}
end

-- Removes orders unloaded by schema versions that kept completed orders forever.
function BusinessState.pruneCompletedOrders(state): number
	local removed = 0
	for orderId, order in pairs(state.pendingOrders) do
		if type(order) == "table" and order.status == "Unloaded" then
			state.pendingOrders[orderId] = nil
			removed += 1
		end
	end
	return removed
end

-- The save-card summary of a live state (CM2-SAVESTAT); nil when a field is out of range.
function BusinessState.summaryOf(state): SaveSummary.Summary?
	local ratingTenths = nil
	if type(state.reviews) == "table" and type(state.reviews.recent) == "table" then
		ratingTenths = Reviews.ratingTenths(state)
	end
	-- CM2-REBIRTH A4: cash over the card's bound shows the bound; the save stays valid.
	local summary =
		{ day = state.dayCycle.day, cash = math.min(state.cash, SaveSummary.MAX_CASH), ratingTenths = ratingTenths }
	if not SaveSummary.isValid(summary) then
		return nil
	end
	return summary
end

return BusinessState
