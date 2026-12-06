--!strict
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local Protocol = require(Shared:WaitForChild("Protocol"))
	local expect = t.expect

	-- Server accepts only a bounded, typed supplier request.
	t.test("validates supplier order shape", function()
		local ok = Protocol.validateRequest({
			version = 1,
			requestId = "order_1234",
			action = Protocol.Actions.SupplierPlaceOrder,
			payload = { speciesId = "FrasierFir", sizeId = "Medium", quantity = 2 },
		})
		expect.truthy(ok)
	end)

	-- A caller cannot inject a wholesale price into a request.
	t.test("rejects fabricated client price", function()
		local ok, reason = Protocol.validateRequest({
			version = 1,
			requestId = "order_5678",
			action = Protocol.Actions.SupplierPlaceOrder,
			payload = { speciesId = "FrasierFir", sizeId = "Medium", quantity = 2, unitCost = 0 },
		})
		expect.falsy(ok)
		expect.equal(reason, "UnexpectedField")
	end)

	-- CM2-SUP: a cart is exactly {lines}; no price, cost or extra field gets through.
	t.test("validates a cart payload", function()
		local function cart(payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "order_cart_1",
				action = Protocol.Actions.SupplierPlaceOrder,
				payload = payload,
			})
		end
		local function lines()
			return {
				{ speciesId = "DouglasFir", sizeId = "Small", quantity = 1 },
				{ speciesId = "FrasierFir", sizeId = "Medium", quantity = 2 },
			}
		end
		expect.truthy(cart({ lines = lines() }))
		local withCost, costReason = cart({ lines = lines(), cost = 1 })
		expect.falsy(withCost)
		expect.equal(costReason, "UnexpectedField")
		local withSpecies, speciesReason = cart({ lines = lines(), speciesId = "DouglasFir" })
		expect.falsy(withSpecies)
		expect.equal(speciesReason, "UnexpectedField")
		local priced = lines()
		priced[1].unitCost = 0
		local withUnitCost, unitReason = cart({ lines = priced })
		expect.falsy(withUnitCost)
		expect.equal(unitReason, "UnexpectedField")
		local empty, emptyReason = cart({ lines = {} })
		expect.falsy(empty)
		expect.equal(emptyReason, "InvalidCart")
		expect.truthy(cart({ speciesId = "FrasierFir", sizeId = "Medium", quantity = 2 }))
	end)

	-- The same request ID cannot open a second financial mutation.
	t.test("deduplicates request IDs", function()
		local state = BusinessState.new("personal:42", 42)
		local first = Protocol.beginRequest(state, "order_9999", Protocol.Actions.SupplierPlaceOrder, 100)
		local second, previous = Protocol.beginRequest(state, "order_9999", Protocol.Actions.SupplierPlaceOrder, 101)
		expect.truthy(first)
		expect.falsy(second)
		expect.equal(previous.requestId, "order_9999")
	end)

	-- Floods are limited per player and action.
	t.test("rate limits repeated actions", function()
		local limiter = Protocol.newRateLimiter(2, 10)
		expect.truthy(Protocol.allowRequest(limiter, 42, "Supplier.PlaceOrder", 100))
		expect.truthy(Protocol.allowRequest(limiter, 42, "Supplier.PlaceOrder", 101))
		expect.falsy(Protocol.allowRequest(limiter, 42, "Supplier.PlaceOrder", 102))
	end)

	t.test("forgets a departed player's rate-limit buckets", function()
		local limiter = Protocol.newRateLimiter(1, 10)
		expect.truthy(Protocol.allowRequest(limiter, 42, "Supplier.PlaceOrder", 100))
		expect.truthy(Protocol.allowRequest(limiter, 420, "Supplier.PlaceOrder", 100))
		Protocol.forgetUser(limiter, 42)
		expect.truthy(Protocol.allowRequest(limiter, 42, "Supplier.PlaceOrder", 101))
		expect.falsy(Protocol.allowRequest(limiter, 420, "Supplier.PlaceOrder", 101))
	end)

	local function stockPayload(overrides: { [string]: any }?)
		local payload: { [string]: any } = {
			bay = 1,
			speciesId = "FrasierFir",
			sizeId = "Medium",
			x = 0,
			z = 0,
			rotation = 0,
			count = 1,
			gap = 0.5,
		}
		for key, value in pairs(overrides or {}) do
			payload[key] = value
		end
		return payload
	end

	local function stockRequest(action: string, payload)
		return Protocol.validateRequest({
			version = 1,
			requestId = "place_1234",
			action = action,
			payload = payload,
		})
	end

	-- Extra keys could otherwise reach the saved record or carry non-serializable values.
	t.test("rejects placement transforms with extra or non-finite fields", function()
		local function place(payload)
			return stockRequest(Protocol.Actions.StockPlace, payload)
		end
		expect.truthy(place(stockPayload()))
		expect.falsy(place(stockPayload({ junk = "x" })))
		expect.falsy(place(stockPayload({ x = 0 / 0 })))
		expect.falsy(place(stockPayload({ rotation = "90" })))
		local missing = stockPayload()
		missing.rotation = nil
		expect.falsy(place(missing))
	end)

	-- CM2-G14: Stock.Place and Stock.Store accept only bounded, typed fields.
	t.test("validates Stock.Place and Stock.Store payloads", function()
		local function placeReason(overrides): string?
			local _, reason = stockRequest(Protocol.Actions.StockPlace, stockPayload(overrides))
			return reason
		end
		expect.truthy(stockRequest(Protocol.Actions.StockPlace, stockPayload()))
		expect.truthy(
			stockRequest(
				Protocol.Actions.StockPlace,
				stockPayload({ bay = 4, count = 10, rotation = 315, gap = 4, x = -200, z = 200 })
			)
		)
		expect.equal(placeReason({ bay = 0 }), "InvalidBay")
		expect.equal(placeReason({ bay = 5 }), "InvalidBay")
		expect.equal(placeReason({ count = 0 }), "InvalidQuantity")
		expect.equal(placeReason({ count = 11 }), "InvalidQuantity")
		expect.equal(placeReason({ rotation = 30 }), "InvalidPlacement")
		expect.equal(placeReason({ rotation = 360 }), "InvalidPlacement")
		expect.equal(placeReason({ gap = 0.3 }), "InvalidPlacement")
		expect.equal(placeReason({ gap = 4.5 }), "InvalidPlacement")
		expect.equal(placeReason({ x = 0 / 0 }), "InvalidPlacement")
		expect.equal(placeReason({ z = 200.5 }), "InvalidPlacement")
		expect.equal(placeReason({ speciesId = "Pine" }), "UnknownSpecies")
		expect.equal(placeReason({ sizeId = "Huge" }), "InvalidSize")
		expect.equal(placeReason({ cost = 0 }), "UnexpectedField")
		local function storeReason(payload): string?
			local _, reason = stockRequest(Protocol.Actions.StockStore, payload)
			return reason
		end
		expect.truthy(stockRequest(Protocol.Actions.StockStore, { placementId = "placement:abc:1" }))
		expect.equal(storeReason({ placementId = "" }), "InvalidPlacementId")
		expect.equal(storeReason({ placementId = string.rep("a", 97) }), "InvalidPlacementId")
		expect.equal(storeReason({ placementId = 5 }), "InvalidPlacementId")
		expect.equal(storeReason({ placementId = "placement:abc:1", bay = 1 }), "InvalidPlacementId")
	end)

	t.test("removed actions are unknown", function()
		for _, action in { "Delivery.Unload", "Inventory.Place", "Inventory.Pickup" } do
			local ok, reason = Protocol.validateRequest({
				version = 1,
				requestId = "removed_1234",
				action = action,
				payload = {},
			})
			expect.falsy(ok)
			expect.equal(reason, "UnknownAction")
		end
	end)

	-- CM2-G11: Quest.Claim carries only a board slot and the board's period.
	t.test("validates Quest.Claim payloads", function()
		local function check(payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "quest_1234",
				action = Protocol.Actions.QuestClaim,
				payload = payload,
			})
		end
		local ok, reason = check({ questId = "SalesFive" })
		expect.falsy(ok)
		expect.equal(reason, "UnexpectedField")
		for _, payload in ipairs({
			{ slot = 0, period = 1 },
			{ slot = 5, period = 1 },
			{ slot = 1.5, period = 1 },
			{ slot = 1, period = -1 },
		}) do
			ok, reason = check(payload)
			expect.falsy(ok)
			expect.equal(reason, "InvalidQuest")
		end
		ok, reason = check({ slot = 4, period = 7 })
		expect.truthy(ok)
		expect.equal(reason, nil)
	end)

	-- CM2-ONB4: Goal.Claim carries only the ladder step.
	t.test("Goal.Claim payload", function()
		local function check(payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "goal_12345",
				action = Protocol.Actions.GoalClaim,
				payload = payload,
			})
		end
		local ok, reason = check({ step = 1 })
		expect.truthy(ok)
		expect.equal(reason, nil)
		for _, payload in ipairs({ { step = 0 }, { step = 9 }, { step = 0 / 0 }, { step = "1" } } :: { any }) do
			ok, reason = check(payload)
			expect.falsy(ok)
			expect.equal(reason, "InvalidGoal")
		end
		ok, reason = check({ step = 1, cash = 150 })
		expect.falsy(ok)
		expect.equal(reason, "UnexpectedField")
	end)

	-- CM2-COMMBOOST
	t.test("validates Community.Claim payloads", function()
		local function check(payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "community_1234",
				action = Protocol.Actions.CommunityClaim,
				payload = payload,
			})
		end
		expect.truthy(check({}))
		local ok, reason = check({ a = 1 })
		expect.falsy(ok)
		expect.equal(reason, "UnexpectedField")
	end)

	t.test("validates Daily.Claim payloads", function()
		local function check(payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "daily_1234",
				action = Protocol.Actions.DailyClaim,
				payload = payload,
			})
		end
		expect.truthy(check({}))
		local ok, reason = check({ a = 1 })
		expect.falsy(ok)
		expect.equal(reason, "UnexpectedField")
	end)
	-- G1/G5 actions accept only bounded integers and known items.
	t.test("validates order carry, load and sell-back payloads", function()
		local function check(action, payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "g1_request",
				action = action,
				payload = payload,
			})
		end
		expect.truthy(check(Protocol.Actions.OrderCarry, { orderNumber = 3 }))
		expect.truthy(check(Protocol.Actions.OrderLoad, { orderNumber = 3, carNumber = 3 }))
		expect.truthy(check(Protocol.Actions.OrderRelease, { orderNumber = 3 }))
		local _, fractional = check(Protocol.Actions.OrderCarry, { orderNumber = 1.5 })
		expect.equal(fractional, "InvalidOrderNumber")
		local _, missingCar = check(Protocol.Actions.OrderLoad, { orderNumber = 3 })
		expect.equal(missingCar, "InvalidOrderNumber")
		local _, injected = check(Protocol.Actions.OrderLoad, { orderNumber = 3, carNumber = 3, reputation = 99 })
		expect.equal(injected, "UnexpectedField")
		expect.truthy(
			check(Protocol.Actions.SupplierSellBack, { speciesId = "NobleFir", sizeId = "Small", quantity = 2 })
		)
		local _, refund = check(
			Protocol.Actions.SupplierSellBack,
			{ speciesId = "NobleFir", sizeId = "Small", quantity = 2, refund = 1000 }
		)
		expect.equal(refund, "UnexpectedField")
		local _, zero =
			check(Protocol.Actions.SupplierSellBack, { speciesId = "NobleFir", sizeId = "Small", quantity = 0 })
		expect.equal(zero, "InvalidQuantity")
	end)

	-- CM2-S1: Save.* requests are typed, bounded and carry only their own fields.
	local SAVE_ID = "42_" .. string.rep("ab", 8)
	local function saveRequest(action, payload)
		return Protocol.validateSaveRequest({
			version = 1,
			requestId = "save_request_1",
			action = action,
			payload = payload,
		})
	end

	t.test("validates save action payloads", function()
		local Save = Protocol.SaveActions
		expect.truthy(saveRequest(Save.List, {}))
		expect.truthy(saveRequest(Save.Create, {}))
		expect.truthy(saveRequest(Save.Create, { name = "" }))
		expect.truthy(saveRequest(Save.Create, { name = "My Lot" }))
		expect.truthy(saveRequest(Save.Rename, { saveId = SAVE_ID, name = "New Name" }))
		expect.truthy(saveRequest(Save.Delete, { saveId = SAVE_ID, confirmName = "new name" }))
		expect.truthy(saveRequest(Save.Play, { saveId = SAVE_ID }))
		local _, badId = saveRequest(Save.Play, { saveId = "42_NOTHEX" })
		expect.equal(badId, "InvalidSaveId")
		local _, missingId = saveRequest(Save.Rename, { name = "x" })
		expect.equal(missingId, "InvalidSaveId")
		local _, longName = saveRequest(Save.Rename, { saveId = SAVE_ID, name = string.rep("a", 101) })
		expect.equal(longName, "InvalidName")
		local _, longCreate = saveRequest(Save.Create, { name = string.rep("a", 101) })
		expect.equal(longCreate, "InvalidName")
		local _, numberConfirm = saveRequest(Save.Delete, { saveId = SAVE_ID, confirmName = 5 })
		expect.equal(numberConfirm, "InvalidName")
		expect.truthy(saveRequest(Save.Rename, { saveId = SAVE_ID, name = string.rep("a", 100) }))
	end)

	t.test("rejects unknown or extra save fields", function()
		local _, extra = saveRequest(Protocol.SaveActions.Play, { saveId = SAVE_ID, cash = 1000 })
		expect.equal(extra, "UnexpectedField")
		local _, listExtra = saveRequest(Protocol.SaveActions.List, { all = true })
		expect.equal(listExtra, "UnexpectedField")
		local _, unknown = saveRequest("Save.Steal", {})
		expect.equal(unknown, "UnknownAction")
		local _, crossed = Protocol.validateRequest({
			version = 1,
			requestId = "save_request_2",
			action = Protocol.SaveActions.List,
			payload = {},
		})
		expect.equal(crossed, "UnknownAction")
		local _, envelope = Protocol.validateSaveRequest({
			version = 2,
			requestId = "save_request_3",
			action = "Save.List",
			payload = {},
		})
		expect.equal(envelope, "UnsupportedVersion")
	end)

	-- CM2-S2: co-op save actions validate every new field.
	t.test("validates co-op save payloads", function()
		local Save = Protocol.SaveActions
		expect.truthy(saveRequest(Save.Join, { code = "12345" }))
		expect.truthy(saveRequest(Save.LeaveTeam, { saveId = SAVE_ID }))
		expect.truthy(saveRequest(Save.Team, {}))
		expect.truthy(saveRequest(Save.RemoveMember, { userId = 43 }))
		expect.truthy(saveRequest(Save.RegenerateCode, {}))
		expect.truthy(saveRequest(Save.SetSize, { size = "Trio" }))
		expect.truthy(saveRequest(Save.Create, { name = "Team Lot", size = "Quad" }))
		local _, hugeCreate = saveRequest(Save.Create, { size = "Huge" })
		expect.equal(hugeCreate, "InvalidSize")
		local _, hugeSet = saveRequest(Save.SetSize, { size = "Huge" })
		expect.equal(hugeSet, "InvalidSize")
		local _, missingSize = saveRequest(Save.SetSize, {})
		expect.equal(missingSize, "InvalidSize")
		for _, code in { "01234", "1234", 12345, "12a45" } do
			local _, reason = saveRequest(Save.Join, { code = code })
			expect.equal(reason, "InvalidInviteCode")
		end
		for _, userId in { 0, 1.5, "7" } do
			local _, reason = saveRequest(Save.RemoveMember, { userId = userId })
			expect.equal(reason, "InvalidUserId")
		end
		local _, badLeave = saveRequest(Save.LeaveTeam, { saveId = "nope" })
		expect.equal(badLeave, "InvalidSaveId")
		local _, extra = saveRequest(Save.Join, { code = "12345", saveId = SAVE_ID })
		expect.equal(extra, "UnexpectedField")
		local _, teamExtra = saveRequest(Save.Team, { all = true })
		expect.equal(teamExtra, "UnexpectedField")
	end)

	-- CM2-S3: Save.Teleport carries a saveId or a code; a teammate search a co-op size.
	t.test("validates teleport and finder payloads", function()
		local Save = Protocol.SaveActions
		expect.truthy(saveRequest(Save.Teleport, { saveId = SAVE_ID }))
		expect.truthy(saveRequest(Save.Teleport, { code = "12345" }))
		local _, both = saveRequest(Save.Teleport, { saveId = SAVE_ID, code = "12345" })
		expect.equal(both, "InvalidTeleportTarget")
		local _, neither = saveRequest(Save.Teleport, {})
		expect.equal(neither, "InvalidTeleportTarget")
		local _, badId = saveRequest(Save.Teleport, { saveId = "42_NOTHEX" })
		expect.equal(badId, "InvalidSaveId")
		for _, code in { "01234", "1234", 12345 } do
			local _, reason = saveRequest(Save.Teleport, { code = code })
			expect.equal(reason, "InvalidInviteCode")
		end
		expect.truthy(saveRequest(Save.FinderStart, {}))
		expect.truthy(saveRequest(Save.FinderStart, { size = "Quad" }))
		expect.truthy(saveRequest(Save.FinderStart, { size = "Duo" }))
		for _, size in { "Solo", "Huge", 2 } do
			local _, reason = saveRequest(Save.FinderStart, { size = size })
			expect.equal(reason, "InvalidSize")
		end
		expect.truthy(saveRequest(Save.FinderStop, {}))
		expect.truthy(saveRequest(Save.FinderList, {}))
		expect.truthy(saveRequest(Save.FinderJoin, { saveId = SAVE_ID }))
		local _, badJoin = saveRequest(Save.FinderJoin, { saveId = "nope" })
		expect.equal(badJoin, "InvalidSaveId")
		for _, case in
			{
				{ Save.Teleport, { saveId = SAVE_ID, cash = 1 } },
				{ Save.FinderStart, { size = "Duo", name = "x" } },
				{ Save.FinderStop, { all = true } },
				{ Save.FinderList, { all = true } },
				{ Save.FinderJoin, { saveId = SAVE_ID, code = "12345" } },
			}
		do
			local _, reason = saveRequest(case[1], case[2])
			expect.equal(reason, "UnexpectedField")
		end
	end)

	-- CM2-PP: Save.Play may carry a chosen plot; Save.Plots lists the plots for a save.
	t.test("Save.Play accepts an optional listed plotId", function()
		local Save = Protocol.SaveActions
		expect.truthy(saveRequest(Save.Play, { saveId = SAVE_ID, plotId = "Plot_03" }))
		for _, plotId in { "Plot_07", "Plot_9", 3 } do
			local _, reason = saveRequest(Save.Play, { saveId = SAVE_ID, plotId = plotId })
			expect.equal(reason, "InvalidPlotId")
		end
		local _, extra = saveRequest(Save.Play, { saveId = SAVE_ID, plotId = "Plot_03", cash = 1 })
		expect.equal(extra, "UnexpectedField")
	end)

	t.test("validates Save.Plots payloads", function()
		local Save = Protocol.SaveActions
		expect.truthy(saveRequest(Save.Plots, { saveId = SAVE_ID }))
		local _, missing = saveRequest(Save.Plots, {})
		expect.equal(missing, "InvalidSaveId")
		local _, badId = saveRequest(Save.Plots, { saveId = "42_NOTHEX" })
		expect.equal(badId, "InvalidSaveId")
		local _, extra = saveRequest(Save.Plots, { saveId = SAVE_ID, plotId = "Plot_01" })
		expect.equal(extra, "UnexpectedField")
	end)

	-- CM2-SPAWN: join from the air (Save.Lots/Hold/Release/Start).
	t.test("join actions validate their payloads", function()
		local Save = Protocol.SaveActions
		expect.truthy(saveRequest(Save.Lots, {}))
		expect.truthy(saveRequest(Save.Hold, { plotId = "Plot_03" }))
		expect.truthy(saveRequest(Save.Release, {}))
		expect.truthy(saveRequest(Save.Start, {}))
		expect.truthy(saveRequest(Save.Start, { saveId = SAVE_ID }))
		for _, plotId in { "Plot_07", "Plot_9", 3 } do
			local _, reason = saveRequest(Save.Hold, { plotId = plotId })
			expect.equal(reason, "InvalidPlotId")
		end
		local _, missingPlot = saveRequest(Save.Hold, {})
		expect.equal(missingPlot, "InvalidPlotId")
		for _, saveId in { "42_NOTHEX", "nope", 5 } do
			local _, reason = saveRequest(Save.Start, { saveId = saveId })
			expect.equal(reason, "InvalidSaveId")
		end
		for _, case in
			{
				{ Save.Lots, { all = true } },
				{ Save.Hold, { plotId = "Plot_01", saveId = SAVE_ID } },
				{ Save.Release, { plotId = "Plot_01" } },
				{ Save.Start, { saveId = SAVE_ID, plotId = "Plot_01" } },
			}
		do
			local _, reason = saveRequest(case[1], case[2])
			expect.equal(reason, "UnexpectedField")
		end
	end)

	t.test("counts recent requests without recording them", function()
		local limiter = Protocol.newRateLimiter(3, 60)
		expect.equal(Protocol.recentCount(limiter, 7, "fail", 100), 0)
		expect.truthy(Protocol.allowRequest(limiter, 7, "fail", 100))
		expect.truthy(Protocol.allowRequest(limiter, 7, "fail", 110))
		expect.equal(Protocol.recentCount(limiter, 7, "fail", 120), 2)
		expect.equal(Protocol.recentCount(limiter, 7, "fail", 120), 2)
		expect.equal(Protocol.recentCount(limiter, 8, "fail", 120), 0)
		-- Only entries newer than the window count.
		expect.equal(Protocol.recentCount(limiter, 7, "fail", 165), 1)
		expect.truthy(Protocol.allowRequest(limiter, 7, "fail", 165))
		expect.equal(Protocol.recentCount(limiter, 7, "fail", 165), 2)
	end)

	t.test("accepts Douglas Fir orders and rejects the display spelling as an ID", function()
		local ok = Protocol.validateRequest({
			version = 1,
			requestId = "order_douglas",
			action = Protocol.Actions.SupplierPlaceOrder,
			payload = { speciesId = "DouglasFir", sizeId = "Small", quantity = 1 },
		})
		expect.truthy(ok)
		local fraserOk, reason = Protocol.validateRequest({
			version = 1,
			requestId = "order_fraser",
			action = Protocol.Actions.SupplierPlaceOrder,
			payload = { speciesId = "FraserFir", sizeId = "Small", quantity = 1 },
		})
		expect.falsy(fraserOk)
		expect.equal(reason, "UnknownSpecies")
	end)

	-- CM2-G15: Lot.Like names only a configured plot.
	t.test("Lot.Like accepts only a known plot", function()
		local function like(payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "like_0001",
				action = Protocol.Actions.LotLike,
				payload = payload,
			})
		end
		expect.truthy(like({ plotId = "Plot_03" }))
		local unknown, unknownReason = like({ plotId = "Plot_07" })
		expect.falsy(unknown)
		expect.equal(unknownReason, "InvalidPlotId")
		local numeric, numericReason = like({ plotId = 3 })
		expect.falsy(numeric)
		expect.equal(numericReason, "InvalidPlotId")
		local extra, extraReason = like({ plotId = "Plot_03", companyId = "save:1_x" })
		expect.falsy(extra)
		expect.equal(extraReason, "UnexpectedField")
	end)

	-- CM2-VIPDISMISS: Vip.Dismiss names only a configured plot.
	t.test("Vip.Dismiss accepts only a known plot", function()
		local function dismiss(payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "vipdismiss_0001",
				action = Protocol.Actions.VipDismiss,
				payload = payload,
			})
		end
		expect.truthy(dismiss({ plotId = "Plot_01" }))
		local unknown, unknownReason = dismiss({ plotId = "Plot_99" })
		expect.falsy(unknown)
		expect.equal(unknownReason, "InvalidPlotId")
		local extra, extraReason = dismiss({ plotId = "Plot_01", hack = true })
		expect.falsy(extra)
		expect.equal(extraReason, "UnexpectedField")
		local empty, emptyReason = dismiss({})
		expect.falsy(empty)
		expect.equal(emptyReason, "InvalidPlotId")
	end)

	-- CM2-25/26 part b: x and z on the 0.5 grid within the bound, rotation a quarter turn.
	t.test("validates Staff.MoveBreakArea payloads", function()
		local function move(payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "break_0001",
				action = Protocol.Actions.StaffMoveBreakArea,
				payload = payload,
			})
		end
		expect.equal(Protocol.Actions.StaffMoveBreakArea, "Staff.MoveBreakArea")
		expect.truthy(move({ x = -32, z = -4, rotation = 90 }))
		expect.truthy(move({ x = 12.5, z = -0.5, rotation = 0 }))
		local refused = {
			{ x = -32, z = -4, rotation = 90, cash = 1 },
			{ x = 0 / 0, z = -4, rotation = 90 },
			{ x = 0.3, z = -4, rotation = 90 },
			{ x = 201, z = -4, rotation = 90 },
			{ x = -32, z = -4, rotation = 45 },
			{ x = -32, z = -4 },
			{ x = "-32", z = -4, rotation = 90 },
		}
		for _, payload in ipairs(refused) do
			local ok, reason = move(payload)
			expect.falsy(ok)
			expect.equal(reason, "InvalidBreakArea")
		end
	end)

	-- CM2-46a: Shop.Catalog has no fields; Shop.Prompt carries exactly a product key.
	t.test("validates shop requests", function()
		local function shop(action: string, payload)
			return Protocol.validateShopRequest({
				version = 1,
				requestId = "shop_0001",
				action = action,
				payload = payload,
			})
		end
		expect.truthy(shop("Shop.Catalog", {}))
		local _, extra = shop("Shop.Catalog", { cash = 1 })
		expect.equal(extra, "UnexpectedField")
		expect.truthy(shop("Shop.Prompt", { productKey = "CashPinecone" }))
		local _, missing = shop("Shop.Prompt", {})
		expect.equal(missing, "UnexpectedField")
		local _, more = shop("Shop.Prompt", { productKey = "CashPinecone", price = 0 })
		expect.equal(more, "UnexpectedField")
		local _, bad = shop("Shop.Prompt", { productKey = "Cash Pinecone" })
		expect.equal(bad, "InvalidProduct")
		local _, number = shop("Shop.Prompt", { productKey = 1001 })
		expect.equal(number, "InvalidProduct")
		local _, unknown = shop("Shop.Grant", {})
		expect.equal(unknown, "UnknownAction")
		-- Shop actions never pass the business validator.
		local _, business = Protocol.validateRequest({
			version = 1,
			requestId = "shop_0002",
			action = "Shop.Catalog",
			payload = {},
		})
		expect.equal(business, "UnknownAction")
	end)

	-- CM2-SHOPAPPEAL-a: Shop.OfferAsk carries exactly a trigger, Shop.OfferAnswer a trigger and an answer.
	t.test("offer actions validate", function()
		local function shop(action: string, payload)
			return Protocol.validateShopRequest({
				version = 1,
				requestId = "offer_0001",
				action = action,
				payload = payload,
			})
		end
		expect.equal(Protocol.ShopActions.OfferAsk, "Shop.OfferAsk")
		expect.equal(Protocol.ShopActions.OfferAnswer, "Shop.OfferAnswer")
		for _, trigger in ipairs({ "Shortfall", "Busy", "Tired", "Starter", "OrderList", "Rotation" }) do
			expect.truthy(shop("Shop.OfferAsk", { trigger = trigger }))
			expect.truthy(shop("Shop.OfferAnswer", { trigger = trigger, answer = "Tapped" }))
			expect.truthy(shop("Shop.OfferAnswer", { trigger = trigger, answer = "NotNow" }))
		end
		local _, missing = shop("Shop.OfferAsk", {})
		expect.equal(missing, "UnexpectedField")
		local _, product = shop("Shop.OfferAsk", { trigger = "Busy", productKey = "CashMountain" })
		expect.equal(product, "UnexpectedField")
		local _, noAnswer = shop("Shop.OfferAnswer", { trigger = "Busy" })
		expect.equal(noAnswer, "UnexpectedField")
		local _, extra = shop("Shop.OfferAnswer", { trigger = "Busy", answer = "Tapped", key = "x" })
		expect.equal(extra, "UnexpectedField")
		local _, askAnswer = shop("Shop.OfferAsk", { trigger = "Busy", answer = "Tapped" })
		expect.equal(askAnswer, "UnexpectedField")
		local _, badTrigger = shop("Shop.OfferAsk", { trigger = "Grant" })
		expect.equal(badTrigger, "InvalidTrigger")
		local _, numberTrigger = shop("Shop.OfferAsk", { trigger = 1 })
		expect.equal(numberTrigger, "InvalidTrigger")
		local _, badAnswer = shop("Shop.OfferAnswer", { trigger = "Busy", answer = "Buy" })
		expect.equal(badAnswer, "InvalidAnswer")
		local _, answerTrigger = shop("Shop.OfferAnswer", { trigger = "Grant", answer = "Tapped" })
		expect.equal(answerTrigger, "InvalidTrigger")
	end)

	-- CM2-45: Event.Buy carries exactly an event ID and an item key; the price is the server's.
	t.test("validates Event.Buy payloads", function()
		local function buy(payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "event_0001",
				action = "Event.Buy",
				payload = payload,
			})
		end
		expect.truthy(buy({ eventId = "Advent1", itemKey = "CandlelightPack" }))
		local _, extra = buy({ eventId = "Advent1", itemKey = "CandlelightPack", price = 0 })
		expect.equal(extra, "UnexpectedField")
		local _, numberId = buy({ eventId = 5, itemKey = "CandlelightPack" })
		expect.equal(numberId, "InvalidItem")
		local _, empty = buy({ eventId = "Advent1", itemKey = "" })
		expect.equal(empty, "InvalidItem")
		local _, missing = buy({ eventId = "Advent1" })
		expect.equal(missing, "InvalidItem")
	end)

	t.test("validates Settings.SetMusicVolume", function()
		local function set(payload: any)
			return Protocol.validateRequest({
				version = 1,
				requestId = "music_1234",
				action = Protocol.Actions.SettingsSetMusicVolume,
				payload = payload,
			})
		end
		expect.equal(Protocol.Actions.SettingsSetMusicVolume, "Settings.SetMusicVolume")
		expect.truthy(set({ volume = 0.4 }))
		for _, bad in { "0.4", 0 / 0, math.huge, -math.huge } :: { any } do
			local ok, reason = set({ volume = bad })
			expect.falsy(ok)
			expect.equal(reason, "InvalidVolume")
		end
		local missingOk, missing = set({})
		expect.falsy(missingOk)
		expect.equal(missing, "InvalidVolume")
		local extraOk, extra = set({ volume = 0.4, x = 1 })
		expect.falsy(extraOk)
		expect.equal(extra, "UnexpectedField")
	end)

	-- CM2-G18
	t.test("validates Settings.SetEffectsVolume", function()
		local function set(payload: any)
			return Protocol.validateRequest({
				version = 1,
				requestId = "effects_1234",
				action = Protocol.Actions.SettingsSetEffectsVolume,
				payload = payload,
			})
		end
		expect.equal(Protocol.Actions.SettingsSetEffectsVolume, "Settings.SetEffectsVolume")
		expect.truthy(set({ volume = 0.4 }))
		for _, bad in { "0.4", 0 / 0, math.huge, -math.huge } :: { any } do
			local ok, reason = set({ volume = bad })
			expect.falsy(ok)
			expect.equal(reason, "InvalidVolume")
		end
		local missingOk, missing = set({})
		expect.falsy(missingOk)
		expect.equal(missing, "InvalidVolume")
		local extraOk, extra = set({ volume = 0.4, x = 1 })
		expect.falsy(extraOk)
		expect.equal(extra, "UnexpectedField")
	end)

	-- CM2-RADIO1
	t.test("validates Settings.SetMusicTrack", function()
		local function set(payload: any)
			return Protocol.validateRequest({
				version = 1,
				requestId = "track_1234",
				action = Protocol.Actions.SettingsSetMusicTrack,
				payload = payload,
			})
		end
		expect.equal(Protocol.Actions.SettingsSetMusicTrack, "Settings.SetMusicTrack")
		for good = 0, 4 do
			expect.truthy(set({ track = good }))
		end
		for _, bad in { 5, -1, 1.5, 0 / 0, "1" } :: { any } do
			local ok, reason = set({ track = bad })
			expect.falsy(ok)
			expect.equal(reason, "InvalidTrack")
		end
		local missingOk, missing = set({})
		expect.falsy(missingOk)
		expect.equal(missing, "InvalidTrack")
		local extraOk, extra = set({ track = 1, x = 1 })
		expect.falsy(extraOk)
		expect.equal(extra, "UnexpectedField")
	end)

	-- CM2-NET1: Order.Net carries only the order number.
	t.test("Order.Net payload is validated", function()
		local function check(payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "net_request",
				action = Protocol.Actions.OrderNet,
				payload = payload,
			})
		end
		expect.equal(Protocol.Actions.OrderNet, "Order.Net")
		expect.truthy(check({ orderNumber = 3 }))
		local _, extra = check({ orderNumber = 3, seconds = 2 })
		expect.equal(extra, "UnexpectedField")
		local _, fractional = check({ orderNumber = 1.5 })
		expect.equal(fractional, "InvalidOrderNumber")
		local missingOk = check({})
		expect.falsy(missingOk)
	end)

	-- CM2-DECO3: Decor.Place {itemId, x, z, yaw} and Decor.PickUp {placementId}.
	t.test("decor actions validate", function()
		local function check(action: string, payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "decor_request",
				action = action,
				payload = payload,
			})
		end
		expect.equal(Protocol.Actions.DecorPlace, "Decor.Place")
		expect.equal(Protocol.Actions.DecorPickUp, "Decor.PickUp")
		local place = Protocol.Actions.DecorPlace
		expect.truthy(check(place, { itemId = "MarketGiftPile", x = -30, z = 0.5, yaw = 315 }))
		expect.truthy(check(place, { itemId = "FrostIgloo", x = 200, z = -200, yaw = 0 }))
		local codes = {
			{ { itemId = "MarketGiftPile", x = 0, z = 0, yaw = 0, extra = 1 }, "UnexpectedField" },
			{ { itemId = "MarketGiftPile", x = 0, z = 0 }, "UnexpectedField" },
			{ { itemId = "Nope", x = 0, z = 0, yaw = 0 }, "UnknownItem" },
			{ { itemId = 5, x = 0, z = 0, yaw = 0 }, "UnknownItem" },
			{ { itemId = "MarketGiftPile", x = 0.3, z = 0, yaw = 0 }, "InvalidPlacement" },
			{ { itemId = "MarketGiftPile", x = 0, z = 0 / 0, yaw = 0 }, "InvalidPlacement" },
			{ { itemId = "MarketGiftPile", x = 200.5, z = 0, yaw = 0 }, "InvalidPlacement" },
			{ { itemId = "MarketGiftPile", x = math.huge, z = 0, yaw = 0 }, "InvalidPlacement" },
			{ { itemId = "MarketGiftPile", x = 0, z = 0, yaw = 30 }, "InvalidPlacement" },
			{ { itemId = "MarketGiftPile", x = 0, z = 0, yaw = 360 }, "InvalidPlacement" },
			{ { itemId = "MarketGiftPile", x = 0, z = 0, yaw = -45 }, "InvalidPlacement" },
			{ { itemId = "MarketGiftPile", x = 0, z = 0, yaw = 45.5 }, "InvalidPlacement" },
		}
		for _, case in ipairs(codes) do
			local ok, code = check(place, case[1])
			expect.falsy(ok)
			expect.equal(code, case[2])
		end
		local pickUp = Protocol.Actions.DecorPickUp
		expect.truthy(check(pickUp, { placementId = "decor:decor_request" }))
		local _, extra = check(pickUp, { placementId = "decor:x", itemId = "MarketGiftPile" })
		expect.equal(extra, "UnexpectedField")
		local _, missing = check(pickUp, {})
		expect.equal(missing, "UnexpectedField")
		local _, number = check(pickUp, { placementId = 5 })
		expect.equal(number, "InvalidPlacementId")
		local _, long = check(pickUp, { placementId = string.rep("a", 97) })
		expect.equal(long, "InvalidPlacementId")
	end)

	-- CM2-32/33a: Decor.Move {placementId, x, z, yaw}.
	t.test("Decor.Move validates", function()
		local function check(payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "move_request",
				action = Protocol.Actions.DecorMove,
				payload = payload,
			})
		end
		expect.equal(Protocol.Actions.DecorMove, "Decor.Move")
		expect.truthy(check({ placementId = "decor:a", x = -30, z = 0.5, yaw = 315 }))
		local codes = {
			{ { placementId = "decor:a", x = 0, z = 0, yaw = 0, extra = 1 }, "UnexpectedField" },
			{ { placementId = "decor:a", x = 0, z = 0 }, "UnexpectedField" },
			{ { placementId = 5, x = 0, z = 0, yaw = 0 }, "InvalidPlacementId" },
			{ { placementId = "", x = 0, z = 0, yaw = 0 }, "InvalidPlacementId" },
			{ { placementId = string.rep("a", 97), x = 0, z = 0, yaw = 0 }, "InvalidPlacementId" },
			{ { placementId = "decor:a", x = 0.3, z = 0, yaw = 0 }, "InvalidPlacement" },
			{ { placementId = "decor:a", x = 0, z = 0 / 0, yaw = 0 }, "InvalidPlacement" },
			{ { placementId = "decor:a", x = 200.5, z = 0, yaw = 0 }, "InvalidPlacement" },
			{ { placementId = "decor:a", x = 0, z = 0, yaw = 30 }, "InvalidPlacement" },
			{ { placementId = "decor:a", x = 0, z = 0, yaw = 360 }, "InvalidPlacement" },
			{ { placementId = "decor:a", x = 0, z = 0, yaw = 45.5 }, "InvalidPlacement" },
		}
		for _, case in ipairs(codes) do
			local ok, code = check(case[1])
			expect.falsy(ok)
			expect.equal(code, case[2])
		end
	end)

	-- CM2-32/33b: the HQ spot {x, z, yaw} on the HQ grid (CM2-LAYOUTFREE-b: Fixture.Move of the Stand).
	local function checkFixtureMove(payload)
		return Protocol.validateRequest({
			version = 1,
			requestId = "hq_request",
			action = Protocol.Actions.FixtureMove,
			payload = payload,
		})
	end

	t.test("Fixture.Move on the HQ grid", function()
		expect.truthy(checkFixtureMove({ fixtureId = "Stand", x = -8, z = -12, yaw = 270 }))
		local codes = {
			{ { fixtureId = "Stand", x = -8, z = -12, yaw = 0, extra = 1 }, "UnexpectedField" },
			{ { fixtureId = "Stand", x = -8, z = -12 }, "UnexpectedField" },
			{ { fixtureId = "Stand", x = -8, z = -12, yaw = 45 }, "InvalidPlacement" },
			{ { fixtureId = "Stand", x = 0.5, z = -12, yaw = 0 }, "InvalidPlacement" },
		}
		for _, case in ipairs(codes) do
			local ok, code = checkFixtureMove(case[1])
			expect.falsy(ok)
			expect.equal(code, case[2])
		end
	end)

	-- CM2-LAYOUTFREE-b: exactly {fixtureId, x, z, yaw}; the old HQ action is gone.
	t.test("Fixture.Move payload", function()
		expect.equal(Protocol.Actions.FixtureMove, "Fixture.Move")
		for _, id in ipairs({ "Stand", "Checkout", "Checkout2", "Checkout3", "Netting" }) do
			expect.truthy(checkFixtureMove({ fixtureId = id, x = 12, z = 18, yaw = 90 }))
		end
		local codes = {
			{ { fixtureId = "Checkout2", x = 12, z = 18, yaw = 0, spare = true }, "UnexpectedField" },
			{ { fixtureId = "Bays", x = 36, z = -13, yaw = 0 }, "UnknownFixture" },
			{ { fixtureId = 1, x = 36, z = -13, yaw = 0 }, "UnknownFixture" },
			{ { fixtureId = "Netting", x = 0.5, z = 5, yaw = 0 }, "InvalidPlacement" },
		}
		for _, case in ipairs(codes) do
			local ok, code = checkFixtureMove(case[1])
			expect.falsy(ok)
			expect.equal(code, case[2])
		end
		local ok, code = Protocol.validateRequest({
			version = 1,
			requestId = "hq_request",
			action = "Hq.Move",
			payload = { x = -8, z = -12, yaw = 0 },
		})
		expect.falsy(ok)
		expect.equal(code, "UnknownAction")
	end)

	-- CM2-NET3: Employee.Hire accepts the Netter; the payload stays exactly { employeeId }.
	t.test("Employee.Hire accepts the Netter", function()
		local function check(payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "hire_netter_1",
				action = Protocol.Actions.EmployeeHire,
				payload = payload,
			})
		end
		expect.truthy(check({ employeeId = "Netter" }))
		expect.truthy(check({ employeeId = "LotWorker2" })) -- CM2-STAFF2
		expect.truthy(check({ employeeId = "Cashier2" })) -- CM2-G9d-b
		expect.truthy(check({ employeeId = "Cashier3" })) -- CM2-G9d-b
		local fourthOk, fourth = check({ employeeId = "Cashier4" })
		expect.falsy(fourthOk)
		expect.equal(fourth, "UnknownEmployee")
		local lowerOk, lower = check({ employeeId = "netter" })
		expect.falsy(lowerOk)
		expect.equal(lower, "UnknownEmployee")
		local extraOk, extra = check({ employeeId = "Netter", cost = 0 })
		expect.falsy(extraOk)
		expect.equal(extra, "UnknownEmployee")
	end)

	-- CM2-COCOA1: Cocoa.Buy takes exactly {}.
	t.test("Cocoa.Buy payload", function()
		expect.equal(Protocol.Actions.CocoaBuy, "Cocoa.Buy")
		local function check(payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "cocoa_buy_0001",
				action = Protocol.Actions.CocoaBuy,
				payload = payload,
			})
		end
		expect.truthy(check({}))
		local extraOk, extra = check({ x = 1 })
		expect.falsy(extraOk)
		expect.equal(extra, "UnexpectedField")
	end)

	-- CM2-REBIRTH: Rebirth.Confirm takes exactly { rebirths } with an integer 0..MaxRebirths.
	t.test("Rebirth.Confirm payload", function()
		expect.equal(Protocol.Actions.RebirthConfirm, "Rebirth.Confirm")
		local function check(payload)
			return Protocol.validateRequest({
				version = 1,
				requestId = "rebirth_0001",
				action = Protocol.Actions.RebirthConfirm,
				payload = payload,
			})
		end
		expect.truthy(check({ rebirths = 0 }))
		expect.truthy(check({ rebirths = 10 }))
		local extraOk, extra = check({ rebirths = 0, cash = 1 })
		expect.falsy(extraOk)
		expect.equal(extra, "UnexpectedField")
		for _, bad in ipairs({ -1, 1.5, 11, "1", 0 / 0, math.huge }) do
			local ok, code = check({ rebirths = bad })
			expect.falsy(ok)
			expect.equal(code, "InvalidRebirths")
		end
		local missingOk, missing = check({})
		expect.falsy(missingOk)
		expect.equal(missing, "InvalidRebirths")
	end)
end
