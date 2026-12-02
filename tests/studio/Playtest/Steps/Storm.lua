--!strict
-- Playtest step 86 (full mode): the snowstorm sale multiplier (CM2-STORM, docs/plans/CM2-STORM.md).
-- Installed by RunPlaytest.execute after Steps/Events. The storm clock is moved by the hook's
-- `stormNow` (ReplicatedStorage StormTestOffset / StormTestCalm, Studio only); the multiplier is
-- decided on the server inside the company section.
-- Step details:
-- `86 STORM_SALE` (needs 03): before each sale one displayed Medium Douglas Fir is placed.
-- (a) mode calm, `visit` -> the order row from `customerOrders`; P = cashDelta / salePrice, the
-- row's stormMultiplier 1. (b) mode start (`active` true) -> sale: stormMultiplier 2, cash delta
-- salePrice x 2 x P. (c) mode end, poll <= 6 s until `active` false -> sale: stormMultiplier 1,
-- cash delta salePrice x P. (d) mode calm. PREFLIGHT sets calm (soak: start), CLEANUP auto.
return function(ctx: any)
	local DELIVERY_WAIT = ctx.DELIVERY_WAIT
	local R = ctx.R
	local addStep = ctx.addStep
	local advance = ctx.advance
	local awaitDelivery = ctx.awaitDelivery
	local bayWith = ctx.bayWith
	local call = ctx.call
	local check = ctx.check
	local invoke = ctx.invoke
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local poll = ctx.poll
	local snap = ctx.snap
	local visit = ctx.visit
	local withNpcCleanup = ctx.withNpcCleanup
	local Storm = require(ctx.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Storm"))

	local function stormNow(mode: string): any
		local data = call("stormNow", { mode = mode })
		check(type(data) == "table" and data.mode == mode, "stormNow " .. mode .. " did not apply")
		return data
	end

	-- One displayed Medium Douglas Fir on R's lot, ordered and delivered first when no bay has one.
	local function placeTree()
		local bay = bayWith(R.userId, 1)
		if bay == nil then
			local data = orderTrees(R.userId, 1)
			advance(DELIVERY_WAIT)
			awaitDelivery(R.userId, data.orderId)
			bay = bayWith(R.userId, 1)
		end
		check(bay ~= nil, "no bay with a Medium Douglas Fir")
		placeOne(R.userId, bay :: number)
	end

	-- One forced sale: (cash delta, order row).
	local function sale(): (number, any)
		placeTree()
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

	local function stormSale(): string
		-- (a) calm: the base multiplier P of R's paid perks.
		stormNow("calm")
		local calmDelta, calmRow = sale()
		check(calmRow.stormMultiplier == 1, "calm sale stormMultiplier " .. tostring(calmRow.stormMultiplier))
		local P = calmDelta / calmRow.salePrice
		check(P >= 1 and P == math.floor(P), string.format("calm sale paid x%s", tostring(P)))

		-- (b) storm: double.
		local started = stormNow("start")
		check(started.active == true, "stormNow start: storm not active")
		local stormDelta, stormRow = sale()
		check(stormRow.stormMultiplier == 2, "storm sale stormMultiplier " .. tostring(stormRow.stormMultiplier))
		check(
			stormDelta == stormRow.salePrice * 2 * P,
			string.format("storm sale cash +%d, expected %d", stormDelta, stormRow.salePrice * 2 * P)
		)

		-- (c) after the storm ends: once again.
		stormNow("end")
		local ended = poll(function()
			return Storm.phaseNow().active == false
		end, 6)
		check(ended, "storm still active 6 s after stormNow end")
		local afterDelta, afterRow = sale()
		check(afterRow.stormMultiplier == 1, "after-storm sale stormMultiplier " .. tostring(afterRow.stormMultiplier))
		check(
			afterDelta == afterRow.salePrice * P,
			string.format("after-storm sale cash +%d, expected %d", afterDelta, afterRow.salePrice * P)
		)
		return string.format("calm x%d, storm x%d, after end x%d", P, 2 * P, P)
	end

	addStep(
		"86",
		"STORM_SALE",
		{ "03" },
		withNpcCleanup(function(): string
			local ok, result = pcall(stormSale)
			-- (d) calm again for the rest of the run.
			pcall(call, "stormNow", { mode = "calm" })
			if not ok then
				error(result, 0)
			end
			return result
		end)
	)
end
