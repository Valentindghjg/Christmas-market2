--!strict
-- Playtest step 110 (full mode): Robux offers at the right moment (CM2-SHOPAPPEAL-a,
-- docs/plans/CM2-SHOPAPPEAL-a.md with Amendment 1). Installed by RunPlaytest.execute after Steps/Shop.
-- Drives R's offer session through the real OfferService: moments come from the server (staff energy,
-- a failed hire, the tutorial completion), the budget from Shop.OfferAsk through `shopAction`. Nothing is
-- prompted or charged; the one receipt is simulated (`shopReceipt`).
-- Step details:
-- `110 OFFER_MOMENTS` (needs 03; `offerReset R`, `shopClearBoosts` and tutorial Done first; the offer session,
-- R's passes, staff, cash, HQ level and tutorial are restored at the end, also on failure):
-- (1) `setStaff Cashier 1`, `setStaffEnergy Cashier 15` (re-applied while polling): within 12 s `offerSession R`
-- has `pending.Tired`; `Shop.OfferAsk {Tired}` is BoostRested (when R's own client asked first, the session
-- shows the offer shown and the moment consumed); at once `Shop.OfferAsk {Busy}` is OfferNoMoment or OfferBudget.
-- (2) `advanceClock 241`: Rotation is OfferBudget; `advanceClock 60`: Rotation is ok; `Shop.OfferAnswer
-- {Rotation, NotNow}`; `advanceClock 301`: Rotation is OfferMuted.
-- (3) `shopReceipt CashPinecone`; tutorial Order then Done gives `pending.Starter`; `Shop.OfferAsk {Starter}`
-- within 60 s is OfferAfterPurchase.
-- (4) `offerReset`, `shopPasses {PassCashX2}`: a full Rotation cycle (one `advanceClock 301` per ask) never names
-- PassCashX2.
-- (5) HQ 1, cash 0, no Cashier: `Employee.Hire Cashier` is InsufficientFunds and notes `pending.Shortfall`;
-- `Shop.OfferAsk {Shortfall}` is CashPinecone; `setProgression hqLevel 4`, `advanceClock 241`, a new failed hire,
-- `Shop.OfferAsk {Shortfall}` is `ShopView.bestValueKey` (CashMountain today); `hqLevel` back to 1.
-- Not covered here: "shopSetBoost at cap -> Busy pick nil" needs a Busy moment (a checkout queue of 6); the
-- headless tests cover the pick (OfferBudget_Test "pick fixed", MonetizationService_Test "offerable mirrors
-- prompt"). Real-click checks M1-M5 (desktop and phone 666x374) belong to the playtester.
return function(ctx: any)
	local R = ctx.R
	local ReplicatedStorage = ctx.ReplicatedStorage
	local act = ctx.act
	local addStep = ctx.addStep
	local advance = ctx.advance
	local call = ctx.call
	local check = ctx.check
	local invoke = ctx.invoke
	local poll = ctx.poll
	local snap = ctx.snap
	local ShopConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopConfig")) :: any
	local ShopView = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopView")) :: any

	local TIRED_ENERGY = 15
	local TIRED_WAIT = 12
	local STARTER_WAIT = 5

	local function session(): any
		return call("offerSession", { userId = R.userId })
	end

	local function offer(action: string, payload: any): any
		return invoke("shopAction", { userId = R.userId, action = action, payload = payload })
	end

	local function ask(trigger: string): any
		return offer("Shop.OfferAsk", { trigger = trigger })
	end

	local function codeOf(response: any): string
		if type(response) ~= "table" then
			return tostring(response)
		end
		if response.ok == true then
			return "ok:" .. tostring(type(response.data) == "table" and response.data.productKey or nil)
		end
		return tostring(response.errorCode)
	end

	local function keyOf(response: any): string?
		if type(response) == "table" and response.ok == true and type(response.data) == "table" then
			return response.data.productKey
		end
		return nil
	end

	-- (1) Tired staff is a moment; the offer is the Hot Cider Round; the budget holds the next back.
	local function tiredPart(): string
		call("setStaff", { userId = R.userId, employeeId = "Cashier", count = 1 })
		local noted = poll(function()
			invoke("setStaffEnergy", { userId = R.userId, employeeId = "Cashier", energy = TIRED_ENERGY })
			local pending = session().pending
			return type(pending) == "table" and pending.Tired ~= nil
		end, TIRED_WAIT)
		check(noted, "no Tired moment within " .. TIRED_WAIT .. " s")
		local response = ask("Tired")
		local key = keyOf(response)
		local clientTook = false
		if key == nil then
			-- R's own client may have asked for the pushed moment first; then the session shows the offer shown.
			local after = session()
			clientTook = codeOf(response) == "OfferBudget"
				and type(after.lastShownAt) == "number"
				and (type(after.pending) ~= "table" or after.pending.Tired == nil)
			check(clientTook, "Shop.OfferAsk Tired returned " .. codeOf(response))
		else
			check(key == "BoostRested", "Shop.OfferAsk Tired named " .. tostring(key))
		end
		local busy = codeOf(ask("Busy"))
		check(busy == "OfferNoMoment" or busy == "OfferBudget", "Shop.OfferAsk Busy right after returned " .. busy)
		return if clientTook then "Tired shown by the client" else "Tired -> BoostRested"
	end

	-- (2) The rotation waits 300 s after any offer; Not now mutes it for the session.
	local function rotationPart(): string
		advance(241)
		local early = codeOf(ask("Rotation"))
		check(early == "OfferBudget", "Rotation at +241 s returned " .. early)
		advance(60)
		local due = ask("Rotation")
		check(keyOf(due) ~= nil, "Rotation at +301 s returned " .. codeOf(due))
		local answered = offer("Shop.OfferAnswer", { trigger = "Rotation", answer = "NotNow" })
		check(type(answered) == "table" and answered.ok == true, "OfferAnswer NotNow returned " .. codeOf(answered))
		advance(301)
		local muted = codeOf(ask("Rotation"))
		check(muted == "OfferMuted", "Rotation after Not now returned " .. muted)
		return "Rotation 241 budget, 301 " .. tostring(keyOf(due)) .. ", muted"
	end

	-- (3) A purchase holds every offer back for 60 s, also the Starter Kit moment.
	local function starterPart(): string
		local id = string.format("pt110-%d", call("clock", nil))
		local decision =
			call("shopReceipt", { userId = R.userId, productKey = "CashPinecone", purchaseId = id, robux = 19 })
		check(decision == "PurchaseGranted", "CashPinecone receipt returned " .. tostring(decision))
		call("tutorialSet", { userId = R.userId, step = "Order" })
		call("tutorialSet", { userId = R.userId, step = "Done" })
		local noted = poll(function()
			local pending = session().pending
			return type(pending) == "table" and pending.Starter ~= nil
		end, STARTER_WAIT)
		check(noted, "no Starter moment after the tutorial completion")
		local starter = codeOf(ask("Starter"))
		check(starter == "OfferAfterPurchase", "Shop.OfferAsk Starter after a purchase returned " .. starter)
		return "Starter after purchase held"
	end

	-- (4) An owned pass is never offered.
	local function passPart(): string
		call("offerReset", { userId = R.userId })
		call("shopPasses", { userId = R.userId, passes = { PassCashX2 = true } })
		local seen: { [string]: boolean } = {}
		local asks = 0
		for _ = 1, #ShopConfig.Products + 1 do
			advance(301)
			local response = ask("Rotation")
			local key = keyOf(response)
			check(key ~= nil, "Rotation ask returned " .. codeOf(response))
			check(key ~= "PassCashX2", "an owned PassCashX2 was offered")
			asks += 1
			if seen[key :: string] then
				break
			end
			seen[key :: string] = true
		end
		return string.format("%d rotation asks, PassCashX2 never named", asks)
	end

	-- (5) Amendment 1: the Shortfall pack follows the HQ level.
	local function shortfallPart(): string
		call("offerReset", { userId = R.userId })
		call("setProgression", { userId = R.userId, hqLevel = 1, cash = 0 })
		call("setStaff", { userId = R.userId, employeeId = "Cashier", count = 0 })
		local function failHire()
			local hire = act(R.userId, "Employee.Hire", { employeeId = "Cashier" })
			check(codeOf(hire) == "InsufficientFunds", "Employee.Hire with cash 0 returned " .. codeOf(hire))
			local pending = session().pending
			check(type(pending) == "table" and pending.Shortfall ~= nil, "no Shortfall moment after the failed hire")
		end
		failHire()
		local low = keyOf(ask("Shortfall"))
		check(low == "CashPinecone", "Shortfall at HQ 1 named " .. tostring(low))
		call("setProgression", { userId = R.userId, hqLevel = 4 })
		advance(241)
		failHire()
		local best = ShopView.bestValueKey(ShopConfig.Products)
		local high = keyOf(ask("Shortfall"))
		check(high == best, string.format("Shortfall at HQ 4 named %s, expected %s", tostring(high), tostring(best)))
		return string.format("Shortfall HQ 1 %s, HQ 4 %s", tostring(low), tostring(high))
	end

	local function offerStep(): string
		local before = snap(R.userId)
		local beforeCash = before.cash
		local beforeHq = before.progression.hqLevel
		local beforeCashier = before.staff.Cashier or 0
		local beforeStep = before.tutorial and before.tutorial.step or "Done"
		call("offerReset", { userId = R.userId })
		call("shopClearBoosts", nil)
		call("tutorialSet", { userId = R.userId, step = "Done" })
		call("offerReset", { userId = R.userId })
		local ok, result = pcall(function(): string
			local parts = { tiredPart() }
			call("setStaff", { userId = R.userId, employeeId = "Cashier", count = beforeCashier })
			table.insert(parts, rotationPart())
			table.insert(parts, starterPart())
			table.insert(parts, passPart())
			table.insert(parts, shortfallPart())
			return table.concat(parts, "; ")
		end)
		-- Restore R: passes, staff, cash, HQ level, tutorial and a fresh offer session.
		pcall(call, "shopPasses", { userId = R.userId, passes = {} })
		pcall(call, "setStaff", { userId = R.userId, employeeId = "Cashier", count = beforeCashier })
		pcall(call, "setProgression", { userId = R.userId, cash = beforeCash, hqLevel = beforeHq })
		if type(beforeStep) == "string" then
			pcall(call, "tutorialSet", { userId = R.userId, step = beforeStep })
		end
		pcall(call, "offerReset", { userId = R.userId })
		if not ok then
			error(result, 0)
		end
		return result
	end

	addStep("110", "OFFER_MOMENTS", { "03" }, offerStep)
end
