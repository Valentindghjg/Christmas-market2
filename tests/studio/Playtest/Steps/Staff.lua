--!strict
-- Playtest steps 44-50 (full mode): visible staff, energy and the break area (CM2-25/26).
-- Installed by RunPlaytest.execute after Steps/Reviews. Only the shadow S gets staff fixtures
-- (setStaff, setStaffEnergy); the real company R changes only through normal actions. Steps
-- 48 and 50 (part b) check the server side here; their client UI checks (Employees tab, the
-- break-area bar and ghost) are done by the playtester in the client (docs/archive/plans/CM2-25-26b.md).
-- Step details (moved from docs/TEST_PLAN.md, CM2-FAST):
-- `44 STAFF_CASHIER` (CM2-25/26: S orders 4 Douglas Medium and places 3 (one stays in the bay);
-- with `setStaff Cashier 1` and `setStaffEnergy Cashier 100` `Staff_Cashier` in S's `Staff` folder
-- is `OnDuty` within 20 s, its root within 1.5 studs of the staff point, with an `Apron`; customers
-- 8 and 20 on S are served within 90 s (sales +2, `walkedOutCustomers` unchanged) while R's
-- character stays > 40 studs from S's counter), `45 STAFF_BREAK` (S's `BreakArea` has `Pad`,
-- `FireRing`, `Embers`, `Seat_1..3` at the save's `breakArea`; `setStaffEnergy Cashier 21` brings
-- the Cashier to `Resting` within 2 studs of rest point 1 within 30 s and back `OnDuty` with energy
-- ≥ 99 within 90 s), `46 STAFF_LOT_WORKER` (`setStaff LotWorker 1`; one customer (profile 8) on S:
-- its order is loaded within 70 s of the sale (60 + 10 for the CM2-NET1 netting detour) (`loadedOrders` +1 or more, `missedPickups`
-- unchanged); within 90 s at least one new `staff:` placement appears; every new `staff:` placement
-- stands at a sold spot (step 44, 46 or an earlier run's `vacatedSpots`), no two share a spot, and
-- bay Medium drops by their count), `47 STAFF_SAVE_CLEAN` (S's `staffEnergy` whole numbers 0..100,
-- `breakArea` a candidate with rotation 0; `setStaff` 0 for both (and the Netter, CM2-NET3, and Lot Worker 2, CM2-STAFF2) removes every `Staff_*` model and
-- S's staff records within 3 s, no stray Humanoid), `48 EMPLOYEES_TAB` (CM2-25/26 part b, server
-- side: R's summary `staff` lists Cashier, Lot Worker, Lot Manager, Netter (CM2-NET3), Lot Worker 2 (CM2-STAFF2)
-- in order with the config costs, `hiredCount` = R's hired staff, `capacity` 3 (or the HQ's), the Lot Manager
-- `locked` and not hired, `breakArea` = the snapshot's; the playtester checks the tab in the client: "N / 3 hired",
-- five cards (Cashier, Lot Worker, Lot Worker 2, Netter, Lot Manager; CM2-STAFF2), Lot Manager "Locked" and inactive with the locked line, the Cashier button "Hired",
-- "Hire" or "Not enough cash" matching R, `staffNoCashier` iff R has no Cashier, the
-- `breakAreaMove` button). CM2-STAFF2: `46a STAFF_TWO_LOT_WORKERS` (needs 46, shadow S; cleanup always):
-- S staff 0, 4 Douglas Medium ordered and 2 placed, cash 5000, Cashier and Lot Worker 1; `Employee.Hire`
-- LotWorker2 ok (cash 2600), the same request ID `DuplicateRequest`, a new one `AlreadyHired`;
-- `Staff_LotWorker2` within 20 s, summary row 5 hired; with the Lot Worker resting, Lot Worker 2 alone
-- nets (manual) and loads a sold order within 90 s and restocks its spot; two more customers: no two S
-- staff entries share an order, both loaded within 120 s; Lot Worker 2 rests at rest point 5 and returns;
-- cleanup leaves no `Staff_*`. Step 48 client check: the Lot Worker 2 card reads "Does every lot
-- job, like Lot Worker 1." and "One-time cost: $2,400". `49 BREAK_AREA_MOVE` (S: with its Cashier resting (`setStaff Cashier 1`,
-- `setStaffEnergy Cashier 21`), `Staff.MoveBreakArea` to the first other free candidate is ok, S's
-- `BreakArea*` attributes follow within 2 s and the Cashier rests at the new seat within 20 s; (−14,
-- 20) `KeepClear`, (60, 0) `OutsideLot` and the 0.5-grid spot of an S tree `TooClose` leave
-- `breakArea` unchanged; the area moves back and `setStaff Cashier 0`), `50 BREAK_AREA_MODE`
-- (server side: R moves its break area to a free candidate and back through the normal action, the
-- plot follows each time; the playtester first clicks `breakAreaMove` in the client: `BreakAreaBar`
-- and `BreakAreaGhost` exist, the Lot Manager is closed; Cancel removes both and leaves `breakArea`
-- unchanged)
return function(ctx: any)
	local DELIVERY_WAIT = ctx.DELIVERY_WAIT
	local GameConfig = ctx.GameConfig
	local R = ctx.R
	local NpcPath = ctx.NpcPath
	local ReplicatedStorage = ctx.ReplicatedStorage
	local S = ctx.S
	local SIZE = ctx.SIZE
	local act = ctx.act
	local actOk = ctx.actOk
	local addStep = ctx.addStep
	local atCounterSpot = ctx.atCounterSpot
	local advance = ctx.advance
	local awaitDelivery = ctx.awaitDelivery
	local call = ctx.call
	local check = ctx.check
	local counterPart = ctx.counterPart
	local findOrder = ctx.findOrder
	local findStaff = ctx.findStaff
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local realPlayer = ctx.realPlayer
	local snap = ctx.snap
	local staffSnapshot = ctx.staffSnapshot
	local strayHumanoids = ctx.strayHumanoids
	local withNpcCleanup = ctx.withNpcCleanup
	local HttpService = ctx.HttpService -- CM2-STAFF2
	local Staff = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Staff")) :: any
	local Progression = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Progression")) :: any

	local StaffConfig = GameConfig.Staff
	local POST_RADIUS = 1.5
	local SEAT_RADIUS = 2
	local PLAYER_DISTANCE = 40
	local SPOT_TOLERANCE = 0.01

	-- Lot-frame x/z of the trees S sold in steps 44 and 46 (the Lot Worker restocks one of them).
	local soldSpots: { { x: number, z: number } } = {}

	-- A lot-frame point of a plot in world space (at the lot ground's height).
	local function worldPoint(plotId: string?, p: { x: number, z: number }): Vector3
		local plot = plotFolder(plotId)
		check(plot ~= nil and plot:IsA("Model") and plot.PrimaryPart ~= nil, "plot " .. tostring(plotId) .. " missing")
		local center = ((plot :: Model).PrimaryPart :: BasePart).Position
		local w = NpcPath.toWorld({ x = center.X, z = center.Z }, p)
		return Vector3.new(w.x, center.Y, w.z)
	end

	local function flatDistance(a: Vector3, b: Vector3): number
		local dx, dz = a.X - b.X, a.Z - b.Z
		return math.sqrt(dx * dx + dz * dz)
	end

	local function rootOf(model: Model?): BasePart?
		local root = model and model:FindFirstChild("HumanoidRootPart")
		return if root and root:IsA("BasePart") then root else nil
	end

	local function staffState(role: string): string?
		local model = findStaff(S.plotId, role)
		local value = model and model:GetAttribute("StaffState")
		return if type(value) == "string" then value else nil
	end

	-- S's live (non-load) staff record of `role` in staffSnapshot, or nil.
	local function staffEntry(role: string): any
		for _, entry in staffSnapshot().staff do
			if entry.plotId == S.plotId and entry.role == role and entry.companyId ~= nil then
				return entry
			end
		end
		return nil
	end

	-- The placements of `before` that are gone in `after`, added to soldSpots.
	local function noteSold(before: any, after: any): number
		local present: { [string]: boolean } = {}
		for _, placement in after.placements do
			present[placement.placementId] = true
		end
		local count = 0
		for _, placement in before.placements do
			if not present[placement.placementId] and type(placement.x) == "number" then
				table.insert(soldSpots, { x = placement.x, z = placement.z })
				count += 1
			end
		end
		return count
	end

	local function isSoldSpot(x: number?, z: number?): boolean
		if type(x) ~= "number" or type(z) ~= "number" then
			return false
		end
		for _, spot in soldSpots do
			if math.abs(spot.x - x) <= SPOT_TOLERANCE and math.abs(spot.z - z) <= SPOT_TOLERANCE then
				return true
			end
		end
		return false
	end

	local function staffPlacements(snapshot: any): { any }
		local list = {}
		for _, placement in snapshot.placements do
			if string.sub(placement.placementId, 1, 6) == "staff:" then
				table.insert(list, placement)
			end
		end
		return list
	end

	local function bayMedium(snapshot: any): number
		local total = 0
		for _, bay in snapshot.bays do
			total += bay.counts[SIZE] or 0
		end
		return total
	end

	-- R's character stays away from S's counter, so only the Cashier can serve there.
	local function assertPlayerAway()
		local root = rootOf(realPlayer().Character)
		check(root ~= nil, "player has no HumanoidRootPart")
		local distance = ((root :: BasePart).Position - counterPart(S.plotId).Position).Magnitude
		check(distance > PLAYER_DISTANCE, string.format("player %.1f studs from S's counter", distance))
	end

	-- Step 44: a hired Cashier walks to the counter and checks out a queue of two alone.
	local function staffCashierStep(): string
		call("pauseCustomers", true)
		table.clear(soldSpots)
		local data = orderTrees(S.userId, 4)
		advance(DELIVERY_WAIT)
		awaitDelivery(S.userId, data.orderId)
		for _ = 1, 3 do
			placeOne(S.userId, data.bay)
		end
		call("setStaff", { employeeId = "Cashier", count = 1 })
		call("setStaffEnergy", { employeeId = "Cashier", energy = 100 })
		local post = worldPoint(S.plotId, NpcPath.staffPoint())
		local onDuty = poll(function()
			local root = rootOf(findStaff(S.plotId, "Cashier"))
			return staffState("Cashier") == "OnDuty"
				and root ~= nil
				and flatDistance((root :: BasePart).Position, post) <= POST_RADIUS
		end, 20)
		check(onDuty, "Staff_Cashier not OnDuty at the counter within 20 s (" .. tostring(staffState("Cashier")) .. ")")
		local cashier = findStaff(S.plotId, "Cashier") :: Model
		check(cashier:FindFirstChild("Apron") ~= nil, "Staff_Cashier has no Apron")
		assertPlayerAway()
		local before = snap(S.userId)
		call("npcVisit", { userId = S.userId, profile = 8 })
		call("npcVisit", { userId = S.userId, profile = 20 })
		local served = poll(function()
			assertPlayerAway()
			return snap(S.userId).sales >= before.sales + 2
		end, 90 + GameConfig.Customers.Npc.BrowseMaxSeconds)
		local after = snap(S.userId)
		check(
			served,
			string.format(
				"S sales %d -> %d within %d s, expected +2",
				before.sales,
				after.sales,
				90 + GameConfig.Customers.Npc.BrowseMaxSeconds
			)
		)
		check(after.sales == before.sales + 2, "S sold more than the two customers")
		-- CM2-CHECKOUTCARRY: a Cashier sale waits uncarried on its counter spot.
		if GameConfig.Customers.CheckoutCarry then
			local known: { [number]: boolean } = {}
			for _, order in before.customerOrders do
				known[order.orderNumber] = true
			end
			for _, order in after.customerOrders do
				local number = order.orderNumber
				if not known[number] then
					local where = ""
					local onSpot = poll(function()
						local placed, text = atCounterSpot(S.plotId, number, S.userId)
						where = text
						local row = findOrder(snap(S.userId), number)
						return placed and row ~= nil and not row.carried
					end, 3)
					check(onSpot, "Cashier sale #" .. number .. " not uncarried on its counter spot (" .. where .. ")")
				end
			end
		end
		check(
			after.walkedOutCustomers == before.walkedOutCustomers,
			string.format("walkedOutCustomers %d -> %d", before.walkedOutCustomers, after.walkedOutCustomers)
		)
		local sold = noteSold(before, after)
		check(sold == 2, sold .. " sold spot(s) recorded, expected 2")
		return string.format("Cashier on duty, served 2 customers, sales %d -> %d", before.sales, after.sales)
	end

	-- Step 45: the break area stands at the saved spot; a tired Cashier rests and returns.
	local function staffBreakStep(): string
		local area = snap(S.userId).breakArea
		check(type(area) == "table", "S snapshot has no breakArea")
		local plot = plotFolder(S.plotId)
		local model = plot and plot:FindFirstChild("BreakArea")
		check(model ~= nil and model:IsA("Model"), "BreakArea missing on S")
		local art = (model :: Model):GetAttribute("BreakArt") == true
		local names = if art
			then { "Embers", "ArtRoot" }
			else { "Pad", "FireRing", "Embers", "Seat_1", "Seat_2", "Seat_3" }
		for _, name in names do
			local part = (model :: Model):FindFirstChild(name, true)
			check(part ~= nil and part:IsA("BasePart"), "BreakArea." .. name .. " missing")
		end
		check(
			(model :: Model):GetAttribute("AreaX") == area.x
				and (model :: Model):GetAttribute("AreaZ") == area.z
				and (model :: Model):GetAttribute("AreaRotation") == area.rotation,
			"BreakArea attributes differ from the save's breakArea"
		)
		local spotPart = (model :: Model):FindFirstChild(if art then "ArtRoot" else "Pad", true) :: BasePart
		local centre = worldPoint(S.plotId, { x = area.x, z = area.z })
		check(
			flatDistance(spotPart.Position, centre) <= SPOT_TOLERANCE,
			"BreakArea." .. spotPart.Name .. " is not at the saved spot"
		)
		call("setStaffEnergy", { employeeId = "Cashier", energy = 21 })
		local seat = worldPoint(S.plotId, Staff.restPoint(area, "Cashier"))
		local resting = poll(function()
			local root = rootOf(findStaff(S.plotId, "Cashier"))
			return staffState("Cashier") == "Resting"
				and root ~= nil
				and flatDistance((root :: BasePart).Position, seat) <= SEAT_RADIUS
		end, 30)
		check(resting, "Cashier not Resting at rest point 1 within 30 s (" .. tostring(staffState("Cashier")) .. ")")
		local back = poll(function()
			local entry = staffEntry("Cashier")
			return staffState("Cashier") == "OnDuty" and entry ~= nil and entry.energy >= 99
		end, 90)
		local entry = staffEntry("Cashier")
		check(
			back,
			string.format(
				"Cashier not back OnDuty with energy >= 99 within 90 s (%s, energy %s)",
				tostring(staffState("Cashier")),
				tostring(entry and entry.energy)
			)
		)
		return string.format("rested at (%.1f, %.1f), back on duty with energy %.1f", area.x, area.z, entry.energy)
	end

	-- Step 46: the Lot Worker loads the new order and restocks sold spots from the bays. It
	-- restocks every known sold spot while a bay holds the size (Amendment 2), so only staff
	-- placements new in this step count.
	local function staffLotWorkerStep(): string
		call("pauseCustomers", true)
		local before = snap(S.userId)
		for _, spot in before.vacatedSpots do
			table.insert(soldSpots, { x = spot.x, z = spot.z })
		end
		local knownStaff: { [string]: boolean } = {}
		for _, placement in staffPlacements(before) do
			knownStaff[placement.placementId] = true
		end
		local function newStaff(snapshot: any): { any }
			local list = {}
			for _, placement in staffPlacements(snapshot) do
				if not knownStaff[placement.placementId] then
					table.insert(list, placement)
				end
			end
			return list
		end
		call("setStaff", { employeeId = "LotWorker", count = 1 })
		call("setStaffEnergy", { employeeId = "LotWorker", energy = 100 })
		local known: { [number]: boolean } = {}
		for _, order in before.customerOrders do
			known[order.orderNumber] = true
		end
		call("npcVisit", { userId = S.userId, profile = 8 })
		local orderNumber: number? = nil
		local afterSale: any = nil
		local sold = poll(function()
			local snapshot = snap(S.userId)
			if snapshot.sales <= before.sales then
				return false
			end
			afterSale = snapshot
			for _, order in snapshot.customerOrders do
				if not known[order.orderNumber] then
					orderNumber = order.orderNumber
				end
			end
			return true
		end, 90 + GameConfig.Customers.Npc.BrowseMaxSeconds)
		check(
			sold,
			string.format(
				"the Cashier did not sell to the customer within %d s",
				90 + GameConfig.Customers.Npc.BrowseMaxSeconds
			)
		)
		noteSold(before, afterSale)
		-- CM2-CHECKOUTCARRY: the sold tree waits on its counter spot for the Lot Worker.
		if GameConfig.Customers.CheckoutCarry and orderNumber ~= nil then
			local number = orderNumber :: number
			local where = ""
			local onSpot = poll(function()
				local placed, text = atCounterSpot(S.plotId, number, S.userId)
				where = text
				return placed
			end, 3)
			check(onSpot, "Cashier sale #" .. number .. " not on its counter spot (" .. where .. ")")
		end
		local loaded = poll(function()
			local snapshot = snap(S.userId)
			return (orderNumber == nil or findOrder(snapshot, orderNumber :: number) == nil)
				and snapshot.loadedOrders >= before.loadedOrders + 1
		end, 70) -- CM2-NET1: +10 s for the netting detour
		local afterLoad = snap(S.userId)
		check(
			loaded,
			string.format(
				"order %s not loaded within 70 s (loadedOrders %d -> %d)",
				tostring(orderNumber),
				before.loadedOrders,
				afterLoad.loadedOrders
			)
		)
		check(afterLoad.missedPickups == before.missedPickups, "missedPickups changed")
		local restocked = poll(function()
			return #newStaff(snap(S.userId)) >= 1
		end, 90)
		local final = snap(S.userId)
		local list = newStaff(final)
		check(
			restocked,
			string.format(
				"no new staff placement within 90 s (sold spots %d, bay Medium %d)",
				#soldSpots,
				bayMedium(final)
			)
		)
		for index, placement in list do
			check(
				isSoldSpot(placement.x, placement.z),
				string.format(
					"staff placement %s at (%.1f, %.1f) is not a sold spot",
					placement.placementId,
					placement.x,
					placement.z
				)
			)
			for other = index + 1, #list do
				local second = list[other]
				check(
					not (
							math.abs(second.x - placement.x) <= SPOT_TOLERANCE
							and math.abs(second.z - placement.z) <= SPOT_TOLERANCE
						),
					string.format("two staff placements at (%.1f, %.1f)", placement.x, placement.z)
				)
			end
		end
		check(
			bayMedium(final) == bayMedium(before) - #list,
			string.format(
				"S bay Medium %d -> %d with %d staff placement(s)",
				bayMedium(before),
				bayMedium(final),
				#list
			)
		)
		return string.format(
			"order %s loaded, %d restocked from the bays (Medium %d -> %d)",
			tostring(orderNumber),
			#list,
			bayMedium(before),
			bayMedium(final)
		)
	end

	-- Step 46a (CM2-STAFF2): the second Lot Worker is hired once, works alone, never shares an
	-- order with the first and rests at rest point 5. Cleanup always runs; a failure is rethrown.
	local function staffGone(): boolean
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
	end

	local function errorOf(response: any): string
		return tostring(type(response) == "table" and response.errorCode or response)
	end

	-- Order numbers of `snapshot` not in `known`.
	local function newOrders(snapshot: any, known: { [number]: boolean }): { number }
		local list = {}
		for _, order in snapshot.customerOrders do
			if not known[order.orderNumber] then
				table.insert(list, order.orderNumber)
			end
		end
		return list
	end

	local function knownOrders(snapshot: any): { [number]: boolean }
		local known = {}
		for _, order in snapshot.customerOrders do
			known[order.orderNumber] = true
		end
		return known
	end

	local function twoLotWorkersBody(): string
		-- (1) fixtures.
		call("pauseCustomers", true)
		for _, role in { "Cashier", "LotWorker", "LotWorker2", "Netter" } do
			call("setStaff", { employeeId = role, count = 0 })
		end
		local data = orderTrees(S.userId, 4)
		advance(DELIVERY_WAIT)
		awaitDelivery(S.userId, data.orderId)
		for _ = 1, 2 do
			placeOne(S.userId, data.bay)
		end
		call("setProgression", { cash = 5000 })
		call("setStaff", { employeeId = "Cashier", count = 1 })
		call("setStaff", { employeeId = "LotWorker", count = 1 })
		call("setStaffEnergy", { employeeId = "Cashier", energy = 100 })
		call("setStaffEnergy", { employeeId = "LotWorker", energy = 100 })
		-- (2) the hire debits once.
		local requestId = "staff2-" .. HttpService:GenerateGUID(false)
		local hired = act(S.userId, "Employee.Hire", { employeeId = "LotWorker2" }, requestId)
		check(type(hired) == "table" and hired.ok == true, "Employee.Hire LotWorker2 failed: " .. errorOf(hired))
		check(snap(S.userId).cash == 2600, "S cash " .. snap(S.userId).cash .. " after the hire, expected 2600")
		local replay = act(S.userId, "Employee.Hire", { employeeId = "LotWorker2" }, requestId)
		check(errorOf(replay) == "DuplicateRequest", "replay returned " .. errorOf(replay))
		check(snap(S.userId).cash == 2600, "S cash moved on the replay")
		local again =
			act(S.userId, "Employee.Hire", { employeeId = "LotWorker2" }, "staff2-" .. HttpService:GenerateGUID(false))
		check(errorOf(again) == "AlreadyHired", "second hire returned " .. errorOf(again))
		-- (3) the avatar and the summary row.
		local appeared = poll(function()
			local model = findStaff(S.plotId, "LotWorker2")
			return model ~= nil and model:GetAttribute("StaffRole") == "LotWorker2"
		end, 20)
		check(appeared, "no Staff_LotWorker2 with StaffRole LotWorker2 within 20 s")
		local summary = actOk(S.userId, "Company.GetSummary", {})
		local row = summary.staff and summary.staff.roles and summary.staff.roles[5]
		check(row ~= nil and row.id == "LotWorker2" and row.hired == true, "summary row 5 is not LotWorker2 hired")
		-- (4) Lot Worker 1 rests; Lot Worker 2 alone nets, loads and restocks.
		call("setStaffEnergy", { employeeId = "LotWorker", energy = 21 })
		check(
			poll(function()
				return staffState("LotWorker") == "Resting"
			end, 30),
			"the Lot Worker is not Resting within 30 s (" .. tostring(staffState("LotWorker")) .. ")"
		)
		local before = snap(S.userId)
		local known = knownOrders(before)
		local knownStaff: { [string]: boolean } = {}
		for _, placement in staffPlacements(before) do
			knownStaff[placement.placementId] = true
		end
		call("npcVisit", { userId = S.userId, profile = 8 })
		local saleWait = 90 + GameConfig.Customers.Npc.BrowseMaxSeconds
		local orderNumber: number? = nil
		local afterSale: any = nil
		check(
			poll(function()
				local snapshot = snap(S.userId)
				local list = newOrders(snapshot, known)
				if #list == 0 then
					return false
				end
				orderNumber = list[1]
				afterSale = snapshot
				return true
			end, saleWait),
			string.format("no sale on S within %d s", saleWait)
		)
		local number = orderNumber :: number
		-- The sold spot: the placement of `before` that is gone after the sale.
		local present: { [string]: boolean } = {}
		for _, placement in afterSale.placements do
			present[placement.placementId] = true
		end
		local soldSpot: any = nil
		for _, placement in before.placements do
			if not present[placement.placementId] and type(placement.x) == "number" then
				soldSpot = { x = placement.x, z = placement.z }
			end
		end
		check(soldSpot ~= nil, "no sold spot found for order #" .. number)
		local held, netted = false, false
		local loaded = poll(function()
			local entry = staffEntry("LotWorker2")
			if entry ~= nil and entry.orderNumber == number then
				held = true
			end
			local order = findOrder(snap(S.userId), number)
			-- nil: loaded between two polls (a load needs a netted order)
			if order == nil or order.netted == true then
				netted = true
			end
			return order == nil
		end, 90)
		local afterLoad = snap(S.userId)
		check(held, "Lot Worker 2 never held order #" .. number)
		check(netted, "order #" .. number .. " was never netted")
		check(loaded, "order #" .. number .. " not loaded within 90 s")
		check(afterLoad.loadedOrders == before.loadedOrders + 1, "loadedOrders did not rise by 1")
		check(afterLoad.missedPickups == before.missedPickups, "missedPickups changed")
		local bayBefore = bayMedium(afterSale)
		local restocked = poll(function()
			for _, placement in staffPlacements(snap(S.userId)) do
				if
					not knownStaff[placement.placementId]
					and math.abs(placement.x - soldSpot.x) <= SPOT_TOLERANCE
					and math.abs(placement.z - soldSpot.z) <= SPOT_TOLERANCE
				then
					return true
				end
			end
			return false
		end, 90)
		check(
			restocked,
			string.format("no staff placement on the sold spot (%.1f, %.1f) within 90 s", soldSpot.x, soldSpot.z)
		)
		local bayAfter = bayMedium(snap(S.userId))
		check(bayAfter == bayBefore - 1, string.format("S bay Medium %d -> %d, expected -1", bayBefore, bayAfter))
		-- (5) both Lot Workers work; they never share an order.
		call("setStaffEnergy", { employeeId = "LotWorker", energy = 100 })
		local beforePair = snap(S.userId)
		local knownPair = knownOrders(beforePair)
		call("npcVisit", { userId = S.userId, profile = 8 })
		call("npcVisit", { userId = S.userId, profile = 8 })
		local shared: number? = nil
		local pairOrders: { number } = {}
		local bothLoaded = poll(function()
			local seen: { [number]: boolean } = {}
			for _, entry in staffSnapshot().staff do
				if entry.plotId == S.plotId and entry.companyId ~= nil and type(entry.orderNumber) == "number" then
					if seen[entry.orderNumber] then
						shared = entry.orderNumber
					end
					seen[entry.orderNumber] = true
				end
			end
			local snapshot = snap(S.userId)
			for _, n in newOrders(snapshot, knownPair) do
				if table.find(pairOrders, n) == nil then
					table.insert(pairOrders, n)
				end
			end
			return #pairOrders >= 2
				and findOrder(snapshot, pairOrders[1]) == nil
				and findOrder(snapshot, pairOrders[2]) == nil
		end, 120 + GameConfig.Customers.Npc.BrowseMaxSeconds)
		check(shared == nil, "two S staff entries held order #" .. tostring(shared))
		check(bothLoaded, string.format("%d new order(s), not both loaded within 120 s", #pairOrders))
		-- (6) Lot Worker 2 rests at rest point 5 and returns.
		call("setStaffEnergy", { employeeId = "LotWorker2", energy = 21 })
		local seat = worldPoint(S.plotId, Staff.restPoint(snap(S.userId).breakArea, "LotWorker2"))
		local rested = poll(function()
			local root = rootOf(findStaff(S.plotId, "LotWorker2"))
			return staffState("LotWorker2") == "Resting"
				and root ~= nil
				and flatDistance((root :: BasePart).Position, seat) <= SEAT_RADIUS
		end, 30)
		check(
			rested,
			"Lot Worker 2 not Resting at rest point 5 within 30 s (" .. tostring(staffState("LotWorker2")) .. ")"
		)
		local back = poll(function()
			local entry = staffEntry("LotWorker2")
			local state = staffState("LotWorker2")
			return entry ~= nil
				and entry.energy >= 99
				and state ~= nil
				and state ~= "Resting"
				and state ~= "WalkingToBreak"
		end, 90)
		check(back, "Lot Worker 2 not back at work with energy >= 99 within 90 s")
		return string.format(
			"Lot Worker 2 hired for $2,400, order #%d netted, loaded and restocked alone, orders #%s and #%s loaded apart, rested at rest point 5",
			number,
			tostring(pairOrders[1]),
			tostring(pairOrders[2])
		)
	end

	-- (7) cleanup: S keeps no staff (its save persists across Play sessions).
	local function twoLotWorkersStep(): string
		local ok, result = pcall(twoLotWorkersBody)
		for _, role in { "LotWorker2", "LotWorker", "Cashier" } do
			call("setStaff", { employeeId = role, count = 0 })
		end
		local gone = poll(staffGone, 3)
		if not ok then
			error(result, 0)
		end
		check(gone, "Staff_* left on S after cleanup")
		return result
	end

	-- Step 47: energy and break area are saved; letting staff go leaves nothing behind.
	local function staffSaveCleanStep(): string
		local snapshot = snap(S.userId)
		for _, role in StaffConfig.Roles do
			local energy = snapshot.staffEnergy[role]
			check(
				type(energy) == "number" and energy == math.floor(energy) and energy >= 0 and energy <= 100,
				"staffEnergy." .. role .. " is " .. tostring(energy)
			)
		end
		local area = snapshot.breakArea
		local candidate = false
		for _, spot in StaffConfig.BreakArea.Candidates do
			if spot.x == area.x and spot.z == area.z then
				candidate = true
			end
		end
		check(candidate and area.rotation == 0, "breakArea is not a candidate spot with rotation 0")
		call("setStaff", { employeeId = "LotWorker", count = 0 })
		call("setStaff", { employeeId = "Cashier", count = 0 })
		call("setStaff", { employeeId = "Netter", count = 0 }) -- CM2-NET3
		call("setStaff", { employeeId = "LotWorker2", count = 0 }) -- CM2-STAFF2
		local function leftover(): string?
			local plot = plotFolder(S.plotId)
			local folder = plot and plot:FindFirstChild("Staff")
			if folder then
				for _, child in folder:GetChildren() do
					if string.sub(child.Name, 1, 6) == "Staff_" then
						return child.Name .. " still on S"
					end
				end
			end
			for _, entry in staffSnapshot().staff do
				if entry.plotId == S.plotId and entry.companyId ~= nil then
					return entry.staffId .. " still in staffSnapshot"
				end
			end
			return nil
		end
		local gone = poll(function()
			return leftover() == nil
		end, 3)
		check(gone, tostring(leftover()))
		local stray = strayHumanoids()
		check(stray == 0, stray .. " Humanoid(s) outside player characters")
		return string.format(
			"energy %d/%d saved, break area (%.1f, %.1f), staff gone",
			snapshot.staffEnergy.Cashier,
			snapshot.staffEnergy.LotWorker,
			area.x,
			area.z
		)
	end

	-- Part b (CM2-25-26b) --------------------------------------------------------------------

	-- = Staff.Roles order; CM2-NET3: Netter; CM2-STAFF2: LotWorker2; CM2-G9d-b: Cashier2/3
	local ROLE_ORDER = { "Cashier", "LotWorker", "LotManager", "Netter", "LotWorker2", "Cashier2", "Cashier3" }
	local MOVE_SYNC_SECONDS = 2
	local MOVE_REST_SECONDS = 20

	local function snapHalf(value: number): number
		return math.floor(value * 2 + 0.5) / 2
	end

	-- The break-area check input of a company: its displayed trees and its plot's lot level.
	local function layoutOf(plotId: string?, snapshot: any): any
		local trees = {}
		for _, placement in snapshot.placements do
			if type(placement.x) == "number" and type(placement.z) == "number" then
				table.insert(trees, { x = placement.x, z = placement.z, sizeId = placement.sizeId })
			end
		end
		local plot = plotFolder(plotId)
		local level = plot and plot:GetAttribute("LotExpansionLevel")
		return { lotExpansion = if type(level) == "number" then level else 0, trees = trees }
	end

	-- The first break-area candidate that differs from `current` and is free in `input`.
	local function otherCandidate(input: any, current: any): any
		for _, spot in StaffConfig.BreakArea.Candidates do
			if (spot.x ~= current.x or spot.z ~= current.z) and Staff.checkBreakArea(input, spot.x, spot.z) then
				return { x = spot.x, z = spot.z, rotation = 0 }
			end
		end
		return nil
	end

	local function sameArea(a: any, b: any): boolean
		return type(a) == "table" and type(b) == "table" and a.x == b.x and a.z == b.z and a.rotation == b.rotation
	end

	local function areaText(area: any): string
		return string.format("(%s, %s, %s)", tostring(area.x), tostring(area.z), tostring(area.rotation))
	end

	-- The plot's BreakArea attributes show `area`.
	local function plotShows(plotId: string?, area: any): boolean
		local plot = plotFolder(plotId)
		return plot ~= nil
			and plot:GetAttribute("BreakAreaX") == area.x
			and plot:GetAttribute("BreakAreaZ") == area.z
			and plot:GetAttribute("BreakAreaRotation") == area.rotation
	end

	-- Step 48 (server side): R's summary carries the Employees tab's staff table.
	local function employeesTabStep(): string
		local data = actOk(R.userId, "Company.GetSummary", {})
		local staff = data.staff
		check(type(staff) == "table" and type(staff.roles) == "table", "summary has no staff table")
		check(#staff.roles == #ROLE_ORDER, #staff.roles .. " staff roles, expected " .. #ROLE_ORDER)
		for index, id in ROLE_ORDER do
			local entry = staff.roles[index]
			check(entry.id == id, string.format("staff role %d is %s, expected %s", index, tostring(entry.id), id))
			check(
				entry.hireCost == GameConfig.Employees[id].hireCost,
				string.format("%s hireCost %s", id, tostring(entry.hireCost))
			)
		end
		local snapshot = snap(R.userId)
		local hired = 0
		for _, role in StaffConfig.Roles do
			hired += snapshot.staff[role] or 0
		end
		check(staff.hiredCount == hired, string.format("hiredCount %s, R has %d", tostring(staff.hiredCount), hired))
		-- CM2-G9a: the capacity of R's HQ tier (R and S are HQ 1, so the Lot Manager stays locked).
		local capacity = Progression.employeeCapacity({ progression = data.plot })
		check(staff.capacity == capacity, string.format("capacity %s, expected %d", tostring(staff.capacity), capacity))
		local manager = staff.roles[3]
		check(manager.locked == true and manager.hired == false, "the Lot Manager is not locked and unhired")
		local cashier = staff.roles[1]
		check(
			(cashier.hired == true) == ((snapshot.staff.Cashier or 0) >= 1),
			"Cashier hired flag differs from the snapshot"
		)
		check(sameArea(staff.breakArea, snapshot.breakArea), "summary breakArea differs from the snapshot")
		return string.format(
			"%d / %d hired, Cashier %s, Lot Manager locked (client UI checks by the playtester), %d roles",
			hired,
			capacity,
			if cashier.hired then "hired" else "not hired",
			#staff.roles
		)
	end

	-- Step 49: S moves its break area; the resting Cashier walks to the new seat; refusals change
	-- nothing; the area moves back.
	local function breakAreaMoveStep(): string
		call("setStaff", { employeeId = "Cashier", count = 1 })
		check(
			poll(function()
				return staffEntry("Cashier") ~= nil
			end, 10),
			"S's Cashier did not appear within 10 s"
		)
		call("setStaffEnergy", { employeeId = "Cashier", energy = 21 })
		check(
			poll(function()
				return staffState("Cashier") == "Resting"
			end, 45),
			"S's Cashier not Resting within 45 s (" .. tostring(staffState("Cashier")) .. ")"
		)
		local before = snap(S.userId)
		local start = before.breakArea
		local input = layoutOf(S.plotId, before)
		local area = otherCandidate(input, start)
		check(area ~= nil, "no other free break-area candidate on S")
		actOk(S.userId, "Staff.MoveBreakArea", area)
		check(
			poll(function()
				return plotShows(S.plotId, area)
			end, MOVE_SYNC_SECONDS),
			"S's BreakArea attributes do not show " .. areaText(area) .. " within 2 s"
		)
		check(sameArea(snap(S.userId).breakArea, area), "S breakArea is not " .. areaText(area))
		local seat = worldPoint(S.plotId, Staff.restPoint(area, "Cashier"))
		local rests = poll(function()
			local root = rootOf(findStaff(S.plotId, "Cashier"))
			return staffState("Cashier") == "Resting"
				and root ~= nil
				and flatDistance((root :: BasePart).Position, seat) <= SEAT_RADIUS
		end, MOVE_REST_SECONDS)
		check(rests, "Cashier not Resting at the new seat within 20 s (" .. tostring(staffState("Cashier")) .. ")")
		local function refused(x: number, z: number, code: string)
			local response = act(S.userId, "Staff.MoveBreakArea", { x = x, z = z, rotation = 0 })
			local got = if type(response) == "table" then response.errorCode else response
			check(
				type(response) == "table" and response.ok ~= true and got == code,
				string.format(
					"move to (%s, %s) returned %s, expected %s",
					tostring(x),
					tostring(z),
					tostring(got),
					code
				)
			)
			check(sameArea(snap(S.userId).breakArea, area), "breakArea changed by a refused move (" .. code .. ")")
		end
		refused(-14, 20, "KeepClear")
		refused(60, 0, "OutsideLot")
		local probe = nil
		for _, tree in input.trees do
			local x, z = snapHalf(tree.x), snapHalf(tree.z)
			local _, code = Staff.checkBreakArea(input, x, z)
			if code == "TooClose" then
				probe = { x = x, z = z }
				break
			end
		end
		check(probe ~= nil, "no S tree for the TooClose probe (" .. #input.trees .. " trees)")
		refused(probe.x, probe.z, "TooClose")
		actOk(S.userId, "Staff.MoveBreakArea", { x = start.x, z = start.z, rotation = start.rotation })
		check(sameArea(snap(S.userId).breakArea, start), "S breakArea not restored to " .. areaText(start))
		check(
			poll(function()
				return plotShows(S.plotId, start)
			end, MOVE_SYNC_SECONDS),
			"S's BreakArea attributes not restored within 2 s"
		)
		call("setStaff", { employeeId = "Cashier", count = 0 })
		return string.format(
			"moved %s -> %s, Cashier rested there; KeepClear, OutsideLot, TooClose at (%.1f, %.1f) refused; restored",
			areaText(start),
			areaText(area),
			probe.x,
			probe.z
		)
	end

	-- Step 50 (server side): R moves its break area to a free candidate and back through the
	-- normal action; the plot follows. The bar, the ghost and Cancel are client UI checks.
	local function breakAreaModeStep(): string
		local snapshot = snap(R.userId)
		local start = snapshot.breakArea
		local area = otherCandidate(layoutOf(R.plotId, snapshot), start)
		check(area ~= nil, "no other free break-area candidate on R")
		actOk(R.userId, "Staff.MoveBreakArea", area)
		check(sameArea(snap(R.userId).breakArea, area), "R breakArea is not " .. areaText(area))
		check(
			poll(function()
				return plotShows(R.plotId, area)
			end, MOVE_SYNC_SECONDS),
			"R's BreakArea attributes do not show " .. areaText(area) .. " within 2 s"
		)
		actOk(R.userId, "Staff.MoveBreakArea", { x = start.x, z = start.z, rotation = start.rotation })
		check(sameArea(snap(R.userId).breakArea, start), "R breakArea not restored to " .. areaText(start))
		check(
			poll(function()
				return plotShows(R.plotId, start)
			end, MOVE_SYNC_SECONDS),
			"R's BreakArea attributes not restored within 2 s"
		)
		return string.format(
			"R moved %s -> %s and back (client UI checks by the playtester)",
			areaText(start),
			areaText(area)
		)
	end

	addStep("44", "STAFF_CASHIER", { "03" }, withNpcCleanup(staffCashierStep))
	addStep("45", "STAFF_BREAK", { "44" }, staffBreakStep)
	addStep("46", "STAFF_LOT_WORKER", { "44" }, withNpcCleanup(staffLotWorkerStep))
	addStep("46a", "STAFF_TWO_LOT_WORKERS", { "46" }, withNpcCleanup(twoLotWorkersStep)) -- CM2-STAFF2
	addStep("47", "STAFF_SAVE_CLEAN", { "44" }, staffSaveCleanStep)
	addStep("48", "EMPLOYEES_TAB", { "02a" }, employeesTabStep)
	addStep("49", "BREAK_AREA_MOVE", { "03" }, breakAreaMoveStep)
	addStep("50", "BREAK_AREA_MODE", { "02a" }, breakAreaModeStep)
end
