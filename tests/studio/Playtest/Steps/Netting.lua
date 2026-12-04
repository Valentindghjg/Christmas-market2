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
-- CM2-NET3 `93 NET_NETTER` (needs 46, shadow S only): (a) S's staff 0, cash 5000, Cashier 1 rested.
-- (b) `Employee.Hire` Netter ok, cash 3500; the same request ID again `DuplicateRequest`, cash 3500;
-- a new one `AlreadyHired`. (c) `Staff_Netter` (StaffRole "Netter") within 20 s, `BreakArea.Seat_4`
-- only for the fallback area (no `BreakArt`), the summary lists the Netter hired; (c2) energy 21 ->
-- `Resting` within 30 s, root within 2 studs of rest point 4. (d) Lot Worker 1, energies 100, one customer (profile 8) buys.
-- (e) the Netter's snapshot entry nets order N; no Lot Worker entry holds N while it is un-netted;
-- N netted within 60 s of the sale. (f) N loaded within 90 s (loadedOrders +1, reviewCount +1,
-- missedPickups unchanged). (g) staff 0, no `Staff_*` left within 3 s; it always runs (Amendment 2:
-- pcall, cleanup, then the error is rethrown).
-- CM2-NET4 `94 NET_ELECTRIC` (needs 88, R): the electric machine bought at HQ 2 ($10,000, once), four
-- trees dropped, netted in turn and caught up after a rejoin, the bonus load; cleanup restores the
-- manual machine (docs/plans/CM2-NET4.md, Playtest). CM2-NETSELF: the electric machine carries `NetTree`
-- exactly when `Netting.SelfNetElectric` is on.
-- CM2-NETSELF `94b NET_SELF` (needs 88, R): (M) fresh save, manual machine: sale, carry, the player nets
-- at `MachineBase`, `CarriedTree.Netted` true, the load pays no bonus. (E) HQ 2 with the electric machine
-- (`MachineBase.NetTree` and `InputRack…DropTree`), Netter and Lot Worker hired: the player nets a carried
-- tree at `MachineBase` himself, the load pays floor(salePrice x ElectricSaleBonus); a further sale is
-- taken by the Netter (staff snapshot within 90 s) and loaded via the rack within 150 s. With ServerStorage
-- `PlaytestHoldNetSelf` each net waits up to 120 s for the playtester's real hold (`PlaytestNetSelfMachine`,
-- `PlaytestNetSelfReady`). Cleanup always runs: staff 0, the manual machine back, the attributes cleared.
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
	-- CM2-NET3
	local HttpService = ctx.HttpService
	local S = ctx.S
	local actOk = ctx.actOk
	local findStaff = ctx.findStaff
	local staffSnapshot = ctx.staffSnapshot
	local Staff = require(ctx.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Staff")) :: any
	local SEAT_RADIUS = 2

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
		-- CM2-50FIX: name the carrier when the pickup tree is gone (a Lot Worker 2 may hold it)
		local part = orderPart(R.plotId, "PickupTree_" .. number)
		check(
			part ~= nil,
			"PickupTree_" .. number .. " missing before carry (" .. ctx.carrierText(R.userId, number) .. ")"
		)
		teleport(part)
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

	-- CM2-NET3: the Netter employee on the shadow S.
	local function netterBody(): string
		-- (a) fixtures.
		for _, role in { "Netter", "LotWorker", "LotWorker2", "Cashier" } do -- LotWorker2: CM2-STAFF2
			call("setStaff", { employeeId = role, count = 0 })
		end
		call("setProgression", { cash = 5000 })
		call("setStaff", { employeeId = "Cashier", count = 1 })
		call("setStaffEnergy", { employeeId = "Cashier", energy = 100 })
		-- (b) the hire debits once.
		local requestId = "net3-" .. HttpService:GenerateGUID(false)
		local hired = act(S.userId, "Employee.Hire", { employeeId = "Netter" }, requestId)
		check(type(hired) == "table" and hired.ok == true, "Employee.Hire Netter failed: " .. errorOf(hired))
		check(snap(S.userId).cash == 3500, "cash after the hire is " .. tostring(snap(S.userId).cash))
		local replay = act(S.userId, "Employee.Hire", { employeeId = "Netter" }, requestId)
		check(errorOf(replay) == "DuplicateRequest", "hire replay returned " .. errorOf(replay))
		check(snap(S.userId).cash == 3500, "cash after the replay is " .. tostring(snap(S.userId).cash))
		local again =
			act(S.userId, "Employee.Hire", { employeeId = "Netter" }, "net3-" .. HttpService:GenerateGUID(false))
		check(errorOf(again) == "AlreadyHired", "second hire returned " .. errorOf(again))
		-- (c) the avatar, seat 4 and the summary.
		local appeared = poll(function()
			local model = findStaff(S.plotId, "Netter")
			return model ~= nil and model:GetAttribute("StaffRole") == "Netter"
		end, 20)
		check(appeared, "Staff_Netter with StaffRole Netter missing within 20 s")
		local plot = plotFolder(S.plotId)
		local area = plot and plot:FindFirstChild("BreakArea")
		check(area ~= nil, "S has no BreakArea")
		-- Amendment 2: the art campfire (BreakArt) has no Seat_N parts; only the fallback builds them.
		if (area :: Instance):GetAttribute("BreakArt") ~= true then
			check((area :: Instance):FindFirstChild("Seat_4", true) ~= nil, "S's BreakArea has no Seat_4")
		end
		local summary = actOk(S.userId, "Company.GetSummary", {})
		local listed = false
		for _, entry in summary.staff.roles do
			if entry.id == "Netter" and entry.hired == true then
				listed = true
			end
		end
		check(listed, "the summary does not list the Netter hired")
		-- (c2) the tired Netter rests at seat 4.
		call("setStaffEnergy", { employeeId = "Netter", energy = 21 })
		local seat = Staff.restPoint(snap(S.userId).breakArea, "Netter")
		local center = ((plot :: Model).PrimaryPart :: BasePart).Position
		local seatWorld = NpcPath.toWorld({ x = center.X, z = center.Z }, seat)
		local seatDistance = math.huge
		local rested = poll(function()
			local resting = false
			for _, entry in staffSnapshot().staff do
				if entry.plotId == S.plotId and entry.companyId ~= nil and entry.role == "Netter" then
					resting = entry.state == "Resting"
				end
			end
			local model = findStaff(S.plotId, "Netter")
			local root = model and model:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local dx, dz = root.Position.X - seatWorld.x, root.Position.Z - seatWorld.z
				seatDistance = math.sqrt(dx * dx + dz * dz)
			end
			return resting and seatDistance <= SEAT_RADIUS
		end, 30)
		check(rested, string.format("the Netter is not Resting within 2 studs of seat 4 (%.1f studs)", seatDistance))
		-- (d) a sale.
		call("setStaff", { employeeId = "LotWorker", count = 1 })
		call("setStaffEnergy", { employeeId = "LotWorker", energy = 100 })
		call("setStaffEnergy", { employeeId = "Netter", energy = 100 })
		local before = snap(S.userId)
		local known: { [number]: boolean } = {}
		for _, order in before.customerOrders do
			known[order.orderNumber] = true
		end
		call("npcVisit", { userId = S.userId, profile = 8 })
		local saleWait = 90 + GameConfig.Customers.Npc.BrowseMaxSeconds
		local orderNumber: number? = nil
		local sold = poll(function()
			local snapshot = snap(S.userId)
			if snapshot.sales <= before.sales then
				return false
			end
			for _, order in snapshot.customerOrders do
				if not known[order.orderNumber] then
					orderNumber = order.orderNumber
				end
			end
			return orderNumber ~= nil
		end, saleWait)
		check(sold, string.format("no sale on S within %d s", saleWait))
		local number = orderNumber :: number
		local soldAt = os.clock()
		-- (e) the Netter nets N; the Lot Worker never holds it un-netted. (f) N is loaded.
		local netterSeen, workerEarly = false, false
		local nettedAt: number? = nil
		local loaded = poll(function()
			local row = findOrder(snap(S.userId), number)
			local bare = row ~= nil and row.netted ~= true
			if row ~= nil and row.netted == true and nettedAt == nil then
				nettedAt = os.clock()
			end
			for _, entry in staffSnapshot().staff do
				if entry.plotId == S.plotId and entry.companyId ~= nil and entry.orderNumber == number then
					if entry.role == "Netter" and entry.job == "Net" then
						netterSeen = true
					elseif entry.role == "LotWorker" and bare then
						workerEarly = true
					end
				end
			end
			if row == nil and nettedAt == nil then
				nettedAt = os.clock() -- loaded between two polls (a load needs a netted order)
			end
			return row == nil
		end, 90) -- POLL_INTERVAL 0.25 s
		check(netterSeen, "the Netter never took order #" .. number)
		check(not workerEarly, "the Lot Worker held order #" .. number .. " un-netted")
		check(nettedAt ~= nil and (nettedAt :: number) - soldAt <= 60, "order #" .. number .. " not netted within 60 s")
		local after = snap(S.userId)
		check(loaded, "order #" .. number .. " not loaded within 90 s")
		check(after.loadedOrders == before.loadedOrders + 1, "loadedOrders did not rise by 1")
		check(after.reviewCount == before.reviewCount + 1, "reviewCount did not rise by 1")
		check(after.missedPickups == before.missedPickups, "missedPickups changed")
		return string.format("Netter hired for $1,500, rested at seat 4, order #%d netted and loaded", number)
	end

	-- (g) cleanup: S keeps no staff (its save persists across Play sessions).
	local function netterCleanup()
		for _, role in { "Netter", "LotWorker", "Cashier" } do
			call("setStaff", { employeeId = role, count = 0 })
		end
		local gone = poll(function()
			local plot = plotFolder(S.plotId)
			local folder = plot and plot:FindFirstChild("Staff")
			if folder then
				for _, child in folder:GetChildren() do
					if string.sub(child.Name, 1, 6) == "Staff_" then
						return false
					end
				end
			end
			return true
		end, 3)
		check(gone, "Staff_* left on S after cleanup")
	end

	-- Amendment 2: the cleanup always runs; a body failure is rethrown afterwards.
	local function netterStep(): string
		local ok, result = pcall(netterBody)
		netterCleanup()
		if not ok then
			error(result, 0)
		end
		return result
	end

	addStep("88", "NET_FLOW", { "03" }, withNpcCleanup(netFlow))
	addStep("89", "NET_REJOIN", { "88" }, withNpcCleanup(netRejoin))
	addStep("93", "NET_NETTER", { "46" }, withNpcCleanup(netterStep)) -- CM2-NET3

	-- CM2-NET4 `94 NET_ELECTRIC` (needs 88, R): the electric machine (docs/plans/CM2-NET4.md, R6: 4 trees).
	local EXPIRY_WAIT = ctx.EXPIRY_WAIT
	local emit = ctx.emit
	local ServerStorage = ctx.ServerStorage

	local function machineModel(): Model
		local plot = plotFolder(R.plotId)
		local machine = plot and plot:FindFirstChild("NettingMachine")
		check(machine ~= nil and machine:IsA("Model"), "R has no NettingMachine")
		return machine :: Model
	end

	local function rackBase(name: string): BasePart?
		local rack = machineModel():FindFirstChild(name)
		local base = rack and rack:FindFirstChild("RackBase", true)
		return if base and base:IsA("BasePart") then base else nil
	end

	local function slotWorld(name: string, slot: number): Vector3?
		local rack = machineModel():FindFirstChild(name)
		if rack == nil then
			return nil
		end
		for _, descendant in rack:GetDescendants() do
			if descendant.Name == "Slot" .. slot and descendant:IsA("Attachment") then
				return descendant.WorldPosition
			end
		end
		return nil
	end

	-- The prompts of R, with the local kind `drop`: at the input rack like the DropTree prompt.
	local function promptKind(kind: string, number: number)
		if kind == "drop" then
			teleport(rackBase("InputRack"))
			local response = act(R.userId, "Order.Drop", { orderNumber = number })
			check(
				type(response) == "table" and response.ok == true,
				"Order.Drop #" .. number .. " failed: " .. errorOf(response)
			)
			return
		end
		prompt(kind, number)
	end

	local function stageOf(number: number): string?
		local row = findOrder(snap(R.userId), number)
		return if row then row.stage else nil
	end

	-- Leftover open orders (step 89) would take the four parking spaces: they expire first.
	local function expireLeftovers()
		if #snap(R.userId).customerOrders > 0 then
			advance(EXPIRY_WAIT)
			check(
				poll(function()
					return #snap(R.userId).customerOrders == 0
				end, 10),
				"R's leftover orders did not expire within 10 s"
			)
		end
	end

	local function electricBody(): string
		local buyId = "net4-" .. HttpService:GenerateGUID(false)
		local againId = "net4-" .. HttpService:GenerateGUID(false)
		local lowId = "net4-" .. HttpService:GenerateGUID(false)
		local buy = "Progression.BuyElectricNetter"
		expireLeftovers()
		-- 1. HQ 1 refuses the machine.
		call("setProgression", { userId = R.userId, hqLevel = 1, cash = 20000, electricNetter = 0, parkingTier = 4 })
		local low = act(R.userId, buy, { level = 1 }, lowId)
		check(errorOf(low) == "HqLevelTooLow", "HQ 1 purchase answered " .. errorOf(low))
		check(snap(R.userId).cash == 20000, "cash after the refused purchase is " .. tostring(snap(R.userId).cash))
		-- 2. HQ 2 buys it once.
		call("setProgression", { userId = R.userId, hqLevel = 2 })
		local bought = act(R.userId, buy, { level = 1 }, buyId)
		check(type(bought) == "table" and bought.ok == true, buy .. " failed: " .. errorOf(bought))
		check(snap(R.userId).cash == 10000, "cash after the purchase is " .. tostring(snap(R.userId).cash))
		local replay = act(R.userId, buy, { level = 1 }, buyId)
		check(errorOf(replay) == "DuplicateRequest", "purchase replay answered " .. errorOf(replay))
		local again = act(R.userId, buy, { level = 1 }, againId)
		check(errorOf(again) == "AlreadyOwned", "second purchase answered " .. errorOf(again))
		check(snap(R.userId).cash == 10000, "cash after the replays is " .. tostring(snap(R.userId).cash))
		-- 3. The electric machine with its racks replaces the manual one.
		local built = poll(function()
			local plot = plotFolder(R.plotId)
			local machine = plot and plot:FindFirstChild("NettingMachine")
			if machine == nil or machine:GetAttribute("Electric") ~= true then
				return false
			end
			local input = rackBase("InputRack")
			return input ~= nil and input:FindFirstChild("DropTree") ~= nil and rackBase("OutputRack") ~= nil
		end, 5)
		check(built, "electric machine with InputRack.RackBase.DropTree and OutputRack missing within 5 s")
		check(
			(machineModel():FindFirstChild("NetTree", true) ~= nil) == Netting.SelfNetElectric,
			"electric NetTree does not follow SelfNetElectric"
		)
		local plot = plotFolder(R.plotId) :: Model
		local ground = (plot.PrimaryPart :: BasePart).Position
		local base = machineBase()
		local lot = NpcPath.fromWorld({ x = ground.X, z = ground.Z }, base.Position.X, base.Position.Z)
		local machine = Netting.ElectricMachine
		check(
			math.abs(lot.x - machine.x) <= 0.1 and math.abs(lot.z - machine.z) <= 0.1,
			string.format("electric machine centre (%.2f, %.2f)", lot.x, lot.z)
		)
		-- CM2-NET4FIX: a fresh supplier roll and one order of 4, so the four sales never order again.
		invoke("supplierRestock", R.userId) -- Amendment 3
		local ordered, data = pcall(orderTrees, R.userId, 4)
		if not ordered then
			local summary = actOk(R.userId, "Company.GetSummary", {})
			local supplier = if type(summary.supplier) == "table" then summary.supplier else {}
			local stock = if type(supplier.stock) == "table" then supplier.stock["DouglasFir:Medium"] else nil
			error(
				string.format(
					"%s (supplier refreshIn %s, DouglasFir:Medium stock %s)",
					tostring(data),
					tostring(supplier.refreshIn),
					tostring(stock)
				),
				0
			)
		end
		advance(DELIVERY_WAIT)
		awaitDelivery(R.userId, data.orderId)
		-- 4. Four sold trees go into the machine and the input rack.
		local numbers: { number } = {}
		for _ = 1, 4 do
			table.insert(numbers, sale())
		end
		local firstDrop = 0
		local cycleStart: number? = nil
		for index, number in numbers do
			carry(number)
			promptKind("drop", number)
			if index == 1 then
				firstDrop = os.clock()
				local started = findOrder(snap(R.userId), number)
				cycleStart = if started then started.cycleStart else nil
				check(type(cycleStart) == "number", "order #" .. number .. " has no cycleStart after its drop")
			end
		end
		local dropsDone = os.clock()
		local snapshot = snap(R.userId)
		local machines, inputs, outputs = 0, {}, 0
		for _, number in numbers do
			local row = findOrder(snapshot, number)
			check(row ~= nil, "order #" .. number .. " gone after the drop")
			if row.stage == "machine" then
				machines += 1
			elseif row.stage == "input" then
				table.insert(inputs, row.slot)
			elseif row.stage == "output" then
				outputs += 1
			end
		end
		table.sort(inputs)
		check(machines == 1, "machine rows: " .. machines)
		for index, slot in inputs do
			check(slot == index, "input slots are not 1.." .. #inputs)
		end
		check(1 + #inputs + outputs == 4, "stages do not add up to 4 trees")
		if outputs > 0 then
			emit(string.format("NOTE %d tree(s) already netted while dropping", outputs))
		end
		local working = poll(function()
			local model = machineModel()
			return model:FindFirstChild("MachineTree") ~= nil and model:GetAttribute("Working") == true
		end, 3)
		check(working, "MachineTree or Working missing within 3 s")
		local lamp = machineModel():FindFirstChild("StatusLamp", true)
		if lamp ~= nil and lamp:IsA("BasePart") then
			check(lamp.Material == Enum.Material.Neon, "StatusLamp not Neon while working")
		end
		-- 5. The first tree reaches output slot 1 after one cycle.
		-- CM2-NET4FIX: (i) the exact server cycle; (ii) a wall-clock window that allows for the drops.
		local first = numbers[1]
		check(
			poll(function()
				return stageOf(first) == "output"
			end, Netting.ElectricCycleSeconds + Netting.AdvanceIntervalSeconds + 1.5),
			"order #" .. first .. " not on the output rack in time"
		)
		local wall = os.clock() - firstDrop
		local finished = findOrder(snap(R.userId), first)
		local rackOutAt = if finished then finished.rackOutAt else nil
		check(
			type(rackOutAt) == "number" and rackOutAt - (cycleStart :: number) == Netting.ElectricCycleSeconds,
			string.format("server cycle %s -> %s", tostring(cycleStart), tostring(rackOutAt))
		)
		local latest = math.max(dropsDone - firstDrop, Netting.ElectricCycleSeconds)
			+ Netting.AdvanceIntervalSeconds
			+ 1.5
		check(
			wall >= Netting.ElectricCycleSeconds - 1.5 and wall <= latest,
			string.format(
				"first cycle took %.1f s (allowed %.1f..%.1f)",
				wall,
				Netting.ElectricCycleSeconds - 1.5,
				latest
			)
		)
		local slot1 = slotWorld("OutputRack", 1)
		check(slot1 ~= nil, "OutputRack has no Slot1")
		local placed = poll(function()
			local part = orderPart(R.plotId, "PickupTree_" .. first)
			if part == nil then
				return false
			end
			local at = slot1 :: Vector3
			return math.abs(part.Position.X - at.X) <= 1 and math.abs(part.Position.Z - at.Z) <= 1
		end, 3)
		check(placed, "PickupTree_" .. first .. " not at output slot 1")
		-- 6. A rejoin with queued trees catches up by server time.
		rejoin(R.userId)
		check(
			poll(function()
				local rows = snap(R.userId)
				for _, number in numbers do
					local row = findOrder(rows, number)
					if row == nil or row.stage ~= "output" then
						return false
					end
				end
				return true
			end, 20),
			"not all 4 trees on the output rack within 20 s of the rejoin"
		)
		-- 7. The newest netted tree loads with the bonus and 5 stars.
		local last = numbers[#numbers]
		local row = findOrder(snap(R.userId), last)
		local bonus = math.floor(row.salePrice * Netting.ElectricSaleBonus)
		local cash = snap(R.userId).cash
		carry(last)
		teleport(orderPart(R.plotId, "CustomerCar_" .. last))
		prompt("load", last)
		local after = snap(R.userId)
		check(findOrder(after, last) == nil, "order #" .. last .. " still open after loading")
		check(after.cash - cash == bonus, string.format("cash delta %d, bonus %d", after.cash - cash, bonus))
		local recent = after.reviewsRecent
		check(type(recent) == "table" and recent[#recent] == 5, "electric load review not 5 stars")
		-- 8. The rest load too.
		for index = 1, #numbers - 1 do
			local number = numbers[index]
			carry(number)
			teleport(orderPart(R.plotId, "CustomerCar_" .. number))
			prompt("load", number)
		end
		return string.format("bought for $10,000, 4 trees netted in turn, bonus $%d with 5 stars", bonus)
	end

	-- 8. Cleanup: the manual machine is back.
	local function electricCleanup()
		call("setProgression", { userId = R.userId, electricNetter = 0, hqLevel = 1, parkingTier = 1 })
		local manual = poll(function()
			local plot = plotFolder(R.plotId)
			local machine = plot and plot:FindFirstChild("NettingMachine")
			return machine ~= nil
				and machine:GetAttribute("Electric") ~= true
				and machine:FindFirstChild("NetTree", true) ~= nil
		end, 5)
		check(manual, "manual netting machine not back within 5 s")
	end

	local function electricStep(): string
		local ok, result = pcall(electricBody)
		electricCleanup()
		if not ok then
			error(result, 0)
		end
		return result
	end

	addStep("94", "NET_ELECTRIC", { "88" }, withNpcCleanup(electricStep)) -- CM2-NET4

	-- CM2-NETSELF `94b NET_SELF` (needs 88, R): the player nets at the machine himself, manual and electric.
	local HOLD_FLAG = "PlaytestHoldNetSelf"
	local MACHINE_ATTR = "PlaytestNetSelfMachine"
	local READY_ATTR = "PlaytestNetSelfReady"
	local SELF_HOLD_WAIT = 120

	-- Nets order n: by the playtester's real hold when PlaytestHoldNetSelf is set, else by the hook.
	local function selfNet(machine: string, number: number)
		if ServerStorage:GetAttribute(HOLD_FLAG) == true then
			ServerStorage:SetAttribute(MACHINE_ATTR, machine)
			ServerStorage:SetAttribute(READY_ATTR, number)
			local done = poll(function()
				local row = findOrder(snap(R.userId), number)
				return row ~= nil and row.netted == true
			end, SELF_HOLD_WAIT)
			ServerStorage:SetAttribute(MACHINE_ATTR, nil)
			ServerStorage:SetAttribute(READY_ATTR, nil)
			check(done, "order #" .. number .. " not netted by the player within 120 s")
		else
			net(number)
		end
	end

	local function awaitNettedTree(label: string)
		local ok = poll(function()
			local tree = carriedTree()
			return tree ~= nil and tree:GetAttribute("Netted") == true
		end, 3)
		check(ok, label .. ": CarriedTree.Netted not true within 3 s")
	end

	local function loadAt(number: number)
		teleport(orderPart(R.plotId, "CustomerCar_" .. number))
		prompt("load", number)
		check(findOrder(snap(R.userId), number) == nil, "order #" .. number .. " still open after loading")
	end

	local function selfBody(): string
		-- (M) fresh: the manual machine.
		expireLeftovers()
		call("setProgression", { userId = R.userId, hqLevel = 1, electricNetter = 0, parkingTier = 4, cash = 20000 })
		local manual = poll(function()
			local plot = plotFolder(R.plotId)
			local machine = plot and plot:FindFirstChild("NettingMachine")
			return machine ~= nil
				and machine:GetAttribute("Electric") ~= true
				and machine:FindFirstChild("NetTree", true) ~= nil
		end, 5)
		check(manual, "manual netting machine with NetTree missing within 5 s")
		local n = sale()
		carry(n)
		teleport(machineBase())
		selfNet("manual", n)
		awaitNettedTree("manual")
		local cash = snap(R.userId).cash
		loadAt(n)
		local manualDelta = snap(R.userId).cash - cash
		check(manualDelta == 0, "manual load cash delta " .. manualDelta)
		-- (E) late: the electric machine.
		call("setProgression", { userId = R.userId, hqLevel = 2, electricNetter = 1 })
		local built = poll(function()
			local plot = plotFolder(R.plotId)
			local machine = plot and plot:FindFirstChild("NettingMachine")
			if machine == nil or machine:GetAttribute("Electric") ~= true then
				return false
			end
			local base = machine:FindFirstChild("MachineBase", true)
			local netPrompt = base and base:FindFirstChild("NetTree")
			local input = rackBase("InputRack")
			return netPrompt ~= nil
				and netPrompt:IsA("ProximityPrompt")
				and netPrompt.HoldDuration == Netting.ManualPushSeconds
				and input ~= nil
				and input:FindFirstChild("DropTree") ~= nil
		end, 5)
		check(built, "electric machine with MachineBase.NetTree and InputRack DropTree missing within 5 s")
		n = sale()
		carry(n)
		call("setStaff", { userId = R.userId, employeeId = "Netter", count = 1 })
		call("setStaff", { userId = R.userId, employeeId = "LotWorker", count = 1 })
		call("setStaffEnergy", { userId = R.userId, employeeId = "Netter", energy = 100 })
		call("setStaffEnergy", { userId = R.userId, employeeId = "LotWorker", energy = 100 })
		teleport(machineBase())
		selfNet("electric", n)
		awaitNettedTree("electric")
		local row = findOrder(snap(R.userId), n)
		check(row ~= nil, "order #" .. n .. " gone before its load")
		local bonus = math.floor(row.salePrice * Netting.ElectricSaleBonus)
		cash = snap(R.userId).cash
		loadAt(n)
		local electricDelta = snap(R.userId).cash - cash
		check(electricDelta == bonus, string.format("cash delta %d, bonus %d", electricDelta, bonus))
		-- The Netter still takes a fresh order through the rack; the Lot Worker loads it.
		local m = sale()
		local soldAt = os.clock()
		local netterAt: number? = nil
		local gone = poll(function()
			if netterAt == nil then
				for _, entry in staffSnapshot().staff do
					if
						entry.plotId == R.plotId
						and entry.companyId ~= nil
						and entry.role == "Netter"
						and entry.orderNumber == m
					then
						netterAt = os.clock()
					end
				end
			end
			return findOrder(snap(R.userId), m) == nil
		end, 150)
		check(
			netterAt ~= nil and (netterAt :: number) - soldAt <= 90,
			"the Netter did not take order #" .. m .. " within 90 s"
		)
		check(gone, "order #" .. m .. " not loaded within 150 s of the sale")
		return string.format("manual and electric self-net ok, bonus $%d, Netter loaded #%d via the rack", bonus, m)
	end

	-- The cleanup always runs; a body failure is rethrown afterwards.
	local function selfStep(): string
		local ok, result = pcall(selfBody)
		call("setStaff", { userId = R.userId, employeeId = "Netter", count = 0 })
		call("setStaff", { userId = R.userId, employeeId = "LotWorker", count = 0 })
		electricCleanup()
		ServerStorage:SetAttribute(HOLD_FLAG, nil)
		ServerStorage:SetAttribute(MACHINE_ATTR, nil)
		ServerStorage:SetAttribute(READY_ATTR, nil)
		if not ok then
			error(result, 0)
		end
		return result
	end

	addStep("94b", "NET_SELF", { "88" }, withNpcCleanup(selfStep)) -- CM2-NETSELF
end
