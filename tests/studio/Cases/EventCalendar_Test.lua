--!strict
-- CM2-45: the event schedule, its window, the countdown parts and the saved purchases' shape.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local AdventCalendar = require(Shared:WaitForChild("AdventCalendar"))
	local EventCalendar = require(Shared:WaitForChild("EventCalendar"))
	local EventConfig = require(Shared:WaitForChild("EventConfig"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Localization = require(Shared:WaitForChild("Localization"))
	local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
	local expect = t.expect

	local NOV_29_NOON = 1795953600 -- 2026-11-29 12:00 UTC
	local DEC_6 = 1796515200 -- 2026-12-06 00:00 UTC
	local DEC_6_NOON = 1796558400 -- 2026-12-06 12:00 UTC
	local DEC_13 = 1797120000 -- 2026-12-13 00:00 UTC
	local DEC_16_NOON = 1797422400 -- 2026-12-16 12:00 UTC
	local DEC_20 = 1797724800 -- 2026-12-20 00:00 UTC
	local DEC_23_NOON = 1798027200 -- 2026-12-23 12:00 UTC
	local DEC_26 = 1798243200 -- 2026-12-26 00:00 UTC (CM2-SEASON2-c: Advent4 ends, NewYear opens)
	local FROST_IDS = { "FrostSnowflakeArch", "FrostIceLantern", "FrostIgloo", "FrostPolarBear", "FrostCrystalFir" }
	local FAIR_IDS =
		{ "MarketGiftPile", "MarketSnowyBench", "MarketFirewoodStack", "MarketSkateSign", "MarketSantaMailbox" }
	local EVE_IDS = { "MarketLanternRow", "MarketLightArch", "MarketCarouselHorse", "MarketChristmasPyramid" }

	local function isInteger(value: unknown): boolean
		return type(value) == "number" and value == math.floor(value)
	end

	t.test("has a valid, sorted schedule", function()
		local previousEnd = -math.huge
		for _, event in ipairs(EventConfig.Events) do
			expect.truthy(ShopConfig.isKey(event.id))
			expect.truthy(event.startsAt < event.endsAt)
			expect.truthy(event.startsAt >= previousEnd)
			previousEnd = event.endsAt
			expect.truthy(#event.items <= EventConfig.MaxItemsPerEvent)
			for _, item in ipairs(event.items) do
				expect.truthy(ShopConfig.isKey(item.key))
				expect.truthy(isInteger(item.price) and item.price > 0)
				expect.truthy(isInteger(item.limit) and item.limit >= 1 and item.limit <= EventConfig.MaxBuyCount)
				-- CM2-SEASON2-c ruling: a decor id may recur across events, unique per item only.
				local decorIds = {}
				for _, decor in ipairs(item.decor) do
					expect.falsy(decorIds[decor.id])
					decorIds[decor.id] = true
					expect.equal(table.find(GameConfig.Advent.DecorItems, decor.id), nil)
					expect.truthy(isInteger(decor.count) and decor.count >= 1)
					expect.truthy(EventConfig.isDecorItem(decor.id))
				end
			end
			for _, key in ipairs(event.robuxItems) do
				local entry = ShopConfig.byKey(key)
				expect.truthy(entry)
				expect.equal((entry :: ShopConfig.Product).category, "Event")
			end
		end
		expect.truthy(#EventConfig.Events <= EventConfig.MaxEvents)
		local advent1 = EventConfig.Events[1]
		expect.equal(advent1.id, "Advent1")
		expect.equal(advent1.startsAt, AdventCalendar.utcTime(2026, 11, 29, 0))
		expect.equal(advent1.endsAt, AdventCalendar.utcTime(2026, 12, 6, 0))
		local advent2 = EventConfig.Events[2]
		expect.equal(advent2.id, "Advent2")
		expect.equal(advent2.startsAt, AdventCalendar.utcTime(2026, 12, 6, 0))
		expect.equal(advent2.endsAt, AdventCalendar.utcTime(2026, 12, 13, 0))
		local advent3 = EventConfig.Events[3]
		expect.equal(advent3.id, "Advent3")
		expect.equal(advent3.startsAt, AdventCalendar.utcTime(2026, 12, 13, 0))
		expect.equal(advent3.endsAt, AdventCalendar.utcTime(2026, 12, 20, 0))
		local advent4 = EventConfig.Events[4]
		expect.equal(advent4.id, "Advent4")
		expect.equal(advent4.startsAt, AdventCalendar.utcTime(2026, 12, 20, 0))
		expect.equal(advent4.endsAt, AdventCalendar.utcTime(2026, 12, 26, 0)) -- CM2-SEASON2 S9
		expect.falsy(EventConfig.isDecorItem("AdventWreath"))
		expect.falsy(EventConfig.isDecorItem(5))
	end)

	t.test("opens and closes on its dates", function()
		local advent1 = EventConfig.Events[1]
		expect.equal(EventCalendar.active(advent1.startsAt - 1), nil)
		expect.equal(EventCalendar.active(advent1.endsAt), EventConfig.Events[2])
		expect.equal(EventCalendar.active(0 / 0), nil)
		expect.equal(EventCalendar.active(math.huge), nil)
		expect.equal(EventCalendar.active(advent1.startsAt), advent1)
		expect.equal(EventCalendar.active(advent1.endsAt - 1), advent1)
		local open = EventCalendar.view(NOV_29_NOON)
		expect.equal(open.id, "Advent1")
		expect.equal(open.titleKey, "eventTitleAdvent1")
		expect.equal(open.endsIn, 561600)
		local outside = EventCalendar.view(EventConfig.Events[7].endsAt) -- CM2-SEASON2-c: + 3 events
		expect.equal(outside.id, "")
		expect.equal(outside.titleKey, "")
		expect.equal(outside.endsIn, 0)
		expect.equal(EventCalendar.item(advent1, "CandlelightPack"), advent1.items[1])
		expect.equal(EventCalendar.item(advent1, "EventTreeCandlelight"), nil)
		expect.equal(EventCalendar.item(advent1, 5), nil)
	end)

	t.test("opens the 2nd Advent on its dates", function()
		local advent2 = EventConfig.Events[2]
		expect.equal((EventCalendar.active(DEC_6 - 1) :: EventConfig.Event).id, "Advent1")
		expect.equal((EventCalendar.active(DEC_6) :: EventConfig.Event).id, "Advent2")
		expect.equal((EventCalendar.active(DEC_13 - 1) :: EventConfig.Event).id, "Advent2")
		expect.equal((EventCalendar.active(DEC_13) :: EventConfig.Event).id, "Advent3")
		local open = EventCalendar.view(DEC_6_NOON)
		expect.equal(open.id, "Advent2")
		expect.equal(open.titleKey, "eventTitleAdvent2")
		expect.equal(open.endsIn, 561600)
		local pack = EventCalendar.item(advent2, "FrostPack")
		expect.equal(pack, advent2.items[1])
		local item = pack :: EventConfig.Item
		expect.equal(item.price, 2000)
		expect.equal(item.limit, 1)
		expect.equal(#item.decor, 5)
		for index, id in ipairs(FROST_IDS) do
			expect.equal(item.decor[index].id, id)
			expect.equal(item.decor[index].count, 3)
			expect.truthy(EventConfig.isDecorItem(id))
			expect.truthy(Localization.get("en", "decorName" .. id) ~= "decorName" .. id)
		end
		expect.equal(EventCalendar.item(advent2, "CandlelightPack"), nil)
		expect.equal(#advent2.robuxItems, 0)
		expect.truthy(AdventCalendar.isDecorInventory({ FrostIgloo = 3, CandleArch = 3 }))
		expect.truthy(EventCalendar.isPurchases({ Advent1 = { CandlelightPack = 1 }, Advent2 = { FrostPack = 1 } }))
		for _, key in ipairs({ "eventTitleAdvent2", "eventItemFrostPack", "eventDescFrostPack" }) do
			expect.truthy(Localization.get("en", key) ~= key)
		end
	end)

	t.test("opens the 3rd and 4th Advent on their dates", function()
		local advent3 = EventConfig.Events[3]
		local advent4 = EventConfig.Events[4]
		expect.equal((EventCalendar.active(DEC_13 - 1) :: EventConfig.Event).id, "Advent2")
		expect.equal((EventCalendar.active(DEC_13) :: EventConfig.Event).id, "Advent3")
		expect.equal((EventCalendar.active(DEC_20 - 1) :: EventConfig.Event).id, "Advent3")
		expect.equal((EventCalendar.active(DEC_20) :: EventConfig.Event).id, "Advent4")
		expect.equal((EventCalendar.active(DEC_26 - 1) :: EventConfig.Event).id, "Advent4")
		expect.equal((EventCalendar.active(DEC_26) :: EventConfig.Event).id, "NewYear")
		local fair = EventCalendar.view(DEC_16_NOON)
		expect.equal(fair.id, "Advent3")
		expect.equal(fair.titleKey, "eventTitleAdvent3")
		expect.equal(fair.endsIn, 302400)
		local eve = EventCalendar.view(DEC_23_NOON)
		expect.equal(eve.id, "Advent4")
		expect.equal(eve.titleKey, "eventTitleAdvent4")
		expect.equal(eve.endsIn, 216000) -- CM2-SEASON2 S9: Advent4 ends Dec 26
		local function expectPack(event: EventConfig.Event, key: string, price: number, ids: { string }, count: number)
			local pack = EventCalendar.item(event, key)
			expect.equal(pack, event.items[1])
			local item = pack :: EventConfig.Item
			expect.equal(item.price, price)
			expect.equal(item.limit, 1)
			expect.equal(#item.decor, #ids)
			for index, id in ipairs(ids) do
				expect.equal(item.decor[index].id, id)
				expect.equal(item.decor[index].count, count)
				expect.truthy(EventConfig.isDecorItem(id))
				expect.truthy(Localization.get("en", "decorName" .. id) ~= "decorName" .. id)
			end
		end
		expectPack(advent3, "FairPack", 55000, FAIR_IDS, 3)
		expectPack(advent4, "ChristmasEvePack", 110000, EVE_IDS, 1)
		expect.equal(EventCalendar.item(advent3, "FrostPack"), nil)
		expect.equal(#advent3.robuxItems, 0)
		expect.equal(#advent4.robuxItems, 0)
		expect.truthy(EventCalendar.isPurchases({ Advent3 = { FairPack = 1 }, Advent4 = { ChristmasEvePack = 1 } }))
		for _, key in ipairs({
			"eventTitleAdvent3",
			"eventItemFairPack",
			"eventDescFairPack",
			"eventTitleAdvent4",
			"eventItemChristmasEvePack",
			"eventDescChristmasEvePack",
		}) do
			expect.truthy(Localization.get("en", key) ~= key)
		end
	end)

	t.test("formats the countdown", function()
		local function parts(seconds: number, key: string, first: number, second: number)
			local gotKey, gotFirst, gotSecond = EventCalendar.countdown(seconds)
			expect.equal(gotKey, key)
			expect.equal(gotFirst, first)
			expect.equal(gotSecond, second)
		end
		parts(561600, "eventEndsDays", 6, 12)
		parts(3600, "eventEndsHours", 1, 0)
		parts(3599, "eventEndsMinutes", 59, 59)
		parts(-5, "eventEndsMinutes", 0, 0)
		parts(0 / 0, "eventEndsMinutes", 0, 0)
	end)

	t.test("validates the stored purchases", function()
		expect.truthy(EventCalendar.isPurchases({}))
		expect.truthy(EventCalendar.isPurchases({ Advent1 = { CandlelightPack = 1 } }))
		expect.truthy(EventCalendar.isPurchases({ Later9 = { X = 2 } }))
		expect.falsy(EventCalendar.isPurchases(nil))
		expect.falsy(EventCalendar.isPurchases("Advent1"))
		expect.falsy(EventCalendar.isPurchases({ Advent1 = { CandlelightPack = 0 } }))
		expect.falsy(EventCalendar.isPurchases({ Advent1 = { CandlelightPack = 100 } }))
		expect.falsy(EventCalendar.isPurchases({ Advent1 = { CandlelightPack = 1.5 } }))
		expect.falsy(EventCalendar.isPurchases({ ["1bad"] = { CandlelightPack = 1 } }))
		expect.falsy(EventCalendar.isPurchases({ Advent1 = { ["1bad"] = 1 } }))
		expect.falsy(EventCalendar.isPurchases({ Advent1 = 1 }))
		local many = {}
		for index = 1, 65 do
			many["Event" .. index] = { Item = 1 }
		end
		expect.falsy(EventCalendar.isPurchases(many))
	end)

	t.test("accepts event decor in the decor crate", function()
		expect.truthy(AdventCalendar.isDecorInventory({ CandleArch = 3 }))
		expect.falsy(AdventCalendar.isDecorInventory({ Nope = 1 }))
	end)
end
