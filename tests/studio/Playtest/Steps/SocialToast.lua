--!strict
-- Playtest step 112 (full mode): the server-wide purchase toast and the buyer's celebration (CM2-SHOPAPPEAL-c,
-- docs/plans/CM2-SHOPAPPEAL-c.md). Installed by RunPlaytest.execute after Steps/ShopValue (step 111).
-- Reads the toast queue through `socialToastState`; `socialToastPreview` is the only Studio entry (display only,
-- same queue and gap, grants nothing). The Studio grant hooks (`shopReceipt`, `vipGrant`, `shopPasses`) never
-- announce. Nothing is prompted or charged; the one receipt is simulated.
-- Step details:
-- `112 SOCIAL_TOAST` (needs 03; R = the real player):
-- (1) `socialToastReset`; `decorClear`; `shopReceipt {R, DecorToyTrain, pt112-<clock>, 99}` is PurchaseGranted;
-- `socialToastState` announced 0, celebrated 0; `decorClear`.
-- (2) `socialToastPreview {R, CashPinecone}` and `{R, StarterPack}` are NotToasted; the state is unchanged.
-- (3) Preview DecorVillageExpress then TreeFrostcrown: announced 1, queued 1, celebrated 2; `advanceClock 20`;
-- within 3 s announced 2, queued 0.
-- (4) `advanceClock 20`; preview PassVip: announced 3 within 3 s.
-- (5) `socialToastReset`; `decorCrate` DecorToyTrain back to its count before (also on failure).
-- Real-click checks (playtester, two clients, desktop and phone 666x374): C1 `shopReceipt` then a preview of
-- DecorVillageExpress for A: both clients show "<A's name> got Village Express Train!" top-centre for about 4 s;
-- only A gets the card, the burst and the sound; C2 "Place it now" starts its placement; C3 TreeFrostcrown away
-- from the computer shows "Walk to your computer!", at the computer (`openmanager`) it opens the Tree Supplier;
-- C4 two previews: the second toast about 20 s later on both clients; C5 phone: nothing overlaps the rail, the
-- pills or the toast row.
return function(ctx: any)
	local R = ctx.R
	local addStep = ctx.addStep
	local advance = ctx.advance
	local call = ctx.call
	local check = ctx.check
	local poll = ctx.poll
	local snap = ctx.snap

	local GAP = 20
	local WAIT = 3

	-- R's DecorToyTrain crate count before the step's receipt, restored in the cleanup.
	local toyTrainBefore: number? = nil

	local function state(): any
		local value = call("socialToastState", {})
		check(type(value) == "table", "socialToastState returned " .. tostring(value))
		return value
	end

	local function expectState(label: string, announced: number, queued: number?, celebrated: number?)
		local value = state()
		check(
			value.announced == announced
				and (queued == nil or value.queued == queued)
				and (celebrated == nil or value.celebrated == celebrated),
			string.format(
				"%s: announced %s queued %s celebrated %s",
				label,
				tostring(value.announced),
				tostring(value.queued),
				tostring(value.celebrated)
			)
		)
	end

	local function preview(productKey: string): string
		return call("socialToastPreview", { userId = R.userId, productKey = productKey })
	end

	local function toastStep(): string
		-- (1) A Studio grant hook never announces.
		call("socialToastReset", {})
		call("decorClear", { userId = R.userId })
		toyTrainBefore = snap(R.userId).decorInventory.DecorToyTrain or 0
		local purchaseId = string.format("pt112-%d", call("clock", nil))
		local decision = call(
			"shopReceipt",
			{ userId = R.userId, productKey = "DecorToyTrain", purchaseId = purchaseId, robux = 99 }
		)
		check(decision == "PurchaseGranted", "shopReceipt DecorToyTrain returned " .. tostring(decision))
		expectState("after shopReceipt", 0, nil, 0)
		call("decorClear", { userId = R.userId })

		-- (2) Cash and the Starter Kit are never toasted.
		for _, key in { "CashPinecone", "StarterPack" } do
			local result = preview(key)
			check(result == "NotToasted", "preview " .. key .. " returned " .. tostring(result))
		end
		expectState("after excluded previews", 0, 0, 0)

		-- (3) Two at once: one toast now, the second after the gap.
		check(preview("DecorVillageExpress") == "Queued", "preview DecorVillageExpress not queued")
		check(preview("TreeFrostcrown") == "Queued", "preview TreeFrostcrown not queued")
		expectState("after two previews", 1, 1, 2)
		advance(GAP)
		check(
			poll(function()
				local value = state()
				return value.announced == 2 and value.queued == 0
			end, WAIT),
			"the second toast did not go out within " .. WAIT .. " s after the gap"
		)

		-- (4) A pass after the gap goes out at once.
		advance(GAP)
		check(preview("PassVip") == "Queued", "preview PassVip not queued")
		check(
			poll(function()
				return state().announced == 3
			end, WAIT),
			"the PassVip toast did not go out within " .. WAIT .. " s"
		)
		return "hook silent, cash and starter not toasted, gap 20 s held, pass toasted"
	end

	addStep("112", "SOCIAL_TOAST", { "03" }, function(): string
		local ok, result = pcall(toastStep)
		-- (5) Cleanup, also on failure.
		pcall(call, "socialToastReset", {})
		pcall(call, "decorClear", { userId = R.userId })
		if toyTrainBefore ~= nil then
			pcall(call, "decorCrate", { userId = R.userId, itemId = "DecorToyTrain", count = toyTrainBefore })
		end
		toyTrainBefore = nil
		if not ok then
			error(result, 0)
		end
		return result
	end)
end
