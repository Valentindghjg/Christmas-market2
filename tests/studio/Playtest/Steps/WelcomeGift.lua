--!strict
-- Playtest step 87 (full mode): the welcome gift (CM2-ONB6, docs/plans/CM2-ONB6.md). Installed
-- by RunPlaytest.execute after Steps/Storm. Drives the real player R through the save activation
-- trigger with the first-join time set by `welcomeGiftFirstJoin` (the profile's createdAt is
-- untouched) and the once guard cleared by `welcomeGiftClear`; the gift comes from
-- GameConfig.WelcomeGift on the server.
-- Step details:
-- Customers stay paused after the step: 02 pauses them for the run, 23 CLEANUP unpauses them (CM2-LEAK22).
-- CM2-ONB6: `87 WELCOME_GIFT` (needs 03): (1) guard cleared, first join at the window start
-- 1796587200, `flush` and `rejoin`: within 10 s the active save's `decorInventory.AdventSnowman`
-- is +1 with cash and reputation unchanged. (2) `welcomeGiftTry` is `AlreadyGranted`, the count
-- unchanged. (3) after `flush` and `rejoin` the count is unchanged after 5 s. (4) guard cleared,
-- first join at the window end 1796889600 and at the start - 1 (1796587199): `welcomeGiftTry` is
-- `NotEligible` both times, the count unchanged. The override and the guard are always cleared
-- afterwards.
return function(ctx: any)
	local R = ctx.R
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local poll = ctx.poll
	local rejoin = ctx.rejoin
	local snap = ctx.snap

	-- GameConfig.WelcomeGift.StartUtc / EndUtc (2026-12-06 20:00 and 2026-12-10 08:00 UTC; CM2-ONB6WIN).
	local WINDOW_START = 1796587200
	local WINDOW_END = 1796889600
	local GRANT_SECONDS = 10
	local SETTLE_SECONDS = 5

	local function snowmen(): number
		local inventory = snap(R.userId).decorInventory
		return if type(inventory) == "table" then inventory.AdventSnowman or 0 else 0
	end

	local function money(): (number, number)
		local snapshot = snap(R.userId)
		return snapshot.cash, snapshot.reputation
	end

	local function firstJoin(at: number)
		check(call("welcomeGiftFirstJoin", { at = at }) == true, "welcomeGiftFirstJoin did not apply")
	end

	local function clearGuard()
		check(call("welcomeGiftClear", { userId = R.userId }) == true, "welcomeGiftClear did not write")
	end

	local function tryRefused(expected: string)
		local result = call("welcomeGiftTry", { userId = R.userId })
		local granted = type(result) == "table" and result.granted
		local code = type(result) == "table" and tostring(result.code) or tostring(result)
		check(
			granted == false and code == expected,
			string.format("welcomeGiftTry returned %s/%s, expected false/%s", tostring(granted), code, expected)
		)
	end

	local function body(): string
		-- (1) a first join in the window gets one snowman at the next activation.
		clearGuard()
		firstJoin(WINDOW_START)
		local before = snowmen()
		local cash, reputation = money()
		call("flush", nil)
		rejoin(R.userId)
		local granted = poll(function()
			return snowmen() == before + 1
		end, GRANT_SECONDS)
		check(granted, string.format("snowmen %d after rejoin, expected %d", snowmen(), before + 1))
		local cashAfter, reputationAfter = money()
		check(cashAfter == cash, string.format("cash %d after the gift, expected %d", cashAfter, cash))
		check(
			reputationAfter == reputation,
			string.format("reputation %d after the gift, expected %d", reputationAfter, reputation)
		)

		-- (2) once per player.
		local count = snowmen()
		tryRefused("AlreadyGranted")
		check(snowmen() == count, "snowman count changed on a second try")

		-- (3) a rejoin does not grant again.
		call("flush", nil)
		rejoin(R.userId)
		task.wait(SETTLE_SECONDS)
		check(snowmen() == count, string.format("snowmen %d after the second rejoin, expected %d", snowmen(), count))

		-- (4) the window edges: end exclusive, start - 1 outside.
		clearGuard()
		firstJoin(WINDOW_END)
		tryRefused("NotEligible")
		firstJoin(WINDOW_START - 1)
		tryRefused("NotEligible")
		check(snowmen() == count, "snowman count changed outside the window")
		return "window start +1 snowman at activation, cash/reputation unchanged, AlreadyGranted, "
			.. "kept once across rejoin, end and start-1 NotEligible"
	end

	addStep("87", "WELCOME_GIFT", { "03" }, function()
		local ok, result = pcall(body)
		-- (5) always: the override and the guard are cleared.
		pcall(call, "welcomeGiftFirstJoin", { clear = true })
		pcall(call, "welcomeGiftClear", { userId = R.userId })
		if not ok then
			error(result, 0)
		end
		return result
	end)
end
