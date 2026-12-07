--!strict
-- Playtest step 117 (full mode): VIP Night (CM2-EVENTVIP, docs/plans/CM2-EVENTVIP.md "Playtest").
-- Installed by RunPlaytest.execute after Steps/BoostHud. The event clock is moved by the hook's
-- `eventVip` (EventVipClock test offset); the multiplier is decided on the server inside the company section.
-- `117 EVENT_VIP` (needs 03; R = the real player): (1) tutorial Done, `stormNow {calm}`, `eventVip {clear}`,
-- `vipReset`, `trafficMode {direct}`; a placed Medium Douglas Fir, `visit(R, 8)` -> P = delta / salePrice.
-- (2) `eventVip {active}`: phase Active, multiplier 3; within 3 s ReplicatedStorage EventVipPhase "Active"
-- and EventVipTarget - GetServerTimeNow() in 17990..18000. (3) A placed tree, `visit(R, 8)`: cash delta
-- 3 x salePrice x P, `vipState().pending` unchanged at 0. (4) `vipSpawn {paid = false}`: within 40 s his npc
-- row is gone or WalkingOut/Departing; `vipState().promptable` never true while polled. (5) `eventVip
-- {announce}`: EventVipPhase "Announce", target - now in 590..600. (6) `eventVip {clear}`: attributes nil;
-- a placed tree, `visit(R, 8)` -> delta salePrice x P. (7) Cleanup, also on failure: `eventVip {clear}`,
-- `vipReset`, `stormNow {auto}`, then withNpcCleanup expires the open orders (CM2-LEAK22).
-- Client checks (MCP or by eye) during (2)-(3): PlayerGui.EventVipUI.Banner visible, its text starts
-- "VIP Night!", the countdown falls each second, a walking customer shows the VIP look and sports car; at
-- 666x374 and >= 1280x720 no overlap with the pills, tiles and toast row; during a forced storm
-- (`stormNow {start}`) the VIP banner hides and returns after.
return function(ctx: any)
	local DELIVERY_WAIT = ctx.DELIVERY_WAIT
	local R = ctx.R
	local ReplicatedStorage = ctx.ReplicatedStorage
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

	local PUBLISH_WAIT = 3
	local LEAVE_WAIT = 40

	local function eventVip(mode: string): any
		local data = call("eventVip", { mode = mode })
		check(type(data) == "table", "eventVip " .. mode .. " returned no data")
		return data
	end

	local function vipState(): any
		return call("vipState", { userId = R.userId })
	end

	local function vipReset()
		call("vipReset", { userId = R.userId })
	end

	-- Seconds from now to the published EventVipTarget, or nil.
	local function targetLeft(): number?
		local target = ReplicatedStorage:GetAttribute("EventVipTarget")
		return if type(target) == "number" then target - workspace:GetServerTimeNow() else nil
	end

	local function published(phase: string, low: number, high: number): boolean
		return poll(function()
			local left = targetLeft()
			return ReplicatedStorage:GetAttribute("EventVipPhase") == phase
				and left ~= nil
				and left >= low
				and left <= high
		end, PUBLISH_WAIT)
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

	-- One forced sale of a placed tree: (cash delta, salePrice).
	local function sale(): (number, number)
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
		return delta, row.salePrice
	end

	local function eventStep(): string
		-- (1) Setup and P from one normal sale.
		local tutorial = snap(R.userId).tutorial
		if type(tutorial) ~= "table" or tutorial.step ~= "Done" then
			ctx.actOk(R.userId, "Tutorial.Skip", {})
		end
		call("stormNow", { mode = "calm" })
		eventVip("clear")
		vipReset()
		call("trafficMode", { mode = "direct" })
		local calmDelta, calmPrice = sale()
		local P = calmDelta / calmPrice
		check(P >= 1 and P == math.floor(P), string.format("normal sale paid x%s", tostring(P)))

		-- (2) The window opens: phase Active, x3, published within 3 s.
		local active = eventVip("active")
		check(active.phase == "Active", "eventVip active: phase " .. tostring(active.phase))
		check(active.multiplier == 3, "eventVip active: multiplier " .. tostring(active.multiplier))
		check(
			published("Active", 17990, 18000),
			string.format(
				"EventVipPhase %s, target - now %s; expected Active, 17990..18000",
				tostring(ReplicatedStorage:GetAttribute("EventVipPhase")),
				tostring(targetLeft())
			)
		)

		-- (3) A sale in the window pays 3x and uses no pending VIP.
		local pendingBefore = vipState().pending
		local eventDelta, eventPrice = sale()
		check(
			eventDelta == 3 * eventPrice * P,
			string.format("VIP Night sale cash +%d, expected %d", eventDelta, 3 * eventPrice * P)
		)
		local pendingAfter = vipState().pending
		check(
			pendingBefore == 0 and pendingAfter == 0,
			string.format("pending %s -> %s, expected 0 -> 0", tostring(pendingBefore), tostring(pendingAfter))
		)

		-- (4) An unpaid VIP offer is sent away and never promptable.
		local visitId = call("vipSpawn", { userId = R.userId, paid = false }).visitId
		check(type(visitId) == "string", "vipSpawn returned no visitId")
		local everPromptable = false
		local left = poll(function()
			if vipState().promptable == true then
				everPromptable = true
			end
			local entry = ctx.findNpc(ctx.npcSnapshot(), visitId)
			return entry == nil or entry.state == "WalkingOut" or entry.state == "Departing"
		end, LEAVE_WAIT)
		check(left, string.format("the VIP offer %s did not leave within %d s", visitId, LEAVE_WAIT))
		check(not everPromptable, "the VIP offer was promptable during VIP Night")

		-- (5) The announcement: phase Announce, 10 min to the start.
		local announce = eventVip("announce")
		check(announce.phase == "Announce", "eventVip announce: phase " .. tostring(announce.phase))
		check(
			published("Announce", 590, 600),
			string.format(
				"EventVipPhase %s, target - now %s; expected Announce, 590..600",
				tostring(ReplicatedStorage:GetAttribute("EventVipPhase")),
				tostring(targetLeft())
			)
		)

		-- (6) Cleared: no attributes, a normal sale.
		eventVip("clear")
		check(
			ReplicatedStorage:GetAttribute("EventVipPhase") == nil
				and ReplicatedStorage:GetAttribute("EventVipTarget") == nil,
			"EventVip attributes still set after clear"
		)
		local afterDelta, afterPrice = sale()
		check(
			afterDelta == afterPrice * P,
			string.format("sale after clear cash +%d, expected %d", afterDelta, afterPrice * P)
		)
		return string.format("x%d event=%d after=%d", P, eventDelta, afterDelta)
	end

	addStep(
		"117",
		"EVENT_VIP",
		{ "03" },
		ctx.withNpcCleanup(function(): string
			local ok, result = pcall(eventStep)
			-- (7) Cleanup, also on failure.
			pcall(call, "eventVip", { mode = "clear" })
			pcall(vipReset)
			pcall(call, "stormNow", { mode = "auto" })
			if not ok then
				error(result, 0)
			end
			return result
		end)
	)
end
