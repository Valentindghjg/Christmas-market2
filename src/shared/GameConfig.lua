--!strict
local GameConfig = {}

-- Bump when a saved balance value needs a migration; evidence distinguishes
-- screenshot-observed values from provisional tuning choices.
GameConfig.VERSION = 1
GameConfig.Evidence = {
	Observed = "OBSERVED",
	OwnerDecided = "OWNER_DECIDED",
	Provisional = "PROVISIONAL",
}

GameConfig.StartingCash = 84
GameConfig.StartingReputation = 90
GameConfig.SizeIds = { "Small", "Medium", "Large" }
GameConfig.SizeMultipliers = { Small = 0.8, Medium = 1.0, Large = 1.3 } -- OBSERVED
GameConfig.MaxOrderQuantity = 100
GameConfig.MaxStockPerSku = 100000
GameConfig.MaxHistoryEntries = 100
-- PROVISIONAL caps that bound the saved record size and server-side display models.
GameConfig.MaxOpenOrders = 20
GameConfig.MaxPlacements = 100
GameConfig.MinPriceMultiplier = 0.5
GameConfig.MaxPriceMultiplier = 2.5
-- Fallback only; a server ConfigService value will supersede this when configured.
GameConfig.DeliverySeconds = 30 -- OBSERVED: actual ETA 25–31 s (REFERENCE §3.2); was 60 PROVISIONAL
-- First-session onboarding (CM2-ONB3): every fresh save record gets the starter trees in one
-- bay once; its first supplier order arrives at once; one customer waits until a tree is shown.
GameConfig.Onboarding = {
	StarterTrees = { speciesId = "DouglasFir", sizeId = "Medium", count = 3 }, -- PROVISIONAL (CM2-ONB3)
	FirstCustomerWaitSeconds = 240, -- PROVISIONAL: the waiting first customer gives up after this
}
-- Guided tutorial (CM2-TUT5).
GameConfig.Tutorial = {
	CustomerBrowseStops = 1, -- PROVISIONAL: browse stops while the save is on the "Checkout" step
}
-- Persistence cadence. Mutations only mark a session dirty; a flush writes dirty
-- sessions at most once per SaveFlushSeconds, and every session is re-saved at
-- least once per AutosaveSeconds to renew its lock. If no save has succeeded for
-- SaveFailClosedSeconds the session stops accepting mutations, well before
-- another server could take over the SessionLockSeconds lock.
GameConfig.SaveFlushSeconds = 15
GameConfig.AutosaveSeconds = 60
GameConfig.SessionLockSeconds = 120
-- PROVISIONAL (CM2-HANG41): a caller waits at most this long for a company's critical section.
-- Sections never yield, so a longer hold means a broken holder; the caller gets CompanyUnavailable.
GameConfig.SessionLockWaitSeconds = 10
GameConfig.SaveFailClosedSeconds = 90
-- Final save on unload (CM2-R5, PROVISIONAL). A failed final save is retried after each
-- delay in turn (8 attempts, 78 s of waits), never past SaveFailClosedSeconds after the
-- unload began, and never past ShutdownSeconds after shutdown began (BindToClose waits 25 s).
GameConfig.UnloadRetry = {
	DelaysSeconds = { 2, 4, 8, 16, 16, 16, 16 },
	ShutdownSeconds = 18,
}
GameConfig.CustomerReservationSeconds = 30
GameConfig.AutoPricingIntervalSeconds = 3
GameConfig.CustomerVisitIntervalSeconds = 5
GameConfig.MaxCustomerVisitsPerTick = 3
-- Quest board per save (CM2-G11, docs/archive/plans/CM2-G11.md, shared/QuestBoard.lua): 3 rotating
-- quests plus a bonus. Non-observed variants (15, 20, 2000, 3500, Medium 3, Large 2) are
-- PROVISIONAL; rewardReputation absent = 0.
GameConfig.Quests = {
	RotationSeconds = 14400, -- OBSERVED about 4 h ("New quests in 3h 55m"); exact length PROVISIONAL
	MaxProgress = 1000000000,
	Slots = {
		{
			{ kind = "OrderTrees", target = 10, rewardCash = 150 }, -- OBSERVED
			{ kind = "OrderTrees", target = 15, rewardCash = 150 },
			{ kind = "OrderTrees", target = 20, rewardCash = 150 },
		},
		{
			{ kind = "SalesCash", target = 2800, rewardCash = 150 }, -- OBSERVED
			{ kind = "SalesCash", target = 2000, rewardCash = 150 },
			{ kind = "SalesCash", target = 3500, rewardCash = 150 },
		},
		{
			{ kind = "SellSize", sizeId = "Small", target = 3, rewardCash = 150 }, -- OBSERVED
			{ kind = "SellSize", sizeId = "Medium", target = 3, rewardCash = 150 },
			{ kind = "SellSize", sizeId = "Large", target = 2, rewardCash = 150 },
		},
	},
	Bonus = { kind = "SellTrees", target = 15, rewardCash = 550, rewardReputation = 100 }, -- OBSERVED
}
-- Goal ladder (CM2-ONB4, docs/plans/CM2-ONB4.md, shared/GoalLadder.lua): one next goal in the HUD
-- card, read from lifetime save state; `onboarding.goalStep` counts the goals collected. All PROVISIONAL.
GameConfig.Goals = {
	Ladder = {
		{ kind = "SellTrees", target = 2, rewardCash = 150 }, -- CM2-ONB4 Amendment 2: was 3
		{ kind = "ParkingTier", target = 2, rewardCash = 200 },
		{ kind = "SellTrees", target = 15, rewardCash = 300 },
		{ kind = "HireStaff", target = 1, rewardCash = 500 },
		{ kind = "LotExpansion", target = 1, rewardCash = 600 },
		{ kind = "SellTrees", target = 50, rewardCash = 800 },
		{ kind = "HqLevel", target = 2, rewardCash = 1000 },
		{ kind = "SellTrees", target = 150, rewardCash = 1500 },
	},
}
-- Return hooks (CM2-ONB5, docs/plans/CM2-ONB5.md, shared/ReturnHooks.lua): the "Welcome back!" card of a
-- returning save, the notification opt-in after a save's first sale. All PROVISIONAL.
GameConfig.ReturnHooks = {
	WelcomeDelaySeconds = 2,
	WelcomeWaitSeconds = 120,
	NotifyDelaySeconds = 4,
}

-- CM2-SPAWNPOP: extra wait for windows that open by themselves after spawn (owner 2026-12-03).
GameConfig.SpawnPopups = { ExtraDelaySeconds = 5 }

-- Daily reward streak per player (CM2-G11, shared/DailyRewards.lua), paid into the active save.
GameConfig.DailyRewards = {
	Days = { -- OBSERVED (REFERENCE_GAME_LIVE_TEST §1.3)
		{ cash = 400, reputation = 0 },
		{ cash = 500, reputation = 0 },
		{ cash = 0, reputation = 150 },
		{ cash = 700, reputation = 0 },
		{ cash = 900, reputation = 0 },
		{ cash = 0, reputation = 300 },
		{ cash = 2500, reputation = 0 },
	},
	DaySeconds = 86400, -- UTC day (DECISION_LOG 2026-11-21)
	GroupId = 140777119, -- NugatIndustries (PC-38, owner 2026-12-03); also CM2-COMMBOOST
	GroupMultiplier = 2, -- OWNER DECIDED (PRODUCT_SPEC "2x daily rewards")
	ClaimLimit = { limit = 5, window = 60 }, -- PROVISIONAL
	RefreshSeconds = 30, -- PROVISIONAL attribute refresh
}
-- Community boost (CM2-COMMBOOST, docs/plans/CM2-COMMBOOST.md, shared/CommunityBoost.lua): once
-- per player profile, a member of the group (DailyRewards.GroupId) claims Cash Rush in the active
-- save; the client pop-up offers it after PopupAfterSeconds of play.
GameConfig.CommunityBoost = {
	PopupAfterSeconds = 12 * 60, -- OWNER DECIDED 2026-12-03
	BoostSeconds = 1800, -- OWNER DECIDED 2026-12-03: x2 cash for 30 minutes
	ClaimLimit = { limit = 3, window = 60 }, -- PROVISIONAL
}
-- Advent calendar per player (CM2-A1, docs/plans/CM2-A1.md, shared/AdventCalendar.lua): one
-- door per UTC day Dec 1-24, only today's door; a missed door lapses (owner 2026-12-03); each
-- door paid once into the active save.
GameConfig.Advent = {
	Month = 12,
	LastDay = 24, -- OWNER DECIDED (PRODUCT_SPEC): Dec 1-24, server UTC date
	OpenLimit = { limit = 24, window = 60 }, -- PROVISIONAL: a late joiner opens all 24
	RefreshSeconds = 30,
	DecorMaxCount = 999,
	DecorItems = {
		"AdventWreath",
		"AdventStarLantern",
		"AdventCandyLamp",
		"AdventSnowman",
		"AdventGingerbreadHut",
		"AdventReindeerSleigh",
	},
	SundayDoors = { 6, 13, 20 }, -- OWNER DECIDED 2026-12-03: Advent Sundays 2026 inside Dec 1-24 (1st Advent Nov 29 is before door 1)
	SpecialDoors = { 6, 13, 20, 24 }, -- the Sunday doors plus Christmas Eve; badge on the board
	Doors = { -- PROVISIONAL; specials Dec 6, 13, 20 (Advent Sundays) and Dec 24
		{ cash = 500 },
		{ reputation = 100 },
		{ cash = 750 },
		{ boostSeconds = 900 },
		{ decor = "AdventWreath" },
		{ cash = 3000, reputation = 250, decor = "AdventStarLantern" },
		{ cash = 1000 },
		{ reputation = 200 },
		{ cash = 1250 },
		{ boostSeconds = 1200 },
		{ decor = "AdventCandyLamp" },
		{ cash = 1500 },
		{ cash = 4000, reputation = 350, decor = "AdventSnowman" },
		{ cash = 1750 },
		{ boostSeconds = 1800 },
		{ reputation = 300 },
		{ cash = 2000 },
		{ reputation = 400 },
		{ cash = 2500 },
		{ cash = 5000, reputation = 450, decor = "AdventGingerbreadHut" },
		{ boostSeconds = 2400 },
		{ cash = 3000 },
		{ reputation = 500 },
		{ cash = 10000, reputation = 1000, decor = "AdventReindeerSleigh" },
	} :: { { cash: number?, reputation: number?, boostSeconds: number?, decor: string? } },
}
-- CM2-DECO1: cash decor shop (docs/plans/CM2-DECO1.md, shared/DecorShop.lua). An item is on sale
-- only while Enabled is true AND its model ArtAssets/<ArtFolder>/<id> exists (R1). Prices
-- PROVISIONAL (DECISION_LOG 2026-11-30); sizeX/sizeZ/height = PROVISIONAL art envelope in studs (R4).
GameConfig.DecorShop = {
	Enabled = true, -- R2: CM2-DECO3 sets true (CM2-DECO3 R6)
	ArtFolder = "Decor",
	Items = {
		{ id = "MarketGiftPile", price = 2000, sizeX = 4, sizeZ = 4, height = 3, season = "Christmas" },
		{ id = "MarketSnowyBench", price = 3500, sizeX = 6, sizeZ = 3, height = 4 },
		{ id = "MarketFirewoodStack", price = 6000, sizeX = 5, sizeZ = 3, height = 4 },
		{ id = "MarketSkateSign", price = 10000, sizeX = 3, sizeZ = 2, height = 8 },
		{ id = "MarketSantaMailbox", price = 15000, sizeX = 3, sizeZ = 3, height = 6, season = "Christmas" },
		{ id = "MarketLanternRow", price = 25000, sizeX = 10, sizeZ = 2, height = 7 },
		{ id = "MarketLightArch", price = 40000, sizeX = 10, sizeZ = 3, height = 12 },
		{ id = "MarketCarouselHorse", price = 60000, sizeX = 4, sizeZ = 6, height = 8, season = "Christmas" },
		{ id = "MarketChristmasPyramid", price = 90000, sizeX = 6, sizeZ = 6, height = 12, season = "Christmas" },
		-- CM2-SEASON2-c: Winter decor (docs/plans/CM2-SEASON2-c.md), sold only in Winter. PROVISIONAL.
		{ id = "WinterSnowLantern", price = 2000, sizeX = 4, sizeZ = 4, height = 4, season = "Winter" },
		{ id = "WinterIceSculpture", price = 15000, sizeX = 4, sizeZ = 4, height = 7, season = "Winter" },
		{ id = "WinterCountdownClock", price = 60000, sizeX = 4, sizeZ = 4, height = 12, season = "Winter" },
		{ id = "WinterSnowCastle", price = 90000, sizeX = 8, sizeZ = 8, height = 10, season = "Winter" },
	} :: { { id: string, price: number, sizeX: number, sizeZ: number, height: number, season: string? } },
}
-- CM2-DECORECON-b: premium decor (Robux), docs/plans/CM2-DECORECON-b.md. Crate ids granted by a
-- developer-product receipt (ShopConfig category PremiumDecor), never sold for cash.
GameConfig.PremiumDecor = {
	Ids = {
		"DecorLanternBoardwalk",
		"DecorFarmTruck",
		"DecorSnowGlobe",
		"DecorWorkshopElf",
		"DecorToyTrain",
		"DecorSnowMaker",
		"DecorFatherChristmas",
		"DecorPhotoCorner",
		"DecorVillageExpress",
	} :: { string },
}
-- CM2-DECO3: placing decor from the crate on the own lot (docs/plans/CM2-DECO3.md,
-- shared/DecorFootprint.lua, shared/DecorPlacement.lua). Lot frame; x/z on Grid studs, yaw in
-- degrees on YawStep. MaxPlaced, YawStep, GhostDistance PROVISIONAL (DECISION_LOG 2026-11-30).
-- Footprints: the 16 non-shop crate ids, binding "DECO3 envelopes" of MODEL_INTEGRATION DECO4a,
-- 4b, 4c (X x Z x H studs); the Market ids use DecorShop.Items.
GameConfig.DecorPlacement = {
	MaxPlaced = 40, -- PROVISIONAL
	YawStep = 45, -- PROVISIONAL
	Grid = 0.5,
	EdgeTolerance = 0.01,
	GhostDistance = 4, -- PROVISIONAL
	PreviewSeconds = 0.1,
	Footprints = {
		{ id = "AdventWreath", sizeX = 3, sizeZ = 2, height = 5 },
		{ id = "AdventStarLantern", sizeX = 3, sizeZ = 3, height = 8 },
		{ id = "AdventCandyLamp", sizeX = 3, sizeZ = 2, height = 8 },
		{ id = "AdventSnowman", sizeX = 3, sizeZ = 3, height = 4 },
		{ id = "AdventGingerbreadHut", sizeX = 5, sizeZ = 5, height = 5 },
		{ id = "AdventReindeerSleigh", sizeX = 3, sizeZ = 10, height = 6 },
		{ id = "CandleArch", sizeX = 6, sizeZ = 2, height = 4 },
		{ id = "CandleLanternPost", sizeX = 2, sizeZ = 2, height = 8 },
		{ id = "CandleWreathStand", sizeX = 3, sizeZ = 3, height = 4 },
		{ id = "CandleMiniFir", sizeX = 3, sizeZ = 3, height = 6 },
		{ id = "CandleStarSled", sizeX = 3, sizeZ = 5, height = 5 },
		{ id = "FrostSnowflakeArch", sizeX = 6, sizeZ = 2, height = 6 },
		{ id = "FrostIceLantern", sizeX = 2, sizeZ = 2, height = 6 },
		{ id = "FrostIgloo", sizeX = 5, sizeZ = 5, height = 3 },
		{ id = "FrostPolarBear", sizeX = 3, sizeZ = 5, height = 3 },
		{ id = "FrostCrystalFir", sizeX = 3, sizeZ = 3, height = 7 },
		-- CM2-DECORECON-b: premium decor (Robux)
		{ id = "DecorLanternBoardwalk", sizeX = 10, sizeZ = 3, height = 7 },
		{ id = "DecorFarmTruck", sizeX = 6, sizeZ = 12, height = 7 },
		{ id = "DecorSnowGlobe", sizeX = 5, sizeZ = 5, height = 8 },
		{ id = "DecorWorkshopElf", sizeX = 4, sizeZ = 4, height = 6 },
		{ id = "DecorToyTrain", sizeX = 6, sizeZ = 12, height = 5 },
		{ id = "DecorSnowMaker", sizeX = 4, sizeZ = 4, height = 8 },
		{ id = "DecorFatherChristmas", sizeX = 4, sizeZ = 4, height = 9 },
		{ id = "DecorPhotoCorner", sizeX = 10, sizeZ = 6, height = 10 },
		{ id = "DecorVillageExpress", sizeX = 6, sizeZ = 18, height = 8 },
	} :: { { id: string, sizeX: number, sizeZ: number, height: number } },
	-- CM2-HOTFIX5: tree clearance = the art's Collider_Body XY (+ |offset| both sides); never above the envelope
	TreeClear = {
		MarketGiftPile = { x = 3.6, z = 3.4 },
		MarketSnowyBench = { x = 6.0, z = 1.9 },
		MarketFirewoodStack = { x = 4.4, z = 1.6 },
		MarketSkateSign = { x = 2.8, z = 1.8 },
		MarketSantaMailbox = { x = 2.0, z = 1.6 },
		MarketLanternRow = { x = 9.4, z = 1.6 },
		MarketLightArch = { x = 9.6, z = 1.4 },
		MarketCarouselHorse = { x = 3.8, z = 5.2 },
		MarketChristmasPyramid = { x = 5.6, z = 5.6 },
		WinterSnowLantern = { x = 3.4, z = 3.4 },
		WinterIceSculpture = { x = 2.6, z = 2.6 },
		WinterCountdownClock = { x = 2.4, z = 2.4 },
		WinterSnowCastle = { x = 7.4, z = 7.4 },
		AdventWreath = { x = 2.8, z = 1.6 },
		AdventStarLantern = { x = 2.9, z = 2.0 },
		AdventCandyLamp = { x = 2.2, z = 0.9 },
		AdventSnowman = { x = 2.0, z = 2.0 },
		AdventGingerbreadHut = { x = 4.0, z = 3.6 },
		AdventReindeerSleigh = { x = 2.6, z = 9.65 },
		CandleArch = { x = 5.6, z = 1.2 },
		CandleLanternPost = { x = 1.2, z = 1.2 },
		CandleWreathStand = { x = 2.2, z = 2.2 },
		CandleMiniFir = { x = 2.4, z = 2.4 },
		CandleStarSled = { x = 2.4, z = 4.8 },
		FrostSnowflakeArch = { x = 5.6, z = 1.2 },
		FrostIceLantern = { x = 1.3, z = 1.3 },
		FrostIgloo = { x = 4.0, z = 4.8 },
		FrostPolarBear = { x = 2.6, z = 5.0 },
		FrostCrystalFir = { x = 2.6, z = 2.6 },
		DecorLanternBoardwalk = { x = 9.8, z = 2.8 },
		DecorFarmTruck = { x = 5.4, z = 11.4 },
		DecorSnowGlobe = { x = 4.6, z = 4.6 },
		DecorWorkshopElf = { x = 3.8, z = 3.8 },
		DecorToyTrain = { x = 5.6, z = 11.6 },
		DecorSnowMaker = { x = 3.6, z = 3.6 },
		DecorFatherChristmas = { x = 3.8, z = 3.8 },
		DecorPhotoCorner = { x = 9.6, z = 5.6 },
		DecorVillageExpress = { x = 5.0, z = 17.6 },
		CocoaMachine = { x = 3.6, z = 5.8 },
	} :: { [string]: { x: number, z: number } },
}
-- CM2-COCOA1: hot chocolate vending machine (docs/plans/CM2-COCOA1.md, shared/CocoaMachine.lua,
-- server/Services/CompanyCocoa.lua). A placement item in decorPlacements, never in decorInventory.
-- Price, BuyChance, CupPrice, ArrivalBoost PROVISIONAL (DECISION_LOG); the rest planner values.
GameConfig.CocoaMachine = {
	Enabled = true,
	Id = "CocoaMachine",
	Price = 2500, -- PROVISIONAL
	BuyChance = 0.25, -- PROVISIONAL
	CupPrice = 25, -- PROVISIONAL
	ArrivalBoost = 0.10, -- PROVISIONAL
	sizeX = 4,
	sizeZ = 6,
	height = 7,
	StandOffset = 1.5,
	FaceOffset = 1.0,
	CupSeconds = 4,
}
-- Welcome gift (CM2-ONB6, docs/plans/CM2-ONB6.md, shared/WelcomeGift.lua): one cosmetic decor for
-- players whose profile was created inside the ad window. Times: server UTC Unix seconds.
GameConfig.WelcomeGift = {
	StartUtc = 1796587200, -- OWNER DECIDED (CM2-ONB6WIN, "one release before the ad" 2026-12-02): Sun 2026-12-06 21:00 CET = 20:00 UTC, inclusive
	EndUtc = 1796889600, -- OWNER DECIDED (CM2-ONB6WIN, "one release before the ad" 2026-12-02): Thu 2026-12-10 09:00 CET = 08:00 UTC, exclusive
	DecorId = "AdventSnowman", -- planner pick (DECISION_LOG); must be in GameConfig.Advent.DecorItems
	NoticeKey = "welcomeGiftToast",
}
-- Starter boost (CM2-STARTERBOOST, docs/plans/CM2-STARTERBOOST.md): Cash Rush once per player,
-- on the first activation of an own save.
GameConfig.StarterBoost = {
	Enabled = true, -- kill switch, false = no grants
	BoostSeconds = 1800, -- OWNER DECIDED 2026-12-07: x2 cash for 30 minutes
	NoticeKey = "starterBoostToast",
	ToastGapSeconds = 3.5, -- PROVISIONAL: longer than the 3 s welcome-gift toast
}
-- Newcomer boost (CM2-STARTERBOOST Part B): hidden sale cash x2 while a profile created by this
-- build has played less than Seconds in loaded saves it owns. No chip, toast or attribute.
GameConfig.NewcomerBoost = {
	Enabled = true, -- kill switch, false = no newcomer x2
	Seconds = 600, -- OWNER DECIDED 2026-12-07: the first 10 minutes
	CashMultiplier = 2, -- OWNER DECIDED 2026-12-07: x2 on top of every other multiplier
	FlushEverySeconds = 60, -- PROVISIONAL: profile write interval of the counted play time
}
-- Background music (CM2-MUSIC, docs/plans/CM2-MUSIC.md, docs/AUDIO.md, shared/MusicSettings.lua):
-- Christmas tracks from Roblox's licensed music library in a loop and a saved per-player music
-- volume. TrackIds OWNER DECIDED; every other value PROVISIONAL.
GameConfig.Music = {
	-- OWNER DECIDED 2026-11-28; provenance docs/AUDIO.md
	TrackIds = { 9047801895, 140169923347660, 119871365837884, 1838667168 } :: { number },
	-- CM2-SEASON2-c: 0 or 4 licensed ids (c2); empty = Winter plays TrackIds.
	WinterTrackIds = {} :: { number },
	DefaultVolume = 0.5,
	TrackVolume = 0.5, -- per Sound; heard = TrackVolume x setting
	VolumeStep = 0.1,
	FadeInSeconds = 3,
	FadeOutSeconds = 3,
	GapSeconds = 2,
	SettingWaitSeconds = 10,
	SendDebounceSeconds = 0.75,
	SetLimit = { limit = 6, window = 30 },
	-- CM2-RADIO1: picker order; track = TrackIds index, 0 = Off. Icons: existing UiKit icon names.
	RadioChoices = {
		{ track = 1, labelKey = "radioJolly", icon = "radiojolly" },
		{ track = 2, labelKey = "radioCalm", icon = "radiocalm" },
		{ track = 3, labelKey = "radioDreamy", icon = "radiodreamy" },
		{ track = 4, labelKey = "radioMerry", icon = "radiomerry" },
		{ track = 0, labelKey = "radioOff", icon = "radiooff" },
	} :: { { track: number, labelKey: string, icon: string } },
	SwitchFadeSeconds = 1, -- fade-out when the player picks another choice
}
-- Sound effects (CM2-G18, docs/plans/CM2-G18.md, docs/AUDIO.md, client/Effects.lua): short effects from
-- Roblox's licensed audio library on the player's own client and a saved per-player effects volume
-- (profile field `effectsVolume`, rate limit Music.SetLimit in its own bucket). All PROVISIONAL.
GameConfig.SoundEffects = {
	-- agents' pick 2026-12-03; docs/AUDIO.md
	SoundIds = { Cash = 17208380755, Error = 17208353912, Notice = 17208361335 } :: { [string]: number },
	Volumes = { Cash = 0.6, Notice = 0.5, Error = 0.5 } :: { [string]: number },
	DefaultVolume = 1, -- today's click loudness
	MinGapSeconds = 0.08, -- per key
}
-- Falling snow around the camera (CM2-V2-SNOW, client/Snow.client.lua). All PROVISIONAL.
GameConfig.Snow = {
	Enabled = true,
	Rate = 60, -- particles per second
	MaxParticles = 600, -- budget: Rate x LifetimeMax must stay within it
	LifetimeMin = 5,
	LifetimeMax = 7,
	SpeedMin = 5,
	SpeedMax = 8,
	Size = 0.25,
	Transparency = 0.1,
	AreaSize = 90, -- studs, square
	HeightAbove = 30, -- studs over the camera
	MinQualityLevel = 4, -- graphics quality 1 to 3 turns snow off
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
}
-- Snowstorm every IntervalSeconds of server time; tree sales settled during it pay SaleMultiplier
-- (CM2-STORM, shared/Storm.lua). All PROVISIONAL; the first four from DECISION_LOG addendum 3.
GameConfig.Storm = {
	IntervalSeconds = 600,
	DurationSeconds = 75,
	SaleMultiplier = 2,
	WarningSeconds = 10,
	RampSeconds = 4, -- visual fade in and out
	ClientUpdateSeconds = 0.25,
	SnowRate = 300, -- particles per second at full storm, quality 7 and up (CM2-STORMPLUS)
	MidSnowRate = 160, -- quality 0 (Automatic) and 4 to 6 (CM2-STORMPLUS)
	LightSnowRate = 60, -- quality 1 to 3 (no regular snow there)
	MaxParticles = 2100, -- budget: SnowRate x Snow.LifetimeMax must stay within it
	Wind = { x = 24, y = 0, z = 7 }, -- emitter acceleration at full storm
	-- agents' pick 2026-12-03; docs/AUDIO.md
	WindSoundId = 97357579003831 :: number?,
	WindVolume = 0.55, -- in the Effects SoundGroup, so master and effects volume scale and mute it
	AtmosphereMaxDensity = 0.6, -- cap for the storm fog
	-- additive deltas at full storm on top of the day/night look (shared/LightingBlend.lua)
	Lighting = {
		CM2Atmosphere = { Density = 0.32, Haze = 3, Glare = -0.4 },
		CM2ColorCorrection = { Brightness = -0.08, Saturation = -0.12 },
		Lighting = { ExposureCompensation = -0.3 },
	},
}
-- Passers-by on the sidewalks and around the square (CM2-PEDS, shared/Passersby.lua): client-only
-- scenery. MaxCount, LowQualityCount and WalkSpeed are from DECISION_LOG addendum 3; the rest is PROVISIONAL.
GameConfig.Passersby = {
	Enabled = true,
	MaxCount = 6,
	LowQualityCount = 3,
	LowQualityBelow = 4, -- 1 <= q < 4 -> low, as Snow
	WalkSpeed = 6,
	EndPauseSeconds = 2,
	TemplateCount = 4,
	LookSeeds = { 101, 202, 303, 404 },
	SidewalkZ = 18, -- sidewalk slabs z 16-20
	SidewalkY = 0.45, -- top of the sidewalk
	SpanX = 188,
	Clearance = 2,
	MinPathLength = 20,
	WalkerHalfWidth = 1,
	CullDistance = 300,
	Square = { -- closed loop
		y = 0.35,
		points = { { x = 214, z = 28 }, { x = 256, z = 28 }, { x = 256, z = -28 }, { x = 214, z = -28 } },
		-- CM2-TRAFFIC Amendment 2: `points` crosses the car ring at (214, 0) and (256, 0); this loop runs
		-- north of it and is used while GameConfig.Traffic.Enabled.
		trafficPoints = { { x = 212, z = 27 }, { x = 258, z = 27 }, { x = 258, z = 31 }, { x = 212, z = 31 } },
	},
	Order = { "Square", "N2", "S3", "N4", "S1", "N3", "S2", "N1", "S4" },
}
-- Chimney smoke and warm interior light at the HQ art (CM2-HQFX, client/HqFx.client.lua). All PROVISIONAL.
GameConfig.HqFx = {
	Enabled = true,
	Range = 200, -- studs from the camera to the attachment
	MinQualityLevel = 4, -- graphics quality 1 to 3 turns both off, as Snow
	ScanSeconds = 1,
	MaxEmitters = 6, -- one per plot at most
	MaxLights = 6,
	MaxParticles = 120, -- budget: MaxEmitters x Smoke.Rate x Smoke.LifetimeMax must stay within it
	Smoke = {
		Rate = 3,
		LifetimeMin = 4,
		LifetimeMax = 6,
		SpeedMin = 1.5,
		SpeedMax = 2.5,
		SizeStart = 1.2,
		SizeEnd = 4,
		TransparencyStart = 0.35,
		Rise = 1.5, -- world-space upward acceleration (studs/s^2)
		SpreadAngle = 12,
		Color = { 190, 190, 195 },
		Texture = "rbxasset://textures/particles/smoke_main.dds", -- Roblox built-in
	},
	Light = { Range = 14, Brightness = 1.4, Color = { 255, 196, 120 } },
}
GameConfig.AutoPricing = {
	TargetDisplayStock = 5,
	MaxDiscountFraction = 0.15,
}
GameConfig.PersonalPlotIds = { "Plot_01", "Plot_02", "Plot_03", "Plot_04", "Plot_05", "Plot_06" }

-- Save slots per player (CM2-S1). All values are PROVISIONAL engineering choices.
GameConfig.Saves = {
	-- The spec says unlimited; this technical cap bounds the profile size and the DataStore
	-- storage quota and lies far above realistic use.
	MaxSavesPerPlayer = 50,
	NameMaxLength = 24,
	NamePayloadMaxBytes = 100,
	DefaultNameFormat = "Tree Lot %d",
	MaxPlotTeleports = 3,
	LoadAttempts = 5,
	RecentCreates = 10,
	-- Co-op saves (CM2-S2): seats per save size are OWNER DECIDED (PRODUCT_SPEC).
	Seats = { Solo = 1, Duo = 2, Trio = 3, Quad = 4 },
	-- 5-digit invite codes are OWNER DECIDED; no leading zero is PROVISIONAL.
	InviteCodeMin = 10000,
	InviteCodeMax = 99999,
	InviteClaimAttempts = 8, -- PROVISIONAL
	SharedEntryName = "Shared lot", -- PROVISIONAL
	JoinFailureLimit = { limit = 10, window = 3600 }, -- wrong codes per player
	JoinServerFailureLimit = { limit = 60, window = 60 }, -- wrong codes per server
	-- Save-to-server map (CM2-S3, PROVISIONAL): a MemoryStore HashMap entry per played save.
	-- The TTL stays below SessionLockSeconds; renewal every 30 s tolerates two misses.
	LocatorTtlSeconds = 90,
	LocatorRenewSeconds = 30,
	LocatorReleasedTtlSeconds = 30,
	LocatorAttempts = 2,
	LocatorListLookups = 8,
	LocatorCacheSeconds = 15,
	LocatorMapName = "CM2_SaveServers_v1",
	-- Teammate finder (CM2-S3): the size of a save created by a search.
	FinderDefaultSize = "Duo",
	-- Save-card summaries (CM2-SAVESTAT, all PROVISIONAL). SummaryWriteSeconds: min. gap between
	-- non-final summary writes of one save. SummaryWritesPerPass: profile writes per flush pass at
	-- most. SummaryBackfillReads: company reads per user backfill (most recently played first).
	-- SummaryBackfillUsersPerPass: users backfilled per pass.
	SummaryWriteSeconds = 300,
	SummaryWritesPerPass = 20,
	SummaryBackfillReads = 10,
	SummaryBackfillUsersPerPass = 3,
	RateLimits = {
		["Save.List"] = { limit = 20, window = 10 },
		["Save.Create"] = { limit = 5, window = 60 },
		["Save.Rename"] = { limit = 5, window = 60 },
		["Save.Delete"] = { limit = 5, window = 60 },
		["Save.Play"] = { limit = 10, window = 60 },
		-- Plot picker (CM2-PP, PROVISIONAL, same as Save.List).
		["Save.Plots"] = { limit = 20, window = 10 },
		["Save.Join"] = { limit = 5, window = 60 },
		["Save.LeaveTeam"] = { limit = 5, window = 60 },
		["Save.Team"] = { limit = 20, window = 10 },
		["Save.RemoveMember"] = { limit = 10, window = 60 },
		["Save.RegenerateCode"] = { limit = 3, window = 60 },
		["Save.SetSize"] = { limit = 5, window = 60 },
		-- Cross-server join and teammate finder (CM2-S3).
		["Save.Teleport"] = { limit = 3, window = 60 },
		["Save.FinderStart"] = { limit = 3, window = 300 },
		["Save.FinderStop"] = { limit = 5, window = 60 },
		["Save.FinderList"] = { limit = 20, window = 10 },
		["Save.FinderJoin"] = { limit = 5, window = 60 },
		-- Join from the air (CM2-SPAWN, PROVISIONAL): Lots as Save.Plots, Start as Save.Play.
		["Save.Lots"] = { limit = 20, window = 10 },
		["Save.Hold"] = { limit = 10, window = 10 },
		["Save.Release"] = { limit = 10, window = 10 },
		["Save.Start"] = { limit = 10, window = 60 },
	},
}

-- Start in two taps (CM2-KID1). JoinPadDigits: invite code length (OWNER DECIDED).
GameConfig.Start = {
	JoinPadDigits = 5,
	-- CM2-SPAWN: join from the air. AirJoin: characters wait in the air until Start.
	-- HoldSeconds: a browsing player's lot hold (PROVISIONAL). EntranceOutside: studs outside the
	-- gate pivot along the lot depth (PROVISIONAL). LotRefreshSeconds: the client's lot list
	-- refresh (PROVISIONAL).
	AirJoin = true,
	HoldSeconds = 60,
	EntranceOutside = 4,
	LotRefreshSeconds = 3,
	-- CM2-SPAWNbF: spawn settling after LoadCharacter (all PROVISIONAL). SpawnParentTimeout: s to wait
	-- for the character to enter the workspace. SpawnSettleSeconds: s watch window after the pivot.
	-- SpawnSettleRange: studs off target that trigger a re-pivot. SpawnMaxRepivots: re-pivot limit.
	SpawnParentTimeout = 10,
	SpawnSettleSeconds = 0.5,
	SpawnSettleRange = 12,
	SpawnMaxRepivots = 2,
}

local validSizes = { Small = true, Medium = true, Large = true }

-- Early-lot demand (CM2-SALE2), all PROVISIONAL (PRODUCT_SPEC "demand tuned later", GAME_DESIGN §4/§5).
-- Interest: how much a customer wants a tree by how it matches its preferred species and size.
-- Variety: VarietySingle with one displayed species, rising linearly to 1 at VarietyFullSpecies.
-- Stock: StockBase with no unreserved tree, rising linearly to 1 at AutoPricing.TargetDisplayStock.
GameConfig.Demand = {
	Interest = { Exact = 1, SameSpecies = 0.85, SameSize = 0.75, Other = 0.65 },
	VarietySingle = 0.85,
	VarietyFullSpecies = 3,
	StockBase = 0.6,
}

-- Price benchmark and pricing panel (CM2-G7, docs/REFERENCE_GAME_LIVE_TEST.md §4.3).
GameConfig.Pricing = {
	BenchmarkMultiplier = 5, -- OBSERVED for Douglas, Fraser and Blue Spruce (exactly 5 x medium wholesale); PROVISIONAL extrapolation for species without an observed card
	-- OBSERVED typical medium prices that differ from the 5 x rule (REFERENCE_GAME_LIVE_TEST §4.3, CM2-G7a).
	TypicalMediumOverride = {
		NobleFir = 184,
		-- CM2-V2-SPT: PROVISIONAL from the OBSERVED "about $1,740" shop text
		FrostcrownFir = 1740,
		HollyberrySpruce = 1740,
		-- CM2-EVENTROBUX E3: PROVISIONAL, 1740 x 1.2
		CandlelightFir = 2090,
		StarlightSpruce = 2090,
		SnowberryPine = 2090,
	} :: { [string]: number },
	Steps = { -5, -1, 1, 5 }, -- OBSERVED price buttons
	SentimentPercent = { Bargain = 85, Fair = 110, Pricey = 130 }, -- PROVISIONAL, above Pricey = TooHigh
	BudgetPercent = { Min = 85, Max = 155 }, -- PROVISIONAL customer budget vs the size benchmark
}

-- OBSERVED supplier row order, which is also the unlock order of the starter species
-- (docs/REFERENCE_GAME_LIVE_TEST.md §4.1): starters, then the HQ 2, 3 and 4 species.
-- Every key of GameConfig.Trees appears here once.
GameConfig.SpeciesOrder = {
	"DouglasFir",
	"FrasierFir",
	"NobleFir",
	"BlueSpruce",
	"BalsamFir",
	"NorwaySpruce",
	"EasternWhitePine",
	"ConcolorFir",
	"SerbianSpruce",
	"NordmannFir",
	"KoreanFir",
	"SpanishFir",
	"GoldenSpruce",
	"BlueIceCypress",
	"WeepingBlueAtlasCedar",
	"GiantNobleFir",
	-- CM2-V2-SPT: Robux special trees last (earlier supplier rolls keep their order)
	"FrostcrownFir",
	"HollyberrySpruce",
	"CandlelightFir",
	"StarlightSpruce",
	"SnowberryPine",
}

GameConfig.Trees = {
	-- Wholesale per species and size and the rarity are OBSERVED (docs/REFERENCE_GAME_LIVE_TEST.md §4.1).
	-- The typical retail price: GameConfig.typicalMediumFor (5 x medium wholesale, or an OBSERVED override; CM2-G7, CM2-G7a).
	-- Species IDs are stable save keys: "FrasierFir" keeps its ID; only the display name is "Fraser Fir".
	DouglasFir = {
		displayName = "Douglas Fir",
		rarity = "Common",
		requiredHqLevel = 1,
		evidence = GameConfig.Evidence.Observed,
		wholesale = { Small = 21, Medium = 28, Large = 41 },
	},
	FrasierFir = {
		displayName = "Fraser Fir",
		rarity = "Uncommon",
		requiredHqLevel = 1,
		evidence = GameConfig.Evidence.Observed,
		wholesale = { Small = 24, Medium = 32, Large = 46 },
	},
	NobleFir = {
		displayName = "Noble Fir",
		rarity = "Rare",
		requiredHqLevel = 1,
		evidence = GameConfig.Evidence.Observed,
		wholesale = { Small = 28, Medium = 37, Large = 54 },
	},
	BlueSpruce = {
		displayName = "Blue Spruce",
		rarity = "Uncommon",
		requiredHqLevel = 1,
		evidence = GameConfig.Evidence.Observed,
		wholesale = { Small = 32, Medium = 42, Large = 61 },
	},
	-- CM2-G9d: names and order OBSERVED (REFERENCE_GAME_LIVE_TEST §4.1 HQ 2); wholesale PROVISIONAL
	BalsamFir = {
		displayName = "Balsam Fir",
		rarity = "Common",
		requiredHqLevel = 2,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 34, Medium = 45, Large = 66 },
	},
	NorwaySpruce = {
		displayName = "Norway Spruce",
		rarity = "Uncommon",
		requiredHqLevel = 2,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 36, Medium = 48, Large = 70 },
	},
	EasternWhitePine = {
		displayName = "Eastern White Pine",
		rarity = "Uncommon",
		requiredHqLevel = 2,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 38, Medium = 51, Large = 74 },
	},
	ConcolorFir = {
		displayName = "Concolor Fir",
		rarity = "Rare",
		requiredHqLevel = 2,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 42, Medium = 56, Large = 81 },
	},
	-- CM2-G9d-c: names and order OBSERVED (REFERENCE_GAME_LIVE_TEST §4.1 HQ 3); wholesale PROVISIONAL
	SerbianSpruce = {
		displayName = "Serbian Spruce",
		rarity = "Common",
		requiredHqLevel = 3,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 45, Medium = 60, Large = 88 },
	},
	NordmannFir = {
		displayName = "Nordmann Fir",
		rarity = "Uncommon",
		requiredHqLevel = 3,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 48, Medium = 64, Large = 93 },
	},
	KoreanFir = {
		displayName = "Korean Fir",
		rarity = "Uncommon",
		requiredHqLevel = 3,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 51, Medium = 68, Large = 99 },
	},
	SpanishFir = {
		displayName = "Spanish Fir",
		rarity = "Rare",
		requiredHqLevel = 3,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 57, Medium = 76, Large = 111 },
	},
	-- CM2-G9d-c: HQ 4 names and order OBSERVED (REFERENCE_GAME_LIVE_TEST §4.1 HQ 4); wholesale PROVISIONAL
	GoldenSpruce = {
		displayName = "Golden Spruce",
		rarity = "Uncommon",
		requiredHqLevel = 4,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 66, Medium = 88, Large = 128 },
	},
	BlueIceCypress = {
		displayName = "Blue Ice Cypress",
		rarity = "Rare",
		requiredHqLevel = 4,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 72, Medium = 96, Large = 140 },
	},
	WeepingBlueAtlasCedar = {
		displayName = "Weeping Blue Atlas Cedar",
		rarity = "Rare",
		requiredHqLevel = 4,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 78, Medium = 104, Large = 152 },
	},
	GiantNobleFir = {
		displayName = "Giant Noble Fir",
		rarity = "Rare",
		requiredHqLevel = 4,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 87, Medium = 116, Large = 169 },
	},
	-- CM2-V2-SPT: Robux special trees, orderable only with the buyer's per-player unlock (R1, R2);
	-- wholesale PROVISIONAL (R3)
	FrostcrownFir = {
		displayName = "Frostcrown Fir",
		rarity = "Special",
		requiredHqLevel = 1,
		special = true,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 60, Medium = 80, Large = 115 },
	},
	HollyberrySpruce = {
		displayName = "Hollyberry Spruce",
		rarity = "Special",
		requiredHqLevel = 1,
		special = true,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 60, Medium = 80, Large = 115 },
	},
	-- CM2-EVENTROBUX E1, E3: event trees (Robux), wholesale PROVISIONAL
	CandlelightFir = {
		displayName = "Candlelight Fir",
		rarity = "Special",
		requiredHqLevel = 1,
		special = true,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 70, Medium = 95, Large = 135 },
	},
	StarlightSpruce = {
		displayName = "Starlight Spruce",
		rarity = "Special",
		requiredHqLevel = 1,
		special = true,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 70, Medium = 95, Large = 135 },
	},
	SnowberryPine = {
		displayName = "Snowberry Pine",
		rarity = "Special",
		requiredHqLevel = 1,
		special = true,
		evidence = GameConfig.Evidence.Provisional,
		wholesale = { Small = 70, Medium = 95, Large = 135 },
	},
}

GameConfig.SpecialTrees = { Interest = 1 } -- CM2-V2-SPT R4, PROVISIONAL

-- CM2-G9d D10: placement bar title, fits the 264 px plaque
GameConfig.SpeciesShortNames = {
	EasternWhitePine = "White Pine",
	SerbianSpruce = "Serb. Spruce",
	BlueIceCypress = "Ice Cypress",
	WeepingBlueAtlasCedar = "Atlas Cedar",
	GiantNobleFir = "Giant Noble",
	HollyberrySpruce = "Hollyberry", -- CM2-V2-SPT
	CandlelightFir = "Candlelight", -- CM2-EVENTROBUX
	StarlightSpruce = "Starlight", -- CM2-EVENTROBUX
}

function GameConfig.isValidSize(size: unknown): boolean
	return type(size) == "string" and validSizes[size] == true
end

function GameConfig.typicalMediumFor(speciesId: unknown): number?
	if type(speciesId) ~= "string" then
		return nil
	end
	local tree = GameConfig.Trees[speciesId]
	if not tree then
		return nil
	end
	local override = GameConfig.Pricing.TypicalMediumOverride[speciesId]
	if override ~= nil then
		return override
	end
	return tree.wholesale.Medium * GameConfig.Pricing.BenchmarkMultiplier
end

function GameConfig.wholesaleFor(species: unknown, size: unknown): number?
	if type(species) ~= "string" or not GameConfig.isValidSize(size) then
		return nil
	end
	local tree = GameConfig.Trees[species]
	return tree and tree.wholesale[size] or nil
end

-- CM2-V2-SPT: a Robux special tree species (a Trees entry with special = true).
function GameConfig.isSpecial(speciesId: unknown): boolean
	if type(speciesId) ~= "string" then
		return false
	end
	local tree = GameConfig.Trees[speciesId]
	return tree ~= nil and (tree :: any).special == true
end

-- CM2-G9d: species gate by HQ level (a missing requiredHqLevel counts as 1).
-- CM2-V2-SPT: a special species needs its entry in `specials` (the save's runtime unlock set) instead.
function GameConfig.speciesUnlocked(speciesId: unknown, hqLevel: number, specials: { [string]: boolean }?): boolean
	if type(speciesId) ~= "string" then
		return false
	end
	local tree = GameConfig.Trees[speciesId]
	if not tree then
		return false
	end
	if (tree :: any).special == true then
		return specials ~= nil and specials[speciesId] == true
	end
	return (tree.requiredHqLevel or 1) <= hqLevel
end

-- SpeciesOrder filtered to the species unlocked at hqLevel (specials: see speciesUnlocked).
function GameConfig.unlockedSpecies(hqLevel: number, specials: { [string]: boolean }?): { string }
	local list = {}
	for _, speciesId in GameConfig.SpeciesOrder do
		if GameConfig.speciesUnlocked(speciesId, hqLevel, specials) then
			table.insert(list, speciesId)
		end
	end
	return list
end

-- SpeciesOrder filtered to the species that unlock exactly at hqLevel; special species never (CM2-V2-SPT).
function GameConfig.speciesAtHqLevel(hqLevel: number): { string }
	local list = {}
	for _, speciesId in GameConfig.SpeciesOrder do
		local tree = GameConfig.Trees[speciesId]
		if tree and (tree :: any).special ~= true and (tree.requiredHqLevel or 1) == hqLevel then
			table.insert(list, speciesId)
		end
	end
	return list
end

-- CM2-V2-SPT: an array of strings as a set of its special species entries; anything else -> {}.
function GameConfig.specialSet(list: unknown): { [string]: boolean }
	local set = {}
	if type(list) ~= "table" then
		return set
	end
	for _, value in ipairs(list :: { any }) do
		if GameConfig.isSpecial(value) then
			set[value] = true
		end
	end
	return set
end

-- D10: the short name if one is set, else the display name, else "".
function GameConfig.speciesShortName(speciesId: unknown): string
	if type(speciesId) ~= "string" then
		return ""
	end
	local short = GameConfig.SpeciesShortNames[speciesId]
	if short ~= nil then
		return short
	end
	local tree = GameConfig.Trees[speciesId]
	return if tree then tree.displayName else ""
end

-- CM2-G9c: the Lot Manager's computer job (docs/plans/CM2-G9c.md); all PROVISIONAL.
GameConfig.LotManagerJob = {
	OrderIntervalSeconds = 20, -- one order attempt per 20 s at the computer
	FirstOrderSeconds = 2, -- first attempt this long after reaching the computer
	ReorderBelowTrees = 6, -- orders only while bays + open orders hold fewer trees
	DeskOffset = 1.4, -- studs in front of the ComputerSpot (CM2-13D keep-clear), times FitScale
	DoorFallbackZ = 12, -- lot-frame z of the door when the HQ has no Entrance attachment
	FallbackPost = { x = 12, z = 4 }, -- no HQ computer: stands here (outside every NpcPath obstacle)
	FallbackFacing = { x = 0, z = 4 },
	RequestPrefix = "lotmanager:",
}

GameConfig.Employees = {
	Cashier = { hireCost = 1200, role = "Checkout", maxCount = 1, evidence = GameConfig.Evidence.Observed },
	LotWorker = {
		hireCost = 1800,
		role = "DeliveryStockingLoading",
		maxCount = 1,
		evidence = GameConfig.Evidence.Observed,
	},
	-- CM2-STAFF2: the second all-round Lot Worker; cost PROVISIONAL (DECISION_LOG 2026-12-03).
	LotWorker2 = {
		hireCost = 2400,
		role = "DeliveryStockingLoading",
		maxCount = 1,
		evidence = GameConfig.Evidence.Provisional,
	},
	-- CM2-NET3: nets sold trees at the manual machine; PROVISIONAL (DECISION_LOG 2026-11-30).
	Netter = { hireCost = 1500, role = "NettingTrees", maxCount = 1, evidence = GameConfig.Evidence.Provisional },
	-- CM2-25/26: hireable at HQ 4 since CM2-G9a; avatar and computer job come with CM2-G9c.
	LotManager = {
		hireCost = 1250000,
		role = "OrderingAtComputer",
		maxCount = 1,
		requiredHqTier = 4,
		evidence = GameConfig.Evidence.Observed,
	},
	-- CM2-G9d-b: the Cashiers of checkout stations 2 (HQ 2) and 3 (HQ 4); PROVISIONAL (DECISION_LOG D7).
	Cashier2 = {
		hireCost = 1200,
		role = "Checkout",
		maxCount = 1,
		requiredHqTier = 2,
		evidence = GameConfig.Evidence.Provisional,
	},
	Cashier3 = {
		hireCost = 1200,
		role = "Checkout",
		maxCount = 1,
		requiredHqTier = 4,
		evidence = GameConfig.Evidence.Provisional,
	},
}

-- Visible staff at work, energy and the break area (CM2-25/26, docs/archive/plans/CM2-25-26a.md). All
-- values are PROVISIONAL unless marked. Points are in the lot frame (x from the plot centre, z
-- toward the road). No wages: staff cost only the one-time hire.
GameConfig.Staff = {
	Roles = { "Cashier", "LotWorker", "LotManager", "Netter", "LotWorker2", "Cashier2", "Cashier3" }, -- index = rest point
	-- LotManager: CM2-G9c; LotWorker2: CM2-STAFF2; Cashier2/3: CM2-G9d-b
	WorkingRoles = { "Cashier", "LotWorker", "Netter", "LotWorker2", "LotManager", "Cashier2", "Cashier3" },
	-- CM2-NET3, CM2-STAFF2, CM2-G9d-b: saved only once hired or refilled; nil = 0 hired, full energy; no schema bump.
	OptionalRoles = { Netter = true, LotWorker2 = true, Cashier2 = true, Cashier3 = true },
	-- CM2-G9d-b: the Cashier of each checkout station (index = station).
	StationCashiers = { "Cashier", "Cashier2", "Cashier3" },
	-- The Lot Worker's carrier ID on customer orders; Roblox UserIds are >= 1 live, Studio test
	-- players <= -1 and the playtest shadows 999999999001/2.
	CarrierUserId = 0,
	-- CM2-NET3: the Netter's carrier ID; never a live UserId, the Studio players -1..-8,
	-- CompanyNetting.TEST_HOLDER -999999 or the playtest shadows.
	NetterCarrierUserId = -999998,
	-- CM2-STAFF2: the second Lot Worker's carrier ID; never a live UserId, the Studio players,
	-- CompanyNetting.TEST_HOLDER -999999, the Netter -999998 or the playtest shadows.
	LotWorker2CarrierUserId = -999997,
	MaxPerPlot = 7,
	MaxPerServer = 42, -- = 6 plots x 7
	TickSeconds = 0.25,
	EnergySaveSeconds = 15,
	RespawnSeconds = 5,
	-- CM2-HOTFIX4: a lost avatar is replaced
	LostDropStuds = 25,
	LostRadiusStuds = 150,
	RestMaxSeconds = 60,
	-- "Gentle" fatigue: work ~6.7 min, break ~40 s plus walks.
	Energy = { Max = 100, DrainPerSecond = 0.2, RestPerSecond = 2, TiredAt = 20, RestedAt = 100 },
	VacatedSpotCap = 20,
	LotWorkerPost = { x = 26, z = 5 }, -- faces { x = 0, z = 5 }
	LotWorker2Post = { x = 24, z = 5 }, -- CM2-STAFF2; faces { x = 0, z = 5 }
	BayApproachX = 26.5, -- bay z = -22 + 6 (i - 1) (WorldService BAY_FIRST_DEPTH / BAY_DEPTH_STEP)
	-- CM2-NET4 R5: ApproachZ 9 -> 17, the electric machine's output rack covers z 9
	Pickup = { FirstX = 23, Step = 4.5, ApproachZ = 17 }, -- WorldService pickup row x 23 + 4.5 (space - 1), z 13
	NettingApproach = { x = 28, z = 4.5 }, -- CM2-NET1: outside the inflated Bays/Netting boxes
	-- CM2-NET4: staff stand here to drop into the input rack and take from the output rack
	InputRackApproach = { x = 28, z = 4.5 },
	OutputRackApproach = { x = 28, z = 9 },
	-- Square HalfSize * 2 on a side; Logs and RestPoints in the area frame.
	BreakArea = {
		HalfSize = 4,
		Candidates = { { x = -32, z = -20 }, { x = -32, z = -4 }, { x = 25.5, z = -22 }, { x = -32, z = 4 } },
		Logs = { { x = 0, z = 2.4 }, { x = -2.4, z = 0 }, { x = 2.4, z = 0 }, { x = 0, z = -2.4 } }, -- 4th: CM2-NET3
		RestPoints = {
			{ x = 0, z = 3.6 },
			{ x = -3.6, z = 0 },
			{ x = 3.6, z = 0 },
			{ x = 0, z = -3.6 },
			{ x = 2.6, z = 2.6 }, -- 5th: CM2-STAFF2, standing, no log
			{ x = -2.6, z = 2.6 }, -- 6th, 7th: CM2-G9d-b, standing, no log
			{ x = 2.6, z = -2.6 },
		},
	},
	-- Uniform in our palette (ArtPalette RoofGreen, MetalDark, GoldAccent, FabricCream, RoofRed).
	Uniform = {
		Coat = { 58, 104, 88 },
		Pants = { 52, 58, 64 },
		Scarf = { 214, 170, 72 },
		Apron = { 232, 220, 196 },
		Boots = { 78, 50, 32 },
		Skin = { 234, 184, 146 },
		Beanie = {
			Cashier = { 214, 170, 72 },
			LotWorker = { 170, 46, 46 },
			LotWorker2 = { 170, 46, 46 }, -- CM2-STAFF2: same red as the Lot Worker
			LotManager = { 52, 58, 64 },
			Netter = { 72, 112, 168 }, -- CM2-NET3: winter blue
			Cashier2 = { 214, 170, 72 }, -- CM2-G9d-b: same gold as the Cashier
			Cashier3 = { 214, 170, 72 },
		},
	},
}

-- Progression ladder (CM2-G9a, docs/archive/plans/CM2-G9a.md): lot expansion, parking and HQ tiers.
-- O = OBSERVED (REFERENCE_GAME_LIVE_TEST §4.4/§4.5), P = PROVISIONAL; unmarked values are P.
local O, P = GameConfig.Evidence.Observed, GameConfig.Evidence.Provisional
-- HQ level -> required parking tier. PROVISIONAL, owner to confirm (DECISION_LOG 2026-11-28 amendment); change only this line.
local HQ_PARKING_GATE = { 1, 2, 3, 4 }
GameConfig.Progression = {
	-- Index = level bought; level 0 is the Starter Lot (O). Each level adds
	-- Placement.BackDepthPerLevel of depth and Receiving.StoragePerLotExpansion storage.
	LotExpansion = {
		maxLevel = 6,
		levels = {
			{ id = "BackLot", cashCost = 1200, requiredReputation = 0, requiredHqLevel = 1, evidence = O },
			{ id = "SpruceCorner", cashCost = 2800, requiredReputation = 400, requiredHqLevel = 2, evidence = P }, -- CM2-28: tuned by EconomySim_Test (was 5000)
			{ id = "WoodlandEdge", cashCost = 8300, requiredReputation = 600, requiredHqLevel = 2, evidence = P }, -- CM2-28: tuned by EconomySim_Test (was 15000)
			{ id = "PineClearing", cashCost = 38000, requiredReputation = 1200, requiredHqLevel = 3, evidence = P }, -- CM2-28: tuned by EconomySim_Test (was 100000)
			{ id = "SnowyMeadow", cashCost = 95000, requiredReputation = 2000, requiredHqLevel = 3, evidence = P }, -- CM2-28: tuned by EconomySim_Test (was 250000)
			{ id = "ForestGlade", cashCost = 380000, requiredReputation = 3500, requiredHqLevel = 4, evidence = P }, -- CM2-28: tuned by EconomySim_Test (was 1000000)
		},
	},
	-- OWNER DECIDED 2026-11-28 (CM2-PARK): one space per tier; tier 4 is the last (Npc.MaxPerPlot is 4).
	Parking = {
		maxTier = 4,
		maxSpaces = 4,
		tiers = {
			{ spaces = 1, cashCost = 0, requiredReputation = 0, evidence = GameConfig.Evidence.OwnerDecided },
			{ spaces = 2, cashCost = 400, requiredReputation = 0, evidence = GameConfig.Evidence.OwnerDecided },
			{ spaces = 3, cashCost = 1200, requiredReputation = 0, evidence = GameConfig.Evidence.OwnerDecided },
			{ spaces = 4, cashCost = 4200, requiredReputation = 0, evidence = GameConfig.Evidence.OwnerDecided },
		},
	},
	HqParkingGate = HQ_PARKING_GATE,
	-- Footprints and heights are the CM2-13a art targets (lot frame), centred on the stand (-8, -4).
	-- Tiers 3 and 4 map the reference's "Christmas Market Chalet" and "Christmas Lodge" (costs unseen).
	HQ = {
		maxLevel = 4,
		tiers = {
			{
				id = "SalesTent",
				cashCost = 0,
				requiredReputation = 0,
				requiredLotExpansion = 0,
				requiredParkingTier = HQ_PARKING_GATE[1], -- P
				newSpecies = 0,
				checkoutStations = 1,
				employeeCapacity = 3, -- OWNER DECIDED 2026-12-03 (CM2-STAFF2; reference 2)
				customerPatienceBonus = 0,
				unlocksLotManager = false,
				unlocksWorkshop = false,
				footprint = { minX = -18, maxX = 2, minZ = -11, maxZ = 3 },
				eave = 7.5,
				height = 10,
				evidence = O,
			},
			{
				id = "TimberPavilion",
				cashCost = 2500, -- O
				requiredReputation = 250, -- O
				requiredLotExpansion = 1, -- O
				requiredParkingTier = HQ_PARKING_GATE[2], -- P
				newSpecies = 4, -- O
				checkoutStations = 2, -- O
				employeeCapacity = 4, -- OWNER DECIDED 2026-12-03 (CM2-STAFF2; reference 3)
				customerPatienceBonus = 0.12, -- O
				unlocksLotManager = false,
				unlocksWorkshop = false,
				footprint = { minX = -20, maxX = 4, minZ = -13, maxZ = 5 },
				eave = 8,
				height = 13,
				evidence = O,
			},
			{
				id = "AlpineHut",
				cashCost = 28000, -- CM2-28: tuned by EconomySim_Test (was 50000)
				requiredReputation = 1000,
				requiredLotExpansion = 3,
				requiredParkingTier = HQ_PARKING_GATE[3], -- P
				newSpecies = 4,
				checkoutStations = 2, -- O
				employeeCapacity = 5, -- O
				customerPatienceBonus = 0.20,
				unlocksLotManager = false,
				unlocksWorkshop = false,
				footprint = { minX = -22, maxX = 6, minZ = -14, maxZ = 6 },
				eave = 8.5,
				height = 16,
				evidence = P,
			},
			{
				id = "MountainChalet",
				cashCost = 230000, -- CM2-28: tuned by EconomySim_Test (was 600000)
				requiredReputation = 3000,
				requiredLotExpansion = 5,
				requiredParkingTier = HQ_PARKING_GATE[4], -- P
				newSpecies = 4,
				checkoutStations = 3,
				employeeCapacity = 6,
				customerPatienceBonus = 0.30,
				unlocksLotManager = true,
				unlocksWorkshop = true,
				footprint = { minX = -23.8, maxX = 7.8, minZ = -15.8, maxZ = 7.8 },
				eave = 13,
				height = 20,
				evidence = P,
			},
		},
	},
	-- Content is "Coming soon" (PRODUCT_SPEC): no cost, no action.
	Workshop = {
		id = "ElfWorkshop",
		requiredHqLevel = 4,
		requiresLotManager = true,
		evidence = GameConfig.Evidence.OwnerDecided,
	},
}

-- Customer cars, parking and order pickup (docs/REFERENCE_GAME_LIVE_TEST.md §3).
GameConfig.Customers = {
	-- OWNER DECIDED 2026-11-28 (CM2-PARK): parking tier 1 holds 1 customer car (replaces the observed 2).
	BaseParkingSpaces = 1,
	-- PROVISIONAL: how long a paid customer waits at the car for the tree.
	PickupPatienceSeconds = 120,
	-- OBSERVED by arithmetic (REFERENCE header table)
	SaleReputation = 0,
	MissedPickupReputationPenalty = 1,
	-- Server-side reach check for carry/load interactions, in studs.
	InteractDistance = 16,
	MaxOpenCustomerOrders = 8,
	-- CM2-CHECKOUTCARRY (OWNER DECIDED 2026-12-05): false = today's pickup row and the handsFull refusal
	CheckoutCarry = true,
	-- PROVISIONAL: lot-frame spots per parking space next to the counter (inside KeepClear Checkout)
	CounterPickup = {
		Spots = { { x = -9.5, z = 14.5 }, { x = -9.5, z = 18 }, { x = -6.5, z = 14.5 }, { x = -6.5, z = 18 } },
		Approach = { { x = -7.5, z = 14.5 }, { x = -7.5, z = 18 }, { x = -4.5, z = 14.5 }, { x = -4.5, z = 18 } },
	},
	-- Walking customer NPCs (CM2-N1). All values are PROVISIONAL unless marked. Every point
	-- is in the lot frame (x from the plot centre, z toward the road).
	Npc = {
		MaxPerPlot = 4, -- = Progression.Parking.maxSpaces
		MaxPerServer = 24, -- = 6 plots x 4
		ArrivalIntervalSeconds = 5,
		TickSeconds = 0.2,
		WalkSpeed = 10,
		ArriveRadius = 1.5,
		ReissueSeconds = 2,
		Clearance = 3, -- Fix round 1: covers the ~2.1-stud half-width of a scaled R15 avatar
		CounterClearance = 1.5, -- keeps queue slot 1 (z 19.5) outside the counter box (maxZ 17.5)
		CornerRadius = 1, -- intermediate waypoints advance within this radius (Fix round 1)
		CarArriveSeconds = 2.5,
		CarArriveCapSeconds = 30, -- CM2-TRAFFIC: the longest Arriving (the car is force-parked then)
		LegTimeoutSeconds = 20,
		BrowseStopsMin = 2, -- PROVISIONAL (CM2-BROWSE, owner Addendum 2 ruling 4)
		BrowseStopsMax = 4, -- PROVISIONAL (CM2-BROWSE, owner Addendum 2 ruling 4)
		BrowsePauseSeconds = 1.5, -- PROVISIONAL (CM2-BROWSE, owner Addendum 2 ruling 4): the look at each tree
		BrowseLegTimeoutSeconds = 15, -- PROVISIONAL: lot diagonal ~130 studs at WalkSpeed 10
		BrowseMaxSeconds = 70, -- >= BrowseStopsMax x (BrowseLegTimeoutSeconds + BrowsePauseSeconds) = 66
		-- PROVISIONAL, lot frame: right of the bays seen from the lot facing them (+z).
		-- CM2-NET1 places the machine inside this box or moves the box.
		BrowseNettingZone = { minX = 30, maxX = 40, minZ = 0, maxZ = 10 },
		PickUpSeconds = 1,
		QueuePatienceSeconds = 90, -- from entering Queued (CM2-N2); reference walk-out time not measured
		CashierCheckoutSeconds = 3, -- a hired Cashier serves the counter after this long (CM2-N2)
		CheckoutMinIntervalSeconds = 0.25, -- per-player checkout prompt interval (CM2-N2)
		WaitAtCarExtraSeconds = 10,
		DepartSeconds = 2.5,
		-- >= 30 + 4 x 20 + 70 + 1 + 117 + 3 + 120 + 10 = 431 (CM2-BROWSE; CM2-TRAFFIC: Arriving up to CarArriveCapSeconds)
		MaxVisitSeconds = 450,
		-- >= 70 + 2 x 20 + 1 + 117 + 3 = 231: held from the browse start, HQ 4 patience (CM2-G9a, CM2-BROWSE)
		ReservationSeconds = 235,
		ThanksSeconds = 3, -- the "Thanks so much!" text is OBSERVED
		LoadSeconds = 60, -- default length of a load-test run (Amendment 1)
		Path = {
			StaffDepth = 14, -- the cashier behind the counter (CM2-LOTLAY: counter at the HQ front)
			-- CM2-LOTLAY (PROVISIONAL): the queue is an L toward the gate; slot 1 = art Checkout1
			QueueSlots = { { x = -14, z = 19.5 }, { x = -14, z = 23 }, { x = -10.5, z = 23 }, { x = -7, z = 23 } },
			EntryX = { -1.5, 1.5, -3.5, 3.5 }, -- the entry point inside the gate, per parking space
			EntryDepth = 20,
			ApproachGap = 0.8,
			Counter = { minX = -16.5, maxX = -11.5, minZ = 15.5, maxZ = 17.5 }, -- counter body 5 x 2 at (-14, 16.5), facing the road
			-- CM2-G9d-b (PROVISIONAL, D1/D2): stations 2 and 3; station 2 mirrors station 1 across the gate,
			-- station 3 stands left of station 1; each queue is an L (station 2 toward, 3 away from the gate).
			ExtraStations = {
				[2] = {
					Counter = { minX = 11.5, maxX = 16.5, minZ = 15.5, maxZ = 17.5 },
					QueueSlots = { { x = 14, z = 19.5 }, { x = 14, z = 23 }, { x = 10.5, z = 23 }, { x = 7, z = 23 } },
				},
				[3] = {
					Counter = { minX = -24.5, maxX = -19.5, minZ = 15.5, maxZ = 17.5 },
					QueueSlots = {
						{ x = -22, z = 19.5 },
						{ x = -22, z = 23 },
						{ x = -25.5, z = 23 },
						{ x = -29, z = 23 },
					},
				},
			},
		},
		Look = { -- RGB, own palette
			Skin = { { 255, 220, 190 }, { 234, 184, 146 }, { 198, 140, 98 }, { 141, 94, 62 }, { 96, 64, 44 } },
			Coat = {
				{ 170, 46, 46 },
				{ 46, 107, 69 },
				{ 57, 96, 150 },
				{ 214, 170, 72 },
				{ 122, 78, 44 },
				{ 232, 220, 196 },
				{ 88, 60, 120 },
			},
			Pants = { { 52, 58, 64 }, { 70, 70, 76 }, { 40, 52, 84 }, { 96, 72, 52 } },
			Scarf = { { 226, 222, 210 }, { 170, 46, 46 }, { 46, 107, 69 }, { 214, 170, 72 }, { 57, 96, 150 } }, -- also mittens
			Beanie = { { 170, 46, 46 }, { 240, 244, 248 }, { 46, 107, 69 }, { 57, 96, 150 }, { 214, 170, 72 } },
			Boots = { 78, 50, 32 },
			Scales = { 0.92, 0.96, 1.0, 1.04 },
		},
		VipLook = { -- CM2-VIPLOOK: the rich VIP guest, own palette (RGB)
			Skin = { 234, 184, 146 },
			Coat = { 30, 28, 38 }, -- near-black
			Pants = { 36, 36, 44 },
			Scarf = { 226, 186, 60 }, -- gold scarf, also gloves
			Hat = { 18, 18, 22 },
			HatBand = { 226, 186, 60 },
			Fur = { 242, 236, 224 }, -- cream fur collar
			Boots = { 22, 18, 16 },
			Glasses = { 12, 12, 14 },
			Scale = 1.04,
		},
		-- Roblox's first-party default R15 animations.
		Animations = { Walk = "rbxassetid://507777826", Idle = "rbxassetid://507766388" },
		CollisionGroups = {
			Npc = "CustomerNpc",
			Tree = "LotTree",
			Player = "PlayerCharacter",
			Structure = "LotStructure", -- stand, counter and receiving bays (Fix round 1)
		},
	},
}

-- Road traffic (CM2-TRAFFIC, docs/plans/CM2-TRAFFIC.md; shared/TrafficPath.lua, TrafficSim.lua): customer
-- cars drive the village road into their space and back out; ambient cars drive the loop.
-- Behaviour OWNER DECIDED 2026-11-28 (d); values PROVISIONAL. Enabled = false gives the old 2-s drive.
GameConfig.Traffic = {
	Enabled = true,
	SpawnX = -480, -- loop start (E lane) and end (W lane)
	QueueRoom = 75, -- spawn queue behind SpawnX
	LaneZ = 5, -- keep right: eastbound z +5, westbound z -5
	RingJoinX = 190,
	RingCenterX = 235, -- round the village tree
	RingRadius = 21,
	CruiseSpeed = 45,
	RingSpeed = 20,
	TurnSpeed = 15,
	ParkSpeed = 8,
	ReverseSpeed = 8,
	Accel = 20,
	Decel = 30,
	CarLength = 9,
	CarHalfWidth = 2.5,
	Gap = 4,
	Lookahead = 80,
	RightTurnRadius = 10,
	LeftTurnRadius = 20,
	StraightDepth = 60, -- lot depth where a leg's arc ends and its straight starts
	CrossWindow = 70,
	MergeWindow = 60,
	GrantTimeoutSeconds = 10,
	ExitWaitCapSeconds = 30, -- CM2-TRAFFIC Amendment 4: longest WaitExit in total (a queued wait restarts GrantTimeout)
	StuckSeconds = 15,
	MaxMovingCars = 28,
	AmbientCount = 4,
	AmbientSpawnSeconds = 8,
	AmbientHeadroom = 8,
	TickSeconds = 1 / 30,
	SampleStep = 1,
	-- CM2-TRAFFIC Amendment 3 (PROVISIONAL): one load arrival per this many seconds (busy test, trafficLoad).
	LoadSpawnSeconds = 3.3,
	-- CM2-BUS: OWNER DECIDED 2026-12-03 bus with passengers, values PROVISIONAL. Runs only while
	-- Traffic.Enabled, Bus.Enabled and the traffic mode is "road".
	Bus = {
		Enabled = true,
		Length = 14,
		HalfWidth = 2.3,
		StopXE = 176, -- eastbound stop, serves plots 4-6
		StopXW = -176, -- westbound stop, serves plots 1-3
		DwellSeconds = 8,
		RespawnSeconds = 5,
		DoorSide = 2.8,
		DoorForward = 2.4,
		ShareEvery = 3, -- 1 in 3 due arrivals of an eligible lot rides the bus
		MaxPendingPerPlot = 2,
		PendingSeconds = 120,
		MaxPassengersPerStop = 3,
		WalkLegSeconds = 45,
		WaitSeconds = 150,
		BoardSeconds = 5,
	},
}

-- VIP guest (CM2-VIP, docs/plans/CM2-VIP.md; server/Services/VipGuestService.lua): OWNER DECIDED 2026-12-03
-- (5 Robux, 10x, first at the start then every 10 min, sports car); timings PROVISIONAL.
-- WaitSeconds 60 and Send away: owner 2026-12-06 (CM2-VIPDISMISS).
GameConfig.VipGuest = {
	Enabled = true,
	FirstDelaySeconds = 20,
	IntervalSeconds = 600,
	WaitSeconds = 60, -- OWNER DECIDED 2026-12-06 (was 90)
	PaidRetrySeconds = 30,
	PriceMultiplier = 10,
	PendingCap = 20,
	PromptDistance = 12,
	PaidQueuePatienceSeconds = 270,
	TickSeconds = 1,
	DismissLimit = { limit = 3, window = 10 }, -- PROVISIONAL, per player (CM2-VIPDISMISS)
}

-- VIP Night (CM2-EVENTVIP, docs/plans/CM2-EVENTVIP.md): OWNER DECIDED 2026-12-07 (base chat). UTC seconds;
-- the owner may move the window or change PriceMultiplier (integer 2..10); only these numbers change.
GameConfig.EventVip = {
	Enabled = true,
	AnnounceAt = 1797004800, -- Fri 2026-12-11 16:00 UTC
	StartsAt = 1797091200, -- Sat 2026-12-12 16:00 UTC
	EndsAt = 1797109200, -- Sat 2026-12-12 21:00 UTC
	PriceMultiplier = 3,
	ClientUpdateSeconds = 0.5,
	PublishSeconds = 1,
}

-- Lot appeal (CM2-35a, docs/plans/CM2-35a.md; shared/Appeal.lua): builds only while the save is loaded.
GameConfig.Appeal = {
	MaxToleranceBonus = 0.02, -- OBSERVED "+2 % higher" at 100 % appeal
	DisplayCapBase = 16, -- OBSERVED "x/16" on the Starter Lot
	DisplayCapPerLotLevel = 8, -- PROVISIONAL "more land makes room for more"
	KindsCap = 8, -- OBSERVED "x/8"
	DisplayWeight = 0.5, -- PROVISIONAL
	KindsWeight = 0.5, -- PROVISIONAL
	RisePerMinute = 2, -- PROVISIONAL percent points per loaded minute ("builds up slowly")
	FallPerMinute = 4, -- PROVISIONAL
	MaxStepSeconds = 5, -- one advance never counts more (no offline growth; matches DayCycle.MaxTickSeconds)
}

-- Saved sales stats (CM2-35a; shared/SalesStats.lua), bounded.
GameConfig.SalesStats = { MaxDays = 30, MaxSpecies = 32, BestSellers = 5, ChartDays = 7 }

-- Decor appeal (CM2-35c, docs/plans/CM2-35c.md; shared/DecorAppeal.lua). All PROVISIONAL (CM2-28).
-- CM2-DECORECON-a: 1 point = 1 % more customers; the 10 strongest placed items count, capped at Cap.
GameConfig.DecorAppeal = {
	Cap = 80,
	PointsDivisor = 40,
	MinPoints = 1,
	MaxPoints = 3,
	Overrides = {
		MarketGiftPile = 2,
		MarketSnowyBench = 3,
		MarketFirewoodStack = 4,
		MarketSkateSign = 5,
		MarketSantaMailbox = 6,
		MarketLanternRow = 8,
		MarketLightArch = 10,
		MarketCarouselHorse = 12,
		MarketChristmasPyramid = 15,
		-- CM2-SEASON2-c: Winter decor
		WinterSnowLantern = 2,
		WinterIceSculpture = 6,
		WinterCountdownClock = 12,
		WinterSnowCastle = 15,
		-- CM2-DECORECON-b: premium decor (Robux)
		DecorLanternBoardwalk = 10,
		DecorFarmTruck = 12,
		DecorSnowGlobe = 13,
		DecorWorkshopElf = 13,
		DecorToyTrain = 16,
		DecorSnowMaker = 16,
		DecorFatherChristmas = 16,
		DecorPhotoCorner = 20,
		DecorVillageExpress = 25,
	} :: { [string]: number },
	CustomerPercentPerPoint = 1,
	CountedItems = 10,
	MaxSightseerRate = 0.25, -- sightseer arrivals per pass at 100 %
	SightseersEnabled = true, -- R7 kill switch
	Stops = 2,
	LookSeconds = 4,
	StandGap = 2,
	TipChance = 0.5,
	TipMin = 5,
	TipMax = 20,
	MaxTipsPerMinute = 6,
}

-- Day/night per save (CM2-G12a, docs/archive/plans/CM2-G12a.md): an 18-minute game day that runs only
-- while the save is loaded (shared/DayCycle.lua).
GameConfig.DayCycle = {
	DaySeconds = 720, -- OWNER DECIDED
	NightSeconds = 360, -- OWNER DECIDED
	DayStartClockTime = 6, -- PROVISIONAL
	NightStartClockTime = 18, -- PROVISIONAL
	NightArrivalRate = 0.5, -- PROVISIONAL
	TwilightSeconds = 30, -- PROVISIONAL
	TickSeconds = 1,
	MaxTickSeconds = 5, -- a longer server hitch counts as 5 s
	SyncSeconds = 30,
	ClientUpdateSeconds = 0.5,
	DefaultClockTime = 14, -- PROVISIONAL: a player without an active save
	NightLightTag = "NightLight",
	NightGlowTag = "NightGlow", -- CM2-VIBE3W: parts that switch to Neon at night (string-light bulbs)
	LampLight = { range = 16, brightness = 1.5 }, -- PROVISIONAL
	PlotLight = { range = 14, brightness = 1.2 }, -- PROVISIONAL
	GateLight = { range = 12, brightness = 1.2 }, -- PROVISIONAL (CM2-GATEW)
	StringLight = { range = 8, brightness = 0.8 }, -- PROVISIONAL (CM2-VIBE3W)
}

-- String lights on the lot fence and the gate (CM2-VIBE3W, PROVISIONAL): a bulb is a ball of
-- BulbDiameter; the rail bulbs sit BulbsPerRail per rail BulbSpacing apart at RailBulbY above the
-- fence base, the gate carries GateBulbs at GateBulbY. Colours are ArtPalette keys; the client
-- switches NightGlow parts from DayMaterial to NightMaterial at night. LitRuns are the fence boxes
-- whose middle bulb also carries a PointLight (DayCycle.StringLight).
GameConfig.StringLights = {
	BulbDiameter = 0.28,
	BulbsPerRail = 5,
	BulbSpacing = 1.2,
	RailBulbY = 4.10,
	GateBulbs = 13,
	GateBulbY = 12.46,
	Colors = { "BulbWarm", "BulbAmber", "BulbRed", "BulbGreen" },
	DayMaterial = "SmoothPlastic",
	NightMaterial = "Neon",
	LitRuns = { "FrontLeft", "FrontRight" },
}

-- Light and colour pass (CM2-VIBE1, docs/plans/CM2-VIBE1.md), all PROVISIONAL engineering look values.
-- Static + Day.Lighting + Day.CM2* mirror the `Lighting` node of default.project.json and
-- release.project.json (a headless check keeps them equal); the client blends Day -> Night through
-- shared/LightingBlend.lua by DayCycle.nightBlend. Colours are { r, g, b } 0-255.
GameConfig.Lighting = {
	EffectsMinQualityLevel = 4, -- quality 1-3: Bloom and SunRays off (as Snow)
	Classes = {
		CM2Atmosphere = "Atmosphere",
		CM2ColorCorrection = "ColorCorrectionEffect",
		CM2Bloom = "BloomEffect",
		CM2SunRays = "SunRaysEffect",
	},
	Static = {
		Technology = "Future",
		GlobalShadows = true,
		ShadowSoftness = 0.25,
		Brightness = 2.2,
		EnvironmentDiffuseScale = 0.6,
		EnvironmentSpecularScale = 0.4,
	},
	Day = {
		Lighting = {
			Ambient = { 90, 95, 110 },
			OutdoorAmbient = { 150, 145, 140 },
			ExposureCompensation = -0.15,
		},
		CM2Atmosphere = {
			Density = 0.25,
			Offset = 0.2,
			Color = { 222, 228, 238 },
			Decay = { 170, 190, 215 },
			Glare = 0.4,
			Haze = 1.2,
		},
		CM2ColorCorrection = {
			Brightness = 0.02,
			Contrast = 0.12,
			Saturation = 0.22,
			TintColor = { 255, 244, 230 },
		},
		CM2Bloom = { Intensity = 0.3, Size = 24, Threshold = 1.3 },
		CM2SunRays = { Intensity = 0.08, Spread = 0.6 },
	},
	Night = {
		Lighting = {
			Ambient = { 60, 70, 100 },
			OutdoorAmbient = { 70, 80, 110 },
			ExposureCompensation = 0.35,
		},
		CM2Atmosphere = {
			Density = 0.3,
			Offset = 0.15,
			Color = { 60, 70, 100 },
			Decay = { 40, 50, 80 },
			Glare = 0,
			Haze = 0.8,
		},
		CM2ColorCorrection = {
			Brightness = 0.04,
			Contrast = 0.08,
			Saturation = 0.05,
			TintColor = { 215, 225, 255 },
		},
		CM2Bloom = { Intensity = 0.7, Size = 28, Threshold = 0.9 },
		CM2SunRays = { Intensity = 0, Spread = 0.6 },
	},
}

-- Four leaderboards on the village square (CM2-G12b, docs/archive/plans/CM2-G12b.md): OrderedDataStore
-- writes from a server cache (server/Services/LeaderboardService.lua).
GameConfig.Leaderboards = {
	Keys = { "CashEarned", "Reputation", "HoursPlayed", "RobuxSpent" }, -- OWNER DECIDED (boards; write/read order)
	PerSave = { CashEarned = true, Reputation = true },
	StoreFormat = "ChristmasMarket2_LB_%s_v1",
	StudioSuffix = "_Studio",
	TopCount = 10, -- OBSERVED (REFERENCE §8)
	RankDepth = 100, -- one page
	WriteIntervalSeconds = 120, -- PROVISIONAL
	MaxWritesPerFlush = 24,
	MinWriteBudget = 10,
	ReadIntervalSeconds = 180, -- PROVISIONAL
	FirstReadDelaySeconds = 5,
	PlaytimeTickSeconds = 10,
	NameMaxLength = 32,
	-- Village board (CM2-ONB7): live top lots of this server, no DataStore; stays out of `Keys`.
	VillageKey = "Village",
	VillageTopCount = 5, -- backlog CM2-ONB7
	VillageRefreshSeconds = 10, -- PROVISIONAL
}

-- Tree netting machine (CM2-NET1, DECISION_LOG 2026-11-30). PROVISIONAL. Machine in the lot frame (centre).
GameConfig.Netting = {
	ManualPushSeconds = 2,
	ReviewAllowanceSeconds = 15,
	HoldToleranceSeconds = 0.25,
	LockGraceSeconds = 3,
	Machine = { x = 36, z = 3, sizeX = 4, sizeZ = 3, height = 4 },
	-- CM2-NET4 (PROVISIONAL): the electric machine nets queued trees in turn and pays a sale bonus
	ElectricCycleSeconds = 5,
	InputCapacity = 5,
	OutputCapacity = 5,
	ElectricSaleBonus = 0.25,
	-- CM2-NET4FIX (PROVISIONAL): a separate pass moves netted trees to the output rack on time
	AdvanceIntervalSeconds = 1,
	-- CM2-NETSELF (OWNER DECIDED 2026-12-04): false = only DropTree on the electric machine
	SelfNetElectric = true,
	ElectricMachine = {
		id = "ElectricNetter",
		x = 36,
		z = 5,
		cashCost = 10000,
		requiredHqLevel = 2,
		evidence = GameConfig.Evidence.Provisional,
	},
}

-- Customer reviews, rating and likes (CM2-G15, docs/REFERENCE_GAME_LIVE_TEST.md §3.7).
GameConfig.Reviews = {
	-- PROVISIONAL: service seconds (queue + pickup) for 5, 4, 3 and 2 stars; slower is 1 star.
	StarMaxSeconds = { 30, 50, 75, 105 },
	-- Reputation by stars (index = stars): 3 stars = 6 OBSERVED, 5 stars = 9 INFERRED, rest PROVISIONAL.
	ReputationByStars = { 2, 4, 6, 8, 9 },
	RatingWindow = 50, -- PROVISIONAL
	MaxQueueSeconds = 3600, -- technical bound
	MaxLikesPerDay = 100, -- PROVISIONAL: distinct likers per lot per day
	LikeLimit = { limit = 5, window = 60 }, -- PROVISIONAL, per player
	-- PROVISIONAL: lot sign position in the lot frame.
	SignX = 23,
	SignZ = 23,
}

-- Receiving bays hold delivered stock until it is stocked onto the lot.
GameConfig.Receiving = {
	BayCount = 4, -- OBSERVED
	BayCapacity = 9, -- INFERRED from the "x / 9 free" order panel
	BaseStorage = 30, -- OBSERVED starter-lot delivery storage
	StoragePerLotExpansion = 10, -- OBSERVED (+10 for expansion 1)
	-- CM2-G14: deliveries land in their bay by themselves at dueAt.
	DeliveryPassSeconds = 1, -- PROVISIONAL
	TruckPullInSeconds = 5, -- PROVISIONAL, visual
	TruckLeaveSeconds = 3, -- PROVISIONAL, visual
}

-- Finite supplier stock that refreshes on a timer (docs/REFERENCE_GAME_LIVE_TEST.md §4.1).
GameConfig.Supplier = {
	RefreshSeconds = 240, -- OBSERVED ~4 minutes
	BaseStock = { Small = 15, Medium = 12, Large = 7 }, -- OBSERVED typical availability
	StockVariance = 0.3, -- PROVISIONAL
	HighDemandChance = 0.25, -- PROVISIONAL
	LowDemandChance = 0.1, -- PROVISIONAL
	SellBackFraction = 0.25, -- OBSERVED
	RecommendedPerSpecies = { Small = 1, Medium = 2 }, -- OBSERVED recommended-order shape
	MaxCartLines = 12, -- PROVISIONAL: species x sizes
	RecentOrders = 4, -- PROVISIONAL: order rows shown and Delivered entries kept per session (4 bays)
}

-- OBSERVED size ranges in tenths of a foot; each displayed tree gets a stable height inside its range.
GameConfig.TreeHeightTenths = {
	Small = { min = 50, max = 60 },
	Medium = { min = 70, max = 80 },
	Large = { min = 90, max = 100 },
}

-- Stocking spots in the lot frame (CM2-G14): x is the offset from the plot centre, z the
-- depth toward the road (+ = toward the road). The lot ground is 80 x 54 studs (WorldService).
GameConfig.Placement = {
	LotHalfWidth = 40,
	LotHalfDepth = 27, -- the 80 x 54 LotGround
	BackDepthPerLevel = 8, -- PROVISIONAL (CM2-G9a): 6 levels x 8 = the map reserve to depth -75
	FootprintRadius = { Small = 2.1, Medium = 2.8, Large = 3.5 }, -- display scales 0.6/0.8/1.0 x 7-stud needles
	CanopyRadius = { Small = 1.9, Medium = 2.5, Large = 3.3 }, -- CM2-HOTFIX5: tree vs decor only; spacing keeps FootprintRadius
	SpacingTolerance = 0.01,
	RotationStep = 45, -- PROVISIONAL
	Gap = { Default = 0.5, Min = 0, Max = 4, Step = 0.5 }, -- Default OBSERVED ("GAP 0.5"), range PROVISIONAL
	RowMax = 10, -- PROVISIONAL
	-- CM2-DECORPLACE: a tap is shorter than TapSeconds and moves less than TapPixels; a confirm
	-- counts only ArmSeconds after a place mode opened (PROVISIONAL); a set spot holds until the
	-- mouse moves HoldPixels (Amendment 1, PROVISIONAL).
	Pointer = { TapSeconds = 0.3, TapPixels = 12, ArmSeconds = 0.3, HoldPixels = 6 },
	CoordinateLimit = 200, -- protocol sanity bound
	KeepClear = { -- PROVISIONAL, lot frame {minX, maxX, minZ, maxZ}
		{ id = "Stand", minX = -24, maxX = 8, minZ = -16, maxZ = 8 }, -- every HQ tier (G3, CM2-G9a)
		{ id = "Checkout", minX = -18, maxX = -5.5, minZ = 13, maxZ = 25 }, -- counter, staff side, queue L (CM2-LOTLAY)
		{ id = "Gate", minX = -5.5, maxX = 5.5, minZ = 13, maxZ = 27 }, -- the entrance path from the gate (CM2-LOTLAY)
		{ id = "Pickup", minX = 20, maxX = 39, minZ = 10, maxZ = 16 }, -- G1 pickup row
		{ id = "Spawn", minX = -31, maxX = -25, minZ = 11, maxZ = 17 },
		{ id = "Bays", minX = 30, maxX = 40, minZ = -26, maxZ = 0 },
		{ id = "Sign", minX = 18, maxX = 28, minZ = 21, maxZ = 25 }, -- lot sign (CM2-G15)
		{ id = "Netting", minX = 32, maxX = 40, minZ = 0, maxZ = 10 }, -- netting machine (CM2-NET1; CM2-NET4 maxZ 6 -> 10)
		{ id = "Checkout2", minX = 5.5, maxX = 18, minZ = 13, maxZ = 25 }, -- checkout station 2 (CM2-G9d-b)
		{ id = "Checkout3", minX = -31, maxX = -18, minZ = 13, maxZ = 25 }, -- checkout station 3 (CM2-G9d-b)
	},
	StandFitMargin = 0.1, -- PROVISIONAL (CM2-G9a A1): HQ art fits KeepClear Stand minus this per side
	-- CM2-LOTLAY (PROVISIONAL): the centred gate in the front fence (lot frame x, post centre from the pivot)
	Gate = { X = 0, PostX = 8.9, PostHalf = 0.75 },
	FrontApronDepth = 8, -- the NPC router may walk up to LotHalfDepth + this (z 35)
	-- Customer parking outside the front fence (CM2-LOTLAY); CM2-PARK/TRAFFIC read only this table.
	-- Space 1 is nearest the gate; X per space, Depth = pad centre, DoorDepth = the car door.
	-- CM2-PARK Amendment 1 (owner: 2 spaces left of the gate, 2 right; positions PROVISIONAL):
	-- spaces 1/3 left inner/outer, 2/4 right; the corridor x -10..10 in front of the gate stays free.
	CarPark = {
		X = { -13.5, 13.5, -22.5, 22.5 },
		Depth = 40,
		PadWidth = 7, -- car body 4.6
		PadLength = 12,
		DoorOffsetX = 3.5,
		DoorDepth = 33,
		Apron = { minX = -26, maxX = 26, minDepth = 27, maxDepth = 59 },
		-- PROVISIONAL (CM2-PARK): inside the inflated gate-fence obstacles, so no NPC route passes,
		-- and fence-side of the pads, so no car.
		Fixtures = { Sign = { x = -21.5, z = 30.5 }, Lamps = { { x = -13.5, z = 30.5 }, { x = 13.5, z = 30.5 } } },
	},
	-- decorative fences, lot frame (CM2-13W); none since CM2-LOTLAY (the fence runs are the front runs)
	DecorFences = {},
	DecorFenceRadius = 5.5, -- covers the 8.6 x 0.6 FenceRail8 art from its centre at any yaw
}

-- CM2-32/33b (PROVISIONAL, DECISION_LOG H1-H4): the free HQ move in layout mode. The HQ group (the
-- GroupIds KeepClear boxes, the station paths and the HQ art) turns rigidly about Anchor (the Stand
-- centre); x/z on Grid studs, yaw in YawStep degrees. WorkYard keeps bays, delivery approach,
-- staff posts, racks and the pickup row clear.
GameConfig.HqMove = {
	Grid = 1,
	YawStep = 90,
	Anchor = { x = -8, z = -4 },
	GroupIds = { "Stand", "Checkout", "Checkout2", "Checkout3" },
	IgnoredIds = { "Spawn" },
	WorkYard = { minX = 20, maxX = 40, minZ = -75, maxZ = 27 },
}

-- Snow emission rate for a graphics quality level (0 = Automatic counts as full; 1 to 3 is off).
function GameConfig.snowRate(qualityLevel: number): number
	local snow = GameConfig.Snow
	if not snow.Enabled or (qualityLevel >= 1 and qualityLevel < snow.MinQualityLevel) then
		return 0
	end
	return snow.Rate
end

-- Snow emission rate at full storm (CM2-STORM, CM2-STORMPLUS): quality 1 to 3 gets the light rate,
-- 0 (Automatic) and 4 to 6 the mid rate, 7 and up the full storm rate.
function GameConfig.stormSnowRate(qualityLevel: number): number
	local snow = GameConfig.Snow
	if not snow.Enabled then
		return 0
	end
	local storm = GameConfig.Storm
	if qualityLevel >= 1 and qualityLevel <= 3 then
		return storm.LightSnowRate
	elseif qualityLevel >= 7 then
		return storm.SnowRate
	end
	return storm.MidSnowRate
end

-- CM2-HQFX: true when HQ smoke and light show for this quality level at this distance.
function GameConfig.hqFxOn(qualityLevel: number, distance: number): boolean
	local fx = GameConfig.HqFx
	if not fx.Enabled or (qualityLevel >= 1 and qualityLevel < fx.MinQualityLevel) or distance > fx.Range then
		return false
	end
	return true
end

-- CM2-REBIRTH (docs/plans/CM2-REBIRTH.md, shared/Rebirth.lua, server/Services/CompanyRebirth.lua): an HQ 4
-- save restarts its market for a permanent sale bonus of 1 + BonusPerRebirth x count. PROVISIONAL
-- (DECISION_LOG 2026-12-04).
GameConfig.Rebirth = {
	RequiredHqLevel = 4,
	BonusPerRebirth = 0.5,
	MaxRebirths = 10,
	MaxPaidCash = 1000000000,
	RateLimit = { limit = 2, window = 60 },
	evidence = GameConfig.Evidence.Provisional,
}

-- CM2-SEASON2-a (docs/plans/CM2-SEASON2.md S1, S2, S5): market season by server time.
GameConfig.MarketSeason = {
	Default = "Christmas",
	RefreshSeconds = 5,
	WinterEnabled = false, -- SEASON2-c sets true once all 16 Goods models are uploaded (S2)
	Windows = { { id = "Christmas", startsAt = 0 }, { id = "Winter", startsAt = 1798243200 } }, -- 2026-12-26 00:00 UTC
	GoodsScale = { Small = 0.8, Medium = 1.0, Large = 1.25 },
}

return GameConfig
