--!strict
-- Playtest step 90 (full mode): the HUD goal ladder (CM2-ONB4, docs/plans/CM2-ONB4.md). Installed
-- by RunPlaytest.execute right before Steps/Exploit. A fresh save shows goal 1 (sell 2 trees);
-- the player stocks the starter trees and serves two customers, then collects $150 once with
-- Goal.Claim within 300 s of Save.Create; replay, stale and early claims are refused and the
-- collected step survives a rejoin. The client card is read by the playtester through
-- StudioUiHook "goalcard" (client side, outside this server runner): with the ServerStorage
-- attribute PlaytestHoldGoalCard set, the step holds the live state after the rejoin and sets
-- PlaytestGoalCardReady until the playtester sets PlaytestGoalCardRead (Amendment 1).
-- Run as { mode = "full", only = { "90" } } (600 s budget), never in smoke.
local ServerStorage = game:GetService("ServerStorage")

return function(ctx: any)
	local HttpService = ctx.HttpService
	local R = ctx.R
	local act = ctx.act
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local deleteLeftover = ctx.deleteLeftover
	local findOrder = ctx.findOrder
	local heldByR = ctx.heldByR
	local net = ctx.net
	local npcSnapshot = ctx.npcSnapshot
	local orderPart = ctx.orderPart
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local playSave = ctx.playSave
	local poll = ctx.poll
	local prompt = ctx.prompt
	local rejoin = ctx.rejoin
	local saveActOk = ctx.saveActOk
	local serveCounter = ctx.serveCounter
	local snap = ctx.snap
	local teleport = ctx.teleport
	local withNpcCleanup = ctx.withNpcCleanup

	local LIMIT = 300 -- acceptance (b): goal 1 collected within 300 s of Save.Create

	local function requestId(): string
		return "onb4_" .. HttpService:GenerateGUID(false)
	end

	local function codeOf(response: any): string
		return tostring(type(response) == "table" and response.errorCode or response)
	end

	local function goalOf(): any
		local response = act(R.userId, "Company.GetSummary", {}, requestId())
		check(type(response) == "table" and response.ok == true, "Company.GetSummary failed: " .. codeOf(response))
		return response.data.goal
	end

	local function claim(step: number, id: string): any
		return act(R.userId, "Goal.Claim", { step = step }, id)
	end

	local function checkingOut(): boolean
		for _, entry in npcSnapshot().visits do
			if entry.plotId == R.plotId and entry.loadTest ~= true and entry.state == "CheckingOut" then
				return true
			end
		end
		return false
	end

	-- Amendment 1: carries, nets and loads the tree of the sale just made, so the buyer's car
	-- frees the save's only parking space for the next customer.
	local function deliver(before: any)
		local known: { [number]: boolean } = {}
		for _, order in before.customerOrders do
			known[order.orderNumber] = true
		end
		local number: number? = nil
		for _, order in snap(R.userId).customerOrders do
			if not known[order.orderNumber] then
				number = order.orderNumber
			end
		end
		check(number ~= nil, "no new customer order after the counter sale")
		local n = number :: number
		-- CM2-CHECKOUTCARRY: the checkout may already have put the tree in R's hands.
		if not heldByR(n) then
			local ready = poll(function()
				return orderPart(R.plotId, "PickupTree_" .. n) ~= nil
			end, 3)
			check(ready, string.format("PickupTree_%d missing after the sale", n))
			teleport(orderPart(R.plotId, "PickupTree_" .. n))
			prompt("carry", n)
		end
		net(n)
		teleport(orderPart(R.plotId, "CustomerCar_" .. n))
		prompt("load", n)
		check(findOrder(snap(R.userId), n) == nil, "order " .. n .. " still open after loading")
	end

	local function goalFlow(): string
		-- 1. A fresh save shows goal 1; an early claim is refused.
		deleteLeftover(ctx.SAVE_T)
		call("tutorialOffer", { userId = R.userId, offered = false })
		local saveId = saveActOk("Save.Create", { name = ctx.SAVE_T }).saveId
		playSave(saveId)
		local t0 = os.clock()
		local goal = goalOf()
		check(
			type(goal) == "table"
				and goal.step == 1
				and goal.kind == "SellTrees"
				and goal.have == 0
				and goal.target == 2,
			string.format(
				"fresh goal %s %s %s/%s",
				tostring(goal and goal.step),
				tostring(goal and goal.kind),
				tostring(goal and goal.have),
				tostring(goal and goal.target)
			)
		)
		local cash = snap(R.userId).cash
		local early = claim(1, requestId())
		check(codeOf(early) == "GoalNotReady", "early claim: " .. codeOf(early))
		check(snap(R.userId).cash == cash, "cash moved on the early claim")

		-- 2. Stock the three starter trees and serve until two sales.
		for _ = 1, 3 do
			placeOne(R.userId, 1)
		end
		while snap(R.userId).sales < 2 do
			local remaining = LIMIT - (os.clock() - t0)
			check(remaining > 0, string.format("only %d sales after %d s", snap(R.userId).sales, LIMIT))
			check(
				poll(checkingOut, remaining),
				string.format("no CheckingOut customer, %d sales after %d s", snap(R.userId).sales, LIMIT)
			)
			local before = snap(R.userId)
			local served = serveCounter()
			check(served == "served", "counter checkout returned " .. served)
			deliver(before)
		end
		orderTrees(R.userId, 1)

		-- 3. The goal is complete; one claim pays $150 within the limit.
		goal = goalOf()
		check(type(goal) == "table" and goal.complete == true, "goal 1 not complete after 2 sales")
		cash = snap(R.userId).cash
		local idA = requestId()
		local paid = claim(1, idA)
		check(type(paid) == "table" and paid.ok == true, "Goal.Claim failed: " .. codeOf(paid))
		check(paid.data.cash == 150, "claim data.cash " .. tostring(paid.data.cash))
		local afterCash = snap(R.userId).cash
		check(afterCash == cash + 150, string.format("cash +%s, expected +150", tostring(afterCash - cash)))
		local elapsed = os.clock() - t0
		check(elapsed <= LIMIT, string.format("goal 1 collected after %.0f s, limit %d s", elapsed, LIMIT))

		-- 4. Replay, stale and early claims pay nothing.
		local replay = claim(1, idA)
		check(codeOf(replay) == "DuplicateRequest", "replay: " .. codeOf(replay))
		local stale = claim(1, requestId())
		check(codeOf(stale) == "GoalStale", "new id for step 1: " .. codeOf(stale))
		local ahead = claim(2, requestId())
		check(codeOf(ahead) == "GoalNotReady", "step 2: " .. codeOf(ahead))
		check(snap(R.userId).cash == afterCash, "cash moved on a refused claim")

		-- 5. The collected step survives a rejoin.
		call("flush", nil)
		rejoin(R.userId)
		local after = snap(R.userId)
		check(
			type(after.onboarding) == "table" and after.onboarding.goalStep == 1,
			"goalStep after rejoin " .. tostring(type(after.onboarding) == "table" and after.onboarding.goalStep)
		)
		check(after.cash == afterCash, string.format("cash %s after rejoin, was %s", tostring(after.cash), afterCash))
		goal = goalOf()
		check(
			type(goal) == "table" and goal.step == 2 and goal.kind == "ParkingTier",
			"goal after rejoin " .. tostring(goal and goal.step) .. " " .. tostring(goal and goal.kind)
		)
		local detail = string.format("goal 1 collected after %.0f s; replay, stale and rejoin hold", elapsed)

		-- 6. Optional hold for the playtester's client reading of the live card.
		if ServerStorage:GetAttribute("PlaytestHoldGoalCard") == true then
			ServerStorage:SetAttribute("PlaytestGoalCardReady", true)
			local read = poll(function()
				return ServerStorage:GetAttribute("PlaytestGoalCardRead") == true
			end, 180)
			ServerStorage:SetAttribute("PlaytestGoalCardReady", nil)
			ServerStorage:SetAttribute("PlaytestGoalCardRead", nil)
			if not read then
				detail ..= " goalcard not read"
			end
		end
		return detail
	end

	addStep(
		"90",
		"GOAL_LADDER",
		{ "03" },
		withNpcCleanup(function()
			local paused = call("customersPaused") == true
			call("pauseCustomers", false)
			local ok, detail = pcall(goalFlow)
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
