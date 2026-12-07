--!strict
-- Executes every unit-test case outside Studio for local and CI feedback.
local fs = require("@lune/fs")
local process = require("@lune/process")

type Node = {
	Name: string,
	Parent: Node?,
	Path: string?,
	[string]: unknown,
}

local function child(parent: Node, name: string, path: string?): Node
	local node: Node = {
		Name = name,
		Parent = parent,
		Path = path,
	}
	function node:WaitForChild(childName: string): Node
		local result = self[childName]
		assert(type(result) == "table", string.format("%s has no child %s", self.Name, childName))
		return result :: Node
	end
	parent[name] = node
	return node
end

local replicatedStorage = { Name = "ReplicatedStorage" } :: Node
function replicatedStorage:WaitForChild(childName: string): Node
	local result = self[childName]
	assert(type(result) == "table", string.format("%s has no child %s", self.Name, childName))
	return result :: Node
end
local shared = child(replicatedStorage, "Shared")
local serverScriptService = { Name = "ServerScriptService" } :: Node
function serverScriptService:WaitForChild(childName: string): Node
	local result = self[childName]
	assert(type(result) == "table", string.format("%s has no child %s", self.Name, childName))
	return result :: Node
end
local server = child(serverScriptService, "Server")
local services = child(server, "Services")
for name, path in pairs({
	AdventService = "src/server/Services/AdventService.lua",
	AirSpawn = "src/server/Services/AirSpawn.lua",
	AnalyticsService = "src/server/Services/AnalyticsService.lua",
	CompanyCocoa = "src/server/Services/CompanyCocoa.lua", -- CM2-COCOA1
	CompanyDayCycle = "src/server/Services/CompanyDayCycle.lua",
	CompanyDecor = "src/server/Services/CompanyDecor.lua", -- CM2-DECO1
	CompanyDecorPlace = "src/server/Services/CompanyDecorPlace.lua", -- CM2-DECO3
	CompanyHqMove = "src/server/Services/CompanyHqMove.lua", -- CM2-32/33b
	CompanyDecorVisit = "src/server/Services/CompanyDecorVisit.lua", -- CM2-35c
	DecorWorld = "src/server/Services/DecorWorld.lua", -- CM2-DECO3
	CompanyEvents = "src/server/Services/CompanyEvents.lua",
	CompanyMilestones = "src/server/Services/CompanyMilestones.lua",
	CompanyNetting = "src/server/Services/CompanyNetting.lua",
	CompanyProgression = "src/server/Services/CompanyProgression.lua",
	CompanyQuests = "src/server/Services/CompanyQuests.lua",
	CompanyRebirth = "src/server/Services/CompanyRebirth.lua", -- CM2-REBIRTH
	CompanyPurchases = "src/server/Services/CompanyPurchases.lua",
	CompanyStaff = "src/server/Services/CompanyStaff.lua",
	CompanyStateService = "src/server/Services/CompanyStateService.lua",
	CompanyTutorial = "src/server/Services/CompanyTutorial.lua",
	CustomerOrderService = "src/server/Services/CustomerOrderService.lua",
	CustomerNpcService = "src/server/Services/CustomerNpcService.lua",
	CustomerService = "src/server/Services/CustomerService.lua",
	SupplierStockService = "src/server/Services/SupplierStockService.lua",
	LotManagerJob = "src/server/Services/LotManagerJob.lua", -- CM2-G9c
	CustomerSimulationService = "src/server/Services/CustomerSimulationService.lua",
	DailyRewardService = "src/server/Services/DailyRewardService.lua",
	EmployeeService = "src/server/Services/EmployeeService.lua",
	EventVipClock = "src/server/Services/EventVipClock.lua", -- CM2-EVENTVIP
	InviteCodeService = "src/server/Services/InviteCodeService.lua",
	LeaderboardService = "src/server/Services/LeaderboardService.lua",
	MonetizationService = "src/server/Services/MonetizationService.lua",
	OfferService = "src/server/Services/OfferService.lua", -- CM2-SHOPAPPEAL-a
	OnboardingFunnel = "src/server/Services/OnboardingFunnel.lua",
	PersistenceService = "src/server/Services/PersistenceService.lua",
	PlacementService = "src/server/Services/PlacementService.lua",
	PlayerSettingsService = "src/server/Services/PlayerSettingsService.lua",
	PlotService = "src/server/Services/PlotService.lua",
	PricingService = "src/server/Services/PricingService.lua",
	ProgressionService = "src/server/Services/ProgressionService.lua",
	PurchaseLedgerService = "src/server/Services/PurchaseLedgerService.lua",
	SaveLocatorService = "src/server/Services/SaveLocatorService.lua",
	SaveSlotCrossServer = "src/server/Services/SaveSlotCrossServer.lua",
	SaveSlotPicker = "src/server/Services/SaveSlotPicker.lua",
	SaveSlotService = "src/server/Services/SaveSlotService.lua",
	SaveSlotShared = "src/server/Services/SaveSlotShared.lua",
	SaveSlotStart = "src/server/Services/SaveSlotStart.lua",
	SaveSlotJoin = "src/server/Services/SaveSlotJoin.lua",
	SaveSlotTeam = "src/server/Services/SaveSlotTeam.lua",
	SessionStatsService = "src/server/Services/SessionStatsService.lua", -- CM2-SHOPAPPEAL-b
	SocialToastService = "src/server/Services/SocialToastService.lua", -- CM2-SHOPAPPEAL-c
	StaffNpcService = "src/server/Services/StaffNpcService.lua",
	StaffPlotGate = "src/server/Services/StaffPlotGate.lua", -- CM2-HOTFIX4
	StarterBoostService = "src/server/Services/StarterBoostService.lua", -- CM2-STARTERBOOST
	StudioTestService = "src/server/Services/StudioTestService.lua",
	CommunityBoostService = "src/server/Services/CommunityBoostService.lua",
	NewcomerBoostService = "src/server/Services/NewcomerBoostService.lua", -- CM2-STARTERBOOST B
	VipGuestService = "src/server/Services/VipGuestService.lua", -- CM2-VIP
	WelcomeGiftService = "src/server/Services/WelcomeGiftService.lua",
}) do
	child(services, name, path)
end
local sourcePaths = {
	AdventCalendar = "src/shared/AdventCalendar.lua",
	Appeal = "src/shared/Appeal.lua", -- CM2-35a
	ArtLibrary = "src/shared/ArtLibrary.lua",
	ArtPalette = "src/shared/ArtPalette.lua",
	BoostHud = "src/shared/BoostHud.lua", -- CM2-BOOSTHUD
	BusinessState = "src/shared/BusinessState.lua",
	CocoaMachine = "src/shared/CocoaMachine.lua", -- CM2-COCOA1
	CustomerProfile = "src/shared/CustomerProfile.lua",
	CustomerSelection = "src/shared/CustomerSelection.lua",
	DailyRewards = "src/shared/DailyRewards.lua",
	DayCycle = "src/shared/DayCycle.lua",
	DecorAppeal = "src/shared/DecorAppeal.lua", -- CM2-35c
	DecorFootprint = "src/shared/DecorFootprint.lua", -- CM2-DECO3
	DecorPlacement = "src/shared/DecorPlacement.lua", -- CM2-DECO3
	DecorShop = "src/shared/DecorShop.lua", -- CM2-DECO1
	ElectricNetting = "src/shared/ElectricNetting.lua", -- CM2-NET4
	Demand = "src/shared/Demand.lua",
	Economy = "src/shared/Economy.lua",
	EventCalendar = "src/shared/EventCalendar.lua",
	EventConfig = "src/shared/EventConfig.lua",
	EventVip = "src/shared/EventVip.lua", -- CM2-EVENTVIP
	FavoritePrompt = "src/shared/FavoritePrompt.lua", -- CM2-FAVPROMPT
	GamepadFocus = "src/shared/GamepadFocus.lua", -- CM2-GAMEPAD
	GameConfig = "src/shared/GameConfig.lua",
	GoalLadder = "src/shared/GoalLadder.lua",
	DeliverTarget = "src/shared/DeliverTarget.lua", -- CM2-HOTFIX1-A
	GoalPop = "src/shared/GoalPop.lua", -- CM2-GOALPOP
	HqFrame = "src/shared/HqFrame.lua", -- CM2-32/33b
	HqMove = "src/shared/HqMove.lua", -- CM2-32/33b
	HqClearance = "src/shared/HqClearance.lua", -- CM2-HOTFIX2
	Inventory = "src/shared/Inventory.lua",
	JoinRoute = "src/shared/JoinRoute.lua",
	LabelDeclutter = "src/shared/LabelDeclutter.lua",
	LandView = "src/shared/LandView.lua",
	LayoutView = "src/shared/LayoutView.lua", -- CM2-LAYOUTCAM
	LeaderboardView = "src/shared/LeaderboardView.lua",
	LightingBlend = "src/shared/LightingBlend.lua",
	Localization = "src/shared/Localization.lua",
	LocalizationWinter = "src/shared/LocalizationWinter.lua", -- CM2-SEASON2-a
	LotStatsView = "src/shared/LotStatsView.lua", -- CM2-LMTABS
	LotArt = "src/shared/LotArt.lua",
	LotChoice = "src/shared/LotChoice.lua",
	MapLayout = "src/shared/MapLayout.lua",
	MarketGoods = "src/shared/MarketGoods.lua", -- CM2-SEASON2-a
	MarketSeason = "src/shared/MarketSeason.lua", -- CM2-SEASON2-a
	MusicSettings = "src/shared/MusicSettings.lua",
	ModalCoordinator = "src/shared/ModalCoordinator.lua",
	NetSlide = "src/shared/NetSlide.lua", -- CM2-NETANIM
	NpcLook = "src/shared/NpcLook.lua",
	NpcPath = "src/shared/NpcPath.lua",
	CommunityBoost = "src/shared/CommunityBoost.lua",
	OfferBudget = "src/shared/OfferBudget.lua", -- CM2-SHOPAPPEAL-a
	OfferRotation = "src/shared/OfferRotation.lua",
	OrderStatus = "src/shared/OrderStatus.lua",
	ParkingArt = "src/shared/ParkingArt.lua",
	Passersby = "src/shared/Passersby.lua", -- CM2-PEDS
	PlacePointer = "src/shared/PlacePointer.lua", -- CM2-DECORPLACE
	PricingView = "src/shared/PricingView.lua",
	QuestBoard = "src/shared/QuestBoard.lua",
	Progression = "src/shared/Progression.lua",
	Protocol = "src/shared/Protocol.lua",
	Purchases = "src/shared/Purchases.lua",
	Rebirth = "src/shared/Rebirth.lua", -- CM2-REBIRTH
	ReturnHooks = "src/shared/ReturnHooks.lua",
	Reviews = "src/shared/Reviews.lua",
	SalesStats = "src/shared/SalesStats.lua", -- CM2-35a
	Receiving = "src/shared/Receiving.lua",
	SaveListSync = "src/shared/SaveListSync.lua",
	SaveProfile = "src/shared/SaveProfile.lua",
	SaveSummary = "src/shared/SaveSummary.lua",
	SaveTolerance = "src/shared/SaveTolerance.lua", -- CM2-SAVETOLERANT
	SpawnPopups = "src/shared/SpawnPopups.lua", -- CM2-SPAWNPOP
	ShopConfig = "src/shared/ShopConfig.lua",
	ShopView = "src/shared/ShopView.lua", -- CM2-SHOPVIS
	ShopValue = "src/shared/ShopValue.lua", -- CM2-SHOPAPPEAL-b
	SkinPreload = "src/shared/SkinPreload.lua",
	SocialToast = "src/shared/SocialToast.lua", -- CM2-SHOPAPPEAL-c
	Staff = "src/shared/Staff.lua",
	StaffView = "src/shared/StaffView.lua",
	Stocking = "src/shared/Stocking.lua",
	Storm = "src/shared/Storm.lua",
	SupplierCart = "src/shared/SupplierCart.lua",
	SupplierCatalog = "src/shared/SupplierCatalog.lua",
	TreeArt = "src/shared/TreeArt.lua",
	TreeHeight = "src/shared/TreeHeight.lua",
	TrafficPath = "src/shared/TrafficPath.lua", -- CM2-TRAFFIC
	TrafficSim = "src/shared/TrafficSim.lua", -- CM2-TRAFFIC
	Tutorial = "src/shared/Tutorial.lua",
	TutorialHint = "src/shared/TutorialHint.lua", -- CM2-TUT5
	UiAssets = "src/shared/UiAssets.lua",
	UiStyle = "src/shared/UiStyle.lua",
	UiTheme = "src/shared/UiTheme.lua",
	VehicleArt = "src/shared/VehicleArt.lua",
	WelcomeGift = "src/shared/WelcomeGift.lua",
}
for name, path in pairs(sourcePaths) do
	child(shared, name, path)
end

local serverStorage = { Name = "ServerStorage" } :: Node
function serverStorage:WaitForChild(childName: string): Node
	local result = self[childName]
	assert(type(result) == "table", string.format("%s has no child %s", self.Name, childName))
	return result :: Node
end
-- CM2-HANG41: StudioTestHook reads and writes PlaytestStatus and PerfProbeStatus.
local serverStorageAttributes: { [string]: any } = {}
function serverStorage:GetAttribute(name: string): any
	return serverStorageAttributes[name]
end
function serverStorage:SetAttribute(name: string, value: any)
	serverStorageAttributes[name] = value
end
local unitTest = child(serverStorage, "UnitTest")
local playtest = child(unitTest, "Playtest")
child(playtest, "RunPlaytest", "tests/studio/Playtest/RunPlaytest.lua")

local game = { JobId = "headless" }
function game:GetService(name: string): Node
	if name == "ReplicatedStorage" then
		return replicatedStorage
	end
	if name == "ServerStorage" then
		return serverStorage
	end
	if name == "ServerScriptService" then
		return serverScriptService
	end
	if name == "DataStoreService" then
		return { Name = "DataStoreService" } :: Node
	end
	if name == "Players" then
		return {
			Name = "Players",
			GetPlayerByUserId = function(): nil
				return nil
			end,
		} :: Node
	end
	if name == "HttpService" then
		local guids = 0
		return {
			Name = "HttpService",
			GenerateGUID = function(): string
				guids += 1
				return "guid-" .. guids
			end,
		} :: Node
	end
	if name == "RunService" then
		return { Name = "RunService" } :: Node
	end
	error("headless runner does not expose " .. name)
end

-- Instance.new("BindableFunction") only for StudioTestService.install: Invoke calls OnInvoke.
local instanceStub = {
	new = function(): any
		local object: any = {}
		function object:Invoke(...)
			return self.OnInvoke(...)
		end
		return object
	end,
}

local loaded: { [Node]: unknown } = {}
local function loadModule(module: Node): unknown
	if loaded[module] ~= nil then
		return loaded[module]
	end
	assert(module.Path ~= nil, string.format("%s is not a module", module.Name))
	local chunk, loadError = loadstring(fs.readFile(module.Path), "@" .. module.Path)
	assert(chunk ~= nil, loadError)
	setfenv(
		chunk,
		setmetatable(
			{ game = game, require = loadModule, script = module, Instance = instanceStub },
			{ __index = getfenv() }
		)
	)
	local value = chunk()
	loaded[module] = value
	return value
end

local total, failures = 0, 0
local function format(value: unknown): string
	return type(value) == "string" and string.format("%q", value) or tostring(value)
end
local expect = {}
function expect.equal(actual: unknown, expected: unknown)
	assert(actual == expected, string.format("expected %s, got %s", format(expected), format(actual)))
end
function expect.truthy(value: unknown)
	assert(value, string.format("expected truthy, got %s", format(value)))
end
function expect.falsy(value: unknown)
	assert(not value, string.format("expected falsy, got %s", format(value)))
end
function expect.throws(fn: () -> ())
	local ok, err = pcall(fn)
	assert(not ok, "expected function to throw")
	return err
end

local function runCase(name: string)
	local testModule = child({ Name = "Cases" } :: Node, name, "tests/studio/Cases/" .. name .. ".lua")
	local factory = loadModule(testModule)
	assert(type(factory) == "function", name .. " must return a test factory")
	local context = { expect = expect }
	function context.test(testName: string, fn: () -> ())
		total += 1
		local ok, err = pcall(fn)
		if ok then
			print(string.format("[PASS] %s > %s", name, testName))
		else
			failures += 1
			warn(string.format("[FAIL] %s > %s | %s", name, testName, tostring(err)))
		end
	end
	(factory :: (unknown) -> ())(context)
end

-- Every Studio case runs headlessly; new cases are discovered automatically.
local caseNames = {}
for _, fileName in ipairs(fs.readDir("tests/studio/Cases")) do
	local caseName = string.match(fileName, "^(.+_Test)%.lua$")
	if caseName then
		table.insert(caseNames, caseName)
	end
end
table.sort(caseNames)
assert(#caseNames > 0, "no test cases discovered")
for _, name in ipairs(caseNames) do
	runCase(name)
end
-- CM2-47 D2: the server entry script must drain client sends on the server-to-client Notify remote.
total += 1
do
	local ok, err = pcall(function()
		local source = fs.readFile("src/server/main.server.lua")
		assert(string.find(source, "notify.OnServerEvent:Connect(", 1, true), "Notify.OnServerEvent not connected")
	end)
	if ok then
		print("[PASS] main.server > Notify drains client sends")
	else
		failures += 1
		warn("[FAIL] main.server > Notify drains client sends | " .. tostring(err))
	end
end
-- CM2-NOLAYOUT: the L stocking shortcut is gone (CM2-32/33a R4); Stock points at the bay's prompt.
total += 1
do
	local ok, err = pcall(function()
		local stocking = fs.readFile("src/client/StockingMode.client.lua")
		assert(not string.find(stocking, "LayoutTile", 1, true), "StockingMode still names LayoutTile")
		assert(not string.find(stocking, "addActionTile", 1, true), "StockingMode still adds an action tile")
		assert(not string.find(stocking, "startFromKey", 1, true), "startFromKey still present")
		assert(not string.find(stocking, "firstStockPrompt", 1, true), "firstStockPrompt still present")
		local tutorial = fs.readFile("src/client/Tutorial.client.lua")
		assert(not string.find(tutorial, "LayoutTile", 1, true), "Tutorial still names LayoutTile")
		-- CM2-TUT5: the hint key lives in the pure TutorialHint table
		local hint = fs.readFile("src/shared/TutorialHint.lua")
		assert(string.find(hint, '"tutorialStockPrompt"', 1, true), "tutorialStockPrompt missing")
		assert(string.find(tutorial, "nearStockPrompt(", 1, true), "nearStockPrompt missing")
	end)
	if ok then
		print("[PASS] client > no L stocking shortcut, Stock prompt kept (CM2-NOLAYOUT)")
	else
		failures += 1
		warn("[FAIL] client > no L stocking shortcut, Stock prompt kept (CM2-NOLAYOUT) | " .. tostring(err))
	end
end
-- CM2-32/33a: the Layout tile opens layout mode; Decor.Move from the ghost and the bar.
total += 1
do
	local ok, err = pcall(function()
		local layout = fs.readFile("src/client/LayoutMode.lua")
		local needles = {
			'addActionTile("LayoutTile", "layoutTile", 10, "layout")',
			"GetFocusedTextBox()",
			"UiKit.heldModal()",
			'"Decor.Move"',
			'"Decor.PickUp"',
			'setStudioAction("layout"',
		}
		for _, needle in ipairs(needles) do
			assert(string.find(layout, needle, 1, true), "LayoutMode misses " .. needle)
		end
		local place = fs.readFile("src/client/DecorPlaceMode.lua")
		assert(string.find(place, '"Decor.Move"', 1, true), "DecorPlaceMode misses Decor.Move")
		local controller = fs.readFile("src/client/UiController.client.lua")
		assert(string.find(controller, "LayoutMode.bind(", 1, true), "UiController misses LayoutMode.bind(")
	end)
	if ok then
		print("[PASS] client > Layout tile (CM2-32/33a)")
	else
		failures += 1
		warn("[FAIL] client > Layout tile (CM2-32/33a) | " .. tostring(err))
	end
end
-- CM2-POLISH A1: the Decor action tile uses the "decorate" icon name, which maps to the wreath art.
total += 1
do
	local ok, err = pcall(function()
		local crate = fs.readFile("src/client/DecorCratePanel.lua")
		assert(
			string.find(crate, 'addActionTile("DecorateTile", "decorateTile", 20, "decorate", Enum.KeyCode.B)', 1, true),
			"DecorCratePanel misses the decorate action tile"
		)
		assert(not string.find(crate, '20, "decor", Enum.KeyCode.B', 1, true), "DecorCratePanel still passes decor")
		local theme = fs.readFile("src/shared/UiTheme.lua")
		assert(string.find(theme, 'decorate = "art_tile_decorate"', 1, true), "UiTheme misses decorate art")
		assert(string.find(theme, 'layout = "art_tile_layout"', 1, true), "UiTheme misses layout art")
	end)
	if ok then
		print("[PASS] client > Decor action tile shows the wreath art (CM2-POLISH A1)")
	else
		failures += 1
		warn("[FAIL] client > Decor action tile shows the wreath art (CM2-POLISH A1) | " .. tostring(err))
	end
end
-- CM2-POLISH A2 (F1): the client reads the season attribute on every call (no cache).
total += 1
do
	local ok, err = pcall(function()
		local season = fs.readFile("src/shared/MarketSeason.lua")
		assert(not string.find(season, "cached", 1, true), "MarketSeason still caches the season")
		assert(not string.find(season, "connected", 1, true), "MarketSeason still connects a listener")
		assert(
			string.find(season, 'MarketSeason.normalize(storage:GetAttribute("MarketSeason"))', 1, true),
			"MarketSeason.current misses the attribute read"
		)
	end)
	if ok then
		print("[PASS] shared > MarketSeason reads the attribute each call (CM2-POLISH A2)")
	else
		failures += 1
		warn("[FAIL] shared > MarketSeason reads the attribute each call (CM2-POLISH A2) | " .. tostring(err))
	end
end
-- CM2-POLISH A2 (F2, F3, F5): cash-locked taps show Get cash, the live Event Robux row opens the Shop,
-- the CustomersBadge text outline is a kit outline.
total += 1
do
	local ok, err = pcall(function()
		local kit = fs.readFile("src/client/UiKit.lua")
		assert(string.find(kit, "function UiKit.noteShortfall()", 1, true), "UiKit misses noteShortfall")
		local _, calls = string.gsub(kit, "UiKit%.noteShortfall%(%)", "")
		assert(calls >= 2, "UiKit.request does not call noteShortfall")
		for _, path in
			{
				"src/client/LotManagerTabs/SupplierTab.lua",
				"src/client/DecorShopPanel.lua",
				"src/client/LotManagerTabs/EmployeesTab.lua",
			}
		do
			assert(string.find(fs.readFile(path), "UiKit.noteShortfall()", 1, true), path .. " misses noteShortfall")
		end
		local event = fs.readFile("src/client/EventShopPanel.lua")
		assert(string.find(event, 'UiKit.requestShop("Event")', 1, true), "EventShopPanel misses the Shop request")
		assert(string.find(event, "item.ready == true", 1, true), "EventShopPanel ignores item.ready")
		local badge = fs.readFile("src/client/DecorBadge.lua")
		assert(string.find(badge, '"KitTextOutline", true', 1, true), "DecorBadge stroke is no kit outline")
		local offer = fs.readFile("src/client/OfferPopup.client.lua")
		assert(string.find(offer, "6 - GET_CASH_ART_INSET", 1, true), "OfferPopup art is not left of the inset")
		assert(
			string.find(kit, 'UiKit.setIcon(trayClose, "close", "left")', 1, true),
			"UiKit tray close misses its close icon"
		)
	end)
	if ok then
		print("[PASS] client > Get cash on cash-locked taps, Event Buy, badge outline (CM2-POLISH A2)")
	else
		failures += 1
		warn(
			"[FAIL] client > Get cash on cash-locked taps, Event Buy, badge outline (CM2-POLISH A2) | " .. tostring(err)
		)
	end
end
-- CM2-GAMEPAD: focus owner, B back, mode bindings with the centre reticle, hook.
total += 1
do
	local ok, err = pcall(function()
		local function has(path: string, needles: { string })
			local source = fs.readFile(path)
			for _, needle in ipairs(needles) do
				assert(string.find(source, needle, 1, true), path .. " misses " .. needle)
			end
		end
		has("src/client/GamepadNav.lua", {
			"SelectionGroup",
			"SelectionBehaviorUp",
			"GuiService.SelectedObject",
			'"PreferredInput"',
			'setStudioAction("gamepad"',
		})
		for _, path in ipairs({
			"src/client/StockingMode.client.lua",
			"src/client/BreakAreaMode.lua",
			"src/client/DecorPlaceMode.lua",
		}) do
			has(path, { "GamepadNav.bindMode(" })
		end
		has("src/client/DecorPlaceMode.lua", { "GamepadNav.aimRay()" })
		has("src/client/GamepadNav.lua", { "actionTilesRect", "onModeChanged", "selectionInLight" })
		has("src/client/LayoutMode.lua", { "GamepadNav.onModeChanged(" })
		has("src/client/UiController.client.lua", { "GamepadNav.start()" })
	end)
	if ok then
		print("[PASS] client > gamepad nav (CM2-GAMEPAD)")
	else
		failures += 1
		warn("[FAIL] client > gamepad nav (CM2-GAMEPAD) | " .. tostring(err))
	end
end
-- CM2-LAYOUTCAM: layout mode swings the camera over the own lot and moves with the pointer.
total += 1
do
	local ok, err = pcall(function()
		local function has(path: string, needles: { string })
			local source = fs.readFile(path)
			for _, needle in ipairs(needles) do
				assert(string.find(source, needle, 1, true), path .. " misses " .. needle)
			end
		end
		has("src/client/LayoutMode.lua", { "LayoutCamera.enter(", "LayoutCamera.exit(", "setBottomInset(" })
		has("src/client/LayoutCamera.lua", { "GetControls()", "CameraType.Scriptable", "LayoutView.step(" })
		has("src/client/PlaceGhost.lua", { "ScreenPointToRay(" }) -- CM2-DECORPLACE: the ray moved here
	end)
	if ok then
		print("[PASS] client > layout camera (CM2-LAYOUTCAM)")
	else
		failures += 1
		warn("[FAIL] client > layout camera (CM2-LAYOUTCAM) | " .. tostring(err))
	end
end
-- CM2-DECORPLACE: decor aims, snaps and confirms like trees through PlaceGhost and PlacePointer.
total += 1
do
	local ok, err = pcall(function()
		local function has(path: string, needles: { string })
			local source = fs.readFile(path)
			for _, needle in ipairs(needles) do
				assert(string.find(source, needle, 1, true), path .. " misses " .. needle)
			end
		end
		has("src/client/DecorPlaceMode.lua", {
			"PlaceGhost.lotHit(",
			"PlacePointer.confirmAllowed(",
			"Enum.UserInputType.MouseButton1",
			"PlaceButton.Active =",
			'setStudioAction("decorplace"',
			"PlaceGhost.modelGhost(",
			"holdMouse",
			"PlacePointer.mouseMoved(",
			"PlaceGhost.mouseOverGui(", -- Amendment 2
		})
		-- Amendment 2: the bar test is geometric, not MouseEnter/MouseLeave.
		local function lacks(path: string, needles: { string })
			local source = fs.readFile(path)
			for _, needle in ipairs(needles) do
				assert(not string.find(source, needle, 1, true), path .. " still has " .. needle)
			end
		end
		lacks("src/client/DecorPlaceMode.lua", { "MouseLeave", "current.overBar =" })
		lacks("src/client/BreakAreaMode.lua", { "MouseLeave", "current.hovering =" })
		has("src/client/PlaceGhost.lua", { "GetGuiInset()", "PlacePointer.insideRect(" })
		has("src/client/StockingMode.client.lua", { "PlaceGhost.lotHit(", "PlacePointer.isTap(" })
		-- Amendment 3: a real press is "button" (typeof of an InputObject is "Instance"), the session
		-- holds the prompts off, the hover aims only on lot ground.
		has("src/client/DecorPlaceMode.lua", {
			'input :: Instance):IsA("InputObject")',
			'UiKit.holdPrompts("DecorPlace", true)',
			'UiKit.holdPrompts("DecorPlace", false)',
			"aimAt(current, PlaceGhost.mouseRay(), false)",
		})
		lacks("src/client/DecorPlaceMode.lua", { 'typeof(input) == "InputObject"' })
		-- CM2-DECORPLACE-BARPATH: only the hover (plane false) asks hoverMoves; a click aims on the
		-- lot or its plane unconditionally, then evaluates and renders its reason before confirming.
		has("src/client/DecorPlaceMode.lua", {
			"if plane == false then",
			"PlacePointer.hoverMoves(current.valid, spotValid)",
			'aimAt(current, PlaceGhost.mouseRay())\n\t\t\tevaluate(current)\n\t\t\trender(current)\n\t\t\tconfirm("click")',
		})
		local stocking = fs.readFile("src/client/StockingMode.client.lua")
		assert(
			not string.find(stocking, "local function raycastLot", 1, true),
			"StockingMode still has local function raycastLot"
		)
	end)
	if ok then
		print("[PASS] client > decor placement like trees (CM2-DECORPLACE)")
	else
		failures += 1
		warn("[FAIL] client > decor placement like trees (CM2-DECORPLACE) | " .. tostring(err))
	end
end
-- CM2-PLACEGHOST: the stocking ghost is a pooled, tinted clone of the tree being placed; the
-- PlaceGhost signatures from CM2-DECORPLACE stay as they were.
total += 1
do
	local ok, err = pcall(function()
		local stocking = fs.readFile("src/client/StockingMode.client.lua")
		for _, needle in ipairs({
			"MarketGoods.ghostTemplate(", -- CM2-SEASON2-a: delegates to TreeArt.ghostTemplate for trees
			"PlaceGhost.modelGhost(",
			"PlaceGhost.stripEffects(",
			"PlaceGhost.tint(",
			"PlaceGhost.pose(",
			'setStudioAction("stockghost"',
			"maybeAutoClose(current) -- CM2-PLACEBAR-CLOSE",
		}) do
			assert(string.find(stocking, needle, 1, true), "StockingMode misses " .. needle)
		end
		assert(not string.find(stocking, "local function showGhost", 1, true), "StockingMode still has showGhost")
		local ghost = fs.readFile("src/client/PlaceGhost.lua")
		for _, signature in ipairs({
			"function PlaceGhost.groundY(plot: Model): number",
			"function PlaceGhost.lotHit(plot: Model, ray: Ray, plane: boolean): Vector3?",
			"function PlaceGhost.mouseRay(): Ray?",
			"function PlaceGhost.screenRay(x: number, y: number): Ray?",
			"function PlaceGhost.modelGhost(template: Model, parent: Instance, name: string, transparency: number?): Model",
		}) do
			assert(string.find(ghost, signature, 1, true), "PlaceGhost changed " .. signature)
		end
	end)
	if ok then
		print("[PASS] client > tree-shaped placement ghost (CM2-PLACEGHOST)")
	else
		failures += 1
		warn("[FAIL] client > tree-shaped placement ghost (CM2-PLACEGHOST) | " .. tostring(err))
	end
end
-- CM2-LAYOUTFIX: layout mode opens by the tile only (no L or Q key), the action row stays
-- interactable, and the Studio probe records real presses and clicks.
total += 1
do
	local ok, err = pcall(function()
		local layout = fs.readFile("src/client/LayoutMode.lua")
		for _, needle in ipairs({ "Enum.KeyCode.L", 'close("keyQ")', "tile.Activated:Connect" }) do
			assert(not string.find(layout, needle, 1, true), "LayoutMode still has " .. needle)
		end
		for _, needle in ipairs({ "tileClicks", "lastPress", "doneClicks", "guiAt", "restoredType" }) do
			assert(string.find(layout, needle, 1, true), "LayoutMode misses " .. needle)
		end
		local kit = fs.readFile("src/client/UiKit.lua")
		assert(not string.find(kit, "actions.Interactable = false", 1, true), "UiKit still disables ActionTiles")
		local stocking = fs.readFile("src/client/StockingMode.client.lua")
		assert(string.find(stocking, "Enum.KeyCode.L", 1, true), "StockingMode misses its L row toggle")
	end)
	if ok then
		print("[PASS] client > layout by tile only, press carry (CM2-LAYOUTFIX)")
	else
		failures += 1
		warn("[FAIL] client > layout by tile only, press carry (CM2-LAYOUTFIX) | " .. tostring(err))
	end
end
-- RC10-FULLFIX A1: updateSlice ignores nested AbsoluteSize calls, and VIP step (d) empties R's hands
-- before it places a tree.
total += 1
do
	local ok, err = pcall(function()
		local kit = fs.readFile("src/client/UiKit.lua")
		for _, needle in ipairs({ "local sliceBusy = false", "if sliceBusy then" }) do
			assert(string.find(kit, needle, 1, true), "UiKit misses " .. needle)
		end
		local shop = fs.readFile("tests/studio/Playtest/Steps/Shop.lua")
		assert(string.find(shop, "ctx.releaseHeld()", 1, true), "Shop step misses ctx.releaseHeld()")
	end)
	if ok then
		print("[PASS] UiKit updateSlice re-entrancy guard (RC10-FULLFIX A1)")
	else
		failures += 1
		warn("[FAIL] UiKit updateSlice re-entrancy guard (RC10-FULLFIX A1) | " .. tostring(err))
	end
end
-- CM2-LAYOUT5: light panels keep the action tiles, an outside tap closes them, and the layout bar
-- names the action and Done with a big Done button.
total += 1
do
	local ok, err = pcall(function()
		local function has(path: string, needles: { string })
			local source = fs.readFile(path)
			for _, needle in ipairs(needles) do
				assert(string.find(source, needle, 1, true), path .. " misses " .. needle)
			end
		end
		has("src/client/UiKit.lua", { "ModalCoordinator.outsideAction(", "MenuIsOpen" })
		has("src/client/LayoutMode.lua", { "LayoutView.hintKey(", "LayoutView.barButtons(", "outsideCloses" })
		-- Phase 2: select first with reasons, the glow, the shared pointer helpers.
		has("src/client/LayoutMode.lua", {
			"LayoutView.pickReason(",
			'"LayoutGlow"',
			"PlaceGhost.mouseRay(",
			"PlacePointer.isTap(",
		})
		assert(
			not string.find(fs.readFile("src/client/LayoutMode.lua"), "local TAP_SECONDS", 1, true),
			"LayoutMode still has local TAP_SECONDS"
		)
		-- Amendment 2: the tiles follow only the base layer, R1 and the tray; `hit` and the camera guard.
		has("src/client/UiController.client.lua", { "UiKit.setRailHidden(hide, UiKit.baseLayerOpen())" })
		has("src/client/UiKit.lua", { "ModalCoordinator.actionTilesVisible(tilesBaseHidden" })
		assert(
			not string.find(
				fs.readFile("src/client/UiKit.lua"),
				"not railHidden and ModalCoordinator.tilesShown",
				1,
				true
			),
			"UiKit still hides the tiles with the rail"
		)
		has("src/client/LayoutMode.lua", { '"CameraNotReady"', '"hit "' })
		-- Amendment 3: modes hold the prompts off; the expansion pad is lot ground.
		has("src/client/UiKit.lua", { "ModalCoordinator.promptsEnabled(" })
		has("src/client/LayoutMode.lua", {
			'holdPrompts("Layout", true)',
			'holdPrompts("Layout", false)',
			"PlaceGhost.groundParts(",
			'"NoPad"',
		})
	end)
	if ok then
		print("[PASS] client > layout for five-year-olds (CM2-LAYOUT5)")
	else
		failures += 1
		warn("[FAIL] client > layout for five-year-olds (CM2-LAYOUT5) | " .. tostring(err))
	end
end
-- CM2-RC8FIX1: the lot computer spot rotates with its HQ (soak 03b HQ2_MIRROR).
total += 1
do
	local ok, err = pcall(function()
		local world = fs.readFile("src/server/Services/WorldService.lua")
		assert(
			string.find(world, "spot.CFrame = model:GetPivot().Rotation + at", 1, true),
			"ComputerSpot is not oriented with the HQ pivot"
		)
	end)
	if ok then
		print("[PASS] world > ComputerSpot rotates with the HQ (CM2-RC8FIX1)")
	else
		failures += 1
		warn("[FAIL] world > ComputerSpot rotates with the HQ (CM2-RC8FIX1) | " .. tostring(err))
	end
end
-- CM2-LMSTYLE-0: the Supplier tab builds and lays out through the shared TabLayout module.
total += 1
do
	local ok, err = pcall(function()
		local supplier = fs.readFile("src/client/LotManagerTabs/SupplierTab.lua")
		assert(string.find(supplier, 'WaitForChild("TabLayout")', 1, true), "SupplierTab does not require TabLayout")
		assert(not string.find(supplier, "UiTheme.supplier", 1, true), "SupplierTab still calls UiTheme.supplier*")
		assert(string.find(supplier, "UiTheme.tabFrameLayout(", 1, true), "SupplierTab misses UiTheme.tabFrameLayout")
		assert(string.find(supplier, "UiTheme.tabRowLayout(", 1, true), "SupplierTab misses UiTheme.tabRowLayout")
		local layout = fs.readFile("src/client/LotManagerTabs/TabLayout.lua")
		assert(string.find(layout, "UiTheme.tabSummaryLayout(", 1, true), "TabLayout misses UiTheme.tabSummaryLayout")
	end)
	if ok then
		print("[PASS] client > SupplierTab builds through TabLayout (CM2-LMSTYLE-0)")
	else
		failures += 1
		warn("[FAIL] client > SupplierTab builds through TabLayout (CM2-LMSTYLE-0) | " .. tostring(err))
	end
end
-- CM2-LMSTYLE-a: the Pricing tab uses the Tree Supplier layout and keeps its two requests.
total += 1
do
	local ok, err = pcall(function()
		local pricing = fs.readFile("src/client/LotManagerTabs/PricingTab.lua")
		for _, needle in ipairs({
			'WaitForChild("TabLayout")',
			"UiTheme.tabListLayout(",
			"UiTheme.pricingRowLayout(",
			"PricingView.requestSetPrice(context.request, speciesId, sent)",
			"PricingView.requestAuto(context.request, pricing.automatic)",
		}) do
			assert(string.find(pricing, needle, 1, true), "PricingTab misses " .. needle)
		end
		for _, needle in ipairs({ "context.request(", "COLUMN_WIDTH", "pricingCardLayout" }) do
			assert(not string.find(pricing, needle, 1, true), "PricingTab still has " .. needle)
		end
	end)
	if ok then
		print("[PASS] client > PricingTab in the Tree Supplier style keeps its requests (CM2-LMSTYLE-a)")
	else
		failures += 1
		warn(
			"[FAIL] client > PricingTab in the Tree Supplier style keeps its requests (CM2-LMSTYLE-a) | "
				.. tostring(err)
		)
	end
end
-- CM2-LMSTYLE-b: the Employees tab uses the Tree Supplier layout and keeps its requests.
total += 1
do
	local ok, err = pcall(function()
		local staff = fs.readFile("src/client/LotManagerTabs/EmployeesTab.lua")
		for _, needle in ipairs({
			'WaitForChild("TabLayout")',
			"UiTheme.tabListLayout(",
			"UiTheme.staffRowLayout(",
			"StaffView.requestHire(context.request, role)",
			"StaffView.buttonState(",
			"BreakAreaMode.start(plotId, context.request, context.refresh)",
		}) do
			assert(string.find(staff, needle, 1, true), "EmployeesTab misses " .. needle)
		end
		for _, needle in ipairs({ "context.request(", "CARD_TOP", "BAR_WIDTH", "ERROR_KEYS" }) do
			assert(not string.find(staff, needle, 1, true), "EmployeesTab still has " .. needle)
		end
	end)
	if ok then
		print("[PASS] client > EmployeesTab in the Tree Supplier style keeps its requests (CM2-LMSTYLE-b)")
	else
		failures += 1
		warn(
			"[FAIL] client > EmployeesTab in the Tree Supplier style keeps its requests (CM2-LMSTYLE-b) | "
				.. tostring(err)
		)
	end
end
-- CM2-LMSTYLE-c: the Land tab uses the Tree Supplier layout and keeps its requests.
total += 1
do
	local ok, err = pcall(function()
		local land = fs.readFile("src/client/LotManagerTabs/LandTab.lua")
		for _, needle in ipairs({
			'WaitForChild("TabLayout")',
			"UiTheme.landListLayout(",
			"UiTheme.landRowLayout(",
			"LandView.requestBuy(context.request, spec.kind, offer.target)",
			"LandView.buttonState(",
		}) do
			assert(string.find(land, needle, 1, true), "LandTab misses " .. needle)
		end
		for _, needle in ipairs({ "context.request(", "CARD_TOP", "ROW_INSET", "placeWide" }) do
			assert(not string.find(land, needle, 1, true), "LandTab still has " .. needle)
		end
	end)
	if ok then
		print("[PASS] client > LandTab in the Tree Supplier style keeps its requests (CM2-LMSTYLE-c)")
	else
		failures += 1
		warn(
			"[FAIL] client > LandTab in the Tree Supplier style keeps its requests (CM2-LMSTYLE-c) | " .. tostring(err)
		)
	end
end
-- CM2-LMTABS: the Catalog and Analytics tabs build through StatGrid and send nothing.
total += 1
do
	local ok, err = pcall(function()
		for _, file in ipairs({ "CatalogTab", "AnalyticsTab" }) do
			local text = fs.readFile("src/client/LotManagerTabs/" .. file .. ".lua")
			assert(string.find(text, "StatGrid.create(page, LotStatsView.", 1, true), file .. " misses StatGrid.create")
			assert(not string.find(text, "context.request(", 1, true), file .. " sends a request")
		end
		local grid = fs.readFile("src/client/LotManagerTabs/StatGrid.lua")
		assert(string.find(grid, "UiTheme.statGridLayout(", 1, true), "StatGrid misses UiTheme.statGridLayout")
		assert(string.find(grid, "TabLayout.onLayout(", 1, true), "StatGrid misses TabLayout.onLayout")
		assert(not string.find(grid, "context.request(", 1, true), "StatGrid sends a request")
	end)
	if ok then
		print("[PASS] client > Catalog and Analytics tabs build through StatGrid (CM2-LMTABS)")
	else
		failures += 1
		warn("[FAIL] client > Catalog and Analytics tabs build through StatGrid (CM2-LMTABS) | " .. tostring(err))
	end
end
-- CM2-UIPOLISH: stylua once merged two statements into `f(x)(y).Text = ...` (a call on the call result).
-- No `name(...)(word` may appear in src; comments are stripped first.
total += 1
do
	local hits: { string } = {}
	local function scan(dir: string)
		for _, entry in ipairs(fs.readDir(dir)) do
			local path = dir .. "/" .. entry
			if fs.isDir(path) then
				scan(path)
			elseif string.match(entry, "%.lua$") then
				local line = 0
				for text in string.gmatch(fs.readFile(path) .. "\n", "([^\n]*)\n") do
					line += 1
					if string.find(string.gsub(text, "%-%-.*$", ""), "[%w_%]]%b()%([%w_]") then
						table.insert(hits, path .. ":" .. line)
					end
				end
			end
		end
	end
	scan("src")
	if #hits == 0 then
		print("[PASS] src > no merged call statements")
	else
		failures += 1
		warn("[FAIL] src > no merged call statements | " .. table.concat(hits, ", "))
	end
end
-- CM2-VIBE1: both project files must carry the Lighting node of GameConfig.Lighting (Static + Day).
local serde = require("@lune/serde")
local function sameValue(actual: any, want: any): boolean
	if type(want) == "table" then
		if type(actual) ~= "table" or #actual ~= #want then
			return false
		end
		for channel = 1, #want do
			if math.abs(actual[channel] * 255 - want[channel]) >= 0.5 then
				return false
			end
		end
		return true
	elseif type(want) == "number" then
		return type(actual) == "number" and math.abs(actual - want) < 1e-4
	end
	return actual == want
end
local function checkProperties(properties: any, expected: { [string]: any }, label: string)
	assert(type(properties) == "table", label .. " has no $properties")
	for key, want in pairs(expected) do
		assert(sameValue(properties[key], want), string.format("%s.%s differs from GameConfig.Lighting", label, key))
	end
end
for _, fileName in ipairs({ "default.project.json", "release.project.json" }) do
	total += 1
	local ok, err = pcall(function()
		local config = (loadModule(shared.GameConfig) :: any).Lighting
		local node = serde.decode("json", fs.readFile(fileName)).tree.Lighting
		assert(node ~= nil and node["$className"] == "Lighting", "tree.Lighting is not a Lighting node")
		local expected = table.clone(config.Static)
		for key, value in pairs(config.Day.Lighting) do
			expected[key] = value
		end
		checkProperties(node["$properties"], expected, "Lighting")
		local count = 0
		for _ in pairs(node["$properties"]) do
			count += 1
		end
		local expectedCount = 0
		for _ in pairs(expected) do
			expectedCount += 1
		end
		assert(count == expectedCount, "Lighting has extra $properties")
		for name, className in pairs(config.Classes) do
			local effect = node[name]
			assert(effect ~= nil and effect["$className"] == className, name .. " is missing or has the wrong class")
			checkProperties(effect["$properties"], config.Day[name], name)
			local effectCount, dayCount = 0, 0
			for _ in pairs(effect["$properties"]) do
				effectCount += 1
			end
			for _ in pairs(config.Day[name]) do
				dayCount += 1
			end
			assert(effectCount == dayCount, name .. " has extra $properties")
		end
	end)
	if ok then
		print("[PASS] " .. fileName .. " > Lighting matches GameConfig.Lighting")
	else
		failures += 1
		warn("[FAIL] " .. fileName .. " > Lighting matches GameConfig.Lighting | " .. tostring(err))
	end
end
-- CM2-HOTFIX1-B: the VIP guest has one prompt; the client VIP window requests Shop.Prompt or Vip.Dismiss.
total += 1
do
	local ok, err = pcall(function()
		local world = fs.readFile("src/server/Services/CustomerNpcWorld.lua")
		assert(string.find(world, 'SetAttribute("PromptKind", "VipGuest")', 1, true), "VipGuest prompt kind missing")
		assert(not string.find(world, '"VipDismiss"', 1, true), "VipDismiss prompt kind still created")
		assert(not string.find(world, "_onVipPrompt", 1, true), "_onVipPrompt still present")
		local main = fs.readFile("src/server/main.server.lua")
		assert(not string.find(main, "onVipPrompt", 1, true), "main.server still has onVipPrompt")
		local window = fs.readFile("src/client/VipWindow.lua")
		assert(
			string.find(window, '"Shop.Prompt", { productKey = "VipGuest" }', 1, true),
			"VipWindow does not request Shop.Prompt"
		)
		assert(string.find(window, '"Vip.Dismiss"', 1, true), "VipWindow does not send Vip.Dismiss")
		assert(not string.find(window, "MarketplaceService", 1, true), "VipWindow uses MarketplaceService")
		local labels = fs.readFile("src/client/WorldLabels.client.lua")
		assert(string.find(labels, "VipWindow.open", 1, true), "WorldLabels does not open the VIP window")
	end)
	if ok then
		print("[PASS] vip > one prompt opens the VIP window (CM2-HOTFIX1-B)")
	else
		failures += 1
		warn("[FAIL] vip > one prompt opens the VIP window (CM2-HOTFIX1-B) | " .. tostring(err))
	end
end
-- CM2-HOTFIX1-B: the electric machine's tree passes lying, as the manual slide.
total += 1
do
	local ok, err = pcall(function()
		local source = fs.readFile("src/client/NettingFx.client.lua")
		local count = 0
		local from = 1
		while true do
			local first, last = string.find(source, "lyingRotation(flow)", from, true)
			if first == nil then
				break
			end
			count += 1
			from = (last :: number) + 1
		end
		assert(count >= 2, "lyingRotation(flow) used " .. count .. " times")
		assert(
			not string.find(source, "rest + (pathOut.WorldPosition - pathIn.WorldPosition) * alpha", 1, true),
			"the machine tree still slides upright"
		)
	end)
	if ok then
		print("[PASS] netting > electric tree passes lying (CM2-HOTFIX1-B)")
	else
		failures += 1
		warn("[FAIL] netting > electric tree passes lying (CM2-HOTFIX1-B) | " .. tostring(err))
	end
end
print(string.format("[SUMMARY] %d run, %d passed, %d failed", total, total - failures, failures))
if failures > 0 then
	process.exit(1)
end
