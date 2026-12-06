--!strict
-- Shared validation for untrusted client actions. The server owns all prices and state changes.
local DecorFootprint = require(script.Parent.DecorFootprint) -- CM2-DECO3
local GameConfig = require(script.Parent.GameConfig)
local HqFrame = require(script.Parent.HqFrame) -- CM2-32/33b
local MusicSettings = require(script.Parent.MusicSettings) -- CM2-RADIO1
local SaveProfile = require(script.Parent.SaveProfile)
local ShopConfig = require(script.Parent.ShopConfig)
local SupplierCart = require(script.Parent.SupplierCart)

local Protocol = {}
Protocol.VERSION = 1
Protocol.Actions = {
	SupplierPlaceOrder = "Supplier.PlaceOrder",
	SupplierRequestQuote = "Supplier.RequestQuote",
	-- CM2-G14: stock trees from a receiving bay onto the lot and store one back.
	StockPlace = "Stock.Place",
	StockStore = "Stock.Store",
	PricingSetMediumPrice = "Pricing.SetMediumPrice",
	PricingSetAuto = "Pricing.SetAuto",
	EmployeeHire = "Employee.Hire",
	ProgressionBuyLotExpansion = "Progression.BuyLotExpansion",
	ProgressionBuyParking = "Progression.BuyParking",
	ProgressionBuyHQ = "Progression.BuyHQ",
	CompanyGetSummary = "Company.GetSummary",
	QuestClaim = "Quest.Claim",
	GoalClaim = "Goal.Claim", -- CM2-ONB4
	-- CM2-DECO1: buy a cash decoration (companies:handle)
	DecorBuy = "Decor.Buy",
	-- CM2-DECO3 (companies:handle): place decor from the crate and pick it up again
	DecorPlace = "Decor.Place",
	DecorPickUp = "Decor.PickUp",
	DecorMove = "Decor.Move", -- CM2-32/33a (companies:handle)
	FixtureMove = "Fixture.Move", -- CM2-LAYOUTFREE-b, replaces the HQ group move (companies:handle)
	CocoaBuy = "Cocoa.Buy", -- CM2-COCOA1 (companies:handle)
	RebirthConfirm = "Rebirth.Confirm", -- CM2-REBIRTH (companies:handle, owner only)
	OrderCarry = "Order.Carry",
	OrderLoad = "Order.Load",
	OrderRelease = "Order.Release",
	OrderNet = "Order.Net", -- CM2-NET1: net the carried tree after a completed machine hold
	SupplierSellBack = "Supplier.SellBack",
	-- CM2-G15: like another save's lot at its sign (main.server.lua, never companies:handle).
	LotLike = "Lot.Like",
	VipDismiss = "Vip.Dismiss", -- CM2-VIPDISMISS (main.server, not companies:handle)
	-- CM2-25/26 part b: move the staff break area (any save member).
	StaffMoveBreakArea = "Staff.MoveBreakArea",
	-- CM2-49: skip the guided tutorial (any save member).
	TutorialSkip = "Tutorial.Skip",
	-- CM2-G11: claim the player's daily reward (main.server.lua -> DailyRewardService, never companies:handle).
	DailyClaim = "Daily.Claim",
	-- CM2-A1: open one Advent calendar door (main.server.lua -> AdventService, never companies:handle).
	AdventOpen = "Advent.Open",
	-- CM2-COMMBOOST: main.server.lua -> CommunityBoostService, never companies:handle
	CommunityClaim = "Community.Claim",
	-- CM2-MUSIC: set the player's music volume (main.server.lua -> PlayerSettingsService, never companies:handle).
	SettingsSetMusicVolume = "Settings.SetMusicVolume",
	-- CM2-G18: set the player's effects volume (main.server.lua -> PlayerSettingsService, never companies:handle).
	SettingsSetEffectsVolume = "Settings.SetEffectsVolume",
	-- CM2-RADIO1: pick the player's HQ radio track (main.server.lua -> PlayerSettingsService, never companies:handle).
	SettingsSetMusicTrack = "Settings.SetMusicTrack",
	-- CM2-45: buy an event shop item (companies:handle)
	EventBuy = "Event.Buy",
	-- CM2-NET4: drop the carried tree into the electric machine's input rack; buy the electric machine
	OrderDrop = "Order.Drop",
	ProgressionBuyElectricNetter = "Progression.BuyElectricNetter",
}

local actionSet = {
	[Protocol.Actions.OrderCarry] = true,
	[Protocol.Actions.OrderLoad] = true,
	[Protocol.Actions.OrderRelease] = true,
	[Protocol.Actions.OrderNet] = true,
	[Protocol.Actions.SupplierSellBack] = true,
	[Protocol.Actions.SupplierPlaceOrder] = true,
	[Protocol.Actions.SupplierRequestQuote] = true,
	[Protocol.Actions.StockPlace] = true,
	[Protocol.Actions.StockStore] = true,
	[Protocol.Actions.PricingSetMediumPrice] = true,
	[Protocol.Actions.PricingSetAuto] = true,
	[Protocol.Actions.EmployeeHire] = true,
	[Protocol.Actions.ProgressionBuyLotExpansion] = true,
	[Protocol.Actions.ProgressionBuyParking] = true,
	[Protocol.Actions.ProgressionBuyHQ] = true,
	[Protocol.Actions.CompanyGetSummary] = true,
	[Protocol.Actions.QuestClaim] = true,
	[Protocol.Actions.GoalClaim] = true,
	[Protocol.Actions.DecorBuy] = true, -- CM2-DECO1
	[Protocol.Actions.DecorPlace] = true, -- CM2-DECO3
	[Protocol.Actions.DecorPickUp] = true, -- CM2-DECO3
	[Protocol.Actions.DecorMove] = true, -- CM2-32/33a
	[Protocol.Actions.FixtureMove] = true, -- CM2-LAYOUTFREE-b
	[Protocol.Actions.CocoaBuy] = true, -- CM2-COCOA1
	[Protocol.Actions.RebirthConfirm] = true, -- CM2-REBIRTH
	[Protocol.Actions.LotLike] = true,
	[Protocol.Actions.VipDismiss] = true, -- CM2-VIPDISMISS
	[Protocol.Actions.StaffMoveBreakArea] = true,
	[Protocol.Actions.TutorialSkip] = true,
	[Protocol.Actions.DailyClaim] = true,
	[Protocol.Actions.AdventOpen] = true,
	[Protocol.Actions.CommunityClaim] = true, -- CM2-COMMBOOST
	[Protocol.Actions.SettingsSetMusicVolume] = true,
	[Protocol.Actions.SettingsSetEffectsVolume] = true,
	[Protocol.Actions.SettingsSetMusicTrack] = true, -- CM2-RADIO1
	[Protocol.Actions.EventBuy] = true,
	[Protocol.Actions.OrderDrop] = true, -- CM2-NET4
	[Protocol.Actions.ProgressionBuyElectricNetter] = true, -- CM2-NET4
}

-- Save-slot actions travel through their own remote (Remotes.SaveAction).
Protocol.SaveActions = {
	List = "Save.List",
	Create = "Save.Create",
	Rename = "Save.Rename",
	Delete = "Save.Delete",
	Play = "Save.Play",
	-- Plot picker at session start (CM2-PP).
	Plots = "Save.Plots",
	-- Co-op saves (CM2-S2).
	Join = "Save.Join",
	LeaveTeam = "Save.LeaveTeam",
	Team = "Save.Team",
	RemoveMember = "Save.RemoveMember",
	RegenerateCode = "Save.RegenerateCode",
	SetSize = "Save.SetSize",
	-- One server per save and the teammate finder (CM2-S3).
	Teleport = "Save.Teleport",
	FinderStart = "Save.FinderStart",
	FinderStop = "Save.FinderStop",
	FinderList = "Save.FinderList",
	FinderJoin = "Save.FinderJoin",
	-- Join from the air (CM2-SPAWN)
	Lots = "Save.Lots",
	Hold = "Save.Hold",
	Release = "Save.Release",
	Start = "Save.Start",
}

local saveActionSet = {}
for _, action in pairs(Protocol.SaveActions) do
	saveActionSet[action] = true
end

-- Robux shop actions (CM2-46a) travel through their own remote (Remotes.ShopAction).
Protocol.ShopActions = {
	Catalog = "Shop.Catalog",
	Prompt = "Shop.Prompt",
	-- CM2-SHOPAPPEAL-a: OfferService answers these two (main.server routes them).
	OfferAsk = "Shop.OfferAsk",
	OfferAnswer = "Shop.OfferAnswer",
}

local shopActionSet = {}
for _, action in pairs(Protocol.ShopActions) do
	shopActionSet[action] = true
end

local function isFiniteInteger(value: unknown): boolean
	return type(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and value == math.floor(value)
end

local function isRequestId(value: unknown): boolean
	return type(value) == "string" and #value >= 8 and #value <= 64 and value:match("^[%w_%-]+$") ~= nil
end

local function isFiniteNumber(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local STOCK_PLACE_KEYS = {
	bay = true,
	speciesId = true,
	sizeId = true,
	x = true,
	z = true,
	rotation = true,
	count = true,
	gap = true,
}

local function isOrderNumber(value: unknown): boolean
	return isFiniteInteger(value) and (value :: number) >= 1 and (value :: number) < 2 ^ 31
end

local function hasOnlyKeys(payload, allowed)
	for key in pairs(payload) do
		if not allowed[key] then
			return false
		end
	end
	return true
end

local function hasExactKeys(payload, keys): boolean
	if not hasOnlyKeys(payload, keys) then
		return false
	end
	for key in pairs(keys) do
		if payload[key] == nil then
			return false
		end
	end
	return true
end

-- Progression purchases (CM2-G9a): the one payload key and its integer range per action.
local PROGRESSION_TARGETS = {
	[Protocol.Actions.ProgressionBuyLotExpansion] = {
		key = "level",
		min = 1,
		max = GameConfig.Progression.LotExpansion.maxLevel,
		code = "InvalidLevel",
	},
	[Protocol.Actions.ProgressionBuyParking] = {
		key = "tier",
		min = 2,
		max = GameConfig.Progression.Parking.maxTier,
		code = "InvalidTier",
	},
	[Protocol.Actions.ProgressionBuyHQ] = {
		key = "level",
		min = 2,
		max = GameConfig.Progression.HQ.maxLevel,
		code = "InvalidHQ",
	},
	-- CM2-NET4: the electric netting machine has one level
	[Protocol.Actions.ProgressionBuyElectricNetter] = {
		key = "level",
		min = 1,
		max = 1,
		code = "InvalidLevel",
	},
}

-- Stock.Place (CM2-G14): coordinates in the lot frame, rotation and gap on their step grid.
local function validStockPlace(payload): (boolean, string?)
	local config = GameConfig.Placement
	if not hasExactKeys(payload, STOCK_PLACE_KEYS) then
		return false, "UnexpectedField"
	end
	local bay = payload.bay
	if not isFiniteInteger(bay) or bay < 1 or bay > GameConfig.Receiving.BayCount then
		return false, "InvalidBay"
	end
	if type(payload.speciesId) ~= "string" or not GameConfig.Trees[payload.speciesId] then
		return false, "UnknownSpecies"
	end
	if not GameConfig.isValidSize(payload.sizeId) then
		return false, "InvalidSize"
	end
	for _, value in { payload.x, payload.z } do
		if not isFiniteNumber(value) or math.abs(value) > config.CoordinateLimit then
			return false, "InvalidPlacement"
		end
	end
	local rotation = payload.rotation
	if not isFiniteInteger(rotation) or rotation < 0 or rotation >= 360 or rotation % config.RotationStep ~= 0 then
		return false, "InvalidPlacement"
	end
	local gap = payload.gap
	if not isFiniteNumber(gap) or gap < config.Gap.Min or gap > config.Gap.Max then
		return false, "InvalidPlacement"
	end
	local steps = gap / config.Gap.Step
	if steps ~= math.floor(steps) then
		return false, "InvalidPlacement"
	end
	local count = payload.count
	if not isFiniteInteger(count) or count < 1 or count > config.RowMax then
		return false, "InvalidQuantity"
	end
	return true, nil
end

-- CM2-DECO3: Decor.Place {itemId, x, z, yaw}: a known crate id, x/z on the decor Grid within the
-- coordinate bound, yaw an integer step of YawStep in [0, 360).
local DECOR_PLACE_KEYS = { itemId = true, x = true, z = true, yaw = true }

-- CM2-32/33a: the x/z/yaw checks shared by Decor.Place and Decor.Move.
local function validDecorSpot(x, z, yaw): boolean
	local decor = GameConfig.DecorPlacement
	for _, value in { x, z } do
		if not isFiniteNumber(value) or math.abs(value) > GameConfig.Placement.CoordinateLimit then
			return false
		end
		local steps = value / decor.Grid
		if steps ~= math.floor(steps) then
			return false
		end
	end
	if not isFiniteInteger(yaw) or yaw < 0 or yaw >= 360 or yaw % decor.YawStep ~= 0 then
		return false
	end
	return true
end

local function validDecorPlace(payload): (boolean, string?)
	if not hasExactKeys(payload, DECOR_PLACE_KEYS) then
		return false, "UnexpectedField"
	end
	if DecorFootprint.size(payload.itemId) == nil then
		return false, "UnknownItem"
	end
	if not validDecorSpot(payload.x, payload.z, payload.yaw) then
		return false, "InvalidPlacement"
	end
	return true, nil
end

local BREAK_AREA_KEYS = { x = true, z = true, rotation = true }
local BREAK_AREA_ROTATIONS = { [0] = true, [90] = true, [180] = true, [270] = true }

-- Staff.MoveBreakArea (CM2-25/26 part b): x and z on the 0.5 grid within the coordinate
-- bound, rotation a quarter turn. Whether the spot is free is the server's check.
local function validBreakArea(payload): (boolean, string?)
	if not hasExactKeys(payload, BREAK_AREA_KEYS) then
		return false, "InvalidBreakArea"
	end
	for _, value in { payload.x, payload.z } do
		if
			not isFiniteNumber(value)
			or math.abs(value) > GameConfig.Placement.CoordinateLimit
			or value * 2 ~= math.floor(value * 2)
		then
			return false, "InvalidBreakArea"
		end
	end
	if not isFiniteInteger(payload.rotation) or not BREAK_AREA_ROTATIONS[payload.rotation] then
		return false, "InvalidBreakArea"
	end
	return true, nil
end

-- Envelope checks shared by business and save requests.
local function validateEnvelope(request, actions): (boolean, string?)
	if type(request) ~= "table" then
		return false, "MalformedRequest"
	end
	if request.version ~= Protocol.VERSION then
		return false, "UnsupportedVersion"
	end
	if not isRequestId(request.requestId) then
		return false, "InvalidRequestId"
	end
	if type(request.action) ~= "string" or not actions[request.action] then
		return false, "UnknownAction"
	end
	if type(request.payload) ~= "table" then
		return false, "MalformedPayload"
	end
	return true, nil
end

function Protocol.validateRequest(request)
	local envelopeOk, envelopeError = validateEnvelope(request, actionSet)
	if not envelopeOk then
		return false, envelopeError
	end

	if request.action == Protocol.Actions.SupplierPlaceOrder then
		-- CM2-SUP: a cart is exactly {lines}; SupplierCart.normalize checks every line.
		if request.payload.lines ~= nil then
			if not hasExactKeys(request.payload, { lines = true }) then
				return false, "UnexpectedField"
			end
			local cart, cartError = SupplierCart.normalize(request.payload.lines)
			if cart == nil then
				return false, cartError
			end
			return true, nil
		end
		if not hasOnlyKeys(request.payload, { speciesId = true, sizeId = true, quantity = true }) then
			return false, "UnexpectedField"
		end
		if type(request.payload.speciesId) ~= "string" or not GameConfig.Trees[request.payload.speciesId] then
			return false, "UnknownSpecies"
		end
		if not GameConfig.isValidSize(request.payload.sizeId) then
			return false, "InvalidSize"
		end
		if
			not isFiniteInteger(request.payload.quantity)
			or request.payload.quantity < 1
			or request.payload.quantity > GameConfig.MaxOrderQuantity
		then
			return false, "InvalidQuantity"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.SupplierRequestQuote then
		if not hasOnlyKeys(request.payload, { speciesId = true, sizeId = true }) then
			return false, "UnexpectedField"
		end
		if type(request.payload.speciesId) ~= "string" or not GameConfig.Trees[request.payload.speciesId] then
			return false, "UnknownSpecies"
		end
		if not GameConfig.isValidSize(request.payload.sizeId) then
			return false, "InvalidSize"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.CompanyGetSummary then
		if not hasOnlyKeys(request.payload, {}) then
			return false, "UnexpectedField"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.StockPlace then
		return validStockPlace(request.payload)
	end
	if request.action == Protocol.Actions.StockStore then
		if
			not hasOnlyKeys(request.payload, { placementId = true })
			or type(request.payload.placementId) ~= "string"
			or #request.payload.placementId < 1
			or #request.payload.placementId > 96
		then
			return false, "InvalidPlacementId"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.PricingSetMediumPrice then
		if not hasOnlyKeys(request.payload, { speciesId = true, mediumPrice = true }) then
			return false, "UnexpectedField"
		end
		if type(request.payload.speciesId) ~= "string" or not GameConfig.Trees[request.payload.speciesId] then
			return false, "UnknownSpecies"
		end
		if not isFiniteInteger(request.payload.mediumPrice) then
			return false, "InvalidPrice"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.PricingSetAuto then
		if not hasOnlyKeys(request.payload, { enabled = true }) or type(request.payload.enabled) ~= "boolean" then
			return false, "InvalidAutoPrice"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.EmployeeHire then
		if
			not hasOnlyKeys(request.payload, { employeeId = true })
			or (
				request.payload.employeeId ~= "Cashier"
				and request.payload.employeeId ~= "LotWorker"
				and request.payload.employeeId ~= "LotManager"
				and request.payload.employeeId ~= "Netter" -- CM2-NET3
				and request.payload.employeeId ~= "LotWorker2" -- CM2-STAFF2
				and request.payload.employeeId ~= "Cashier2" -- CM2-G9d-b
				and request.payload.employeeId ~= "Cashier3" -- CM2-G9d-b
			)
		then
			return false, "UnknownEmployee"
		end
		return true, nil
	end
	-- CM2-G9a: each purchase names its target level or tier; the server checks it is the next one.
	local target = PROGRESSION_TARGETS[request.action]
	if target then
		if not hasExactKeys(request.payload, { [target.key] = true }) then
			return false, "UnexpectedField"
		end
		local value = request.payload[target.key]
		if not isFiniteInteger(value) or (value :: number) < target.min or (value :: number) > target.max then
			return false, target.code
		end
		return true, nil
	end
	if
		request.action == Protocol.Actions.OrderCarry
		or request.action == Protocol.Actions.OrderRelease
		or request.action == Protocol.Actions.OrderNet
		or request.action == Protocol.Actions.OrderDrop -- CM2-NET4
	then
		if not hasOnlyKeys(request.payload, { orderNumber = true }) then
			return false, "UnexpectedField"
		end
		if not isOrderNumber(request.payload.orderNumber) then
			return false, "InvalidOrderNumber"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.OrderLoad then
		if not hasOnlyKeys(request.payload, { orderNumber = true, carNumber = true }) then
			return false, "UnexpectedField"
		end
		if not isOrderNumber(request.payload.orderNumber) or not isOrderNumber(request.payload.carNumber) then
			return false, "InvalidOrderNumber"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.SupplierSellBack then
		if not hasOnlyKeys(request.payload, { speciesId = true, sizeId = true, quantity = true }) then
			return false, "UnexpectedField"
		end
		if type(request.payload.speciesId) ~= "string" or not GameConfig.Trees[request.payload.speciesId] then
			return false, "UnknownSpecies"
		end
		if not GameConfig.isValidSize(request.payload.sizeId) then
			return false, "InvalidSize"
		end
		if
			not isFiniteInteger(request.payload.quantity)
			or request.payload.quantity < 1
			or request.payload.quantity > GameConfig.MaxOrderQuantity
		then
			return false, "InvalidQuantity"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.QuestClaim then
		-- CM2-G11: { slot 1..4 (4 = bonus), period = the board's rotation window }.
		if not hasOnlyKeys(request.payload, { slot = true, period = true }) then
			return false, "UnexpectedField"
		end
		local slot, period = request.payload.slot, request.payload.period
		if
			not isFiniteInteger(slot)
			or slot < 1
			or slot > 4
			or not isFiniteInteger(period)
			or period < 0
			or period > 2 ^ 31 - 1
		then
			return false, "InvalidQuest"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.GoalClaim then
		-- CM2-ONB4: { step 1..#GameConfig.Goals.Ladder } = the goal the client wants to collect.
		if not hasOnlyKeys(request.payload, { step = true }) then
			return false, "UnexpectedField"
		end
		local step = request.payload.step
		if not isFiniteInteger(step) or step < 1 or step > #GameConfig.Goals.Ladder then
			return false, "InvalidGoal"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.StaffMoveBreakArea then
		return validBreakArea(request.payload)
	end
	if request.action == Protocol.Actions.LotLike then
		if not hasOnlyKeys(request.payload, { plotId = true }) then
			return false, "UnexpectedField"
		end
		if table.find(GameConfig.PersonalPlotIds, request.payload.plotId) == nil then
			return false, "InvalidPlotId"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.VipDismiss then -- CM2-VIPDISMISS
		if not hasOnlyKeys(request.payload, { plotId = true }) then
			return false, "UnexpectedField"
		end
		if table.find(GameConfig.PersonalPlotIds, request.payload.plotId) == nil then
			return false, "InvalidPlotId"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.TutorialSkip then
		if next(request.payload) ~= nil then
			return false, "UnexpectedField"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.DailyClaim then
		if next(request.payload) ~= nil then
			return false, "UnexpectedField"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.CommunityClaim then
		if next(request.payload) ~= nil then
			return false, "UnexpectedField"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.AdventOpen then
		if not hasOnlyKeys(request.payload, { door = true }) then
			return false, "UnexpectedField"
		end
		local door = request.payload.door
		if not isFiniteInteger(door) or door < 1 or door > GameConfig.Advent.LastDay then
			return false, "InvalidDoor"
		end
		return true, nil
	end
	if
		request.action == Protocol.Actions.SettingsSetMusicVolume
		or request.action == Protocol.Actions.SettingsSetEffectsVolume
	then
		-- CM2-MUSIC, CM2-G18: exactly { volume }; the server clamps and rounds (MusicSettings.normalize).
		if not hasOnlyKeys(request.payload, { volume = true }) then
			return false, "UnexpectedField"
		end
		if not isFiniteNumber(request.payload.volume) then
			return false, "InvalidVolume"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.SettingsSetMusicTrack then
		-- CM2-RADIO1: exactly { track }; an integer 0..RADIO_SLOTS (0 = Off).
		if not hasOnlyKeys(request.payload, { track = true }) then
			return false, "UnexpectedField"
		end
		if MusicSettings.normalizeTrack(request.payload.track) == nil then
			return false, "InvalidTrack"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.EventBuy then
		-- CM2-45: exactly { eventId, itemKey }; price, limit and decor come from EventConfig.
		if not hasOnlyKeys(request.payload, { eventId = true, itemKey = true }) then
			return false, "UnexpectedField"
		end
		if not ShopConfig.isKey(request.payload.eventId) or not ShopConfig.isKey(request.payload.itemKey) then
			return false, "InvalidItem"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.DecorBuy then
		-- CM2-DECO1: exactly { itemId }; price, on-sale state and cap come from the server.
		if not hasOnlyKeys(request.payload, { itemId = true }) then
			return false, "UnexpectedField"
		end
		if not ShopConfig.isKey(request.payload.itemId) then
			return false, "UnknownItem"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.DecorPlace then
		-- CM2-DECO3: exactly { itemId, x, z, yaw }; crate, limit and the spot are the server's check.
		return validDecorPlace(request.payload)
	end
	if request.action == Protocol.Actions.DecorPickUp then
		-- CM2-DECO3: exactly { placementId }.
		if not hasExactKeys(request.payload, { placementId = true }) then
			return false, "UnexpectedField"
		end
		local placementId = request.payload.placementId
		if type(placementId) ~= "string" or #placementId < 1 or #placementId > 96 then
			return false, "InvalidPlacementId"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.DecorMove then
		-- CM2-32/33a: exactly { placementId, x, z, yaw }; the spot is checked again on the server.
		if not hasExactKeys(request.payload, { placementId = true, x = true, z = true, yaw = true }) then
			return false, "UnexpectedField"
		end
		local placementId = request.payload.placementId
		if type(placementId) ~= "string" or #placementId < 1 or #placementId > 96 then
			return false, "InvalidPlacementId"
		end
		if not validDecorSpot(request.payload.x, request.payload.z, request.payload.yaw) then
			return false, "InvalidPlacement"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.FixtureMove then
		-- CM2-LAYOUTFREE-b: exactly { fixtureId, x, z, yaw } on the HQ grid; the spot is checked on the server.
		local payload = request.payload
		if not hasExactKeys(payload, { fixtureId = true, x = true, z = true, yaw = true }) then
			return false, "UnexpectedField"
		end
		if not HqFrame.isFixtureId(payload.fixtureId) then
			return false, "UnknownFixture"
		end
		if not HqFrame.isPlacement({ x = payload.x, z = payload.z, yaw = payload.yaw }) then
			return false, "InvalidPlacement"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.CocoaBuy then
		-- CM2-COCOA1: exactly {}; price, on-sale state and ownership come from the server.
		if next(request.payload) ~= nil then
			return false, "UnexpectedField"
		end
		return true, nil
	end
	if request.action == Protocol.Actions.RebirthConfirm then
		-- CM2-REBIRTH: exactly { rebirths } (the count the client saw); requirement, owner and team
		-- come from the server. A missing count is InvalidRebirths, an extra key UnexpectedField.
		local rebirths = request.payload.rebirths
		if not isFiniteInteger(rebirths) or rebirths < 0 or rebirths > GameConfig.Rebirth.MaxRebirths then
			return false, "InvalidRebirths"
		end
		if not hasExactKeys(request.payload, { rebirths = true }) then
			return false, "UnexpectedField"
		end
		return true, nil
	end

	return false, "UnknownAction"
end

local function isNameText(value: unknown): boolean
	return type(value) == "string" and #value <= GameConfig.Saves.NamePayloadMaxBytes
end

local function isSaveSize(value: unknown): boolean
	return type(value) == "string" and GameConfig.Saves.Seats[value] ~= nil
end

local function isInviteCode(value: unknown): boolean
	return type(value) == "string" and string.match(value, "^[1-9]%d%d%d%d$") ~= nil
end

local function isUserId(value: unknown): boolean
	return isFiniteInteger(value) and (value :: number) >= 1 and (value :: number) <= 2 ^ 53
end

local SAVE_PAYLOAD_KEYS = {
	[Protocol.SaveActions.List] = {},
	[Protocol.SaveActions.Create] = { name = true, size = true },
	[Protocol.SaveActions.Rename] = { saveId = true, name = true },
	[Protocol.SaveActions.Delete] = { saveId = true, confirmName = true },
	[Protocol.SaveActions.Play] = { saveId = true, plotId = true },
	[Protocol.SaveActions.Plots] = { saveId = true },
	[Protocol.SaveActions.Join] = { code = true },
	[Protocol.SaveActions.LeaveTeam] = { saveId = true },
	[Protocol.SaveActions.Team] = {},
	[Protocol.SaveActions.RemoveMember] = { userId = true },
	[Protocol.SaveActions.RegenerateCode] = {},
	[Protocol.SaveActions.SetSize] = { size = true },
	[Protocol.SaveActions.Teleport] = { saveId = true, code = true },
	[Protocol.SaveActions.FinderStart] = { size = true },
	[Protocol.SaveActions.FinderStop] = {},
	[Protocol.SaveActions.FinderList] = {},
	[Protocol.SaveActions.FinderJoin] = { saveId = true },
	[Protocol.SaveActions.Lots] = {},
	[Protocol.SaveActions.Hold] = { plotId = true },
	[Protocol.SaveActions.Release] = {},
	[Protocol.SaveActions.Start] = { saveId = true },
}

-- Sizes a teammate search can create; a Solo save has no free seat.
local FINDER_SIZES = { Duo = true, Trio = true, Quad = true }

-- Save-slot requests (CM2-S1) use the same envelope as business requests.
function Protocol.validateSaveRequest(request)
	local envelopeOk, envelopeError = validateEnvelope(request, saveActionSet)
	if not envelopeOk then
		return false, envelopeError
	end
	local action = request.action
	local payload = request.payload
	if not hasOnlyKeys(payload, SAVE_PAYLOAD_KEYS[action]) then
		return false, "UnexpectedField"
	end
	-- Save.Teleport carries either a saveId or a code, Save.Start an optional saveId; both are
	-- checked below.
	if
		SAVE_PAYLOAD_KEYS[action].saveId
		and action ~= Protocol.SaveActions.Teleport
		and action ~= Protocol.SaveActions.Start
		and not SaveProfile.isSaveId(payload.saveId)
	then
		return false, "InvalidSaveId"
	end
	if action == Protocol.SaveActions.Teleport then
		if (payload.saveId == nil) == (payload.code == nil) then
			return false, "InvalidTeleportTarget"
		end
		if payload.saveId ~= nil and not SaveProfile.isSaveId(payload.saveId) then
			return false, "InvalidSaveId"
		end
		if payload.code ~= nil and not isInviteCode(payload.code) then
			return false, "InvalidInviteCode"
		end
	elseif action == Protocol.SaveActions.FinderStart then
		if payload.size ~= nil and not (type(payload.size) == "string" and FINDER_SIZES[payload.size]) then
			return false, "InvalidSize"
		end
	elseif action == Protocol.SaveActions.Create then
		if payload.name ~= nil and not isNameText(payload.name) then
			return false, "InvalidName"
		end
		-- An absent size creates a Solo save.
		if payload.size ~= nil and not isSaveSize(payload.size) then
			return false, "InvalidSize"
		end
	elseif action == Protocol.SaveActions.Join then
		if not isInviteCode(payload.code) then
			return false, "InvalidInviteCode"
		end
	elseif action == Protocol.SaveActions.RemoveMember then
		if not isUserId(payload.userId) then
			return false, "InvalidUserId"
		end
	elseif action == Protocol.SaveActions.SetSize then
		if not isSaveSize(payload.size) then
			return false, "InvalidSize"
		end
	elseif action == Protocol.SaveActions.Rename then
		if not isNameText(payload.name) then
			return false, "InvalidName"
		end
	elseif action == Protocol.SaveActions.Delete then
		if not isNameText(payload.confirmName) then
			return false, "InvalidName"
		end
	elseif action == Protocol.SaveActions.Play then
		-- CM2-PP: an optional chosen plot; a number or any non-listed string fails.
		if payload.plotId ~= nil and table.find(GameConfig.PersonalPlotIds, payload.plotId) == nil then
			return false, "InvalidPlotId"
		end
	elseif action == Protocol.SaveActions.Hold then
		-- CM2-SPAWN: a listed plot is required.
		if table.find(GameConfig.PersonalPlotIds, payload.plotId) == nil then
			return false, "InvalidPlotId"
		end
	elseif action == Protocol.SaveActions.Start then
		-- CM2-SPAWN: an optional saveId; nil starts the start save.
		if payload.saveId ~= nil and not SaveProfile.isSaveId(payload.saveId) then
			return false, "InvalidSaveId"
		end
	end
	return true, nil
end

-- Shop requests (CM2-46a) use the same envelope. Shop.Catalog has no payload fields;
-- Shop.Prompt carries exactly a product key (whether it exists is the server's check).
-- CM2-SHOPAPPEAL-a: Shop.OfferAsk carries exactly a trigger, Shop.OfferAnswer exactly a trigger and an
-- answer; the client never names a product.
function Protocol.validateShopRequest(request)
	local envelopeOk, envelopeError = validateEnvelope(request, shopActionSet)
	if not envelopeOk then
		return false, envelopeError
	end
	local payload = request.payload
	if request.action == Protocol.ShopActions.Catalog then
		if not hasOnlyKeys(payload, {}) then
			return false, "UnexpectedField"
		end
		return true, nil
	end
	if request.action == Protocol.ShopActions.OfferAsk or request.action == Protocol.ShopActions.OfferAnswer then
		local answer = request.action == Protocol.ShopActions.OfferAnswer
		if not hasExactKeys(payload, if answer then { trigger = true, answer = true } else { trigger = true }) then
			return false, "UnexpectedField"
		end
		if type(payload.trigger) ~= "string" or table.find(ShopConfig.Offer.triggers, payload.trigger) == nil then
			return false, "InvalidTrigger"
		end
		if answer and payload.answer ~= "Tapped" and payload.answer ~= "NotNow" then
			return false, "InvalidAnswer"
		end
		return true, nil
	end
	if not hasExactKeys(payload, { productKey = true }) then
		return false, "UnexpectedField"
	end
	if not ShopConfig.isKey(payload.productKey) then
		return false, "InvalidProduct"
	end
	return true, nil
end

function Protocol.findRequest(state, requestId: string)
	for _, record in ipairs(state.recentRequests) do
		if record.requestId == requestId then
			return record
		end
	end
	return nil
end

-- Records a request before its mutation, so replay cannot cause a second debit.
function Protocol.beginRequest(state, requestId: string, action: string, timestamp: number)
	local existing = Protocol.findRequest(state, requestId)
	if existing then
		return false, existing
	end
	local record = { requestId = requestId, action = action, at = timestamp, result = "Pending" }
	table.insert(state.recentRequests, record)
	while #state.recentRequests > GameConfig.MaxHistoryEntries do
		table.remove(state.recentRequests, 1)
	end
	return true, record
end

function Protocol.finishRequest(record, result: string)
	record.result = result
end

function Protocol.newRateLimiter(limit: number?, windowSeconds: number?)
	return {
		limit = limit or 10,
		windowSeconds = windowSeconds or 10,
		buckets = {},
	}
end

-- Drops a departed player's buckets so long-running servers do not accumulate them.
function Protocol.forgetUser(limiter, playerUserId: number)
	local prefix = tostring(playerUserId) .. ":"
	for key in pairs(limiter.buckets) do
		if string.sub(key, 1, #prefix) == prefix then
			limiter.buckets[key] = nil
		end
	end
end

-- Counts the entries inside the window without recording a new one (CM2-S2 join lockout).
function Protocol.recentCount(limiter, playerUserId: number, action: string, timestamp: number): number
	local bucket = limiter.buckets[tostring(playerUserId) .. ":" .. action]
	if bucket == nil then
		return 0
	end
	local cutoff = timestamp - limiter.windowSeconds
	local count = 0
	for _, previous in ipairs(bucket) do
		if previous > cutoff then
			count += 1
		end
	end
	return count
end

function Protocol.allowRequest(limiter, playerUserId: number, action: string, timestamp: number): boolean
	local key = tostring(playerUserId) .. ":" .. action
	local bucket = limiter.buckets[key] or {}
	local cutoff = timestamp - limiter.windowSeconds
	local kept = {}
	for _, previous in ipairs(bucket) do
		if previous > cutoff then
			table.insert(kept, previous)
		end
	end
	if #kept >= limiter.limit then
		limiter.buckets[key] = kept
		return false
	end
	table.insert(kept, timestamp)
	limiter.buckets[key] = kept
	return true
end

return Protocol
