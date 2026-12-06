--!strict
-- Playtest steps 51-53, 51c, 51e, 51r, 51s, 102 and 102r (full mode): the Robux shop server (CM2-46a, docs/archive/plans/CM2-46a.md),
-- the premium decor grant (CM2-DECORECON-b, docs/plans/CM2-DECORECON-b.md), the receipt race (CM2-RECEIPTCAP),
-- the VIP guest (CM2-VIP, docs/plans/CM2-VIP.md Amendment 2), the special trees (CM2-V2-SPT, docs/plans/CM2-V2-SPT.md)
-- and the event Robux items (CM2-EVENTROBUX, docs/plans/CM2-EVENTROBUX.md).
-- Installed by RunPlaytest.execute after Steps/Staff. Receipts are simulated through the real
-- receipt path (StudioTestHook shopReceipt); nothing charges. The owner's product IDs exist for 28
-- products (ShopConfig CREATED_IDS); only step 51c (4) prompts one of them (a Studio test purchase
-- dialog, never confirmed), so real test purchases stay a manual PC-10 check.
-- Step details (moved from docs/TEST_PLAN.md, CM2-FAST):
-- `51 SHOP_RECEIPT` (CM2-46a: `shopReceipt {R, CashPinecone, pt51-<clock>, 29}` is
-- `PurchaseGranted`, cash +1200, the save's last receipt is the ID, `owned.CashPinecone` +1; the
-- same call again is `PurchaseGranted` with cash unchanged; `shopLedger` `robuxSpent` +29 over both
-- calls, the ID in `done`, not in `pending`; after `rejoin` the receipt is still in the save and
-- cash is equal), `51c PREMIUM_DECOR` (CM2-DECORECON-b, needs 03: `decorClear`; `shopReceipt
-- {R, DecorToyTrain, pt51c-<clock>, 99}` is `PurchaseGranted`, crate DecorToyTrain +1, `owned` +1,
-- cash unchanged; the same call again leaves it at +1; Decor.Place on a free spot (gate forced
-- open while the model is not uploaded), `decorStats`
-- `extraStoppingPercent` 16; `Shop.Prompt DecorToyTrain` is `ok`, `shopPrompts` +1 (CM2-DECORECON-ID);
-- flush + rejoin keep the placement and `owned`; always `decorClear` and `decorGate {clear = true}`),
-- `52 SHOP_PERKS` (`shopClearBoosts` first; S places 2 Douglas Medium; with
-- `shopPasses {PassCashX2}` and a Cash Rush receipt (`boosts.CashX2` 1795–1800) `visit {S, 8}` pays
-- 4 × the Douglas Medium price, without the pass 2 ×; `shopClearBoosts` leaves `boosts.CashX2` 0;
-- `setStaff Cashier 1`, `setStaffEnergy Cashier 21`, a Hot Cider Round receipt brings the Cashier's
-- energy to ≥ 99 within 3 s, `setStaff Cashier 0`; with `shopPasses {PassInstantDelivery}` an order
-- of 1 Douglas Small is in its bay within 3 s without a clock advance; passes cleared, open orders
-- expired), `53 SHOP_GUARD` (R's `Shop.Catalog` lists 28 products, all 28 with an ID are `Buy` or `Owned`,
-- 0 `ComingSoon` (CM2-ROBUXID part B; CM2-VIPID: VipGuest has its PC-39 ID; CM2-DECORECON-ID: the 9 premium
-- decor their PC-44 IDs; ComingSoon stays covered headless in MonetizationService_Test); `Shop.Prompt Nope` is
-- `UnknownProduct`; a receipt for user 999000123 (no player, no save) is
-- `NotProcessedYet` at once; `shopPrompts` unchanged during the step), `102 VIP_GUEST` (needs 03, customers paused, live VIP offers off since shadowJoin,
-- traffic `direct`: one normal sale gives P; (a) `vipSpawn {paid = false}`: the VIP avatar with
-- `VipPrompt` and `VipBadge` within 30 s, his `VisitCar_` a "Car", `vipState` promptable, pending 0;
-- (b) `vipGrant`: `PurchaseGranted`, the same visit becomes Paid and buys within 90 s, cash delta
-- 10 x salePrice x P, pending 0, no second VIP; (c) the same grant again changes nothing; (d) an
-- unpaid VIP walks out after 62 s, nothing sold, cash unchanged, pending 0; (e) CM2-VIPDISMISS: a
-- waiting unpaid VIP has `VipPrompt` with `PromptKind == "VipGuest"` and no `VipDismissPrompt`
-- (CM2-HOTFIX1-B: one prompt opens the VIP window); `Vip.Dismiss` for another plot is
-- `Forbidden` (he still waits), for R's plot `ok` (within 3 s WalkingOut/Departing/gone, `VipPrompt`
-- gone), again `VipGone`; cash unchanged, pending 0, nothing sold),
-- `51r SHOP_RECEIPT_RACE` (CM2-RECEIPTCAP, needs 02a, R: (a) two CashPinecone receipts `PurchaseGranted`,
-- cash +2400; (b) two StarterPack receipts `PurchaseGranted`, cash +40000, reputation +1500; (c)
-- `shopSetBoost 21600`, a BoostCashX2 receipt `PurchaseGranted`, CashX2 23390-23400, after `rejoin`
-- CashX2 >= 23370; (d) `shopSetBoost 57000`, a BoostCashX2 receipt `NotProcessedYet`, CashX2
-- 56990-57000, not in the save's receipts, pending in `shopLedger`; `shopSetBoost 0`, the same ID
-- `PurchaseGranted`, CashX2 1790-1800, in the ledger's done list; (e) two BoostRested receipts
-- `PurchaseGranted`; (f) `shopClearBoosts` leaves CashX2 0),
-- `102r VIP_RECEIPT_RACE` (CM2-RECEIPTCAP, needs 03, `withNpcCleanup`, `vipReset` at the start and
-- the end, also on failure: `vipSetPending 20`, `vipGrant` `NotProcessedYet`, pending 20;
-- `vipSetPending 0`, the same ID `PurchaseGranted`, pending 1; a second ID `PurchaseGranted`, pending 2),
-- `51s SHOP_SPECIAL_TREE` (CM2-V2-SPT, needs 03, all on R, `shopUnlockReset {R, TreeFrostcrown}` at the start
-- and the end, also on failure; boosts and open orders as in step 52: (a) R's summary `specials` lacks FrostcrownFir,
-- `Supplier.PlaceOrder` FrostcrownFir Medium x1 is `SpecialLocked`, cash unchanged; (c) `shopReceipt {R, TreeFrostcrown,
-- pt51s-<clock>, 149}` is `PurchaseGranted`: ledger unlock, ID in `done`, `robuxSpent` +149, summary
-- `specials` {FrostcrownFir}, pricing row `typicalMedium` 1740, `owned.TreeFrostcrown` +1; the same call
-- again changes nothing; (d) FrostcrownFir Medium x1 ordered (cash -80), delivered, placed; up to one `visit 8` per tree on R's lot (the lot's `placementCount` after placing the special)
-- until the `customerOrders` row of the returned order number is FrostcrownFir: sizeId Medium, salePrice =
-- its Medium price, the visit's cash delta > 0 and a whole multiple of salePrice (R may carry a paid
-- multiplier, step 102); (e) after `shopUnlockReset` the summary `specials` is empty),
-- `51e SHOP_EVENT_ITEMS` (CM2-EVENTROBUX, needs 03, all on R, `shopUnlockReset {R, EventTreeStarlight}` and
-- `decorClear` at the start, the end and on failure: (a) R's `Shop.Catalog` lists EventTreeStarlight and
-- EventDecorPack as `Buy` (CM2-ROBUXID part B; never prompted), `shopPrompts` unchanged; (b) `shopReceipt {R, EventTreeStarlight, pt51e-t-<clock>, 199}` is
-- `PurchaseGranted`: ledger unlock, `robuxSpent` +199, summary `specials` contains StarlightSpruce, pricing row
-- `typicalMedium` 2090; the same call again changes nothing; (c) `shopReceipt {R, EventDecorPack, pt51e-p-<clock>, 29}`
-- is `PurchaseGranted`: crate +3 for each Candle id (3 on a fresh crate), `owned.EventDecorPack` +1, cash unchanged;
-- the same call again leaves the crate; (d) `rejoin`: crate counts and `owned` kept, `specials` still has
-- StarlightSpruce (ledger reloaded); (e) after `shopUnlockReset` `specials` lacks StarlightSpruce; no event tree
-- is ordered (the models are on this branch since the CM2-EVENTROBUX-m merge; step 64 covers them))
return function(ctx: any)
	local DELIVERY_WAIT = ctx.DELIVERY_WAIT
	local EXPIRY_WAIT = ctx.EXPIRY_WAIT
	local R = ctx.R
	local ReplicatedStorage = ctx.ReplicatedStorage
	local S = ctx.S
	local SIZE = ctx.SIZE
	local SPECIES = ctx.SPECIES
	local act = ctx.act
	local actOk = ctx.actOk
	local addStep = ctx.addStep
	local advance = ctx.advance
	local awaitDelivery = ctx.awaitDelivery
	local call = ctx.call
	local rejoin = ctx.rejoin
	local check = ctx.check
	local invoke = ctx.invoke
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local poll = ctx.poll
	local snap = ctx.snap
	local staffSnapshot = ctx.staffSnapshot
	local visit = ctx.visit
	local Economy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Economy")) :: any
	local DecorFootprint = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DecorFootprint")) :: any
	local DecorPlacement = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DecorPlacement")) :: any
	local ShopConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopConfig")) :: any
	local Protocol = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Protocol")) :: any

	local NO_PLAYER_USER_ID = 999000123
	local RESTED_SECONDS = 3
	local INSTANT_SECONDS = 3

	local function receipt(userId: number, productKey: string, purchaseId: string, robux: number?): string
		return call("shopReceipt", { userId = userId, productKey = productKey, purchaseId = purchaseId, robux = robux })
	end

	local function ledger(userId: number): any
		return call("shopLedger", { userId = userId })
	end

	local function inDone(record: any, purchaseId: string): boolean
		for _, entry in record.done do
			if entry.purchaseId == purchaseId then
				return true
			end
		end
		return false
	end

	local function purchaseId(step: string): string
		return string.format("pt%s-%d", step, call("clock", nil))
	end

	-- S's live Cashier record in staffSnapshot, or nil.
	local function cashierEntry(): any
		for _, entry in staffSnapshot().staff do
			if entry.plotId == S.plotId and entry.role == "Cashier" and entry.companyId ~= nil then
				return entry
			end
		end
		return nil
	end

	-- Expires the user's open customer orders so the next visits find a free parking space.
	local function clearOrdersOf(userId: number, label: string)
		if #snap(userId).customerOrders == 0 then
			return
		end
		advance(EXPIRY_WAIT)
		check(
			poll(function()
				return #snap(userId).customerOrders == 0
			end, 8),
			label .. " customer orders still open 8 s after the clock advance"
		)
	end

	-- Expires S's open customer orders so the next visits find a free parking space.
	local function clearOrders()
		clearOrdersOf(S.userId, "S")
	end

	-- Step 51: a cash-pack receipt is granted once into R's save, recorded in the ledger and
	-- kept after a rejoin.
	local function receiptStep(): string
		local id = purchaseId("51")
		local before = snap(R.userId)
		local ledgerBefore = ledger(R.userId)
		local ownedBefore = before.purchases.owned.CashPinecone or 0
		local first = receipt(R.userId, "CashPinecone", id, 29)
		check(first == "PurchaseGranted", "first receipt returned " .. tostring(first))
		local granted = snap(R.userId)
		check(
			granted.cash == before.cash + 1200,
			string.format("cash %d -> %d, expected +1200", before.cash, granted.cash)
		)
		local receipts = granted.purchases.receipts
		check(receipts[#receipts] == id, "the save's last receipt is not " .. id)
		check(
			granted.purchases.owned.CashPinecone == ownedBefore + 1,
			string.format("owned.CashPinecone %d -> %s", ownedBefore, tostring(granted.purchases.owned.CashPinecone))
		)
		local second = receipt(R.userId, "CashPinecone", id, 29)
		check(second == "PurchaseGranted", "replayed receipt returned " .. tostring(second))
		check(snap(R.userId).cash == granted.cash, "cash changed on the replayed receipt")
		local ledgerAfter = ledger(R.userId)
		check(
			ledgerAfter.robuxSpent == ledgerBefore.robuxSpent + 29,
			string.format("robuxSpent %d -> %d, expected +29", ledgerBefore.robuxSpent, ledgerAfter.robuxSpent)
		)
		check(inDone(ledgerAfter, id), id .. " missing from the ledger's done list")
		check(ledgerAfter.pending[id] == nil, id .. " still pending in the ledger")
		rejoin(R.userId)
		local rejoined = snap(R.userId)
		check(table.find(rejoined.purchases.receipts, id) ~= nil, id .. " not in the save after the rejoin")
		check(
			rejoined.cash == granted.cash,
			string.format("cash %d after the rejoin, expected %d", rejoined.cash, granted.cash)
		)
		return string.format("%s granted once (+1200), robuxSpent +29, kept after rejoin", id)
	end

	-- Step 51c (CM2-DECORECON-b): a premium decor receipt puts one item into R's crate once; it is
	-- placed, brings +16 % customers, and with its PC-44 ID (CM2-DECORECON-ID) its prompt opens once.
	local PREMIUM_ID = "DecorToyTrain"
	local PREMIUM_PERCENT = 16

	local function premiumCodeOf(response: any): string
		return tostring(type(response) == "table" and response.errorCode or response)
	end

	-- The first free spot for the premium decor at yaw 0: back area first, then the front lot
	-- (step 96 freeSpot pattern), or nil.
	local function premiumSpot(data: any): (number?, number?)
		local GameConfig = ctx.GameConfig
		local trees = {}
		for _, placement in ipairs(data.placements or {}) do
			if type(placement.x) == "number" and type(placement.z) == "number" then
				table.insert(trees, { x = placement.x, z = placement.z, sizeId = placement.sizeId })
			end
		end
		local progression = data.progression
		local area = data.breakArea
		local input = {
			lotExpansion = if type(progression) == "table" then progression.lotExpansion else 0,
			trees = trees,
			breakArea = if type(area) == "table" then { x = area.x, z = area.z } else nil,
			decor = DecorPlacement.boxes(data.decorPlacements or {}),
		}
		local grid = GameConfig.DecorPlacement.Grid
		local half = GameConfig.Placement.LotHalfWidth
		local back = -(GameConfig.Placement.LotHalfDepth + 1)
		local deepest = -(
			GameConfig.Placement.LotHalfDepth + GameConfig.Placement.BackDepthPerLevel * (input.lotExpansion or 0)
		)
		local function scan(zFrom: number, zTo: number): (number?, number?)
			for z = zFrom, zTo, -1 do
				for x = -half, half, 1 do
					local sx = math.floor(x / grid + 0.5) * grid
					local sz = math.floor(z / grid + 0.5) * grid
					if DecorPlacement.check(input, PREMIUM_ID, sx, sz, 0) then
						return sx, sz
					end
				end
			end
			return nil, nil
		end
		local x, z = scan(back, deepest)
		if x ~= nil then
			return x, z
		end
		return scan(26, -26)
	end

	local function premiumStep(): string
		call("decorClear", { userId = R.userId })
		call("decorGate", { clear = true })
		local ArtLibrary = ctx.ArtLibrary
		local hasArt = ArtLibrary.find(ArtLibrary.root(ReplicatedStorage), DecorFootprint.artPath(PREMIUM_ID)) ~= nil

		-- (1) granted once into the crate.
		local id = purchaseId("51c")
		local before = snap(R.userId)
		local ownedBefore = before.purchases.owned[PREMIUM_ID] or 0
		local crateBefore = before.decorInventory[PREMIUM_ID] or 0
		local first = receipt(R.userId, PREMIUM_ID, id, 99)
		check(first == "PurchaseGranted", "first premium receipt returned " .. tostring(first))
		local granted = snap(R.userId)
		check(
			granted.decorInventory[PREMIUM_ID] == crateBefore + 1,
			string.format(
				"crate %s %s, expected %d",
				PREMIUM_ID,
				tostring(granted.decorInventory[PREMIUM_ID]),
				crateBefore + 1
			)
		)
		check(
			granted.purchases.owned[PREMIUM_ID] == ownedBefore + 1,
			string.format("owned.%s %d -> %s", PREMIUM_ID, ownedBefore, tostring(granted.purchases.owned[PREMIUM_ID]))
		)
		check(granted.cash == before.cash, string.format("cash %d -> %d on a decor receipt", before.cash, granted.cash))

		-- (2) the same receipt again grants nothing.
		local second = receipt(R.userId, PREMIUM_ID, id, 99)
		check(second == "PurchaseGranted", "replayed premium receipt returned " .. tostring(second))
		local replayed = snap(R.userId)
		check(
			replayed.decorInventory[PREMIUM_ID] == crateBefore + 1,
			string.format(
				"crate %s %s, expected %d after the replay",
				PREMIUM_ID,
				tostring(replayed.decorInventory[PREMIUM_ID]),
				crateBefore + 1
			)
		)

		-- (3) placed, +16 % customers.
		if not hasArt then
			check(call("decorGate", { open = true }) == true, "decorGate open")
		end
		local x, z = premiumSpot(replayed)
		check(x ~= nil, "no free spot for " .. PREMIUM_ID)
		local placed = act(R.userId, "Decor.Place", { itemId = PREMIUM_ID, x = x, z = z, yaw = 0 })
		check(type(placed) == "table" and placed.ok == true, "Decor.Place failed: " .. premiumCodeOf(placed))
		local placementId = placed.data.placementId :: string
		local stats = call("decorStats", { userId = R.userId })
		check(
			type(stats) == "table" and stats.extraStoppingPercent == PREMIUM_PERCENT,
			"extraStoppingPercent "
				.. tostring(type(stats) == "table" and stats.extraStoppingPercent or stats)
				.. ", expected "
				.. PREMIUM_PERCENT
		)

		-- (4) prompted once now that its ID exists (CM2-DECORECON-ID).
		local promptsBefore = call("shopPrompts", nil)
		local response = invoke("shopAction", {
			userId = R.userId,
			action = "Shop.Prompt",
			payload = { productKey = PREMIUM_ID },
		})
		check(
			type(response) == "table" and response.ok == true,
			"Shop.Prompt " .. PREMIUM_ID .. " returned " .. premiumCodeOf(response)
		)
		check(call("shopPrompts", nil) == promptsBefore + 1, "expected one purchase prompt for " .. PREMIUM_ID)

		-- (5) kept after flush and rejoin.
		call("flush", nil)
		rejoin(R.userId)
		local rejoined = snap(R.userId)
		local kept = false
		for _, entry in ipairs(rejoined.decorPlacements or {}) do
			if entry.id == placementId and entry.itemId == PREMIUM_ID then
				kept = true
			end
		end
		check(kept, placementId .. " not placed after the rejoin")
		check(
			rejoined.purchases.owned[PREMIUM_ID] == ownedBefore + 1,
			"owned." .. PREMIUM_ID .. " " .. tostring(rejoined.purchases.owned[PREMIUM_ID]) .. " after the rejoin"
		)
		return string.format("premium decor granted once, placed, +%d %%, prompted once", PREMIUM_PERCENT)
	end

	-- Step 52: Golden Till and Cash Rush multiply S's sale cash; Hot Cider Round rests the
	-- Cashier; Express Sleigh delivers at once.
	local function perksStep(): string
		call("pauseCustomers", true)
		call("shopClearBoosts", nil)
		clearOrders()
		local data = orderTrees(S.userId, 2)
		advance(DELIVERY_WAIT)
		awaitDelivery(S.userId, data.orderId)
		placeOne(S.userId, data.bay)
		placeOne(S.userId, data.bay)
		call("shopPasses", { userId = S.userId, passes = { PassCashX2 = true } })
		local boost = receipt(S.userId, "BoostCashX2", purchaseId("52a"), 10)
		check(boost == "PurchaseGranted", "Cash Rush receipt returned " .. tostring(boost))
		local boosted = snap(S.userId).purchases.boosts.CashX2
		check(boosted >= 1795 and boosted <= 1800, "boosts.CashX2 " .. tostring(boosted) .. ", expected 1795-1800")
		local price = Economy.priceForSize(snap(S.userId).mediumPrices[SPECIES], SIZE)
		local before = snap(S.userId)
		visit(S.userId, 8)
		local both = snap(S.userId).cash - before.cash
		check(both == 4 * price, string.format("pass + boost sale paid %d, expected %d", both, 4 * price))
		call("shopPasses", { userId = S.userId, passes = {} })
		local middle = snap(S.userId)
		visit(S.userId, 8)
		local boostOnly = snap(S.userId).cash - middle.cash
		check(boostOnly == 2 * price, string.format("boost-only sale paid %d, expected %d", boostOnly, 2 * price))
		call("shopClearBoosts", nil)
		check(snap(S.userId).purchases.boosts.CashX2 == 0, "Cash Rush time left after shopClearBoosts")

		call("setStaff", { employeeId = "Cashier", count = 1 })
		check(
			poll(function()
				return cashierEntry() ~= nil
			end, 10),
			"S's Cashier did not appear within 10 s"
		)
		call("setStaffEnergy", { employeeId = "Cashier", energy = 21 })
		local rested = receipt(S.userId, "BoostRested", purchaseId("52b"), 5)
		check(rested == "PurchaseGranted", "Hot Cider Round receipt returned " .. tostring(rested))
		check(
			poll(function()
				local entry = cashierEntry()
				return entry ~= nil and entry.energy >= 99
			end, RESTED_SECONDS),
			"Cashier energy below 99 within 3 s of Hot Cider Round"
		)
		call("setStaff", { employeeId = "Cashier", count = 0 })

		call("shopPasses", { userId = S.userId, passes = { PassInstantDelivery = true } })
		local response = act(S.userId, "Supplier.PlaceOrder", { speciesId = SPECIES, sizeId = "Small", quantity = 1 })
		check(
			type(response) == "table" and response.ok == true,
			"Supplier.PlaceOrder Small failed: "
				.. tostring(type(response) == "table" and response.errorCode or response)
		)
		local bay = response.data.bay
		local landed = poll(function()
			local bays = snap(S.userId).bays
			local entry = bays[bay]
			return type(entry) == "table" and (entry.counts.Small or 0) >= 1
		end, INSTANT_SECONDS)
		call("shopPasses", { userId = S.userId, passes = {} })
		check(landed, "Express Sleigh order not in bay " .. tostring(bay) .. " within 3 s")
		actOk(S.userId, "Supplier.SellBack", { speciesId = SPECIES, sizeId = "Small", quantity = 1 })
		local emptied = poll(function()
			local entry = snap(S.userId).bays[bay]
			return type(entry) == "table" and entry.total == 0 and entry.arriving == 0
		end, 3)
		check(emptied, "bay " .. tostring(bay) .. " not empty after the sell-back")
		clearOrders()
		return string.format(
			"x4 sale %d, x2 sale %d (price %d), Cashier rested, express delivery in bay %d, sold back",
			both,
			boostOnly,
			price,
			bay
		)
	end

	-- Step 53: a product with an ID that is ready is Buy or Owned, every other one ComingSoon (none since
	-- CM2-ROBUXID part B; no product with an ID is prompted, that would open a real purchase dialog); an
	-- unknown product and an absent buyer are refused.
	local function guardStep(): string
		local promptsBefore = call("shopPrompts", nil)
		local catalog = call("shopAction", { userId = R.userId, action = "Shop.Catalog", payload = {} })
		check(type(catalog) == "table" and #catalog.products == 28, "catalog does not list 28 products")
		local live, soon = 0, 0
		for _, entry in catalog.products do
			local product = ShopConfig.byKey(entry.key)
			check(product ~= nil, entry.key .. " is not in ShopConfig")
			if product.id > 0 and product.ready then
				check(
					entry.state == "Buy" or entry.state == "Owned",
					entry.key .. " is " .. tostring(entry.state) .. ", expected Buy or Owned"
				)
				live += 1
			else
				check(
					entry.state == "ComingSoon",
					entry.key .. " is " .. tostring(entry.state) .. ", expected ComingSoon"
				)
				soon += 1
			end
		end
		check(live == 28 and soon == 0, string.format("%d live and %d ComingSoon, expected 28 and 0", live, soon))
		local function promptCode(productKey: string): string?
			local response = invoke("shopAction", {
				userId = R.userId,
				action = "Shop.Prompt",
				payload = { productKey = productKey },
			})
			return if type(response) == "table" then response.errorCode else tostring(response)
		end
		local unknown = promptCode("Nope")
		check(unknown == "UnknownProduct", "Shop.Prompt Nope returned " .. tostring(unknown))
		local started = os.clock()
		local absent = receipt(NO_PLAYER_USER_ID, "CashPinecone", purchaseId("53"), 29)
		check(absent == "NotProcessedYet", "receipt for an absent buyer returned " .. tostring(absent))
		check(os.clock() - started < 2, "receipt for an absent buyer waited")
		local prompts = call("shopPrompts", nil) - promptsBefore
		check(prompts == 0, prompts .. " purchase prompt(s) shown, expected 0")
		return "28 live (Buy/Owned), 0 ComingSoon, prompts refused, absent buyer NotProcessedYet, 0 prompts"
	end

	-- Step 102 (CM2-VIP): the VIP guest waits, is paid through a simulated receipt and buys at 10x.
	local VIP_SHOW_SECONDS = 30
	local VIP_PAID_SECONDS = 5
	local VIP_BUY_SECONDS = 90
	local VIP_LEAVE_SECONDS = 62
	local VIP_GONE_SECONDS = 40 -- CM2-VIPDISMISS: (d)'s visit drives off before (e)
	local VIP_DISMISS_SECONDS = 3

	local function rCustomers(): { Model }
		local plot = ctx.plotFolder(R.plotId)
		local folder = plot and plot:FindFirstChild("Customers")
		local list: { Model } = {}
		if folder ~= nil then
			for _, child in folder:GetChildren() do
				if child:IsA("Model") then
					table.insert(list, child)
				end
			end
		end
		return list
	end

	local function vipAvatar(visitId: string): Model?
		for _, model in rCustomers() do
			if model:GetAttribute("NpcVisitId") == visitId then
				return model
			end
		end
		return nil
	end

	local function vipAvatarCount(): number
		local count = 0
		for _, model in rCustomers() do
			if model:GetAttribute("VipGuest") == true then
				count += 1
			end
		end
		return count
	end

	local function vipState(): any
		return call("vipState", { userId = R.userId })
	end

	local function npcVisitOf(visitId: string): any
		return ctx.findNpc(ctx.npcSnapshot(), visitId)
	end

	-- One displayed Medium Douglas Fir on R's lot (step 86 pattern).
	local function placeTree()
		local bay = ctx.bayWith(R.userId, 1)
		if bay == nil then
			local data = orderTrees(R.userId, 1)
			advance(DELIVERY_WAIT)
			awaitDelivery(R.userId, data.orderId)
			bay = ctx.bayWith(R.userId, 1)
		end
		check(bay ~= nil, "no bay with a Medium Douglas Fir")
		placeOne(R.userId, bay :: number)
	end

	local function orderRow(orderNumber: any): any
		local summary = invoke("customerOrders", R.userId)
		check(type(summary) == "table" and type(summary.orders) == "table", "customerOrders returned no summary")
		for _, entry in summary.orders do
			if entry.orderNumber == orderNumber then
				return entry
			end
		end
		return nil
	end

	local function vipStep(): string
		-- (0) Tutorial done, P from one normal sale.
		local tutorial = snap(R.userId).tutorial
		if type(tutorial) ~= "table" or tutorial.step ~= "Done" then
			ctx.actOk(R.userId, "Tutorial.Skip", {})
		end
		call("trafficMode", { mode = "direct" })
		placeTree()
		local calmBefore = snap(R.userId).cash
		local calmOrder = visit(R.userId, 8)
		local calmDelta = snap(R.userId).cash - calmBefore
		local calmRow = orderRow(calmOrder)
		check(calmRow ~= nil and type(calmRow.salePrice) == "number", "no order row for #" .. tostring(calmOrder))
		local P = calmDelta / calmRow.salePrice
		check(P >= 1 and P == math.floor(P), string.format("normal sale paid x%s", tostring(P)))

		-- (a) An unpaid VIP waits at the entrance with his prompt.
		placeTree()
		local spawnedAt = os.clock()
		local visitId = call("vipSpawn", { userId = R.userId, paid = false }).visitId
		check(type(visitId) == "string", "vipSpawn returned no visitId")
		local shown = poll(function()
			local avatar = vipAvatar(visitId)
			local root = avatar and avatar:FindFirstChild("HumanoidRootPart")
			local head = avatar and avatar:FindFirstChild("Head")
			return avatar ~= nil
				and avatar:GetAttribute("VipGuest") == true
				and root ~= nil
				and root:FindFirstChild("VipPrompt") ~= nil
				and head ~= nil
				and head:FindFirstChild("VipBadge") ~= nil
		end, VIP_SHOW_SECONDS)
		check(shown, "no VIP avatar with VipGuest, VipPrompt and VipBadge within 30 s")
		local walk = os.clock() - spawnedAt
		local seq = string.match(visitId, "^visit:(%d+)$")
		local plot = ctx.plotFolder(R.plotId)
		local orders = plot and plot:FindFirstChild("CustomerOrders")
		local car = orders and orders:FindFirstChild("VisitCar_" .. tostring(seq))
		check(car ~= nil and car:IsA("Model"), "no VisitCar_" .. tostring(seq) .. " for the VIP")
		check(car:GetAttribute("VehicleKind") == "Car", "the VIP car's VehicleKind is not Car")
		local art = tostring(car:GetAttribute("VehicleArtMode"))
		local waiting = vipState()
		check(waiting.promptable == true, "vipState: the waiting VIP is not promptable")
		check(waiting.pending == 0, "vipState: pending " .. tostring(waiting.pending) .. " before the grant")

		-- (b) The receipt pays the waiting VIP; he buys at 10x.
		local id = string.format("studio-vip-%d", call("clock", nil))
		local before = snap(R.userId).cash
		local granted = call("vipGrant", { userId = R.userId, purchaseId = id })
		check(granted == "PurchaseGranted", "vipGrant returned " .. tostring(granted))
		check(
			poll(function()
				local state = vipState()
				return (state.pending == 0 or state.pending == 1)
					and state.active ~= nil
					and state.active.visitId == visitId
					and state.active.kind == "Paid"
			end, VIP_PAID_SECONDS),
			"the waiting VIP did not become the active Paid VIP within 5 s"
		)
		local maxVips = 0
		local sold = poll(function()
			maxVips = math.max(maxVips, vipAvatarCount())
			local entry = npcVisitOf(visitId)
			if entry ~= nil and entry.state == "CheckingOut" then
				ctx.serveCounter()
			end
			entry = npcVisitOf(visitId)
			return entry ~= nil
				and entry.sold == true
				and entry.orderNumber ~= nil
				and orderRow(entry.orderNumber) ~= nil
		end, VIP_BUY_SECONDS)
		check(sold, "the paid VIP did not buy within 90 s")
		local row = orderRow(npcVisitOf(visitId).orderNumber)
		local delta = snap(R.userId).cash - before
		check(
			delta == 10 * row.salePrice * P,
			string.format("VIP sale cash +%d, expected %d", delta, 10 * row.salePrice * P)
		)
		check(vipState().pending == 0, "pending not 0 after the VIP sale")
		check(maxVips <= 1, string.format("%d VIP avatars at once, expected 1", maxVips))

		-- (c) The same receipt again grants nothing.
		local cashAfter = snap(R.userId).cash
		local again = call("vipGrant", { userId = R.userId, purchaseId = id })
		check(again == "PurchaseGranted", "replayed vipGrant returned " .. tostring(again))
		check(vipState().pending == 0, "pending not 0 after the replayed grant")
		task.wait(5)
		check(snap(R.userId).cash == cashAfter, "cash changed after the replayed grant")
		check(vipAvatarCount() <= 1, "a new VIP avatar appeared after the replayed grant")

		-- (d) An unpaid VIP walks out after WaitSeconds (60): checked after 62 s.
		ctx.releaseHeld() -- A1: (b)'s counter sale put the VIP tree in R's hands
		placeTree()
		local leaveCash = snap(R.userId).cash
		local leaveId = call("vipSpawn", { userId = R.userId, paid = false }).visitId
		-- The 60-s wait starts when he stands at the entrance (VipWaiting), after the drive and walk-in.
		check(
			poll(function()
				local entry = npcVisitOf(leaveId)
				return entry ~= nil and entry.state == "VipWaiting"
			end, VIP_SHOW_SECONDS),
			"the second VIP did not reach VipWaiting within 30 s"
		)
		task.wait(VIP_LEAVE_SECONDS)
		local left = npcVisitOf(leaveId)
		check(
			left == nil or left.state == "WalkingOut" or left.state == "Departing",
			"the unpaid VIP is still " .. tostring(left and left.state)
		)
		check(left == nil or left.sold ~= true, "the unpaid VIP bought a tree")
		check(snap(R.userId).cash == leaveCash, "cash changed while the unpaid VIP waited")
		check(vipState().pending == 0, "pending not 0 after the unpaid VIP")
		check(
			poll(function()
				return npcVisitOf(leaveId) == nil
			end, VIP_GONE_SECONDS),
			"the unpaid VIP was not gone within 40 s after walking out"
		)

		-- (e) CM2-VIPDISMISS: "Send away" walks the waiting unpaid VIP out at once.
		local placed = snap(R.userId).placementCount
		if type(placed) ~= "number" or placed < 1 then
			placeTree()
		end
		local dismissCash = snap(R.userId).cash
		local dismissId = call("vipSpawn", { userId = R.userId, paid = false }).visitId
		check(type(dismissId) == "string", "vipSpawn returned no visitId for (e)")
		check(
			poll(function()
				local entry = npcVisitOf(dismissId)
				return entry ~= nil and entry.state == "VipWaiting"
			end, VIP_SHOW_SECONDS),
			"the third VIP did not reach VipWaiting within 30 s"
		)
		-- CM2-HOTFIX1-B: one prompt (`VipPrompt`, PromptKind "VipGuest"), no `VipDismissPrompt`.
		local function prompts(): (boolean, boolean)
			local avatar = vipAvatar(dismissId)
			local root = avatar and avatar:FindFirstChild("HumanoidRootPart")
			local talk = root and root:FindFirstChild("VipPrompt")
			return talk ~= nil and talk:GetAttribute("PromptKind") == "VipGuest",
				root ~= nil and root:FindFirstChild("VipDismissPrompt") ~= nil
		end
		local hasPay, hasDismiss = prompts()
		check(hasPay and not hasDismiss, "the waiting VIP lacks VipPrompt (VipGuest) or still has VipDismissPrompt")
		local otherPlot = nil
		for _, plotId in ctx.GameConfig.PersonalPlotIds do
			if plotId ~= R.plotId then
				otherPlot = plotId
				break
			end
		end
		check(otherPlot ~= nil, "no other PersonalPlotIds entry")
		local function dismissRequest(plotId: string): any
			local request = {
				version = Protocol.VERSION,
				requestId = "pt102_" .. ctx.HttpService:GenerateGUID(false),
				action = "Vip.Dismiss",
				payload = { plotId = plotId },
			}
			return invoke("rawAction", { userId = R.userId, remote = "Business", request = request })
		end
		local function codeOf(response: any): string
			return tostring(if type(response) == "table" then response.errorCode else response)
		end
		local foreign = dismissRequest(otherPlot :: string)
		check(
			type(foreign) == "table" and foreign.ok == false and foreign.errorCode == "Forbidden",
			"Vip.Dismiss for another plot returned " .. codeOf(foreign)
		)
		local still = npcVisitOf(dismissId)
		check(still ~= nil and still.state == "VipWaiting", "the VIP left after the Forbidden Vip.Dismiss")
		local sent = dismissRequest(R.plotId)
		check(type(sent) == "table" and sent.ok == true, "Vip.Dismiss returned " .. codeOf(sent))
		check(
			poll(function()
				local entry = npcVisitOf(dismissId)
				local pay, dismiss = prompts()
				return (entry == nil or entry.state == "WalkingOut" or entry.state == "Departing")
					and not pay
					and not dismiss
			end, VIP_DISMISS_SECONDS),
			"the sent-away VIP was not walking out without VipPrompt within 3 s"
		)
		local twice = dismissRequest(R.plotId)
		check(
			type(twice) == "table" and twice.ok == false and twice.errorCode == "VipGone",
			"a second Vip.Dismiss returned " .. codeOf(twice)
		)
		local gone = npcVisitOf(dismissId)
		check(gone == nil or gone.sold ~= true, "the sent-away VIP bought a tree")
		check(snap(R.userId).cash == dismissCash, "cash changed while sending the VIP away")
		check(vipState().pending == 0, "pending not 0 after sending the VIP away")
		return string.format("x%d vip=%d art=%s walk=%.1f dismiss=ok", P, delta, art, walk)
	end

	-- Step 51r (CM2-RECEIPTCAP): receipts in a race each grant in full; a Cash Rush receipt over the
	-- save bound waits and is granted in full once there is room.
	local function raceStep(): string
		local function bothGranted(label: string, first: string, second: string)
			check(
				first == "PurchaseGranted" and second == "PurchaseGranted",
				string.format("%s receipts returned %s, %s", label, tostring(first), tostring(second))
			)
		end
		local function boost(): number
			return snap(R.userId).purchases.boosts.CashX2
		end

		-- (a) Two cash packs.
		local before = snap(R.userId)
		bothGranted(
			"CashPinecone",
			receipt(R.userId, "CashPinecone", purchaseId("51r-a1"), 19),
			receipt(R.userId, "CashPinecone", purchaseId("51r-a2"), 19)
		)
		local afterCash = snap(R.userId)
		check(
			afterCash.cash == before.cash + 2400,
			string.format("cash %d -> %d, expected +2400", before.cash, afterCash.cash)
		)

		-- (b) Two Starter Packs.
		bothGranted(
			"StarterPack",
			receipt(R.userId, "StarterPack", purchaseId("51r-b1"), 49),
			receipt(R.userId, "StarterPack", purchaseId("51r-b2"), 49)
		)
		local afterStarter = snap(R.userId)
		check(
			afterStarter.cash == afterCash.cash + 40000,
			string.format("cash %d -> %d, expected +40000", afterCash.cash, afterStarter.cash)
		)
		check(
			afterStarter.reputation == afterCash.reputation + 1500,
			string.format("reputation %d -> %d, expected +1500", afterCash.reputation, afterStarter.reputation)
		)

		-- (c) Cash Rush over the soft cap is granted in full and kept after a rejoin.
		call("shopSetBoost", { userId = R.userId, seconds = ShopConfig.BoostCapSeconds })
		local c1 = receipt(R.userId, "BoostCashX2", purchaseId("51r-c1"), 9)
		check(c1 == "PurchaseGranted", "Cash Rush receipt over the soft cap returned " .. tostring(c1))
		local over = boost()
		check(over >= 23390 and over <= 23400, "boosts.CashX2 " .. tostring(over) .. ", expected 23390-23400")
		rejoin(R.userId)
		local kept = boost()
		check(kept >= 23370, "boosts.CashX2 " .. tostring(kept) .. " after the rejoin, expected >= 23370")

		-- (d) Over the save bound the receipt waits, then grants in full once there is room.
		call("shopSetBoost", { userId = R.userId, seconds = 57000 })
		local c2Id = purchaseId("51r-c2")
		local c2 = receipt(R.userId, "BoostCashX2", c2Id, 9)
		check(c2 == "NotProcessedYet", "Cash Rush receipt over the save bound returned " .. tostring(c2))
		local waiting = snap(R.userId)
		local held = waiting.purchases.boosts.CashX2
		check(held >= 56990 and held <= 57000, "boosts.CashX2 " .. tostring(held) .. ", expected 56990-57000")
		check(table.find(waiting.purchases.receipts, c2Id) == nil, c2Id .. " is in the save's receipts")
		check(ledger(R.userId).pending[c2Id] ~= nil, c2Id .. " not pending in the ledger")
		call("shopSetBoost", { userId = R.userId, seconds = 0 })
		local retry = receipt(R.userId, "BoostCashX2", c2Id, 9)
		check(retry == "PurchaseGranted", "Cash Rush retry returned " .. tostring(retry))
		local granted = boost()
		check(granted >= 1790 and granted <= 1800, "boosts.CashX2 " .. tostring(granted) .. ", expected 1790-1800")
		check(inDone(ledger(R.userId), c2Id), c2Id .. " missing from the ledger's done list")

		-- (e) Two Hot Cider Rounds.
		bothGranted(
			"BoostRested",
			receipt(R.userId, "BoostRested", purchaseId("51r-e1"), 5),
			receipt(R.userId, "BoostRested", purchaseId("51r-e2"), 5)
		)

		-- (f) Cleanup.
		call("shopClearBoosts", nil)
		check(boost() == 0, "Cash Rush time left after shopClearBoosts")
		return string.format(
			"cash +2400, starter +40000/+1500, rush %d kept %d, waited %d then %d, rested x2",
			over,
			kept,
			held,
			granted
		)
	end

	-- Step 102r (CM2-RECEIPTCAP): a VIP receipt at PendingCap waits; with room it and a second one count.
	local function vipRaceStep(): string
		call("vipSetPending", { userId = R.userId, count = 20 })
		local id1 = purchaseId("102r-1")
		local full = call("vipGrant", { userId = R.userId, purchaseId = id1 })
		check(full == "NotProcessedYet", "VIP receipt at 20 pending returned " .. tostring(full))
		local held = vipState().pending
		check(held == 20, "pending " .. tostring(held) .. " after the refused VIP receipt, expected 20")
		call("vipSetPending", { userId = R.userId, count = 0 })
		local first = call("vipGrant", { userId = R.userId, purchaseId = id1 })
		check(first == "PurchaseGranted", "VIP retry returned " .. tostring(first))
		local one = vipState().pending
		check(one == 1, "pending " .. tostring(one) .. " after the retry, expected 1")
		local second = call("vipGrant", { userId = R.userId, purchaseId = purchaseId("102r-2") })
		check(second == "PurchaseGranted", "second VIP receipt returned " .. tostring(second))
		local two = vipState().pending
		check(two == 2, "pending " .. tostring(two) .. " after the second receipt, expected 2")
		return "waited at 20, then pending 1 and 2"
	end

	-- Step 51s (CM2-V2-SPT): a special tree receipt unlocks the species for R's save; it is ordered,
	-- placed and sold at its own price.
	local SPECIAL = "FrostcrownFir"
	local SPECIAL_KEY = "TreeFrostcrown"

	local function summaryOf(userId: number): any
		return actOk(userId, "Company.GetSummary", {})
	end

	local function hasSpecial(summary: any): boolean
		return type(summary.specials) == "table" and table.find(summary.specials, SPECIAL) ~= nil
	end

	local function pricingRow(summary: any): any
		for _, row in summary.pricing.species do
			if row.speciesId == SPECIAL then
				return row
			end
		end
		return nil
	end

	local function specialLines(): any
		return { lines = { { speciesId = SPECIAL, sizeId = "Medium", quantity = 1 } } }
	end

	local function specialStep(): string
		call("pauseCustomers", true)
		call("shopClearBoosts", nil)
		clearOrdersOf(R.userId, "R")

		-- (a) Without the unlock: no special in the summary, the order is refused.
		check(not hasSpecial(summaryOf(R.userId)), "summary specials list " .. SPECIAL .. " before the receipt")
		local cashBefore = snap(R.userId).cash
		local locked = act(R.userId, "Supplier.PlaceOrder", specialLines())
		local lockedCode = if type(locked) == "table" then locked.errorCode else tostring(locked)
		check(lockedCode == "SpecialLocked", "locked special order returned " .. tostring(lockedCode))
		check(snap(R.userId).cash == cashBefore, "cash changed on the refused special order")

		-- (c) The receipt unlocks the species once.
		local id = purchaseId("51s")
		local ledgerBefore = ledger(R.userId)
		local ownedBefore = snap(R.userId).purchases.owned[SPECIAL_KEY] or 0
		local first = receipt(R.userId, SPECIAL_KEY, id, 149)
		check(first == "PurchaseGranted", "special tree receipt returned " .. tostring(first))
		local ledgerAfter = ledger(R.userId)
		check(ledgerAfter.unlocks[SPECIAL_KEY] == true, SPECIAL_KEY .. " not unlocked in the ledger")
		check(inDone(ledgerAfter, id), id .. " missing from the ledger's done list")
		check(
			ledgerAfter.robuxSpent == ledgerBefore.robuxSpent + 149,
			string.format("robuxSpent %d -> %d, expected +149", ledgerBefore.robuxSpent, ledgerAfter.robuxSpent)
		)
		local unlocked = summaryOf(R.userId)
		check(
			type(unlocked.specials) == "table" and #unlocked.specials == 1 and unlocked.specials[1] == SPECIAL,
			"summary specials is not {" .. SPECIAL .. "}"
		)
		local row = pricingRow(unlocked)
		check(row ~= nil and row.typicalMedium == 1740, "pricing row typicalMedium is not 1740")
		local owned = snap(R.userId).purchases.owned[SPECIAL_KEY]
		check(owned == ownedBefore + 1, string.format("owned.%s %d -> %s", SPECIAL_KEY, ownedBefore, tostring(owned)))
		local again = receipt(R.userId, SPECIAL_KEY, id, 149)
		check(again == "PurchaseGranted", "replayed special tree receipt returned " .. tostring(again))
		check(ledger(R.userId).robuxSpent == ledgerAfter.robuxSpent, "robuxSpent changed on the replayed receipt")
		check(snap(R.userId).purchases.owned[SPECIAL_KEY] == owned, "owned changed on the replayed receipt")

		-- (d) Ordered, delivered, placed and sold at its own Medium price.
		local orderCash = snap(R.userId).cash
		local response = act(R.userId, "Supplier.PlaceOrder", specialLines())
		if type(response) == "table" and response.errorCode == "SupplierOutOfStock" then
			invoke("supplierRestock", R.userId)
			orderCash = snap(R.userId).cash
			response = act(R.userId, "Supplier.PlaceOrder", specialLines())
		end
		check(
			type(response) == "table" and response.ok == true,
			"special order failed: " .. tostring(type(response) == "table" and response.errorCode or response)
		)
		local ordered = snap(R.userId).cash
		check(ordered == orderCash - 80, string.format("cash %d -> %d, expected -80", orderCash, ordered))
		advance(DELIVERY_WAIT)
		awaitDelivery(R.userId, response.data.orderId)
		local bay = response.data.bay
		local slot = ctx.freeSlot(R.userId)
		check(slot ~= nil, "no free stocking slot for the special tree")
		local payload = ctx.stockPayload(bay, slot.x, slot.z, 1)
		payload.speciesId = SPECIAL
		payload.sizeId = "Medium"
		actOk(R.userId, "Stock.Place", payload)
		-- CM2-SPT-MERGE: every visit sells exactly one tree, and the special ranks like an exact match (V2-SPT R4),
		-- so it sells within as many visits as there are trees on the lot.
		local window = snap(R.userId).placementCount
		check(type(window) == "number" and window >= 1, "placementCount missing after placing the special tree")
		local price = Economy.priceForSize(snap(R.userId).mediumPrices[SPECIAL], "Medium")
		-- Amendment 1: the sale is found by its order row; R may carry a paid multiplier (step 102),
		-- so the cash delta only has to be a whole multiple of the sale price.
		local sold: any = nil
		local soldOn = 0
		local delta = 0
		for visitIndex = 1, window do
			local before = snap(R.userId).cash
			local orderNumber = visit(R.userId, 8)
			local saleRow = orderRow(orderNumber)
			if saleRow ~= nil and saleRow.speciesId == SPECIAL then
				sold = saleRow
				soldOn = visitIndex
				delta = snap(R.userId).cash - before
				break
			end
			clearOrdersOf(R.userId, "R")
		end
		check(sold ~= nil, string.format("%s not sold within %d visits (%d trees on the lot)", SPECIAL, window, window))
		check(sold.sizeId == "Medium", "special sale size " .. tostring(sold.sizeId) .. ", expected Medium")
		check(
			sold.salePrice == price,
			string.format("special salePrice %s, expected %d", tostring(sold.salePrice), price)
		)
		check(
			delta > 0 and delta % sold.salePrice == 0,
			string.format("special sale cash +%d is not a multiple of %d", delta, sold.salePrice)
		)
		clearOrdersOf(R.userId, "R")
		return string.format(
			"%s locked, granted once (+149), ordered -80, sold %d x%d on visit %d of %d",
			SPECIAL,
			sold.salePrice,
			delta // sold.salePrice,
			soldOn,
			window
		)
	end

	-- Step 51e (CM2-EVENTROBUX): the event tree unlock and the event decor pack, granted once and
	-- kept after a rejoin; the tree and the pack are live (CM2-ROBUXID part B).
	local EVENT_TREE_KEY = "EventTreeStarlight"
	local EVENT_SPECIES = "StarlightSpruce"
	local EVENT_PACK_KEY = "EventDecorPack"
	local CANDLE_IDS = { "CandleArch", "CandleLanternPost", "CandleWreathStand", "CandleMiniFir", "CandleStarSled" }

	local function hasEventSpecies(summary: any): boolean
		return type(summary.specials) == "table" and table.find(summary.specials, EVENT_SPECIES) ~= nil
	end

	local function crateOf(snapshot: any): { [string]: number }
		local counts = {}
		for _, id in CANDLE_IDS do
			counts[id] = (snapshot.decorInventory or {})[id] or 0
		end
		return counts
	end

	local function checkCrate(snapshot: any, expected: { [string]: number }, label: string)
		local counts = crateOf(snapshot)
		for _, id in CANDLE_IDS do
			check(
				counts[id] == expected[id],
				string.format("crate %s %d %s, expected %d", id, counts[id], label, expected[id])
			)
		end
	end

	local function eventStep(): string
		-- (a) The tree and the pack are listed as Buy and never prompted (a real purchase dialog);
		-- nothing is prompted.
		local promptsBefore = call("shopPrompts", nil)
		local catalog = call("shopAction", { userId = R.userId, action = "Shop.Catalog", payload = {} })
		local states: { [string]: string } = {}
		for _, entry in catalog.products do
			states[entry.key] = entry.state
		end
		for _, key in { EVENT_TREE_KEY, EVENT_PACK_KEY } do
			check(states[key] == "Buy", key .. " is " .. tostring(states[key]) .. ", expected Buy")
		end
		check(call("shopPrompts", nil) == promptsBefore, "a purchase prompt was shown for an event item")

		-- (b) The tree receipt unlocks the species once.
		local treeId = string.format("pt51e-t-%d", call("clock", nil))
		local ledgerBefore = ledger(R.userId)
		local first = receipt(R.userId, EVENT_TREE_KEY, treeId, 199)
		check(first == "PurchaseGranted", "event tree receipt returned " .. tostring(first))
		local ledgerAfter = ledger(R.userId)
		check(ledgerAfter.unlocks[EVENT_TREE_KEY] == true, EVENT_TREE_KEY .. " not unlocked in the ledger")
		check(
			ledgerAfter.robuxSpent == ledgerBefore.robuxSpent + 199,
			string.format("robuxSpent %d -> %d, expected +199", ledgerBefore.robuxSpent, ledgerAfter.robuxSpent)
		)
		local unlocked = summaryOf(R.userId)
		check(hasEventSpecies(unlocked), "summary specials lack " .. EVENT_SPECIES)
		local row = nil
		for _, entry in unlocked.pricing.species do
			if entry.speciesId == EVENT_SPECIES then
				row = entry
			end
		end
		check(row ~= nil and row.typicalMedium == 2090, "pricing row typicalMedium is not 2090")
		local again = receipt(R.userId, EVENT_TREE_KEY, treeId, 199)
		check(again == "PurchaseGranted", "replayed event tree receipt returned " .. tostring(again))
		check(ledger(R.userId).robuxSpent == ledgerAfter.robuxSpent, "robuxSpent changed on the replayed receipt")

		-- (c) The pack receipt adds 3 of each Candle decoration once.
		local packId = string.format("pt51e-p-%d", call("clock", nil))
		local before = snap(R.userId)
		local expected = crateOf(before)
		for _, id in CANDLE_IDS do
			expected[id] += 3
		end
		local ownedBefore = before.purchases.owned[EVENT_PACK_KEY] or 0
		local packFirst = receipt(R.userId, EVENT_PACK_KEY, packId, 29)
		check(packFirst == "PurchaseGranted", "event decor pack receipt returned " .. tostring(packFirst))
		local granted = snap(R.userId)
		checkCrate(granted, expected, "after the pack")
		local owned = granted.purchases.owned[EVENT_PACK_KEY]
		check(
			owned == ownedBefore + 1,
			string.format("owned.%s %d -> %s", EVENT_PACK_KEY, ownedBefore, tostring(owned))
		)
		check(granted.cash == before.cash, string.format("cash %d -> %d on a pack receipt", before.cash, granted.cash))
		local packAgain = receipt(R.userId, EVENT_PACK_KEY, packId, 29)
		check(packAgain == "PurchaseGranted", "replayed pack receipt returned " .. tostring(packAgain))
		checkCrate(snap(R.userId), expected, "after the replay")

		-- (d) Kept after a rejoin; the ledger reloads the unlock.
		rejoin(R.userId)
		local rejoined = snap(R.userId)
		checkCrate(rejoined, expected, "after the rejoin")
		check(rejoined.purchases.owned[EVENT_PACK_KEY] == owned, "owned changed after the rejoin")
		check(hasEventSpecies(summaryOf(R.userId)), "summary specials lack " .. EVENT_SPECIES .. " after the rejoin")
		return string.format(
			"%s Buy, unlocked once (+199, typical 2090), pack +3 x5 once, kept after rejoin",
			EVENT_TREE_KEY
		)
	end

	addStep("51", "SHOP_RECEIPT", { "02a" }, receiptStep)
	addStep("51c", "PREMIUM_DECOR", { "03" }, function(): string
		local ok, result = pcall(premiumStep)
		pcall(call, "decorClear", { userId = R.userId })
		pcall(call, "decorGate", { clear = true })
		if not ok then
			error(result, 0)
		end
		return result
	end)
	addStep("52", "SHOP_PERKS", { "03" }, perksStep)
	addStep("53", "SHOP_GUARD", { "02a" }, guardStep)
	addStep("51r", "SHOP_RECEIPT_RACE", { "02a" }, raceStep)
	addStep("51s", "SHOP_SPECIAL_TREE", { "03" }, function(): string
		-- shopUnlockReset at the start and at the end (also on failure), as step 102r's vipReset.
		local function unlockReset(): string?
			local called, response = pcall(invoke, "shopUnlockReset", { userId = R.userId, productKey = SPECIAL_KEY })
			if called and type(response) == "table" and response.ok == true then
				return nil
			end
			return "shopUnlockReset " .. tostring(if type(response) == "table" then response.errorCode else response)
		end
		local startError = unlockReset()
		check(startError == nil, tostring(startError))
		local ok, result = pcall(specialStep)
		local endError = unlockReset()
		pcall(call, "shopClearBoosts", nil)
		if not ok then
			error(result, 0)
		end
		check(endError == nil, tostring(endError))
		-- (e) After the reset the species is locked again.
		check(not hasSpecial(summaryOf(R.userId)), "summary specials still list " .. SPECIAL .. " after the reset")
		return result
	end)
	addStep("51e", "SHOP_EVENT_ITEMS", { "03" }, function(): string
		-- shopUnlockReset and decorClear at the start and at the end (also on failure), as step 51s.
		local function eventReset(): string?
			pcall(call, "decorClear", { userId = R.userId })
			local called, response =
				pcall(invoke, "shopUnlockReset", { userId = R.userId, productKey = EVENT_TREE_KEY })
			if called and type(response) == "table" and response.ok == true then
				return nil
			end
			return "shopUnlockReset " .. tostring(if type(response) == "table" then response.errorCode else response)
		end
		local startError = eventReset()
		check(startError == nil, tostring(startError))
		local ok, result = pcall(eventStep)
		local endError = eventReset()
		if not ok then
			error(result, 0)
		end
		check(endError == nil, tostring(endError))
		-- (e) After the reset the species is locked again.
		check(
			not hasEventSpecies(summaryOf(R.userId)),
			"summary specials still list " .. EVENT_SPECIES .. " after the reset"
		)
		return result
	end)
	addStep(
		"102",
		"VIP_GUEST",
		{ "03" },
		ctx.withNpcCleanup(function(): string
			-- Amendment 3: vipReset at the start and at the end (also on failure), before the npc reset.
			local function vipReset(): string?
				local called, response = pcall(invoke, "vipReset", { userId = R.userId })
				if called and type(response) == "table" and response.ok == true then
					return nil
				end
				return "vipReset " .. tostring(if type(response) == "table" then response.errorCode else response)
			end
			call("pauseCustomers", true)
			local startError = vipReset()
			check(startError == nil, tostring(startError))
			local ok, result = pcall(vipStep)
			local endError = vipReset()
			pcall(call, "pauseCustomers", true)
			if not ok then
				error(result, 0)
			end
			check(endError == nil, tostring(endError))
			return result
		end)
	)
	addStep(
		"102r",
		"VIP_RECEIPT_RACE",
		{ "03" },
		ctx.withNpcCleanup(function(): string
			-- vipReset at the start and at the end (also on failure), as step 102.
			local function vipReset(): string?
				local called, response = pcall(invoke, "vipReset", { userId = R.userId })
				if called and type(response) == "table" and response.ok == true then
					return nil
				end
				return "vipReset " .. tostring(if type(response) == "table" then response.errorCode else response)
			end
			local startError = vipReset()
			check(startError == nil, tostring(startError))
			local ok, result = pcall(vipRaceStep)
			local endError = vipReset()
			if not ok then
				error(result, 0)
			end
			check(endError == nil, tostring(endError))
			return result
		end)
	)
end
