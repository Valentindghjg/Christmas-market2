--!strict
-- Seasonal event shop data (CM2-45, docs/plans/CM2-45.md; PRODUCT_SPEC "Monetization and
-- events", REFERENCE §7). Pure data plus one lookup; shared/EventCalendar.lua holds the logic.
-- Later events only add entries (Advent2: CM2-45b; Advent3/4: CM2-45c) to EventConfig.Events. Times are UTC seconds.
local EventConfig = {}

export type Decor = { id: string, count: number }
export type Item = { key: string, price: number, limit: number, decor: { Decor } }
export type Event = {
	id: string,
	startsAt: number,
	endsAt: number,
	titleKey: string,
	items: { Item },
	robuxItems: { string },
}

EventConfig.RefreshSeconds = 5 -- PROVISIONAL
EventConfig.MaxEvents = 64 -- save bounds
EventConfig.MaxItemsPerEvent = 16
EventConfig.MaxBuyCount = 99

EventConfig.Events = { -- sorted by startsAt, never overlapping
	{
		id = "Advent1",
		startsAt = 1795910400, -- 2026-11-29 00:00 UTC (OWNER DECIDED)
		endsAt = 1796515200, -- 2026-12-06 00:00 UTC (PROVISIONAL)
		titleKey = "eventTitleAdvent1",
		items = {
			{
				key = "CandlelightPack",
				price = 2000, -- PROVISIONAL price
				limit = 1, -- PROVISIONAL limit
				decor = { -- OBSERVED shape: 5 items x 3 (REFERENCE §7)
					{ id = "CandleArch", count = 3 },
					{ id = "CandleLanternPost", count = 3 },
					{ id = "CandleWreathStand", count = 3 },
					{ id = "CandleMiniFir", count = 3 },
					{ id = "CandleStarSled", count = 3 },
				},
			},
		},
		robuxItems = { "EventTreeCandlelight", "EventTreeStarlight", "EventTreeSnowberry" },
	},
	{
		id = "Advent2",
		startsAt = 1796515200, -- 2026-12-06 00:00 UTC (OWNER DECIDED: 2nd Advent Sunday)
		endsAt = 1797120000, -- 2026-12-13 00:00 UTC (PROVISIONAL)
		titleKey = "eventTitleAdvent2",
		items = {
			{
				key = "FrostPack",
				price = 2000, -- PROVISIONAL price (= Advent1)
				limit = 1, -- PROVISIONAL limit
				decor = { -- OBSERVED shape: 5 items x 3 (REFERENCE §7)
					{ id = "FrostSnowflakeArch", count = 3 },
					{ id = "FrostIceLantern", count = 3 },
					{ id = "FrostIgloo", count = 3 },
					{ id = "FrostPolarBear", count = 3 },
					{ id = "FrostCrystalFir", count = 3 },
				},
			},
		},
		robuxItems = {}, -- planner ruling R3 (CM2-45b)
	},
	{
		id = "Advent3",
		startsAt = 1797120000, -- 2026-12-13 00:00 UTC (OWNER DECIDED: 3rd Advent Sunday)
		endsAt = 1797724800, -- 2026-12-20 00:00 UTC (PROVISIONAL)
		titleKey = "eventTitleAdvent3",
		items = {
			{
				key = "FairPack",
				price = 55000, -- PROVISIONAL (CM2-45c R2: about half the decor-shop value)
				limit = 1, -- PROVISIONAL limit
				decor = { -- DECO1 market ids, no new decor (CM2-45c R1)
					{ id = "MarketGiftPile", count = 3 },
					{ id = "MarketSnowyBench", count = 3 },
					{ id = "MarketFirewoodStack", count = 3 },
					{ id = "MarketSkateSign", count = 3 },
					{ id = "MarketSantaMailbox", count = 3 },
				},
			},
		},
		robuxItems = {}, -- planner ruling R4 (CM2-45c)
	},
	{
		id = "Advent4",
		startsAt = 1797724800, -- 2026-12-20 00:00 UTC (OWNER DECIDED: 4th Advent Sunday)
		endsAt = 1798329600, -- 2026-12-27 00:00 UTC (PROVISIONAL)
		titleKey = "eventTitleAdvent4",
		items = {
			{
				key = "ChristmasEvePack",
				price = 110000, -- PROVISIONAL (CM2-45c R2)
				limit = 1, -- PROVISIONAL limit
				decor = { -- DECO1 premium market ids, 4 x 1 (CM2-45c R1, R3)
					{ id = "MarketLanternRow", count = 1 },
					{ id = "MarketLightArch", count = 1 },
					{ id = "MarketCarouselHorse", count = 1 },
					{ id = "MarketChristmasPyramid", count = 1 },
				},
			},
		},
		robuxItems = {}, -- planner ruling R4 (CM2-45c)
	},
} :: { Event }

-- Every event's decor ids, built once at load.
local decorIds: { [string]: boolean } = {}
for _, event in ipairs(EventConfig.Events) do
	for _, item in ipairs(event.items) do
		for _, decor in ipairs(item.decor) do
			decorIds[decor.id] = true
		end
	end
end

-- True for a decor id that any event item grants.
function EventConfig.isDecorItem(id: unknown): boolean
	return type(id) == "string" and decorIds[id] == true
end

return EventConfig
