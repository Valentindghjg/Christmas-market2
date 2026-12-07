--!strict
-- Server bootstrap. Every business mutation enters through the validated RemoteFunction
-- or a server-side ProximityPrompt that is checked exactly like a remote call.
local DataStoreService = game:GetService("DataStoreService")
local GroupService = game:GetService("GroupService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local TextService = game:GetService("TextService")

local config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local BusinessState = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BusinessState"))
local BoostHud = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BoostHud")) -- CM2-BOOSTHUD
local CommunityBoost = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CommunityBoost")) -- CM2-HOTFIX3
local EventConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EventConfig"))
local HqFrame = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HqFrame")) -- CM2-32/33b
local LeaderboardView = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LeaderboardView"))
local Progression = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Progression"))
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme")) -- CM2-NET4: formatMoney
local Protocol = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Protocol"))
local SaveProfile = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SaveProfile"))
local ShopConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopConfig"))
local ShopValue = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopValue")) -- CM2-SHOPAPPEAL-b
local Storm = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Storm"))
local PersistenceService = require(script.Parent.Services:WaitForChild("PersistenceService"))
local AirSpawn = require(script.Parent.Services:WaitForChild("AirSpawn"))
local AdventService = require(script.Parent.Services:WaitForChild("AdventService"))
local CommunityBoostService = require(script.Parent.Services:WaitForChild("CommunityBoostService"))
local CompanyStateService = require(script.Parent.Services:WaitForChild("CompanyStateService"))
local CustomerNpcService = require(script.Parent.Services:WaitForChild("CustomerNpcService"))
local CustomerNpcWorld = require(script.Parent.Services:WaitForChild("CustomerNpcWorld"))
local DailyRewardService = require(script.Parent.Services:WaitForChild("DailyRewardService"))
local EventVipClock = require(script.Parent.Services:WaitForChild("EventVipClock")) -- CM2-EVENTVIP
local InviteCodeService = require(script.Parent.Services:WaitForChild("InviteCodeService"))
local LeaderboardService = require(script.Parent.Services:WaitForChild("LeaderboardService"))
local MonetizationService = require(script.Parent.Services:WaitForChild("MonetizationService"))
local OfferService = require(script.Parent.Services:WaitForChild("OfferService")) -- CM2-SHOPAPPEAL-a
local SessionStatsService = require(script.Parent.Services:WaitForChild("SessionStatsService")) -- CM2-SHOPAPPEAL-b
local SocialToastService = require(script.Parent.Services:WaitForChild("SocialToastService")) -- CM2-SHOPAPPEAL-c
local NpcAvatar = require(script.Parent.Services:WaitForChild("NpcAvatar"))
local PassersbyTemplates = require(script.Parent.Services:WaitForChild("PassersbyTemplates"))
local OnboardingFunnel = require(script.Parent.Services:WaitForChild("OnboardingFunnel"))
local PlayerSettingsService = require(script.Parent.Services:WaitForChild("PlayerSettingsService"))
local PlotService = require(script.Parent.Services:WaitForChild("PlotService"))
local TrafficService = require(script.Parent.Services:WaitForChild("TrafficService")) -- CM2-BUS
local PurchaseLedgerService = require(script.Parent.Services:WaitForChild("PurchaseLedgerService"))
local SaveLocatorService = require(script.Parent.Services:WaitForChild("SaveLocatorService"))
local SaveSlotService = require(script.Parent.Services:WaitForChild("SaveSlotService"))
local StaffNpcService = require(script.Parent.Services:WaitForChild("StaffNpcService"))
local StaffPlotGate = require(script.Parent.Services:WaitForChild("StaffPlotGate")) -- CM2-HOTFIX4
local StaffNpcWorld = require(script.Parent.Services:WaitForChild("StaffNpcWorld"))
local VipGuestService = require(script.Parent.Services:WaitForChild("VipGuestService")) -- CM2-VIP
local WelcomeGiftService = require(script.Parent.Services:WaitForChild("WelcomeGiftService"))
local StarterBoostService = require(script.Parent.Services:WaitForChild("StarterBoostService")) -- CM2-STARTERBOOST
local NewcomerBoostService = require(script.Parent.Services:WaitForChild("NewcomerBoostService")) -- CM2-STARTERBOOST B
local WorldService = require(script.Parent.Services:WaitForChild("WorldService"))

local SHUTDOWN_WAIT_SECONDS = 25

-- CM2-SPAWN: under AirJoin a character spawns only once a save is active (Save.Start).
Players.CharacterAutoLoads = not config.Start.AirJoin

local remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local businessAction = remotes:FindFirstChild("BusinessAction") or Instance.new("RemoteFunction")
businessAction.Name = "BusinessAction"
businessAction.Parent = remotes

-- Save-slot actions (CM2-S1): validated and rate-limited by SaveSlotService.
local saveAction = remotes:FindFirstChild("SaveAction") or Instance.new("RemoteFunction")
saveAction.Name = "SaveAction"
saveAction.Parent = remotes

-- Robux shop actions (CM2-46a): validated and rate-limited by MonetizationService. Only the
-- server prompts a purchase, and never without an owner-provided ID.
local shopAction = remotes:FindFirstChild("ShopAction") or Instance.new("RemoteFunction")
shopAction.Name = "ShopAction"
shopAction.Parent = remotes

-- One-way, server-to-client notices; clients cannot send anything through it.
local notify = remotes:FindFirstChild("Notify") or Instance.new("RemoteEvent")
notify.Name = "Notify"
notify.Parent = remotes
-- Drain and ignore client sends: Notify is server-to-client only (CM2-47 D2).
notify.OnServerEvent:Connect(function() end)

-- CM2-SHOPAPPEAL-a: one-way, server-to-client offer moments ({trigger}); client sends are drained.
local offerMoment = remotes:FindFirstChild("OfferMoment") or Instance.new("RemoteEvent")
offerMoment.Name = "OfferMoment"
offerMoment.Parent = remotes
offerMoment.OnServerEvent:Connect(function() end)

-- CM2-SHOPAPPEAL-c: one-way, server-to-client purchase toasts ({kind, name, productKey}) and the buyer's
-- celebration ({kind, productKey}); client sends are drained.
local socialToast = remotes:FindFirstChild("SocialToast") or Instance.new("RemoteEvent")
socialToast.Name = "SocialToast"
socialToast.Parent = remotes
socialToast.OnServerEvent:Connect(function() end)

local function tell(player: Player, key: string, ...: number | string) -- CM2-NET4: string args (money)
	notify:FireClient(player, { key = key, args = { ... } })
end

-- Studio playtests can fast-forward the business clock and pause random customers through
-- StudioTestHook (below). Outside Studio both stay at their neutral values.
local clockOffset = 0
-- The client animation (NettingFx) compares CycleStart, which is business time, with its own clock.
workspace:SetAttribute("BusinessClockOffset", 0)
local customersPaused = false

local function businessClock(): number
	return os.time() + clockOffset
end

local function businessRoll(): number
	return math.random()
end

local persistence = PersistenceService.new()
local companies = CompanyStateService.new(persistence, businessClock, businessRoll, task.wait)
-- CM2-STORM: tree sales settled during a snowstorm pay the storm multiplier (server time).
companies:setStormSource(Storm.multiplierNow)
-- CM2-EVENTVIP: VIP Night sales pay the event multiplier (server calendar time, os.time).
companies:setEventVipSource(EventVipClock.multiplierNow)
local plots = PlotService.new(config.PersonalPlotIds)
-- Onboarding funnels (CM2-ONB1): Creator Hub funnel steps; server only, every call in pcall.
local funnel = OnboardingFunnel.new({
	analytics = game:GetService("AnalyticsService"),
	trace = RunService:IsStudio(),
})
-- Walking customers pass through each other, lot trees and players (CM2-N1).
NpcAvatar.registerCollisionGroups()
-- Static template figures of the client-side passers-by (CM2-PEDS): built once, no logic.
PassersbyTemplates.build()
-- CM2-SEASON2-a (docs/plans/CM2-SEASON2.md S1, S2): the market season by server time (os.time, never
-- the business clock), published as the ReplicatedStorage attribute MarketSeason. Winter waits
-- until WinterEnabled and every Goods model is there; the force is the Studio hook's.
local ArtLibrary = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ArtLibrary"))
local MarketGoods = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MarketGoods"))
local MarketSeason = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MarketSeason"))
local marketSeasonForce: string? = nil
local marketSeasonFlipped: (() -> ())? = nil
local marketSeasonWarned = false
local function publishMarketSeason(): string
	local missing = MarketGoods.firstMissing(ArtLibrary.root(ReplicatedStorage), ArtLibrary.find)
	local ready = config.MarketSeason.WinterEnabled == true and missing == nil
	if not ready and not marketSeasonWarned and MarketSeason.scheduled(os.time()) == "Winter" then
		marketSeasonWarned = true
		warn("[SEASON] WinterNotReady " .. (missing or "WinterEnabled"))
	end
	local season = MarketSeason.active(os.time(), ready, marketSeasonForce)
	local changed = ReplicatedStorage:GetAttribute("MarketSeason") ~= season
	MarketSeason.setCurrent(season)
	ReplicatedStorage:SetAttribute("MarketSeason", season)
	local flipped = marketSeasonFlipped
	if changed and flipped ~= nil then
		local ok, err = pcall(flipped)
		if not ok then
			warn("[SEASON] flip refresh failed " .. tostring(err))
		end
	end
	return season
end
publishMarketSeason()
local function setMarketSeasonForce(force: string?): string
	marketSeasonForce = force
	return publishMarketSeason()
end
WorldService.build()
-- Customer and ambient cars on the village road (CM2-TRAFFIC); no-op while Traffic.Enabled is false.
WorldService.startTraffic()

-- Visible staff (CM2-25/26): the Cashier serves the counter, the Lot Worker loads cars and
-- restocks; both rest at the break area. No wages.
local staffGate = StaffPlotGate.new()
local staff = StaffNpcService.new({
	companies = companies,
	plotOf = function(companyId: string): string?
		return staffGate:plotFor(companyId, plots:getPlot(companyId), companies:sessionToken(companyId))
	end,
	world = StaffNpcWorld.new(),
	now = os.clock,
})

-- Walking customer NPCs (CM2-N1): arrive by car, browse, pick, queue, pay, wait at the car.
local npc = CustomerNpcService.new({
	companies = companies,
	plotOf = function(companyId: string): string?
		return plots:getPlot(companyId)
	end,
	world = CustomerNpcWorld.new(),
	now = os.clock,
	staff = staff,
	-- Fewer arrivals at night (CM2-G12a).
	arrivalRate = function(companyId: string): number
		return companies:arrivalRate(companyId)
	end,
	eventVip = EventVipClock.activeNow, -- CM2-EVENTVIP: VIP look during VIP Night
})
-- CM2-BUS: the village bus (started with the traffic above) lets passengers off at its stops; it
-- tells the customers whether it runs.
TrafficService.onBus({
	stop = function(s)
		npc:busStop(s)
	end,
	active = function(a)
		npc:setBus(a)
	end,
})

-- Save IDs: `<userId>_<16 lowercase hex>` (GUID chars 17-32), at most 36 chars, so every
-- save key fits the 50-char DataStore key limit (CM2-S1 Fix round 2, R1).
local function newSaveId(userId: number): string
	return SaveProfile.newSaveId(userId, HttpService:GenerateGUID(false))
end

-- Names are filtered at submission; the broadcast result must equal the name.
local function filterName(userId: number, text: string): (boolean, string?)
	if not Players:GetPlayerByUserId(userId) then
		return false, "FilterUnavailable"
	end
	local ok, filtered = pcall(function()
		local result = TextService:FilterStringAsync(text, userId, Enum.TextFilterContext.PublicChat)
		return result:GetNonChatStringForBroadcastAsync()
	end)
	if not ok or type(filtered) ~= "string" then
		return false, "FilterUnavailable"
	end
	return true, filtered
end

local function teleportForFreePlot(userId: number, data): (boolean, string?)
	if RunService:IsStudio() then
		return false, "TeleportUnavailable"
	end
	local player = Players:GetPlayerByUserId(userId)
	if not player then
		return false, "NoPlayer"
	end
	local options = Instance.new("TeleportOptions")
	options:SetTeleportData({ cm2NoFreePlot = data })
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, { player }, options)
	if not ok then
		return false, tostring(err)
	end
	return true, nil
end

-- One server per save (CM2-S3): the save-to-server map. Studio uses its own map, so Studio
-- entries never mix with live ones.
local locatorMap = MemoryStoreService:GetHashMap(
	if RunService:IsStudio() then config.Saves.LocatorMapName .. "_Studio" else config.Saves.LocatorMapName
)
local locator = SaveLocatorService.new(
	locatorMap,
	if game.JobId ~= "" then game.JobId else "studio",
	game.PlaceId,
	os.time,
	task.wait
)

-- Players sent to another server by Save.Teleport; TeleportInitFailed tells them apart from
-- the S1 no-free-plot teleport.
local joinTeleports: { [number]: boolean } = {}
local teleportErrorSeq = 0

-- Moves a player into the public server (JobId) that plays a save. Studio cannot teleport.
local function teleportToServer(userId: number, placeId: number, jobId: string, data): (boolean, string?)
	if RunService:IsStudio() then
		return false, "TeleportUnavailable"
	end
	local player = Players:GetPlayerByUserId(userId)
	if not player then
		return false, "TeleportFailed"
	end
	local options = Instance.new("TeleportOptions")
	options.ServerInstanceId = jobId
	options:SetTeleportData({ cm2Join = data })
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, placeId, { player }, options)
	if not ok then
		warn(string.format("[ChristmasMarket2] teleport to %s failed for %d: %s", jobId, userId, tostring(err)))
		return false, "TeleportFailed"
	end
	joinTeleports[userId] = true
	return true, nil
end

-- Invite codes for co-op saves (CM2-S2): 5 digits without a leading zero.
local rng = Random.new()
local invites = InviteCodeService.new(
	DataStoreService:GetDataStore(InviteCodeService.STORE_NAME),
	os.time,
	task.wait,
	function()
		return rng:NextInteger(config.Saves.InviteCodeMin, config.Saves.InviteCodeMax)
	end
)

-- Roblox usernames for co-op views (they need no text filter). A failed lookup is cached as
-- false, so it is not retried for every request.
local userNames: { [number]: string | false } = {}
local function userName(userId: number): string?
	local player = Players:GetPlayerByUserId(userId)
	if player then
		userNames[userId] = player.Name
		return player.Name
	end
	local cached = userNames[userId]
	if cached ~= nil then
		return if cached then cached else nil
	end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	if ok and type(name) == "string" then
		userNames[userId] = name
		return name
	end
	userNames[userId] = false
	return nil
end

local saveSlots = SaveSlotService.new({
	profileStore = DataStoreService:GetDataStore(SaveSlotService.PROFILE_STORE_NAME),
	persistence = persistence,
	companies = companies,
	plots = plots,
	invites = invites,
	userName = userName,
	-- Real time, so business-clock offsets never bypass the save-action rate limits.
	clock = os.time,
	wait = task.wait,
	newSaveId = newSaveId,
	filterName = filterName,
	teleport = teleportForFreePlot,
	locator = locator,
	teleportToServer = teleportToServer,
	-- CM2-PP: the plot picker shows a taken plot's public lot-sign name.
	plotLabel = WorldService.lotSignName,
})
-- CM2-SAVESTAT: every successful save queues its save-card summary for the members' profiles.
companies:setSavedHandler(function(companyId, summary, userIds, final)
	saveSlots:noteSaved(companyId, summary, userIds, final)
end)
-- CM2-REBIRTH RB6: a rebirth needs the owner alone on the save on this server.
companies:setRebirthPresenceHandler(function(companyId: string): number
	return #saveSlots:playersOn(companyId)
end)

-- VIP guest (CM2-VIP): offers after the tutorial, paid VIPs from granted receipts. Hidden (no offer)
-- while the product ID is 0 (PC-39).
local vip = VipGuestService.new({
	companies = companies,
	npc = npc,
	plotOf = function(companyId: string): string?
		return plots:getPlot(companyId)
	end,
	clock = os.clock,
	productReady = function(): boolean
		local p = ShopConfig.byKey("VipGuest")
		return p ~= nil and p.id > 0
	end,
	notify = function(companyId: string, key: string)
		for _, userId in saveSlots:playersOn(companyId) do
			local player = Players:GetPlayerByUserId(userId)
			if player then
				tell(player, key)
			end
		end
	end,
	eventActive = EventVipClock.activeNow, -- CM2-EVENTVIP: no offers during VIP Night
})

-- CM2-SHOPAPPEAL-a: the offer moments and budget (assigned below, once the shop exists).
local offers: any = nil

-- CM2-SHOPAPPEAL-b: this session's sales numbers per live save for the shop's value lines (read only,
-- never saved); polled every ShopValue.Config.pollSeconds.
local sessionStats = SessionStatsService.new({
	clock = businessClock,
	liveCompanyIds = function()
		return companies:liveCompanyIds()
	end,
	probe = function(companyId: string)
		return companies:valueProbe(companyId)
	end,
})
task.spawn(function()
	while true do
		task.wait(ShopValue.Config.pollSeconds)
		sessionStats:poll()
	end
end)

-- CM2-SHOPAPPEAL-c: the server-wide purchase toast after a real grant (rate-limited queue, ticked below).
local toasts = SocialToastService.new({
	clock = businessClock,
	displayName = function(userId: number): string?
		local player = Players:GetPlayerByUserId(userId)
		return if player then player.DisplayName else nil
	end,
	broadcast = function(payload)
		socialToast:FireAllClients(payload)
	end,
	celebrate = function(userId: number, payload)
		local player = Players:GetPlayerByUserId(userId)
		if player then
			socialToast:FireClient(player, payload)
		end
	end,
})
task.spawn(function()
	while true do
		task.wait(ShopConfig.SocialToast.tickSeconds)
		local ok, err = pcall(toasts.tick, toasts)
		if not ok then
			warn(string.format("[ChristmasMarket2] purchase toast tick failed: %s", tostring(err)))
		end
	end
end)

-- Robux shop (CM2-46a): receipts into the buyer's active save, passes, perks, Robux spent.
local ledger = PurchaseLedgerService.new()
local monetization = MonetizationService.new({
	companies = companies,
	ledger = ledger,
	persistence = persistence,
	activeCompanyId = function(userId: number): string?
		return saveSlots:activeCompanyId(userId)
	end,
	playersOn = function(companyId: string)
		return saveSlots:playersOn(companyId)
	end,
	isPresent = function(userId: number): boolean
		return Players:GetPlayerByUserId(userId) ~= nil
	end,
	ownsPass = function(userId: number, passId: number): boolean
		return MarketplaceService:UserOwnsGamePassAsync(userId, passId)
	end,
	prompt = function(userId: number, kind: string, id: number)
		local player = Players:GetPlayerByUserId(userId)
		if not player then
			error("NoPlayer")
		end
		if kind == "Pass" then
			MarketplaceService:PromptGamePassPurchase(player, id)
		else
			MarketplaceService:PromptProductPurchase(player, id)
		end
	end,
	productPrice = function(kind: string, id: number): number?
		local infoType = if kind == "Pass" then Enum.InfoType.GamePass else Enum.InfoType.Product
		return MarketplaceService:GetProductInfo(id, infoType).PriceInRobux
	end,
	onApplied = function(userId: number, companyId: string, product)
		-- CM2-SHOPAPPEAL-a: no offer right after a purchase.
		if offers ~= nil then
			offers:notePurchase(userId)
		end
		if type(product.grant) == "table" and product.grant.rested == true then
			staff:restAll(companyId)
		end
		-- CM2-VIP: the paid VIP shops at once (the waiting one, else a new one).
		local vipGuest = type(product.grant) == "table" and product.grant.vipGuest ~= nil
		if vipGuest then
			vip:wake(companyId)
		end
		-- CM2-V2-SPT: a special tree unlock points to the supplier.
		local specialTree = type(product.grant) == "table" and type(product.grant.species) == "string"
		local player = Players:GetPlayerByUserId(userId)
		if player then
			tell(player, if vipGuest then "vipThanks" elseif specialTree then "shopSpecialThanks" else "shopThanks")
		end
	end,
	-- CM2-RECEIPTCAP: the full grant did not fit the save; the receipt waits for the next join.
	onRefused = function(userId: number, _companyId: string, _product, errorCode: string)
		local player = Players:GetPlayerByUserId(userId)
		if player then
			tell(
				player,
				if errorCode == "VipFull"
					then "shopReceiptWaitVip"
					else if errorCode == "DecorFull" then "shopDecorFullPending" else "shopReceiptWaitBoost"
			)
		end
	end,
	vipPromptable = function(companyId: string): boolean
		return vip:promptable(companyId)
	end,
	-- CM2-SHOPAPPEAL-c: once per real grant, after it is committed (MonetizationService decides when).
	onGranted = function(userId: number, product)
		toasts:announce(userId, product)
	end,
	sessionStatsOf = function(companyId: string)
		return sessionStats:statsOf(companyId)
	end,
	setAttribute = function(userId: number, name: string, value: any)
		local player = Players:GetPlayerByUserId(userId)
		if player then
			player:SetAttribute(name, value)
		end
	end,
	wait = task.wait,
	clock = os.time,
})

-- CM2-SHOPAPPEAL-a: Robux offers at the moment of need, at most one per budget window; the server notes the
-- moments and picks the product, the client shows it (OfferPopup). Analytics only in pcall.
local offerAnalytics = game:GetService("AnalyticsService")
offers = OfferService.new({
	clock = businessClock,
	monetization = monetization,
	activeCompanyId = function(userId: number): string?
		return saveSlots:activeCompanyId(userId)
	end,
	hqLevelOf = function(companyId: string): number?
		return companies:hqLevelOf(companyId)
	end,
	playersOn = function(companyId: string)
		return saveSlots:playersOn(companyId)
	end,
	liveCompanyIds = function()
		return companies:liveCompanyIds()
	end,
	-- CM2-G9d-b: the checkout queues of every station of the plot count together.
	queueLength = function(companyId: string): number
		local plotId = plots:getPlot(companyId)
		if plotId == nil then
			return 0
		end
		local total = 0
		for station = 1, #config.Staff.StationCashiers do
			total += #npc:queue(plotId, station)
		end
		return total
	end,
	tiredCount = function(companyId: string): number
		return staff:tiredCount(companyId)
	end,
	push = function(userId: number, trigger: string)
		local player = Players:GetPlayerByUserId(userId)
		if player then
			offerMoment:FireClient(player, { trigger = trigger })
		end
	end,
	log = function(userId: number, eventName: string, trigger: string, productKey: string?)
		local player = Players:GetPlayerByUserId(userId)
		if not player then
			return
		end
		local fields = {
			[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = trigger,
			[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = productKey,
		}
		local ok, err = pcall(offerAnalytics.LogCustomEvent, offerAnalytics, player, eventName, 1, fields)
		if not ok then
			warn(string.format("[ChristmasMarket2] offer analytics %s failed: %s", eventName, tostring(err)))
		end
	end,
})
task.spawn(function()
	while true do
		task.wait(ShopConfig.Offer.pollSeconds)
		offers:tick()
	end
end)

-- Leaderboards (CM2-G12b): cached OrderedDataStore writes, published top rows, "You" rows.
local leaderboardFolder = ReplicatedStorage:FindFirstChild("Leaderboards") or Instance.new("Folder")
leaderboardFolder.Name = "Leaderboards"
leaderboardFolder.Parent = ReplicatedStorage

local orderedWrite: Enum.DataStoreRequestType = Enum.DataStoreRequestType.SetIncrementSortedAsync
do
	local ok, value = pcall(function()
		return (Enum.DataStoreRequestType :: any).OrderedWrite
	end)
	if ok and value ~= nil then
		orderedWrite = value
	end
end

local leaderboards = LeaderboardService.new({
	store = function(key: string)
		return DataStoreService:GetOrderedDataStore(LeaderboardService.storeName(key, RunService:IsStudio()))
	end,
	budget = function(): number
		return DataStoreService:GetRequestBudgetForRequestType(orderedWrite)
	end,
	userName = userName,
	clock = os.clock,
	publish = function(key: string, rows)
		leaderboardFolder:SetAttribute(key, HttpService:JSONEncode(rows))
	end,
})

-- Cash earned and reputation of a loaded save (per save, `save_<saveId>`).
local function reportCompany(companyId: string)
	local saveId = string.match(companyId, "^save:(.+)$")
	if saveId == nil then
		return
	end
	local figures = companies:leaderboardFigures(companyId)
	if figures == nil then
		return
	end
	local key = LeaderboardService.saveKey(saveId)
	leaderboards:report("CashEarned", key, figures.revenue)
	leaderboards:report("Reputation", key, figures.reputation)
end

-- Robux spent from the player's ledger; nil means the ledger was not read, so nothing is written.
local function reportRobux(userId: number)
	local spent = monetization:robuxSpent(userId)
	if type(spent) == "number" then
		leaderboards:report("RobuxSpent", LeaderboardService.playerKey(userId), spent)
	end
end

-- The viewer's value and rank per board as `Lb<Key>Value` and `Lb<Key>Rank`.
local function pushYou(player: Player)
	for _, key in config.Leaderboards.Keys do
		local value: number?, rank = nil, 0
		local entryKey: string? = nil
		if config.Leaderboards.PerSave[key] then
			local saveId = player:GetAttribute("ActiveSaveId")
			if type(saveId) == "string" then
				entryKey = LeaderboardService.saveKey(saveId)
			end
		else
			entryKey = LeaderboardService.playerKey(player.UserId)
		end
		if entryKey ~= nil then
			value, rank = leaderboards:you(key, entryKey)
		end
		player:SetAttribute("Lb" .. key .. "Value", value)
		player:SetAttribute("Lb" .. key .. "Rank", rank)
	end
end

local function collectLeaderboards(force: boolean): (number, string?)
	for _, companyId in companies:liveCompanyIds() do
		reportCompany(companyId)
	end
	for _, player in Players:GetPlayers() do
		reportRobux(player.UserId)
	end
	return leaderboards:flush(force)
end

local function refreshLeaderboards(): number
	local read = leaderboards:refresh()
	for _, player in Players:GetPlayers() do
		pushYou(player)
	end
	return read
end

-- The village board (CM2-ONB7): this server's top lots by lifetime revenue, published live as
-- `Leaderboards.Village` plus the viewer's `LbVillageValue`/`LbVillageRank`; no DataStore.
local lastVillageJson = ""
local function publishVillage()
	local entries: { LeaderboardView.VillageEntry } = {}
	for _, companyId in companies:liveCompanyIds() do
		local plotId = plots:getPlot(companyId)
		local figures = if plotId then companies:leaderboardFigures(companyId) else nil
		if plotId and figures then
			table.insert(entries, { id = companyId, name = WorldService.lotSignName(plotId), value = figures.revenue })
		end
	end
	local ranking = LeaderboardView.villageRanking(entries)
	local top = {}
	for index, row in ranking do
		if index > config.Leaderboards.VillageTopCount then
			break
		end
		table.insert(top, { rank = row.rank, name = row.name, value = row.value })
	end
	local json = HttpService:JSONEncode(top)
	if json ~= lastVillageJson then
		lastVillageJson = json
		leaderboardFolder:SetAttribute(config.Leaderboards.VillageKey, json)
	end
	local byId = {}
	for _, row in ranking do
		byId[row.id] = row
	end
	for _, player in Players:GetPlayers() do
		local companyId = saveSlots:activeCompanyId(player.UserId)
		local row = if companyId then byId[companyId] else nil
		local value = if row then row.value else nil
		local rank = if row then row.rank else 0
		if player:GetAttribute("LbVillageValue") ~= value then
			player:SetAttribute("LbVillageValue", value)
		end
		if player:GetAttribute("LbVillageRank") ~= rank then
			player:SetAttribute("LbVillageRank", rank)
		end
	end
end

-- Teammate finder (CM2-S3): open finder panels refetch when the listings change.
saveSlots:setFinderHandler(function()
	local revision = ReplicatedStorage:GetAttribute("FinderRevision")
	ReplicatedStorage:SetAttribute("FinderRevision", (if type(revision) == "number" then revision else 0) + 1)
end)

local function companyIdFor(userId: number): string?
	return saveSlots:activeCompanyId(userId)
end

-- Lot sign names (CM2-G15): the broadcast-filtered save name while its author (the owner) is
-- on this server, else the owner's username, else a default. Never the raw name. The
-- filtered text is cached per company and raw name.
local signNames: { [string]: { raw: string, text: string } } = {}

local function signName(companyId: string, view): (string, string, string?)
	local cached = signNames[companyId]
	if cached and cached.raw == view.saveName then
		return cached.text, "Filtered", nil
	end
	local ok, filtered = filterName(view.ownerUserId, view.saveName)
	if ok and type(filtered) == "string" and filtered ~= "" then
		signNames[companyId] = { raw = view.saveName, text = filtered }
		return filtered, "Filtered", nil
	end
	local name = userName(view.ownerUserId)
	if name then
		return string.format("%s's Tree Lot", name), "Owner", name
	end
	return "Tree Lot", "Default", nil
end

-- Refreshes the company's lot sign. The name may yield (text filter, username lookup), so the
-- plot and the view are read again afterwards and written without a yield in between.
local function refreshLotSign(companyId: string)
	task.spawn(function()
		local view = companies:getLotSignView(companyId)
		if view == nil then
			return
		end
		local nameText, nameSource, ownerName = signName(companyId, view)
		local plotId = plots:getPlot(companyId)
		local current = companies:getLotSignView(companyId)
		if plotId == nil or current == nil then
			return
		end
		WorldService.setLotSign(plotId, {
			nameText = nameText,
			nameSource = nameSource,
			ownerName = ownerName,
			ratingTenths = current.ratingTenths,
			reviewCount = current.reviewCount,
			likes = current.likes,
			hqLevel = current.hqLevel,
		})
	end)
end

-- Customer reviews (CM2-G15): every player of the save sees the review toast; the sign updates.
companies:setReviewsHandler(function(companyId: string, reviews: { any })
	for _, userId in saveSlots:playersOn(companyId) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			for _, review in ipairs(reviews) do
				tell(player, review.textKey, review.stars, review.orderNumber)
				-- CM2-NET4: the electric machine's sale bonus
				if type(review.netBonus) == "number" and review.netBonus > 0 then
					tell(player, "netBonusToast", UiTheme.formatMoney(review.netBonus))
				end
			end
		end
	end
	refreshLotSign(companyId)
end)

-- Displayed trees follow authoritative placements, including NPC sales and reservations. A
-- tree a walking customer carries stays hidden (CM2-N1).
companies:setPlacementsChangedHandler(function(companyId: string, placements, mediumPrices, reservations)
	local plotId = plots:getPlot(companyId)
	if plotId then
		WorldService.syncDisplayedTrees(
			plotId,
			placements,
			mediumPrices,
			reservations,
			npc:carriedPlacements(companyId)
		)
	end
end)

-- Receiving bays, bundles, the countdown and the delivery truck follow the bays (CM2-G14).
companies:setReceivingChangedHandler(function(companyId: string, bays)
	local plotId = plots:getPlot(companyId)
	if plotId then
		WorldService.syncReceiving(plotId, bays)
	end
end)

-- The break-area model follows Staff.MoveBreakArea (CM2-25/26 part b); staff follow it on their
-- own through the director's view.
companies:setBreakAreaChangedHandler(function(companyId: string, area)
	local plotId = plots:getPlot(companyId)
	if plotId then
		StaffNpcWorld.syncBreakArea(plotId, area)
	end
end)

-- CM2-NET4 Amendment 1: re-syncs a plot's orders after its netting machine was rebuilt (set below,
-- once the order prompt callbacks exist).
local resyncNettingOrders: (plotId: string, companyId: string) -> () = function() end

-- CM2-DECO3: the plot's Decor folder follows Decor.Place and Decor.PickUp.
companies:setDecorChangedHandler(function(companyId: string, placements)
	local plotId = plots:getPlot(companyId)
	if plotId then
		WorldService.syncDecor(plotId, placements)
	end
end)

-- CM2-32/33b (H6): Hq.Move waits while a customer of the plot walks to, waits in or stands at a queue.
companies:setHqMoveGuard(function(companyId: string): boolean
	local plotId = plots:getPlot(companyId)
	if plotId == nil then
		return false
	end
	return npc:checkoutBusy(plotId)
end)

-- CM2-32/33b (H8): the HQ and the counters follow the move; station Cashiers and the Lot Manager re-post.
companies:setHqMovedHandler(function(companyId: string, hq, hqLevel: number)
	local plotId = plots:getPlot(companyId)
	if plotId then
		WorldService.applyHQVisual(plotId, hqLevel, hq)
		-- CM2-32/33b Amendment 2 B3: the counter pickup trees follow the moved HQ.
		resyncNettingOrders(plotId, companyId)
	end
	staff:repost(companyId)
end)

-- CM2-COCOA1: every player of the save sees the cup sale toast.
companies:setCocoaSoldHandler(function(companyId: string, amount: number)
	for _, userId in saveSlots:playersOn(companyId) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			tell(player, "cocoaCupToast", UiTheme.formatMoney(amount))
		end
	end
end)

-- CM2-35c: every player of the save sees the sightseer's tip toast.
companies:setDecorTipHandler(function(companyId: string, amount: number)
	for _, userId in saveSlots:playersOn(companyId) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			tell(player, "decorTipToast", UiTheme.formatMoney(amount))
		end
	end
end)

-- The stand, lot pad, fence, reserve and parking follow the saved ladder (CM2-G9a): a purchase
-- by any member of the save, or the Studio test setter, updates the save's plot.
companies:setProgressionChangedHandler(function(companyId: string, progression)
	for _, userId in saveSlots:playersOn(companyId) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			funnel:milestone(player, "Unlocked")
		end
	end
	local plotId = plots:getPlot(companyId)
	if plotId then
		WorldService.applyHQVisual(plotId, progression.hqLevel, companies:npcHqPlacement(companyId)) -- CM2-32/33b
		WorldService.applyLotExpansionVisual(plotId, progression.lotExpansion)
		WorldService.applyParkingVisual(plotId, config.Progression.Parking.tiers[progression.parkingTier].spaces)
		-- CM2-NET4: the machine follows the purchase; a rebuilt machine gets its rack and machine trees back at once.
		if WorldService.setNettingElectric(plotId, progression.electricNetter == 1) then
			resyncNettingOrders(plotId, companyId)
		end
	end
	refreshLotSign(companyId)
end)

-- Save milestones (CM2-ONB1): a sale or a supplier order reaches the funnels of the save's players.
companies:setMilestoneHandler(function(companyId: string, milestone: string)
	for _, userId in saveSlots:playersOn(companyId) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			funnel:milestone(player, milestone)
		end
	end
end)

-- A save's first sale (CM2-ONB3B): the players on it get the cash gained and the trigger time.
companies:setFirstSaleHandler(function(companyId: string, amount: number)
	for _, userId in saveSlots:playersOn(companyId) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			player:SetAttribute("FirstSaleAmount", amount)
			player:SetAttribute("FirstSaleAt", workspace:GetServerTimeNow())
		end
	end
end)

-- Tutorial hints follow the save's progress (CM2-49).
companies:setTutorialChangedHandler(function(companyId: string, value: string?)
	for _, userId in saveSlots:playersOn(companyId) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			player:SetAttribute("TutorialStep", value)
			funnel:tutorial(player, value, true)
		end
		-- CM2-SHOPAPPEAL-a (R5): the live tutorial completion is the Starter Kit moment.
		if value == "Done" then
			offers:moment(userId, "Starter")
		end
	end
end)

-- The save's day clock (CM2-G12a): every player on the save gets the day and the elapsed
-- time with the server time of the write; the client extrapolates the sky from it.
local function pushDay(companyId: string)
	local view = companies:dayView(companyId)
	if view == nil then
		return
	end
	for _, userId in saveSlots:playersOn(companyId) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			player:SetAttribute("DayNumber", view.day)
			player:SetAttribute("DayElapsed", math.floor(view.elapsed * 10 + 0.5) / 10)
			player:SetAttribute("DaySyncAt", workspace:GetServerTimeNow())
		end
	end
end
companies:setDayChangedHandler(pushDay)

-- Customer orders: prompts are validated like remote calls before any mutation.
local orderCallbacks
local performOrderAction

-- The carried-tree visual follows the authoritative order state.
local function syncCarriedVisual(player: Player, summary)
	local character = player.Character
	if not character then
		return
	end
	local carried = character:FindFirstChild("CarriedTree")
	local carriedNumber = carried and carried:GetAttribute("OrderNumber")
	if carriedNumber == nil then
		return
	end
	for _, order in ipairs(if type(summary) == "table" then summary.orders else {}) do
		if order.orderNumber == carriedNumber and order.carried then
			-- CM2-NET1: the net look follows the order (rejoin, netting by any channel).
			if carried:GetAttribute("Netted") ~= (order.netted == true) then
				WorldService.attachCarriedTree(
					character,
					order.orderNumber,
					order.speciesId,
					order.sizeId,
					order.netted == true
				)
			end
			return
		end
	end
	WorldService.detachCarriedTree(character)
end

companies:setCustomerOrdersChangedHandler(function(companyId: string, summary)
	local plotId = plots:getPlot(companyId)
	if plotId then
		WorldService.syncCustomerOrders(plotId, summary, orderCallbacks)
		-- CM2-NET1: the machine's arrow until the save nets its first tree.
		WorldService.setNetHint(plotId, type(summary) == "table" and summary.netHint == true)
	end
	-- Customers waiting for a loaded or expired order leave (CM2-N1).
	npc:onOrdersChanged(companyId, summary)
	for _, userId in saveSlots:playersOn(companyId) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			syncCarriedVisual(player, summary)
		end
	end
end)

-- CM2-R3: a live save that stops accepting mutations tells its players why.
companies:setSessionFailedHandler(function(companyId: string, code: string)
	warn(string.format("[ChristmasMarket2] %s stopped: %s", companyId, code))
	for _, userId in saveSlots:playersOn(companyId) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			player:SetAttribute("CompanyReady", false)
			player:SetAttribute("CompanyError", code)
		end
	end
end)

-- Server-side reach check for order interactions (prompts and remote calls alike).
local function withinReach(player: Player, target: BasePart?): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (target and root and root:IsA("BasePart")) then
		return false
	end
	return (root.Position - target.Position).Magnitude <= config.Customers.InteractDistance
end

local function orderReachAllowed(player: Player, action: string, payload): boolean
	local plotId = player:GetAttribute("PlotId")
	if type(plotId) ~= "string" or type(payload) ~= "table" then
		return false
	end
	-- Untrusted payloads reach this check before protocol validation.
	if action == Protocol.Actions.OrderCarry then
		return type(payload.orderNumber) == "number"
			and withinReach(player, WorldService.findOrderTarget(plotId, "Tree", payload.orderNumber))
	end
	if action == Protocol.Actions.OrderLoad then
		return type(payload.carNumber) == "number"
			and withinReach(player, WorldService.findOrderTarget(plotId, "Car", payload.carNumber))
	end
	if action == Protocol.Actions.OrderNet then
		return withinReach(player, WorldService.nettingTarget(plotId))
	end
	-- CM2-NET4
	if action == Protocol.Actions.OrderDrop then
		return withinReach(player, WorldService.inputRackTarget(plotId))
	end
	return true
end

local ORDER_ERROR_KEYS = {
	HandsFull = "handsFull",
	AlreadyCarried = "alreadyCarried",
	OutOfReach = "outOfReach",
	NotNetted = "notNetted",
	MachineBusy = "machineBusy",
	-- CM2-NET4
	BucketFull = "rackFull",
	InMachine = "rackFull",
	UseRack = "useRack",
}

-- The species, size and net state (CM2-NET1) of one of the player's open orders (CM2-12W), or nil, nil, false.
local function orderLook(player: Player, orderNumber: number): (string?, string?, boolean)
	local companyId = companyIdFor(player.UserId)
	local summary = if companyId then companies:getCustomerOrders(companyId) else nil
	local orders = if type(summary) == "table" and type(summary.orders) == "table" then summary.orders else {}
	for _, order in ipairs(orders) do
		if order.orderNumber == orderNumber then
			return order.speciesId, order.sizeId, order.netted == true
		end
	end
	return nil, nil, false
end

local function afterOrderAction(player: Player, action: string, response, payload)
	if not response.ok then
		if response.errorCode == "WrongCar" and type(payload) == "table" then
			tell(player, "wrongCar", payload.orderNumber, payload.orderNumber)
		elseif ORDER_ERROR_KEYS[response.errorCode] then
			tell(player, ORDER_ERROR_KEYS[response.errorCode])
		end
		return
	end
	-- CM2-SUP: supplier toasts carry server figures only.
	if type(response.data) == "table" then
		if action == Protocol.Actions.SupplierPlaceOrder then
			tell(player, "orderPlacedToast", response.data.quantity, response.data.cost, response.data.dueIn)
		elseif action == Protocol.Actions.SupplierSellBack then
			tell(player, "soldBackToast", response.data.sold, response.data.refund)
		end
	end
	local character = player.Character
	if
		(action == Protocol.Actions.OrderCarry or action == Protocol.Actions.OrderNet)
		and character
		and type(response.data) == "number"
	then
		-- CM2-NET1: Order.Net re-attaches the carried tree with the net look.
		local speciesId, sizeId, netted = orderLook(player, response.data)
		WorldService.attachCarriedTree(character, response.data, speciesId, sizeId, netted)
	elseif
		action == Protocol.Actions.OrderLoad
		or action == Protocol.Actions.OrderRelease
		or action == Protocol.Actions.OrderDrop -- CM2-NET4: the tree now lies in the input rack
	then
		-- The review toast (CM2-G15, reviews handler) replaces the old orderComplete toast.
		WorldService.detachCarriedTree(character)
	end
end

performOrderAction = function(player: Player, action: string, payload)
	if player:GetAttribute("CompanyReady") ~= true then
		return
	end
	local companyId = companyIdFor(player.UserId)
	if companyId == nil then
		return
	end
	if not orderReachAllowed(player, action, payload) then
		tell(player, "outOfReach")
		return
	end
	-- Request IDs are persisted, so they must stay unique across servers and restarts.
	local response = companies:handle(companyId, player.UserId, {
		version = Protocol.VERSION,
		requestId = "prompt_" .. HttpService:GenerateGUID(false),
		action = action,
		payload = payload,
	})
	afterOrderAction(player, action, response, payload)
end

orderCallbacks = {
	carry = function(player: Player, orderNumber: number)
		performOrderAction(player, Protocol.Actions.OrderCarry, { orderNumber = orderNumber })
	end,
	load = function(player: Player, carNumber: number)
		-- The saved state knows which order the player carries; the car supplies its number.
		local companyId = companyIdFor(player.UserId)
		if companyId == nil then
			return
		end
		local orderNumber = companies:getCarriedOrderNumber(companyId, player.UserId)
		if orderNumber == nil then
			return
		end
		performOrderAction(player, Protocol.Actions.OrderLoad, { orderNumber = orderNumber, carNumber = carNumber })
	end,
}

-- The netting machine (CM2-NET1): the prompt's hold events, validated like the counter (ready, plays
-- this plot, reach). Hold events only set the runtime machine lock; Triggered sends Order.Net.
local function nettingPlayer(player: Player, plotId: string): string?
	if player:GetAttribute("CompanyReady") ~= true then
		return nil
	end
	local companyId = companyIdFor(player.UserId)
	if
		companyId == nil
		or type(plotId) ~= "string"
		or plots:getPlot(companyId) ~= plotId
		or player:GetAttribute("PlotId") ~= plotId
	then
		return nil
	end
	if not withinReach(player, WorldService.nettingTarget(plotId)) then
		return nil
	end
	return companyId
end

local function netHoldBegan(player: Player, plotId: string)
	local companyId = nettingPlayer(player, plotId)
	if companyId == nil then
		return
	end
	local ok, code = companies:netHoldBegin(companyId, player.UserId)
	if not ok and code == "MachineBusy" then
		tell(player, "machineBusy")
	end
end

local function netHoldEnded(player: Player, plotId: string)
	local companyId = nettingPlayer(player, plotId)
	if companyId ~= nil then
		companies:netHoldEnd(companyId, player.UserId)
	end
end

local function netTriggered(player: Player, plotId: string)
	local companyId = nettingPlayer(player, plotId)
	if companyId == nil then
		return
	end
	local orderNumber = companies:getCarriedOrderNumber(companyId, player.UserId)
	if orderNumber ~= nil then
		performOrderAction(player, Protocol.Actions.OrderNet, { orderNumber = orderNumber })
	end
end

-- CM2-NET4 Amendment 1: the DropTree prompt's check: as nettingPlayer, but reach to the input rack,
-- and an out-of-reach player is told so.
local function dropPlayer(player: Player, plotId: string): string?
	if player:GetAttribute("CompanyReady") ~= true then
		return nil
	end
	local companyId = companyIdFor(player.UserId)
	if
		companyId == nil
		or type(plotId) ~= "string"
		or plots:getPlot(companyId) ~= plotId
		or player:GetAttribute("PlotId") ~= plotId
	then
		return nil
	end
	if not withinReach(player, WorldService.inputRackTarget(plotId)) then
		tell(player, "outOfReach")
		return nil
	end
	return companyId
end

-- CM2-NET4: the electric machine's DropTree prompt: the input rack is the reach target.
local function dropTreeTriggered(player: Player, plotId: string)
	local companyId = dropPlayer(player, plotId)
	if companyId == nil then
		return
	end
	local orderNumber = companies:getCarriedOrderNumber(companyId, player.UserId)
	if orderNumber ~= nil then
		performOrderAction(player, Protocol.Actions.OrderDrop, { orderNumber = orderNumber })
	end
end

WorldService.setNettingHandlers({
	holdBegan = netHoldBegan,
	holdEnded = netHoldEnded,
	triggered = netTriggered,
	dropTree = dropTreeTriggered, -- CM2-NET4
})

-- CM2-NET4 Amendment 1: the same call the orders handler makes.
resyncNettingOrders = function(plotId: string, companyId: string)
	WorldService.syncCustomerOrders(plotId, companies:getCustomerOrders(companyId), orderCallbacks)
end

-- StudioTestService drives the machine like the prompt does (`prompt net`).
orderCallbacks.netBegin = function(player: Player)
	local plotId = player:GetAttribute("PlotId")
	if type(plotId) == "string" then
		netHoldBegan(player, plotId)
	end
end
orderCallbacks.net = function(player: Player)
	local plotId = player:GetAttribute("PlotId")
	if type(plotId) == "string" then
		netTriggered(player, plotId)
	end
end

-- Manual checkout (CM2-N2): the counter prompt serves the customer at the counter. The
-- player is validated here (ready, plays this plot, interval, reach; empty hands only with
-- Customers.CheckoutCarry off); the price comes from the reservation and company and plot from
-- the server. No remote, no action. CM2-CHECKOUTCARRY: with the switch on, the validated player
-- holds the sold tree at once (or it waits next to the counter when their hands are full).
local checkoutLast: { [number]: number } = {}

-- CM2-G9d-b: `station` (default 1) names the checkout counter; anything but an integer 1..3 is
-- dropped before the interval stamp. The interval stays per player across stations.
local function checkoutAt(player: Player, plotId: string, station: number?)
	local at = if station == nil then 1 else station
	if type(at) ~= "number" or at ~= math.floor(at) or at < 1 or at > 3 then
		return
	end
	if player:GetAttribute("CompanyReady") ~= true then
		return
	end
	local companyId = companyIdFor(player.UserId)
	if
		companyId == nil
		or type(plotId) ~= "string"
		or plots:getPlot(companyId) ~= plotId
		or player:GetAttribute("PlotId") ~= plotId
	then
		return
	end
	local now = os.clock()
	local last = checkoutLast[player.UserId]
	if last ~= nil and now - last < config.Customers.Npc.CheckoutMinIntervalSeconds then
		return
	end
	checkoutLast[player.UserId] = now
	if not withinReach(player, WorldService.checkoutTarget(plotId, at)) then
		tell(player, "outOfReach")
		return
	end
	local carry = config.Customers.CheckoutCarry == true
	if not carry and companies:getCarriedOrderNumber(companyId, player.UserId) ~= nil then
		tell(player, "handsFull")
		return
	end
	-- The result is not shown here: the HUD and "Thanks so much!" show the sale.
	local ok, sale = npc:checkout(companyId, plotId, at, if carry then player.UserId else nil)
	if carry and ok and type(sale) == "table" and type(sale.order) == "table" then
		local orderNumber = sale.order.orderNumber
		if companies:getCarriedOrderNumber(companyId, player.UserId) == orderNumber then
			local character = player.Character
			if character then
				local speciesId, sizeId, netted = orderLook(player, orderNumber)
				WorldService.attachCarriedTree(character, orderNumber, speciesId, sizeId, netted)
			end
		else
			tell(player, "checkoutAtCounter")
		end
	end
end
WorldService.setCheckoutHandler(checkoutAt)

-- CM2-SPAWNbF: LoadCharacter fires CharacterAdded before the engine parents and places the
-- character (at the origin without a SpawnLocation); pivot once it is in the workspace, then
-- re-pivot while it lands off target.
local function spawnAtClaimedPlot(player: Player, character: Model)
	local plotId = player:GetAttribute("PlotId")
	if type(plotId) ~= "string" then
		return
	end
	local world = workspace:FindFirstChild("ChristmasMarketWorld")
	local plotsFolder = world and world:FindFirstChild("Plots")
	local plot = plotsFolder and plotsFolder:FindFirstChild(plotId)
	-- CM2-SPAWN: under AirJoin the character arrives at the lot entrance.
	local spawnName = if config.Start.AirJoin then "EntranceSpawn" else "Spawn"
	local spawn = plot and plot:FindFirstChild(spawnName)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not (spawn and spawn:IsA("BasePart") and root and root:IsA("BasePart")) then
		return
	end
	-- CM2-SPAWNbF: true while this function may still pivot the character (tests wait for it).
	character:SetAttribute("SpawnSettling", true)
	local function finish()
		character:SetAttribute("SpawnSettling", nil)
	end
	local rise = if spawnName == "EntranceSpawn" then 3 else 4
	local target = spawn.CFrame + Vector3.new(0, rise, 0)
	local start = config.Start
	local function stillCurrent(): boolean
		return player.Character == character and player:GetAttribute("PlotId") == plotId
	end
	-- Wait (bounded) until the engine has parented the character to the workspace.
	local deadline = os.clock() + start.SpawnParentTimeout
	while not character:IsDescendantOf(workspace) do
		if player.Character ~= character or os.clock() > deadline then
			finish()
			return
		end
		task.wait()
	end
	-- One frame for the engine's own placement, then pivot over it.
	task.wait()
	if not stillCurrent() then
		finish()
		return
	end
	character:PivotTo(target)
	funnel:mark(player, "AtLot")
	-- Settle: re-pivot (bounded) while the character lands off target.
	local repivots = 0
	local settleEnd = os.clock() + start.SpawnSettleSeconds
	while os.clock() < settleEnd do
		task.wait()
		if not stillCurrent() then
			finish()
			return
		end
		local distance = (root.Position - target.Position).Magnitude
		if AirSpawn.shouldRepivot(distance, repivots, start.SpawnSettleRange, start.SpawnMaxRepivots) then
			character:PivotTo(target)
			repivots += 1
		end
	end
	character:SetAttribute("SpawnRepivots", repivots)
	local distance = (root.Position - target.Position).Magnitude
	if distance > start.SpawnSettleRange then
		warn(
			string.format(
				"[ChristmasMarket2] spawn not settled for %d: %.1f studs from %s %s",
				player.UserId,
				distance,
				plotId,
				spawnName
			)
		)
	end
	finish()
end

-- A failing pass is logged and retried next interval instead of killing its loop.
local function every(seconds: number, label: string, pass: () -> (boolean, number, number))
	task.spawn(function()
		while true do
			task.wait(seconds)
			local called, ok, _, failures = pcall(pass)
			if not called then
				warn(string.format("[ChristmasMarket2] %s pass errored: %s", label, tostring(ok)))
			elseif not ok then
				warn(string.format("[ChristmasMarket2] %s failed for %d company sessions", label, failures))
			end
		end
	end)
end

every(config.SaveFlushSeconds, "save flush", function()
	return companies:flushDirty()
end)
every(config.SaveFlushSeconds, "save summaries", function()
	return saveSlots:flushSummaries()
end)
-- CM2-N1: customers walk; simulateCustomerVisits stays a headless and test path only.
every(config.Customers.Npc.ArrivalIntervalSeconds, "customer arrivals", function()
	return true, npc:arrivalPass(customersPaused), 0
end)
every(config.Customers.Npc.TickSeconds, "customer npcs", function()
	npc:tick()
	return true, 0, 0
end)
every(config.Staff.TickSeconds, "staff", function()
	staff:tick()
	return true, 0, 0
end)
every(config.CustomerVisitIntervalSeconds, "customer orders", function()
	return companies:serviceCustomerOrdersAll()
end)
-- CM2-NET4FIX: the electric netting queue on its own short pass
every(config.Netting.AdvanceIntervalSeconds, "electric netting", function()
	return companies:advanceElectricAll()
end)
every(config.Receiving.DeliveryPassSeconds, "deliveries", function()
	return companies:reconcileDeliveriesAll()
end)
every(config.CustomerVisitIntervalSeconds, "supplier stock refresh", function()
	return companies:refreshSupplierStockAll()
end)
every(config.AutoPricingIntervalSeconds, "automatic pricing", function()
	return companies:applyAutoPricingAll()
end)
every(config.Saves.LocatorRenewSeconds, "save locator", function()
	return saveSlots:renewLocations()
end)
-- CM2-BOOSTHUD: mirrors each player's Cash Rush seconds on the active save into the display-only attribute
-- CashRushLeft (0 without a healthy loaded save). The server never reads it back.
local function refreshBoostAttributes(): (boolean, number, number)
	for _, player in ipairs(Players:GetPlayers()) do
		local companyId = saveSlots:activeCompanyId(player.UserId)
		local value = BoostHud.serverValue(if companyId then companies:boostSeconds(companyId) else nil)
		if player:GetAttribute("CashRushLeft") ~= value then
			player:SetAttribute("CashRushLeft", value)
		end
	end
	return true, 0, 0
end
-- Cash Rush counts down only while its save is loaded (CM2-46a, no offline time).
every(ShopConfig.BoostTickSeconds, "boosts", function()
	local ok, ticked, failures = companies:tickBoostsAll(ShopConfig.BoostTickSeconds)
	refreshBoostAttributes()
	return ok, ticked, failures
end)
every(BoostHud.RefreshSeconds, "boost attributes", refreshBoostAttributes)
-- Daily reward streak (CM2-G11): paid into the active save, 2x for group members.
-- CM2-HOTFIX3: group membership through GetGroupsAsync, which sees a join made in this session
-- (Player:IsInGroup is cached per server). Used by daily rewards; may yield or error.
local function groupMember(userId: number, groupId: number): boolean
	return CommunityBoost.inGroups(GroupService:GetGroupsAsync(userId), groupId)
end
local dailyRewards = DailyRewardService.new({
	saveSlots = saveSlots,
	companies = companies,
	clock = businessClock,
	isInGroup = function(userId: number, groupId: number): boolean
		local player = Players:GetPlayerByUserId(userId)
		if not player then
			return false
		end
		return groupMember(userId, groupId)
	end,
	setAttribute = function(userId: number, name: string, value: any)
		local player = Players:GetPlayerByUserId(userId)
		if player then
			player:SetAttribute(name, value)
		end
	end,
})
every(config.DailyRewards.RefreshSeconds, "daily rewards", function()
	dailyRewards:refreshAll(saveSlots:activeUserIds())
	return true, 0, 0
end)
-- Advent calendar (CM2-A1): one door per UTC day Dec 1-24, paid once per player into the active save.
local function setPlayerAttribute(userId: number, name: string, value: any)
	local player = Players:GetPlayerByUserId(userId)
	if player then
		player:SetAttribute(name, value)
	end
end
local advent = AdventService.new({
	saveSlots = saveSlots,
	companies = companies,
	clock = businessClock,
	setAttribute = setPlayerAttribute,
})
-- Welcome gift (CM2-ONB6): one cosmetic decor for first joins in the ad window, real time.
local welcomeGift = WelcomeGiftService.new({
	saveSlots = saveSlots,
	companies = companies,
	clock = os.time,
	notify = function(userId: number, key: string)
		local player = Players:GetPlayerByUserId(userId)
		if player then
			tell(player, key)
		end
	end,
})
-- Community boost (CM2-COMMBOOST): once per player, group members claim Cash Rush in the active
-- save. GetGroupsAsync (as the daily check) sees a join made in this session.
local communityBoost = CommunityBoostService.new({
	saveSlots = saveSlots,
	companies = companies,
	clock = os.time,
	groupsOf = function(userId: number)
		return GroupService:GetGroupsAsync(userId)
	end,
	setAttribute = setPlayerAttribute,
})
-- Starter boost (CM2-STARTERBOOST): Cash Rush once per player on an activation of an own save.
local starterBoost = StarterBoostService.new({
	saveSlots = saveSlots,
	companies = companies,
	clock = os.time,
	notify = function(userId: number, key: string)
		local player = Players:GetPlayerByUserId(userId)
		if player then
			tell(player, key)
		end
	end,
	delay = task.delay,
})
-- Newcomer boost (CM2-STARTERBOOST B): hidden sale x2 for the first 10 minutes of a new profile's
-- play in its own saves; counted on the Cash Rush tick (no offline time).
local newcomer = NewcomerBoostService.new({
	saveSlots = saveSlots,
	companies = companies,
	userIds = function(): { number }
		local ids = {}
		for _, player in ipairs(Players:GetPlayers()) do
			table.insert(ids, player.UserId)
		end
		return ids
	end,
	defer = task.spawn,
})
every(ShopConfig.BoostTickSeconds, "newcomer", function()
	return newcomer:tick(ShopConfig.BoostTickSeconds)
end)
-- Player settings (CM2-MUSIC): the saved music volume as the MusicVolume attribute.
local playerSettings = PlayerSettingsService.new({
	saveSlots = saveSlots,
	clock = os.clock,
	setAttribute = setPlayerAttribute,
})
every(config.Advent.RefreshSeconds, "advent", function()
	advent:refreshAll(saveSlots:activeUserIds())
	return true, 0, 0
end)
-- Event shop (CM2-45): the open event's ID ("" = none) and seconds left for every client; the
-- shop rows come with Company.GetSummary.event.
local function publishEvent()
	local view = companies:eventView()
	ReplicatedStorage:SetAttribute("EventId", view.id)
	ReplicatedStorage:SetAttribute("EventEndsIn", view.endsIn)
end
publishEvent()
every(EventConfig.RefreshSeconds, "event", function()
	publishEvent()
	return true, 0, 0
end)
-- CM2-SEASON2-a: a season flip rebuilds every active lot's displays and bays; the map sign follows
-- at the next server start.
marketSeasonFlipped = function()
	local seen: { [string]: boolean } = {}
	for _, userId in saveSlots:activeUserIds() do
		local companyId = saveSlots:activeCompanyId(userId)
		if companyId ~= nil and not seen[companyId] then
			seen[companyId] = true
			companies:refreshPlacements(companyId)
			local plotId = plots:getPlot(companyId)
			if plotId ~= nil then
				WorldService.syncReceiving(plotId, companies:getReceivingView(companyId))
			end
		end
	end
end
every(config.MarketSeason.RefreshSeconds, "market season", function()
	publishMarketSeason()
	return true, 0, 0
end)
-- The save's day runs only while it is loaded (CM2-G12a); the measured wait is the step.
task.spawn(function()
	while true do
		local dt = task.wait(config.DayCycle.TickSeconds)
		local ok, err = pcall(companies.tickDayAll, companies, dt)
		if not ok then
			warn(string.format("[ChristmasMarket2] day tick errored: %s", tostring(err)))
		end
	end
end)
every(config.DayCycle.SyncSeconds, "day sync", function()
	local ids = companies:liveCompanyIds()
	for _, id in ids do
		pushDay(id)
	end
	return true, #ids, 0
end)
-- Hours played count only with an active, ready save (CM2-G12b).
every(config.Leaderboards.PlaytimeTickSeconds, "playtime", function()
	local counted = 0
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("CompanyReady") == true then
			leaderboards:addPlaytime(player.UserId, config.Leaderboards.PlaytimeTickSeconds)
			counted += 1
		end
	end
	for _, player in Players:GetPlayers() do
		pushYou(player)
	end
	return true, counted, 0
end)
every(config.Leaderboards.WriteIntervalSeconds, "leaderboard writes", function()
	local written = collectLeaderboards(false)
	return true, written, 0
end)
every(config.Leaderboards.VillageRefreshSeconds, "village board", function()
	publishVillage()
	return true, 0, 0
end)
task.spawn(function()
	task.wait(config.Leaderboards.FirstReadDelaySeconds)
	while true do
		local ok, err = pcall(refreshLeaderboards)
		if not ok then
			warn(string.format("[ChristmasMarket2] leaderboard refresh errored: %s", tostring(err)))
		end
		task.wait(config.Leaderboards.ReadIntervalSeconds)
	end
end)
task.spawn(function()
	monetization:refreshPrices()
end)

-- CM2-VIP: the VIP schedule, once per TickSeconds; an error warns once per text.
task.spawn(function()
	local warned: { [string]: boolean } = {}
	while true do
		task.wait(config.VipGuest.TickSeconds)
		local ok, err = pcall(vip.tick, vip)
		if not ok then
			local text = tostring(err)
			if not warned[text] then
				warned[text] = true
				warn(string.format("[ChristmasMarket2] VIP guest tick errored: %s", text))
			end
		end
	end
end)

-- CM2-EVENTVIP: mirrors the VIP Night phase to ReplicatedStorage for the banner, once per
-- PublishSeconds; an error warns once per text.
task.spawn(function()
	local warned: { [string]: boolean } = {}
	while true do
		local ok, err = pcall(EventVipClock.publish, ReplicatedStorage)
		if not ok then
			local text = tostring(err)
			if not warned[text] then
				warned[text] = true
				warn(string.format("[ChristmasMarket2] VIP Night publish errored: %s", text))
			end
		end
		task.wait(config.EventVip.PublishSeconds)
	end
end)

local function isInGame(player: Player): boolean
	return player.Parent == Players
end

-- Mirrors a loaded company into its plot: stand, lot, parking, displayed trees and orders.
local function syncPlotWorld(plotId: string, companyId: string, state)
	WorldService.applyHQVisual(plotId, Progression.hqLevel(state), HqFrame.of(state)) -- CM2-32/33b
	WorldService.applyLotExpansionVisual(plotId, Progression.lotLevel(state))
	WorldService.applyParkingVisual(plotId, Progression.parkingSpaces(state))
	WorldService.setNettingElectric(plotId, state.progression.electricNetter == 1) -- CM2-NET4
	WorldService.syncDisplayedTrees(plotId, state.layout.placements, state.mediumPrices)
	local orders = companies:getCustomerOrders(companyId)
	WorldService.syncCustomerOrders(plotId, orders, orderCallbacks)
	WorldService.setNetHint(plotId, type(orders) == "table" and orders.netHint == true) -- CM2-NET1
	WorldService.syncReceiving(plotId, companies:getReceivingView(companyId))
	StaffNpcWorld.syncBreakArea(plotId, state.breakArea)
	WorldService.syncDecor(plotId, state.decorPlacements) -- CM2-DECO3
	staffGate:mark(companyId, plotId, companies:sessionToken(companyId)) -- CM2-HOTFIX4
end

local function clearPlotVisuals(plotId: string)
	staffGate:clearPlot(plotId) -- CM2-HOTFIX4
	WorldService.applyHQVisual(plotId, 1)
	WorldService.applyLotExpansionVisual(plotId, 0)
	WorldService.applyParkingVisual(plotId, 0)
	WorldService.setNettingElectric(plotId, false) -- CM2-NET4
	WorldService.syncDisplayedTrees(plotId, {})
	WorldService.syncCustomerOrders(plotId, nil, nil)
	WorldService.setNetHint(plotId, false) -- CM2-NET1
	WorldService.syncReceiving(plotId, nil)
	WorldService.setLotSign(plotId, nil)
	StaffNpcWorld.syncBreakArea(plotId, nil)
	WorldService.syncDecor(plotId, {}) -- CM2-DECO3
end

-- A played save mirrors into its plot and marks the player ready. A player joining a live
-- shared session gets no state: its plot already shows the save.
saveSlots:setActivationHandlers(function(userId: number, companyId: string, plotId: string, state, view)
	if state then
		syncPlotWorld(plotId, companyId, state)
	end
	-- Every activation refreshes the sign, so a later owner join retries the name filter.
	refreshLotSign(companyId)
	local player = Players:GetPlayerByUserId(userId)
	if player then
		player:SetAttribute("PlotId", plotId)
		funnel:activated(player)
		player:SetAttribute("ActiveSaveId", string.match(companyId, "^save:(.+)$"))
		player:SetAttribute("ActiveSaveRole", view.role)
		player:SetAttribute("ActiveSaveSize", view.size)
		-- The save name goes to owners only (filter rule, CM2-S2).
		player:SetAttribute("ActiveSaveName", view.saveName)
		player:SetAttribute("ActiveSaveOwnerName", view.ownerName)
		player:SetAttribute("CompanyError", nil)
		player:SetAttribute("PlotPickSaveId", nil)
		player:SetAttribute("TutorialStep", companies:tutorialAttribute(companyId))
		funnel:tutorial(player, companies:tutorialAttribute(companyId), false)
		pushDay(companyId)
		player:SetAttribute("CompanyReady", true)
		-- CM2-ONB6: the welcome gift check runs off the activation path.
		task.spawn(function()
			newcomer:refresh(userId) -- CM2-STARTERBOOST B
			local gifted = welcomeGift:tryGrant(userId)
			starterBoost:onActivated(userId, gifted == true) -- CM2-STARTERBOOST
		end)
		if config.Start.AirJoin then
			player:SetAttribute("JoinSaveId", nil)
		end
		-- CM2-SPAWN: without a living character (an air join, or a death without a lot) one
		-- spawns now, at the entrance.
		if config.Start.AirJoin and AirSpawn.needsCharacter(player.Character) then
			task.spawn(player.LoadCharacter, player)
		elseif player.Character then
			task.spawn(spawnAtClaimedPlot, player, player.Character)
		end
	end
	-- Pass perks follow the players on the save (CM2-46a).
	monetization:refreshPerks(companyId)
end, function(userId: number, companyId: string, plotId: string?, plotReleased: boolean)
	if plotReleased then
		signNames[companyId] = nil
	end
	if plotReleased and plotId then
		-- The next claimant must not inherit the previous owner's stand, lot, trees or customers.
		npc:clearPlot(plotId)
		staff:clearPlot(plotId)
		clearPlotVisuals(plotId)
	end
	local player = Players:GetPlayerByUserId(userId)
	if player then
		WorldService.detachCarriedTree(player.Character)
		player:SetAttribute("CompanyReady", false)
		player:SetAttribute("PlotId", nil)
		player:SetAttribute("ActiveSaveId", nil)
		player:SetAttribute("ActiveSaveName", nil)
		player:SetAttribute("ActiveSaveRole", nil)
		player:SetAttribute("ActiveSaveSize", nil)
		player:SetAttribute("ActiveSaveOwnerName", nil)
		player:SetAttribute("TutorialStep", nil)
		player:SetAttribute("DayNumber", nil)
		player:SetAttribute("DayElapsed", nil)
		player:SetAttribute("DaySyncAt", nil)
	end
	monetization:refreshPerks(companyId, userId)
end)

-- Co-op teams (CM2-S2): a removed member learns why; a team change refreshes open team panels.
saveSlots:setTeamHandlers(function(userId: number, _saveId: string)
	local player = Players:GetPlayerByUserId(userId)
	if player then
		player:SetAttribute("CompanyError", "RemovedFromSave")
	end
end, function(companyId: string, size: string?)
	for _, userId in saveSlots:playersOn(companyId) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			if size ~= nil then
				player:SetAttribute("ActiveSaveSize", size)
			end
			local revision = player:GetAttribute("TeamRevision")
			player:SetAttribute("TeamRevision", (if type(revision) == "number" then revision else 0) + 1)
		end
	end
end)

-- Untrusted `Save.*` requests from the save picker.
local function handleSaveAction(player: Player, request)
	local response = saveSlots:handle(player.UserId, request)
	local action = type(request) == "table" and request.action or nil
	if response.ok and (action == Protocol.SaveActions.Plots or action == Protocol.SaveActions.Start) then
		-- CM2-ONB1: Save.Plots marks the save before activation; activation marks it too
		-- (funnel:activated). CM2-SPAWN: a Start failure never sets CompanyError; the save panel shows it.
		funnel:mark(player, "SaveChosen")
	end
	if response.ok and action == Protocol.SaveActions.Rename and type(response.data) == "table" then
		if response.data.saveId == player:GetAttribute("ActiveSaveId") then
			player:SetAttribute("ActiveSaveName", response.data.name)
		end
		refreshLotSign("save:" .. response.data.saveId)
	elseif not response.ok and action == Protocol.SaveActions.Play then
		-- CM2-PP: the plot picker shows PlotTaken itself.
		if saveSlots:activeCompanyId(player.UserId) == nil and response.errorCode ~= "PlotTaken" then
			player:SetAttribute("CompanyError", response.errorCode)
		end
	end
	return response
end
saveAction.OnServerInvoke = handleSaveAction

-- A teleport for a free plot carries the save to play on arrival (validated here).
local function noFreePlotJoin(player: Player): (string?, number?)
	local ok, joinData = pcall(function()
		return player:GetJoinData()
	end)
	if not ok or type(joinData) ~= "table" or joinData.SourcePlaceId ~= game.PlaceId then
		return nil, nil
	end
	local teleportData = joinData.TeleportData
	local data = type(teleportData) == "table" and teleportData.cm2NoFreePlot or nil
	if type(data) ~= "table" or not SaveProfile.isSaveId(data.saveId) then
		return nil, nil
	end
	local attempt = data.attempt
	if
		type(attempt) ~= "number"
		or attempt ~= math.floor(attempt)
		or attempt < 1
		or attempt > config.Saves.MaxPlotTeleports
	then
		return nil, nil
	end
	return data.saveId, attempt
end

-- A Save.Teleport arrival (CM2-S3). Teleport data is client-routed and untrusted: only a
-- valid save ID and an optional valid code pass, and arrive() checks both again.
local function crossServerJoin(player: Player)
	local ok, joinData = pcall(function()
		return player:GetJoinData()
	end)
	if not ok or type(joinData) ~= "table" or joinData.SourcePlaceId ~= game.PlaceId then
		return nil
	end
	local teleportData = joinData.TeleportData
	local data = type(teleportData) == "table" and teleportData.cm2Join or nil
	if type(data) ~= "table" or not SaveProfile.isSaveId(data.saveId) then
		return nil
	end
	if data.code ~= nil and not BusinessState.isInviteCode(data.code) then
		return nil
	end
	return { saveId = data.saveId, code = data.code }
end

local function onPlayerAdded(player: Player)
	-- Robux spent and game passes (CM2-46a); independent of the save picker.
	task.spawn(function()
		monetization:onPlayerJoined(player.UserId)
	end)
	-- The stored hours played (CM2-G12b), so the "You" row has a total before the first write.
	task.spawn(function()
		leaderboards:loadPlayer(player.UserId)
	end)
	player.CharacterAdded:Connect(function(character)
		CustomerNpcWorld.assignPlayerCharacter(character)
		-- A respawn drops the carried tree back at the pickup spot.
		local companyId = companyIdFor(player.UserId)
		if companyId then
			companies:releaseCarried(companyId, player.UserId)
		end
		if config.Start.AirJoin then
			-- CM2-SPAWN: CharacterAutoLoads is off, so a player on a lot respawns here; without
			-- a lot the dead character goes and the next activation spawns one.
			local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
			if humanoid and humanoid:IsA("Humanoid") then
				humanoid.Died:Connect(function()
					task.delay(Players.RespawnTime, function()
						if isInGame(player) and player.Character == character then
							if AirSpawn.afterDeath(player:GetAttribute("PlotId")) == "Respawn" then
								player:LoadCharacter()
							else
								player.Character = nil
								character:Destroy()
							end
						end
					end)
				end)
			end
		end
		spawnAtClaimedPlot(player, character)
	end)
	-- A character that spawned before this handler ran still joins PlayerCharacter (F6).
	if player.Character then
		CustomerNpcWorld.assignPlayerCharacter(player.Character)
	end
	player:SetAttribute("CompanyReady", false)
	local profile, profileError = saveSlots:openProfile(player.UserId)
	if not isInGame(player) then
		return
	end
	if not profile then
		player:SetAttribute("ProfileReady", false)
		player:SetAttribute("CompanyError", profileError)
		warn(string.format("[ChristmasMarket2] profile load failed for %d: %s", player.UserId, tostring(profileError)))
		return
	end
	player:SetAttribute("ProfileReady", true)
	funnel:begin(player, profile.tutorialOffered ~= true)
	playerSettings:onPlayerJoined(player.UserId)
	task.spawn(function()
		dailyRewards:onPlayerJoined(player.UserId)
	end)
	task.spawn(function()
		advent:onPlayerJoined(player.UserId)
	end)
	task.spawn(function()
		communityBoost:onPlayerJoined(player.UserId)
	end)
	local arrival = crossServerJoin(player)
	if arrival then
		local arrived, arriveError = saveSlots:arrive(player.UserId, arrival)
		if not arrived and isInGame(player) then
			player:SetAttribute("CompanyError", arriveError)
		end
		return
	end
	local saveId, attempt = noFreePlotJoin(player)
	if saveId and attempt then
		-- CM2-PP: the arriving player picks a plot again (PlotPicker); the attempt rides along.
		saveSlots:noteArrival(player.UserId, saveId, attempt)
		player:SetAttribute("PlotPickSaveId", saveId)
		return
	end
	if config.Start.AirJoin then
		-- CM2-SPAWN: the player picks a lot and a save from the air (Save.Lots/Hold/Start); a
		-- save of theirs that is live here is offered first.
		player:SetAttribute("JoinSaveId", saveSlots:liveSaveFor(player.UserId))
	end
end

local TELEPORT_RESULT_ERRORS = {
	[Enum.TeleportResult.GameFull] = "ServerFull",
	[Enum.TeleportResult.GameEnded] = "SaveServerGone",
	[Enum.TeleportResult.GameNotFound] = "SaveServerGone",
}

TeleportService.TeleportInitFailed:Connect(function(player: Player, result: Enum.TeleportResult)
	-- Amendment A1.4: a teleport already in progress changes nothing.
	if result == Enum.TeleportResult.IsTeleporting then
		return
	end
	if joinTeleports[player.UserId] then
		joinTeleports[player.UserId] = nil
		local code = TELEPORT_RESULT_ERRORS[result] or "TeleportFailed"
		teleportErrorSeq += 1
		player:SetAttribute("SaveTeleportError", code .. ":" .. teleportErrorSeq)
		return
	end
	player:SetAttribute("CompanyError", "NoFreePlot")
end)

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
	-- CM2-SPAWN: a leaving player's lot hold frees the lot at once.
	plots:releaseHold(player.UserId)
	joinTeleports[player.UserId] = nil
	checkoutLast[player.UserId] = nil
	funnel:forget(player.UserId)
	local userId = player.UserId
	-- Leaderboard values while the save and the ledger record are still here (CM2-G12b).
	local companyId = companyIdFor(userId)
	if companyId then
		reportCompany(companyId)
	end
	reportRobux(userId)
	newcomer:forgetUser(player.UserId) -- CM2-STARTERBOOST B: flush before the profile cache goes
	local ok, errorCode = saveSlots:leave(player.UserId, true)
	if not ok then
		warn(string.format("[ChristmasMarket2] save unload failed for %d: %s", player.UserId, tostring(errorCode)))
	end
	companies:forgetUser(player.UserId)
	monetization:forgetUser(player.UserId)
	offers:forgetUser(player.UserId)
	dailyRewards:forgetUser(player.UserId)
	advent:forgetUser(player.UserId)
	communityBoost:forgetUser(player.UserId)
	playerSettings:forgetUser(player.UserId)
	task.spawn(function()
		leaderboards:flushUser(userId)
		leaderboards:forgetPlayer(userId)
	end)
end)

local ORDER_REACH_ACTIONS = {
	[Protocol.Actions.OrderCarry] = true,
	[Protocol.Actions.OrderLoad] = true,
	[Protocol.Actions.OrderNet] = true,
}

-- Lot.Like (CM2-G15): validated, rate-limited, within reach of the target's sign; the liked
-- company comes from the plot claim, never from the client. Own and co-op saves are refused.
local function likeLot(player: Player, request)
	local valid, validationError = Protocol.validateRequest(request)
	if not valid then
		return { ok = false, errorCode = validationError }
	end
	if not companies:allowLike(player.UserId) then
		return { ok = false, errorCode = "RateLimited" }
	end
	local plotId = request.payload.plotId
	local target = plots:holderOf(plotId)
	if target == nil then
		return { ok = false, errorCode = "LotUnavailable" }
	end
	if not withinReach(player, WorldService.lotSignTarget(plotId)) then
		return { ok = false, errorCode = "OutOfReach" }
	end
	local response = companies:likeLot(target, player.UserId)
	if response.ok then
		refreshLotSign(target)
	end
	return response
end

-- Vip.Dismiss (CM2-VIPDISMISS): validated, rate-limited, only on the player's own active lot; the
-- server decides from the VIP state (session state only, no save change, no money moves).
local function dismissVip(player: Player, request)
	local valid, validationError = Protocol.validateRequest(request)
	if not valid then
		return { ok = false, errorCode = validationError }
	end
	if not companies:allowVipDismiss(player.UserId) then
		return { ok = false, errorCode = "RateLimited" }
	end
	local companyId = saveSlots:activeCompanyId(player.UserId)
	if companyId == nil or plots:getPlot(companyId) ~= request.payload.plotId then
		return { ok = false, errorCode = "Forbidden" }
	end
	local ok, code = vip:dismiss(companyId)
	if not ok then
		return { ok = false, errorCode = code }
	end
	return { ok = true, data = { left = true } }
end

-- CM2-SHOPAPPEAL-a: the cash purchases whose InsufficientFunds is an offer moment.
local SHORTFALL_ACTIONS: { [string]: boolean } = {
	[Protocol.Actions.SupplierPlaceOrder] = true,
	[Protocol.Actions.EmployeeHire] = true,
	[Protocol.Actions.ProgressionBuyLotExpansion] = true,
	[Protocol.Actions.ProgressionBuyParking] = true,
	[Protocol.Actions.ProgressionBuyHQ] = true,
	[Protocol.Actions.ProgressionBuyElectricNetter] = true,
	[Protocol.Actions.DecorBuy] = true,
	[Protocol.Actions.EventBuy] = true,
}

local function handleBusinessAction(player: Player, request)
	if player:GetAttribute("CompanyReady") ~= true then
		return { ok = false, errorCode = "CompanyUnavailable" }
	end
	if type(request) == "table" and request.action == Protocol.Actions.LotLike then
		return likeLot(player, request)
	end
	if type(request) == "table" and request.action == Protocol.Actions.VipDismiss then
		return dismissVip(player, request)
	end
	if type(request) == "table" and request.action == Protocol.Actions.DailyClaim then
		return dailyRewards:handle(player.UserId, request)
	end
	if type(request) == "table" and request.action == Protocol.Actions.AdventOpen then
		return advent:handle(player.UserId, request)
	end
	if type(request) == "table" and request.action == Protocol.Actions.CommunityClaim then
		return communityBoost:handle(player.UserId, request)
	end
	if
		type(request) == "table"
		and (
			request.action == Protocol.Actions.SettingsSetMusicVolume
			or request.action == Protocol.Actions.SettingsSetEffectsVolume
			or request.action == Protocol.Actions.SettingsSetMusicTrack
		)
	then
		return playerSettings:handle(player.UserId, request)
	end
	-- Order interactions need the player next to the tree or car, whichever channel is used.
	local action = type(request) == "table" and request.action
	if
		type(action) == "string"
		and ORDER_REACH_ACTIONS[action]
		and not orderReachAllowed(player, action, request.payload)
	then
		return { ok = false, errorCode = "OutOfReach" }
	end
	local companyId = companyIdFor(player.UserId)
	if companyId == nil then
		return { ok = false, errorCode = "CompanyUnavailable" }
	end
	local response = companies:handle(companyId, player.UserId, request)
	-- CM2-SHOPAPPEAL-a: "not enough cash" for a purchase in cash is the Shortfall moment.
	if response.errorCode == "InsufficientFunds" and type(action) == "string" and SHORTFALL_ACTIONS[action] then
		offers:moment(player.UserId, "Shortfall")
	end
	if not response.ok then
		return response
	end
	-- handle() succeeded, so request passed validation and is a table. Progression purchases
	-- update the plot through the progression handler (CM2-G9a).
	afterOrderAction(player, request.action, response, request.payload)
	-- CM2-REBIRTH RB9: reload the save (final save, then a fresh load rebuilds the world). On a failed
	-- reload the rebirth still stands; the world flags already refreshed the plot.
	if request.action == Protocol.Actions.RebirthConfirm then
		local saveId = string.match(companyId, "^save:(.+)$")
		local reloaded = saveId ~= nil and saveSlots:play(player.UserId, saveId, { reload = true }) == true
		if type(response.data) == "table" then
			response.data.reloaded = reloaded
		end
		if not reloaded then
			warn(string.format("[ChristmasMarket2] rebirth reload failed for %s", companyId))
		end
	end
	return response
end
businessAction.OnServerInvoke = handleBusinessAction

-- Untrusted Shop.* requests (CM2-46a); the offer actions go to OfferService (CM2-SHOPAPPEAL-a).
shopAction.OnServerInvoke = function(player: Player, request)
	if
		type(request) == "table"
		and (request.action == Protocol.ShopActions.OfferAsk or request.action == Protocol.ShopActions.OfferAnswer)
	then
		return offers:handle(player.UserId, request)
	end
	return monetization:handle(player.UserId, request)
end

-- Developer-product receipts (CM2-46a): PurchaseGranted only after the grant, the save of the
-- company record and the ledger entry; everything else is NotProcessedYet and retried by
-- Roblox. Unknown product IDs are never granted.
MarketplaceService.ProcessReceipt = function(info)
	local called, decision = pcall(function()
		return monetization:processReceipt({
			PlayerId = info.PlayerId,
			ProductId = info.ProductId,
			PurchaseId = info.PurchaseId,
			CurrencySpent = if info.CurrencyType == Enum.CurrencyType.Robux then info.CurrencySpent else 0,
		})
	end)
	if called and decision == "PurchaseGranted" then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	if not called then
		warn(string.format("[ChristmasMarket2] ProcessReceipt errored: %s", tostring(decision)))
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Game passes bought in this session take effect at once (CM2-46a).
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
	monetization:onPassPurchaseFinished(player.UserId, passId, purchased)
	if purchased then
		offers:notePurchase(player.UserId) -- CM2-SHOPAPPEAL-a
		tell(player, "shopPassActive")
	end
end)

-- Studio-only test instrument for reproducible playtests (docs/TEST_PLAN.md). The hook is
-- never created on live servers (the release build omits StudioTestService), and clients
-- cannot reach a ServerStorage BindableFunction.
if RunService:IsStudio() then
	local module = script.Parent.Services:FindFirstChild("StudioTestService")
	if module then
		require(module).install({
			companies = companies,
			plots = plots,
			npc = npc,
			staff = staff,
			saveSlots = saveSlots,
			monetization = monetization,
			offers = offers, -- CM2-SHOPAPPEAL-a
			sessionStats = sessionStats, -- CM2-SHOPAPPEAL-b
			toasts = toasts, -- CM2-SHOPAPPEAL-c
			vip = vip, -- CM2-VIP
			dailyRewards = dailyRewards,
			advent = advent,
			welcomeGift = welcomeGift,
			communityBoost = communityBoost,
			starterBoost = starterBoost, -- CM2-STARTERBOOST
			newcomer = newcomer, -- CM2-STARTERBOOST B
			publishEvent = publishEvent,
			setMarketSeasonForce = setMarketSeasonForce, -- CM2-SEASON2-a
			ledger = ledger,
			leaderboards = leaderboards,
			funnel = funnel,
			collectLeaderboards = collectLeaderboards,
			refreshLeaderboards = refreshLeaderboards,
			orderCallbacks = orderCallbacks,
			checkoutAt = checkoutAt,
			companyIdFor = companyIdFor,
			handleBusinessAction = handleBusinessAction,
			handleSaveAction = handleSaveAction,
			persistenceStoreName = PersistenceService.STORE_NAME,
			locatorMap = locatorMap,
			locatorKey = SaveLocatorService.keyFor,
			syncPlotWorld = syncPlotWorld,
			clearPlotVisuals = clearPlotVisuals,
			businessClock = businessClock,
			advanceClock = function(seconds: number): number
				clockOffset += seconds
				workspace:SetAttribute("BusinessClockOffset", clockOffset)
				return clockOffset
			end,
			setCustomersPaused = function(paused: boolean)
				customersPaused = paused
			end,
			customersPaused = function(): boolean
				return customersPaused
			end,
		})
	else
		warn("[ChristmasMarket2] StudioTestService missing; StudioTestHook not installed")
	end
end

for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

game:BindToClose(function()
	-- No customer survives the server: avatars, cars and carried trees go first (CM2-N1).
	npc:shutdown()
	-- Staff avatars go too (CM2-25/26).
	staff:shutdown()
	PassersbyTemplates.shutdown()
	-- Refuse new save work first, so no save can start loading after this point.
	saveSlots:beginShutdown()
	-- Unload in parallel: sequential saves with retry backoff can exceed the shutdown budget.
	-- activeUserIds() covers every active save, including the Studio shadow player.
	for _, userId in saveSlots:activeUserIds() do
		task.spawn(pcall, saveSlots.leave, saveSlots, userId, true)
	end
	-- pendingCount() also covers final leaves already past activeUserIds() (PlayerRemoving)
	-- and every save action in flight.
	pcall(newcomer.flushAll, newcomer) -- CM2-STARTERBOOST B
	local waited = 0
	while saveSlots:pendingCount() > 0 and waited < SHUTDOWN_WAIT_SECONDS do
		waited += task.wait(0.1)
	end
	-- CM2-SAVESTAT: the final saves' summaries, best effort.
	pcall(saveSlots.flushSummaries, saveSlots, true)
	-- Leaderboards last, best effort: the saves come first (CM2-G12b).
	pcall(leaderboards.flush, leaderboards, true)
end)

print(string.format("[ChristmasMarket2] Server booted. Starting cash: %d", config.StartingCash))
