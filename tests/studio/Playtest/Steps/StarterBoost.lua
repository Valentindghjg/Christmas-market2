--!strict
-- Playtest step 119 (full mode): the starter Cash Rush (CM2-STARTERBOOST, docs/plans/CM2-STARTERBOOST.md
-- "Playtest" and Amendment 1). Installed by RunPlaytest.execute as the last step file.
-- `119 STARTER_BOOST` (needs 03; R = the real player on his own save): (1) `shopSetBoost {R, 0}`,
-- `starterBoostSet {R}` writes; `starterBoostTry` grants; within 3 s CashRushLeft and the save's
-- `boosts.CashX2` are in 1795..1800. (2) A second try is `AlreadyGranted`, CashX2 <= 1800. (3) Guard
-- cleared, CashX2 at BoostCapSeconds - 1000: `BoostFull`, CashX2 in 20595..20600; at 0 the next try
-- grants (the guard was not used up). (4) Guard cleared, CashX2 0, `rejoin`: within 10 s CashRushLeft
-- is in 1790..1800 (the activation hook granted); a try is then `AlreadyGranted`. (4b) The same with
-- the welcome gift in its window: the chip within 10 s. (5) Cleanup, also on failure: CashX2 0, the
-- guard set to now (later rejoins in the run never grant), the first-join override cleared.
-- Client checks (MCP or by eye): after (4) the toast "Double cash for 30 minutes!" once and
-- BoostChip_CashX2 visible with "30:00"/"29:5x"; after (4b) the snowman toast first, the chip at
-- once, the boost toast only after the snowman toast is gone (~3.5 s), never both at once. F9: no
-- errors from StarterBoostService.
-- 119b ends with withNpcCleanup: its open orders expire before 22 (CM2-LEAK22).
return function(ctx: any)
	local R = ctx.R
	local ReplicatedStorage = ctx.ReplicatedStorage
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local poll = ctx.poll
	local realPlayer = ctx.realPlayer
	local rejoin = ctx.rejoin
	local snap = ctx.snap

	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig")) :: any
	local ShopConfig = require(Shared:WaitForChild("ShopConfig")) :: any

	local CAP = ShopConfig.BoostCapSeconds
	local SHOW_WAIT = 3
	local REJOIN_WAIT = 10
	local TOAST_WATCH = 5

	local function left(): number?
		local value = realPlayer():GetAttribute("CashRushLeft")
		return if type(value) == "number" then value else nil
	end

	local function rush(): number
		return snap(R.userId).purchases.boosts.CashX2
	end

	local function setBoost(seconds: number)
		call("shopSetBoost", { userId = R.userId, seconds = seconds })
	end

	local function clearGuard()
		check(call("starterBoostSet", { userId = R.userId }) == true, "starterBoostSet did not write")
	end

	local function try(): (any, string)
		local result = call("starterBoostTry", { userId = R.userId })
		local granted = type(result) == "table" and result.granted
		local code = type(result) == "table" and tostring(result.code) or tostring(result)
		return granted, code
	end

	local function expectGranted(label: string)
		local granted, code = try()
		check(granted == true, string.format("%s: starterBoostTry returned %s/%s", label, tostring(granted), code))
	end

	local function expectRefused(label: string, expected: string)
		local granted, code = try()
		check(
			granted == false and code == expected,
			string.format(
				"%s: starterBoostTry returned %s/%s, expected false/%s",
				label,
				tostring(granted),
				code,
				expected
			)
		)
	end

	local function leftWithin(low: number, high: number, seconds: number, label: string)
		check(
			poll(function()
				local value = left()
				return value ~= nil and value >= low and value <= high
			end, seconds),
			string.format("%s: CashRushLeft not in %d..%d within %d s: %s", label, low, high, seconds, tostring(left()))
		)
	end

	local function body(): string
		-- (1) One grant: the chip value and the save both carry 30 minutes.
		setBoost(0)
		clearGuard()
		expectGranted("(1)")
		leftWithin(1795, 1800, SHOW_WAIT, "(1)")
		local granted = rush()
		check(granted >= 1795 and granted <= 1800, string.format("(1) CashX2 %d, expected 1795..1800", granted))

		-- (2) Once per player.
		expectRefused("(2)", "AlreadyGranted")
		check(rush() <= 1800, string.format("(2) CashX2 %d after a second try", rush()))

		-- (3) No room under the cap: refused before the guard, so a later try still grants.
		clearGuard()
		setBoost(CAP - 1000)
		expectRefused("(3)", "BoostFull")
		local full = rush()
		check(full >= CAP - 1005 and full <= CAP - 1000, string.format("(3) CashX2 %d after BoostFull", full))
		setBoost(0)
		expectGranted("(3)")

		-- (4) The save activation grants by itself.
		setBoost(0)
		clearGuard()
		call("flush", nil)
		rejoin(R.userId)
		leftWithin(1790, 1800, REJOIN_WAIT, "(4)")
		expectRefused("(4)", "AlreadyGranted")

		-- (4b) With the welcome gift in the same activation: the boost toast waits (by eye).
		check(
			call("welcomeGiftFirstJoin", { at = GameConfig.WelcomeGift.StartUtc }) == true,
			"(4b) welcomeGiftFirstJoin did not apply"
		)
		check(call("welcomeGiftClear", { userId = R.userId }) == true, "(4b) welcomeGiftClear did not write")
		clearGuard()
		setBoost(0)
		call("flush", nil)
		rejoin(R.userId)
		leftWithin(1790, 1800, REJOIN_WAIT, "(4b)")
		task.wait(TOAST_WATCH)
		return "granted 1800 once, AlreadyGranted, BoostFull kept the guard, activation grant, "
			.. "gift + boost activation (toasts by eye)"
	end

	addStep("119", "STARTER_BOOST", { "03" }, function(): string
		local ok, result = pcall(body)
		-- (5) Cleanup, also on failure.
		pcall(setBoost, 0)
		pcall(call, "starterBoostSet", { userId = R.userId, at = os.time() })
		pcall(call, "welcomeGiftFirstJoin", { clear = true })
		if not ok then
			error(result, 0)
		end
		return result
	end)

	-- CM2-STARTERBOOST B (Amendment 2) -------------------------------------------------------------
	-- `119b NEWCOMER_X2` (needs 119; R on his own save): (1) CashX2 0, `newcomerSet {R, 0}`:
	-- `newcomerState` on within 6 s; one sale pays 2 x its price. (2) CashX2 1800: one sale pays
	-- 4 x. (3) CashX2 0, `newcomerSet {R, 590}`: within 12 s `newcomerState` is off with counted
	-- 600; one sale pays 1 x. (4) Cleanup, also on failure: `newcomerSet {R}` (nil), CashX2 0.
	-- Amendment 4: part (1) records R's cached legacyState in a NOTE line; `newcomerSet` also sets
	-- (and the nil cleanup clears) the test override that arms a legacy profile.
	-- By eye: nothing visible changes (no chip, no toast).
	local actOk = ctx.actOk
	local advance = ctx.advance
	local awaitDelivery = ctx.awaitDelivery
	local emit = ctx.emit
	local invoke = ctx.invoke
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local visit = ctx.visit
	local DELIVERY_WAIT = ctx.DELIVERY_WAIT

	local NEWCOMER_ON_WAIT = 6
	local NEWCOMER_END_WAIT = 12

	local function newcomerState(): any
		local state = call("newcomerState", { userId = R.userId })
		check(type(state) == "table", "newcomerState returned " .. tostring(state))
		return state
	end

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

	local function orderRow(orderNumber: any): any
		local summary = invoke("customerOrders", R.userId)
		check(type(summary) == "table" and type(summary.orders) == "table", "customerOrders returned no summary")
		for _, entry in summary.orders do
			if entry.orderNumber == orderNumber then
				return entry
			end
		end
		return nil
	end

	-- One sale; checks the cash it paid against `times` x its price.
	local function saleTimes(label: string, times: number)
		placeTree()
		local before = snap(R.userId).cash
		local orderNumber = visit(R.userId, 8)
		local delta = snap(R.userId).cash - before
		local row = orderRow(orderNumber)
		check(row ~= nil and type(row.salePrice) == "number", label .. ": no order row for #" .. tostring(orderNumber))
		check(
			delta == times * row.salePrice,
			string.format("%s: sale paid %d, expected %d x %d", label, delta, times, row.salePrice)
		)
	end

	local function newcomerBody(): string
		local tutorial = snap(R.userId).tutorial
		if type(tutorial) ~= "table" or tutorial.step ~= "Done" then
			actOk(R.userId, "Tutorial.Skip", {})
		end
		call("trafficMode", { mode = "direct" })

		-- (1) A newcomer's sale pays x2.
		setBoost(0)
		check(call("newcomerSet", { userId = R.userId, seconds = 0 }) == true, "(1) newcomerSet did not write")
		emit("NOTE 119b (1) legacy " .. tostring(newcomerState().legacy))
		check(
			poll(function()
				return newcomerState().on == true
			end, NEWCOMER_ON_WAIT),
			string.format("(1) newcomer x2 not on within %d s", NEWCOMER_ON_WAIT)
		)
		saleTimes("(1)", 2)

		-- (2) With Cash Rush: x4.
		setBoost(1800)
		saleTimes("(2)", 4)

		-- (3) The x2 ends at 600 s of play.
		setBoost(0)
		check(call("newcomerSet", { userId = R.userId, seconds = 590 }) == true, "(3) newcomerSet did not write")
		check(
			poll(function()
				local state = newcomerState()
				return state.on == false and state.counted == 600
			end, NEWCOMER_END_WAIT),
			string.format("(3) newcomer x2 not off at 600 within %d s", NEWCOMER_END_WAIT)
		)
		saleTimes("(3)", 1)
		return "newcomer sale x2, with Cash Rush x4, off at 600 s x1"
	end

	addStep(
		"119b",
		"NEWCOMER_X2",
		{ "119" },
		ctx.withNpcCleanup(function(): string
			local ok, result = pcall(newcomerBody)
			-- (4) Cleanup, also on failure.
			pcall(call, "newcomerSet", { userId = R.userId })
			pcall(setBoost, 0)
			if not ok then
				error(result, 0)
			end
			return result
		end)
	)
end
