--!strict
-- Playtest steps 72, 72b, 72c and 72d (full mode): the event shop (CM2-45, docs/plans/CM2-45.md). Installed by
-- RunPlaytest.execute after Steps/Advent. Drives the real player R through Event.Buy with the
-- event clock set by `eventNow` (the business clock is untouched) and the save's purchases
-- cleared by `eventReset`; price, limit and decor come from EventConfig on the server.
-- Step details:
-- Customers stay paused after the step: 02 pauses them for the run, 23 CLEANUP unpauses them (CM2-LEAK22).
-- CM2-45: `72 EVENT_SHOP` (needs 03): (1) customers paused, purchases cleared, Nov 28 12:00 UTC:
-- `EventId` "", `EventEndsIn` 0, summary `event` nil, Event.Buy `EventClosed` with cash
-- unchanged. (2) Nov 29 12:00: `EventId` "Advent1", `EventEndsIn` 561600; the summary has 4
-- items, CandlelightPack $2000 bought 0 and 3 Robux items ready (CM2-ROBUXID). (3) cash 1999:
-- `InsufficientFunds`; cash 5000: bought, cash 3000, each decor +3; the same request ID is
-- `DuplicateRequest`, a new one `PurchaseLimit`, cash 3000. (4) a Robux item is `InvalidItem`,
-- an extra `price` field `UnexpectedField`. (5) after `flush` and `rejoin` cash, decor and the
-- purchase count are equal. (6) after Jan 31: `EventId` "", summary `event` nil, `EventClosed`, decor
-- unchanged. The event clock override is always cleared afterwards.
-- CM2-45b: `72b ADVENT2_SHOP` (needs 03), waits 11 s first (rate window after 72): (1) customers paused, purchases cleared, Dec 5 12:00 UTC:
-- `EventId` "Advent1", `EventEndsIn` 43200. (2) Dec 6 12:00: `EventId` "Advent2", `EventEndsIn`
-- 561600; the summary has 1 item, FrostPack Cash $2000 bought 0. (3) the Advent1 pack is
-- `EventClosed`, cash unchanged. (4) cash 5000: FrostPack bought, cash 3000, each Frost decor +3,
-- Candle decor unchanged; the same request ID is `DuplicateRequest`, a new one `PurchaseLimit`,
-- cash 3000. (5) after `flush` and `rejoin` cash, decor and `Advent2.FrostPack` 1 are kept.
-- (6) after Jan 31: `EventId` "", summary `event` nil, `EventClosed`, decor unchanged. The event clock
-- override is always cleared afterwards.
-- CM2-45c: `72c ADVENT3_SHOP` (needs 03), waits 11 s first (rate window): (1) customers paused, purchases cleared, Dec 12 12:00 UTC:
-- `EventId` "Advent2", `EventEndsIn` 43200. (2) Dec 16 12:00: "Advent3", 302400; 1 item, FairPack Cash $55000 bought 0.
-- (3) FrostPack `EventClosed`, cash unchanged. (4) cash 58000: FairPack bought, cash 3000, each Fair decor +3, Frost
-- unchanged; replay `DuplicateRequest`, new ID `PurchaseLimit`. (5) kept after `flush` and `rejoin`. (6) Dec 20: "Advent4", FairPack `EventClosed`.
-- CM2-45c: `72d ADVENT4_SHOP` (needs 03), waits 11 s first (rate window): (1) as 72c with Dec 19 12:00: "Advent3", 43200.
-- (2) Dec 23 12:00: "Advent4", 216000; 1 item, ChristmasEvePack Cash $110000 bought 0. (3) FairPack `EventClosed`.
-- (4) cash 111500: bought, cash 1500, each Eve decor +1, Fair unchanged; replay `DuplicateRequest`, new ID `PurchaseLimit`.
-- (5) kept after `flush` and `rejoin`. (6) after Jan 31: `EventId` "", summary `event` nil, `EventClosed`, decor unchanged.
return function(ctx: any)
	local HttpService = ctx.HttpService
	local R = ctx.R
	local act = ctx.act
	local actOk = ctx.actOk
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local rejoin = ctx.rejoin
	local snap = ctx.snap

	-- 2026-11-28 12:00, 2026-11-29 12:00, 2026-12-05 12:00 and 2026-12-06 12:00 UTC.
	local NOV_28_NOON = 1795867200
	local NOV_29_NOON = 1795953600
	local DEC_5_NOON = 1796472000
	local DEC_6_NOON = 1796558400
	local AFTER_EVENTS = 1801353600 -- 2027-01-31 00:00 UTC, after SnowGames (CM2-SEASON2-c)
	-- 2026-12-12 12:00, 2026-12-16 12:00, 2026-12-19 12:00, 2026-12-20 00:00 and 2026-12-23 12:00 UTC.
	local DEC_12_NOON = 1797076800
	local DEC_16_NOON = 1797422400
	local DEC_19_NOON = 1797681600
	local DEC_20 = 1797724800
	local DEC_23_NOON = 1798027200
	local DECOR_IDS = { "CandleArch", "CandleLanternPost", "CandleWreathStand", "CandleMiniFir", "CandleStarSled" }
	local FROST_IDS = { "FrostSnowflakeArch", "FrostIceLantern", "FrostIgloo", "FrostPolarBear", "FrostCrystalFir" }
	local FAIR_IDS =
		{ "MarketGiftPile", "MarketSnowyBench", "MarketFirewoodStack", "MarketSkateSign", "MarketSantaMailbox" }
	local EVE_IDS = { "MarketLanternRow", "MarketLightArch", "MarketCarouselHorse", "MarketChristmasPyramid" }
	local ROBUX_KEYS = { "EventTreeCandlelight", "EventTreeStarlight", "EventTreeSnowberry" }

	local function codeOf(response: any): string
		return tostring(type(response) == "table" and response.errorCode or response)
	end

	local function newId(): string
		return "e45_" .. HttpService:GenerateGUID(false)
	end

	local function buy(payload: any, requestId: string?): any
		return act(R.userId, "Event.Buy", payload, requestId or newId())
	end

	local function pack(): any
		return { eventId = "Advent1", itemKey = "CandlelightPack" }
	end

	local function refused(response: any, expected: string, label: string)
		local code = codeOf(response)
		check(code == expected, string.format("%s returned %s, expected %s", label, code, expected))
	end

	local function eventNow(at: number)
		check(call("eventNow", { at = at }) == true, "eventNow did not apply")
	end

	local function expectAttributes(id: string, endsIn: number)
		local storage = game:GetService("ReplicatedStorage")
		local gotId, gotEndsIn = storage:GetAttribute("EventId"), storage:GetAttribute("EventEndsIn")
		check(
			gotId == id and gotEndsIn == endsIn,
			string.format("Event attributes %s/%s, expected %s/%d", tostring(gotId), tostring(gotEndsIn), id, endsIn)
		)
	end

	local function summaryEvent(): any
		return actOk(R.userId, "Company.GetSummary", {}).event
	end

	local function cash(): number
		return snap(R.userId).cash
	end

	local function decorCounts(ids: { string }?): { [string]: number }
		local inventory = snap(R.userId).decorInventory
		local counts = {}
		for _, id in ids or DECOR_IDS do
			counts[id] = if type(inventory) == "table" then inventory[id] or 0 else 0
		end
		return counts
	end

	local function expectDecor(expected: { [string]: number }, label: string, ids: { string }?)
		local counts = decorCounts(ids)
		for _, id in ids or DECOR_IDS do
			check(
				counts[id] == expected[id],
				string.format("%s: %s %d, expected %d", label, id, counts[id], expected[id])
			)
		end
	end

	local function body(): string
		-- (1) before the event: nothing open, nothing sold.
		call("pauseCustomers", true)
		check(call("eventReset", { userId = R.userId }) == true, "eventReset did not write")
		eventNow(NOV_28_NOON)
		expectAttributes("", 0)
		check(summaryEvent() == nil, "summary shows an event on Nov 28")
		local before = cash()
		refused(buy(pack()), "EventClosed", "buy on Nov 28")
		check(cash() == before, "cash moved on a closed event")

		-- (2) the 1st Advent is open with its rows.
		eventNow(NOV_29_NOON)
		expectAttributes("Advent1", 561600)
		local event = summaryEvent()
		check(type(event) == "table" and type(event.items) == "table", "summary has no event on Nov 29")
		check(#event.items == 4, string.format("summary has %d items, expected 4", #event.items))
		local first = event.items[1]
		check(
			first.key == "CandlelightPack" and first.kind == "Cash" and first.price == 2000 and first.bought == 0,
			string.format(
				"first row %s %s %s bought %s",
				tostring(first.key),
				tostring(first.kind),
				tostring(first.price),
				tostring(first.bought)
			)
		)
		for index, key in ROBUX_KEYS do
			local row = event.items[index + 1]
			check(
				row.key == key and row.kind == "Robux" and row.ready == true,
				string.format("Robux row %d is %s ready %s", index, tostring(row.key), tostring(row.ready))
			)
		end

		-- (3) the pack costs $2000 once per save.
		call("setProgression", { userId = R.userId, cash = 1999 })
		refused(buy(pack()), "InsufficientFunds", "buy with $1999")
		check(cash() == 1999, "cash moved without enough cash")
		call("setProgression", { userId = R.userId, cash = 5000 })
		local decorBefore = decorCounts()
		local requestId = newId()
		local bought = buy(pack(), requestId)
		check(type(bought) == "table" and bought.ok == true, "pack purchase failed: " .. codeOf(bought))
		check(cash() == 3000, string.format("cash %d after the pack, expected 3000", cash()))
		local decorAfter = {}
		for _, id in DECOR_IDS do
			decorAfter[id] = decorBefore[id] + 3
		end
		expectDecor(decorAfter, "after the pack")
		refused(buy(pack(), requestId), "DuplicateRequest", "replayed buy")
		refused(buy(pack()), "PurchaseLimit", "second buy")
		check(cash() == 3000, string.format("cash %d after the refusals, expected 3000", cash()))

		-- (4) Robux items and forged fields never pass.
		refused(buy({ eventId = "Advent1", itemKey = "EventTreeCandlelight" }), "InvalidItem", "Robux item buy")
		refused(
			buy({ eventId = "Advent1", itemKey = "CandlelightPack", price = 1 }),
			"UnexpectedField",
			"buy with a price"
		)

		-- (5) the purchase survives a rejoin.
		call("flush", nil)
		rejoin(R.userId)
		check(cash() == 3000, string.format("cash %d after rejoin, expected 3000", cash()))
		expectDecor(decorAfter, "after rejoin")
		local purchases = snap(R.userId).eventPurchases
		local count = type(purchases) == "table"
			and type(purchases.Advent1) == "table"
			and purchases.Advent1.CandlelightPack
		check(count == 1, string.format("CandlelightPack count %s after rejoin, expected 1", tostring(count)))

		-- (6) after the event: closed, the decor stays.
		eventNow(AFTER_EVENTS)
		expectAttributes("", 0)
		check(summaryEvent() == nil, "summary shows an event after Jan 31")
		refused(buy(pack()), "EventClosed", "buy after Jan 31")
		expectDecor(decorAfter, "after the event")
		return "Nov 28 closed, Nov 29 open 4 rows, $1999 refused, pack -$2000 +5x3 decor once, "
			.. "Robux and price refused, kept after rejoin, closed after Jan 31"
	end

	local function frostPack(): any
		return { eventId = "Advent2", itemKey = "FrostPack" }
	end

	local function newFrostId(): string
		return "e45b_" .. HttpService:GenerateGUID(false)
	end

	local function bodyAdvent2(): string
		-- let step 72's Event.Buy calls leave the 10-s per-action window (CompanyStateService limiter 10 per 10 s); same pattern as Steps/RowFill.lua
		task.wait(11)
		-- (1) the 1st Advent is still open on Dec 5.
		call("pauseCustomers", true)
		check(call("eventReset", { userId = R.userId }) == true, "eventReset did not write")
		eventNow(DEC_5_NOON)
		expectAttributes("Advent1", 43200)

		-- (2) the 2nd Advent is open with its one row.
		eventNow(DEC_6_NOON)
		expectAttributes("Advent2", 561600)
		local event = summaryEvent()
		check(type(event) == "table" and type(event.items) == "table", "summary has no event on Dec 6")
		check(#event.items == 1, string.format("summary has %d items, expected 1", #event.items))
		local first = event.items[1]
		check(
			first.key == "FrostPack" and first.kind == "Cash" and first.price == 2000 and first.bought == 0,
			string.format(
				"first row %s %s %s bought %s",
				tostring(first.key),
				tostring(first.kind),
				tostring(first.price),
				tostring(first.bought)
			)
		)

		-- (3) the 1st Advent pack is closed.
		local before = cash()
		refused(buy(pack(), newFrostId()), "EventClosed", "Advent1 buy on Dec 6")
		check(cash() == before, "cash moved on the closed Advent1 pack")

		-- (4) the Frost pack costs $2000 once per save; the Candle decor stays.
		call("setProgression", { userId = R.userId, cash = 5000 })
		local candleBefore = decorCounts()
		local frostBefore = decorCounts(FROST_IDS)
		local requestId = newFrostId()
		local bought = buy(frostPack(), requestId)
		check(type(bought) == "table" and bought.ok == true, "Frost pack purchase failed: " .. codeOf(bought))
		check(cash() == 3000, string.format("cash %d after the Frost pack, expected 3000", cash()))
		local frostAfter = {}
		for _, id in FROST_IDS do
			frostAfter[id] = frostBefore[id] + 3
		end
		expectDecor(frostAfter, "after the Frost pack", FROST_IDS)
		expectDecor(candleBefore, "Candle decor after the Frost pack")
		refused(buy(frostPack(), requestId), "DuplicateRequest", "replayed Frost buy")
		refused(buy(frostPack(), newFrostId()), "PurchaseLimit", "second Frost buy")
		check(cash() == 3000, string.format("cash %d after the Frost refusals, expected 3000", cash()))

		-- (5) the purchase survives a rejoin.
		call("flush", nil)
		rejoin(R.userId)
		check(cash() == 3000, string.format("cash %d after rejoin, expected 3000", cash()))
		expectDecor(frostAfter, "Frost decor after rejoin", FROST_IDS)
		expectDecor(candleBefore, "Candle decor after rejoin")
		local purchases = snap(R.userId).eventPurchases
		local count = type(purchases) == "table" and type(purchases.Advent2) == "table" and purchases.Advent2.FrostPack
		check(count == 1, string.format("FrostPack count %s after rejoin, expected 1", tostring(count)))

		-- (6) after the event: closed, the decor stays.
		eventNow(AFTER_EVENTS)
		expectAttributes("", 0)
		check(summaryEvent() == nil, "summary shows an event after Jan 31")
		refused(buy(frostPack(), newFrostId()), "EventClosed", "Frost buy after Jan 31")
		expectDecor(frostAfter, "Frost decor after the event", FROST_IDS)
		expectDecor(candleBefore, "Candle decor after the event")
		return "Dec 5 Advent1, Dec 6 Advent2 1 row, Advent1 closed, Frost pack -$2000 +5x3 once, "
			.. "Candle decor kept, kept after rejoin, closed after Jan 31"
	end

	local function fairPack(): any
		return { eventId = "Advent3", itemKey = "FairPack" }
	end

	local function newFairId(): string
		return "e45c3_" .. HttpService:GenerateGUID(false)
	end

	local function eventPurchase(eventId: string, itemKey: string): any
		local purchases = snap(R.userId).eventPurchases
		local inner = type(purchases) == "table" and purchases[eventId]
		return type(inner) == "table" and inner[itemKey]
	end

	local function expectRow(event: any, key: string, price: number, label: string)
		check(type(event) == "table" and type(event.items) == "table", "summary has no event on " .. label)
		check(#event.items == 1, string.format("summary has %d items, expected 1", #event.items))
		local first = event.items[1]
		check(
			first.key == key and first.kind == "Cash" and first.price == price and first.bought == 0,
			string.format(
				"first row %s %s %s bought %s",
				tostring(first.key),
				tostring(first.kind),
				tostring(first.price),
				tostring(first.bought)
			)
		)
	end

	local function bodyAdvent3(): string
		-- let step 72b's Event.Buy calls leave the 10-s per-action window (CompanyStateService limiter 10 per 10 s); same pattern as Steps/RowFill.lua
		task.wait(11)
		-- (1) the 2nd Advent is still open on Dec 12.
		call("pauseCustomers", true)
		check(call("eventReset", { userId = R.userId }) == true, "eventReset did not write")
		eventNow(DEC_12_NOON)
		expectAttributes("Advent2", 43200)

		-- (2) the 3rd Advent is open with its one row.
		eventNow(DEC_16_NOON)
		expectAttributes("Advent3", 302400)
		expectRow(summaryEvent(), "FairPack", 55000, "Dec 16")

		-- (3) the 2nd Advent pack is closed.
		local before = cash()
		refused(buy(frostPack(), newFairId()), "EventClosed", "Frost buy on Dec 16")
		check(cash() == before, "cash moved on the closed Frost pack")

		-- (4) the Fair pack costs $55000 once per save (CM2-DECORECON-a); the Frost decor stays.
		call("setProgression", { userId = R.userId, cash = 58000 })
		local frostBefore = decorCounts(FROST_IDS)
		local fairBefore = decorCounts(FAIR_IDS)
		local requestId = newFairId()
		local bought = buy(fairPack(), requestId)
		check(type(bought) == "table" and bought.ok == true, "Fair pack purchase failed: " .. codeOf(bought))
		check(cash() == 3000, string.format("cash %d after the Fair pack, expected 3000", cash()))
		local fairAfter = {}
		for _, id in FAIR_IDS do
			fairAfter[id] = fairBefore[id] + 3
		end
		expectDecor(fairAfter, "after the Fair pack", FAIR_IDS)
		expectDecor(frostBefore, "Frost decor after the Fair pack", FROST_IDS)
		refused(buy(fairPack(), requestId), "DuplicateRequest", "replayed Fair buy")
		refused(buy(fairPack(), newFairId()), "PurchaseLimit", "second Fair buy")
		check(cash() == 3000, string.format("cash %d after the Fair refusals, expected 3000", cash()))

		-- (5) the purchase survives a rejoin.
		call("flush", nil)
		rejoin(R.userId)
		check(cash() == 3000, string.format("cash %d after rejoin, expected 3000", cash()))
		expectDecor(fairAfter, "Fair decor after rejoin", FAIR_IDS)
		expectDecor(frostBefore, "Frost decor after rejoin", FROST_IDS)
		local count = eventPurchase("Advent3", "FairPack")
		check(count == 1, string.format("FairPack count %s after rejoin, expected 1", tostring(count)))

		-- (6) the 4th Advent opens on Dec 20: the Fair pack is closed, its decor stays.
		eventNow(DEC_20)
		expectAttributes("Advent4", 518400) -- CM2-SEASON2 S9: Advent4 ends Dec 26
		refused(buy(fairPack(), newFairId()), "EventClosed", "Fair buy on Dec 20")
		expectDecor(fairAfter, "Fair decor after the event", FAIR_IDS)
		return "Dec 12 Advent2, Dec 16 Advent3 1 row, Frost closed, Fair pack -$55000 +5x3 once, "
			.. "Frost decor kept, kept after rejoin, closed on Dec 20"
	end

	local function evePack(): any
		return { eventId = "Advent4", itemKey = "ChristmasEvePack" }
	end

	local function newEveId(): string
		return "e45c4_" .. HttpService:GenerateGUID(false)
	end

	local function bodyAdvent4(): string
		-- let step 72c's Event.Buy calls leave the 10-s per-action window (CompanyStateService limiter 10 per 10 s); same pattern as Steps/RowFill.lua
		task.wait(11)
		-- (1) the 3rd Advent is still open on Dec 19.
		call("pauseCustomers", true)
		check(call("eventReset", { userId = R.userId }) == true, "eventReset did not write")
		eventNow(DEC_19_NOON)
		expectAttributes("Advent3", 43200)

		-- (2) the 4th Advent is open with its one row.
		eventNow(DEC_23_NOON)
		expectAttributes("Advent4", 216000) -- CM2-SEASON2 S9: Advent4 ends Dec 26
		expectRow(summaryEvent(), "ChristmasEvePack", 110000, "Dec 23")

		-- (3) the 3rd Advent pack is closed.
		local before = cash()
		refused(buy(fairPack(), newEveId()), "EventClosed", "Fair buy on Dec 23")
		check(cash() == before, "cash moved on the closed Fair pack")

		-- (4) the Christmas Eve pack costs $110000 once per save (CM2-DECORECON-a); the Fair decor stays.
		call("setProgression", { userId = R.userId, cash = 111500 })
		local fairBefore = decorCounts(FAIR_IDS)
		local eveBefore = decorCounts(EVE_IDS)
		local requestId = newEveId()
		local bought = buy(evePack(), requestId)
		check(type(bought) == "table" and bought.ok == true, "Eve pack purchase failed: " .. codeOf(bought))
		check(cash() == 1500, string.format("cash %d after the Eve pack, expected 1500", cash()))
		local eveAfter = {}
		for _, id in EVE_IDS do
			eveAfter[id] = eveBefore[id] + 1
		end
		expectDecor(eveAfter, "after the Eve pack", EVE_IDS)
		expectDecor(fairBefore, "Fair decor after the Eve pack", FAIR_IDS)
		refused(buy(evePack(), requestId), "DuplicateRequest", "replayed Eve buy")
		refused(buy(evePack(), newEveId()), "PurchaseLimit", "second Eve buy")
		check(cash() == 1500, string.format("cash %d after the Eve refusals, expected 1500", cash()))

		-- (5) the purchase survives a rejoin.
		call("flush", nil)
		rejoin(R.userId)
		check(cash() == 1500, string.format("cash %d after rejoin, expected 1500", cash()))
		expectDecor(eveAfter, "Eve decor after rejoin", EVE_IDS)
		expectDecor(fairBefore, "Fair decor after rejoin", FAIR_IDS)
		local count = eventPurchase("Advent4", "ChristmasEvePack")
		check(count == 1, string.format("ChristmasEvePack count %s after rejoin, expected 1", tostring(count)))

		-- (6) after the event: closed, the decor stays.
		eventNow(AFTER_EVENTS)
		expectAttributes("", 0)
		check(summaryEvent() == nil, "summary shows an event after Jan 31")
		refused(buy(evePack(), newEveId()), "EventClosed", "Eve buy after Jan 31")
		expectDecor(eveAfter, "Eve decor after the event", EVE_IDS)
		return "Dec 19 Advent3, Dec 23 Advent4 1 row, Fair closed, Eve pack -$110000 +4x1 once, "
			.. "Fair decor kept, kept after rejoin, closed after Jan 31"
	end

	addStep("72", "EVENT_SHOP", { "03" }, function()
		local ok, result = pcall(body)
		pcall(call, "eventNow", { clear = true })
		if not ok then
			error(result, 0)
		end
		return result
	end)

	addStep("72b", "ADVENT2_SHOP", { "03" }, function()
		local ok, result = pcall(bodyAdvent2)
		pcall(call, "eventNow", { clear = true })
		if not ok then
			error(result, 0)
		end
		return result
	end)

	addStep("72c", "ADVENT3_SHOP", { "03" }, function()
		local ok, result = pcall(bodyAdvent3)
		pcall(call, "eventNow", { clear = true })
		if not ok then
			error(result, 0)
		end
		return result
	end)

	addStep("72d", "ADVENT4_SHOP", { "03" }, function()
		local ok, result = pcall(bodyAdvent4)
		pcall(call, "eventNow", { clear = true })
		if not ok then
			error(result, 0)
		end
		return result
	end)
end
