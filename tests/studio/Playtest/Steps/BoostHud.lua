--!strict
-- Playtest step 114 (full mode): the Cash Rush HUD chip (CM2-BOOSTHUD, docs/plans/CM2-BOOSTHUD.md "Playtest").
-- Installed by RunPlaytest.execute after Steps/Rebirth (113 is FIXTURE_MOVE on wip/CM2-LAYOUTFREE-b).
-- `114 BOOST_HUD` (needs 03; R = the real player): (1) `shopSetBoost {R, 65}`: within 3 s the player attribute
-- CashRushLeft is in 60..65. (2) After 6 s it is at least 5 lower and still above 0. (3) `shopSetBoost {R, 4}`:
-- within 8 s CashRushLeft is 0. (4) Cleanup, also on failure: `shopSetBoost {R, 0}`.
-- Client checks (MCP or by eye; the server cannot see client-made GUI): during (2)
-- PlayerGui.ChristmasMarketUI.BoostChip_CashX2 is Visible, its Name reads "x2 Cash" and its Timer shows "01:0x"
-- counting down each second; after (3) the chip is not Visible. Owner look-check at >= 720 px and on the phone
-- emulator 666x374: sharp icon, no overlap, the chip hides on a sign tap.
return function(ctx: any)
	local R = ctx.R
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local poll = ctx.poll
	local realPlayer = ctx.realPlayer

	local ATTRIBUTE = "CashRushLeft"
	local SHOW_WAIT = 3
	local TICK_WAIT = 6
	local END_WAIT = 8

	local function left(): number?
		local value = realPlayer():GetAttribute(ATTRIBUTE)
		return if type(value) == "number" then value else nil
	end

	local function boostStep(): string
		-- (1) A grant shows within the refresh second.
		call("shopSetBoost", { userId = R.userId, seconds = 65 })
		check(
			poll(function()
				local value = left()
				return value ~= nil and value >= 60 and value <= 65
			end, SHOW_WAIT),
			string.format("%s not in 60..65 within %d s: %s", ATTRIBUTE, SHOW_WAIT, tostring(left()))
		)
		local first = left() :: number

		-- (2) It counts down with the server tick.
		task.wait(TICK_WAIT)
		local second = left()
		check(
			second ~= nil and second <= first - 5 and second > 0,
			string.format("%s after %d s: %s (was %d)", ATTRIBUTE, TICK_WAIT, tostring(second), first)
		)

		-- (3) It ends at 0.
		call("shopSetBoost", { userId = R.userId, seconds = 4 })
		check(
			poll(function()
				return left() == 0
			end, END_WAIT),
			string.format("%s not 0 within %d s: %s", ATTRIBUTE, END_WAIT, tostring(left()))
		)
		return string.format("%s %d -> %d -> 0", ATTRIBUTE, first, second :: number)
	end

	addStep("114", "BOOST_HUD", { "03" }, function(): string
		local ok, result = pcall(boostStep)
		-- (4) Cleanup, also on failure.
		pcall(call, "shopSetBoost", { userId = R.userId, seconds = 0 })
		if not ok then
			error(result, 0)
		end
		return result
	end)
end
