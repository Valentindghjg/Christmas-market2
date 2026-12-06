--!strict
-- CM2-S1: moving the legacy personal record into the first save (PersistenceService.migrateLegacy).
return function(t)
	local BusinessState =
		require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("BusinessState"))
	local PersistenceService = require(
		game:GetService("ServerScriptService")
			:WaitForChild("Server")
			:WaitForChild("Services")
			:WaitForChild("PersistenceService")
	)
	local SaveProfile = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("SaveProfile"))
	local expect = t.expect

	local KEY_NAME_LIMIT = 50 -- real DataStore rule (KeyNameLimit)
	local MAX_USER_ID = 9223372036854774784 -- 2^63 - 1024, the largest Luau number below int64 max
	local SAVE_ID = "42_" .. string.rep("0a", 8)
	local OTHER_ID = "42_" .. string.rep("0b", 8)
	local LEGACY_KEY = "company:personal:42"
	local TARGET_KEY = "company:save:" .. SAVE_ID

	local function deepCopy(value)
		if type(value) ~= "table" then
			return value
		end
		local copy = {}
		for key, inner in pairs(value) do
			copy[key] = deepCopy(inner)
		end
		return copy
	end

	-- Deep-copies on read and write like a real DataStore; throws while failCount > 0.
	-- An optional store.beforeUpdate(key) runs at the start of every UpdateAsync.
	local function fakeStore()
		local store: any = { records = {}, failCount = 0, writes = 0, beforeUpdate = nil }
		function store.UpdateAsync(_, key: string, transform)
			if #key > KEY_NAME_LIMIT then
				error("KeyNameLimit: Key name exceeds the 50 character limit.")
			end
			if store.beforeUpdate then
				store.beforeUpdate(key)
			end
			if store.failCount > 0 then
				store.failCount -= 1
				error("Throttled")
			end
			local nextValue = transform(deepCopy(store.records[key]))
			if nextValue ~= nil then
				store.records[key] = deepCopy(nextValue)
				store.writes += 1
			end
			return deepCopy(store.records[key])
		end
		return store
	end

	local function noWait() end

	local function persistence(store, jobId: string, now: number)
		return PersistenceService.new(store, jobId, function()
			return now
		end, noWait)
	end

	-- A schema 10 personal record with balances, stock, displayed trees, an open order and sales.
	local function legacyRecord(userId: number?)
		local owner = userId or 42
		local record = BusinessState.new("personal:" .. SaveProfile.userIdText(owner), owner)
		record.schemaVersion = 10
		record.saveName = nil
		record.saveSize = nil
		record.cash = 1234
		record.sales = 5
		record.customerVisits = 5
		record.revenue = 400
		record.bays = nil
		record.stock = { ["DouglasFir:Medium"] = 3 }
		record.layout.placements["placement:p1"] = { speciesId = "DouglasFir", sizeId = "Medium", x = 14, z = -3 }
		record.pendingOrders["order:abc12345"] = {
			orderId = "order:abc12345",
			requestId = "abc12345",
			speciesId = "NobleFir",
			sizeId = "Small",
			quantity = 2,
			createdAt = 50,
			dueAt = 110,
			status = "Pending",
		}
		return record
	end

	t.test("moves a personal record into the first save without losing data", function()
		local store = fakeStore()
		store.records[LEGACY_KEY] = legacyRecord()
		local outcome, migratedId = persistence(store, "job-a", 100):migrateLegacy(42, SAVE_ID, "Tree Lot 1")
		expect.equal(outcome, "Migrated")
		expect.equal(migratedId, SAVE_ID)
		local target = store.records[TARGET_KEY]
		expect.truthy(target)
		expect.equal(target.companyId, "save:" .. SAVE_ID)
		expect.equal(target.saveName, "Tree Lot 1")
		expect.equal(target.saveSize, "Solo")
		expect.equal(target._migratedFrom, LEGACY_KEY)
		expect.equal(target._session, nil)
		expect.equal(target.schemaVersion, BusinessState.SCHEMA_VERSION)
		expect.equal(target.cash, 1234)
		expect.equal(target.bays[1].speciesId, "DouglasFir")
		expect.equal(target.bays[1].counts.Medium, 3)
		expect.equal(target.stock, nil)
		expect.truthy(target.layout.placements["placement:p1"])
		expect.equal(target.pendingOrders["order:abc12345"].quantity, 2)
		expect.equal(target.pendingOrders["order:abc12345"].bay, 2)
		expect.equal(target.sales, 5)
		expect.equal(target.revenue, 400)
		local legacy = store.records[LEGACY_KEY]
		expect.equal(legacy._migratedTo, SAVE_ID)
		expect.equal(legacy._migratedAt, 100)
		expect.equal(legacy._session, nil)
		expect.equal(legacy.schemaVersion, 10)
		expect.equal(legacy.cash, 1234)
		expect.equal(legacy.companyId, "personal:42")
	end)

	t.test("is idempotent when run again", function()
		local store = fakeStore()
		store.records[LEGACY_KEY] = legacyRecord()
		local service = persistence(store, "job-a", 100)
		expect.equal(service:migrateLegacy(42, SAVE_ID, "Tree Lot 1"), "Migrated")
		local again, againId = service:migrateLegacy(42, OTHER_ID, "Tree Lot 1")
		expect.equal(again, "Migrated")
		expect.equal(againId, SAVE_ID)
		store.records[TARGET_KEY].cash = 1
		local third, thirdId = persistence(store, "job-b", 200):migrateLegacy(42, OTHER_ID, "Tree Lot 1")
		expect.equal(third, "Migrated")
		expect.equal(thirdId, SAVE_ID)
		expect.equal(store.records[TARGET_KEY].cash, 1)
		expect.equal(store.records["company:save:" .. OTHER_ID], nil)
	end)

	t.test("resumes after a crash between copy and marking", function()
		local store = fakeStore()
		store.records[LEGACY_KEY] = legacyRecord()
		expect.equal(persistence(store, "job-a", 100):migrateLegacy(42, SAVE_ID, "Tree Lot 1"), "Migrated")
		-- Undo step d: the crashed server wrote the save but never marked the legacy record.
		local legacy = store.records[LEGACY_KEY]
		legacy._migratedTo = nil
		legacy._migratedAt = nil
		legacy._session = { jobId = "job-a", expiresAt = 220 }
		store.records[TARGET_KEY].cash = 999
		local outcome, migratedId, errorCode = persistence(store, "job-b", 400):migrateLegacy(42, SAVE_ID, "Tree Lot 1")
		expect.equal(errorCode, nil)
		expect.equal(outcome, "Migrated")
		expect.equal(migratedId, SAVE_ID)
		expect.equal(store.records[TARGET_KEY].cash, 999)
		expect.equal(store.records[LEGACY_KEY]._migratedTo, SAVE_ID)
		expect.equal(store.records[LEGACY_KEY]._session, nil)
	end)

	t.test("fails closed while another server holds the personal record", function()
		local store = fakeStore()
		local record = legacyRecord()
		record._session = { jobId = "job-x", expiresAt = 1000 }
		store.records[LEGACY_KEY] = record
		local outcome, migratedId, errorCode = persistence(store, "job-a", 100):migrateLegacy(42, SAVE_ID, "Tree Lot 1")
		expect.equal(outcome, nil)
		expect.equal(migratedId, nil)
		expect.equal(errorCode, "SessionLocked")
		expect.equal(store.records[TARGET_KEY], nil)
		local legacy = store.records[LEGACY_KEY]
		expect.equal(legacy._session.jobId, "job-x")
		expect.equal(legacy._migratedTo, nil)
		expect.equal(legacy.cash, 1234)
		expect.equal(store.writes, 0)
	end)

	t.test("fails closed on an unmigratable record and leaves it untouched", function()
		local store = fakeStore()
		local record = legacyRecord()
		record.schemaVersion = 99
		store.records[LEGACY_KEY] = record
		local outcome, _, errorCode = persistence(store, "job-a", 100):migrateLegacy(42, SAVE_ID, "Tree Lot 1")
		expect.equal(outcome, nil)
		expect.equal(errorCode, "MigrationFailed")
		expect.equal(store.records[TARGET_KEY], nil)
		local legacy = store.records[LEGACY_KEY]
		expect.equal(legacy._session, nil)
		expect.equal(legacy._migratedTo, nil)
		expect.equal(legacy.schemaVersion, 99)
		expect.equal(legacy.cash, 1234)
	end)

	t.test("reports no legacy record", function()
		local store = fakeStore()
		local outcome, migratedId, errorCode = persistence(store, "job-a", 100):migrateLegacy(42, SAVE_ID, "Tree Lot 1")
		expect.equal(outcome, "NoLegacy")
		expect.equal(migratedId, nil)
		expect.equal(errorCode, nil)
		expect.equal(store.writes, 0)
		expect.equal(next(store.records), nil)
	end)

	t.test("refuses to overwrite an unrelated record at the save key", function()
		local store = fakeStore()
		store.records[LEGACY_KEY] = legacyRecord()
		local unrelated = BusinessState.new("save:" .. SAVE_ID, 42)
		unrelated.cash = 5
		store.records[TARGET_KEY] = unrelated
		local outcome, _, errorCode = persistence(store, "job-a", 100):migrateLegacy(42, SAVE_ID, "Tree Lot 1")
		expect.equal(outcome, nil)
		expect.equal(errorCode, "MigrationConflict")
		local target = store.records[TARGET_KEY]
		expect.equal(target.cash, 5)
		expect.equal(target._migratedFrom, nil)
		local legacy = store.records[LEGACY_KEY]
		expect.equal(legacy._migratedTo, nil)
		expect.equal(legacy._session, nil)
	end)

	t.test("stops before marking when another server took the personal record", function()
		local store = fakeStore()
		store.records[LEGACY_KEY] = legacyRecord()
		local legacyUpdates = 0
		store.beforeUpdate = function(key: string)
			if key ~= LEGACY_KEY then
				return
			end
			legacyUpdates += 1
			if legacyUpdates == 2 then
				-- Another server takes the personal record between copy (a) and marking (d).
				store.records[LEGACY_KEY]._session = { jobId = "job-b", expiresAt = 100 + 300 }
			end
		end
		local outcome, migratedId, errorCode = persistence(store, "job-a", 100):migrateLegacy(42, SAVE_ID, "Tree Lot 1")
		expect.equal(outcome, nil)
		expect.equal(migratedId, nil)
		expect.equal(errorCode, "SessionLocked")
		expect.equal(store.records[TARGET_KEY]._migratedFrom, LEGACY_KEY)
		local legacy = store.records[LEGACY_KEY]
		expect.equal(legacy._migratedTo, nil)
		expect.equal(legacy._session.jobId, "job-b")
		expect.equal(legacy._session.expiresAt, 400)

		store.beforeUpdate = nil
		store.records[LEGACY_KEY]._session = nil
		local again, againId, againError = persistence(store, "job-a", 100):migrateLegacy(42, SAVE_ID, "Tree Lot 1")
		expect.equal(againError, nil)
		expect.equal(again, "Migrated")
		expect.equal(againId, SAVE_ID)
		expect.equal(store.records[LEGACY_KEY]._migratedTo, SAVE_ID)
		expect.equal(store.records[LEGACY_KEY]._session, nil)
	end)

	t.test("refuses to mark a personal record that is no longer a table", function()
		local store = fakeStore()
		store.records[LEGACY_KEY] = legacyRecord()
		local legacyUpdates = 0
		store.beforeUpdate = function(key: string)
			if key ~= LEGACY_KEY then
				return
			end
			legacyUpdates += 1
			if legacyUpdates == 2 then
				store.records[LEGACY_KEY] = "garbage"
			end
		end
		local outcome, migratedId, errorCode = persistence(store, "job-a", 100):migrateLegacy(42, SAVE_ID, "Tree Lot 1")
		expect.equal(outcome, nil)
		expect.equal(migratedId, nil)
		expect.equal(errorCode, "MigrationFailed")
		expect.equal(store.records[LEGACY_KEY], "garbage")
	end)

	-- CM2-S1 Fix round 2 (R3): the failed Studio playtest left this lock behind.
	t.test("clears its lock when the save key is rejected", function()
		local store = fakeStore()
		local legacyKey = "company:personal:4584569287"
		store.records[legacyKey] = legacyRecord(4584569287)
		local longId = "4584569287_" .. string.rep("ab", 16)
		local outcome, migratedId, errorCode =
			persistence(store, "", 100):migrateLegacy(4584569287, longId, "Tree Lot 1")
		expect.equal(outcome, nil)
		expect.equal(migratedId, nil)
		expect.equal(errorCode, "LoadFailed")
		local legacy = store.records[legacyKey]
		expect.equal(legacy._session, nil)
		expect.equal(legacy._migratedTo, nil)
		expect.equal(legacy.cash, 1234)
		expect.equal(store.records["company:save:" .. longId], nil)
	end)

	t.test("clears its lock when marking the personal record fails", function()
		local store = fakeStore()
		store.records[LEGACY_KEY] = legacyRecord()
		local legacyUpdates = 0
		store.beforeUpdate = function(key: string)
			if key ~= LEGACY_KEY then
				return
			end
			legacyUpdates += 1
			if legacyUpdates >= 2 and legacyUpdates <= 4 then
				error("Throttled") -- every retry of step d
			end
		end
		local outcome, migratedId, errorCode = persistence(store, "job-a", 100):migrateLegacy(42, SAVE_ID, "Tree Lot 1")
		expect.equal(outcome, nil)
		expect.equal(migratedId, nil)
		expect.equal(errorCode, "LoadFailed")
		local legacy = store.records[LEGACY_KEY]
		expect.equal(legacy._session, nil)
		expect.equal(legacy._migratedTo, nil)
		expect.equal(store.records[TARGET_KEY]._migratedFrom, LEGACY_KEY)

		store.beforeUpdate = nil
		local again, againId, againError = persistence(store, "job-a", 100):migrateLegacy(42, SAVE_ID, "Tree Lot 1")
		expect.equal(againError, nil)
		expect.equal(again, "Migrated")
		expect.equal(againId, SAVE_ID)
		expect.equal(store.records[LEGACY_KEY]._migratedTo, SAVE_ID)
		expect.equal(store.records[LEGACY_KEY]._session, nil)
	end)

	-- R4: Studio servers all have JobId "", and an expired lock of another job is free.
	t.test("takes over its own leftover lock", function()
		local studio = fakeStore()
		local studioRecord = legacyRecord()
		studioRecord._session = { jobId = "", expiresAt = 100 + 300 }
		studio.records[LEGACY_KEY] = studioRecord
		local outcome, migratedId, errorCode = persistence(studio, "", 100):migrateLegacy(42, SAVE_ID, "Tree Lot 1")
		expect.equal(errorCode, nil)
		expect.equal(outcome, "Migrated")
		expect.equal(migratedId, SAVE_ID)
		expect.equal(studio.records[LEGACY_KEY]._session, nil)

		local expired = fakeStore()
		local expiredRecord = legacyRecord()
		expiredRecord._session = { jobId = "job-z", expiresAt = 100 - 1 }
		expired.records[LEGACY_KEY] = expiredRecord
		local expiredOutcome, expiredId, expiredError =
			persistence(expired, "job-a", 100):migrateLegacy(42, SAVE_ID, "Tree Lot 1")
		expect.equal(expiredError, nil)
		expect.equal(expiredOutcome, "Migrated")
		expect.equal(expiredId, SAVE_ID)
		expect.equal(expired.records[LEGACY_KEY]._session, nil)
	end)

	t.test("migrates the record of a 19-digit user ID", function()
		local store = fakeStore()
		local legacyKey = "company:personal:9223372036854774784"
		store.records[legacyKey] = legacyRecord(MAX_USER_ID)
		local saveId = SaveProfile.newSaveId(MAX_USER_ID, "0F8FAD5B-D9CB-469F-A165-70867728950E")
		local outcome, migratedId, errorCode =
			persistence(store, "job-a", 100):migrateLegacy(MAX_USER_ID, saveId, "Tree Lot 1")
		expect.equal(errorCode, nil)
		expect.equal(outcome, "Migrated")
		expect.equal(migratedId, saveId)
		local targetKey = "company:save:" .. saveId
		expect.truthy(#targetKey <= KEY_NAME_LIMIT)
		expect.truthy(store.records[targetKey])
		expect.equal(store.records[legacyKey]._migratedTo, saveId)
	end)

	-- CM2-46a: schema 17 adds the purchases record (receipts, owned counts, boost time).
	t.test("migrates schema 16 to 17 with empty purchases", function()
		local record = BusinessState.new("save:" .. SAVE_ID, 42)
		record.schemaVersion = 16
		record.purchases = nil
		record.cash = 777
		local migrated, reason = BusinessState.migrate(record, "save:" .. SAVE_ID, 42)
		expect.equal(reason, nil)
		expect.truthy(migrated)
		expect.equal(migrated.schemaVersion, 34)
		expect.equal(migrated.cash, 777)
		expect.equal(#migrated.purchases.receipts, 0)
		expect.equal(next(migrated.purchases.owned), nil)
		expect.equal(migrated.purchases.boosts.CashX2, 0)
		expect.truthy(BusinessState.validate(migrated))
		local v1 = {
			schemaVersion = 1,
			cash = 500,
			reputation = 10,
			stock = {},
			pendingOrders = {},
			history = {},
			sales = 0,
			revenue = 0,
			spent = 0,
		}
		local fromV1 = BusinessState.migrate(v1, "personal:42", 42)
		expect.truthy(fromV1)
		expect.equal(fromV1.schemaVersion, 34)
		expect.equal(fromV1.purchases.boosts.CashX2, 0)
		expect.truthy(BusinessState.validate(fromV1))
		local broken = BusinessState.new("save:" .. SAVE_ID, 42)
		broken.purchases = { receipts = {}, owned = {}, boosts = { CashX2 = -1 } }
		expect.falsy(BusinessState.validate(broken))
		broken.purchases = "none"
		expect.falsy(BusinessState.validate(broken))
	end)

	-- CM2-NET1: schema 26 nets open orders by hand and clears the netting machine's KeepClear box.
	local function schema25()
		local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
		local Staff = require(Shared:WaitForChild("Staff"))
		local record = BusinessState.new("save:" .. SAVE_ID, 42)
		record.schemaVersion = 25
		record.onboarding.netHintDone = nil
		return record, Staff
	end

	t.test("schema 25 save migrates to 26 with netted orders", function()
		local Orders = require(
			game:GetService("ServerScriptService")
				:WaitForChild("Server")
				:WaitForChild("Services")
				:WaitForChild("CustomerOrderService")
		)
		local record = schema25()
		local expires = {}
		for index = 1, 2 do
			local created, order = Orders.createFromSale(record, {
				placementId = "sold_" .. index,
				speciesId = "DouglasFir",
				sizeId = "Medium",
				salePrice = 140,
			}, 100 + index)
			expect.truthy(created)
			expires[index] = order.expiresAt
		end
		local migrated, reason = BusinessState.migrate(record, "save:" .. SAVE_ID, 42)
		expect.equal(reason, nil)
		expect.truthy(migrated)
		expect.equal(migrated.schemaVersion, 34)
		for index = 1, 2 do
			local order = migrated.customerOrders[tostring(index)]
			expect.equal(order.netStage, "netted")
			expect.equal(order.netMethod, "manual")
			expect.equal(order.expiresAt, expires[index])
		end
		expect.equal(migrated.onboarding.netHintDone, false)
		expect.truthy(BusinessState.validate(migrated))
	end)

	t.test("schema 26 stores netting-box trees back", function()
		local record = schema25()
		record.breakArea = { x = -32, z = 4, rotation = 0 }
		record.layout.placements.boxed = {
			speciesId = "DouglasFir",
			sizeId = "Medium",
			transform = { x = 36, y = 0, z = 3, rotation = 0 },
		}
		record.layout.placements.kept = {
			speciesId = "DouglasFir",
			sizeId = "Medium",
			transform = { x = -30, y = 0, z = -20, rotation = 0 },
		}
		record.bays[1] = { speciesId = "DouglasFir", counts = { Medium = 1 } }
		local cash = record.cash
		local migrated = BusinessState.migrate(record, "save:" .. SAVE_ID, 42)
		expect.truthy(migrated)
		expect.equal(migrated.layout.placements.boxed, nil)
		expect.truthy(migrated.layout.placements.kept ~= nil)
		expect.equal(migrated.bays[1].counts.Medium, 2)
		expect.equal(migrated.cash, cash)
		expect.truthy(BusinessState.validate(migrated))
	end)

	t.test("schema 26 refunds a netting-box tree without room", function()
		local GameConfig =
			require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameConfig"))
		local record = schema25()
		record.layout.placements.boxed = {
			speciesId = "DouglasFir",
			sizeId = "Medium",
			transform = { x = 36, y = 0, z = 3, rotation = 0 },
		}
		for index = 1, 4 do
			record.bays[index] = { speciesId = "FrasierFir", counts = { Medium = if index < 4 then 9 else 3 } }
		end
		local cash = record.cash
		local refund = GameConfig.wholesaleFor("DouglasFir", "Medium") :: number
		local migrated = BusinessState.migrate(record, "save:" .. SAVE_ID, 42)
		expect.truthy(migrated)
		expect.equal(migrated.layout.placements.boxed, nil)
		expect.equal(migrated.cash, cash + refund)
		local last = migrated.history[#migrated.history]
		expect.equal(last.kind, "MigrationRefund")
		expect.equal(last.amount, refund)
		expect.truthy(BusinessState.validate(migrated))
	end)

	t.test("schema 26 moves a break area off the machine", function()
		local record, Staff = schema25()
		record.breakArea = { x = 36, z = 3, rotation = 0 }
		local migrated = BusinessState.migrate(record, "save:" .. SAVE_ID, 42)
		expect.truthy(migrated)
		local expected = Staff.defaultBreakArea(migrated)
		expect.equal(migrated.breakArea.x, expected.x)
		expect.equal(migrated.breakArea.z, expected.z)
		expect.truthy(migrated.breakArea.x ~= 36 or migrated.breakArea.z ~= 3)
		expect.truthy(BusinessState.validate(migrated))
	end)

	-- CM2-ONB4: a save from before the ladder gets goalStep on load (met goals skipped, no pay).
	t.test("old save gets goalStep on load", function()
		for _, version in ipairs({ 25, 26 }) do
			local record = BusinessState.new("save:" .. SAVE_ID, 42)
			record.schemaVersion = version
			if version == 25 then
				record.onboarding.netHintDone = nil
			end
			record.onboarding.goalStep = nil
			record.sales = 5
			record.customerVisits = 5
			local cash = record.cash
			local migrated, reason = BusinessState.migrate(record, "save:" .. SAVE_ID, 42)
			expect.equal(reason, nil)
			expect.truthy(migrated)
			expect.equal(migrated.schemaVersion, BusinessState.SCHEMA_VERSION)
			expect.equal(migrated.onboarding.goalStep, 1)
			expect.equal(migrated.cash, cash)
		end
	end)

	-- CM2-DECO3: schema 27 adds decorPlacements; invalid entries go back into the crate on load.
	t.test("schema 27 adds decor placements", function()
		local record = BusinessState.new("save:" .. SAVE_ID, 42)
		record.schemaVersion = 26
		record.decorPlacements = nil
		record.decorInventory = { MarketGiftPile = 3, AdventSnowman = 1 }
		local migrated, reason = BusinessState.migrate(record, "save:" .. SAVE_ID, 42)
		expect.equal(reason, nil)
		expect.truthy(migrated)
		expect.equal(migrated.schemaVersion, 34)
		expect.equal(type(migrated.decorPlacements), "table")
		expect.equal(next(migrated.decorPlacements), nil)
		expect.equal(migrated.decorInventory.MarketGiftPile, 3)
		expect.equal(migrated.decorInventory.AdventSnowman, 1)
		expect.truthy(BusinessState.validate(migrated))
	end)

	t.test("placements round-trip", function()
		local record = BusinessState.new("save:" .. SAVE_ID, 42)
		record.decorPlacements = {
			{ id = "decor:a_000001", itemId = "MarketGiftPile", x = -30, z = 0, yaw = 0 },
			{ id = "decor:b_000001", itemId = "AdventSnowman", x = -30, z = 6, yaw = 45 },
			{ id = "decor:c_000001", itemId = "FrostIgloo", x = -36.5, z = 20.5, yaw = 270 }, -- CM2-G9d-b: outside Checkout3
		}
		expect.truthy(BusinessState.validate(record))
		local migrated = BusinessState.migrate(deepCopy(record), "save:" .. SAVE_ID, 42)
		expect.truthy(migrated)
		expect.equal(#migrated.decorPlacements, 3)
		for index, entry in ipairs(record.decorPlacements) do
			local loaded = migrated.decorPlacements[index]
			for key, value in pairs(entry) do
				expect.equal(loaded[key], value)
			end
		end
		local corrupt = deepCopy(record)
		table.insert(
			corrupt.decorPlacements,
			{ id = "decor:d_000001", itemId = "FrostIgloo", x = 1.25, z = 0, yaw = 0 }
		)
		local fixed = BusinessState.migrate(corrupt, "save:" .. SAVE_ID, 42)
		expect.truthy(fixed)
		expect.equal(#fixed.decorPlacements, 3)
		expect.equal(fixed.decorInventory.FrostIgloo, 1)
		expect.truthy(BusinessState.validate(fixed))
	end)

	t.test("validate rejects bad placements", function()
		local function withPlacements(list)
			local record = BusinessState.new("save:" .. SAVE_ID, 42)
			record.decorPlacements = list
			return BusinessState.validate(record)
		end
		local good = { id = "decor:a_000001", itemId = "MarketGiftPile", x = -30, z = 0, yaw = 0 }
		expect.truthy(withPlacements({ good }))
		local many = {}
		for index = 1, 41 do
			table.insert(many, { id = "decor:m" .. index, itemId = "MarketGiftPile", x = -30, z = 0, yaw = 0 })
		end
		expect.falsy(withPlacements(many))
		local nan = table.clone(good)
		nan.x = 0 / 0
		expect.falsy(withPlacements({ nan }))
		local turned = table.clone(good)
		turned.yaw = 30
		expect.falsy(withPlacements({ turned }))
		expect.falsy(withPlacements({ good, table.clone(good) }))
		expect.falsy(withPlacements("none"))
		expect.falsy(withPlacements({ a = good }))
	end)

	-- CM2-COCOA1: schema 28 adds the cocoaMachine flag.
	t.test("schema 28 adds the cocoa machine flag", function()
		local record = BusinessState.new("save:" .. SAVE_ID, 42)
		record.schemaVersion = 27
		record.cocoaMachine = nil
		local migrated, reason = BusinessState.migrate(record, "save:" .. SAVE_ID, 42)
		expect.equal(reason, nil)
		expect.truthy(migrated)
		expect.equal(migrated.schemaVersion, 34)
		expect.equal(migrated.cocoaMachine, false)
		expect.truthy(BusinessState.validate(migrated))
	end)

	-- CM2-35a: schema 29 adds lot appeal and empty sales stats (no backfill).
	t.test("migrates N-1 to N", function()
		local record = BusinessState.new("save:" .. SAVE_ID, 42)
		record.schemaVersion = 28
		record.appeal = nil
		record.salesStats = nil
		local migrated, reason = BusinessState.migrate(record, "save:" .. SAVE_ID, 42)
		expect.equal(reason, nil)
		expect.truthy(migrated)
		expect.equal(migrated.schemaVersion, 34)
		expect.equal(migrated.appeal.lot, 0)
		expect.equal(#migrated.salesStats.days, 0)
		expect.equal(next(migrated.salesStats.soldBySpecies), nil)
		expect.equal(migrated.salesStats.treesBought, 0)
		expect.equal(migrated.salesStats.supplierSpent, 0)
		expect.truthy(BusinessState.validate(migrated))
	end)

	t.test("cocoa machine round-trip", function()
		local record = BusinessState.new("save:" .. SAVE_ID, 42)
		record.cocoaMachine = true
		record.decorPlacements = {
			{ id = "decor:cocoa_000001", itemId = "CocoaMachine", x = -30, z = 0, yaw = 90 },
		}
		expect.truthy(BusinessState.validate(record))
		local loaded = BusinessState.migrate(deepCopy(record), "save:" .. SAVE_ID, 42)
		expect.truthy(loaded)
		expect.equal(loaded.cocoaMachine, true)
		expect.equal(#loaded.decorPlacements, 1)
		expect.equal(loaded.decorPlacements[1].itemId, "CocoaMachine")
		expect.equal(loaded.decorPlacements[1].yaw, 90)
		expect.equal(loaded.decorInventory.CocoaMachine, nil)
		expect.truthy(BusinessState.validate(loaded))
	end)

	-- CM2-SAVETOLERANT: unknown ids of a newer build are held, never fail the load.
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

	t.test("schema 31 with unknown ids migrates to the current schema and keeps them", function()
		local record = BusinessState.new("save:" .. SAVE_ID, 42)
		record.schemaVersion = 31
		record.fixtures = nil -- CM2-LAYOUTFREE-b: schema 34
		record.decorInventory = { FutureDecor = 2 }
		local placed = { id = "decor:f_000001", itemId = "FutureDecor", x = 10, z = 20, yaw = 0 } -- Checkout2
		record.decorPlacements = { placed }
		record.bays[2] = { speciesId = "FutureFir", counts = { Medium = 3 } }
		local migrated, reason = BusinessState.migrate(record, "save:" .. SAVE_ID, 42)
		expect.equal(reason, nil)
		expect.truthy(migrated)
		expect.equal(migrated.schemaVersion, BusinessState.SCHEMA_VERSION)
		expect.truthy(BusinessState.validate(migrated))
		local held = migrated.unknownHeld
		expect.equal(held.decor.FutureDecor, 2)
		expect.truthy(deepEqual(held.placedDecor[1], placed))
		expect.equal(held.stock[1].speciesId, "FutureFir")
		expect.equal(held.stock[1].quantity, 3)
		expect.equal(next(migrated.decorPlacements), nil)
		expect.equal(migrated.decorInventory.FutureDecor, nil)
	end)

	t.test("higher schema stays refused and untouched", function()
		local store = fakeStore()
		local record = BusinessState.new("save:" .. SAVE_ID, 42)
		record.schemaVersion = BusinessState.SCHEMA_VERSION + 1
		record.decorInventory = { FutureDecor = 2 }
		store.records[TARGET_KEY] = deepCopy(record)
		local before = deepCopy(record)
		local state, errorCode = persistence(store, "job-a", 100):load("save:" .. SAVE_ID, 42)
		expect.equal(state, nil)
		expect.truthy(string.find(tostring(errorCode), "LoadFailed:", 1, true) == 1)
		expect.truthy(string.find(tostring(errorCode), "UnsupportedSchema", 1, true))
		expect.truthy(deepEqual(store.records[TARGET_KEY], before))
		expect.equal(store.records[TARGET_KEY]._session, nil)
		expect.equal(store.writes, 0)
	end)

	t.test("persistence keeps unknown ids over load, save, load", function()
		local store = fakeStore()
		local record = BusinessState.new("save:" .. SAVE_ID, 42)
		record.decorInventory = { FutureDecor = 2 }
		record.bays[2] = { speciesId = "FutureFir", counts = { Medium = 3 } }
		record.futureField = { note = "x", n = 7 } -- unknown top-level field (base-chat ruling)
		store.records[TARGET_KEY] = deepCopy(record)
		local service = persistence(store, "job-a", 100)
		local state, loadError = service:load("save:" .. SAVE_ID, 42)
		expect.equal(loadError, nil)
		expect.truthy(state)
		local held = deepCopy(state.unknownHeld)
		expect.equal(held.decor.FutureDecor, 2)
		state.cash += 1
		local saved, saveError = service:save("save:" .. SAVE_ID, state)
		expect.truthy(saved)
		expect.equal(saveError, nil)
		local released = service:release("save:" .. SAVE_ID)
		expect.truthy(released)
		local raw = store.records[TARGET_KEY]
		expect.truthy(deepEqual(raw.unknownHeld, held))
		expect.truthy(deepEqual(raw.futureField, { note = "x", n = 7 }))
		expect.equal(raw.cash, record.cash + 1)
		expect.equal(raw._session, nil)
		local again, againError = persistence(store, "job-b", 200):load("save:" .. SAVE_ID, 42)
		expect.equal(againError, nil)
		expect.truthy(again)
		expect.truthy(deepEqual(again.unknownHeld, held))
		expect.truthy(deepEqual(again.futureField, { note = "x", n = 7 }))
	end)
end
