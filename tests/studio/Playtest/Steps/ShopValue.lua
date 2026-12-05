--!strict
-- Playtest step 111 (full mode): the shop cards' value numbers (CM2-SHOPAPPEAL-b, docs/plans/CM2-SHOPAPPEAL-b.md
-- with Amendments 1 and 2). Installed by RunPlaytest.execute after Steps/Offers (step 110).
-- Reads R's session stats through the read-only SessionStatsService (`sessionStats`, `sessionStatsPoll` before
-- each read) and the Shop.Catalog response. Nothing is prompted, charged or granted.
-- Step details:
-- `111 SHOP_VALUE` (needs 03; customers paused, tutorial Done, traffic direct, one Medium Douglas Fir on display
-- first, as step 102):
-- (1) `sessionStats R` has the five fields, each a number >= 0.
-- (2) One normal sale (`visit R 8`, as step 102): `sessionCash` and `windowCash` grew (> 0).
-- (3) `shopAction {R, Shop.Catalog}`: `data.stats` equals `sessionStats R` (sessionSeconds and windowSeconds may
-- differ by the 1 s clock tick between the two reads).
-- (4) `Supplier.PlaceOrder` (one tree): `waitSeconds` grew by 0 or `GameConfig.DeliverySeconds`.
-- (5) `advanceClock 601`: `windowCash` 0, `sessionCash` unchanged.
-- Real-click checks (playtester, desktop and phone 666x374): the HUD "+" and `gamepad force on` + `gamepad cash`
-- open the Shop on Cash; on 666x374 `CashPlus.AbsolutePosition.Y >= -TopbarInset.Max.Y`, `CashPlus.AbsoluteSize`
-- 44x44 and the Face inside CashPlus (Amendment 3); cash cards show "≈ N min of sales" after sales; a buyable special tree shows
-- "Sells ≈ $1,740 (12× Douglas Fir)"; the decor chip on the card and on a decor offer. Phone, decor offer, Buy
-- refused (Amendment 1 A2): the error shows in the From line and the chip hides; the next offer
-- shows the chip again (unreachable in Studio: a note in the step report, not a failure).
return function(ctx: any)
	local DELIVERY_WAIT = ctx.DELIVERY_WAIT
	local R = ctx.R
	local ReplicatedStorage = ctx.ReplicatedStorage
	local addStep = ctx.addStep
	local advance = ctx.advance
	local awaitDelivery = ctx.awaitDelivery
	local call = ctx.call
	local check = ctx.check
	local invoke = ctx.invoke
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local snap = ctx.snap
	local visit = ctx.visit
	local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig")) :: any

	local FIELDS = { "sessionSeconds", "windowSeconds", "windowCash", "sessionCash", "waitSeconds" }
	local WINDOW_PASS = 601

	-- R's stats after a fresh poll; every field a number >= 0.
	local function stats(): any
		call("sessionStatsPoll", nil)
		local value = call("sessionStats", { userId = R.userId })
		check(type(value) == "table", "sessionStats R returned " .. tostring(value))
		for _, field in FIELDS do
			local number = value[field]
			check(
				type(number) == "number" and number == number and number >= 0,
				"sessionStats " .. field .. " is " .. tostring(number)
			)
		end
		return value
	end

	-- One displayed Medium Douglas Fir on R's lot (step 102 pattern).
	local function placeTree()
		local bay = ctx.bayWith(R.userId, 1)
		if bay == nil then
			local data = orderTrees(R.userId, 1)
			advance(DELIVERY_WAIT)
			awaitDelivery(R.userId, data.orderId)
			bay = ctx.bayWith(R.userId, 1)
		end
		check(bay ~= nil, "no bay with a Medium Douglas Fir")
		placeOne(R.userId, bay :: number)
	end

	local function valueStep(): string
		local tutorial = snap(R.userId).tutorial
		if type(tutorial) ~= "table" or tutorial.step ~= "Done" then
			ctx.actOk(R.userId, "Tutorial.Skip", {})
		end
		call("trafficMode", { mode = "direct" })
		placeTree()

		-- (1) Five fields >= 0.
		local first = stats()

		-- (2) One normal sale.
		local cashBefore = snap(R.userId).cash
		visit(R.userId, 8)
		check(snap(R.userId).cash > cashBefore, "the visit sold nothing")
		local sold = stats()
		check(sold.sessionCash > first.sessionCash, "sessionCash did not grow: " .. tostring(sold.sessionCash))
		check(sold.windowCash > 0, "windowCash after the sale is " .. tostring(sold.windowCash))

		-- (3) The catalog carries the same numbers.
		local catalog = invoke("shopAction", { userId = R.userId, action = "Shop.Catalog", payload = {} })
		check(type(catalog) == "table" and catalog.ok == true, "Shop.Catalog failed")
		local sent = catalog.data.stats
		check(type(sent) == "table", "Shop.Catalog has no stats")
		local direct = call("sessionStats", { userId = R.userId })
		for _, field in FIELDS do
			local tolerance = if field == "sessionSeconds" or field == "windowSeconds" then 1 else 0
			check(
				type(sent[field]) == "number" and math.abs(sent[field] - direct[field]) <= tolerance,
				string.format(
					"Shop.Catalog stats %s %s, sessionStats %s",
					field,
					tostring(sent[field]),
					tostring(direct[field])
				)
			)
		end

		-- (4) A supplier order adds its delivery wait once.
		local waitBefore = stats().waitSeconds
		orderTrees(R.userId, 1)
		local waitAfter = stats().waitSeconds
		local grown = waitAfter - waitBefore
		check(
			grown == 0 or grown == GameConfig.DeliverySeconds,
			string.format("waitSeconds grew by %s, expected 0 or %d", tostring(grown), GameConfig.DeliverySeconds)
		)

		-- (5) The window empties, the session keeps its cash.
		local sessionBefore = stats().sessionCash
		advance(WINDOW_PASS)
		local later = stats()
		check(later.windowCash == 0, "windowCash after " .. WINDOW_PASS .. " s is " .. tostring(later.windowCash))
		check(
			later.sessionCash == sessionBefore,
			string.format("sessionCash changed from %s to %s", tostring(sessionBefore), tostring(later.sessionCash))
		)
		return string.format(
			"sale +%d, catalog stats match, wait +%d, window 0 after %d s, session %d",
			sold.sessionCash - first.sessionCash,
			grown,
			WINDOW_PASS,
			later.sessionCash
		)
	end

	addStep(
		"111",
		"SHOP_VALUE",
		{ "03" },
		ctx.withNpcCleanup(function(): string
			call("pauseCustomers", true)
			local ok, result = pcall(valueStep)
			pcall(call, "pauseCustomers", true)
			if not ok then
				error(result, 0)
			end
			return result
		end)
	)
end
