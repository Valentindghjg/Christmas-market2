--!strict
-- Playtest step 85 (full mode): the hands-on first session (CM2-ONB3, docs/plans/CM2-ONB3.md).
-- Installed by RunPlaytest.execute right after Steps/Funnel. A fresh save starts with the
-- starter trees in bay 1 and one live customer waits at the lot until a tree is displayed;
-- the player places a tree, serves the counter, and the first supplier order arrives at once.
local Players = game:GetService("Players")

return function(ctx: any)
	local GameConfig = ctx.GameConfig
	local R = ctx.R
	local addStep = ctx.addStep
	local awaitDelivery = ctx.awaitDelivery
	local call = ctx.call
	local check = ctx.check
	local deleteLeftover = ctx.deleteLeftover
	local npcSnapshot = ctx.npcSnapshot
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local playSave = ctx.playSave
	local poll = ctx.poll
	local rejoin = ctx.rejoin
	local saveActOk = ctx.saveActOk
	local serveCounter = ctx.serveCounter
	local snap = ctx.snap
	local withNpcCleanup = ctx.withNpcCleanup

	local function visitsOnPlot(): { any }
		local visits = {}
		for _, entry in npcSnapshot().visits do
			if entry.plotId == R.plotId and entry.loadTest ~= true then
				table.insert(visits, entry)
			end
		end
		return visits
	end

	local function visitById(visitId: string): any
		for _, entry in npcSnapshot().visits do
			if entry.visitId == visitId then
				return entry
			end
		end
		return nil
	end

	local function stateOf(visitId: string): string?
		local entry = visitById(visitId)
		return if entry then entry.state else nil
	end

	local function stepOf(): string?
		local tutorial = snap(R.userId).tutorial
		return if type(tutorial) == "table" then tutorial.step else nil
	end

	local function firstCustomerFlow(): string
		-- 1. A fresh tutorial save with the starter trees.
		deleteLeftover(ctx.SAVE_T)
		call("tutorialOffer", { userId = R.userId, offered = false })
		local saveId = saveActOk("Save.Create", { name = ctx.SAVE_T }).saveId
		playSave(saveId)
		check(stepOf() == "Stock", "new save tutorial step " .. tostring(stepOf()) .. ", expected Stock") -- CM2-TUTDROP

		-- 2. Within 45 s (pass 5 s + car 2.5 s + WalkingIn leg up to 20 s) one customer waits at the lot.
		local visitId: string? = nil
		local waiting = poll(function()
			for _, entry in visitsOnPlot() do
				if entry.state == "WaitingForStock" then
					visitId = entry.visitId
					return true
				end
			end
			return false
		end, 45)
		check(waiting and visitId ~= nil, "no customer WaitingForStock on the plot within 45 s")
		local id = visitId :: string

		-- 3. 15 s later it is still the only one.
		task.wait(15)
		local onPlot = visitsOnPlot()
		check(#onPlot == 1, string.format("%d customers on the plot while the first one waits", #onPlot))
		check(onPlot[1].visitId == id, "the waiting customer was replaced by " .. tostring(onPlot[1].visitId))

		-- 4. A displayed tree ends the wait.
		placeOne(R.userId, 1)
		local left = poll(function()
			return stateOf(id) ~= "WaitingForStock"
		end, 5)
		check(left, "the customer still WaitingForStock 5 s after a tree was placed")
		check(stepOf() == "Checkout", "after stocking: tutorial step " .. tostring(stepOf()))

		-- 5. It buys at the counter.
		local player = Players:GetPlayerByUserId(R.userId)
		check(player ~= nil, "the test player is gone")
		local atBefore = (player :: Player):GetAttribute("FirstSaleAt")
		local limit = 120 + GameConfig.Customers.Npc.BrowseMaxSeconds
		local atCounter = poll(function()
			return stateOf(id) == "CheckingOut"
		end, limit)
		check(atCounter, string.format("the waiting customer was not CheckingOut within %d s", limit))
		local served = serveCounter()
		check(served == "served", "counter checkout returned " .. served)
		check(stepOf() == "Net", "after the sale: tutorial step " .. tostring(stepOf()))
		-- CM2-ONB3B: the save's first sale sets the first-sale attributes (amount first, then the trigger).
		local fired = poll(function()
			local at = (player :: Player):GetAttribute("FirstSaleAt")
			return type(at) == "number" and at ~= atBefore
		end, 2)
		check(fired, "FirstSaleAt not set within 2 s of the first sale")
		local firstSaleAt = (player :: Player):GetAttribute("FirstSaleAt")
		local firstSaleAmount = (player :: Player):GetAttribute("FirstSaleAmount")
		check(
			type(firstSaleAmount) == "number" and firstSaleAmount > 0,
			"FirstSaleAmount " .. tostring(firstSaleAmount) .. ", expected > 0"
		)

		-- 6. The first supplier order arrives at once; the tutorial stays on Net (CM2-TUT5).
		local data = orderTrees(R.userId, 1)
		check(data.dueIn == 0, "first order dueIn " .. tostring(data.dueIn) .. ", expected 0")
		for _, order in snap(R.userId).pendingOrders do
			if order.orderId == data.orderId then
				check(
					order.dueAt == order.createdAt,
					string.format(
						"first order dueAt %s, createdAt %s",
						tostring(order.dueAt),
						tostring(order.createdAt)
					)
				)
			end
		end
		check(stepOf() == "Net", "after the order: tutorial step " .. tostring(stepOf()))
		awaitDelivery(R.userId, data.orderId)

		-- 7. A rejoin grants nothing more.
		local before = snap(R.userId).storedTotal
		rejoin(R.userId)
		local after = snap(R.userId)
		check(
			after.storedTotal == before,
			string.format("storedTotal %s after rejoin, was %s", tostring(after.storedTotal), tostring(before))
		)
		check(
			type(after.onboarding) == "table" and after.onboarding.starterGranted == true,
			"starterGranted is not true after rejoin"
		)
		check(
			(player :: Player):GetAttribute("FirstSaleAt") == firstSaleAt,
			"FirstSaleAt changed after the rejoin: " .. tostring((player :: Player):GetAttribute("FirstSaleAt"))
		)
		return "first customer waited, bought after stocking; first order instant; no grant on rejoin"
	end

	addStep(
		"85",
		"ONB3_FIRST_CUSTOMER",
		{ "03" },
		withNpcCleanup(function()
			local paused = call("customersPaused") == true
			call("pauseCustomers", false)
			local ok, detail = pcall(firstCustomerFlow)
			call("pauseCustomers", paused)
			playSave(ctx.saveA)
			deleteLeftover(ctx.SAVE_T)
			if not ok then
				error(detail, 0)
			end
			return detail
		end)
	)
end
