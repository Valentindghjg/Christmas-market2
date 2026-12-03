--!strict
-- Playtest step 71 (full mode): the Advent calendar (CM2-A1, docs/plans/CM2-A1.md). Installed
-- by RunPlaytest.execute after Steps/Supplier. Drives the real player R through Advent.Open with
-- the calendar's time set by `adventNow` (the business clock is untouched) and the opened doors
-- set by `adventSet`; every reward comes from GameConfig.Advent on the server.
-- Step details:
-- Customers stay paused after the step: 02 pauses them for the run, 23 CLEANUP unpauses them (CM2-LEAK22).
-- CM2-A1, CM2-ADVRULES (only today's door; missed doors lapse; Limited decor on Advent Sundays):
-- `71 ADVENT_CALENDAR` (needs 03): (1) customers paused, the mask cleared, Dec 3 12:00 UTC:
-- `AdventPhase` Open, `AdventToday` 3, `AdventOpened` 0, `AdventClaimable` 1. (2) door 4 is
-- `DoorLocked` and door 1 `DoorMissed`, cash unchanged both times; door 3 pays +$750 and +0
-- reputation; `AdventOpened` 4, claimable 0; door 3 again is `AlreadyClaimed`. (3) Dec 6 12:00:
-- claimable 1; doors 4 and 5 are `DoorMissed`; door 6 pays +$3000, +250 reputation and one
-- `AdventStarLantern` in `decorInventory`. (4) after `flush` and `rejoin` cash, reputation and the
-- lantern count are equal; Dec 6 again shows `AdventOpened` 36 and door 3 is `AlreadyClaimed`.
-- (5) on a fresh save "Playtest Advent" door 6 is `AlreadyClaimed` with cash unchanged; on Dec 4
-- door 4 gives Cash Rush >= 890 s; back on save A door 4 is `AlreadyClaimed`; the save is deleted.
-- (6) Dec 13 12:00: door 13 pays +$4000, +350 reputation and one `AdventSnowman` in
-- `decorInventory`. (8) Dec 8 with `adventFirstDay` 6: `AdventFirstDay` 6, door 5 `DoorMissed`
-- with cash unchanged; cleared → `AdventFirstDay` an integer 0..24 (CM2-ADVNEW). (7) Dec 25:
-- `Ended`, claimable 0, door 5 `CalendarClosed`. The overrides and the mask are always cleared afterwards.
return function(ctx: any)
	local HttpService = ctx.HttpService
	local R = ctx.R
	local act = ctx.act
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local deleteLeftover = ctx.deleteLeftover
	local playSave = ctx.playSave
	local realPlayer = ctx.realPlayer
	local rejoin = ctx.rejoin
	local saveActOk = ctx.saveActOk
	local snap = ctx.snap

	local SAVE_ADVENT = "Playtest Advent"
	local DAY_SECONDS = 86400
	-- 2026-12-03 12:00 UTC (AdventCalendar.utcTime(2026, 12, 3, 12)).
	local DEC_3_NOON = 1796299200
	local DEC_6_NOON = DEC_3_NOON + 3 * DAY_SECONDS
	-- 2026-12-25 00:00 UTC.
	local DEC_25 = 1798156800

	local function attribute(name: string): any
		return realPlayer():GetAttribute(name)
	end

	local function codeOf(response: any): string
		return tostring(type(response) == "table" and response.errorCode or response)
	end

	local function openDoor(door: number): any
		return act(R.userId, "Advent.Open", { door = door }, "a1_" .. HttpService:GenerateGUID(false))
	end

	local function openDoorOk(door: number): any
		local response = openDoor(door)
		check(
			type(response) == "table" and response.ok == true,
			string.format("door %d failed: %s", door, codeOf(response))
		)
		return response.data
	end

	local function refused(door: number, expected: string)
		local code = codeOf(openDoor(door))
		check(code == expected, string.format("door %d returned %s, expected %s", door, code, expected))
	end

	local function adventNow(at: number)
		check(call("adventNow", { at = at }) == true, "adventNow did not apply")
	end

	local function expectAttributes(phase: string, today: number?, opened: number?, claimable: number?)
		local text = string.format(
			"Advent attributes %s/%s/%s/%s",
			tostring(attribute("AdventPhase")),
			tostring(attribute("AdventToday")),
			tostring(attribute("AdventOpened")),
			tostring(attribute("AdventClaimable"))
		)
		check(attribute("AdventPhase") == phase, text)
		check(today == nil or attribute("AdventToday") == today, text)
		check(opened == nil or attribute("AdventOpened") == opened, text)
		check(claimable == nil or attribute("AdventClaimable") == claimable, text)
	end

	local function money(): (number, number)
		local snapshot = snap(R.userId)
		return snapshot.cash, snapshot.reputation
	end

	local function lanterns(): number
		local inventory = snap(R.userId).decorInventory
		return if type(inventory) == "table" then inventory.AdventStarLantern or 0 else 0
	end

	local function snowmen(): number
		local inventory = snap(R.userId).decorInventory
		return if type(inventory) == "table" then inventory.AdventSnowman or 0 else 0
	end

	local function body(): string
		-- (1) Dec 3 with nothing opened: only today's door waits.
		call("pauseCustomers", true)
		check(call("adventSet", { userId = R.userId, clear = true }) == true, "adventSet clear did not write")
		adventNow(DEC_3_NOON)
		expectAttributes("Open", 3, 0, 1)

		-- (2) a future door is locked, a past door is missed; door 3 pays once.
		local cash, reputation = money()
		refused(4, "DoorLocked")
		check(money() == cash, "cash moved on a locked door")
		refused(1, "DoorMissed")
		check(money() == cash, "cash moved on a missed door")
		openDoorOk(3)
		local cashAfter, reputationAfter = money()
		check(cashAfter == cash + 750, string.format("door 3 cash +%d, expected +750", cashAfter - cash))
		check(
			reputationAfter == reputation,
			string.format("door 3 reputation +%d, expected +0", reputationAfter - reputation)
		)
		expectAttributes("Open", 3, 4, 0)
		refused(3, "AlreadyClaimed")

		-- (3) Dec 6: doors 4 and 5 lapsed; the first Advent Sunday door.
		adventNow(DEC_6_NOON)
		expectAttributes("Open", 6, nil, 1)
		refused(4, "DoorMissed")
		refused(5, "DoorMissed")
		cash, reputation = money()
		local lanternsBefore = lanterns()
		openDoorOk(6)
		cashAfter, reputationAfter = money()
		check(cashAfter == cash + 3000, string.format("door 6 cash +%d, expected +3000", cashAfter - cash))
		check(
			reputationAfter == reputation + 250,
			string.format("door 6 reputation +%d, expected +250", reputationAfter - reputation)
		)
		check(lanterns() == lanternsBefore + 1, string.format("star lanterns %d after door 6", lanterns()))

		-- (4) the doors, money and decor survive a rejoin.
		local lanternsKept = lanterns()
		call("flush", nil)
		rejoin(R.userId)
		local cashKept, reputationKept = money()
		check(cashKept == cashAfter, string.format("cash %d after rejoin, expected %d", cashKept, cashAfter))
		check(
			reputationKept == reputationAfter,
			string.format("reputation %d after rejoin, expected %d", reputationKept, reputationAfter)
		)
		check(lanterns() == lanternsKept, "decor count changed across the rejoin")
		adventNow(DEC_6_NOON)
		expectAttributes("Open", 6, 36, nil)
		refused(3, "AlreadyClaimed")

		-- (5) once per player across saves.
		deleteLeftover(SAVE_ADVENT)
		local saveId = saveActOk("Save.Create", { name = SAVE_ADVENT }).saveId
		playSave(saveId)
		local freshCash = money()
		refused(6, "AlreadyClaimed")
		check(money() == freshCash, "cash moved on a door opened in another save")
		adventNow(DEC_3_NOON + DAY_SECONDS)
		openDoorOk(4)
		local boost = snap(R.userId).purchases.boosts.CashX2
		check(boost >= 890, string.format("Cash Rush %s s after door 4, expected >= 890", tostring(boost)))
		playSave(ctx.saveA)
		refused(4, "AlreadyClaimed")
		saveActOk("Save.Delete", { saveId = saveId, confirmName = SAVE_ADVENT })

		-- (6) Dec 13: the second Advent Sunday door gives Limited decor.
		adventNow(DEC_6_NOON + 7 * DAY_SECONDS)
		cash, reputation = money()
		local snowmenBefore = snowmen()
		openDoorOk(13)
		cashAfter, reputationAfter = money()
		check(cashAfter == cash + 4000, string.format("door 13 cash +%d, expected +4000", cashAfter - cash))
		check(
			reputationAfter == reputation + 350,
			string.format("door 13 reputation +%d, expected +350", reputationAfter - reputation)
		)
		check(snowmen() == snowmenBefore + 1, string.format("snowmen %d after door 13", snowmen()))

		-- (8) CM2-ADVNEW: a new player's first day is display only; Advent.Open is unchanged.
		check(call("adventFirstDay", { day = 6 }) == true, "adventFirstDay did not apply")
		adventNow(DEC_6_NOON + 2 * DAY_SECONDS)
		check(attribute("AdventFirstDay") == 6, "AdventFirstDay " .. tostring(attribute("AdventFirstDay")))
		cash = money()
		refused(5, "DoorMissed")
		check(money() == cash, "cash moved on a door before the first day")
		check(call("adventFirstDay", { clear = true }) == true, "adventFirstDay clear did not apply")
		local firstDay = attribute("AdventFirstDay")
		check(
			type(firstDay) == "number" and firstDay == math.floor(firstDay) and firstDay >= 0 and firstDay <= 24,
			"AdventFirstDay after clear: " .. tostring(firstDay)
		)

		-- (7) after Dec 24 the calendar is closed.
		adventNow(DEC_25)
		expectAttributes("Ended", 0, nil, 0)
		refused(5, "CalendarClosed")
		return "door 3 only on Dec 3, past doors missed, door 6 and 13 Sunday rewards, kept after rejoin, "
			.. "once across saves, closed on Dec 25, new-player doors display only"
	end

	addStep("71", "ADVENT_CALENDAR", { "03" }, function()
		local ok, result = pcall(body)
		pcall(call, "adventNow", { clear = true })
		pcall(call, "adventFirstDay", { clear = true })
		pcall(call, "adventSet", { userId = R.userId, clear = true })
		if not ok then
			error(result, 0)
		end
		return result
	end)
end
