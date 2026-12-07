--!strict
-- Playtest steps 54, 55 and 118 (full mode): the guided tutorial (CM2-49, docs/plans/CM2-49.md).
-- Installed by RunPlaytest.execute after Steps/Shop (it uses npcVisit from Steps/Npc). The
-- progress is server-owned: the steps drive it through the real stocking, checkout and order
-- paths and read it from the snapshot and the player's TutorialStep attribute. CM2-TUT5: the
-- order is Order -> Stock -> Checkout -> Net -> Load -> Done, and every new owned save starts it
-- with the starter trees. CM2-TUTDROP: Stock -> Checkout -> Net -> Load -> Order -> Done; the
-- first order (still instant) comes last.
return function(ctx: any)
	local DELIVERY_WAIT = ctx.DELIVERY_WAIT
	local GameConfig = ctx.GameConfig
	local R = ctx.R
	local act = ctx.act
	local addStep = ctx.addStep
	local advance = ctx.advance
	local awaitDelivery = ctx.awaitDelivery
	local call = ctx.call
	local rejoin = ctx.rejoin
	local check = ctx.check
	local deleteLeftover = ctx.deleteLeftover
	local findOrder = ctx.findOrder
	local net = ctx.net
	local npcSnapshot = ctx.npcSnapshot
	local npcVisit = ctx.npcVisit
	local orderPart = ctx.orderPart
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local playSave = ctx.playSave
	local poll = ctx.poll
	local prompt = ctx.prompt
	local realPlayer = ctx.realPlayer
	local saveActOk = ctx.saveActOk
	local serveCounter = ctx.serveCounter
	local snap = ctx.snap
	local teleport = ctx.teleport
	local withNpcCleanup = ctx.withNpcCleanup

	local function tutorialOf(userId: number): any
		local tutorial = snap(userId).tutorial
		check(type(tutorial) == "table", "snapshot has no tutorial")
		return tutorial
	end

	local function expectStep(step: string, context: string)
		local actual = tutorialOf(R.userId).step
		check(actual == step, string.format("%s: tutorial step %s, expected %s", context, tostring(actual), step))
	end

	-- The real player's TutorialStep attribute reaches value within 2 s.
	local function expectAttribute(value: string, context: string)
		local reached = poll(function()
			return realPlayer():GetAttribute("TutorialStep") == value
		end, 2)
		check(
			reached,
			string.format(
				"%s: TutorialStep %s, expected %s",
				context,
				tostring(realPlayer():GetAttribute("TutorialStep")),
				value
			)
		)
	end

	local function setStep(step: string)
		call("tutorialSet", { userId = R.userId, step = step })
	end

	local function checkingOutOnPlot(): boolean
		for _, entry in npcSnapshot().visits do
			if entry.plotId == R.plotId and entry.state == "CheckingOut" then
				return true
			end
		end
		return false
	end

	-- CM2-TUT5: the newest open customer order of R, or nil.
	local function newestOrder(): number?
		local newest: number? = nil
		for _, order in snap(R.userId).customerOrders do
			if newest == nil or order.orderNumber > newest then
				newest = order.orderNumber
			end
		end
		return newest
	end

	local function tutorialFlow(): string
		-- 1. A fresh save checks out by hand: no Cashier on this save.
		local cashiers = snap(R.userId).staff.Cashier
		check(cashiers == 0, "save has " .. tostring(cashiers) .. " Cashier(s), expected 0")
		-- CM2-50FIX: a Lot Manager orders by itself and would finish the Order step.
		check((snap(R.userId).staff.LotManager or 0) == 0, "save has a Lot Manager, expected 0")

		-- 2. Start at Stock (CM2-TUTDROP).
		setStep("Stock")
		expectStep("Stock", "tutorialSet")
		expectAttribute("Stock", "tutorialSet")

		-- 3. An early order never advances; the delivery keeps Stock.
		local data = orderTrees(R.userId, 1)
		expectStep("Stock", "after the early order")
		advance(DELIVERY_WAIT)
		awaitDelivery(R.userId, data.orderId)
		expectStep("Stock", "after the delivery")

		-- 4. Stocking from the bay completes Stock.
		placeOne(R.userId, data.bay)
		expectStep("Checkout", "after stocking")

		-- 5. The first manual checkout completes Checkout.
		npcVisit(8)
		local waiting = poll(checkingOutOnPlot, 120 + GameConfig.Customers.Npc.BrowseMaxSeconds)
		check(
			waiting,
			string.format(
				"no customer CheckingOut on the plot within %d s",
				120 + GameConfig.Customers.Npc.BrowseMaxSeconds
			)
		)
		local served = serveCounter()
		check(served == "served", "counter checkout returned " .. served)
		-- CM2-50FIX: a failure names the pending orders and the staff (H2: a Lot Manager order).
		local afterSale = tutorialOf(R.userId).step
		if afterSale ~= "Net" then
			local afterSnap = snap(R.userId)
			local pendingParts: { string } = {}
			for _, order in afterSnap.pendingOrders do
				table.insert(pendingParts, order.orderId .. "/" .. tostring(order.requestId))
			end
			local staffIds: { string } = {}
			for id in afterSnap.staff do
				table.insert(staffIds, id)
			end
			table.sort(staffIds)
			local staffParts: { string } = {}
			for _, id in staffIds do
				table.insert(staffParts, id .. "=" .. tostring(afterSnap.staff[id]))
			end
			local pendingText = if #pendingParts == 0 then "none" else table.concat(pendingParts, ", ")
			local staffText = table.concat(staffParts, ", ")
			check(
				false,
				string.format(
					"after the sale: tutorial step %s, expected Net (pending: %s; staff: %s)",
					tostring(afterSale),
					pendingText,
					staffText
				)
			)
		end
		expectAttribute("Net", "after the sale")

		-- 5b. Carrying (unless the checkout already handed it over) and netting complete Net.
		local number = newestOrder()
		check(number ~= nil, "no open customer order after the sale")
		local n = number :: number
		if findOrder(snap(R.userId), n).carried ~= true then
			local pickupReady = poll(function()
				return orderPart(R.plotId, "PickupTree_" .. n) ~= nil
			end, 3)
			check(pickupReady, "PickupTree_" .. n .. " missing within 3 s")
			teleport(orderPart(R.plotId, "PickupTree_" .. n))
			prompt("carry", n)
		end
		net(n)
		expectStep("Load", "after netting")
		expectAttribute("Load", "after netting")

		-- 5c. Loading the car completes Load; the order comes last (CM2-TUTDROP).
		teleport(orderPart(R.plotId, "CustomerCar_" .. n))
		prompt("load", n)
		expectStep("Order", "after loading")
		expectAttribute("Order", "after loading")

		-- 5d. The order finishes the tutorial.
		local last = orderTrees(R.userId, 1)
		local finished = tutorialOf(R.userId)
		check(
			finished.step == "Done" and finished.skipped == false,
			string.format("after the order: %s, skipped %s", tostring(finished.step), tostring(finished.skipped))
		)
		expectAttribute("Done", "after the order")
		advance(DELIVERY_WAIT)
		awaitDelivery(R.userId, last.orderId)

		-- 6. Done survives a rejoin.
		rejoin(R.userId)
		expectStep("Done", "after rejoin")

		-- 7. Net without an open order resumes at Checkout after a rejoin (CM2-TUT5 reconcile).
		local open = newestOrder()
		check(open == nil, "an open customer order #" .. tostring(open) .. " before the reconcile check")
		setStep("Net")
		rejoin(R.userId)
		expectStep("Checkout", "after a rejoin on Net without an order")
		expectAttribute("Checkout", "after a rejoin on Net without an order")

		-- 8. A step in progress survives a rejoin too.
		setStep("Stock")
		rejoin(R.userId)
		expectStep("Stock", "after the third rejoin")
		expectAttribute("Stock", "after the third rejoin")

		-- 9. Skip works once; a forged payload is refused.
		local skipped = act(R.userId, "Tutorial.Skip", {})
		check(
			type(skipped) == "table" and skipped.ok == true,
			"Tutorial.Skip failed: " .. tostring(type(skipped) == "table" and skipped.errorCode or skipped)
		)
		expectAttribute("Skipped", "after Skip")
		local again = act(R.userId, "Tutorial.Skip", {})
		local againCode = type(again) == "table" and again.errorCode or again
		check(againCode == "TutorialDone", "second Skip returned " .. tostring(againCode))
		local forged = act(R.userId, "Tutorial.Skip", { step = "Order" })
		local forgedCode = type(forged) == "table" and forged.errorCode or forged
		check(forgedCode == "UnexpectedField", "Skip with a payload returned " .. tostring(forgedCode))
		return "Stock>Checkout>Net>Load>Order>Done, kept after rejoin, Net without order -> Checkout, skip once"
	end
	addStep("54", "TUTORIAL_FLOW", { "03" }, withNpcCleanup(tutorialFlow))

	addStep("55", "TUTORIAL_FRESH", { "02a" }, function()
		-- 1. Leftovers of an earlier run.
		deleteLeftover(ctx.SAVE_T)
		deleteLeftover(ctx.SAVE_T2)

		-- 2. The player counts as never offered a tutorial.
		call("tutorialOffer", { userId = R.userId, offered = false })

		-- 3. The first played save starts the tutorial and marks the profile.
		local first = saveActOk("Save.Create", { name = ctx.SAVE_T }).saveId
		playSave(first)
		expectStep("Stock", ctx.SAVE_T) -- CM2-TUTDROP
		expectAttribute("Stock", ctx.SAVE_T)
		-- CM2-ONB3: every fresh save record holds the starter trees, granted once.
		local fresh = snap(R.userId)
		check(fresh.storedTotal == 3, ctx.SAVE_T .. ": storedTotal " .. tostring(fresh.storedTotal) .. ", expected 3")
		check(
			type(fresh.onboarding) == "table" and fresh.onboarding.starterGranted == true,
			ctx.SAVE_T .. ": starterGranted is not true"
		)
		local offered = call("tutorialOffer", { userId = R.userId })
		check(offered == true, "tutorialOffered " .. tostring(offered) .. " after the first play")

		-- 4. CM2-TUT5 R1: the next new save starts the tutorial too.
		local second = saveActOk("Save.Create", { name = ctx.SAVE_T2 }).saveId
		playSave(second)
		expectStep("Stock", ctx.SAVE_T2)
		expectAttribute("Stock", ctx.SAVE_T2)
		local secondStored = snap(R.userId).storedTotal
		check(secondStored == 3, ctx.SAVE_T2 .. ": storedTotal " .. tostring(secondStored) .. ", expected 3")

		-- 5. The first save again: no second grant.
		playSave(first)
		local again = snap(R.userId).storedTotal
		check(again == 3, ctx.SAVE_T .. " replayed: storedTotal " .. tostring(again) .. ", expected 3")

		-- 6. Back to the main save; both test saves go.
		playSave(ctx.saveA)
		deleteLeftover(ctx.SAVE_T)
		deleteLeftover(ctx.SAVE_T2)
		return "first new save Stock with 3 starter trees, flag set; second new save Stock with 3; no second grant"
	end)

	-- CM2-TUTDROP: a new save starts on Stock; a TUT5-era first step Order goes to Stock on a
	-- rejoin; the final order is still instant and finishes the tutorial.
	addStep("118", "TUTORIAL_STOCK_FIRST", { "02a" }, function()
		-- 1. A fresh save starts at Stock with the starter trees and the instant first order.
		deleteLeftover(ctx.SAVE_T)
		local saveId = saveActOk("Save.Create", { name = ctx.SAVE_T }).saveId
		playSave(saveId)
		expectStep("Stock", ctx.SAVE_T)
		expectAttribute("Stock", ctx.SAVE_T)
		local fresh = snap(R.userId)
		check(fresh.storedTotal == 3, ctx.SAVE_T .. ": storedTotal " .. tostring(fresh.storedTotal) .. ", expected 3")
		check(
			type(fresh.onboarding) == "table" and fresh.onboarding.firstDeliveryInstant == true,
			ctx.SAVE_T .. ": firstDeliveryInstant is not true"
		)

		-- 2. A TUT5-era first step Order loads as Stock (normalizer).
		setStep("Order")
		expectStep("Order", "tutorialSet")
		rejoin(R.userId)
		expectStep("Stock", "after a rejoin on Order")
		expectAttribute("Stock", "after a rejoin on Order")

		-- 3. On the final Order step (no rejoin) the order is instant and finishes the tutorial.
		setStep("Order")
		expectStep("Order", "tutorialSet")
		local data = orderTrees(R.userId, 1)
		check(data.dueIn == 0, "final order dueIn " .. tostring(data.dueIn) .. ", expected 0")
		local finished = tutorialOf(R.userId)
		check(
			finished.step == "Done" and finished.skipped == false,
			string.format("after the order: %s, skipped %s", tostring(finished.step), tostring(finished.skipped))
		)
		expectAttribute("Done", "after the order")

		-- 4. Back to the main save; the test save goes.
		playSave(ctx.saveA)
		deleteLeftover(ctx.SAVE_T)
		return "new save Stock with 3 trees; legacy Order -> Stock on rejoin; final order instant -> Done"
	end)
end
