--!strict
-- Playtest steps 88 and 89 (full mode): the manual netting machine (CM2-NET1, docs/plans/CM2-NET1.md).
-- Installed by RunPlaytest.execute after Steps/Storm. Before each sale one displayed Medium Douglas
-- Fir is placed (ordered and delivered first when no bay has one).
-- Step details:
-- `88 NET_FLOW` (needs 03): (a) R's plot has `NettingMachine.MachineBase` with the `NetTree` prompt
-- (HoldDuration ManualPushSeconds) and its lot-frame centre lies inside KeepClear `Netting`.
-- (b) sale -> order N `netted` false; `NetHint` Enabled equals the orders summary's `netHint` (true
-- on a save that never netted a tree); carry; at the car `act Order.Load` -> `NotNetted`, N open.
-- (c) at the machine `netBusy on` -> `act Order.Net` -> `MachineBusy`; `netBusy off`. (d) `act
-- Order.Net` -> `HoldRequired`. (e) far away `act Order.Net` -> `OutOfReach`. (f) at the machine
-- `prompt net` -> `netted` true, expiresAt +ReviewAllowanceSeconds, `CarriedTree.Netted` true with a
-- `TreeNet` or `NetOverlay` child and a bounding-box width <= 0.6 x the width read in (b),
-- `NetHint` Enabled false. (g) at the car `prompt load` -> N gone, the newest review 5 stars.
-- `89 NET_REJOIN` (needs 88): order A carried, netted and released with `Order.Release`, order B
-- never netted; `rejoin` -> A netted, B not; `PickupTree_A.Netted` true and `PickupTree_B.Netted`
-- false within 5 s; `NetHint` Enabled false (the save has netted a tree).
return function(ctx: any)
	local DELIVERY_WAIT = ctx.DELIVERY_WAIT
	local GameConfig = ctx.GameConfig
	local NpcPath = ctx.NpcPath
	local R = ctx.R
	local act = ctx.act
	local addStep = ctx.addStep
	local advance = ctx.advance
	local awaitDelivery = ctx.awaitDelivery
	local bayWith = ctx.bayWith
	local call = ctx.call
	local carriedTree = ctx.carriedTree
	local check = ctx.check
	local findOrder = ctx.findOrder
	local invoke = ctx.invoke
	local machineBase = ctx.machineBase
	local net = ctx.net
	local orderPart = ctx.orderPart
	local ordersFolder = ctx.ordersFolder
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local prompt = ctx.prompt
	local rejoin = ctx.rejoin
	local snap = ctx.snap
	local teleport = ctx.teleport
	local visit = ctx.visit
	local withNpcCleanup = ctx.withNpcCleanup

	local Netting = GameConfig.Netting

	-- One displayed Medium Douglas Fir on R's lot (as Steps/Storm).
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

	-- One forced sale whose pickup tree and car are in the world; returns the order number.
	local function sale(): number
		placeTree()
		local number = visit(R.userId, 8)
		local ready = poll(function()
			return orderPart(R.plotId, "PickupTree_" .. number) ~= nil
				and orderPart(R.plotId, "CustomerCar_" .. number) ~= nil
		end, 3)
		check(ready, "pickup tree or car for #" .. number .. " missing within 3 s")
		return number
	end

	local function carry(number: number)
		teleport(orderPart(R.plotId, "PickupTree_" .. number))
		prompt("carry", number)
		check(findOrder(snap(R.userId), number).carried == true, "order #" .. number .. " not carried")
	end

	local function netHint(): BillboardGui
		local gui = machineBase():FindFirstChild("NetHint")
		check(gui ~= nil and gui:IsA("BillboardGui"), "MachineBase.NetHint missing")
		return gui :: BillboardGui
	end

	local function summaryHint(): boolean
		local summary = invoke("customerOrders", R.userId)
		check(type(summary) == "table", "customerOrders returned no summary")
		local data = if type(summary.data) == "table" then summary.data else summary
		return data.netHint == true
	end

	local function treeWidth(tree: Instance): number
		check(tree:IsA("Model"), "CarriedTree is not a Model")
		local _, size = (tree :: Model):GetBoundingBox()
		return math.max(size.X, size.Z)
	end

	local function errorOf(response: any): string
		return tostring(type(response) == "table" and response.errorCode or response)
	end

	local function netFlow(): string
		-- (a) the machine.
		local base = machineBase()
		local netPrompt = base:FindFirstChild("NetTree")
		check(netPrompt ~= nil and netPrompt:IsA("ProximityPrompt"), "MachineBase.NetTree missing")
		check(
			(netPrompt :: ProximityPrompt).HoldDuration == Netting.ManualPushSeconds,
			"NetTree HoldDuration " .. tostring((netPrompt :: ProximityPrompt).HoldDuration)
		)
		local plot = plotFolder(R.plotId) :: Model
		local ground = (plot.PrimaryPart :: BasePart).Position
		local lot = NpcPath.fromWorld({ x = ground.X, z = ground.Z }, base.Position.X, base.Position.Z)
		local box = nil
		for _, entry in GameConfig.Placement.KeepClear do
			if entry.id == "Netting" then
				box = entry
			end
		end
		check(box ~= nil, "KeepClear Netting missing")
		check(
			lot.x > box.minX and lot.x < box.maxX and lot.z > box.minZ and lot.z < box.maxZ,
			string.format("MachineBase centre (%.2f, %.2f) outside KeepClear Netting", lot.x, lot.z)
		)

		-- (b) a sold tree is not netted; the car refuses it.
		local number = sale()
		local row = findOrder(snap(R.userId), number)
		check(row ~= nil and row.netted == false, "new order #" .. number .. " is netted")
		local hinted = poll(function()
			return netHint().Enabled == summaryHint()
		end, 3)
		check(hinted, "NetHint Enabled does not follow the orders summary")
		carry(number)
		local tree = carriedTree()
		check(tree ~= nil and tree:GetAttribute("Netted") == false, "CarriedTree not marked un-netted")
		local bareWidth = treeWidth(tree :: Instance)
		teleport(orderPart(R.plotId, "CustomerCar_" .. number))
		local early = act(R.userId, "Order.Load", { orderNumber = number, carNumber = number })
		check(errorOf(early) == "NotNetted", "un-netted load answered " .. errorOf(early))
		check(findOrder(snap(R.userId), number) ~= nil, "order #" .. number .. " closed without netting")

		-- (c) a foreign holder keeps the machine busy.
		teleport(machineBase())
		call("netBusy", { userId = R.userId, on = true })
		local busy = act(R.userId, "Order.Net", { orderNumber = number })
		call("netBusy", { userId = R.userId, on = false })
		check(errorOf(busy) == "MachineBusy", "busy machine answered " .. errorOf(busy))

		-- (d) no hold.
		local bare = act(R.userId, "Order.Net", { orderNumber = number })
		check(errorOf(bare) == "HoldRequired", "Order.Net without a hold answered " .. errorOf(bare))

		-- (e) out of reach.
		teleport(orderPart(R.plotId, "CustomerCar_" .. number))
		local far = act(R.userId, "Order.Net", { orderNumber = number })
		check(errorOf(far) == "OutOfReach", "Order.Net far away answered " .. errorOf(far))

		-- (f) the 2 s hold nets the tree.
		local expiresBefore = findOrder(snap(R.userId), number).expiresAt
		net(number)
		local netted = findOrder(snap(R.userId), number)
		check(netted ~= nil and netted.netted == true, "order #" .. number .. " not netted after the hold")
		check(
			netted.expiresAt == expiresBefore + Netting.ReviewAllowanceSeconds,
			string.format("expiresAt %d -> %d", expiresBefore, netted.expiresAt)
		)
		local nettedTree = nil
		local ok = poll(function()
			nettedTree = carriedTree()
			return nettedTree ~= nil and nettedTree:GetAttribute("Netted") == true
		end, 3)
		check(ok, "CarriedTree.Netted not true within 3 s")
		local treeModel = nettedTree :: Instance
		check(
			treeModel:FindFirstChild("TreeNet") ~= nil or treeModel:FindFirstChild("NetOverlay") ~= nil,
			"netted CarriedTree has no TreeNet or NetOverlay"
		)
		local width = treeWidth(treeModel)
		check(width <= 0.6 * bareWidth, string.format("netted width %.2f, un-netted %.2f", width, bareWidth))
		local unhinted = poll(function()
			return netHint().Enabled == false
		end, 3)
		check(unhinted, "NetHint still enabled after netting")

		-- (g) the netted tree loads with 5 stars.
		teleport(orderPart(R.plotId, "CustomerCar_" .. number))
		prompt("load", number)
		local after = snap(R.userId)
		check(findOrder(after, number) == nil, "order #" .. number .. " still open after loading")
		local recent = after.reviewsRecent
		check(type(recent) == "table" and recent[#recent] == 5, "netted load review not 5 stars")
		return string.format("#%d netted (width %.2f -> %.2f) and loaded with 5 stars", number, bareWidth, width)
	end

	local function netRejoin(): string
		local a = sale()
		local b = sale()
		carry(a)
		net(a)
		check(findOrder(snap(R.userId), a).netted == true, "order #" .. a .. " not netted")
		local released = act(R.userId, "Order.Release", { orderNumber = a })
		check(type(released) == "table" and released.ok == true, "Order.Release failed: " .. errorOf(released))
		rejoin(R.userId)
		local snapshot = snap(R.userId)
		local rowA, rowB = findOrder(snapshot, a), findOrder(snapshot, b)
		check(rowA ~= nil and rowA.netted == true, "order #" .. a .. " lost its net on rejoin")
		check(rowB ~= nil and rowB.netted == false, "order #" .. b .. " netted on rejoin")
		local matched = poll(function()
			local folder = ordersFolder(R.plotId)
			local modelA = folder and folder:FindFirstChild("PickupTree_" .. a)
			local modelB = folder and folder:FindFirstChild("PickupTree_" .. b)
			return modelA ~= nil
				and modelB ~= nil
				and modelA:GetAttribute("Netted") == true
				and modelB:GetAttribute("Netted") == false
		end, 5)
		check(matched, "pickup trees' Netted attributes do not match the orders within 5 s")
		local hidden = poll(function()
			return netHint().Enabled == false
		end, 3)
		check(hidden, "NetHint enabled on a save that has netted a tree")
		return string.format("#%d netted and #%d bare after rejoin", a, b)
	end

	addStep("88", "NET_FLOW", { "03" }, withNpcCleanup(netFlow))
	addStep("89", "NET_REJOIN", { "88" }, withNpcCleanup(netRejoin))
end
