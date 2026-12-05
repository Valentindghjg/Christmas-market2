--!strict
-- Playtest step 41 (full mode): manual checkout and queue (CM2-N2, CM2-UVF3).
-- Installed by RunPlaytest.execute after Steps/Npc (it uses npcVisit and ensureDouglas).
-- Step details (moved from docs/TEST_PLAN.md, CM2-FAST):
-- `41 CHECKOUT_MANUAL` (CM2-N2, CM2-UVF3: on a save without a Cashier, R's trees in lot x
-- 7.5..24.5, z −21.5..4.5 are stored back, 2 Douglas Medium shown; customers 8 and 20 form a queue
-- of 2 within 120 s, one `CheckingOut`, one `Queued`; once both have stopped (two 0.25-s samples,
-- each within 1.5 studs of its slot (2 and 1) at horizontal speed < 0.5), the queued one stands
-- within 1.5 studs of queue slot 2, the two HumanoidRootParts are ≥ 2.5 studs apart (CM2-RC5FIX)
-- and the counter avatar's `UpVector.Y` ≥ 0.98; the `CheckoutPrompt` is enabled with `SpeciesId`,
-- `SizeId`, `Price`
-- = the visit's `salePrice`, `HeightTenths` > 0 and an ObjectText with "Douglas Fir" and
-- "$<price>"; a prompt from the plot spawn changes nothing; two prompts in the same frame at the
-- counter sell exactly once at the reserved price; the second customer moves up and is checked out;
-- sales +2, cash + both prices, order numbers in join order; the prompt hides within 2 s)
-- Option `holdSeconds` (integer 0..60, default 0; e.g. `{ mode = "full", holdSeconds = 20 }`) makes
-- step 41 print `[PLAYTEST] HOLD 41 checkout queue ready for capture` and wait that long at the
-- counter for screen captures.
-- CM2-41CASH: money is compared against a snapshot taken just before each checkout; cash from other sources during the walk is a NOTE.
-- `41b CHECKOUT_CARRY` (CM2-CHECKOUTCARRY, needs 03; switch Customers.CheckoutCarry): switch on: a served
-- sale puts order n into R's hands (`CarriedTree.OrderNumber` n within 2 s, no `PickupTree_n`; option
-- `holdSeconds` prints `[PLAYTEST] HOLD 41b tree in hand` and waits); netted within 3 s and loaded at
-- `CustomerCar_n` for +$0 (the electric bonus with the electric machine); a test visit m waits on its
-- counter spot (within 1 stud, ≤ 6 studs from the counter body), R carries it; a sale with full hands
-- leaves order k uncarried on its counter spot within 3 s while R keeps m; m loads, R carries k.
-- Switch off: one served sale stays uncarried and its `PickupTree_n` stands in the pickup row.
return function(ctx: any)
	local ACTION_PAUSE = ctx.ACTION_PAUSE
	local GameConfig = ctx.GameConfig
	local NpcPath = ctx.NpcPath
	local R = ctx.R
	local SIZE = ctx.SIZE
	local SPECIES = ctx.SPECIES
	local actOk = ctx.actOk
	local addStep = ctx.addStep
	local atCounterSpot = ctx.atCounterSpot
	local carriedTree = ctx.carriedTree
	local check = ctx.check
	local checkoutPrompt = ctx.checkoutPrompt
	local counterPart = ctx.counterPart
	local describeVisits = ctx.describeVisits
	local displayedCount = ctx.displayedCount
	local emit = ctx.emit
	local ensureDouglas = ctx.ensureDouglas
	local findNpc = ctx.findNpc
	local findOrder = ctx.findOrder
	local heldByR = ctx.heldByR
	local invoke = ctx.invoke
	local net = ctx.net
	local npcSnapshot = ctx.npcSnapshot
	local npcVisit = ctx.npcVisit
	local orderPart = ctx.orderPart
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local prompt = ctx.prompt
	local resetCustomers = ctx.resetCustomers
	local serveCounter = ctx.serveCounter
	local snap = ctx.snap
	local teleport = ctx.teleport
	local visit = ctx.visit
	local withNpcCleanup = ctx.withNpcCleanup

	-- The plot centre of R in world X/Z.
	local function plotCenter(): { x: number, z: number }
		local plot = plotFolder(R.plotId)
		check(plot ~= nil and plot:IsA("Model") and plot.PrimaryPart ~= nil, "player plot has no PrimaryPart")
		local position = ((plot :: Model).PrimaryPart :: BasePart).Position
		return { x = position.X, z = position.Z }
	end

	-- The HumanoidRootPart of a walking customer on R's plot, or nil.
	local function rootOf(visitId: string): BasePart?
		local plot = plotFolder(R.plotId)
		local customers = plot and plot:FindFirstChild("Customers")
		if customers then
			for _, model in customers:GetChildren() do
				if model:IsA("Model") and model:GetAttribute("NpcVisitId") == visitId then
					local root = model:FindFirstChild("HumanoidRootPart")
					return if root and root:IsA("BasePart") then root else nil
				end
			end
		end
		return nil
	end

	local function horizontal(a: Vector3, x: number, z: number): number
		local dx, dz = a.X - x, a.Z - z
		return math.sqrt(dx * dx + dz * dz)
	end

	local function stateOf(visitId: string): string?
		local customer = findNpc(npcSnapshot(), visitId)
		return if customer then customer.state else nil
	end

	local function checkoutStep(): string?
		-- 0. CM2-HANG41: customers left over from an earlier step are reset first.
		ctx.phase("0 stale")
		local before = npcSnapshot()
		if before.count > 0 then
			emit("NOTE 41 reset " .. before.count .. " stale customer(s): " .. describeVisits(before.visits))
			resetCustomers()
			check(npcSnapshot().count == 0, "stale customers survive the reset before 41")
		end

		-- 1. The manual path needs a save without a Cashier.
		ctx.phase("1 cashier")
		local first = snap(R.userId)
		check(first.staff.Cashier == 0, "player has a Cashier hired; manual checkout needs a save without one")

		-- 2. Trees in the queue and counter area go back to receiving (the Checkout box grew).
		ctx.phase("2 store")
		for _, placement in first.placements do
			local x, z = placement.x, placement.z
			if type(x) == "number" and type(z) == "number" and x >= 7.5 and x <= 24.5 and z >= -21.5 and z <= 4.5 then
				actOk(R.userId, "Stock.Store", { placementId = placement.placementId })
			end
		end

		-- 3. Two Douglas Fir on display.
		ctx.phase("3 douglas")
		ensureDouglas(2)
		local shown = poll(function()
			return displayedCount(R.plotId) == snap(R.userId).placementCount
		end, 4)
		check(shown, "DisplayedTrees differs from placementCount before the walk")
		local start = snap(R.userId)

		-- 4. A queue of two: one at the counter, one queued.
		ctx.phase("4 queue")
		local one = npcVisit(8)
		local two = npcVisit(20)
		local counterId: string? = nil
		local waitingId: string? = nil
		local queued = poll(function()
			local stateOne, stateTwo = stateOf(one), stateOf(two)
			if stateOne == "CheckingOut" and stateTwo == "Queued" then
				counterId, waitingId = one, two
				return true
			elseif stateTwo == "CheckingOut" and stateOne == "Queued" then
				counterId, waitingId = two, one
				return true
			end
			return false
		end, 120 + GameConfig.Customers.Npc.BrowseMaxSeconds)
		check(
			queued,
			string.format(
				"no queue of 2 within %d s (%s %s, %s %s)",
				120 + GameConfig.Customers.Npc.BrowseMaxSeconds,
				one,
				tostring(stateOf(one)),
				two,
				tostring(stateOf(two))
			)
		)
		local counter, waiting = counterId :: string, waitingId :: string

		-- 5. CM2-UVF3: once both have stopped (CM2-25/26 Amendment 3), the queued customer stands
		-- at slot 2, clear of the counter customer, and the counter customer stands upright.
		ctx.phase("5 rest")
		local c = plotCenter()
		local slot2 = NpcPath.toWorld(c, NpcPath.queueSlot(2))
		local slot1 = NpcPath.toWorld(c, NpcPath.queueSlot(1))
		local function planarSpeed(root: BasePart): number
			local velocity = root.AssemblyLinearVelocity
			return math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
		end
		local function restDetail(): string
			local waitingRoot, counterRoot = rootOf(waiting), rootOf(counter)
			if waitingRoot == nil or counterRoot == nil then
				return "no root"
			end
			return string.format(
				"slot2 %.2f slot1 %.2f speed %.2f/%.2f",
				horizontal(waitingRoot.Position, slot2.x, slot2.z),
				horizontal(counterRoot.Position, slot1.x, slot1.z),
				planarSpeed(waitingRoot),
				planarSpeed(counterRoot)
			)
		end
		local still = 0
		local settled = poll(function()
			local waitingRoot, counterRoot = rootOf(waiting), rootOf(counter)
			local atRest = waitingRoot ~= nil
				and counterRoot ~= nil
				and horizontal(waitingRoot.Position, slot2.x, slot2.z) <= 1.5
				and horizontal(counterRoot.Position, slot1.x, slot1.z) <= 1.5
				and planarSpeed(waitingRoot) < 0.5
				and planarSpeed(counterRoot) < 0.5
			if atRest then
				still += 1
			else
				still = 0
			end
			return still >= 2
		end, 10)
		check(
			settled,
			string.format("%s/%s not at rest at queue slots 2/1 within 10 s (%s)", waiting, counter, restDetail())
		)
		local counterRoot, waitingRoot = rootOf(counter), rootOf(waiting)
		check(counterRoot ~= nil and waitingRoot ~= nil, "a queued customer has no HumanoidRootPart")
		local counterPosition = (counterRoot :: BasePart).Position
		local gap = horizontal((waitingRoot :: BasePart).Position, counterPosition.X, counterPosition.Z)
		check(gap >= 2.5, string.format("queue gap %.2f", gap))
		local up = (counterRoot :: BasePart).CFrame.UpVector.Y
		check(up >= 0.98, string.format("checkout avatar tilted (UpVector.Y %.3f)", up))

		-- 6. The prompt shows the counter customer's tree and the reserved price.
		ctx.phase("6 prompt")
		local counterVisit = findNpc(npcSnapshot(), counter)
		check(counterVisit ~= nil, counter .. " vanished at the counter")
		local p1 = counterVisit.salePrice
		check(type(p1) == "number", counter .. " has no salePrice")
		local value = checkoutPrompt()
		check(value.Enabled, "checkout prompt not enabled with a customer at the counter")
		check(
			value:GetAttribute("SpeciesId") == SPECIES,
			"prompt SpeciesId " .. tostring(value:GetAttribute("SpeciesId"))
		)
		check(value:GetAttribute("SizeId") == SIZE, "prompt SizeId " .. tostring(value:GetAttribute("SizeId")))
		check(
			value:GetAttribute("Price") == p1,
			string.format("prompt Price %s, reserved %d", tostring(value:GetAttribute("Price")), p1)
		)
		local tenths = value:GetAttribute("HeightTenths")
		check(type(tenths) == "number" and tenths > 0, "prompt HeightTenths " .. tostring(tenths))
		check(
			string.find(value.ObjectText, "Douglas Fir", 1, true) ~= nil
				and string.find(value.ObjectText, "$" .. p1, 1, true) ~= nil,
			"prompt ObjectText " .. value.ObjectText
		)

		-- 7. Capture hold (playtester screenshots, V2).
		ctx.phase("7 hold")
		teleport(counterPart())
		if ctx.holdSeconds > 0 then
			emit("HOLD 41 checkout queue ready for capture")
			task.wait(ctx.holdSeconds)
		end

		-- 8. Out of reach (Bay_1, > InteractDistance from the counter): nothing happens.
		ctx.phase("8 reach")
		local plot = plotFolder(R.plotId)
		local receiving = plot and plot:FindFirstChild("Receiving")
		local farBay = receiving and receiving:FindFirstChild("Bay_1")
		check(farBay ~= nil and farBay:IsA("BasePart"), "player plot has no Receiving.Bay_1")
		teleport(farBay :: BasePart)
		prompt("checkout", 0)
		check(snap(R.userId).sales == start.sales and stateOf(counter) == "CheckingOut", "checkout worked out of reach")

		-- 9. Double trigger in the same frame: exactly one sale at the reserved price.
		ctx.phase("9 double")
		teleport(counterPart())
		local before9 = snap(R.userId)
		local responses = 0
		for _ = 1, 2 do
			task.spawn(function()
				invoke("prompt", { userId = R.userId, kind = "checkout", number = 0 })
				responses += 1
			end)
		end
		local answered = poll(function()
			return responses == 2
		end, 3)
		check(answered, "double trigger: " .. responses .. " of 2 prompt responses within 3 s")
		task.wait(ACTION_PAUSE)
		local afterFirst = snap(R.userId)
		check(
			afterFirst.sales == start.sales + 1,
			string.format("double trigger: sales %d -> %d, expected +1", start.sales, afterFirst.sales)
		)
		check(
			afterFirst.cash == before9.cash + p1,
			string.format("double trigger: cash %d -> %d, expected +%d", before9.cash, afterFirst.cash, p1)
		)
		local counterState = stateOf(counter)
		check(
			counterState == "WalkingToCar" or counterState == "WaitingAtCar",
			counter .. " in " .. tostring(counterState) .. " after checkout"
		)

		-- 10. The queued customer moves up and is checked out next.
		ctx.phase("10 second")
		local movedUp = poll(function()
			return stateOf(waiting) == "CheckingOut"
		end, 15)
		check(movedUp, waiting .. " not CheckingOut within 15 s (" .. tostring(stateOf(waiting)) .. ")")
		task.wait(ACTION_PAUSE)
		local waitingVisit = findNpc(npcSnapshot(), waiting)
		check(waitingVisit ~= nil and type(waitingVisit.salePrice) == "number", waiting .. " has no salePrice")
		local p2 = waitingVisit.salePrice
		local before10 = snap(R.userId)
		prompt("checkout", 0)
		local final = snap(R.userId)
		check(final.sales == start.sales + 2, string.format("sales %d -> %d, expected +2", start.sales, final.sales))
		check(
			final.cash == before10.cash + p2,
			string.format("second checkout: cash %d -> %d, expected +%d", before10.cash, final.cash, p2)
		)
		local npcs = npcSnapshot()
		local firstOrder, secondOrder = findNpc(npcs, counter), findNpc(npcs, waiting)
		check(
			firstOrder ~= nil
				and secondOrder ~= nil
				and type(firstOrder.orderNumber) == "number"
				and type(secondOrder.orderNumber) == "number"
				and firstOrder.orderNumber < secondOrder.orderNumber,
			string.format(
				"order numbers not in join order (%s, %s)",
				tostring(firstOrder and firstOrder.orderNumber),
				tostring(secondOrder and secondOrder.orderNumber)
			)
		)
		-- CM2-41CASH: cash from other sources during the step is named, not failed.
		local foreign = final.cash - start.cash - p1 - p2
		if foreign ~= 0 then
			local parts = {}
			for _, entry in final.historyTail do
				if entry.kind ~= "Sale" then
					table.insert(parts, entry.kind .. " " .. entry.amount)
				end
			end
			local tail = if #parts > 0 then table.concat(parts, ", ") else "none in tail"
			emit("NOTE 41 cash outside the checkouts " .. foreign .. ": " .. tail)
		end

		-- 11. Nobody at the counter: the prompt hides.
		ctx.phase("11 hide")
		local hidden = poll(function()
			return not checkoutPrompt().Enabled
		end, 2)
		check(hidden, "checkout prompt still enabled with nobody at the counter")

		return string.format(
			"queue of 2 checked out: +$%d +$%d, sales +2; out of reach and double trigger refused; gap %.1f, up %.3f",
			p1,
			p2,
			gap,
			up
		)
	end
	addStep("41", "CHECKOUT_MANUAL", { "03" }, withNpcCleanup(checkoutStep))

	-- CM2-CHECKOUTCARRY ------------------------------------------------------------------------
	-- Order numbers of R's open customer orders.
	local function openOrders(): { [number]: boolean }
		local numbers = {}
		for _, order in snap(R.userId).customerOrders do
			numbers[order.orderNumber] = true
		end
		return numbers
	end

	-- The one order of R that is not in `known`.
	local function newOrder(known: { [number]: boolean }): number
		local found: number? = nil
		for _, order in snap(R.userId).customerOrders do
			if not known[order.orderNumber] then
				found = order.orderNumber
			end
		end
		check(found ~= nil, "no new customer order after the counter sale")
		return found :: number
	end

	-- A walking customer reaches the counter (as 41) and R serves it there.
	local function serveNext(): number
		local known = openOrders()
		local id = npcVisit(8)
		local limit = 120 + GameConfig.Customers.Npc.BrowseMaxSeconds
		local atCounter = poll(function()
			return stateOf(id) == "CheckingOut"
		end, limit)
		check(atCounter, string.format("%s not CheckingOut within %d s (%s)", id, limit, tostring(stateOf(id))))
		local result = serveCounter()
		check(result == "served", "counter checkout " .. result)
		return newOrder(known)
	end

	local function carryFromSpot(number: number)
		local part = orderPart(R.plotId, "PickupTree_" .. number)
		check(part ~= nil, "PickupTree_" .. number .. " missing")
		teleport(part)
		prompt("carry", number)
		check(heldByR(number), "R does not hold #" .. number .. " after the carry")
	end

	-- Nets and loads R's carried order; returns the cash delta of the load and the expected bonus.
	local function netAndLoad(number: number): (number, number)
		net(number)
		local netted = poll(function()
			local tree = carriedTree()
			return tree ~= nil and tree:GetAttribute("Netted") == true
		end, 3)
		check(netted, "CarriedTree not Netted within 3 s of netting #" .. number)
		local row = findOrder(snap(R.userId), number)
		check(row ~= nil, "order #" .. number .. " gone before loading")
		local summary = invoke("customerOrders", R.userId)
		local data = if type(summary) == "table" and type(summary.data) == "table" then summary.data else summary
		local bonus = if type(data) == "table" and data.electric
			then math.floor(row.salePrice * GameConfig.Netting.ElectricSaleBonus)
			else 0
		local cash = snap(R.userId).cash
		teleport(orderPart(R.plotId, "CustomerCar_" .. number))
		prompt("load", number)
		local after = snap(R.userId)
		check(findOrder(after, number) == nil, "order #" .. number .. " still open after loading")
		return after.cash - cash, bonus
	end

	local function carryStep(): string?
		ctx.phase("0 stale")
		local stale = npcSnapshot()
		if stale.count > 0 then
			emit("NOTE 41b reset " .. stale.count .. " stale customer(s): " .. describeVisits(stale.visits))
			resetCustomers()
		end
		ensureDouglas(3)

		if not GameConfig.Customers.CheckoutCarry then
			ctx.phase("off sale")
			local n = serveNext()
			check(not findOrder(snap(R.userId), n).carried, "switch off: #" .. n .. " carried after the sale")
			local built = poll(function()
				return orderPart(R.plotId, "PickupTree_" .. n) ~= nil
			end, 3)
			check(built, "switch off: PickupTree_" .. n .. " missing within 3 s")
			local onSpot, where = atCounterSpot(R.plotId, n, R.userId)
			check(not onSpot, "switch off: tree on a counter spot (" .. where .. ")")
			return "switch off: pickup row"
		end

		-- a) The sale puts the tree into R's hands.
		ctx.phase("a in hand")
		local n = serveNext()
		check(heldByR(n), "R does not hold #" .. n .. " after the sale: " .. ctx.carrierText(R.userId, n))
		local inHand = poll(function()
			local tree = carriedTree()
			return tree ~= nil and tree:GetAttribute("OrderNumber") == n
		end, 2)
		check(inHand, "CarriedTree.OrderNumber is not #" .. n .. " within 2 s")
		check(orderPart(R.plotId, "PickupTree_" .. n) == nil, "PickupTree_" .. n .. " built for a carried order")
		if ctx.holdSeconds > 0 then
			emit("HOLD 41b tree in hand")
			task.wait(ctx.holdSeconds)
		end

		-- b) Net and load: the sale paid at the counter, the load pays nothing more.
		ctx.phase("b net load")
		local delta, bonus = netAndLoad(n)
		check(delta == bonus, string.format("load of #%d: cash delta %d, expected %d", n, delta, bonus))

		-- c) A tree that waits stands on its counter spot; full hands leave the next sale there.
		ctx.phase("c counter")
		local m = visit(R.userId, 8)
		local mOnSpot, mWhere = false, ""
		local mPlaced = poll(function()
			mOnSpot, mWhere = atCounterSpot(R.plotId, m, R.userId)
			return mOnSpot
		end, 3)
		check(mPlaced, "visit order not on its counter spot within 3 s (" .. mWhere .. ")")
		carryFromSpot(m)
		local k = serveNext()
		check(not findOrder(snap(R.userId), k).carried, "full hands: #" .. k .. " carried")
		check(heldByR(m), "full hands: R no longer holds #" .. m)
		local kWhere = ""
		local kPlaced = poll(function()
			local onSpot, where = atCounterSpot(R.plotId, k, R.userId)
			kWhere = where
			return onSpot
		end, 3)
		check(kPlaced, "full hands: #" .. k .. " not on its counter spot within 3 s (" .. kWhere .. ")")
		local gap = string.match(kWhere, "gap ([%d%.]+)") or "?"

		-- d) Load m, then pick k up from its counter spot.
		ctx.phase("d pick up")
		netAndLoad(m)
		carryFromSpot(k)

		return string.format(
			"in hand #%d, +$%d at load; full hands #%d at counter (gap %s); picked up",
			n,
			delta,
			k,
			gap
		)
	end
	addStep("41b", "CHECKOUT_CARRY", { "03" }, withNpcCleanup(carryStep))
end
