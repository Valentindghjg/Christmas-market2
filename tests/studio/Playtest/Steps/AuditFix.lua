--!strict
-- Playtest steps 120-128 (full mode): the CM2-AUDIT1 fixes (docs/plans/CM2-AUDITFIX1a.md to 1g).
-- Installed by RunPlaytest.execute after Steps/StarterBoost.
--
-- `120 POST_TUTORIAL_ORDER` (CM2-AUDITFIX1a; needs 02a; budget 120 s): a fresh SAVE_T at Stock;
-- the server fires the starterBoostToast notify (the client holds it), skips the tutorial, waits
-- 25 s and sets ServerStorage `PlaytestPopupLogReady` = true; then back to save A, SAVE_T deleted.
-- Client checks (MCP, hook "popuplog"): about 2 s after the skip `phase` "Done" or "Goal" and
-- `held` "starterBoostToast"; after the step the log order is done, goal (at >= 5.0),
-- toast:starterBoostToast (at >= 11.0), any daily/offer/community at >= 17.0, no toast:* between
-- goal and 11.0. Hook "goalcard" while the starter toast is up: `visible` false. Amendment 1: the
-- result names DailyClaimable at the skip; when true the log has `daily:afterTutorial` at >= 17.0,
-- a `daily:load` entry after the skip is a FAIL; when false no daily entry is expected.
--
-- CM2-AUDITFIX1b: steps 121-123 hold at a tag (`holdForPlaytester`): ServerStorage
-- `PlaytestAuditFixReady` = tag; the playtester reads hook "tutorialHint" and sets
-- `PlaytestAuditFixRead` = tag (the hold gives up after 90 s); then both clear.
-- `121 TUTORIAL_RETURN_RECOVER` (needs 02a): a fresh SAVE_T places one starter tree (Checkout),
-- then Stock.Store returns it. Hold "121": key tutorialStock or tutorialStockPrompt, world Bay,
-- barVisible true.
-- `122 TUTORIAL_SOLDBACK_ORDER` (needs 02a): a fresh SAVE_T sells back every bay tree
-- (Supplier.SellBack). Hold "122a": key tutorialOrderMore, world Computer. The playtester opens
-- the Lot Manager (hook "openmanager" "Supplier"), hold "122b": key tutorialOrderCart, gui
-- Supplier, barOverlapsTarget false; then closes it again. The step orders one tree (instant first
-- delivery), waits for bay trees (10 s), step still Stock; hold "122c": key tutorialStock or
-- tutorialStockPrompt.
-- `123 COACH_STOCK` (needs 02a): a fresh SAVE_T skips the tutorial, waits 18 s; hold "123a" (the
-- playtester runs goalcard "settle" first): key tutorialCoachStock, world Bay, skip false. Waits
-- 21 s; hold "123b": barVisible false.
--
-- CM2-AUDITFIX1c: steps 124-126 hold the same way.
-- `124 GOAL_ROUTE` (needs 02a): a fresh SAVE_T set to tutorial Done (tutorialSet; the TutorialStep
-- attribute follows). Hold "124": for each kind ParkingTier, LotExpansion, HqLevel, HireStaff the
-- playtester calls hook "goalroute" <kind>: open true, tab Land/Land/Land/Employees, card the route
-- card (HireStaff: the first visible Staff_* card), highlighted true.
-- `125 GOAL_LINE` (needs 02a): a fresh SAVE_T skips the tutorial, waits 30 s; hold "125": hook
-- "goalcard" "settle" -> visible true, read again 10 s later -> still visible true. Amendment 1 (B-24):
-- then the step plays save A (Save.Play); hold "125b": hook "goalcard" within 10 s shows save A's goal
-- text only (never SAVE_T's goal text from hold "125").
-- `126 CRATE_SHOP` (needs 02a): a fresh SAVE_T skips the tutorial; its crate is empty. Hold "126": the
-- playtester opens the crate tile (DecorateTile) -> EmptyShop visible; presses it -> the decor shop
-- panel is open, the crate panel closed.
--
-- CM2-AUDITFIX1g:
-- `127 SAVE_IDLE_NO_EARN` (needs 02a; budget 240 s; B-22, a money-integrity check: a FAIL is P1): R on
-- save A places a tree and sells it (visit) until cash rose; then plays a fresh SAVE_T (save B). Within
-- 15 s of the switch hook `companyLoaded` for A is false; `peekSummary(A).cash` at t0 (5 s after the
-- unload, past the DataStore read cache) equals the value at t0 + 180 s while B runs with customers
-- (unpaused); back on save A its cash equals the t0 value (no offline income). Ends with withNpcCleanup.
-- Amendment 2: phase labels per sub-step; watch in 3 chunks of 60 s with a stored-cash check after
-- each; setup budget 90 s.
-- `128 START_SPOT` (needs 02a): a fresh SAVE_T; hold "128": the playtester calls client hook
-- `stockghost` "open 1", then "state" -> placeCount >= 1 without any "spot" call (B-07).
return function(ctx: any)
	local R = ctx.R
	local actOk = ctx.actOk
	local call = ctx.call
	local addStep = ctx.addStep
	local check = ctx.check
	local deleteLeftover = ctx.deleteLeftover
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local playSave = ctx.playSave
	local poll = ctx.poll
	local realPlayer = ctx.realPlayer
	local saveActOk = ctx.saveActOk
	local snap = ctx.snap
	local ServerStorage = ctx.ServerStorage

	local notify = ctx.ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Notify") :: RemoteEvent

	local ORDER_WAIT = 25
	local READY = "PlaytestPopupLogReady"
	local HOLD_READY = "PlaytestAuditFixReady" -- CM2-AUDITFIX1b
	local HOLD_READ = "PlaytestAuditFixRead"
	local HOLD_SECONDS = 90
	local COACH_FIRST_WAIT = 18
	local COACH_SECOND_WAIT = 21
	local GOAL_LINE_WAIT = 30 -- CM2-AUDITFIX1c

	-- CM2-AUDITFIX1b: waits until the playtester has read the client hooks at `tag` (or 90 s);
	-- returns whether the playtester answered.
	local function holdForPlaytester(tag: string): boolean
		ServerStorage:SetAttribute(HOLD_READ, nil)
		ServerStorage:SetAttribute(HOLD_READY, tag)
		local read = poll(function()
			return ServerStorage:GetAttribute(HOLD_READ) == tag
		end, HOLD_SECONDS)
		ServerStorage:SetAttribute(HOLD_READY, nil)
		ServerStorage:SetAttribute(HOLD_READ, nil)
		return read
	end

	local function popupBody(): string
		-- A fresh save starts the tutorial at Stock.
		deleteLeftover(ctx.SAVE_T)
		local saveId = saveActOk("Save.Create", { name = ctx.SAVE_T }).saveId
		playSave(saveId)
		local tutorial = snap(R.userId).tutorial
		local step = if type(tutorial) == "table" then tutorial.step else nil
		check(step == "Stock", ctx.SAVE_T .. ": tutorial step " .. tostring(step) .. ", expected Stock")
		check(
			poll(function()
				return realPlayer():GetAttribute("TutorialStep") == "Stock"
			end, 2),
			ctx.SAVE_T .. ": TutorialStep " .. tostring(realPlayer():GetAttribute("TutorialStep")) .. ", expected Stock"
		)

		-- The starter toast arrives during the tutorial (the client holds it), then the skip.
		notify:FireClient(realPlayer(), { key = "starterBoostToast" })
		local dailyClaimable = realPlayer():GetAttribute("DailyClaimable") == true
		actOk(R.userId, "Tutorial.Skip", {})
		check(
			poll(function()
				return realPlayer():GetAttribute("TutorialStep") == "Skipped"
			end, 2),
			"after Tutorial.Skip: TutorialStep " .. tostring(realPlayer():GetAttribute("TutorialStep"))
		)
		task.wait(ORDER_WAIT)
		ServerStorage:SetAttribute(READY, true)
		return string.format(
			"SAVE_T Stock, starterBoostToast fired, skipped (DailyClaimable %s), waited %d s (order by hook)",
			tostring(dailyClaimable),
			ORDER_WAIT
		)
	end

	addStep("120", "POST_TUTORIAL_ORDER", { "02a" }, function(): string
		ServerStorage:SetAttribute(READY, nil)
		local ok, result = pcall(popupBody)
		-- Back to the main save; the test save goes (also on failure).
		pcall(playSave, ctx.saveA)
		pcall(deleteLeftover, ctx.SAVE_T)
		if not ok then
			error(result, 0)
		end
		return result
	end)

	-- The real player's TutorialStep attribute reaches `value` within 2 s.
	local function expectAttribute(value: string, context: string)
		check(
			poll(function()
				return realPlayer():GetAttribute("TutorialStep") == value
			end, 2),
			string.format(
				"%s: TutorialStep %s, expected %s",
				context,
				tostring(realPlayer():GetAttribute("TutorialStep")),
				value
			)
		)
	end

	-- CM2-AUDITFIX1b: a fresh SAVE_T on Stock with its starter trees in a bay.
	local function freshTutorialSave()
		deleteLeftover(ctx.SAVE_T)
		local saveId = saveActOk("Save.Create", { name = ctx.SAVE_T }).saveId
		playSave(saveId)
		expectAttribute("Stock", ctx.SAVE_T)
	end

	-- Runs `body` on a fresh SAVE_T; back to save A and SAVE_T deleted afterwards (also on failure).
	local function onFreshSave(body: () -> string): () -> string
		return function(): string
			ServerStorage:SetAttribute(HOLD_READY, nil)
			ServerStorage:SetAttribute(HOLD_READ, nil)
			local ok, result = pcall(function()
				freshTutorialSave()
				return body()
			end)
			ServerStorage:SetAttribute(HOLD_READY, nil)
			ServerStorage:SetAttribute(HOLD_READ, nil)
			pcall(playSave, ctx.saveA)
			pcall(deleteLeftover, ctx.SAVE_T)
			if not ok then
				error(result, 0)
			end
			return result
		end
	end

	local function holdNote(tag: string): string
		return tag .. (if holdForPlaytester(tag) then " read" else " not read in 90 s")
	end

	-- Bay trees per species and size: { [speciesId .. "|" .. sizeId] = count }.
	local function bayCounts(): { [string]: number }
		local counts: { [string]: number } = {}
		for _, bay in snap(R.userId).bays do
			if type(bay.speciesId) == "string" and type(bay.counts) == "table" then
				for sizeId, count in bay.counts do
					if type(count) == "number" and count > 0 then
						local key = bay.speciesId .. "|" .. tostring(sizeId)
						counts[key] = (counts[key] or 0) + count
					end
				end
			end
		end
		return counts
	end

	local function bayTotal(): number
		local total = 0
		for _, count in bayCounts() do
			total += count
		end
		return total
	end

	addStep(
		"121",
		"TUTORIAL_RETURN_RECOVER",
		{ "02a" },
		onFreshSave(function(): string
			local bay = ctx.bayWith(R.userId, 1)
			check(bay ~= nil, ctx.SAVE_T .. ": no bay with a starter tree")
			placeOne(R.userId, bay :: number)
			expectAttribute("Checkout", "after placing a starter tree")
			local placements = snap(R.userId).placements
			local placementId: string? = nil
			for _, placement in placements do
				placementId = placement.placementId
				break
			end
			check(placementId ~= nil, "no placement after placing a starter tree")
			actOk(R.userId, "Stock.Store", { placementId = placementId })
			local left = snap(R.userId).placementCount
			check(left == 0, "placements after Stock.Store: " .. tostring(left) .. ", expected 0")
			return "placed and returned one starter tree on Checkout; hold " .. holdNote("121")
		end)
	)

	addStep(
		"122",
		"TUTORIAL_SOLDBACK_ORDER",
		{ "02a" },
		onFreshSave(function(): string
			for key, quantity in bayCounts() do
				local separator = string.find(key, "|", 1, true) :: number
				actOk(R.userId, "Supplier.SellBack", {
					speciesId = string.sub(key, 1, separator - 1),
					sizeId = string.sub(key, separator + 1),
					quantity = quantity,
				})
			end
			check(bayTotal() == 0, "bay trees left after the sell-back: " .. bayTotal())
			expectAttribute("Stock", "after the sell-back")
			local notes = { holdNote("122a"), holdNote("122b") }
			orderTrees(R.userId, 1)
			check(
				poll(function()
					return bayTotal() > 0
				end, 10),
				"no bay trees within 10 s of the order"
			)
			expectAttribute("Stock", "after the order")
			table.insert(notes, holdNote("122c"))
			return "sold back every bay tree, ordered one; holds " .. table.concat(notes, ", ")
		end)
	)

	addStep(
		"123",
		"COACH_STOCK",
		{ "02a" },
		onFreshSave(function(): string
			actOk(R.userId, "Tutorial.Skip", {})
			expectAttribute("Skipped", "after Tutorial.Skip")
			task.wait(COACH_FIRST_WAIT)
			local first = holdNote("123a")
			task.wait(COACH_SECOND_WAIT)
			return string.format("skipped, holds %s, %s", first, holdNote("123b"))
		end)
	)

	-- CM2-AUDITFIX1c: the goal tap opens the Lot Manager on the route's tab with its button glowing.
	addStep(
		"124",
		"GOAL_ROUTE",
		{ "02a" },
		onFreshSave(function(): string
			local set = call("tutorialSet", { userId = R.userId, step = "Done" })
			check(set == "Done", "tutorialSet Done returned " .. tostring(set))
			-- tutorialSet writes the save only; the attribute follows as at a save activation.
			realPlayer():SetAttribute("TutorialStep", "Done")
			expectAttribute("Done", "after tutorialSet Done")
			return "tutorial Done; hold " .. holdNote("124")
		end)
	)

	-- CM2-AUDITFIX1c (C-02): the goal card stays; Amendment 1 (B-24): a save switch shows the new save's goal.
	addStep(
		"125",
		"GOAL_LINE",
		{ "02a" },
		onFreshSave(function(): string
			actOk(R.userId, "Tutorial.Skip", {})
			expectAttribute("Skipped", "after Tutorial.Skip")
			task.wait(GOAL_LINE_WAIT)
			local first = holdNote("125")
			playSave(ctx.saveA)
			return string.format("skipped, waited %d s, holds %s, %s", GOAL_LINE_WAIT, first, holdNote("125b"))
		end)
	)

	-- CM2-AUDITFIX1c (C-06): the empty crate's "Buy decor" opens the decor shop.
	addStep(
		"126",
		"CRATE_SHOP",
		{ "02a" },
		onFreshSave(function(): string
			actOk(R.userId, "Tutorial.Skip", {})
			expectAttribute("Skipped", "after Tutorial.Skip")
			local crate = actOk(R.userId, "Company.GetSummary", {}).decorCrate
			check(type(crate) == "table", ctx.SAVE_T .. ": no decorCrate in the summary")
			local items = if type(crate.items) == "table" then crate.items else {}
			check(#items == 0, string.format("%s: crate lists %d items, expected none", ctx.SAVE_T, #items))
			return "skipped, crate empty; hold " .. holdNote("126")
		end)
	)

	-- CM2-AUDITFIX1g (B-22): a save that is not loaded earns nothing (no offline progress).
	local IDLE_UNLOAD_WAIT = 15
	local IDLE_CACHE_WAIT = 5 -- DataStore GetAsync caches a key for up to 4 s
	local IDLE_WATCH = 180
	local IDLE_WATCH_STEP = 60 -- = GameConfig.AutosaveSeconds
	local IDLE_SETUP_BUDGET = 90

	local function companyLoaded(companyId: string): boolean
		return call("companyLoaded", { companyId = companyId }) == true
	end

	local function storedCash(companyId: string): number
		local summary = call("peekSummary", { companyId = companyId })
		check(type(summary) == "table" and type(summary.cash) == "number", "peekSummary " .. companyId .. ": no cash")
		return summary.cash
	end

	local function idleBody(): string
		local stepStart = os.clock()
		if realPlayer():GetAttribute("ActiveSaveId") ~= ctx.saveA then
			ctx.phase("A play")
			playSave(ctx.saveA)
		end
		local companyA = "save:" .. ctx.saveA
		-- Stock one tree and sell it, so save A has just earned money.
		ctx.phase("A order")
		local bay = ctx.bayWith(R.userId, 1)
		if bay == nil then
			local data = orderTrees(R.userId, 1)
			ctx.phase("A delivery")
			ctx.advance(ctx.DELIVERY_WAIT)
			ctx.awaitDelivery(R.userId, data.orderId)
			bay = ctx.bayWith(R.userId, 1)
		end
		check(bay ~= nil, "save A: no bay with a tree to stock")
		ctx.phase("A stock")
		placeOne(R.userId, bay :: number)
		ctx.phase("A sell")
		local beforeSale = snap(R.userId).cash
		ctx.visit(R.userId, 8)
		local afterSale = snap(R.userId).cash
		check(
			afterSale > beforeSale,
			string.format("save A: cash %d -> %d after the sale, expected a rise", beforeSale, afterSale)
		)

		-- Switch to save B (a fresh SAVE_T); A must unload within 15 s.
		ctx.phase("B create")
		deleteLeftover(ctx.SAVE_T)
		local saveB = saveActOk("Save.Create", { name = ctx.SAVE_T }).saveId
		ctx.phase("B play")
		local switchAt = os.clock()
		playSave(saveB)
		ctx.phase("A unload")
		local unloaded = poll(function()
			return not companyLoaded(companyA)
		end, math.max(0, IDLE_UNLOAD_WAIT - (os.clock() - switchAt)))
		check(unloaded, string.format("save A still loaded %d s after the switch", IDLE_UNLOAD_WAIT))
		ctx.phase("A cache 5s")
		task.wait(IDLE_CACHE_WAIT)
		ctx.phase("t0 read")
		local t0 = storedCash(companyA)

		-- B runs with customers for 180 s in 60 s chunks; A's stored cash must not move.
		local setupSeconds = os.clock() - stepStart
		check(
			setupSeconds <= IDLE_SETUP_BUDGET,
			string.format("setup took %d s, budget %d s", math.floor(setupSeconds), IDLE_SETUP_BUDGET)
		)
		call("pauseCustomers", false)
		for watched = IDLE_WATCH_STEP, IDLE_WATCH, IDLE_WATCH_STEP do
			ctx.phase(string.format("watch %d/%d", watched, IDLE_WATCH))
			task.wait(IDLE_WATCH_STEP)
			check(not companyLoaded(companyA), string.format("save A loaded again %d s into the watch", watched))
			local t = storedCash(companyA)
			ctx.emit(string.format("127 watch %d/%d s, A stored cash %d", watched, IDLE_WATCH, t))
			check(t == t0, string.format("P1 save A stored cash %d at t0, %d after %d s unloaded", t0, t, watched))
		end
		call("pauseCustomers", true)

		-- Back on A: no offline income.
		ctx.phase("A back")
		playSave(ctx.saveA)
		ctx.phase("A cash")
		local loaded = snap(R.userId).cash
		check(loaded == t0, string.format("P1 save A cash %d after the switch back, expected t0 %d", loaded, t0))
		return string.format(
			"save A sold (cash %d -> %d), unloaded; stored cash %d at t0 and after %d s; back on A cash %d",
			beforeSale,
			afterSale,
			t0,
			IDLE_WATCH,
			loaded
		)
	end

	addStep("127", "SAVE_IDLE_NO_EARN", { "02a" }, function(): string
		local paused = call("customersPaused") == true
		local ok, result = pcall(ctx.withNpcCleanup(function(): string
			local bodyOk, bodyResult = pcall(idleBody)
			-- Back to the main save; the test save goes (also on failure).
			ctx.phase("cleanup")
			pcall(call, "pauseCustomers", true)
			pcall(playSave, ctx.saveA)
			pcall(deleteLeftover, ctx.SAVE_T)
			if not bodyOk then
				error(bodyResult, 0)
			end
			return bodyResult
		end))
		pcall(call, "pauseCustomers", paused)
		if not ok then
			error(result, 0)
		end
		return result :: string
	end)

	-- CM2-AUDITFIX1g (B-07): the first ghost of a fresh save starts on a valid spot.
	addStep(
		"128",
		"START_SPOT",
		{ "02a" },
		onFreshSave(function(): string
			return "fresh SAVE_T at Stock; hold " .. holdNote("128")
		end)
	)
end
