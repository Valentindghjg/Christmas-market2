--!strict
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local HqFrame = require(Shared:WaitForChild("HqFrame")) -- CM2-LAYOUTFREE-b
	local QuestBoard = require(Shared:WaitForChild("QuestBoard"))
	local Receiving = require(Shared:WaitForChild("Receiving"))
	local expect = t.expect

	-- CM2-LAYOUTFREE-b: deep value equality of two plain tables.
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
	-- A purchase derives cost from the server catalog, not caller input.
	t.test("charges server configured wholesale price", function()
		local state = BusinessState.new()
		local ok, order = BusinessState.placeOrder(state, "charge_0001", "FrasierFir", "Medium", 2, 100)
		expect.truthy(ok)
		expect.equal(order.cost, 64)
		expect.equal(state.cash, 20)
		BusinessState.reconcileDeliveries(state, 100 + GameConfig.DeliverySeconds)
		expect.equal(state.bays[order.bay].speciesId, "FrasierFir")
		expect.equal(state.bays[order.bay].counts.Medium, 2)
	end)
	-- A rejected purchase leaves cash and the bays unchanged.
	t.test("does not partially mutate unaffordable order", function()
		local state = BusinessState.new()
		local beforeCash = state.cash
		local ok, reason = BusinessState.placeOrder(state, "unafford_01", "BlueSpruce", "Large", 2, 100)
		expect.falsy(ok)
		expect.equal(reason, "InsufficientFunds")
		expect.equal(state.cash, beforeCash)
		expect.equal(Receiving.count(state, "BlueSpruce", "Large"), 0)
		expect.equal(state.bays[1].speciesId, "")
		expect.equal(next(state.pendingOrders), nil)
	end)
	-- A v1 save retains all financial state while gaining v2 ownership fields.
	t.test("migrates legacy state without losing balances", function()
		local legacy = BusinessState.new()
		legacy.stock = {}
		legacy.bays = nil
		legacy.schemaVersion = 1
		legacy.companyId = nil
		legacy.ownerUserId = nil
		legacy.mode = nil
		legacy.members = nil
		legacy.revision = nil
		legacy.recentRequests = nil
		legacy.updatedAt = nil
		local migrated, reason = BusinessState.migrate(legacy, "personal:42", 42)
		expect.truthy(migrated)
		expect.equal(reason, nil)
		expect.equal(migrated.cash, 84)
		expect.equal(migrated.companyId, "personal:42")
		expect.equal(migrated.members["42"], "Owner")
	end)

	-- Existing v4 records reach the current schema without losing balances.
	t.test("migrates v4 state to current schema", function()
		local legacy = BusinessState.new("personal:42", 42)
		legacy.schemaVersion = 4
		legacy.reservations = nil
		local migrated = BusinessState.migrate(legacy, "personal:42", 42)
		expect.truthy(migrated)
		expect.equal(migrated.schemaVersion, BusinessState.SCHEMA_VERSION)
		expect.equal(migrated.cash, 84)
		expect.truthy(migrated.reservations)
		expect.equal(migrated.questClaims, nil)
		expect.truthy(QuestBoard.isValid(migrated.quests))
	end)

	-- The latest migration must preserve all established persisted domains.
	t.test("migrates v8 records without losing company domains", function()
		local legacy = BusinessState.new("personal:42", 42)
		legacy.schemaVersion = 8
		legacy.questClaims = nil
		legacy.bays = nil
		legacy.stock = { ["NobleFir:Large"] = 2 }
		legacy.pendingOrders = {
			order_legacy = { orderId = "order_legacy", speciesId = "NobleFir", sizeId = "Large", quantity = 2 },
		}
		legacy.mediumPrices.NobleFir = 111
		legacy.progression.lotExpansion = 2
		legacy.customerVisits = 12
		legacy.revenue = 456

		local migrated = BusinessState.migrate(legacy, "personal:42", 42)
		expect.truthy(migrated)
		expect.equal(migrated.schemaVersion, BusinessState.SCHEMA_VERSION)
		expect.equal(migrated.stock, nil)
		expect.equal(migrated.bays[1].speciesId, "NobleFir")
		expect.equal(migrated.bays[1].counts.Large, 2)
		expect.truthy(migrated.pendingOrders.order_legacy)
		expect.equal(migrated.mediumPrices.NobleFir, 111)
		expect.equal(migrated.progression.lotExpansion, 2)
		expect.equal(migrated.customerVisits, 12)
		expect.equal(migrated.revenue, 456)
		expect.equal(migrated.questClaims, nil)
		expect.truthy(QuestBoard.isValid(migrated.quests))
	end)

	-- validate() requires visits >= sales, so the v7 -> v8 step must not reset visits to 0.
	t.test("migrates pre-analytics records that already have sales", function()
		local legacy = BusinessState.new("personal:42", 42)
		legacy.schemaVersion = 7
		legacy.questClaims = nil
		legacy.customerVisits = nil
		legacy.abandonedCustomers = nil
		legacy.sales = 12
		legacy.revenue = 900
		local migrated, reason = BusinessState.migrate(legacy, "personal:42", 42)
		expect.truthy(migrated)
		expect.equal(reason, nil)
		expect.equal(migrated.sales, 12)
		expect.equal(migrated.customerVisits, 12)
	end)

	t.test("restores missing medium prices during migration", function()
		local legacy = BusinessState.new("personal:42", 42)
		legacy.schemaVersion = 8
		legacy.questClaims = nil
		legacy.mediumPrices = { FrasierFir = 90 }
		local migrated = BusinessState.migrate(legacy, "personal:42", 42)
		expect.truthy(migrated)
		expect.equal(migrated.mediumPrices.FrasierFir, 90)
		expect.equal(migrated.mediumPrices.NobleFir, 184)
	end)

	t.test("prunes completed orders when loading the current schema", function()
		local state = BusinessState.new("personal:42", 42)
		state.pendingOrders["order:old"] = { status = "Unloaded" }
		state.pendingOrders["order:open"] = { status = "Pending" }
		local migrated, reason = BusinessState.migrate(state, "personal:42", 42)
		expect.truthy(migrated)
		expect.equal(reason, nil)
		expect.equal(migrated.pendingOrders["order:old"], nil)
		expect.truthy(migrated.pendingOrders["order:open"])
	end)

	-- CM2-N1: no walking customer survives a reload, so neither does a reservation.
	t.test("a reload clears reservations", function()
		local state = BusinessState.new("personal:42", 42)
		state.layout.placements.fir = {
			speciesId = "FrasierFir",
			sizeId = "Medium",
			transform = { x = 0, y = 0, z = 0, rotation = 0 },
		}
		state.reservations.fir = { customerId = "visit:3", expiresAt = 500, salePrice = 160 }
		local migrated = BusinessState.migrate(state, "personal:42", 42)
		expect.truthy(migrated)
		expect.equal(next(migrated.reservations), nil)
		expect.truthy(migrated.layout.placements.fir)
	end)

	t.test("rejects impossible employee counts", function()
		local state = BusinessState.new("personal:42", 42)
		state.staff.Cashier = 2
		expect.falsy(BusinessState.validate(state))
	end)
	t.test("migrates v9 records to schema 10 with customer orders and supplier stock", function()
		local legacy = BusinessState.new("personal:42", 42)
		legacy.schemaVersion = 9
		legacy.customerOrders = nil
		legacy.nextOrderNumber = nil
		legacy.loadedOrders = nil
		legacy.missedPickups = nil
		legacy.drivePastCustomers = nil
		legacy.supplier = nil
		legacy.cash = 1234
		local migrated, reason = BusinessState.migrate(legacy, "personal:42", 42)
		expect.truthy(migrated)
		expect.equal(reason, nil)
		expect.equal(migrated.schemaVersion, BusinessState.SCHEMA_VERSION)
		expect.equal(migrated.cash, 1234)
		expect.equal(migrated.nextOrderNumber, 1)
		expect.truthy(migrated.supplier.stock["FrasierFir:Medium"] > 0)
	end)

	-- CM2-S1: schema 11 adds the save name and size without touching balances.
	t.test("migrates v10 to v11 with a save name and Solo size", function()
		local legacy = BusinessState.new("personal:42", 42)
		legacy.schemaVersion = 10
		legacy.saveName = nil
		legacy.saveSize = nil
		legacy.cash = 777
		legacy.reputation = 120
		legacy.bays = nil
		legacy.stock = { ["NobleFir:Small"] = 4 }
		local migrated, reason = BusinessState.migrate(legacy, "personal:42", 42)
		expect.truthy(migrated)
		expect.equal(reason, nil)
		expect.equal(BusinessState.SCHEMA_VERSION, 34)
		expect.equal(migrated.schemaVersion, BusinessState.SCHEMA_VERSION)
		expect.equal(migrated.cash, 777)
		expect.equal(migrated.reputation, 120)
		expect.equal(migrated.bays[1].speciesId, "NobleFir")
		expect.equal(migrated.bays[1].counts.Small, 4)
		expect.equal(migrated.saveName, "Tree Lot 1")
		expect.equal(migrated.saveSize, "Solo")
	end)

	-- CM2-G9a: schema 19 replaces parkingSpaces and hqTier with parkingTier and hqLevel.
	t.test("migrates schema 18 records to 19", function()
		local legacy = BusinessState.new("save:42_x", 42)
		legacy.schemaVersion = 18
		legacy.progression = { lotExpansion = 2, parkingSpaces = 3, hqTier = "ChristmasPavilion" }
		legacy.cash = 4321
		local migrated, reason = BusinessState.migrate(legacy, "save:42_x", 42)
		expect.truthy(migrated)
		expect.equal(reason, nil)
		expect.equal(migrated.schemaVersion, 34)
		expect.equal(migrated.progression.lotExpansion, 2)
		expect.equal(migrated.progression.parkingTier, 4) -- old tier 2 -> 4 (the chain runs on to 24)
		expect.equal(migrated.progression.hqLevel, 2)
		expect.equal(migrated.progression.parkingSpaces, nil)
		expect.equal(migrated.progression.hqTier, nil)
		expect.equal(migrated.cash, 4321)
		expect.truthy(BusinessState.validate(migrated))
		local broken = BusinessState.new("save:42_x", 42)
		broken.progression.hqLevel = 5
		expect.falsy(BusinessState.validate(broken))
		broken.progression = { lotExpansion = 7, parkingTier = 1, hqLevel = 1 }
		expect.falsy(BusinessState.validate(broken))
	end)

	-- CM2-G11: schema 21 replaces the scaffold quest claims with the rotating quest board.
	t.test("migrates schema 20 records to 21", function()
		local legacy = BusinessState.new("save:42_x", 42)
		legacy.schemaVersion = 20
		legacy.quests = nil
		legacy.questClaims = { FirstSale = true }
		legacy.cash = 2468
		local migrated, reason = BusinessState.migrate(legacy, "save:42_x", 42)
		expect.truthy(migrated)
		expect.equal(reason, nil)
		expect.equal(BusinessState.SCHEMA_VERSION, 34)
		expect.equal(migrated.schemaVersion, 34)
		expect.equal(migrated.questClaims, nil)
		expect.truthy(QuestBoard.isValid(migrated.quests))
		expect.equal(migrated.quests.period, 0)
		expect.equal(migrated.cash, 2468)
		expect.truthy(BusinessState.validate(migrated))
	end)

	-- CM2-A1: schema 22 adds the decor crate filled by the Advent calendar.
	t.test("migrates schema 21 to 22 with an empty decor inventory", function()
		local legacy = BusinessState.new("save:42_x", 42)
		legacy.schemaVersion = 21
		legacy.decorInventory = nil
		legacy.cash = 1357
		local migrated, reason = BusinessState.migrate(legacy, "save:42_x", 42)
		expect.truthy(migrated)
		expect.equal(reason, nil)
		expect.equal(migrated.schemaVersion, 34)
		expect.equal(type(migrated.decorInventory), "table")
		expect.equal(next(migrated.decorInventory), nil)
		expect.equal(migrated.cash, 1357)
		expect.truthy(BusinessState.validate(migrated))
	end)

	t.test("rejects a bad decor inventory", function()
		local unknown = BusinessState.new("save:42_x", 42)
		unknown.decorInventory = { Nope = 1 }
		expect.falsy(BusinessState.validate(unknown))
		local zero = BusinessState.new("save:42_x", 42)
		zero.decorInventory = { AdventWreath = 0 }
		expect.falsy(BusinessState.validate(zero))
		local fine = BusinessState.new("save:42_x", 42)
		fine.decorInventory = { AdventWreath = 1 }
		expect.truthy(BusinessState.validate(fine))
	end)

	-- CM2-45: schema 23 adds the event shop purchases per save.
	t.test("migrates schema 22 to 23 with empty event purchases", function()
		local legacy = BusinessState.new("save:42_x", 42)
		legacy.schemaVersion = 22
		legacy.eventPurchases = nil
		legacy.cash = 2468
		local migrated, reason = BusinessState.migrate(legacy, "save:42_x", 42)
		expect.truthy(migrated)
		expect.equal(reason, nil)
		expect.equal(migrated.schemaVersion, 34)
		expect.equal(type(migrated.eventPurchases), "table")
		expect.equal(next(migrated.eventPurchases), nil)
		expect.equal(migrated.cash, 2468)
		expect.truthy(BusinessState.validate(migrated))
	end)

	-- CM2-PARK: schema 24 maps the old parking tiers 1 and 2 (2 and 4 spaces) to 2 and 4.
	t.test("migrates schema 23 records to 24", function()
		local Orders = require(
			game:GetService("ServerScriptService")
				:WaitForChild("Server")
				:WaitForChild("Services")
				:WaitForChild("CustomerOrderService")
		)
		for _, case in { { old = 1, new = 2, space = 2 }, { old = 2, new = 4, space = 4 } } do
			local legacy = BusinessState.new("save:42_x", 42)
			legacy.progression.parkingTier = case.new
			local sale = { placementId = "placement:a", speciesId = "FrasierFir", sizeId = "Medium", salePrice = 82 }
			local created, order = Orders.createFromSale(legacy, sale, 100, case.space)
			expect.truthy(created)
			expect.equal(order.parkingSpace, case.space)
			legacy.schemaVersion = 23
			legacy.progression.parkingTier = case.old
			legacy.cash = 3579
			legacy.spent = 1200
			local historyLength = #legacy.history
			local migrated, reason = BusinessState.migrate(legacy, "save:42_x", 42)
			expect.truthy(migrated)
			expect.equal(reason, nil)
			expect.equal(migrated.schemaVersion, 34)
			expect.equal(migrated.progression.parkingTier, case.new)
			expect.equal(migrated.customerOrders[tostring(order.orderNumber)].parkingSpace, case.space)
			expect.equal(migrated.cash, 3579)
			expect.equal(migrated.spent, 1200)
			expect.equal(#migrated.history, historyLength)
			expect.truthy(BusinessState.validate(migrated))
			local again = BusinessState.migrate(migrated, "save:42_x", 42)
			expect.truthy(again)
			expect.equal(again.progression.parkingTier, case.new)
		end
	end)

	t.test("a fresh v24 save starts at tier 1 and round-trips", function()
		local Progression = require(Shared:WaitForChild("Progression"))
		local fresh = BusinessState.new("save:42_x", 42)
		expect.equal(fresh.schemaVersion, 34)
		expect.equal(fresh.progression.parkingTier, 1)
		expect.equal(Progression.parkingSpaces(fresh), 1)
		local copy = BusinessState.new("save:42_x", 42)
		copy.progression.parkingTier = 3
		local migrated = BusinessState.migrate(copy, "save:42_x", 42)
		expect.truthy(migrated)
		expect.equal(migrated.progression.parkingTier, 3)
		expect.truthy(BusinessState.validate(migrated))
	end)

	t.test("rejects bad event purchases", function()
		local zero = BusinessState.new("save:42_x", 42)
		zero.eventPurchases = { Advent1 = { CandlelightPack = 0 } }
		expect.falsy(BusinessState.validate(zero))
		local flat = BusinessState.new("save:42_x", 42)
		flat.eventPurchases = { Advent1 = 1 }
		expect.falsy(BusinessState.validate(flat))
		local fine = BusinessState.new("save:42_x", 42)
		fine.eventPurchases = { Advent1 = { CandlelightPack = 1 } }
		expect.truthy(BusinessState.validate(fine))
	end)

	t.test("rejects an invalid save name or size", function()
		local tooLong = BusinessState.new("save:42_x", 42)
		tooLong.saveName = string.rep("ä", 25)
		expect.falsy(BusinessState.validate(tooLong))
		local empty = BusinessState.new("save:42_x", 42)
		empty.saveName = ""
		expect.falsy(BusinessState.validate(empty))
		local huge = BusinessState.new("save:42_x", 42)
		huge.saveSize = "Huge"
		expect.falsy(BusinessState.validate(huge))
		local named = BusinessState.new("save:42_x", 42, string.rep("ä", 24))
		expect.truthy(BusinessState.validate(named))
	end)

	t.test("rejects a corrupt customer order", function()
		local state = BusinessState.new("personal:42", 42)
		state.customerOrders["5"] = { orderNumber = 5 }
		expect.falsy(BusinessState.validate(state))
	end)

	-- CM2-S2: schema 12 member map and invite codes.
	t.test("migrates v11 to v12 with an owner-only member map", function()
		local SaveProfile = require(Shared:WaitForChild("SaveProfile"))
		local legacy = BusinessState.new("save:42_x", 42)
		legacy.schemaVersion = 11
		legacy.members = { ["42"] = "Owner", ["7"] = "Manager" }
		legacy.inviteCode = "12345"
		legacy.cash = 555
		local migrated, reason = BusinessState.migrate(legacy, "save:42_x", 42)
		expect.truthy(migrated)
		expect.equal(reason, nil)
		expect.equal(migrated.schemaVersion, BusinessState.SCHEMA_VERSION)
		expect.equal(migrated.members["42"], "Owner")
		expect.equal(migrated.members["7"], nil)
		expect.equal(BusinessState.memberCount(migrated), 1)
		expect.equal(migrated.inviteCode, nil)
		expect.equal(migrated.cash, 555)
		local bigOwner = 9223372036854774784
		local big = BusinessState.new("save:big", bigOwner)
		big.schemaVersion = 11
		big.members = { [tostring(bigOwner)] = "Owner" }
		local bigMigrated = BusinessState.migrate(big, "save:big", bigOwner)
		expect.truthy(bigMigrated)
		expect.equal(bigMigrated.members[SaveProfile.userIdText(bigOwner)], "Owner")
		expect.equal(SaveProfile.userIdText(bigOwner), "9223372036854774784")
	end)

	t.test("validates members, seats and invite codes", function()
		local function duo()
			local state = BusinessState.new("save:42_x", 42)
			state.saveSize = "Duo"
			return state
		end
		local two = duo()
		two.members["43"] = "Member"
		expect.truthy(BusinessState.validate(two))
		local three = duo()
		three.members["43"] = "Member"
		three.members["44"] = "Member"
		expect.falsy(BusinessState.validate(three))
		local twoOwners = duo()
		twoOwners.members["43"] = "Owner"
		expect.falsy(BusinessState.validate(twoOwners))
		local visitor = duo()
		visitor.members["43"] = "Visitor"
		expect.falsy(BusinessState.validate(visitor))
		local badKey = duo()
		badKey.members["x1"] = "Member"
		expect.falsy(BusinessState.validate(badKey))
		local soloCode = BusinessState.new("save:42_x", 42)
		soloCode.inviteCode = "12345"
		expect.falsy(BusinessState.validate(soloCode))
		for _, code in { "01234", "1234", "123456" } do
			local bad = duo()
			bad.inviteCode = code
			expect.falsy(BusinessState.validate(bad))
		end
		local good = duo()
		good.inviteCode = "12345"
		expect.truthy(BusinessState.validate(good))
		expect.truthy(BusinessState.isInviteCode("12345"))
		expect.falsy(BusinessState.isInviteCode(12345))
	end)

	t.test("adds members only with the current code and a free seat", function()
		local solo = BusinessState.new("save:42_x", 42)
		local soloOk, soloReason = BusinessState.addMember(solo, 43, "12345")
		expect.falsy(soloOk)
		expect.equal(soloReason, "InviteCodeInvalid")
		local state = BusinessState.new("save:42_x", 42)
		state.saveSize = "Duo"
		state.inviteCode = "12345"
		local wrongOk, wrongReason = BusinessState.addMember(state, 43, "54321")
		expect.falsy(wrongOk)
		expect.equal(wrongReason, "InviteCodeInvalid")
		local joined, joinResult = BusinessState.addMember(state, 43, "12345")
		expect.truthy(joined)
		expect.equal(joinResult.outcome, "Joined")
		expect.equal(joinResult.size, "Duo")
		expect.equal(state.members["43"], "Member")
		local again, againResult = BusinessState.addMember(state, 43, "12345")
		expect.truthy(again)
		expect.equal(againResult.outcome, "AlreadyMember")
		local full, fullReason = BusinessState.addMember(state, 44, "12345")
		expect.falsy(full)
		expect.equal(fullReason, "SaveFull")
		expect.equal(state.members["44"], nil)
		local trusted = BusinessState.new("save:42_y", 42)
		trusted.saveSize = "Trio"
		local trustedOk, trustedResult = BusinessState.addMember(trusted, 44, nil)
		expect.truthy(trustedOk)
		expect.equal(trustedResult.outcome, "Joined")
		expect.truthy(BusinessState.validate(trusted))
	end)

	t.test("removes members and resizes within the member count", function()
		local state = BusinessState.new("save:42_x", 42)
		state.saveSize = "Duo"
		state.inviteCode = "12345"
		state.members["43"] = "Member"
		local ownerOk, ownerReason = BusinessState.removeMember(state, 42)
		expect.falsy(ownerOk)
		expect.equal(ownerReason, "OwnerCannotLeave")
		local strangerOk, strangerReason = BusinessState.removeMember(state, 99)
		expect.falsy(strangerOk)
		expect.equal(strangerReason, "NotAMember")
		local tooSmall, tooSmallReason = BusinessState.setSaveSize(state, "Solo")
		expect.falsy(tooSmall)
		expect.equal(tooSmallReason, "SizeTooSmall")
		expect.equal(state.inviteCode, "12345")
		expect.truthy(BusinessState.removeMember(state, 43))
		expect.equal(state.members["43"], nil)
		local same, sameCode = BusinessState.setSaveSize(state, "Duo")
		expect.truthy(same)
		expect.equal(sameCode, nil)
		local solo, oldCode = BusinessState.setSaveSize(state, "Solo")
		expect.truthy(solo)
		expect.equal(oldCode, "12345")
		expect.equal(state.inviteCode, nil)
		expect.equal(state.saveSize, "Solo")
		expect.truthy(BusinessState.validate(state))
		local huge, hugeReason = BusinessState.setSaveSize(state, "Huge")
		expect.falsy(huge)
		expect.equal(hugeReason, "InvalidSize")
		local soloCode, soloCodeReason = BusinessState.setInviteCode(state, "12345", nil)
		expect.falsy(soloCode)
		expect.equal(soloCodeReason, "SoloHasNoCode")
		state.saveSize = "Duo"
		local changed, changedReason = BusinessState.setInviteCode(state, "12345", "99999")
		expect.falsy(changed)
		expect.equal(changedReason, "CodeChanged")
		expect.truthy(BusinessState.setInviteCode(state, "12345", nil))
		expect.equal(state.inviteCode, "12345")
	end)

	t.test("a new company prices and stocks Douglas Fir", function()
		local state = BusinessState.new("personal:42", 42)
		expect.equal(state.mediumPrices.DouglasFir, 140)
		expect.equal(state.supplier.stock["DouglasFir:Small"], GameConfig.Supplier.BaseStock.Small)
		expect.equal(state.supplier.stock["DouglasFir:Medium"], GameConfig.Supplier.BaseStock.Medium)
		expect.equal(state.supplier.stock["DouglasFir:Large"], GameConfig.Supplier.BaseStock.Large)
		expect.truthy(BusinessState.validate(state))
	end)

	-- CM2-G14 (STK-04): stored stock and orders move into 4 bays; what does not fit is refunded.
	t.test("migrates v12 to v13 into bays and refunds overflow", function()
		local legacy = BusinessState.new("save:42_x", 42)
		legacy.schemaVersion = 12
		legacy.bays = nil
		legacy.cash = 1000
		legacy.stock = {
			["DouglasFir:Medium"] = 12,
			["FrasierFir:Small"] = 3,
			["NobleFir:Large"] = 1,
			["BlueSpruce:Medium"] = 9,
		}
		legacy.pendingOrders = {
			["order:delivered_1"] = {
				orderId = "order:delivered_1",
				requestId = "delivered_1",
				speciesId = "FrasierFir",
				sizeId = "Small",
				quantity = 1,
				createdAt = 10,
				dueAt = 70,
				status = "Delivered",
			},
			["order:pending_01"] = {
				orderId = "order:pending_01",
				requestId = "pending_01",
				speciesId = "NobleFir",
				sizeId = "Small",
				quantity = 2,
				createdAt = 20,
				dueAt = 80,
				status = "Pending",
			},
		}
		local migrated, reason = BusinessState.migrate(legacy, "save:42_x", 42)
		expect.equal(reason, nil)
		expect.truthy(migrated)
		local expected = {
			{ "DouglasFir", "Medium", 9 },
			{ "DouglasFir", "Medium", 3 },
			{ "FrasierFir", "Small", 4 },
			{ "NobleFir", "Large", 1 },
		}
		for index, bay in ipairs(expected) do
			expect.equal(migrated.bays[index].speciesId, bay[1])
			expect.equal(migrated.bays[index].counts[bay[2]], bay[3])
			local keys = 0
			for _ in pairs(migrated.bays[index].counts) do
				keys += 1
			end
			expect.equal(keys, 1)
		end
		-- 9 Blue Spruce Medium x 42 = 378 and the pending order 2 x Noble Small 28 = 56.
		expect.equal(migrated.cash, 1000 + 434)
		local last = migrated.history[#migrated.history]
		expect.equal(last.kind, "MigrationRefund")
		expect.equal(last.amount, 434)
		expect.equal(next(migrated.pendingOrders), nil)
		expect.equal(migrated.stock, nil)
		expect.equal(migrated.schemaVersion, BusinessState.SCHEMA_VERSION)
		expect.truthy(BusinessState.validate(migrated))
	end)

	-- CM2-N2: schema 14 adds the walk-out counter without touching balances.
	t.test("migrates v13 to v14 with a walk-out counter", function()
		local legacy = BusinessState.new("save:42_x", 42)
		legacy.schemaVersion = 13
		legacy.walkedOutCustomers = nil
		legacy.cash = 777
		legacy.abandonedCustomers = 3
		local migrated, reason = BusinessState.migrate(legacy, "save:42_x", 42)
		expect.truthy(migrated)
		expect.equal(reason, nil)
		expect.equal(migrated.schemaVersion, BusinessState.SCHEMA_VERSION)
		expect.equal(migrated.walkedOutCustomers, 0)
		expect.equal(migrated.cash, 777)
		expect.equal(migrated.abandonedCustomers, 3)
		expect.truthy(BusinessState.validate(migrated))
	end)

	t.test("rejects an invalid walk-out counter", function()
		for _, value in ipairs({ -1, 1.5 }) do
			local state = BusinessState.new("save:42_x", 42)
			state.walkedOutCustomers = value
			expect.falsy(BusinessState.validate(state))
		end
		local missing = BusinessState.new("save:42_x", 42)
		missing.walkedOutCustomers = nil
		expect.falsy(BusinessState.validate(missing))
	end)

	-- CM2-G15: schema 15 adds reviews, likes and the queue time of open orders.
	local function openOrder(queueSeconds: number?)
		return {
			orderNumber = 1,
			speciesId = "FrasierFir",
			sizeId = "Small",
			heightTenths = 55,
			salePrice = 66,
			soldAt = 100,
			expiresAt = 220,
			parkingSpace = 1,
			queueSeconds = queueSeconds,
		}
	end

	t.test("migrates v14 to v15 with reviews, likes and queue time", function()
		local legacy = BusinessState.new("save:42_x", 42)
		legacy.schemaVersion = 14
		legacy.reviews = nil
		legacy.likes = nil
		legacy.cash = 777
		legacy.customerOrders["1"] = openOrder(nil)
		legacy.nextOrderNumber = 2
		local migrated, reason = BusinessState.migrate(legacy, "save:42_x", 42)
		expect.truthy(migrated)
		expect.equal(reason, nil)
		expect.equal(migrated.schemaVersion, BusinessState.SCHEMA_VERSION)
		expect.equal(migrated.reviews.count, 0)
		expect.equal(#migrated.reviews.recent, 0)
		expect.equal(migrated.likes.total, 0)
		expect.equal(migrated.likes.day, 0)
		expect.equal(next(migrated.likes.today), nil)
		expect.equal(migrated.customerOrders["1"].queueSeconds, 0)
		expect.equal(migrated.cash, 777)
		expect.truthy(BusinessState.validate(migrated))
	end)

	t.test("rejects invalid reviews and likes", function()
		local mutations = {
			function(state)
				state.reviews.recent = { 6 }
				state.reviews.count = 1
			end,
			function(state)
				local recent = {}
				for index = 1, GameConfig.Reviews.RatingWindow + 1 do
					recent[index] = 5
				end
				state.reviews.recent = recent
				state.reviews.count = #recent
			end,
			function(state)
				state.likes.total = -1
			end,
			function(state)
				state.likes.today = { abc = true }
			end,
			function(state)
				state.customerOrders["1"] = openOrder(-1)
				state.nextOrderNumber = 2
			end,
		}
		local valid = BusinessState.new("save:42_x", 42)
		valid.customerOrders["1"] = openOrder(0)
		valid.nextOrderNumber = 2
		expect.truthy(BusinessState.validate(valid))
		for _, mutate in ipairs(mutations) do
			local state = BusinessState.new("save:42_x", 42)
			mutate(state)
			expect.falsy(BusinessState.validate(state))
		end
	end)

	-- CM2-STORM: the optional order field stormMultiplier is an integer 1..10.
	t.test("order storm field", function()
		local function validWith(storm: any): boolean
			local state = BusinessState.new("save:42_x", 42)
			local entry: any = openOrder(0)
			entry.stormMultiplier = storm
			state.customerOrders["1"] = entry
			state.nextOrderNumber = 2
			return BusinessState.validate(state)
		end
		expect.truthy(validWith(nil))
		expect.truthy(validWith(1))
		expect.truthy(validWith(2))
		expect.falsy(validWith(0))
		expect.falsy(validWith(1.5))
		expect.falsy(validWith(11))
	end)

	-- CM2-25/26: schema 16 adds the Lot Manager slot, staff energy and the break area.
	t.test("migrates v15 to v16 with staff energy and a break area", function()
		local legacy = BusinessState.new("save:42_x", 42)
		legacy.schemaVersion = 15
		legacy.staff = { Cashier = 1, LotWorker = 0 }
		legacy.staffEnergy = nil
		legacy.breakArea = nil
		legacy.cash = 777
		legacy.reputation = 120
		legacy.spent = 1200
		-- A tree on candidate 1 moves the default break area to candidate 2.
		legacy.layout.placements.blocker = {
			speciesId = "DouglasFir",
			sizeId = "Medium",
			transform = { x = -32, y = 0, z = -20, rotation = 0 },
		}
		local migrated, reason = BusinessState.migrate(legacy, "save:42_x", 42)
		expect.truthy(migrated)
		expect.equal(reason, nil)
		expect.equal(migrated.schemaVersion, BusinessState.SCHEMA_VERSION)
		expect.equal(migrated.staff.Cashier, 1)
		expect.equal(migrated.staff.LotWorker, 0)
		expect.equal(migrated.staff.LotManager, 0)
		for _, role in ipairs(GameConfig.Staff.Roles) do
			expect.equal(migrated.staffEnergy[role], 100)
		end
		local second = GameConfig.Staff.BreakArea.Candidates[2]
		expect.equal(migrated.breakArea.x, second.x)
		expect.equal(migrated.breakArea.z, second.z)
		expect.equal(migrated.breakArea.rotation, 0)
		expect.equal(migrated.cash, 777)
		expect.equal(migrated.reputation, 120)
		expect.equal(migrated.spent, 1200)
		expect.truthy(BusinessState.validate(migrated))
		local fresh = BusinessState.new("save:42_y", 42)
		expect.equal(fresh.staff.LotManager, 0)
		expect.equal(fresh.staffEnergy.LotWorker, 100)
		expect.equal(fresh.breakArea.x, GameConfig.Staff.BreakArea.Candidates[1].x)
		expect.truthy(BusinessState.validate(fresh))
	end)

	t.test("rejects invalid staff energy, break area and Lot Manager count", function()
		local mutations = {
			function(state)
				state.staffEnergy.Cashier = 101
			end,
			function(state)
				state.staffEnergy.LotWorker = 0 / 0
			end,
			function(state)
				state.staffEnergy.LotManager = 50.5
			end,
			function(state)
				state.staffEnergy = nil
			end,
			function(state)
				state.breakArea.rotation = 45
			end,
			function(state)
				state.breakArea.x = 0 / 0
			end,
			function(state)
				state.breakArea.z = GameConfig.Placement.CoordinateLimit + 1
			end,
			function(state)
				state.breakArea = nil
			end,
			function(state)
				state.staff.LotManager = 2
			end,
			function(state)
				state.staff.LotManager = nil
			end,
		}
		for _, mutate in ipairs(mutations) do
			local state = BusinessState.new("save:42_x", 42)
			expect.truthy(BusinessState.validate(state))
			mutate(state)
			expect.falsy(BusinessState.validate(state))
		end
	end)

	-- CM2-NET1: schema 26 order net fields and onboarding.netHintDone.
	t.test("validate rejects bad net fields", function()
		local Orders = require(
			game:GetService("ServerScriptService")
				:WaitForChild("Server")
				:WaitForChild("Services")
				:WaitForChild("CustomerOrderService")
		)
		local state = BusinessState.new("personal:42", 42)
		local created, order = Orders.createFromSale(
			state,
			{ placementId = "sold", speciesId = "FrasierFir", sizeId = "Medium", salePrice = 82 },
			100
		)
		expect.truthy(created)
		expect.truthy(BusinessState.validate(state))
		order.netStage = "netted"
		order.netMethod = "manual"
		expect.truthy(BusinessState.validate(state))
		order.netStage = "bundled"
		expect.falsy(BusinessState.validate(state))
		order.netStage = 1
		expect.falsy(BusinessState.validate(state))
		order.netStage = "netted"
		order.netMethod = "magic"
		expect.falsy(BusinessState.validate(state))
		order.netMethod = true
		expect.falsy(BusinessState.validate(state))
		order.netMethod = "manual"
		state.onboarding.netHintDone = nil
		expect.falsy(BusinessState.validate(state))
		state.onboarding.netHintDone = "no"
		expect.falsy(BusinessState.validate(state))
		state.onboarding.netHintDone = false
		expect.truthy(BusinessState.validate(state))
	end)

	-- CM2-ONB4: optional onboarding.goalStep (nil or an integer 0..#GameConfig.Goals.Ladder).
	t.test("goalStep validation", function()
		local state = BusinessState.new("personal:42", 42)
		state.onboarding.goalStep = nil
		expect.truthy(BusinessState.validate(state))
		for step = 0, 8 do
			state.onboarding.goalStep = step
			expect.truthy(BusinessState.validate(state))
		end
		for _, bad in ipairs({ -1, 9, 1.5, "1" } :: { any }) do
			state.onboarding.goalStep = bad
			expect.falsy(BusinessState.validate(state))
		end
	end)

	-- CM2-NET3: staff.Netter and staffEnergy.Netter are optional (nil = 0 hired, full energy).
	t.test("optional netter fields", function()
		local state = BusinessState.new("personal:42", 42)
		state.staff.Netter = nil
		state.staffEnergy.Netter = nil
		expect.truthy(BusinessState.validate(state))
		for _, bad in ipairs({ 2, 1.5, -1 }) do
			state.staff.Netter = bad
			expect.falsy(BusinessState.validate(state))
		end
		state.staff.Netter = 1
		expect.truthy(BusinessState.validate(state))
		state.staffEnergy.Netter = 101
		expect.falsy(BusinessState.validate(state))
		state.staffEnergy.Netter = 100
		expect.truthy(BusinessState.validate(state))
		-- Amendment 1: every load fills a missing optional energy with Max; the count stays nil.
		state.staff.Netter = nil
		state.staffEnergy.Netter = nil
		local migrated = BusinessState.migrate(state, "personal:42", 42)
		expect.equal(migrated.staffEnergy.Netter, 100)
		expect.equal(migrated.staff.Netter, nil)
		local again = BusinessState.migrate(migrated, "personal:42", 42)
		expect.equal(again.staffEnergy.Netter, 100)
		expect.equal(again.staff.Netter, nil)
		expect.truthy(BusinessState.validate(again))
	end)

	t.test("netter survives a save round trip", function()
		local function deepCopy(value: any): any
			if type(value) ~= "table" then
				return value
			end
			local result = {}
			for key, inner in pairs(value) do
				result[key] = deepCopy(inner)
			end
			return result
		end
		local state = BusinessState.new("personal:42", 42)
		state.staff.Netter = 1
		state.staffEnergy.Netter = 40
		expect.truthy(BusinessState.validate(state))
		local migrated = BusinessState.migrate(deepCopy(state), "personal:42", 42)
		expect.truthy(migrated ~= nil)
		expect.equal(migrated.staff.Netter, 1)
		expect.equal(migrated.staffEnergy.Netter, 40)
		expect.truthy(BusinessState.validate(migrated))
	end)

	-- CM2-STAFF2: staff.LotWorker2 and staffEnergy.LotWorker2 are optional (nil = not hired, full energy).
	t.test("optional second lot worker fields", function()
		local state = BusinessState.new("personal:42", 42)
		state.staff.LotWorker2 = nil
		state.staffEnergy.LotWorker2 = nil
		expect.truthy(BusinessState.validate(state))
		for _, bad in ipairs({ 2, 1.5, -1 }) do
			state.staff.LotWorker2 = bad
			expect.falsy(BusinessState.validate(state))
		end
		state.staff.LotWorker2 = 1
		expect.truthy(BusinessState.validate(state))
		state.staffEnergy.LotWorker2 = 101
		expect.falsy(BusinessState.validate(state))
		state.staffEnergy.LotWorker2 = 100
		expect.truthy(BusinessState.validate(state))
		state.staff.LotWorker = 2
		expect.falsy(BusinessState.validate(state))
		state.staff.LotWorker = 0
		state.staff.LotWorker2 = nil
		state.staffEnergy.LotWorker2 = nil
		local migrated = BusinessState.migrate(state, "personal:42", 42)
		expect.equal(migrated.staffEnergy.LotWorker2, 100)
		expect.equal(migrated.staff.LotWorker2, nil)
		expect.truthy(BusinessState.validate(migrated))
		-- A schema-29 save from before CM2-STAFF2: one Lot Worker, a Netter, no LotWorker2 keys.
		local old = BusinessState.new("personal:43", 43)
		expect.equal(old.schemaVersion, 34)
		old.staff.LotWorker = 1
		old.staff.Netter = 1
		old.staff.LotWorker2 = nil
		old.staffEnergy.LotWorker2 = nil
		local before = table.clone(old.staff)
		local loaded = BusinessState.migrate(old, "personal:43", 43)
		expect.truthy(loaded ~= nil)
		for _, role in ipairs({ "Cashier", "LotWorker", "LotManager", "Netter", "LotWorker2" }) do
			expect.equal(loaded.staff[role], before[role])
		end
		expect.truthy(BusinessState.validate(loaded))
	end)

	t.test("two lot workers survive a save round trip", function()
		local function deepCopy(value: any): any
			if type(value) ~= "table" then
				return value
			end
			local result = {}
			for key, inner in pairs(value) do
				result[key] = deepCopy(inner)
			end
			return result
		end
		local state = BusinessState.new("personal:42", 42)
		state.staff.LotWorker = 1
		state.staffEnergy.LotWorker = 35
		state.staff.LotWorker2 = 1
		state.staffEnergy.LotWorker2 = 40
		expect.truthy(BusinessState.validate(state))
		local migrated = BusinessState.migrate(deepCopy(state), "personal:42", 42)
		expect.truthy(migrated ~= nil)
		expect.equal(migrated.staff.LotWorker, 1)
		expect.equal(migrated.staffEnergy.LotWorker, 35)
		expect.equal(migrated.staff.LotWorker2, 1)
		expect.equal(migrated.staffEnergy.LotWorker2, 40)
		expect.truthy(BusinessState.validate(migrated))
	end)

	-- CM2-NET4: progression.electricNetter and the order queue fields are optional (no schema bump).
	t.test("electric fields validate and round-trip", function()
		local function deepCopy(value: any): any
			if type(value) ~= "table" then
				return value
			end
			local result = {}
			for key, inner in pairs(value) do
				result[key] = deepCopy(inner)
			end
			return result
		end
		local state = BusinessState.new("personal:42", 42)
		state.customerOrders["1"] = {
			orderNumber = 1,
			speciesId = "DouglasFir",
			sizeId = "Medium",
			heightTenths = 75,
			salePrice = 140,
			soldAt = 100,
			expiresAt = 220,
			parkingSpace = 1,
			queueSeconds = 0,
		}
		state.nextOrderNumber = 2
		expect.truthy(BusinessState.validate(state))
		local order = state.customerOrders["1"]
		state.progression.electricNetter = 2
		expect.falsy(BusinessState.validate(state))
		state.progression.electricNetter = 1
		expect.truthy(BusinessState.validate(state))
		order.netStage = "queued"
		order.netMethod = "electric"
		expect.falsy(BusinessState.validate(state)) -- a bare queued tree has no queuedAt
		order.queuedAt = 110
		expect.truthy(BusinessState.validate(state))
		order.netStage = "netting"
		expect.falsy(BusinessState.validate(state))
		order.netStartedAt = 110
		expect.truthy(BusinessState.validate(state))
		order.netStage = "netted"
		order.queuedAt = nil
		order.netStartedAt = nil
		order.rackOutAt = 115
		order.netWaitSeconds = -1
		expect.falsy(BusinessState.validate(state))
		order.netWaitSeconds = 5
		expect.truthy(BusinessState.validate(state))
		order.netMethod = "manual"
		expect.falsy(BusinessState.validate(state)) -- the output rack is electric only
		order.netMethod = "electric"
		local migrated = BusinessState.migrate(deepCopy(state), "personal:42", 42)
		expect.truthy(migrated ~= nil)
		expect.equal(migrated.progression.electricNetter, 1)
		local kept = migrated.customerOrders["1"]
		expect.equal(kept.rackOutAt, 115)
		expect.equal(kept.netWaitSeconds, 5)
		expect.equal(kept.netMethod, "electric")
		expect.truthy(BusinessState.validate(migrated))
	end)

	-- CM2-35a: a supplier order counts once in the sales stats; a refused or replayed one never.
	t.test("supplier order counts once", function()
		local lines = { { speciesId = "FrasierFir", sizeId = "Medium", quantity = 3 } }
		local state = BusinessState.new("personal:42", 42)
		state.cash = 1000
		local ok, order = BusinessState.placeCart(state, "stats_0001", lines, 100)
		expect.truthy(ok)
		expect.equal(state.salesStats.treesBought, 3)
		expect.equal(state.salesStats.supplierSpent, order.cost)
		local poor = BusinessState.new("personal:42", 42)
		poor.cash = 0
		local refused, code = BusinessState.placeCart(poor, "stats_0002", lines, 100)
		expect.falsy(refused)
		expect.equal(code, "InsufficientFunds")
		expect.equal(poor.salesStats.treesBought, 0)
		expect.equal(poor.salesStats.supplierSpent, 0)
		local Service = require(
			game:GetService("ServerScriptService")
				:WaitForChild("Server")
				:WaitForChild("Services")
				:WaitForChild("CompanyStateService")
		)
		local service = Service.new({
			load = function(_, companyId, ownerUserId)
				return BusinessState.new(companyId, ownerUserId), nil
			end,
			save = function()
				return true, nil
			end,
			release = function()
				return true, nil
			end,
		}, function()
			return 100
		end)
		local loaded = service:loadCompany("personal:42", 42)
		loaded.cash = 1000
		local request = {
			version = 1,
			requestId = "stats_replay_1",
			action = "Supplier.PlaceOrder",
			payload = { lines = lines },
		}
		local first = service:handle("personal:42", 42, request)
		expect.truthy(first.ok)
		local replay = service:handle("personal:42", 42, request)
		expect.falsy(replay.ok)
		expect.equal(loaded.salesStats.treesBought, 3)
		expect.equal(loaded.salesStats.supplierSpent, first.data.cost)
	end)

	-- CM2-G9d D5: a species locked at the HQ level is refused before anything changes.
	t.test("locked species refused", function()
		local state = BusinessState.new("personal:42", 42)
		state.cash = 1000
		local balsamStock = state.supplier.stock["BalsamFir:Medium"]
		local douglasStock = state.supplier.stock["DouglasFir:Medium"]
		local revision = state.revision
		local balsam = { speciesId = "BalsamFir", sizeId = "Medium", quantity = 1 }
		local ok, code = BusinessState.placeCart(state, "locked_0001", { balsam }, 100)
		expect.falsy(ok)
		expect.equal(code, "SpeciesLocked")
		local mixed = { { speciesId = "DouglasFir", sizeId = "Medium", quantity = 1 }, balsam }
		local mixedOk, mixedCode = BusinessState.placeCart(state, "locked_0002", mixed, 100)
		expect.falsy(mixedOk)
		expect.equal(mixedCode, "SpeciesLocked")
		expect.equal(state.cash, 1000)
		expect.equal(state.supplier.stock["BalsamFir:Medium"], balsamStock)
		expect.equal(state.supplier.stock["DouglasFir:Medium"], douglasStock)
		expect.equal(next(state.pendingOrders), nil)
		expect.equal(state.revision, revision)
	end)

	t.test("HQ 2 species orderable", function()
		local state = BusinessState.new("personal:42", 42)
		state.cash = 1000
		state.progression.hqLevel = 2
		local stock = state.supplier.stock["BalsamFir:Medium"]
		local lines = { { speciesId = "BalsamFir", sizeId = "Medium", quantity = 1 } }
		local ok = BusinessState.placeCart(state, "hq2_0001", lines, 100)
		expect.truthy(ok)
		expect.equal(state.cash, 1000 - 45)
		expect.equal(state.supplier.stock["BalsamFir:Medium"], stock - 1)
	end)

	-- CM2-G9d-c: the HQ 3 species are refused at HQ 2 and orderable at HQ 3.
	t.test("HQ 3 species gated", function()
		local state = BusinessState.new("personal:42", 42)
		state.cash = 1000
		state.progression.hqLevel = 2
		local stock = state.supplier.stock["SerbianSpruce:Medium"]
		local revision = state.revision
		local lines = { { speciesId = "SerbianSpruce", sizeId = "Medium", quantity = 1 } }
		local ok, code = BusinessState.placeCart(state, "hq3_0001", lines, 100)
		expect.falsy(ok)
		expect.equal(code, "SpeciesLocked")
		expect.equal(state.cash, 1000)
		expect.equal(state.supplier.stock["SerbianSpruce:Medium"], stock)
		expect.equal(state.revision, revision)
		state.progression.hqLevel = 3
		local placed = BusinessState.placeCart(state, "hq3_0002", lines, 100)
		expect.truthy(placed)
		expect.equal(state.cash, 1000 - 60)
		expect.equal(state.supplier.stock["SerbianSpruce:Medium"], stock - 1)
	end)

	-- CM2-G9d-c: the HQ 4 species are refused at HQ 3 and orderable at HQ 4.
	t.test("HQ 4 species gated", function()
		local state = BusinessState.new("personal:42", 42)
		state.cash = 1000
		state.progression.hqLevel = 3
		local stock = state.supplier.stock["GoldenSpruce:Medium"]
		local revision = state.revision
		local lines = { { speciesId = "GoldenSpruce", sizeId = "Medium", quantity = 1 } }
		local ok, code = BusinessState.placeCart(state, "hq4_0001", lines, 100)
		expect.falsy(ok)
		expect.equal(code, "SpeciesLocked")
		expect.equal(state.cash, 1000)
		expect.equal(state.supplier.stock["GoldenSpruce:Medium"], stock)
		expect.equal(state.revision, revision)
		state.progression.hqLevel = 4
		local placed = BusinessState.placeCart(state, "hq4_0002", lines, 100)
		expect.truthy(placed)
		expect.equal(state.cash, 1000 - 88)
		expect.equal(state.supplier.stock["GoldenSpruce:Medium"], stock - 1)
	end)

	-- CM2-G9d D8: no schema bump; prices and supplier stock of new species are backfilled on load.
	t.test("load backfills new species", function()
		local state = BusinessState.new("personal:42", 42)
		state.mediumPrices.BalsamFir = nil
		for _, sizeId in ipairs(GameConfig.SizeIds) do
			state.supplier.stock["BalsamFir:" .. sizeId] = nil
		end
		local migrated, err = BusinessState.migrate(state, "personal:42", 42)
		expect.equal(err, nil)
		expect.truthy(migrated)
		expect.equal(migrated.mediumPrices.BalsamFir, 225)
		for _, sizeId in ipairs(GameConfig.SizeIds) do
			expect.equal(migrated.supplier.stock["BalsamFir:" .. sizeId], GameConfig.Supplier.BaseStock[sizeId])
		end
		expect.equal(migrated.schemaVersion, 34)
		expect.truthy(BusinessState.validate(migrated))
	end)

	-- CM2-REBIRTH: schema 33 adds `rebirth = { count, paidCash }`.
	local function rebirthCopy(value)
		if type(value) ~= "table" then
			return value
		end
		local copy = {}
		for key, inner in pairs(value) do
			copy[key] = rebirthCopy(inner)
		end
		return copy
	end

	t.test("schema 33 new save", function()
		local state = BusinessState.new("save:rb", 42)
		expect.equal(state.schemaVersion, 34)
		expect.equal(state.rebirth.count, 0)
		expect.equal(state.rebirth.paidCash, 0)
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("v29 migrates to 33", function()
		local state = BusinessState.new("save:rb", 42)
		state.schemaVersion = 29
		state.rebirth = nil
		state.purchases.owned.CashPinecone = 2
		local migrated, err = BusinessState.migrate(state, "save:rb", 42)
		expect.equal(err, nil)
		expect.equal(migrated.schemaVersion, 34)
		expect.equal(migrated.rebirth.count, 0)
		expect.equal(migrated.rebirth.paidCash, 2400)
		expect.truthy(BusinessState.validate(migrated))
		-- A rerun is a no-op: the record stays as it is.
		migrated.rebirth.paidCash = 100
		local again = BusinessState.migrate(rebirthCopy(migrated), "save:rb", 42)
		expect.equal(again.schemaVersion, 34)
		expect.equal(again.rebirth.count, 0)
		expect.equal(again.rebirth.paidCash, 100)
	end)

	t.test("v28 migrates on to 33", function()
		local state = BusinessState.new("save:rb", 42)
		state.schemaVersion = 28
		state.appeal = nil
		state.salesStats = nil
		state.rebirth = nil
		state.purchases.owned.StarterPack = 1
		local migrated, err = BusinessState.migrate(state, "save:rb", 42)
		expect.equal(err, nil)
		expect.equal(migrated.schemaVersion, 34)
		expect.equal(migrated.appeal.lot, 0)
		expect.equal(migrated.rebirth.count, 0)
		expect.equal(migrated.rebirth.paidCash, 20000)
		expect.truthy(BusinessState.validate(migrated))
	end)

	t.test("rebirth round-trips", function()
		local state = BusinessState.new("save:rb", 42)
		state.rebirth = { count = 3, paidCash = 500 }
		local loaded = BusinessState.migrate(rebirthCopy(state), "save:rb", 42)
		expect.truthy(loaded)
		expect.equal(loaded.rebirth.count, 3)
		expect.equal(loaded.rebirth.paidCash, 500)
		local key = next(loaded.rebirth)
		local keys = 0
		while key ~= nil do
			keys += 1
			key = next(loaded.rebirth, key)
		end
		expect.equal(keys, 2)
		state.rebirth = nil
		local filled = BusinessState.migrate(rebirthCopy(state), "save:rb", 42)
		expect.truthy(filled)
		expect.equal(filled.rebirth.count, 0)
		expect.equal(filled.rebirth.paidCash, 0)
		state.rebirth = { count = "x" }
		local refused, reason = BusinessState.migrate(rebirthCopy(state), "save:rb", 42)
		expect.equal(refused, nil)
		expect.equal(reason, "InvalidState")
		expect.falsy(BusinessState.validate(state))
	end)

	-- CM2-REBIRTH A8: a newer build's record (more rebirths, unknown keys) loads unchanged.
	t.test("newer rebirth record loads", function()
		local state = BusinessState.new("save:rb", 42)
		state.rebirth = { count = 15, paidCash = 2e9, future = true }
		expect.truthy(BusinessState.validate(state))
		local loaded = BusinessState.migrate(rebirthCopy(state), "save:rb", 42)
		expect.truthy(loaded)
		expect.truthy(BusinessState.validate(loaded))
		expect.equal(loaded.rebirth.count, 15)
		expect.equal(loaded.rebirth.paidCash, 2e9)
		expect.equal(loaded.rebirth.future, true)
		local again = BusinessState.migrate(rebirthCopy(loaded), "save:rb", 42)
		expect.truthy(again)
		expect.equal(again.rebirth.count, 15)
		expect.equal(again.rebirth.paidCash, 2e9)
		expect.equal(again.rebirth.future, true)
	end)

	t.test("huge cash stays valid", function()
		local state = BusinessState.new("save:rb", 42)
		state.cash = 2e12
		expect.truthy(BusinessState.validate(state))
		local summary = BusinessState.summaryOf(state)
		expect.truthy(summary)
		expect.equal((summary :: any).cash, 1e12)
	end)

	-- CM2-G9d-b (D4): schema 31 clears the keep-clear boxes of checkout stations 2 and 3 (30 skipped):
	-- trees back to a bay, decor into the crate, the break area to the default; nothing is lost.
	t.test("schema 31 boxes cleared, migrates on to 32", function()
		expect.equal(BusinessState.SCHEMA_VERSION, 34)
		local function v29()
			local record = BusinessState.new("personal:44", 44)
			record.schemaVersion = 29
			record.bays[1] = { speciesId = "DouglasFir", counts = { Medium = 1 } }
			record.layout.placements.boxed = {
				speciesId = "DouglasFir",
				sizeId = "Medium",
				transform = { x = 12, y = 0, z = 21, rotation = 0 },
			}
			record.layout.placements.kept = {
				speciesId = "DouglasFir",
				sizeId = "Medium",
				transform = { x = -30, y = 0, z = -10, rotation = 0 },
			}
			record.decorPlacements = {
				{ id = "decor:a_000001", itemId = "MarketGiftPile", x = 10, z = 20, yaw = 0 }, -- Checkout2
				{ id = "decor:b_000001", itemId = "MarketGiftPile", x = -24, z = 22, yaw = 0 }, -- Checkout3
				{ id = "decor:c_000001", itemId = "MarketGiftPile", x = -36, z = 20, yaw = 0 }, -- outside
			}
			record.decorInventory.MarketGiftPile = 2
			record.breakArea = { x = 12, z = 18, rotation = 0 } -- reaches into Checkout2
			return record
		end
		local record = v29()
		local cash = record.cash
		local migrated = BusinessState.migrate(record, "personal:44", 44)
		expect.truthy(migrated)
		expect.equal(migrated.schemaVersion, 34)
		expect.equal(migrated.layout.placements.boxed, nil)
		expect.truthy(migrated.layout.placements.kept ~= nil)
		expect.equal(migrated.bays[1].counts.Medium, 2)
		expect.equal(migrated.cash, cash)
		expect.equal(#migrated.decorPlacements, 1)
		expect.equal(migrated.decorPlacements[1].id, "decor:c_000001")
		expect.equal(migrated.decorInventory.MarketGiftPile, 4)
		expect.equal(migrated.breakArea.x, GameConfig.Staff.BreakArea.Candidates[1].x)
		expect.equal(migrated.breakArea.z, GameConfig.Staff.BreakArea.Candidates[1].z)
		expect.truthy(BusinessState.validate(migrated))
		-- A second migrate is a no-op.
		local again = BusinessState.migrate(migrated, "personal:44", 44)
		expect.truthy(again)
		expect.equal(again.schemaVersion, 34)
		expect.equal(again.bays[1].counts.Medium, 2)
		expect.equal(again.cash, cash)
		expect.equal(#again.decorPlacements, 1)
		expect.equal(again.decorInventory.MarketGiftPile, 4)
		-- No bay or storage left: the tree is refunded at wholesale and the refund recorded.
		local full = v29()
		for index = 1, 4 do
			full.bays[index] = { speciesId = "FrasierFir", counts = { Medium = if index < 4 then 9 else 3 } }
		end
		local fullCash = full.cash
		local refunded = BusinessState.migrate(full, "personal:44", 44)
		expect.truthy(refunded)
		expect.equal(refunded.layout.placements.boxed, nil)
		local wholesale = GameConfig.wholesaleFor("DouglasFir", "Medium") :: number
		expect.equal(refunded.cash, fullCash + wholesale)
		local recorded = false
		for _, entry in ipairs(refunded.history) do
			if entry.kind == "MigrationRefund" and entry.amount == wholesale then
				recorded = true
			end
		end
		expect.truthy(recorded)
		-- Amendment 1 (A2): a full crate moves the decor to the first free spot (id and yaw kept).
		local crate = v29()
		crate.decorInventory.MarketGiftPile = GameConfig.Advent.DecorMaxCount
		local moved = BusinessState.clearCheckoutBoxes(crate)
		expect.equal(moved, 3) -- the tree and both decor entries
		expect.equal(#crate.decorPlacements, 3)
		expect.equal(crate.decorInventory.MarketGiftPile, GameConfig.Advent.DecorMaxCount)
		local DecorFootprint = require(game:GetService("ReplicatedStorage").Shared.DecorFootprint)
		local ids = {}
		for _, entry in ipairs(crate.decorPlacements) do
			table.insert(ids, entry.id)
			expect.equal(entry.yaw, 0)
			local box = DecorFootprint.box(entry.itemId, entry.x, entry.z, entry.yaw) :: any
			for _, keepClear in ipairs(GameConfig.Placement.KeepClear) do
				local overlaps = box.minX < keepClear.maxX
					and keepClear.minX < box.maxX
					and box.minZ < keepClear.maxZ
					and keepClear.minZ < box.maxZ
				expect.falsy(overlaps)
			end
		end
		table.sort(ids)
		expect.equal(table.concat(ids, ","), "decor:a_000001,decor:b_000001,decor:c_000001")
	end)

	-- CM2-32/33b: schema 32 adds the HQ frame at today's spot (CM2-LAYOUTFREE-b: schema 34 carries it
	-- on as the fixture layout).
	t.test("schema 32", function()
		expect.equal(BusinessState.SCHEMA_VERSION, 34)
		local default = HqFrame.defaultLayout()
		local fresh = BusinessState.new("personal:45", 45)
		expect.truthy(deepEqual(fresh.fixtures, default))
		expect.truthy(BusinessState.validate(fresh))
		-- v31 -> 34; a second migrate is a no-op.
		local v31 = BusinessState.new("personal:45", 45)
		v31.schemaVersion = 31
		v31.fixtures = nil
		local migrated = BusinessState.migrate(v31, "personal:45", 45)
		expect.truthy(migrated)
		expect.equal(migrated.schemaVersion, 34)
		expect.truthy(deepEqual(migrated.fixtures, default))
		migrated.fixtures.Stand = { x = -8, z = -12, yaw = 0 }
		local again = BusinessState.migrate(migrated, "personal:45", 45)
		expect.truthy(again)
		expect.equal(again.schemaVersion, 34)
		expect.equal(again.fixtures.Stand.z, -12)
		-- v29 -> 34.
		local v29 = BusinessState.new("personal:46", 46)
		v29.schemaVersion = 29
		v29.fixtures = nil
		local fromV29 = BusinessState.migrate(v29, "personal:46", 46)
		expect.truthy(fromV29)
		expect.equal(fromV29.schemaVersion, 34)
		expect.truthy(deepEqual(fromV29.fixtures, default))
		expect.truthy(BusinessState.validate(fromV29))
	end)

	-- CM2-LAYOUTFREE-b: a schema-33 group frame becomes the layout with every fixture where it stood.
	t.test("schema 34 migrates the moved HQ group", function()
		local v33 = BusinessState.new("personal:48", 48)
		v33.schemaVersion = 33
		v33.fixtures = nil
		v33.hqPlacement = { x = -2, z = -10, yaw = 90 }
		local migrated = BusinessState.migrate(v33, "personal:48", 48)
		expect.truthy(migrated)
		expect.equal(migrated.schemaVersion, 34)
		expect.equal(migrated.hqPlacement, nil)
		expect.truthy(deepEqual(migrated.fixtures, HqFrame.migrateLayout({ x = -2, z = -10, yaw = 90 })))
		expect.truthy(BusinessState.validate(migrated))
		-- A schema-33 save without a valid frame gets the default layout.
		local plain = BusinessState.new("personal:49", 49)
		plain.schemaVersion = 33
		plain.fixtures = nil
		plain.hqPlacement = { x = -8, z = -4, yaw = 45 }
		local fromPlain = BusinessState.migrate(plain, "personal:49", 49)
		expect.truthy(fromPlain)
		expect.truthy(deepEqual(fromPlain.fixtures, HqFrame.defaultLayout()))
	end)

	t.test("validate refuses a bad layout", function()
		local bad = BusinessState.new("personal:47", 47)
		bad.fixtures = nil
		expect.falsy(BusinessState.validate(bad))
		bad.fixtures = HqFrame.defaultLayout()
		expect.truthy(BusinessState.validate(bad))
		bad.fixtures.Bays = { x = 36, z = -13, yaw = 0 }
		expect.falsy(BusinessState.validate(bad))
		bad.fixtures = HqFrame.defaultLayout()
		bad.fixtures.Netting.yaw = 45
		expect.falsy(BusinessState.validate(bad))
	end)

	t.test("a new state uses the default layout", function()
		local fresh = BusinessState.new("personal:50", 50)
		expect.truthy(deepEqual(fresh.fixtures, HqFrame.defaultLayout()))
		expect.equal(fresh.hqPlacement, nil)
	end)

	-- CM2-V2-SPT: a special tree is refused without the save's runtime unlock set.
	t.test("placeCart refuses a special without the unlock", function()
		local state = BusinessState.new("personal:42", 42)
		state.cash = 1000
		local stock = state.supplier.stock["FrostcrownFir:Medium"]
		local revision = state.revision
		local lines = { { speciesId = "FrostcrownFir", sizeId = "Medium", quantity = 1 } }
		local ok, code = BusinessState.placeCart(state, "special_0001", lines, 100)
		expect.falsy(ok)
		expect.equal(code, "SpecialLocked")
		local okEmpty, codeEmpty = BusinessState.placeCart(state, "special_0002", lines, 100, nil, {})
		expect.falsy(okEmpty)
		expect.equal(codeEmpty, "SpecialLocked")
		local okLegacy, codeLegacy = BusinessState.placeOrder(state, "special_0003", "FrostcrownFir", "Medium", 1, 100)
		expect.falsy(okLegacy)
		expect.equal(codeLegacy, "SpecialLocked")
		expect.equal(state.cash, 1000)
		expect.equal(state.supplier.stock["FrostcrownFir:Medium"], stock)
		expect.equal(next(state.pendingOrders), nil)
		expect.equal(state.revision, revision)
		local placed = BusinessState.placeCart(state, "special_0004", lines, 100, nil, { FrostcrownFir = true })
		expect.truthy(placed)
		expect.equal(state.cash, 1000 - 80)
		expect.equal(state.supplier.stock["FrostcrownFir:Medium"], stock - 1)
	end)

	-- CM2-V2-SPT: no schema bump; an old save gets the special species' price and stock on load.
	t.test("an old save gets the specials on load", function()
		local state = BusinessState.new("personal:42", 42)
		for _, speciesId in ipairs({ "FrostcrownFir", "HollyberrySpruce" }) do
			state.mediumPrices[speciesId] = nil
			for _, sizeId in ipairs(GameConfig.SizeIds) do
				state.supplier.stock[speciesId .. ":" .. sizeId] = nil
			end
		end
		expect.equal(state.schemaVersion, BusinessState.SCHEMA_VERSION)
		local migrated, err = BusinessState.migrate(state, "personal:42", 42)
		expect.equal(err, nil)
		expect.truthy(migrated)
		expect.equal(migrated.schemaVersion, BusinessState.SCHEMA_VERSION)
		expect.equal(BusinessState.SCHEMA_VERSION, 34)
		expect.truthy(BusinessState.validate(migrated))
		expect.equal(migrated.mediumPrices.FrostcrownFir, 1740)
		expect.equal(migrated.mediumPrices.HollyberrySpruce, 1740)
		expect.equal(migrated.supplier.stock["FrostcrownFir:Large"], GameConfig.Supplier.BaseStock.Large)
		for _, sizeId in ipairs(GameConfig.SizeIds) do
			expect.equal(migrated.supplier.stock["HollyberrySpruce:" .. sizeId], GameConfig.Supplier.BaseStock[sizeId])
		end
	end)

	-- CM2-EVENTROBUX E1: an event tree needs the unlock like every special.
	t.test("placeCart refuses an event tree without the unlock", function()
		local state = BusinessState.new("personal:42", 42)
		state.cash = 1000
		local lines = { { speciesId = "SnowberryPine", sizeId = "Medium", quantity = 1 } }
		local ok, code = BusinessState.placeCart(state, "event_0001", lines, 100, nil, {})
		expect.falsy(ok)
		expect.equal(code, "SpecialLocked")
		expect.equal(state.cash, 1000)
		local placed = BusinessState.placeCart(state, "event_0002", lines, 100, nil, { SnowberryPine = true })
		expect.truthy(placed)
		expect.equal(state.cash, 1000 - 95)
	end)
end
