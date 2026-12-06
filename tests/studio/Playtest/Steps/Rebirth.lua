--!strict
-- Playtest step 107 (full mode): rebirth (CM2-REBIRTH, docs/plans/CM2-REBIRTH.md "Playtest").
-- Installed last by RunPlaytest.execute (after Steps/Exploit; it uses ensureDouglas from Steps/Npc).
-- `107 REBIRTH` (needs 02a, 03) on its own save "Playtest Rb": (1) a fresh save: Rebirth.Confirm
-- {rebirths = 0} `NotEligible`. (1a) hook `saveTolerance {op = "inject"}` ok, ActiveSaveId back within
-- 10 s (Amendment 2). (2) `setProgression` HQ 4, lot 5, parking 4, cash 500000, reputation
-- 3000; a CashPinecone receipt granted; `shopClearBoosts`. (3) Confirm ok: rebirths 1, multiplier
-- 1.5, reloaded true; CompanyReady within 30 s; snapshot HQ 1, lot 0, cash 1284, count 1, reputation
-- 3000, the starter trees; plot HqLevel = LotArt.hqLevel(1). (3a) a second CashPinecone receipt:
-- cash 2484, paidCash 1200. (3b) hook `read`: held decor.StudioFutureDecor 3, boosts.StudioFutureBoost
-- 60, no placedDecor, trees or supplierOrders, else FAIL "held after rebirth: <key>" (A7). (4) the same request ID `DuplicateRequest`, a new one {0} `StaleRebirth`,
-- count 1. (5) after `resetCustomers`, `shopClearBoosts`, storm calm; exactly one sale each: a
-- sale pays salePrice + floor(salePrice x 0.5); with Cash Rush salePrice + floor(salePrice x 2). (6) after `rejoin`: count 1, summary multiplier 1.5. (8) always: Playtest A
-- again, "Playtest Rb" deleted. Every Confirm first moves the business clock 61 s on, clear of the
-- 2 per 60 s limit. Step 7 (the Land card and the confirm window on a phone-size screen) is done
-- by hand from screenshots.
return function(ctx: any)
	local GameConfig = ctx.GameConfig
	local HttpService = ctx.HttpService
	local R = ctx.R
	local ReplicatedStorage = ctx.ReplicatedStorage
	local SIZE = ctx.SIZE
	local SPECIES = ctx.SPECIES
	local act = ctx.act
	local addStep = ctx.addStep
	local advance = ctx.advance
	local call = ctx.call
	local check = ctx.check
	local deleteLeftover = ctx.deleteLeftover
	local invoke = ctx.invoke
	local playSave = ctx.playSave
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local priceToSell = ctx.priceToSell
	local realPlayer = ctx.realPlayer
	local rejoin = ctx.rejoin
	local saveActOk = ctx.saveActOk
	local snap = ctx.snap
	local visit = ctx.visit

	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local Economy = require(Shared:WaitForChild("Economy")) :: any
	local LotArt = require(Shared:WaitForChild("LotArt")) :: any
	local ShopConfig = require(Shared:WaitForChild("ShopConfig")) :: any

	local SAVE_RB = "Playtest Rb"
	local LIMIT_GAP = GameConfig.Rebirth.RateLimit.window + 1
	local READY_SECONDS = 30
	local BACK_SECONDS = 10
	local STARTER = GameConfig.Onboarding.StarterTrees

	local function codeOf(response: any): string
		return tostring(type(response) == "table" and response.errorCode or response)
	end

	local function newId(): string
		return "rebirth_" .. HttpService:GenerateGUID(false)
	end

	local function confirm(rebirths: number, requestId: string): any
		advance(LIMIT_GAP)
		return act(R.userId, "Rebirth.Confirm", { rebirths = rebirths }, requestId)
	end

	local function receipt(purchaseId: string): string
		return call(
			"shopReceipt",
			{ userId = R.userId, productKey = "CashPinecone", purchaseId = purchaseId, robux = 19 }
		)
	end

	local function summaryRebirth(): any
		local response = act(R.userId, "Company.GetSummary", {})
		check(type(response) == "table" and response.ok == true, "Company.GetSummary failed: " .. codeOf(response))
		return response.data.rebirth
	end

	-- One sale by visit profile 8; returns the cash it paid, the sale price of a Medium Douglas Fir
	-- and a diagnostic (sales delta, Cash Rush seconds, the order's storm multiplier). FAIL when the
	-- visit was not exactly one sale.
	local function sale(): (number, number, string)
		ctx.ensureDouglas(1)
		local before = snap(R.userId)
		local salesBefore = before.sales
		local price = Economy.priceForSize(before.mediumPrices[SPECIES], SIZE)
		local orderNumber = visit(R.userId, 8)
		local after = snap(R.userId)
		local summary = invoke("customerOrders", R.userId)
		local row = nil
		if type(summary) == "table" and type(summary.orders) == "table" then
			for _, entry in summary.orders do
				if entry.orderNumber == orderNumber then
					row = entry
				end
			end
		end
		local info = string.format(
			"sales +%d, CashX2 %s, storm x%s",
			after.sales - salesBefore,
			tostring(after.purchases.boosts.CashX2),
			tostring(row and row.stormMultiplier)
		)
		check(after.sales - salesBefore == 1, "extra sale during the rebirth sale: " .. info)
		return after.cash - before.cash, price, info
	end

	local function rebirthFlow(): string
		-- 1. A fresh save is not eligible.
		deleteLeftover(SAVE_RB)
		local saveId = saveActOk("Save.Create", { name = SAVE_RB }).saveId
		playSave(saveId)
		local early = confirm(0, newId())
		check(codeOf(early) == "NotEligible", "fresh save: " .. codeOf(early))

		-- 1a. Ids of a newer build held in the save (Amendment 2).
		call("saveTolerance", { userId = R.userId, op = "inject" })
		check(
			poll(function()
				return realPlayer():GetAttribute("ActiveSaveId") == saveId
			end, BACK_SECONDS),
			"ActiveSaveId not back within 10 s after inject"
		)

		-- 2. HQ 4 with paid cash on hand.
		call("setProgression", {
			userId = R.userId,
			hqLevel = 4,
			lotExpansion = 5,
			parkingTier = 4,
			cash = 500000,
			reputation = 3000,
		})
		local paid = receipt(string.format("studio-rb-%d", call("clock", nil)))
		check(paid == "PurchaseGranted", "CashPinecone receipt returned " .. tostring(paid))
		call("shopClearBoosts", nil)

		-- 3. The rebirth resets the market and reloads the save.
		local idA = newId()
		local done = confirm(0, idA)
		check(type(done) == "table" and done.ok == true, "Rebirth.Confirm failed: " .. codeOf(done))
		check(done.data.rebirths == 1, "rebirths " .. tostring(done.data.rebirths))
		check(done.data.multiplier == 1.5, "multiplier " .. tostring(done.data.multiplier))
		check(done.data.reloaded == true, "reloaded " .. tostring(done.data.reloaded))
		check(
			poll(function()
				return realPlayer():GetAttribute("CompanyReady") == true
			end, READY_SECONDS),
			"CompanyReady not back within 30 s"
		)
		R.plotId = realPlayer():GetAttribute("PlotId")
		local after = snap(R.userId)
		check(after.progression.hqLevel == 1, "hqLevel " .. tostring(after.progression.hqLevel))
		check(after.progression.lotExpansion == 0, "lotExpansion " .. tostring(after.progression.lotExpansion))
		check(after.cash == GameConfig.StartingCash + 1200, "cash " .. tostring(after.cash) .. ", expected 1284")
		check(after.rebirth.count == 1, "rebirth.count " .. tostring(after.rebirth.count))
		check(after.reputation == 3000, "reputation " .. tostring(after.reputation))
		check(after.storedTotal == STARTER.count, "stored trees " .. tostring(after.storedTotal))
		local plot = plotFolder(R.plotId)
		check(plot ~= nil, "no plot after the reload")
		check(
			plot:GetAttribute("HqLevel") == LotArt.hqLevel(1),
			"plot HqLevel " .. tostring(plot:GetAttribute("HqLevel"))
		)

		-- 3a. A receipt after the rebirth counts as paid cash again.
		local second = receipt(string.format("studio-rb2-%d", call("clock", nil)))
		check(second == "PurchaseGranted", "second CashPinecone receipt returned " .. tostring(second))
		local paidAfter = snap(R.userId)
		check(paidAfter.cash == 2484, "cash " .. tostring(paidAfter.cash) .. " after the receipt, expected 2484")
		check(paidAfter.rebirth.paidCash == 1200, "paidCash " .. tostring(paidAfter.rebirth.paidCash))

		-- 3b. The rebirth kept the paid held parts and dropped the reset ones (A7).
		local stored = call("saveTolerance", { userId = R.userId, op = "read" })
		local held = if type(stored) == "table" and type(stored.held) == "table" then stored.held else {}
		local heldDecor = if type(held.decor) == "table" then held.decor else {}
		local heldBoosts = if type(held.boosts) == "table" then held.boosts else {}
		local heldChecks = {
			{ "decor", heldDecor.StudioFutureDecor == 3 },
			{ "boosts", heldBoosts.StudioFutureBoost == 60 },
			{ "placedDecor", held.placedDecor == nil },
			{ "trees", held.trees == nil },
			{ "supplierOrders", held.supplierOrders == nil },
		}
		for _, entry in heldChecks do
			check(entry[2], "held after rebirth: " .. entry[1])
		end

		-- 4. Replay and stale requests change nothing.
		local replay = confirm(0, idA)
		check(codeOf(replay) == "DuplicateRequest", "replay: " .. codeOf(replay))
		local stale = confirm(0, newId())
		check(codeOf(stale) == "StaleRebirth", "stale: " .. codeOf(stale))
		check(snap(R.userId).rebirth.count == 1, "count moved on a refused confirm")

		-- 5. Sales pay the rebirth bonus, and with Cash Rush on top.
		call("setProgression", { userId = R.userId, parkingTier = 4 })
		ctx.phase("5 clean slate")
		ctx.resetCustomers()
		call("shopClearBoosts", nil)
		call("stormNow", { mode = "calm" })
		priceToSell(R.userId)
		check(snap(R.userId).purchases.boosts.CashX2 == 0, "Cash Rush live before the rebirth sale")
		local paidOnce, price, info = sale()
		local expected = price + math.floor(price * 0.5)
		check(
			paidOnce == expected,
			string.format("rebirth sale paid %d, expected %d", paidOnce, expected) .. " (" .. info .. ")"
		)
		call("shopSetBoost", { userId = R.userId, seconds = ShopConfig.BoostCapSeconds })
		local paidBoost, boostPrice, boostInfo = sale()
		local expectedBoost = boostPrice + math.floor(boostPrice * 2)
		check(
			paidBoost == expectedBoost,
			string.format("rebirth + Cash Rush sale paid %d, expected %d", paidBoost, expectedBoost)
				.. " ("
				.. boostInfo
				.. ")"
		)
		call("shopClearBoosts", nil)

		-- 6. The rebirth survives a rejoin.
		call("flush", nil)
		rejoin(R.userId)
		check(snap(R.userId).rebirth.count == 1, "count after rejoin " .. tostring(snap(R.userId).rebirth.count))
		local view = summaryRebirth()
		check(
			type(view) == "table" and view.multiplier == 1.5,
			"summary multiplier " .. tostring(view and view.multiplier)
		)
		return string.format(
			"rebirth 1: cash 1284, paid cash kept, sale +%d (x1.5), +%d with Cash Rush",
			paidOnce,
			paidBoost
		)
	end

	addStep("107", "REBIRTH", { "02a", "03" }, function()
		local paused = call("customersPaused") == true
		call("pauseCustomers", true)
		call("stormNow", { mode = "calm" })
		local ok, detail = pcall(rebirthFlow)
		call("stormNow", { mode = "auto" })
		call("shopClearBoosts", nil)
		call("pauseCustomers", paused)
		playSave(ctx.saveA)
		deleteLeftover(SAVE_RB)
		if not ok then
			error(detail, 0)
		end
		return detail
	end)
end
