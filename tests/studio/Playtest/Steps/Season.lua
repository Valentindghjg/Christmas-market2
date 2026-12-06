--!strict
-- Playtest steps 109 and 108 (smoke `only` and full mode): the market season flip (CM2-SEASON2-a,
-- docs/plans/CM2-SEASON2-a.md). Installed by RunPlaytest.execute after Steps/WelcomeGift. The
-- season is forced by the hook's `marketSeason` (Studio only); the server publishes it as the
-- ReplicatedStorage attribute MarketSeason and rebuilds the lots on a flip.
-- Step details:
-- `109 SEASON_FLIP` (needs 03): (a) customers reset (leftover orders expired),
-- `marketSeason{clear=true}`, one Medium Douglas Fir placed,
-- `visit` -> cash delta C, row salePrice S_c. (b) `marketSeason{force="Winter"}` -> data.season
-- Winter, attribute Winter within 5 s; 2 Medium Douglas Firs ordered, received and placed; every
-- DisplayedTree_* with SpeciesId DouglasFir has TreeArtPath Goods/FirewoodBundle and its
-- DisplayTree label reads "Firewood Bundle". (c) `visit` -> delta W == C, salePrice S_w == S_c.
-- (d) `marketSeason{clear=true}` -> attribute Christmas within 5 s, the remaining Medium Douglas
-- display has TreeArtPath Trees/DouglasFir/Medium. (d) also runs after a failure.
-- `108 WINTER_SHOP` (needs 03; CM2-SEASON2-c, docs/plans/CM2-SEASON2-c.md): (1) customers paused,
-- `decorClear`, `eventReset`, crate GiftPile 1 placed on a free spot -> `Decor_<placementId>`
-- within 10 s; cash 40000. (2) `marketSeason{force="Winter"}` -> attribute Winter within 5 s;
-- `decorGate{open=true}`; summary `decorShop.items` = the 9 Winter ids in order; Decor.Buy
-- MarketGiftPile `UnknownItem`. (3) `eventNow{at=1798247000}` -> `EventId` NewYear; row
-- CountdownPack Cash 33000 bought 0; Event.Buy ok -> cash 7000, clock +1, lantern +3; again
-- `PurchaseLimit`. (4) the GiftPile placement is still saved and its model stands. (5) always:
-- `eventNow`, `decorGate` and `marketSeason` cleared (Christmas within 5 s), `eventReset`,
-- customers back to their pause state from before the step.
return function(ctx: any)
	local DELIVERY_WAIT = ctx.DELIVERY_WAIT
	local GameConfig = ctx.GameConfig
	local HttpService = ctx.HttpService
	local R = ctx.R
	local ReplicatedStorage = ctx.ReplicatedStorage
	local act = ctx.act
	local actOk = ctx.actOk
	local addStep = ctx.addStep
	local advance = ctx.advance
	local awaitDelivery = ctx.awaitDelivery
	local bayWith = ctx.bayWith
	local call = ctx.call
	local check = ctx.check
	local invoke = ctx.invoke
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local snap = ctx.snap
	local visit = ctx.visit
	local withNpcCleanup = ctx.withNpcCleanup

	local SPECIES = "DouglasFir"
	local GOOD_PATH = "Goods/FirewoodBundle"
	local GOOD_NAME = "Firewood Bundle"
	local TREE_PATH = "Trees/DouglasFir/Medium"
	local FLIP_SECONDS = 5

	-- 108: the customers' pause state at the start of the step, restored by winterCleanup.
	local pausedBefore = true

	local function setSeason(arg: any): string
		local data = call("marketSeason", arg)
		check(type(data) == "table" and type(data.season) == "string", "marketSeason returned no season")
		return data.season
	end

	local function awaitAttribute(season: string)
		local flipped = poll(function()
			return ReplicatedStorage:GetAttribute("MarketSeason") == season
		end, FLIP_SECONDS)
		check(
			flipped,
			string.format(
				"MarketSeason is %s %d s after the flip, expected %s",
				tostring(ReplicatedStorage:GetAttribute("MarketSeason")),
				FLIP_SECONDS,
				season
			)
		)
	end

	-- R's displayed Douglas Fir models.
	local function douglasDisplays(): { Model }
		local plot = plotFolder(R.plotId)
		local folder = plot and plot:FindFirstChild("DisplayedTrees")
		local list = {}
		if folder then
			for _, model in folder:GetChildren() do
				if
					model:IsA("Model")
					and string.sub(model.Name, 1, 14) == "DisplayedTree_"
					and model:GetAttribute("SpeciesId") == SPECIES
				then
					table.insert(list, model)
				end
			end
		end
		return list
	end

	local function labelText(model: Model): string?
		local gui = model:FindFirstChild("Label", true)
		local label = gui and gui:FindFirstChild("Text")
		if label and label:IsA("TextLabel") and label:GetAttribute("LabelKind") == "DisplayTree" then
			return label.Text
		end
		return nil
	end

	-- One forced sale: (cash delta, order row).
	local function sale(): (number, any)
		local before = snap(R.userId).cash
		local orderNumber = visit(R.userId, 8)
		local delta = snap(R.userId).cash - before
		local summary = invoke("customerOrders", R.userId)
		check(type(summary) == "table" and type(summary.orders) == "table", "customerOrders returned no summary")
		local row = nil
		for _, entry in summary.orders do
			if entry.orderNumber == orderNumber then
				row = entry
			end
		end
		check(row ~= nil, "no order row for #" .. tostring(orderNumber))
		check(
			type(row.salePrice) == "number" and row.salePrice > 0,
			"order #" .. tostring(orderNumber) .. " has no salePrice"
		)
		return delta, row
	end

	-- `count` Medium Douglas Firs ordered (when no bay has them), received and placed.
	local function placeTrees(count: number)
		local bay = bayWith(R.userId, count)
		if bay == nil then
			local data = orderTrees(R.userId, count)
			advance(DELIVERY_WAIT)
			awaitDelivery(R.userId, data.orderId)
			bay = bayWith(R.userId, count)
		end
		check(bay ~= nil, string.format("no bay with %d Medium Douglas Fir", count))
		for _ = 1, count do
			placeOne(R.userId, bay :: number)
		end
	end

	local function seasonFlip(): string
		ctx.phase("0 reset")
		ctx.resetCustomers()
		-- Netting's electricCleanup leaves parkingTier 1 (CM2-109PARK).
		call("setProgression", { userId = R.userId, parkingTier = 4 })
		-- (a) Christmas: the reference sale.
		setSeason({ clear = true })
		awaitAttribute("Christmas")
		placeTrees(1)
		local christmasDelta, christmasRow = sale()

		-- (b) Winter: goods on display.
		local forced = setSeason({ force = "Winter" })
		check(forced == "Winter", "marketSeason force Winter returned " .. forced)
		awaitAttribute("Winter")
		placeTrees(2)
		local shown = poll(function()
			local goods = 0
			for _, model in douglasDisplays() do
				if model:GetAttribute("TreeArtPath") ~= GOOD_PATH then
					return false
				end
				goods += 1
			end
			return goods >= 2
		end, FLIP_SECONDS)
		check(shown, "Winter displays are not all " .. GOOD_PATH)
		local labelled = 0
		for _, model in douglasDisplays() do
			if model:GetAttribute("Reserved") ~= true and model:GetAttribute("NpcCarried") ~= true then
				local text = labelText(model)
				check(
					text ~= nil and string.find(text, GOOD_NAME, 1, true) ~= nil,
					string.format("%s label reads %q", model.Name, tostring(text))
				)
				labelled += 1
			end
		end
		check(labelled >= 1, "no labelled Winter display")

		-- (c) Winter sale pays the Christmas cash.
		local winterDelta, winterRow = sale()
		check(
			winterRow.salePrice == christmasRow.salePrice,
			string.format("Winter salePrice %d, Christmas %d", winterRow.salePrice, christmasRow.salePrice)
		)
		check(
			winterDelta == christmasDelta,
			string.format("Winter sale cash +%d, Christmas +%d", winterDelta, christmasDelta)
		)
		return string.format("sale $%d both seasons, %d goods labelled", winterDelta, labelled)
	end

	-- (d) back to the calendar: trees again.
	local function backToTrees()
		setSeason({ clear = true })
		awaitAttribute("Christmas")
		local trees = poll(function()
			local medium = 0
			for _, model in douglasDisplays() do
				if model:GetAttribute("SizeId") == "Medium" then
					if model:GetAttribute("TreeArtPath") ~= TREE_PATH then
						return false
					end
					medium += 1
				end
			end
			return medium >= 1
		end, FLIP_SECONDS)
		check(trees, "remaining Douglas display is not " .. TREE_PATH .. " after clear")
	end

	addStep(
		"109",
		"SEASON_FLIP",
		{ "03" },
		withNpcCleanup(function(): string
			local ok, result = pcall(seasonFlip)
			local cleared, clearError = pcall(backToTrees)
			if not ok then
				error(result, 0)
			end
			if not cleared then
				error(clearError, 0)
			end
			return result
		end)
	)

	-- 108 --------------------------------------------------------------------------------------

	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))
	local Stocking = require(Shared:WaitForChild("Stocking"))

	local GIFT = "MarketGiftPile"
	local CLOCK = "WinterCountdownClock"
	local LANTERN = "WinterSnowLantern"
	local WINTER_IDS = {
		"WinterSnowLantern",
		"MarketSnowyBench",
		"MarketFirewoodStack",
		"MarketSkateSign",
		"WinterIceSculpture",
		"MarketLanternRow",
		"MarketLightArch",
		"WinterCountdownClock",
		"WinterSnowCastle",
	}
	local NEW_YEAR_AT = 1798247000 -- 2026-12-26 00:56 UTC, inside NewYear
	local GRID = GameConfig.DecorPlacement.Grid
	local MODEL_WAIT = 10

	local function codeOf(response: any): string
		return tostring(type(response) == "table" and response.errorCode or response)
	end

	local function newId(): string
		return "winter_" .. HttpService:GenerateGUID(false)
	end

	local function crate(id: string): number
		local inventory = snap(R.userId).decorInventory
		return if type(inventory) == "table" then inventory[id] or 0 else 0
	end

	local function decorModel(placementId: string): Model?
		local plot = plotFolder(R.plotId)
		local folder = plot and plot:FindFirstChild("Decor")
		local model = folder and folder:FindFirstChild("Decor_" .. placementId)
		return if model and model:IsA("Model") then model else nil
	end

	-- The snapshot's layout as a check input (copied from Steps/DecorPlace.lua).
	local function layoutOf(data: any): Stocking.LayoutInput
		local trees = {}
		for _, placement in ipairs(data.placements or {}) do
			if type(placement.x) == "number" and type(placement.z) == "number" then
				table.insert(trees, { x = placement.x, z = placement.z, sizeId = placement.sizeId })
			end
		end
		local progression = data.progression
		local area = data.breakArea
		return {
			lotExpansion = if type(progression) == "table" then progression.lotExpansion else 0,
			trees = trees,
			breakArea = if type(area) == "table" then { x = area.x, z = area.z } else nil,
			decor = DecorPlacement.boxes(data.decorPlacements or {}),
		}
	end

	-- The first free spot on the Grid for itemId at yaw (copied from Steps/DecorPlace.lua).
	local function freeSpot(input: Stocking.LayoutInput, itemId: string, yaw: number, zFrom: number, zTo: number)
		local half = GameConfig.Placement.LotHalfWidth
		local step = if zTo >= zFrom then 1 else -1
		for z = zFrom, zTo, step do
			for x = -half, half, 1 do
				local sx = math.floor(x / GRID + 0.5) * GRID
				local sz = math.floor(z / GRID + 0.5) * GRID
				if DecorPlacement.check(input, itemId, sx, sz, yaw) then
					return sx, sz
				end
			end
		end
		return nil, nil
	end

	local function winterShop(): string
		-- (1) a Christmas-only GiftPile on the lot.
		call("pauseCustomers", true)
		call("decorClear", { userId = R.userId })
		check(call("eventReset", { userId = R.userId }) == true, "eventReset did not write")
		check(call("decorCrate", { userId = R.userId, itemId = GIFT, count = 1 }) == true, "decorCrate GiftPile")
		local gx, gz = freeSpot(layoutOf(snap(R.userId)), GIFT, 0, 26, -26)
		check(gx ~= nil, "no free spot for the GiftPile")
		local placed =
			act(R.userId, "Decor.Place", { itemId = GIFT, x = gx :: number, z = gz :: number, yaw = 0 }, newId())
		check(type(placed) == "table" and placed.ok == true, "GiftPile place failed: " .. codeOf(placed))
		local giftId = placed.data.placementId :: string
		check(
			poll(function()
				return decorModel(giftId) ~= nil
			end, MODEL_WAIT),
			"no Decor_" .. giftId .. " model"
		)
		call("setProgression", { userId = R.userId, cash = 40000 })

		-- (2) Winter: the Winter list, the GiftPile off sale.
		local forced = setSeason({ force = "Winter" })
		check(forced == "Winter", "marketSeason force Winter returned " .. forced)
		awaitAttribute("Winter")
		check(call("decorGate", { open = true }) == true, "decorGate did not apply")
		local shop = actOk(R.userId, "Company.GetSummary", {}).decorShop
		check(type(shop) == "table" and type(shop.items) == "table", "summary has no decorShop.items")
		check(
			#shop.items == #WINTER_IDS,
			string.format("summary lists %d decor rows, expected %d", #shop.items, #WINTER_IDS)
		)
		for index, id in WINTER_IDS do
			local row = shop.items[index]
			check(
				type(row) == "table" and row.id == id,
				string.format("row %d is %s, expected %s", index, tostring(row and row.id), id)
			)
		end
		local giftBuy = act(R.userId, "Decor.Buy", { itemId = GIFT }, newId())
		check(codeOf(giftBuy) == "UnknownItem", "GiftPile buy in Winter returned " .. codeOf(giftBuy))
		check(snap(R.userId).cash == 40000, "cash moved on the refused GiftPile buy")

		-- (3) the New Year event sells the Countdown Pack once.
		check(call("eventNow", { at = NEW_YEAR_AT }) == true, "eventNow did not apply")
		local eventId = ReplicatedStorage:GetAttribute("EventId")
		check(eventId == "NewYear", "EventId " .. tostring(eventId) .. ", expected NewYear")
		local event = actOk(R.userId, "Company.GetSummary", {}).event
		check(type(event) == "table" and type(event.items) == "table", "summary has no NewYear event")
		local first = event.items[1]
		check(
			type(first) == "table"
				and first.key == "CountdownPack"
				and first.kind == "Cash"
				and first.price == 33000
				and first.bought == 0,
			string.format(
				"first row %s %s %s bought %s",
				tostring(first and first.key),
				tostring(first and first.kind),
				tostring(first and first.price),
				tostring(first and first.bought)
			)
		)
		local clockBefore, lanternBefore = crate(CLOCK), crate(LANTERN)
		local pack = { eventId = "NewYear", itemKey = "CountdownPack" }
		local bought = act(R.userId, "Event.Buy", pack, newId())
		check(type(bought) == "table" and bought.ok == true, "Countdown Pack buy failed: " .. codeOf(bought))
		local cash = snap(R.userId).cash
		check(cash == 7000, string.format("cash %d after the Countdown Pack, expected 7000", cash))
		check(crate(CLOCK) == clockBefore + 1, "New Year Clock crate count did not rise by 1")
		check(crate(LANTERN) == lanternBefore + 3, "Snow Lantern crate count did not rise by 3")
		local again = act(R.userId, "Event.Buy", pack, newId())
		check(codeOf(again) == "PurchaseLimit", "second Countdown Pack buy returned " .. codeOf(again))

		-- (4) the Christmas-only GiftPile stays placed.
		local kept = false
		for _, entry in ipairs(snap(R.userId).decorPlacements or {}) do
			kept = kept or (entry.id == giftId and entry.itemId == GIFT)
		end
		check(kept, "GiftPile placement lost in Winter")
		check(decorModel(giftId) ~= nil, "GiftPile model missing in Winter")
		return "Winter: 9 shop rows in order, GiftPile UnknownItem; NewYear CountdownPack -$33000 "
			.. "clock +1 lantern +3 once; GiftPile kept"
	end

	-- (5) always: clocks, gate and season back, purchases cleared, customers back to their pause
	-- state from before the step.
	local function winterCleanup()
		pcall(call, "eventNow", { clear = true })
		pcall(call, "decorGate", { clear = true })
		local seasonOk, seasonError = pcall(function()
			setSeason({ clear = true })
			awaitAttribute("Christmas")
		end)
		pcall(call, "eventReset", { userId = R.userId })
		pcall(call, "pauseCustomers", pausedBefore)
		if not seasonOk then
			error(seasonError, 0)
		end
	end

	addStep("108", "WINTER_SHOP", { "03" }, function(): string
		pausedBefore = call("customersPaused") == true
		local ok, result = pcall(winterShop)
		local cleared, clearError = pcall(winterCleanup)
		if not ok then
			error(result, 0)
		end
		if not cleared then
			error(clearError, 0)
		end
		return result
	end)
end
