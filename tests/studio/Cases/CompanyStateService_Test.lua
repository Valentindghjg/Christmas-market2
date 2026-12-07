--!strict
return function(t)
	local BusinessState = require(game:GetService("ReplicatedStorage").Shared.BusinessState)
	local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
	local Service = require(
		game:GetService("ServerScriptService")
			:WaitForChild("Server")
			:WaitForChild("Services")
			:WaitForChild("CompanyStateService")
	)
	local expect = t.expect

	local function fakePersistence()
		local records = {}
		return {
			load = function(_, companyId, ownerUserId)
				records[companyId] = records[companyId] or BusinessState.new(companyId, ownerUserId)
				return records[companyId], nil
			end,
			save = function(_, companyId, state)
				records[companyId] = state
				return true, nil
			end,
			release = function()
				return true, nil
			end,
		}
	end

	local function order(requestId)
		return {
			version = 1,
			requestId = requestId,
			action = "Supplier.PlaceOrder",
			payload = { speciesId = "FrasierFir", sizeId = "Medium", quantity = 2 },
		}
	end

	-- The authoritative service derives the cost and increments revision once.
	t.test("applies a purchase once", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		expect.truthy(service:loadCompany("personal:42", 42))
		local response = service:handle("personal:42", 42, order("order_1111"))
		expect.truthy(response.ok)
		expect.equal(response.data.cost, 64)
		expect.equal(response.data.orderId, "order:order_1111")
		expect.equal(response.data.bay, 1)
		expect.equal(response.revision, 1)
	end)

	-- CM2-SUP: a replayed cart cannot debit a second time.
	t.test("a replayed cart debits once", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end, function()
			return 0.5
		end)
		local state = service:loadCompany("personal:42", 42)
		state.cash = 1000
		local request = {
			version = 1,
			requestId = "cart_replay_1",
			action = "Supplier.PlaceOrder",
			payload = {
				lines = {
					{ speciesId = "DouglasFir", sizeId = "Small", quantity = 1 },
					{ speciesId = "DouglasFir", sizeId = "Medium", quantity = 2 },
					{ speciesId = "FrasierFir", sizeId = "Small", quantity = 1 },
					{ speciesId = "FrasierFir", sizeId = "Medium", quantity = 1 },
				},
			},
		}
		local first = service:handle("personal:42", 42, request)
		expect.truthy(first.ok)
		expect.equal(first.data.cost, 133)
		expect.equal(first.data.quantity, 5)
		expect.equal(#first.data.orderIds, 4)
		local cash, revision = state.cash, first.revision
		expect.equal(cash, 1000 - 133)
		local replay = service:handle("personal:42", 42, request)
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(replay.revision, revision)
		expect.equal(state.cash, cash)
	end)

	-- A replay cannot debit a second time or increment revision.
	t.test("rejects replayed financial request", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		expect.truthy(service:loadCompany("personal:42", 42))
		expect.truthy(service:handle("personal:42", 42, order("order_2222")).ok)
		local replay = service:handle("personal:42", 42, order("order_2222"))
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(replay.revision, 1)
	end)

	-- Autosave persists all healthy sessions without accepting client input.
	t.test("autosaves loaded company", function()
		local saves = 0
		local persistence = fakePersistence()
		local originalSave = persistence.save
		persistence.save = function(self, companyId, state)
			saves += 1
			return originalSave(self, companyId, state)
		end
		local service = Service.new(persistence, function()
			return 100
		end)
		expect.truthy(service:loadCompany("personal:42", 42))
		expect.truthy(service:autosaveAll())
		expect.equal(saves, 1)
	end)

	-- Auto pricing mutates in memory and is persisted once by the next flush.
	t.test("applies automatic pricing through the authoritative save boundary", function()
		local saves = 0
		local persistence = fakePersistence()
		local originalSave = persistence.save
		persistence.save = function(self, companyId, state)
			saves += 1
			return originalSave(self, companyId, state)
		end
		local service = Service.new(persistence, function()
			return 100
		end)
		local state = service:loadCompany("personal:42", 42)
		state.autoPricing = true
		state.layout.placements.fir_1 = { speciesId = "FrasierFir", sizeId = "Medium" }
		local ok, updated = service:applyAutoPricingAll()
		expect.truthy(ok)
		expect.equal(updated, 1)
		expect.equal(state.mediumPrices.FrasierFir, 155)
		expect.equal(saves, 0)
		expect.truthy(service:isDirty("personal:42"))
		expect.truthy(service:flushDirty())
		expect.equal(saves, 1)
		expect.truthy(service:flushDirty())
		expect.equal(saves, 1)
		-- An unchanged price does not dirty the record again.
		local _, repeated = service:applyAutoPricingAll()
		expect.equal(repeated, 0)
		expect.falsy(service:isDirty("personal:42"))
	end)

	t.test("simulates a successful customer sale through the save boundary", function()
		local saves = 0
		local persistence = fakePersistence()
		local originalSave = persistence.save
		persistence.save = function(self, companyId, state)
			saves += 1
			return originalSave(self, companyId, state)
		end
		local service = Service.new(persistence, function()
			return 100
		end, function()
			return 0
		end)
		local synced = 0
		service:setPlacementsChangedHandler(function(companyId, placements)
			expect.equal(companyId, "personal:42")
			expect.equal(next(placements), nil)
			synced += 1
		end)
		local state = service:loadCompany("personal:42", 42)
		state.layout.placements.fir = { speciesId = "FrasierFir", sizeId = "Small" }
		local ok, sales = service:simulateCustomerVisits()
		expect.truthy(ok)
		expect.equal(sales, 1)
		expect.equal(state.sales, 1)
		expect.equal(synced, 1)
		expect.truthy(service:flushDirty())
		expect.equal(saves, 1)
	end)

	t.test("deliveries land in their bay through the save boundary", function()
		local persistence = fakePersistence()
		local service = Service.new(persistence, function()
			return 160
		end)
		local synced = {}
		service:setReceivingChangedHandler(function(companyId, bays)
			table.insert(synced, { companyId = companyId, bays = bays })
		end)
		local state = service:loadCompany("personal:42", 42)
		expect.truthy(BusinessState.placeOrder(state, "worker_999", "FrasierFir", "Medium", 1, 100))
		local ok, delivered = service:reconcileDeliveriesAll()
		expect.truthy(ok)
		expect.equal(delivered, 1)
		expect.equal(state.pendingOrders["order:worker_999"], nil)
		expect.equal(state.bays[1].counts.Medium, 1)
		expect.truthy(service:isDirty("personal:42"))
		expect.equal(#synced, 1)
		expect.equal(synced[1].companyId, "personal:42")
		expect.equal(synced[1].bays[1].counts.Medium, 1)
		expect.equal(synced[1].bays[1].arrivesIn, -1)
		-- Without open orders the pass skips the company.
		local _, again = service:reconcileDeliveriesAll()
		expect.equal(again, 0)
		expect.equal(#synced, 1)
	end)

	local function stockPlace(requestId: string, x: number, z: number, count: number)
		return {
			version = 1,
			requestId = requestId,
			action = "Stock.Place",
			payload = {
				bay = 1,
				speciesId = "DouglasFir",
				sizeId = "Medium",
				x = x,
				z = z,
				rotation = 0,
				count = count,
				gap = 0.5,
			},
		}
	end

	-- OBSERVED: stocking needs empty hands.
	t.test("Stock actions refuse a player carrying a tree", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		local state = service:loadCompany("personal:42", 42)
		state.bays[1] = { speciesId = "DouglasFir", counts = { Medium = 2 } }
		state.customerOrders["1"] = {
			orderNumber = 1,
			speciesId = "DouglasFir",
			sizeId = "Medium",
			heightTenths = 75,
			salePrice = 70,
			soldAt = 100,
			expiresAt = 220,
			parkingSpace = 1,
			carriedBy = 42,
			queueSeconds = 0,
		}
		state.nextOrderNumber = 2
		expect.truthy(BusinessState.validate(state))
		local response = service:handle("personal:42", 42, stockPlace("hands_full_1", -35, -13, 1))
		expect.falsy(response.ok)
		expect.equal(response.errorCode, "HandsFull")
		expect.equal(state.bays[1].counts.Medium, 2)
		expect.equal(next(state.layout.placements), nil)
	end)

	-- CM2-50FIX: FAIL details name who holds a tree and which request placed a pending order.
	t.test("snapshotForTest names the carrier and the pending request", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		local state = service:loadCompany("personal:42", 42)
		state.bays[1] = { speciesId = "DouglasFir", counts = { Medium = 2 } }
		state.customerOrders["1"] = {
			orderNumber = 1,
			speciesId = "DouglasFir",
			sizeId = "Medium",
			heightTenths = 75,
			salePrice = 70,
			soldAt = 100,
			expiresAt = 220,
			parkingSpace = 1,
			carriedBy = 42,
			queueSeconds = 0,
		}
		state.nextOrderNumber = 2
		state.pendingOrders["po_1"] = {
			orderId = "po_1",
			requestId = "lotmanager:3:100",
			speciesId = "DouglasFir",
			sizeId = "Medium",
			quantity = 1,
			createdAt = 100,
			dueAt = 160,
			status = "Pending",
			bay = 1,
		}
		expect.truthy(BusinessState.validate(state))
		local snapshot = service:snapshotForTest("personal:42") :: any
		expect.equal(snapshot.customerOrders[1].carriedBy, 42)
		expect.equal(snapshot.pendingOrders[1].requestId, "lotmanager:3:100")
	end)

	t.test("a replayed row fill places nothing twice", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		local state = service:loadCompany("personal:42", 42)
		state.bays[1] = { speciesId = "DouglasFir", counts = { Medium = 9 } }
		-- CM2-25/26: the default break area (candidate 1) covers this row; it stands elsewhere here.
		state.breakArea = { x = 25.5, z = -22, rotation = 0 }
		local first = service:handle("personal:42", 42, stockPlace("row_fill_01", -35, -20, 5))
		expect.truthy(first.ok)
		expect.equal(#first.data.placementIds, 5)
		local replay = service:handle("personal:42", 42, stockPlace("row_fill_01", -35, -20, 5))
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		local placements = 0
		for _ in pairs(state.layout.placements) do
			placements += 1
		end
		expect.equal(placements, 5)
		expect.equal(state.bays[1].counts.Medium, 4)
	end)

	t.test("cashier raises customer processing capacity", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end, function()
			return 0
		end)
		local state = service:loadCompany("personal:42", 42)
		state.progression.parkingTier = 2
		state.staff.Cashier = 1
		state.layout.placements.fir_1 = { speciesId = "FrasierFir", sizeId = "Small" }
		state.layout.placements.fir_2 = { speciesId = "NobleFir", sizeId = "Small" }
		local ok, sales = service:simulateCustomerVisits()
		expect.truthy(ok)
		expect.equal(sales, 2)
		expect.equal(state.sales, 2)
	end)

	-- Player actions never write to the DataStore directly; the flush batches them.
	t.test("batches player actions into one flush", function()
		local saves = 0
		local persistence = fakePersistence()
		local originalSave = persistence.save
		persistence.save = function(self, companyId, state)
			saves += 1
			return originalSave(self, companyId, state)
		end
		local service = Service.new(persistence, function()
			return 100
		end)
		expect.truthy(service:loadCompany("personal:42", 42))
		expect.truthy(service:handle("personal:42", 42, order("batch_0001")).ok)
		-- The second order is unaffordable but still records its request ID.
		expect.falsy(service:handle("personal:42", 42, order("batch_0002")).ok)
		expect.equal(saves, 0)
		expect.truthy(service:flushDirty())
		expect.equal(saves, 1)
	end)

	t.test("returns the original outcome for a retried request", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		expect.truthy(service:loadCompany("personal:42", 42))
		expect.truthy(service:handle("personal:42", 42, order("retry_0001")).ok)
		local replay = service:handle("personal:42", 42, order("retry_0001"))
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(replay.previousResult, "Success")
	end)

	t.test("caps total request volume per player across actions", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		expect.truthy(service:loadCompany("personal:42", 42))
		local payloads = {
			["Company.GetSummary"] = {},
			["Supplier.RequestQuote"] = { speciesId = "FrasierFir", sizeId = "Medium" },
			["Pricing.SetAuto"] = { enabled = false },
			["Quest.Claim"] = { slot = 1, period = 0 },
			["Employee.Hire"] = { employeeId = "Cashier" },
		}
		local actions =
			{ "Company.GetSummary", "Supplier.RequestQuote", "Pricing.SetAuto", "Quest.Claim", "Employee.Hire" }
		local limited = 0
		for index = 1, 50 do
			local action = actions[(index % #actions) + 1]
			local response = service:handle("personal:42", 42, {
				version = 1,
				requestId = string.format("flood_%04d", index),
				action = action,
				payload = payloads[action],
			})
			if response.errorCode == "RateLimited" then
				limited += 1
			end
		end
		-- Each action alone stays under its 10/10s limit; the 40/10s total cap applies.
		expect.equal(limited, 10)
	end)

	-- A runtime error must not leave the company busy forever or stall other companies.
	t.test("fails closed after an internal error without wedging the server", function()
		local saves = 0
		local persistence = fakePersistence()
		local originalSave = persistence.save
		persistence.save = function(self, companyId, state)
			saves += 1
			return originalSave(self, companyId, state)
		end
		local service = Service.new(persistence, function()
			return 100
		end, function()
			return 0
		end)
		local broken = service:loadCompany("personal:42", 42)
		local healthy = service:loadCompany("personal:77", 77)
		broken.staff = nil
		healthy.layout.placements.fir = { speciesId = "FrasierFir", sizeId = "Small" }
		local ok, sales, failures = service:simulateCustomerVisits()
		expect.falsy(ok)
		expect.equal(sales, 1)
		expect.equal(failures, 1)
		expect.falsy(service:isAvailable("personal:42"))
		expect.truthy(service:isAvailable("personal:77"))
		expect.equal(service:handle("personal:42", 42, order("broken_001")).errorCode, "CompanyUnavailable")
		-- The possibly half-mutated record is never persisted.
		expect.truthy(service:flushDirty())
		expect.equal(saves, 1)
		local unloaded, reason = service:unloadCompany("personal:42")
		expect.falsy(unloaded)
		expect.equal(reason, "InternalError")
		expect.equal(saves, 1)
	end)

	-- CM2-HANG41: the section lock is bounded; a broken holder never wedges a caller.
	local function countingService()
		local persistence: any = fakePersistence()
		persistence.saves = 0
		local originalSave = persistence.save
		persistence.save = function(self, companyId, state)
			persistence.saves += 1
			return originalSave(self, companyId, state)
		end
		local service = Service.new(persistence, function()
			return 100
		end, function()
			return 0
		end, function() end)
		expect.truthy(service:loadCompany("personal:42", 42))
		return service, persistence
	end

	t.test("a stuck section lock times out with CompanyUnavailable", function()
		local service = countingService()
		local session = service._sessions["personal:42"]
		session.busy = true
		local waits = 0
		service._lockWait = function(): number
			waits += 1
			return 1
		end
		expect.equal(service:handle("personal:42", 42, order("stuck_0001")).errorCode, "CompanyUnavailable")
		expect.equal(waits, 10)
		expect.truthy(session.busy)
	end)

	t.test("a failing tutorial read does not wedge the lock", function()
		local service = countingService()
		local session = service._sessions["personal:42"]
		service.tutorialAttribute = function()
			error("tutorial read failed", 0)
		end
		expect.truthy(service:handle("personal:42", 42, order("tutor_0001")).ok)
		expect.equal(session.busy, false)
		-- The second call is a read: a new company cannot afford a second order.
		local summary = service:handle("personal:42", 42, {
			version = 1,
			requestId = "tutor_0002",
			action = "Company.GetSummary",
			payload = {},
		})
		expect.truthy(summary.ok)
	end)

	t.test("unload with a stuck lock fails closed without a save", function()
		local service, persistence = countingService()
		local session = service._sessions["personal:42"]
		session.busy = true
		service._lockWait = function(): number
			return 1
		end
		local savesBefore = persistence.saves
		local unloaded, reason = service:unloadCompany("personal:42")
		expect.equal(unloaded, false)
		expect.equal(reason, "InternalError")
		expect.equal(persistence.saves, savesBefore)
		expect.falsy(service:isAvailable("personal:42"))
	end)

	t.test("tolerates transient save failures until the fail-closed window", function()
		local clock = 100
		local persistence = fakePersistence()
		persistence.save = function()
			return false, "SaveFailed:Throttled"
		end
		local service = Service.new(persistence, function()
			return clock
		end)
		expect.truthy(service:loadCompany("personal:42", 42))
		expect.truthy(service:handle("personal:42", 42, order("transient_1")).ok)
		expect.falsy(service:flushDirty())
		expect.truthy(service:isAvailable("personal:42"))
		expect.truthy(service:isDirty("personal:42"))
		clock += 90
		expect.falsy(service:flushDirty())
		expect.falsy(service:isAvailable("personal:42"))
	end)

	t.test("fails closed immediately when the session lock is lost", function()
		local persistence = fakePersistence()
		persistence.save = function()
			return false, "SessionLocked"
		end
		local service = Service.new(persistence, function()
			return 100
		end)
		expect.truthy(service:loadCompany("personal:42", 42))
		expect.falsy(service:autosaveAll())
		expect.falsy(service:isAvailable("personal:42"))
	end)

	t.test("refuses a second load while a session for the company exists", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		expect.truthy(service:loadCompany("personal:42", 42))
		local state, reason = service:loadCompany("personal:42", 42)
		expect.equal(state, nil)
		expect.equal(reason, "SessionBusy")
	end)

	t.test("unload saves the final record once and releases the lock", function()
		local saves, releases = 0, 0
		local persistence = fakePersistence()
		local originalSave = persistence.save
		persistence.save = function(self, companyId, state)
			saves += 1
			return originalSave(self, companyId, state)
		end
		persistence.release = function()
			releases += 1
			return true, nil
		end
		local service = Service.new(persistence, function()
			return 100
		end)
		expect.truthy(service:loadCompany("personal:42", 42))
		expect.truthy(service:handle("personal:42", 42, order("unload_001")).ok)
		expect.truthy(service:unloadCompany("personal:42"))
		expect.truthy(service:unloadCompany("personal:42"))
		expect.equal(saves, 1)
		expect.equal(releases, 1)
		expect.falsy(service:isAvailable("personal:42"))
		expect.truthy(service:loadCompany("personal:42", 42))
	end)

	-- CM2-R3: a live session that stops accepting mutations is reported once with a code.
	local function failureRecorder(service)
		local calls = {}
		service:setSessionFailedHandler(function(companyId, code)
			table.insert(calls, { companyId = companyId, code = code })
		end)
		return calls
	end

	t.test("reports a lost lock once through the failure handler", function()
		local persistence = fakePersistence()
		persistence.save = function()
			return false, "SessionLocked"
		end
		local service = Service.new(persistence, function()
			return 100
		end)
		local calls = failureRecorder(service)
		expect.truthy(service:loadCompany("personal:42", 42))
		expect.falsy(service:flushDirty(true))
		service:flushDirty(true)
		expect.equal(#calls, 1)
		expect.equal(calls[1].companyId, "personal:42")
		expect.equal(calls[1].code, "SessionLocked")
		expect.falsy(service:isAvailable("personal:42"))
	end)

	t.test("reports an internal error through the failure handler", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end, function()
			return 0
		end)
		local calls = failureRecorder(service)
		local broken = service:loadCompany("personal:42", 42)
		broken.staff = nil
		service:simulateCustomerVisits()
		service:simulateCustomerVisits()
		expect.equal(#calls, 1)
		expect.equal(calls[1].code, "InternalError")
		-- Unloading never reports again.
		service:unloadCompany("personal:42")
		expect.equal(#calls, 1)
	end)

	t.test("reports a save outage after the fail-closed window", function()
		local clock = 100
		local persistence = fakePersistence()
		persistence.save = function()
			return false, "SaveFailed:Throttled"
		end
		local service = Service.new(persistence, function()
			return clock
		end)
		local calls = failureRecorder(service)
		expect.truthy(service:loadCompany("personal:42", 42))
		expect.falsy(service:flushDirty(true))
		clock += GameConfig.SaveFailClosedSeconds - 1
		expect.falsy(service:flushDirty())
		expect.equal(#calls, 0)
		expect.truthy(service:isAvailable("personal:42"))
		clock += 1
		expect.falsy(service:flushDirty())
		expect.equal(#calls, 1)
		expect.equal(calls[1].code, "SaveFailed")
		expect.falsy(service:isAvailable("personal:42"))
	end)

	-- CM2-S2: co-op saves. The fake stores a deep copy on every save, like a DataStore.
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

	local function copyingPersistence()
		local persistence: any = { records = {}, saves = 0, failSaves = false }
		function persistence.load(_, companyId, ownerUserId)
			local stored = persistence.records[companyId] or BusinessState.new(companyId, ownerUserId)
			return deepCopy(stored), nil
		end
		function persistence.save(_, companyId, state)
			persistence.saves += 1
			if persistence.failSaves then
				return false, "SaveFailed:Throttled"
			end
			persistence.records[companyId] = deepCopy(state)
			return true, nil
		end
		function persistence.release()
			return true, nil
		end
		return persistence
	end

	local SHARED = "save:42_" .. string.rep("0c", 8)
	local BIG_MEMBER = 9223372036854774784

	local function sharedService(persistence, cash: number?)
		local service = Service.new(persistence, function()
			return 100
		end)
		local state = service:loadCompany(SHARED, 42)
		state.saveSize = "Quad"
		state.members["43"] = "Member"
		state.members["9223372036854774784"] = "Member"
		state.cash = cash or 10000
		return service, state
	end

	local function act(service, userId: number, requestId: string, action: string, payload)
		return service:handle(SHARED, userId, {
			version = 1,
			requestId = requestId,
			action = action,
			payload = payload,
		})
	end

	t.test("members of a shared save may do every gameplay action", function()
		local PricingService = require(
			game:GetService("ServerScriptService")
				:WaitForChild("Server")
				:WaitForChild("Services")
				:WaitForChild("PricingService")
		)
		local service = sharedService(copyingPersistence())
		expect.truthy(act(service, 43, "member_order_1", "Supplier.PlaceOrder", {
			speciesId = "FrasierFir",
			sizeId = "Medium",
			quantity = 2,
		}).ok)
		local minimum = PricingService.bounds("FrasierFir")
		expect.truthy(act(service, 43, "member_price_1", "Pricing.SetMediumPrice", {
			speciesId = "FrasierFir",
			mediumPrice = minimum,
		}).ok)
		expect.truthy(act(service, 43, "member_hire_1", "Employee.Hire", { employeeId = "Cashier" }).ok)
		expect.truthy(act(service, 43, "member_summary_1", "Company.GetSummary", {}).ok)
		local stranger = act(service, 44, "stranger_order_1", "Supplier.PlaceOrder", {
			speciesId = "FrasierFir",
			sizeId = "Medium",
			quantity = 1,
		})
		expect.falsy(stranger.ok)
		expect.equal(stranger.errorCode, "Forbidden")
		local strangerQuery = act(service, 44, "stranger_summary_1", "Company.GetSummary", {})
		expect.equal(strangerQuery.errorCode, "Forbidden")
		expect.truthy(act(service, BIG_MEMBER, "big_hire_1", "Employee.Hire", { employeeId = "LotWorker" }).ok)
		expect.equal(service:memberRole(SHARED, 43), "Member")
		expect.equal(service:memberRole(SHARED, 42), "Owner")
		expect.equal(service:memberRole(SHARED, BIG_MEMBER), "Member")
		expect.equal(service:memberRole(SHARED, 44), nil)
	end)

	-- CM2-G7: the Pricing tab reads the server-derived pricing table from the summary.
	t.test("the company summary carries the pricing table", function()
		local service = sharedService(copyingPersistence())
		local response = act(service, 43, "member_pricing_summary_1", "Company.GetSummary", {})
		expect.truthy(response.ok)
		local pricing = response.data.pricing
		expect.equal(#pricing.species, 4)
		expect.equal(pricing.species[1].speciesId, "DouglasFir")
		expect.equal(pricing.species[1].mediumPrice, 140)
		expect.equal(pricing.species[1].sentiment, "Fair")
		expect.equal(pricing.automatic, false)
	end)

	t.test("a manual price and the auto flag survive a save and reload", function()
		local persistence = copyingPersistence()
		local service = sharedService(persistence)
		expect.truthy(act(service, 43, "member_price_reload_1", "Pricing.SetMediumPrice", {
			speciesId = "FrasierFir",
			mediumPrice = 150,
		}).ok)
		expect.truthy(act(service, 43, "member_auto_reload_1", "Pricing.SetAuto", { enabled = true }).ok)
		expect.truthy(service:unloadCompany(SHARED))
		local reloaded = Service.new(persistence, function()
			return 100
		end)
		local state = reloaded:loadCompany(SHARED, 42)
		expect.truthy(state)
		expect.equal(state.mediumPrices.FrasierFir, 150)
		expect.equal(state.autoPricing, true)
	end)

	t.test("two members never double-spend the shared cash", function()
		local persistence = copyingPersistence()
		local cost = 64 -- FrasierFir Medium x2 at the server wholesale price
		local service, state = sharedService(persistence, cost + 1)
		local payload = { speciesId = "FrasierFir", sizeId = "Medium", quantity = 2 }
		local first = act(service, 42, "shared_order_a", "Supplier.PlaceOrder", payload)
		expect.truthy(first.ok)
		expect.equal(first.data.cost, cost)
		local second = act(service, 43, "shared_order_b", "Supplier.PlaceOrder", payload)
		expect.falsy(second.ok)
		expect.equal(second.errorCode, "InsufficientFunds")
		local replay = act(service, 43, "shared_order_a", "Supplier.PlaceOrder", payload)
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(state.cash, 1)
		expect.equal(state.spent, cost)
		expect.truthy(service:flushDirty())
		local stored = persistence.records[SHARED]
		local pending = 0
		for _ in pairs(stored.pendingOrders) do
			pending += 1
		end
		expect.equal(pending, 1)
		expect.equal(stored.cash, 1)
		expect.equal(stored.spent, cost)
	end)

	-- CM2-PARK: a parking purchase is idempotent through the action protocol.
	t.test("a replayed parking purchase charges once", function()
		local service, state = sharedService(copyingPersistence(), 400)
		local revision = state.revision
		local first = act(service, 42, "park_tier_2", "Progression.BuyParking", { tier = 2 })
		expect.truthy(first.ok)
		expect.equal(first.data, 2)
		local replay = act(service, 42, "park_tier_2", "Progression.BuyParking", { tier = 2 })
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(replay.previousResult, "Success")
		expect.equal(state.cash, 0)
		expect.equal(state.progression.parkingTier, 2)
		expect.equal(state.revision, revision + 1)
	end)

	t.test("changeTeam saves at once and stays dirty when the save fails", function()
		local persistence = copyingPersistence()
		local service = Service.new(persistence, function()
			return 100
		end)
		local state = service:loadCompany(SHARED, 42)
		state.saveSize = "Duo"
		state.inviteCode = "12345"
		local ok, reason, result, saved = service:changeTeam(SHARED, function(live)
			return BusinessState.addMember(live, 43, "12345")
		end, true)
		expect.truthy(ok)
		expect.equal(reason, nil)
		expect.equal(result.outcome, "Joined")
		expect.truthy(saved)
		expect.equal(persistence.saves, 1)
		expect.equal(persistence.records[SHARED].members["43"], "Member")
		expect.falsy(service:isDirty(SHARED))
		expect.equal(state.revision, 0)

		local refused, refusedReason, _, refusedSaved = service:changeTeam(SHARED, function(live)
			return BusinessState.addMember(live, 44, "12345")
		end, true)
		expect.falsy(refused)
		expect.equal(refusedReason, "SaveFull")
		expect.falsy(refusedSaved)
		expect.equal(persistence.saves, 1)

		persistence.failSaves = true
		local kept, keptReason, _, keptSaved = service:changeTeam(SHARED, function(live)
			return BusinessState.removeMember(live, 43)
		end, true)
		expect.truthy(kept)
		expect.equal(keptReason, nil)
		expect.falsy(keptSaved)
		expect.equal(persistence.saves, 2)
		expect.truthy(service:isDirty(SHARED))
		expect.truthy(service:isAvailable(SHARED))
		expect.equal(state.members["43"], nil)

		local team = service:teamInfo(SHARED)
		expect.equal(team.ownerUserId, 42)
		expect.equal(team.saveSize, "Duo")
		expect.equal(team.inviteCode, "12345")
		team.members["99"] = "Member"
		expect.equal(state.members["99"], nil)
		expect.truthy(service:hasSession(SHARED))
		expect.falsy(service:isFailed(SHARED))
		local missing, missingReason = service:changeTeam("save:none", function()
			return true
		end, true)
		expect.falsy(missing)
		expect.equal(missingReason, "CompanyUnavailable")
	end)

	-- CM2-R5: final-save retries. save logs every call and fails while failures > 0;
	-- release logs every call. The injected wait records its values, then runs env.onWait.
	local RETRY_ID = "save:42_" .. string.rep("0d", 8)

	local function retryPersistence()
		local persistence: any = { records = {}, log = {}, failures = 0 }
		function persistence.load(_, companyId, ownerUserId)
			local stored = persistence.records[companyId]
			if stored then
				return deepCopy(stored), nil
			end
			return BusinessState.new(companyId, ownerUserId), nil
		end
		function persistence.save(_, companyId, state)
			table.insert(persistence.log, "save")
			if persistence.failures > 0 then
				persistence.failures -= 1
				return false, "SaveFailed:Throttled"
			end
			persistence.records[companyId] = deepCopy(state)
			return true, nil
		end
		function persistence.release()
			table.insert(persistence.log, "release")
			return true, nil
		end
		return persistence
	end

	local function retrySetup()
		local env: any = { now = 100, waits = {}, onWait = nil }
		env.persistence = retryPersistence()
		env.service = Service.new(
			env.persistence,
			function()
				return env.now
			end,
			nil,
			function(seconds: number)
				table.insert(env.waits, seconds)
				if env.onWait then
					env.onWait(seconds)
				end
			end
		)
		env.state = env.service:loadCompany(RETRY_ID, 42)
		expect.truthy(env.state)
		return env
	end

	local function countOf(list, value): number
		local found = 0
		for _, item in ipairs(list) do
			if item == value then
				found += 1
			end
		end
		return found
	end

	local function keyCount(map): number
		local found = 0
		for _ in pairs(map) do
			found += 1
		end
		return found
	end

	t.test("a final save that fails twice is retried and releases once after success", function()
		local env = retrySetup()
		expect.truthy(env.service:handle(RETRY_ID, 42, order("retry_a_1")).ok)
		local cash, revision, pending = env.state.cash, env.state.revision, keyCount(env.state.pendingOrders)
		expect.equal(pending, 1)
		env.persistence.failures = 2
		local retries = {}
		local ok, reason = env.service:unloadCompany(RETRY_ID, {
			onRetry = function(attempt: number)
				table.insert(retries, attempt)
			end,
		})
		expect.truthy(ok)
		expect.equal(reason, nil)
		expect.equal(table.concat(env.persistence.log, ","), "save,save,save,release")
		expect.equal(table.concat(env.waits, ","), "2,4")
		expect.equal(table.concat(retries, ","), "1,2")
		local stored = env.persistence.records[RETRY_ID]
		expect.equal(stored.cash, cash)
		expect.equal(stored.revision, revision)
		expect.equal(keyCount(stored.pendingOrders), pending)
	end)

	t.test("a final save that always fails keeps the lock and gives up", function()
		local env = retrySetup()
		env.persistence.failures = math.huge
		local ok, reason = env.service:unloadCompany(RETRY_ID)
		expect.falsy(ok)
		expect.equal(reason, "SaveFailed")
		expect.equal(countOf(env.persistence.log, "save"), 8)
		expect.equal(countOf(env.persistence.log, "release"), 0)
		expect.equal(table.concat(env.waits, ","), "2,4,8,16,16,16,16")
		expect.falsy(env.service:hasSession(RETRY_ID))
	end)

	t.test("a lost lock ends the final save at once", function()
		local env = retrySetup()
		env.persistence.save = function()
			table.insert(env.persistence.log, "save")
			return false, "SessionLocked"
		end
		local ok, reason = env.service:unloadCompany(RETRY_ID)
		expect.falsy(ok)
		expect.equal(reason, "SessionLocked")
		expect.equal(countOf(env.persistence.log, "save"), 1)
		expect.equal(#env.waits, 0)
		expect.equal(countOf(env.persistence.log, "release"), 1)
	end)

	t.test("a shutdown caps the final save retries", function()
		local env = retrySetup()
		env.onWait = function(seconds: number)
			env.now += seconds
		end
		expect.equal(env.now, 100)
		env.service:beginShutdown()
		env.persistence.failures = math.huge
		local ok, reason = env.service:unloadCompany(RETRY_ID)
		expect.falsy(ok)
		expect.equal(reason, "SaveFailed")
		expect.equal(table.concat(env.waits, ","), "2,4,8,4")
		expect.equal(countOf(env.persistence.log, "save"), 5)
		expect.equal(countOf(env.persistence.log, "release"), 0)
	end)

	t.test("a retrying unload refuses loads and counts as unloading", function()
		local env = retrySetup()
		env.onWait = function()
			coroutine.yield()
		end
		expect.truthy(env.service:handle(RETRY_ID, 42, order("retry_c_1")).ok)
		local cash = env.state.cash
		env.persistence.failures = 1
		local unload = coroutine.create(function()
			return env.service:unloadCompany(RETRY_ID)
		end)
		expect.truthy(coroutine.resume(unload))
		expect.equal(coroutine.status(unload), "suspended")
		local state, reason = env.service:loadCompany(RETRY_ID, 42)
		expect.equal(state, nil)
		expect.equal(reason, "SessionBusy")
		expect.equal(env.service:unloadingCount(), 1)
		expect.falsy(env.service:isAvailable(RETRY_ID))
		expect.equal(env.service:handle(RETRY_ID, 42, order("retry_c_2")).errorCode, "CompanyUnavailable")
		local result = nil
		while coroutine.status(unload) ~= "dead" do
			result = table.pack(coroutine.resume(unload))
		end
		expect.truthy(result)
		expect.truthy(result[1])
		expect.truthy(result[2])
		expect.equal(env.service:unloadingCount(), 0)
		local reloaded = env.service:loadCompany(RETRY_ID, 42)
		expect.truthy(reloaded)
		expect.equal(reloaded.cash, cash)
	end)

	t.test("abortOnFailure keeps a healthy session live", function()
		local env = retrySetup()
		expect.truthy(env.service:handle(RETRY_ID, 42, order("retry_abort_1")).ok)
		env.persistence.failures = 1
		local ok, reason = env.service:unloadCompany(RETRY_ID, { abortOnFailure = true })
		expect.falsy(ok)
		expect.equal(reason, "UnloadAborted")
		expect.truthy(env.service:isAvailable(RETRY_ID))
		expect.truthy(env.service:isDirty(RETRY_ID))
		expect.equal(env.service:unloadingCount(), 0)
		expect.equal(countOf(env.persistence.log, "release"), 0)
		expect.equal(#env.waits, 0)
		expect.truthy(env.service:flushDirty())
		expect.truthy(env.service:unloadCompany(RETRY_ID))
		expect.equal(countOf(env.persistence.log, "release"), 1)
	end)

	t.test("abortOnFailure waits for a failed session and during shutdown", function()
		-- (i) A session that already failed closed is not called off.
		local env = retrySetup()
		env.persistence.failures = 1
		env.now += GameConfig.SaveFailClosedSeconds
		expect.falsy(env.service:flushDirty())
		expect.truthy(env.service:isFailed(RETRY_ID))
		env.persistence.failures = 1
		expect.truthy(env.service:unloadCompany(RETRY_ID, { abortOnFailure = true }))
		expect.equal(table.concat(env.waits, ","), "2")
		expect.equal(countOf(env.persistence.log, "release"), 1)

		-- (ii) Once shutdown began, a switch no longer calls the unload off.
		local closing = retrySetup()
		closing.service:beginShutdown()
		closing.persistence.failures = 1
		expect.truthy(closing.service:unloadCompany(RETRY_ID, { abortOnFailure = true }))
		expect.equal(countOf(closing.persistence.log, "release"), 1)
	end)

	t.test("a second unload caller gets the result after the lock release", function()
		local env = retrySetup()
		env.onWait = function()
			coroutine.yield()
		end
		env.persistence.release = function()
			table.insert(env.persistence.log, "release")
			coroutine.yield()
			return true
		end
		env.persistence.failures = 1
		local first = coroutine.create(function()
			return env.service:unloadCompany(RETRY_ID)
		end)
		local second = coroutine.create(function()
			return env.service:unloadCompany(RETRY_ID)
		end)
		expect.truthy(coroutine.resume(first))
		expect.equal(coroutine.status(first), "suspended")
		expect.equal(table.concat(env.waits, ","), "2")
		expect.truthy(coroutine.resume(second))
		expect.equal(coroutine.status(second), "suspended")
		expect.equal(#env.waits, 2)
		expect.equal(env.waits[1], 2)
		expect.equal(env.waits[2], 0.1)
		-- The first caller is suspended inside the lock release.
		expect.truthy(coroutine.resume(first))
		expect.equal(coroutine.status(first), "suspended")
		expect.falsy(env.service:hasSession(RETRY_ID))
		expect.equal(table.concat(env.persistence.log, ","), "save,save,release")
		-- The second caller does not wake before the first one stored its results.
		expect.truthy(coroutine.resume(second))
		expect.equal(coroutine.status(second), "suspended")
		local firstResult = table.pack(coroutine.resume(first))
		expect.equal(coroutine.status(first), "dead")
		expect.truthy(firstResult[1])
		expect.equal(firstResult[2], true)
		expect.equal(firstResult[3], nil)
		local secondResult = table.pack(coroutine.resume(second))
		expect.equal(coroutine.status(second), "dead")
		expect.truthy(secondResult[1])
		expect.equal(secondResult[2], true)
		expect.equal(secondResult[3], nil)
		expect.equal(countOf(env.persistence.log, "release"), 1)
	end)

	-- CM2-G15: a like changes the liked save once per UTC day and never through handle().
	t.test("likeLot changes the liked save once per day", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		local state = service:loadCompany("personal:42", 42)
		local revision = state.revision
		expect.falsy(service:isDirty("personal:42"))
		local liked = service:likeLot("personal:42", 77)
		expect.truthy(liked.ok)
		expect.equal(liked.data.likes, 1)
		expect.equal(liked.revision, revision + 1)
		expect.equal(state.revision, revision + 1)
		expect.truthy(service:isDirty("personal:42"))
		local again = service:likeLot("personal:42", 77)
		expect.falsy(again.ok)
		expect.equal(again.errorCode, "AlreadyLikedToday")
		expect.equal(again.revision, revision + 1)
		expect.equal(state.likes.total, 1)
		local viaHandle = service:handle(
			"personal:42",
			42,
			{ version = 1, requestId = "like_000001", action = "Lot.Like", payload = { plotId = "Plot_01" } }
		)
		expect.equal(viaHandle.errorCode, "Forbidden")
		expect.equal(state.likes.total, 1)
		for _ = 1, GameConfig.Reviews.LikeLimit.limit do
			expect.truthy(service:allowLike(88))
		end
		expect.falsy(service:allowLike(88))
	end)

	-- CM2-VIPDISMISS: Vip.Dismiss has its own per-player limit on the service clock.
	t.test("Vip.Dismiss has its own rate limit", function()
		local clock = 100
		local service = Service.new(fakePersistence(), function()
			return clock
		end)
		local limit = GameConfig.VipGuest.DismissLimit
		for _ = 1, limit.limit do
			expect.truthy(service:allowVipDismiss(88))
		end
		expect.falsy(service:allowVipDismiss(88))
		clock += limit.window + 1
		expect.truthy(service:allowVipDismiss(88))
	end)

	t.test("loading notifies one review", function()
		local clock = 100
		local service = Service.new(fakePersistence(), function()
			return clock
		end, function()
			return 0
		end)
		local notified = {}
		service:setReviewsHandler(function(companyId, reviews)
			table.insert(notified, { companyId = companyId, reviews = reviews })
		end)
		local state = service:loadCompany("personal:42", 42)
		state.layout.placements.fir = { speciesId = "FrasierFir", sizeId = "Small" }
		service:simulateCustomerVisits()
		local function request(id: string, action: string, payload)
			return { version = 1, requestId = id, action = action, payload = payload }
		end
		expect.truthy(service:handle("personal:42", 42, request("carry_0001", "Order.Carry", { orderNumber = 1 })).ok)
		expect.equal(#notified, 0)
		-- CM2-NET1: loading needs a netted tree; the netting allowance keeps the stars.
		state.customerOrders["1"].netStage = "netted"
		state.customerOrders["1"].netMethod = "manual"
		clock = 115
		local load =
			service:handle("personal:42", 42, request("load_00001", "Order.Load", { orderNumber = 1, carNumber = 1 }))
		expect.truthy(load.ok)
		expect.equal(#notified, 1)
		expect.equal(notified[1].companyId, "personal:42")
		expect.equal(#notified[1].reviews, 1)
		expect.equal(notified[1].reviews[1].stars, 5)
		expect.equal(notified[1].reviews[1].textKey, "reviewGreat")
	end)

	-- CM2-25/26 part b: hiring debits the one-time cost exactly once.
	t.test("a replayed hire request debits once", function()
		local service, state = sharedService(copyingPersistence(), 5000)
		local first = act(service, 42, "hire_replay_1", "Employee.Hire", { employeeId = "Cashier" })
		expect.truthy(first.ok)
		local replay = act(service, 42, "hire_replay_1", "Employee.Hire", { employeeId = "Cashier" })
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(replay.previousResult, "Success")
		expect.equal(state.cash, 5000 - 1200)
		expect.equal(state.staff.Cashier, 1)
	end)

	t.test("two hire requests debit once", function()
		local service, state = sharedService(copyingPersistence(), 5000)
		local spent = state.spent
		expect.truthy(act(service, 42, "hire_twice_1", "Employee.Hire", { employeeId = "Cashier" }).ok)
		local second = act(service, 43, "hire_twice_2", "Employee.Hire", { employeeId = "Cashier" })
		expect.falsy(second.ok)
		expect.equal(second.errorCode, "AlreadyHired")
		expect.equal(state.cash, 5000 - 1200)
		expect.equal(state.spent, spent + 1200)
		expect.equal(state.staff.Cashier, 1)
	end)

	-- CM2-G9a: a lot expansion is charged once, whether replayed or requested twice.
	t.test("a replayed purchase charges once", function()
		local service, state = sharedService(copyingPersistence(), 1200)
		local revision = state.revision
		local first = act(service, 42, "lot_replay_1", "Progression.BuyLotExpansion", { level = 1 })
		expect.truthy(first.ok)
		expect.equal(first.data, 1)
		local replay = act(service, 42, "lot_replay_1", "Progression.BuyLotExpansion", { level = 1 })
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(replay.previousResult, "Success")
		expect.equal(state.cash, 0)
		expect.equal(state.progression.lotExpansion, 1)
		expect.equal(state.revision, revision + 1)
	end)

	t.test("two requests for one level charge once", function()
		local service, state = sharedService(copyingPersistence(), 5000)
		expect.truthy(act(service, 42, "lot_twice_1", "Progression.BuyLotExpansion", { level = 1 }).ok)
		local second = act(service, 43, "lot_twice_2", "Progression.BuyLotExpansion", { level = 1 })
		expect.falsy(second.ok)
		expect.equal(second.errorCode, "AlreadyOwned")
		expect.equal(state.cash, 3800)
		expect.equal(state.progression.lotExpansion, 1)
	end)

	t.test("purchases notify the progression handler", function()
		local service = sharedService(copyingPersistence(), 1200)
		local calls = {}
		service:setProgressionChangedHandler(function(companyId, progression)
			table.insert(calls, { companyId = companyId, progression = progression })
		end)
		local refused = act(service, 42, "hq_refused_1", "Progression.BuyHQ", { level = 2 })
		expect.falsy(refused.ok)
		expect.equal(refused.errorCode, "PrerequisitesNotMet")
		expect.equal(#calls, 0)
		expect.truthy(act(service, 42, "lot_notify_1", "Progression.BuyLotExpansion", { level = 1 }).ok)
		expect.equal(#calls, 1)
		expect.equal(calls[1].companyId, SHARED)
		expect.equal(calls[1].progression.lotExpansion, 1)
		expect.equal(calls[1].progression.parkingTier, 1)
		expect.equal(calls[1].progression.hqLevel, 1)
		local keys = 0
		for _ in pairs(calls[1].progression) do
			keys += 1
		end
		expect.equal(keys, 3)
	end)

	t.test("members may move the break area, others may not", function()
		local persistence = copyingPersistence()
		local service, state = sharedService(persistence)
		local notified = {}
		service:setBreakAreaChangedHandler(function(companyId, area)
			table.insert(notified, { companyId = companyId, area = area })
		end)
		local start = table.clone(state.breakArea)
		local payload = { x = -32, z = -4, rotation = 90 }
		local stranger = act(service, 44, "break_stranger_1", "Staff.MoveBreakArea", payload)
		expect.falsy(stranger.ok)
		expect.equal(stranger.errorCode, "Forbidden")
		expect.equal(state.breakArea.x, start.x)
		expect.equal(state.breakArea.z, start.z)
		expect.equal(#notified, 0)
		local moved = act(service, 43, "break_member_1", "Staff.MoveBreakArea", payload)
		expect.truthy(moved.ok)
		expect.equal(moved.data.x, -32)
		expect.equal(moved.data.rotation, 90)
		expect.equal(moved.breakAreaChanged, nil)
		expect.equal(#notified, 1)
		expect.equal(notified[1].companyId, SHARED)
		expect.equal(notified[1].area.z, -4)
		expect.truthy(notified[1].area ~= state.breakArea)
		local refused = act(service, 43, "break_member_2", "Staff.MoveBreakArea", { x = 0, z = 0, rotation = 0 })
		expect.equal(refused.errorCode, "KeepClear")
		expect.equal(#notified, 1)
		expect.truthy(service:flushDirty())
		local stored = persistence.records[SHARED].breakArea
		expect.equal(stored.x, -32)
		expect.equal(stored.z, -4)
		expect.equal(stored.rotation, 90)
	end)

	-- CM2-46a: Golden Till (x2) and Cash Rush (x2) pay a bonus on customer sale cash.
	t.test("pays the sale bonus for passes and boosts", function()
		local function saleDelta(cashX2: boolean, boost: number): (number, number, number)
			local service = Service.new(fakePersistence(), function()
				return 100
			end, function()
				return 0
			end)
			local state = service:loadCompany("personal:42", 42)
			state.layout.placements.douglas = { speciesId = "DouglasFir", sizeId = "Medium" }
			state.purchases.boosts.CashX2 = boost
			service:setPerks("personal:42", { cashX2 = cashX2 })
			local cash, revenue = state.cash, state.revenue
			local ok = service:visitForTest("personal:42", 8)
			expect.truthy(ok)
			return state.cash - cash, state.revenue - revenue, state.mediumPrices.DouglasFir
		end
		local plain, plainRevenue, price = saleDelta(false, 0)
		expect.equal(plain, price)
		expect.equal(plainRevenue, price)
		local pass, passRevenue = saleDelta(true, 0)
		expect.equal(pass, price * 2)
		expect.equal(passRevenue, price * 2)
		local boosted = saleDelta(false, 60)
		expect.equal(boosted, price * 2)
		local both, bothRevenue = saleDelta(true, 60)
		expect.equal(both, price * 4)
		expect.equal(bothRevenue, price * 4)
	end)

	-- CM2-46a: Express Sleigh delivers supplier orders at once.
	t.test("delivers at once with Express Sleigh", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		local state = service:loadCompany("personal:42", 42)
		state.cash = 1000
		service:setPerks("personal:42", { instantDelivery = true })
		expect.truthy(service:handle("personal:42", 42, order("order_3333")).ok)
		expect.equal(state.pendingOrders["order:order_3333"].dueAt, 100)
		service:setPerks("personal:42", {})
		expect.truthy(service:handle("personal:42", 42, order("order_4444")).ok)
		expect.equal(state.pendingOrders["order:order_4444"].dueAt, 100 + GameConfig.DeliverySeconds)
		expect.equal(GameConfig.DeliverySeconds, 30)
	end)

	-- CM2-46a: Cash Rush counts down only while its save is loaded, without a dirty flag.
	t.test("ticks the cash boost only while loaded", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		local state = service:loadCompany("personal:42", 42)
		state.purchases.boosts.CashX2 = 100
		local ok, ticked = service:tickBoostsAll(5)
		expect.truthy(ok)
		expect.equal(ticked, 1)
		expect.equal(state.purchases.boosts.CashX2, 95)
		expect.equal(service:boostSeconds("personal:42"), 95)
		expect.falsy(service:isDirty("personal:42"))
		expect.truthy(service:unloadCompany("personal:42"))
		local _, none = service:tickBoostsAll(5)
		expect.equal(none, 0)
		expect.equal(state.purchases.boosts.CashX2, 95)
		expect.equal(service:boostSeconds("personal:42"), nil)
	end)

	-- CM2-G11: Quest.Claim pays once through the request ledger and the board's own claim flag.
	t.test("claims a quest through handle exactly once", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		expect.truthy(service:loadCompany("personal:42", 42))
		local before = service:snapshotForTest("personal:42").cash
		expect.truthy(service:setQuestProgressForTest("personal:42", 1, 10))
		local function claim(requestId: string)
			return service:handle("personal:42", 42, {
				version = 1,
				requestId = requestId,
				action = "Quest.Claim",
				payload = { slot = 1, period = 0 },
			})
		end
		local response = claim("quest_0001")
		expect.truthy(response.ok)
		expect.equal(response.data.slot, 1)
		expect.equal(response.data.cash, 150)
		expect.equal(response.data.reputation, 0)
		expect.equal(service:snapshotForTest("personal:42").cash, before + 150)
		local replay = claim("quest_0001")
		expect.equal(replay.errorCode, "DuplicateRequest")
		local second = claim("quest_0002")
		expect.equal(second.errorCode, "AlreadyClaimed")
		local snapshot = service:snapshotForTest("personal:42")
		expect.equal(snapshot.cash, before + 150)
		expect.equal(snapshot.quests.claimed[1], true)
	end)

	-- CM2-ONB4: Goal.Claim pays the ladder goal once (request ledger, then the step check).
	t.test("Goal.Claim pays once", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		local state = service:loadCompany("personal:42", 42)
		expect.truthy(state)
		state.sales = 3
		state.customerVisits = 3
		local before, revision = state.cash, state.revision
		local function claim(userId: number, requestId: string)
			return service:handle("personal:42", userId, {
				version = 1,
				requestId = requestId,
				action = "Goal.Claim",
				payload = { step = 1 },
			})
		end
		local response = claim(42, "goal_00001")
		expect.truthy(response.ok)
		expect.equal(response.data.step, 1)
		expect.equal(response.data.cash, 150)
		expect.equal(response.data.nextStep, 2)
		expect.equal(state.cash, before + 150)
		expect.equal(state.revision, revision + 1)
		expect.equal(state.onboarding.goalStep, 1)
		local last = state.history[#state.history]
		expect.equal(last.kind, "GoalReward")
		expect.equal(last.amount, 150)
		-- CM2-41CASH: the snapshot carries a copied tail of the cash history.
		local tail = service:snapshotForTest("personal:42").historyTail
		expect.equal(tail[#tail].kind, "GoalReward")
		expect.equal(tail[#tail].amount, 150)
		expect.truthy(#tail <= 12)
		tail[#tail].amount = 0
		expect.equal(state.history[#state.history].amount, 150)
		local replay = claim(42, "goal_00001")
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(state.cash, before + 150)
		local stale = claim(42, "goal_00002")
		expect.equal(stale.errorCode, "GoalStale")
		expect.equal(state.cash, before + 150)
		local stranger = claim(44, "goal_00003")
		expect.equal(stranger.errorCode, "Forbidden")
		expect.equal(state.cash, before + 150)
	end)

	t.test("fills the board from orders and puts it in the summary", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		expect.truthy(service:loadCompany("personal:42", 42))
		local placed = service:handle("personal:42", 42, {
			version = 1,
			requestId = "quest_order_1",
			action = "Supplier.PlaceOrder",
			payload = { speciesId = "DouglasFir", sizeId = "Small", quantity = 3 },
		})
		expect.truthy(placed.ok)
		local summary = service:handle("personal:42", 42, {
			version = 1,
			requestId = "quest_summary",
			action = "Company.GetSummary",
			payload = {},
		})
		expect.truthy(summary.ok)
		expect.equal(summary.data.quests.period, 0)
		expect.equal(summary.data.quests.quests[1].kind, "OrderTrees")
		expect.equal(summary.data.quests.quests[1].progress, 3)
	end)

	-- CM2-STORM: the snowstorm multiplier comes from the service's storm source, read inside the section.
	local function stormSaleDelta(source: (() -> number)?): (number, number, number)
		local service = Service.new(fakePersistence(), function()
			return 100
		end, function()
			return 0
		end)
		local state = service:loadCompany("personal:42", 42)
		state.layout.placements.douglas = { speciesId = "DouglasFir", sizeId = "Medium" }
		if source ~= nil then
			service:setStormSource(source)
		end
		local cash, revenue = state.cash, state.revenue
		expect.truthy(service:visitForTest("personal:42", 8))
		return state.cash - cash, state.revenue - revenue, state.mediumPrices.DouglasFir
	end

	t.test("sale at start/end through the service", function()
		local Storm = require(game:GetService("ReplicatedStorage").Shared.Storm)
		local atStart, startRevenue, price = stormSaleDelta(function()
			return Storm.multiplierAt(600)
		end)
		expect.equal(atStart, price * 2)
		expect.equal(startRevenue, price * 2)
		local atEnd = stormSaleDelta(function()
			return Storm.multiplierAt(675)
		end)
		expect.equal(atEnd, price)
	end)

	t.test("no source pays once", function()
		local delta, revenue, price = stormSaleDelta(nil)
		expect.equal(delta, price)
		expect.equal(revenue, price)
	end)

	-- CM2-EVENTVIP: the VIP Night multiplier comes from the service's event source; invalid or erroring is 1.
	local function eventSaleDelta(source: (() -> number)?): (number, number)
		local service = Service.new(fakePersistence(), function()
			return 100
		end, function()
			return 0
		end)
		local state = service:loadCompany("personal:42", 42)
		state.layout.placements.douglas = { speciesId = "DouglasFir", sizeId = "Medium" }
		service:setEventVipSource(source)
		local cash = state.cash
		expect.truthy(service:visitForTest("personal:42", 8))
		return state.cash - cash, state.mediumPrices.DouglasFir
	end

	t.test("event source through the service", function()
		local delta, price = eventSaleDelta(function()
			return 3
		end)
		expect.equal(delta, 3 * price)
		local sources: { [number]: (() -> number)? } = {
			[1] = nil,
			[2] = function()
				return 1.5
			end,
			[3] = function(): number
				error("event clock broke")
			end,
		}
		for index = 1, 3 do
			local once, basePrice = eventSaleDelta(sources[index])
			expect.equal(once, basePrice)
		end
	end)

	-- CM2-NET1: the manual netting machine (Order.Net, the runtime machine lock).
	local Orders = require(
		game:GetService("ServerScriptService")
			:WaitForChild("Server")
			:WaitForChild("Services")
			:WaitForChild("CustomerOrderService")
	)
	local NET_COMPANY = "personal:42"

	local function nettingService()
		local h = { clock = 100, hold = 0 }
		local service: any = Service.new(fakePersistence(), function()
			return h.clock
		end, function()
			return 0
		end)
		service._holdClock = function()
			return h.hold
		end
		local state = service:loadCompany(NET_COMPANY, 42)
		state.saveSize = "Quad"
		state.members["43"] = "Member"
		for index = 1, 2 do
			local created = Orders.createFromSale(state, {
				placementId = "net_sale_" .. index,
				speciesId = "DouglasFir",
				sizeId = "Medium",
				salePrice = 140,
			}, h.clock)
			expect.truthy(created)
		end
		h.service, h.state = service, state
		return h
	end

	local function netAct(h, userId: number, requestId: string, action: string, orderNumber: number)
		return h.service:handle(NET_COMPANY, userId, {
			version = 1,
			requestId = requestId,
			action = action,
			payload = { orderNumber = orderNumber },
		})
	end

	local function netLock(h)
		return h.service._sessions[NET_COMPANY].netLock
	end

	t.test("Order.Net needs a completed hold", function()
		local h = nettingService()
		expect.truthy(netAct(h, 42, "net_carry_1", "Order.Carry", 1).ok)
		local bare = netAct(h, 42, "net_try_1", "Order.Net", 1)
		expect.equal(bare.errorCode, "HoldRequired")
		expect.truthy(h.service:netHoldBegin(NET_COMPANY, 42))
		h.hold = 1
		local short = netAct(h, 42, "net_try_2", "Order.Net", 1)
		expect.equal(short.errorCode, "HoldRequired")
		h.hold = GameConfig.Netting.ManualPushSeconds
		local revision = h.state.revision
		local full = netAct(h, 42, "net_try_3", "Order.Net", 1)
		expect.truthy(full.ok)
		expect.equal(full.revision, revision + 1)
		expect.equal(h.state.customerOrders["1"].netStage, "netted")
		expect.equal(h.state.onboarding.netHintDone, true)
		expect.equal(netLock(h), nil)
	end)

	t.test("a second holder gets MachineBusy", function()
		local h = nettingService()
		expect.truthy(netAct(h, 42, "busy_carry_a", "Order.Carry", 1).ok)
		expect.truthy(netAct(h, 43, "busy_carry_b", "Order.Carry", 2).ok)
		expect.truthy(h.service:netHoldBegin(NET_COMPANY, 42))
		local began, code = h.service:netHoldBegin(NET_COMPANY, 43)
		expect.falsy(began)
		expect.equal(code, "MachineBusy")
		h.hold = GameConfig.Netting.ManualPushSeconds
		local busy = netAct(h, 43, "busy_net_b", "Order.Net", 2)
		expect.equal(busy.errorCode, "MachineBusy")
		expect.equal(h.state.customerOrders["2"].netStage, nil)
	end)

	t.test("Order.Net replay is idempotent", function()
		local h = nettingService()
		expect.truthy(netAct(h, 42, "replay_carry", "Order.Carry", 1).ok)
		local expires = h.state.customerOrders["1"].expiresAt
		expect.truthy(h.service:netHoldBegin(NET_COMPANY, 42))
		h.hold = GameConfig.Netting.ManualPushSeconds
		expect.truthy(netAct(h, 42, "replay_net_1", "Order.Net", 1).ok)
		local replay = netAct(h, 42, "replay_net_1", "Order.Net", 1)
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(replay.previousResult, "Success")
		local again = netAct(h, 42, "replay_net_2", "Order.Net", 1)
		expect.truthy(again.ok)
		expect.equal(h.state.customerOrders["1"].expiresAt, expires + GameConfig.Netting.ReviewAllowanceSeconds)
	end)

	t.test("the machine lock clears and goes stale", function()
		local h = nettingService()
		local netting = GameConfig.Netting
		expect.truthy(netAct(h, 42, "lock_carry_1", "Order.Carry", 1).ok)
		-- An early hold end frees the machine.
		expect.truthy(h.service:netHoldBegin(NET_COMPANY, 42))
		h.hold = 1
		h.service:netHoldEnd(NET_COMPANY, 42)
		expect.equal(netLock(h), nil)
		-- A completed hold stays for Triggered; Order.Release clears it.
		expect.truthy(h.service:netHoldBegin(NET_COMPANY, 42))
		h.hold = 1 + netting.ManualPushSeconds
		h.service:netHoldEnd(NET_COMPANY, 42)
		expect.truthy(netLock(h) ~= nil)
		expect.truthy(netAct(h, 42, "lock_release_1", "Order.Release", 1).ok)
		expect.equal(netLock(h), nil)
		-- releaseCarried (respawn, leaving) clears it.
		expect.truthy(netAct(h, 42, "lock_carry_2", "Order.Carry", 1).ok)
		expect.truthy(h.service:netHoldBegin(NET_COMPANY, 42))
		expect.equal(h.service:releaseCarried(NET_COMPANY, 42), 1)
		expect.equal(netLock(h), nil)
		-- A stale lock is taken over.
		expect.truthy(netAct(h, 42, "lock_carry_3", "Order.Carry", 1).ok)
		expect.truthy(netAct(h, 43, "lock_carry_4", "Order.Carry", 2).ok)
		expect.truthy(h.service:netHoldBegin(NET_COMPANY, 42))
		h.hold += netting.ManualPushSeconds + netting.LockGraceSeconds + 0.1
		expect.truthy(h.service:netHoldBegin(NET_COMPANY, 43))
		expect.equal(netLock(h).userId, 43)
	end)

	t.test("staff nets then loads", function()
		local h = nettingService()
		expect.truthy(h.service:staffClaimOrder(NET_COMPANY, 1))
		local early = h.service:staffLoadOrder(NET_COMPANY, 1)
		expect.falsy(early)
		expect.truthy(h.service:staffNetBegin(NET_COMPANY, 1))
		h.hold = GameConfig.Netting.ManualPushSeconds
		local revision = h.state.revision
		expect.truthy(h.service:staffNetFinish(NET_COMPANY, 1))
		expect.equal(h.state.revision, revision + 1)
		expect.equal(h.state.customerOrders["1"].netMethod, "manual")
		local loaded, review = h.service:staffLoadOrder(NET_COMPANY, 1)
		expect.truthy(loaded)
		expect.equal(review.orderNumber, 1)
		expect.equal(h.state.customerOrders["1"], nil)
	end)

	-- CM2-ONB7: the lot sign view carries the HQ level.
	t.test("lot sign view carries the HQ level", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		expect.truthy(service:loadCompany("personal:7", 7))
		local view = service:getLotSignView("personal:7")
		expect.truthy(view)
		expect.equal(view.hqLevel, 1)
		service._sessions["personal:7"].state.progression.hqLevel = 3
		expect.equal(service:getLotSignView("personal:7").hqLevel, 3)
		expect.equal(service:getLotSignView("personal:unknown"), nil)
	end)

	-- CM2-NET3: the Netter is hired through Employee.Hire like the other staff.
	t.test("Employee.Hire Netter debits once", function()
		local service, state = sharedService(copyingPersistence(), 5000)
		state.staff.Netter = nil
		state.staffEnergy.Netter = nil
		local spent, history = state.spent, #state.history
		local first = act(service, 42, "hire_netter_1", "Employee.Hire", { employeeId = "Netter" })
		expect.truthy(first.ok)
		expect.equal(state.cash, 5000 - 1500)
		expect.equal(state.spent, spent + 1500)
		expect.equal(state.staff.Netter, 1)
		expect.equal(state.staffEnergy.Netter, 100)
		expect.equal(#state.history, history + 1)
		expect.equal(state.history[#state.history].kind, "EmployeeHired")
		local replay = act(service, 42, "hire_netter_1", "Employee.Hire", { employeeId = "Netter" })
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(replay.previousResult, "Success")
		expect.equal(state.cash, 5000 - 1500)
		local again = act(service, 42, "hire_netter_2", "Employee.Hire", { employeeId = "Netter" })
		expect.falsy(again.ok)
		expect.equal(again.errorCode, "AlreadyHired")
		expect.equal(state.cash, 5000 - 1500)

		local full, fullState = sharedService(copyingPersistence(), 10000)
		expect.equal(fullState.progression.hqLevel, 1)
		expect.truthy(act(full, 42, "hire_full_1", "Employee.Hire", { employeeId = "Cashier" }).ok)
		expect.truthy(act(full, 42, "hire_full_2", "Employee.Hire", { employeeId = "LotWorker" }).ok)
		expect.truthy(act(full, 42, "hire_full_4", "Employee.Hire", { employeeId = "LotWorker2" }).ok) -- CM2-STAFF2
		local capped = act(full, 42, "hire_full_3", "Employee.Hire", { employeeId = "Netter" })
		expect.falsy(capped.ok)
		expect.equal(capped.errorCode, "EmployeeCapacity")
		expect.equal(fullState.cash, 10000 - 5400)
		expect.equal(fullState.staff.Netter or 0, 0)
	end)

	-- CM2-STAFF2: the second Lot Worker is hired through Employee.Hire like the other staff.
	t.test("Employee.Hire LotWorker2 debits once", function()
		local service, state = sharedService(copyingPersistence(), 5000)
		local spent, history = state.spent, #state.history
		local first = act(service, 42, "hire_lw2_1", "Employee.Hire", { employeeId = "LotWorker2" })
		expect.truthy(first.ok)
		expect.equal(state.cash, 2600)
		expect.equal(state.spent, spent + 2400)
		expect.equal(state.staff.LotWorker2, 1)
		expect.equal(#state.history, history + 1)
		expect.equal(state.history[#state.history].kind, "EmployeeHired")
		local replay = act(service, 42, "hire_lw2_1", "Employee.Hire", { employeeId = "LotWorker2" })
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(replay.previousResult, "Success")
		expect.equal(state.cash, 2600)
		local again = act(service, 42, "hire_lw2_2", "Employee.Hire", { employeeId = "LotWorker2" })
		expect.falsy(again.ok)
		expect.equal(again.errorCode, "AlreadyHired")
		expect.equal(state.cash, 2600)
	end)

	t.test("summary lists the Netter", function()
		local service, state = sharedService(copyingPersistence(), 5000)
		state.staff.Netter = nil
		state.staffEnergy.Netter = nil
		local response = act(service, 42, "net3_summary_1", "Company.GetSummary", {})
		expect.truthy(response.ok)
		local roles = response.data.staff.roles
		expect.equal(#roles, 7) -- CM2-STAFF2, CM2-G9d-b
		for index, role in ipairs(GameConfig.Staff.Roles) do
			expect.equal(roles[index].id, role)
		end
		local netter = roles[4]
		expect.equal(netter.id, "Netter")
		expect.equal(netter.hireCost, 1500)
		expect.equal(netter.locked, false)
		expect.equal(netter.hired, false)
		expect.equal(netter.energy, 100)
		local second = roles[5] -- CM2-STAFF2
		expect.equal(second.id, "LotWorker2")
		expect.equal(second.hireCost, 2400)
		expect.equal(second.hired, false)
	end)

	-- CM2-NET4: the electric netting machine (Progression.BuyElectricNetter, Order.Drop, the orders pass).
	local ElectricNetting = require(game:GetService("ReplicatedStorage").Shared.ElectricNetting)

	t.test("BuyElectricNetter debits once", function()
		local service, state = sharedService(copyingPersistence(), 20000)
		local calls = 0
		service:setProgressionChangedHandler(function()
			calls += 1
		end)
		local buy = "Progression.BuyElectricNetter"
		local low = act(service, 42, "electric_low_1", buy, { level = 1 })
		expect.falsy(low.ok)
		expect.equal(low.errorCode, "HqLevelTooLow")
		expect.equal(state.cash, 20000)
		state.progression.hqLevel = 2
		state.cash = 9999
		local poor = act(service, 42, "electric_poor_1", buy, { level = 1 })
		expect.falsy(poor.ok)
		expect.equal(poor.errorCode, "InsufficientFunds")
		expect.equal(state.cash, 9999)
		expect.equal(calls, 0)
		state.cash = 20000
		local spent = state.spent
		local bought = act(service, 43, "electric_buy_1", buy, { level = 1 })
		expect.truthy(bought.ok)
		expect.equal(state.cash, 10000)
		expect.equal(state.spent, spent + 10000)
		expect.equal(state.progression.electricNetter, 1)
		expect.equal(state.history[#state.history].kind, "ElectricNetter")
		expect.equal(calls, 1)
		local replay = act(service, 43, "electric_buy_1", buy, { level = 1 })
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		local again = act(service, 42, "electric_buy_2", buy, { level = 1 })
		expect.falsy(again.ok)
		expect.equal(again.errorCode, "AlreadyOwned")
		expect.equal(state.cash, 10000)
		expect.equal(calls, 1)
		expect.truthy(BusinessState.validate(state))
	end)

	t.test("purchase clears the widened box", function()
		local service, state = sharedService(copyingPersistence(), 20000)
		state.progression.hqLevel = 2
		state.bays[1] = { speciesId = "DouglasFir", counts = { Medium = 1 } }
		state.layout.placements.boxed = {
			speciesId = "DouglasFir",
			sizeId = "Medium",
			transform = { x = 36, y = 0, z = 8, rotation = 0 },
		}
		expect.truthy(act(service, 42, "electric_box_1", "Progression.BuyElectricNetter", { level = 1 }).ok)
		expect.equal(state.layout.placements.boxed, nil)
		expect.equal(state.bays[1].counts.Medium, 2)
		expect.equal(state.cash, 10000)
		expect.truthy(BusinessState.validate(state))
	end)

	-- Amendment 1: the purchase refreshes placements, receiving, the break area and decor.
	t.test("electric purchase refreshes placements", function()
		local service, state = sharedService(copyingPersistence(), 20000)
		state.progression.hqLevel = 2
		local calls = { placements = 0, receiving = 0, breakArea = 0, decor = 0, progression = 0 }
		service:setPlacementsChangedHandler(function()
			calls.placements += 1
		end)
		service:setReceivingChangedHandler(function()
			calls.receiving += 1
		end)
		service:setBreakAreaChangedHandler(function()
			calls.breakArea += 1
		end)
		service:setDecorChangedHandler(function()
			calls.decor += 1
		end)
		service:setProgressionChangedHandler(function()
			calls.progression += 1
		end)
		local captured = nil
		local dispatch = service._dispatch
		service._dispatch = function(self, ...)
			local response = dispatch(self, ...)
			captured = table.clone(response)
			return response
		end
		expect.truthy(act(service, 42, "electric_refresh_1", "Progression.BuyElectricNetter", { level = 1 }).ok)
		expect.truthy(captured ~= nil)
		expect.equal(captured.placementsChanged, true)
		expect.equal(captured.receivingChanged, true)
		expect.equal(captured.breakAreaChanged, true)
		expect.equal(captured.progressionChanged, true)
		expect.equal(captured.decorChanged, true)
		expect.equal(calls.placements, 1)
		expect.equal(calls.receiving, 1)
		expect.equal(calls.breakArea, 1)
		expect.equal(calls.decor, 1)
		expect.equal(calls.progression, 1)
	end)

	local function electricService()
		local h = nettingService()
		h.state.progression.electricNetter = 1
		h.notified = 0
		h.service:setCustomerOrdersChangedHandler(function()
			h.notified += 1
		end)
		return h
	end

	-- CM2-NETSELF: runs body with GameConfig.Netting.SelfNetElectric set to value, then restores it.
	local function withSelfNet(value: boolean, body: () -> ())
		local original = GameConfig.Netting.SelfNetElectric
		GameConfig.Netting.SelfNetElectric = value
		local ok, err = pcall(body)
		GameConfig.Netting.SelfNetElectric = original
		if not ok then
			error(err, 0)
		end
	end

	t.test("drop, and manual net refused", function()
		withSelfNet(false, function()
			local h = electricService()
			expect.truthy(netAct(h, 42, "drop_carry_1", "Order.Carry", 1).ok)
			local notified = h.notified
			local dropped = netAct(h, 42, "drop_tree_1", "Order.Drop", 1)
			expect.truthy(dropped.ok)
			expect.equal(dropped.data, 1)
			expect.truthy(h.notified > notified)
			expect.equal(ElectricNetting.stageOf(h.state.customerOrders["1"]), "machine")
			expect.truthy(netAct(h, 42, "drop_carry_2", "Order.Carry", 2).ok)
			local net = netAct(h, 42, "drop_net_2", "Order.Net", 2)
			expect.falsy(net.ok)
			expect.equal(net.errorCode, "UseRack")
			local began, code = h.service:netHoldBegin(NET_COMPANY, 42)
			expect.falsy(began)
			expect.equal(code, "UseRack")
			h.clock += GameConfig.Netting.ElectricCycleSeconds
			h.service:serviceCustomerOrdersAll()
			expect.equal(ElectricNetting.stageOf(h.state.customerOrders["1"]), "output")
			expect.truthy(netAct(h, 43, "drop_take_1", "Order.Carry", 1).ok)
			local cash = h.state.cash
			local load = {
				version = 1,
				requestId = "drop_load_1",
				action = "Order.Load",
				payload = { orderNumber = 1, carNumber = 1 },
			}
			local loaded = h.service:handle(NET_COMPANY, 43, load)
			expect.truthy(loaded.ok)
			expect.equal(loaded.data.netBonus, 35)
			expect.equal(h.state.cash, cash + 35)
			local replay = h.service:handle(NET_COMPANY, 43, load)
			expect.falsy(replay.ok)
			expect.equal(replay.errorCode, "DuplicateRequest")
			expect.equal(h.state.cash, cash + 35)
		end)
	end)

	t.test("electric: player hold nets with the bonus method", function()
		withSelfNet(true, function()
			local h = electricService()
			expect.truthy(netAct(h, 42, "self_carry_1", "Order.Carry", 1).ok)
			local expires = h.state.customerOrders["1"].expiresAt
			expect.truthy(h.service:netHoldBegin(NET_COMPANY, 42))
			h.hold = GameConfig.Netting.ManualPushSeconds
			local revision = h.state.revision
			local net = netAct(h, 42, "self_net_1", "Order.Net", 1)
			expect.truthy(net.ok)
			expect.equal(net.revision, revision + 1)
			local selfOrder = h.state.customerOrders["1"]
			expect.equal(selfOrder.netStage, "netted")
			expect.equal(selfOrder.netMethod, "electric")
			expect.equal(selfOrder.rackOutAt, nil)
			expect.equal(selfOrder.expiresAt, expires + GameConfig.Netting.ReviewAllowanceSeconds)
			expect.equal(netLock(h), nil)
			local replay = netAct(h, 42, "self_net_1", "Order.Net", 1)
			expect.equal(replay.errorCode, "DuplicateRequest")
			local again = netAct(h, 42, "self_net_2", "Order.Net", 1)
			expect.truthy(again.ok)
			expect.equal(selfOrder.expiresAt, expires + GameConfig.Netting.ReviewAllowanceSeconds)
			local cash = h.state.cash
			local loaded = h.service:handle(NET_COMPANY, 42, {
				version = 1,
				requestId = "self_load_1",
				action = "Order.Load",
				payload = { orderNumber = 1, carNumber = 1 },
			})
			expect.truthy(loaded.ok)
			local bonus = math.floor(140 * GameConfig.Netting.ElectricSaleBonus)
			expect.equal(loaded.data.netBonus, bonus)
			expect.equal(h.state.cash, cash + bonus)
		end)
	end)

	t.test("electric: staff keep the rack", function()
		withSelfNet(true, function()
			local h = electricService()
			expect.truthy(h.service:staffClaimOrder(NET_COMPANY, 1, "Netter"))
			local began, beginCode = h.service:staffNetBegin(NET_COMPANY, 1, "Netter")
			expect.falsy(began)
			expect.equal(beginCode, "UseRack")
			h.hold = GameConfig.Netting.ManualPushSeconds
			local finished, finishCode = h.service:staffNetFinish(NET_COMPANY, 1, "Netter")
			expect.falsy(finished)
			expect.equal(finishCode, "UseRack")
			expect.truthy(h.service:staffDropOrder(NET_COMPANY, 1, "Netter"))
			expect.equal(ElectricNetting.stageOf(h.state.customerOrders["1"]), "machine")
		end)
	end)

	t.test("electric: player errors unchanged", function()
		withSelfNet(true, function()
			local h = electricService()
			local began, code = h.service:netHoldBegin(NET_COMPANY, 42)
			expect.falsy(began)
			expect.equal(code, "NotCarrying")
			expect.truthy(netAct(h, 42, "errors_carry_1", "Order.Carry", 1).ok)
			local bare = netAct(h, 42, "errors_net_1", "Order.Net", 1)
			expect.equal(bare.errorCode, "HoldRequired")
			expect.truthy(h.service:netHoldBegin(NET_COMPANY, 42))
			h.hold = GameConfig.Netting.ManualPushSeconds
			expect.truthy(netAct(h, 42, "errors_net_2", "Order.Net", 1).ok)
			local again, againCode = h.service:netHoldBegin(NET_COMPANY, 42)
			expect.falsy(again)
			expect.equal(againCode, "AlreadyNetted")
		end)
	end)

	t.test("manual: the Netter's hold answers MachineBusy", function()
		local h = nettingService()
		expect.truthy(h.service:staffClaimOrder(NET_COMPANY, 1, "Netter"))
		expect.truthy(h.service:staffNetBegin(NET_COMPANY, 1, "Netter"))
		expect.truthy(netAct(h, 42, "busy_staff_carry_2", "Order.Carry", 2).ok)
		local began, code = h.service:netHoldBegin(NET_COMPANY, 42)
		expect.falsy(began)
		expect.equal(code, "MachineBusy")
		h.hold = GameConfig.Netting.ManualPushSeconds
		local busy = netAct(h, 42, "busy_staff_net_2", "Order.Net", 2)
		expect.equal(busy.errorCode, "MachineBusy")
		expect.equal(h.state.customerOrders["2"].netStage, nil)
	end)

	t.test("orders pass advances the queue", function()
		local h = electricService()
		for number = 1, 2 do
			expect.truthy(netAct(h, 42, "pass_carry_" .. number, "Order.Carry", number).ok)
			expect.truthy(netAct(h, 42, "pass_drop_" .. number, "Order.Drop", number).ok)
		end
		local notified, revision = h.notified, h.state.revision
		h.clock += GameConfig.Netting.ElectricCycleSeconds
		h.service:serviceCustomerOrdersAll()
		expect.equal(ElectricNetting.stageOf(h.state.customerOrders["1"]), "output")
		expect.equal(ElectricNetting.stageOf(h.state.customerOrders["2"]), "machine")
		expect.equal(h.notified, notified + 1)
		expect.equal(h.state.revision, revision + 1)
		h.service:serviceCustomerOrdersAll()
		expect.equal(h.notified, notified + 1)
	end)

	-- CM2-NET4FIX: the 1 s netting pass finishes a tree without the customer-orders pass.
	t.test("electric pass advances on its own", function()
		local h = electricService()
		expect.truthy(netAct(h, 42, "own_carry_1", "Order.Carry", 1).ok)
		expect.truthy(netAct(h, 42, "own_drop_1", "Order.Drop", 1).ok)
		local ordersPasses = 0
		local servicePass = h.service.serviceCustomerOrdersAll
		h.service.serviceCustomerOrdersAll = function(...)
			ordersPasses += 1
			return servicePass(...)
		end
		local notified = h.notified
		h.clock += GameConfig.Netting.ElectricCycleSeconds
		local ok, changed = h.service:advanceElectricAll()
		expect.truthy(ok)
		expect.equal(changed, 1)
		expect.equal(ElectricNetting.stageOf(h.state.customerOrders["1"]), "output")
		expect.equal(h.notified, notified + 1)
		expect.equal(ordersPasses, 0)
	end)

	-- CM2-NET4 Amendment 3: the Studio restock clears a refreshAt saved under an advanced test clock.
	t.test("test restock clears a future refreshAt", function()
		local h = nettingService()
		h.state.supplier.refreshAt = h.clock + 90000
		for key in pairs(h.state.supplier.stock) do
			h.state.supplier.stock[key] = 0
		end
		expect.truthy(h.service:restockSupplierForTest(NET_COMPANY))
		local keys = 0
		for _, count in pairs(h.state.supplier.stock) do
			keys += 1
			expect.truthy(count >= 1)
		end
		expect.truthy(keys > 0)
		expect.equal(h.state.supplier.refreshAt, h.clock + GameConfig.Supplier.RefreshSeconds)
		expect.falsy(h.service:restockSupplierForTest("missing_company"))
	end)

	-- CM2-35a: lot appeal moves only in loaded server time, at most 5 s per tick.
	t.test("appeal ticks only while loaded", function()
		local service = Service.new(fakePersistence(), function()
			return 100
		end)
		local state = service:loadCompany("personal:42", 42)
		for index = 1, 4 do
			state.layout.placements["p" .. index] = { speciesId = "FrasierFir", sizeId = "Medium" }
		end
		service:flushDirty(true)
		expect.falsy(service:isDirty("personal:42"))
		for _ = 1, 60 do
			service:tickDayAll(1)
		end
		expect.truthy(math.abs(state.appeal.lot - 2) < 1e-9)
		expect.truthy(service:isDirty("personal:42"))
		local before = state.appeal.lot
		service:tickDayAll(3600)
		expect.truthy(math.abs(state.appeal.lot - (before + 1 / 6)) < 1e-9)
		expect.truthy(service:setAppealForTest("personal:42", 100))
		expect.equal(state.appeal.lot, 100)
		expect.falsy(service:setAppealForTest("personal:42", 101))
		expect.falsy(service:setAppealForTest("personal:42", 0 / 0))
		expect.equal(service:analyticsForTest("personal:42").appeal.percent, 100)
	end)

	-- CM2-G9d-b Amendment 1 (A2): through the real load path (PersistenceService.load migrates, then
	-- DecorPlacement.normalize runs) a full-crate decor in Checkout2 moves to a free spot, keeping its id.
	t.test("full crate decor survives load", function()
		local PersistenceService = require(
			game:GetService("ServerScriptService")
				:WaitForChild("Server")
				:WaitForChild("Services")
				:WaitForChild("PersistenceService")
		)
		local DecorFootprint = require(game:GetService("ReplicatedStorage").Shared.DecorFootprint)
		local function copy(value)
			if type(value) ~= "table" then
				return value
			end
			local result = {}
			for key, inner in pairs(value) do
				result[key] = copy(inner)
			end
			return result
		end
		local store: any = { records = {} }
		function store.UpdateAsync(_, key: string, transform)
			local nextValue = transform(copy(store.records[key]))
			if nextValue ~= nil then
				store.records[key] = copy(nextValue)
			end
			return copy(store.records[key])
		end
		local companyId = "save:42_" .. string.rep("0d", 8)
		local record = BusinessState.new(companyId, 42)
		record.schemaVersion = 29
		local max = GameConfig.Advent.DecorMaxCount
		record.decorInventory.MarketGiftPile = max
		record.decorPlacements = {
			{ id = "decor:full_000001", itemId = "MarketGiftPile", x = 10, z = 20, yaw = 90 },
		}
		store.records["company:" .. companyId] = record
		local persistence = PersistenceService.new(store, "job-a", function()
			return 100
		end, function() end)
		local service = Service.new(persistence, function()
			return 100
		end)
		local state = service:loadCompany(companyId, 42)
		expect.truthy(state ~= nil)
		expect.equal(state.schemaVersion, 33)
		expect.equal(#state.decorPlacements, 1)
		local entry = state.decorPlacements[1]
		expect.equal(entry.id, "decor:full_000001")
		expect.equal(entry.yaw, 90)
		expect.equal(state.decorInventory.MarketGiftPile, max)
		local box = DecorFootprint.box(entry.itemId, entry.x, entry.z, entry.yaw) :: any
		for _, keepClear in ipairs(GameConfig.Placement.KeepClear) do
			if keepClear.id == "Checkout2" or keepClear.id == "Checkout3" then
				local overlaps = box.minX < keepClear.maxX
					and keepClear.minX < box.maxX
					and box.minZ < keepClear.maxZ
					and keepClear.minZ < box.maxZ
				expect.falsy(overlaps)
			end
		end
	end)
end
