--!strict
-- Playtest steps 37-40, 78, 83 and 84 (full mode) and their helpers: walking customers (CM2-N1). Since
-- CM2-N2 the player checks out the customer at the counter by prompt (serveCounter).
-- Installed by RunPlaytest.execute (CM2-RF).
-- Step details (moved from docs/TEST_PLAN.md, CM2-FAST):
-- `37 NPC_WALK` (CM2-N1: walking customers 8 and 20, then 32, on R's plot each walk the 10 states
-- with 0 snaps; while walking to the tree up to checkout the placement is reserved, the tree model
-- shows `Reserved` and `NpcCarried`; the order uses the visit's parking space, `CustomerCar_<n>`
-- replaces the `VisitCar_`, the avatar waits within 3 studs of its door; after a player loads the
-- tree the NPC is gone within 5 s; sales +3 and nothing left), `38 NPC_GIVE_UP` (profile 5 walks
-- out (every species on R's lot at its maximum price during this part, restored after; CM2-SALE2
-- A1): Browsing, WalkingOut, Departing within 90 s, its browse looks at >= 2 trees (2 Douglas
-- shown) with no snapped look (CM2-BROWSE), visits +1, abandoned +1; profile 8 gives up while carrying:
-- the tree is unreserved and visible within 3 s, sales unchanged), `39 NPC_REJOIN_CLEANUP` (a
-- rejoin removes the reserved customer, its car and the reservation within 5 s; no stray Humanoid),
-- `40 NPC_REAL_ARRIVAL` (CM2-N1 fix round 1: with 2 Douglas Medium shown, `npcNextArrival {userId,
-- 8}` and unpaused customers bring a live arrival with customer number 8 on R's plot within 12 s;
-- it walks the 10 states with 0 snaps, the player loads its order and sales rise by at least 1),
-- `78 NPC_ONE_SPACE` (CM2-PARK: R on parking tier 1 shows Parking_1, CarPark_DriveL (no DriveR),
-- sign and lamps, lamp heads with NightLight; while customer 8 holds space 1 the live car 20 is held (npcSnapshot
-- `held`), no second visit; once 8 is loaded, 20 arrives on space 1 within 12 s, the hold ends,
-- drive-pasts unchanged; R back on tier 4, also on failure), `83 NPC_BROWSE` (CM2-BROWSE: with 4
-- Douglas shown and NPC/player collision groups non-collidable, customer 8 past Browsing within
-- 90 s planned 2-4 stops, looked at each once (distinct), the chosen tree last, every look within
-- ArriveRadius + 0.5 studs of its spot and not snapped, 0 snaps), `84 NPC_BROWSE_PERF`
-- (CM2-BROWSE: with 12 Douglas shown, 4 real customers on R's plot (8, 20, 32, 8) and
-- `npcLoadTest {seconds = 20, staff = false}` on plots 2-6 (24 NPCs): serverOk (<= 16 ms), 0 load
-- snaps, 0 load NPCs left, R's 4 visits still live and no customer snap meanwhile)
-- Waits that cover a spawned customer passing Browsing add `Npc.BrowseMaxSeconds` (CM2-BROWSE);
-- step 37's 150-s wave deadline stays.
-- Step 37 first checks that each plot's `StarterSalesTent` lies within KeepClear `Stand` ± 0.5
-- (AABB over every part's corners) and is lot-aligned (±1°), with every part in `LotStructure`, and
-- that the player's character parts are in `PlayerCharacter`; a snap FAIL lists the visit's
-- snap-log entries.
-- CM2-N2: steps 37, 40 and 41 and soak 03 check out the customer at R's counter by prompt
-- (`serveCounter`: teleport to `CheckoutCounter.CounterBase`, then `prompt("checkout", 0)`), never
-- with a fixture Cashier; in soak mode the shadow has a Cashier hired (`setStaff`), and cleanup
-- sets the shadow's Cashier back to 0.
return function(ctx: any)
	local ArtLibrary = ctx.ArtLibrary
	local Customers = ctx.Customers
	local DELIVERY_WAIT = ctx.DELIVERY_WAIT
	local GameConfig = ctx.GameConfig
	local NPC_FULL_PATH = ctx.NPC_FULL_PATH
	local NPC_RESERVED_STATES = ctx.NPC_RESERVED_STATES
	local NpcPath = ctx.NpcPath
	local POLL_INTERVAL = ctx.POLL_INTERVAL
	local PricingService = ctx.PricingService
	local R = ctx.R
	local SIZE = ctx.SIZE
	local SPECIES = ctx.SPECIES
	local actOk = ctx.actOk
	local addStep = ctx.addStep
	local advance = ctx.advance
	local awaitDelivery = ctx.awaitDelivery
	local bayWith = ctx.bayWith
	local call = ctx.call
	local rejoin = ctx.rejoin
	local check = ctx.check
	local displayedCount = ctx.displayedCount
	local findNpc = ctx.findNpc
	local findOrder = ctx.findOrder
	local hasObject = ctx.hasObject
	local heldByR = ctx.heldByR
	local npcObjectsLeft = ctx.npcObjectsLeft
	local npcOnPlot = ctx.npcOnPlot
	local npcSnapshot = ctx.npcSnapshot
	local orderPart = ctx.orderPart
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local prompt = ctx.prompt
	local net = ctx.net
	local realPlayer = ctx.realPlayer
	local serveCounter = ctx.serveCounter
	local snap = ctx.snap
	local snapLogOf = ctx.snapLogOf
	local strayHumanoids = ctx.strayHumanoids
	local teleport = ctx.teleport
	local withNpcCleanup = ctx.withNpcCleanup

	-- Walking customers (CM2-N1) -----------------------------------------------------------
	local function npcVisit(profile: number): string
		return call("npcVisit", { userId = R.userId, profile = profile })
	end

	local function findPlacement(snapshot: any, placementId: string?): any
		for _, placement in snapshot.placements do
			if placement.placementId == placementId then
				return placement
			end
		end
		return nil
	end

	local function displayedTree(placementId: string?): Instance?
		local plot = plotFolder(R.plotId)
		local display = plot and plot:FindFirstChild("DisplayedTrees")
		return if display and placementId then display:FindFirstChild("DisplayedTree_" .. placementId) else nil
	end

	-- Horizontal distance from the visit's avatar to its car door, or nil without an avatar.
	local function doorDistance(visitId: string, space: number): number?
		local plot = plotFolder(R.plotId)
		local customers = plot and plot:FindFirstChild("Customers")
		if not (plot and plot:IsA("Model") and plot.PrimaryPart and customers) then
			return nil
		end
		local center = (plot.PrimaryPart :: BasePart).Position
		local door = NpcPath.toWorld({ x = center.X, z = center.Z }, NpcPath.door(space))
		for _, model in customers:GetChildren() do
			if model:IsA("Model") and model:GetAttribute("NpcVisitId") == visitId then
				local position = model:GetPivot().Position
				local dx, dz = position.X - door.x, position.Z - door.z
				return math.sqrt(dx * dx + dz * dz)
			end
		end
		return nil
	end

	-- The player loads order `number` with prompts (teleport, carry, load), as in step 13;
	-- within 5 s the waiting customer is gone.
	local function loadAndAwaitDeparture(visitId: string, number: number)
		local order = findOrder(snap(R.userId), number)
		check(order ~= nil, string.format("order %d gone before loading (expired or loaded)", number))
		-- CM2-CHECKOUTCARRY: the player's checkout may already have put the tree in R's hands.
		local held = heldByR(number)
		check(
			held or not order.carried,
			string.format("order %d already carried before loading (carriedBy %s)", number, tostring(order.carriedBy))
		)
		if not held then
			local ready = poll(function()
				return orderPart(R.plotId, "PickupTree_" .. number) ~= nil
			end, 3)
			local plot = plotFolder(R.plotId)
			local orderFolder = plot and plot:FindFirstChild("CustomerOrders")
			local names = "none"
			if orderFolder then
				local list = {}
				for _, child in orderFolder:GetChildren() do
					table.insert(list, child.Name)
				end
				names = table.concat(list, ", ")
			end
			check(
				ready,
				string.format(
					"PickupTree_%d missing (order open, %.0f s patience left; CustomerOrders: %s)",
					number,
					order.expiresAt - call("clock", nil),
					names
				)
			)
			teleport(orderPart(R.plotId, "PickupTree_" .. number))
			prompt("carry", number)
		end
		net(number) -- CM2-NET1
		teleport(orderPart(R.plotId, "CustomerCar_" .. number))
		prompt("load", number)
		check(findOrder(snap(R.userId), number) == nil, "order " .. number .. " still open after loading")
		local gone = poll(function()
			return findNpc(npcSnapshot(), visitId) == nil
		end, 5)
		check(gone, visitId .. " still present 5 s after its tree was loaded")
	end

	-- CM2-RC5FIX A4: the visit's avatar HumanoidRootPart height over R's plot top, or "n/a".
	local function avatarDy(visitId: string): string
		local plot = plotFolder(R.plotId)
		local customers = plot and plot:FindFirstChild("Customers")
		if not (plot and plot:IsA("Model") and plot.PrimaryPart and customers) then
			return "n/a"
		end
		local primary = plot.PrimaryPart :: BasePart
		local top = primary.Position.Y + primary.Size.Y / 2
		for _, model in customers:GetChildren() do
			if model:GetAttribute("NpcVisitId") == visitId then
				local root = model:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") then
					return string.format("%.2f", root.Position.Y - top)
				end
				return "n/a"
			end
		end
		return "n/a"
	end

	-- CM2-RC5FIX A4: the `decision` of the visit's last decision-log entry, or "none".
	local function lastDecision(npcs: any, visitId: string): string
		local log = npcs.decisionLog
		if type(log) == "table" then
			for index = #log, 1, -1 do
				local entry = log[index]
				if entry.visitId == visitId then
					return if entry.decision ~= nil then tostring(entry.decision) else "none"
				end
			end
		end
		return "none"
	end

	-- One wave of buying customers: each walks the full path, waits at its car and leaves
	-- once a player loads its tree.
	local function npcWave(profiles: { number })
		local waveStart = os.clock()
		-- CM2-RC5FIX A4: the last observation of each visit, for the vanish detail.
		local lastSeen: { [string]: { state: string, history: string, snaps: number, at: number, dy: string } } = {}
		local ids: { string } = {}
		local seen: { [string]: { reserved: boolean, carried: boolean } } = {}
		for _, profile in profiles do
			local visitId = npcVisit(profile)
			table.insert(ids, visitId)
			seen[visitId] = { reserved = false, carried = false }
		end
		-- The per-visit checks, run on a fresh snapshot once the visit waits at its car.
		local function checkWaiting(visitId: string, customer: any)
			local rSnap = snap(R.userId)
			local history = table.concat(customer.history, ">")
			check(#customer.history == #NPC_FULL_PATH, visitId .. " history " .. history)
			for index, state in NPC_FULL_PATH do
				check(customer.history[index] == state, visitId .. " history " .. history)
			end
			check(customer.snaps == 0, visitId .. " snapped " .. customer.snaps .. " time(s): " .. snapLogOf(visitId))
			check(seen[visitId].reserved, visitId .. ": its tree never showed Reserved")
			check(seen[visitId].carried, visitId .. ": its tree was never NpcCarried")
			local order = findOrder(rSnap, customer.orderNumber)
			check(
				order ~= nil and order.parkingSpace == customer.space,
				string.format(
					"%s: order #%s space %s, visit space %d",
					visitId,
					tostring(customer.orderNumber),
					tostring(order and order.parkingSpace),
					customer.space
				)
			)
			local carName = "CustomerCar_" .. tostring(customer.orderNumber)
			check(hasObject(R.plotId, carName), carName .. " missing")
			local visitCarName = "VisitCar_" .. tostring(string.match(visitId, "^visit:(%d+)$"))
			check(not hasObject(R.plotId, visitCarName), visitCarName .. " left over")
			local distance = doorDistance(visitId, customer.space)
			check(
				distance ~= nil and distance <= 3,
				string.format("%s is %s studs from its door", visitId, tostring(distance))
			)
		end

		-- Each visit is loaded the moment it waits at its car (at most one load per iteration),
		-- so a later visit's order cannot expire while an earlier one is being loaded.
		local loaded: { [string]: boolean } = {}
		local deadline = os.clock() + 150
		while true do
			-- CM2-N2: the player checks out the customer at the counter.
			serveCounter()
			local npcs = npcSnapshot()
			local rSnap = snap(R.userId)
			local all = true
			for _, visitId in ids do
				if not loaded[visitId] then
					all = false
					local customer = findNpc(npcs, visitId)
					if customer == nil then
						local last = lastSeen[visitId]
						error(
							string.format(
								"%s vanished before WaitingAtCar (last seen %s at %.1f s, history %s, snaps %d, dy %s, decision %s) | %s",
								visitId,
								if last then last.state else "never seen",
								if last then last.at else 0,
								if last then last.history else "none",
								if last then last.snaps else 0,
								if last then last.dy else "n/a",
								lastDecision(npcs, visitId),
								snapLogOf(visitId)
							),
							0
						)
					end
					lastSeen[visitId] = {
						state = tostring(customer.state),
						history = table.concat(customer.history, ">"),
						snaps = customer.snaps,
						at = os.clock() - waveStart,
						dy = avatarDy(visitId),
					}
					if customer.state == "WaitingAtCar" then
						checkWaiting(visitId, customer)
						loadAndAwaitDeparture(visitId, customer.orderNumber)
						loaded[visitId] = true
						break
					else
						local placement = findPlacement(rSnap, customer.placementId)
						-- A placement already sold in between the two snapshots is skipped.
						if NPC_RESERVED_STATES[customer.state] and placement ~= nil then
							check(
								placement.reserved,
								visitId .. " in " .. customer.state .. " but its tree is not reserved"
							)
							local model = displayedTree(customer.placementId)
							if model and model:GetAttribute("Reserved") == true then
								seen[visitId].reserved = true
							end
							if model and model:GetAttribute("NpcCarried") == true then
								seen[visitId].carried = true
							end
						end
					end
				end
			end
			if all then
				break
			end
			check(os.clock() < deadline, table.concat(ids, ", ") .. " not all loaded within 150 s")
			task.wait(POLL_INTERVAL)
		end
	end

	-- R shows at least n unreserved Medium Douglas Fir: order, deliver and place the missing
	-- ones. Returns the number placed.
	local function ensureDouglas(n: number): number
		local function unreservedDouglas(): number
			local count = 0
			for _, placement in snap(R.userId).placements do
				if placement.speciesId == SPECIES and placement.sizeId == SIZE and not placement.reserved then
					count += 1
				end
			end
			return count
		end
		local need = math.max(0, n - unreservedDouglas())
		if need > 0 then
			local inBays = 0
			for _, bay in snap(R.userId).bays do
				if bay.speciesId == SPECIES then
					inBays += bay.counts[SIZE]
				end
			end
			if inBays < need then
				ctx.phase("douglas order")
				local data = orderTrees(R.userId, need - inBays)
				ctx.phase("douglas delivery")
				advance(DELIVERY_WAIT)
				awaitDelivery(R.userId, data.orderId)
			end
			ctx.phase("douglas pause")
			task.wait(10) -- stay under the per-action rate limit after ROW_FILL
			ctx.phase("douglas place")
			for _ = 1, need do
				local bay = bayWith(R.userId, 1)
				check(bay ~= nil, "no bay with a Medium Douglas Fir")
				placeOne(R.userId, bay :: number)
			end
		end
		return need
	end

	-- Fix round 1 (P6): every plot's stand fits its KeepClear box and passes walking
	-- customers through (LotStructure); the player's character is in PlayerCharacter.
	local function checkStandsAndCharacter()
		local stand: any = nil
		for _, box in GameConfig.Placement.KeepClear do
			if box.id == "Stand" then
				stand = box
			end
		end
		check(stand ~= nil, "KeepClear has no Stand box")
		local groups = Customers.Npc.CollisionGroups
		for index = 1, 6 do
			local plotId = string.format("Plot_%02d", index)
			local plot = plotFolder(plotId)
			local tent = plot and plot:FindFirstChild("StarterSalesTent")
			check(
				plot ~= nil and plot:IsA("Model") and plot.PrimaryPart ~= nil and tent ~= nil and tent:IsA("Model"),
				plotId .. " has no StarterSalesTent"
			)
			local center = ((plot :: Model).PrimaryPart :: BasePart).Position
			local c = { x = center.X, z = center.Z }
			-- Fix round 2 (G3): lot-frame AABB over every part's 8 corners.
			local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
			local ref: BasePart? = nil
			local bestArea = -math.huge
			for _, d in (tent :: Model):GetDescendants() do
				if d:IsA("BasePart") then
					for _, sx in { -1, 1 } do
						for _, sy in { -1, 1 } do
							for _, sz in { -1, 1 } do
								local corner = d.CFrame:PointToWorldSpace(Vector3.new(sx, sy, sz) * d.Size / 2)
								local l = NpcPath.fromWorld(c, corner.X, corner.Z)
								minX, maxX = math.min(minX, l.x), math.max(maxX, l.x)
								minZ, maxZ = math.min(minZ, l.z), math.max(maxZ, l.z)
							end
						end
					end
					local area = d.Size.X * d.Size.Z
					if area > bestArea then
						bestArea = area
						ref = d
					end
				end
			end
			check(ref ~= nil, plotId .. " stand has no parts")
			check(
				minX >= stand.minX - 0.5
					and maxX <= stand.maxX + 0.5
					and minZ >= stand.minZ - 0.5
					and maxZ <= stand.maxZ + 0.5,
				string.format("%s stand exceeds KeepClear (x %.1f..%.1f, z %.1f..%.1f)", plotId, minX, maxX, minZ, maxZ)
			)
			local rv = (ref :: BasePart).CFrame.RightVector
			local delta = ArtLibrary.levelYaw(rv.X, rv.Z)
			check(
				math.abs(delta) <= math.rad(1),
				string.format("%s stand not lot-aligned (%.1f deg)", plotId, math.deg(delta))
			)
			for _, descendant in (tent :: Model):GetDescendants() do
				if descendant:IsA("BasePart") then
					check(
						descendant.CollisionGroup == groups.Structure,
						"stand part not LotStructure (" .. plotId .. " " .. descendant.Name .. ")"
					)
				end
			end
		end
		local character = realPlayer().Character
		check(character ~= nil, "player has no character")
		for _, descendant in (character :: Model):GetDescendants() do
			if descendant:IsA("BasePart") then
				check(
					descendant.CollisionGroup == groups.Player,
					"player character not in PlayerCharacter (" .. descendant.Name .. ")"
				)
			end
		end
	end

	local function npcWalkStep(): string?
		-- PREFLIGHT's reset left no NPC, waiting car or open order (Fix round 1, P1-P3).
		checkStandsAndCharacter()
		local need = ensureDouglas(4)
		local shown = poll(function()
			return displayedCount(R.plotId) == snap(R.userId).placementCount
		end, 4)
		check(shown, "DisplayedTrees differs from placementCount before the walk")
		local start = snap(R.userId)
		npcWave({ 8, 20 })
		npcWave({ 32 })
		local final = snap(R.userId)
		check(final.sales == start.sales + 3, string.format("sales %d -> %d, expected +3", start.sales, final.sales))
		local clean = poll(function()
			return npcObjectsLeft({ R.plotId }) == nil
		end, 4)
		check(clean, tostring(npcObjectsLeft({ R.plotId })))
		for _, placement in final.placements do
			check(not placement.reserved, placement.placementId .. " is still reserved")
		end
		return string.format("3 customers walked, paid and left; sales +3, %d tree(s) placed", need)
	end
	addStep("37", "NPC_WALK", { "03" }, withNpcCleanup(npcWalkStep))

	local function npcGiveUpStep(): string?
		-- CM2-SPAWNbF: stocks itself, so a failed step 37 does not cascade.
		ensureDouglas(2)
		-- (a) Profile 5 (Fraser Fir Medium) must find nothing. CM2-SALE2: customers buy any tree within budget and PREFLIGHT prices Douglas at its 0.5 x minimum, so every species on the lot is priced at its 2.5 x maximum (above any 155 % budget) during (a) and restored after.
		local startSnap = snap(R.userId)
		local seen: { [string]: boolean } = {}
		local raised: { string } = {}
		for _, placement in startSnap.placements do
			local speciesId = placement.speciesId
			if not seen[speciesId] and type(startSnap.mediumPrices[speciesId]) == "number" then
				seen[speciesId] = true
				table.insert(raised, speciesId)
			end
		end
		table.sort(raised)
		for _, speciesId in raised do
			local _, maximum = PricingService.bounds(speciesId)
			actOk(R.userId, "Pricing.SetMediumPrice", { speciesId = speciesId, mediumPrice = maximum })
		end
		local afterFirst: any = nil
		local okA, errA = pcall(function()
			local first = npcVisit(5)
			local history: { string } = {}
			local browse: any = nil
			local goneFirst = poll(function()
				local customer = findNpc(npcSnapshot(), first)
				if customer then
					history = customer.history
					browse = customer.browse
					return false
				end
				return true
			end, 90)
			check(goneFirst, first .. " still present after 90 s")
			local n = #history
			check(
				n >= 3 and history[n - 2] == "Browsing" and history[n - 1] == "WalkingOut" and history[n] == "Departing",
				first .. " history " .. table.concat(history, ">")
			)
			-- CM2-BROWSE: the no-pick customer looks at the shown Douglas before walking out.
			local looks = if type(browse) == "table" and type(browse.looks) == "table" then browse.looks else {}
			check(#looks >= 2, string.format("%s looked at %d tree(s), expected >= 2", first, #looks))
			for _, look in looks do
				check(look.snapped ~= true, first .. " snapped to browse stop " .. tostring(look.placementId))
			end
			afterFirst = snap(R.userId)
			check(
				afterFirst.customerVisits == startSnap.customerVisits + 1,
				string.format("customerVisits %d -> %d", startSnap.customerVisits, afterFirst.customerVisits)
			)
			check(
				afterFirst.abandonedCustomers == startSnap.abandonedCustomers + 1,
				string.format(
					"abandonedCustomers %d -> %d",
					startSnap.abandonedCustomers,
					afterFirst.abandonedCustomers
				)
			)
		end)
		for _, speciesId in raised do
			actOk(
				R.userId,
				"Pricing.SetMediumPrice",
				{ speciesId = speciesId, mediumPrice = startSnap.mediumPrices[speciesId] }
			)
		end
		if not okA then
			error(errA, 0)
		end

		-- (b) Profile 8 gives up while carrying its tree.
		local second = npcVisit(8)
		local placementId: string? = nil
		local carrying = poll(function()
			local customer = findNpc(npcSnapshot(), second)
			if customer and (customer.state == "PickingUp" or customer.state == "WalkingToQueue") then
				placementId = customer.placementId
				return true
			end
			return false
		end, 60 + GameConfig.Customers.Npc.BrowseMaxSeconds)
		check(carrying, second .. " never reached PickingUp or WalkingToQueue")
		call("npcGiveUp", second)
		local released = poll(function()
			local placement = findPlacement(snap(R.userId), placementId)
			local model = displayedTree(placementId)
			return placement ~= nil
				and not placement.reserved
				and not (model ~= nil and model:GetAttribute("NpcCarried") == true)
		end, 3)
		check(released, tostring(placementId) .. " still reserved or hidden 3 s after giving up")
		local goneSecond = poll(function()
			return findNpc(npcSnapshot(), second) == nil
		end, 30)
		check(goneSecond, second .. " still present 30 s after giving up")
		local final = snap(R.userId)
		check(final.sales == afterFirst.sales, string.format("sales %d -> %d", afterFirst.sales, final.sales))
		return string.format(
			"no-stock walk-out counted (%d species priced out), give-up released %s",
			#raised,
			tostring(placementId)
		)
	end
	addStep("38", "NPC_GIVE_UP", { "03" }, withNpcCleanup(npcGiveUpStep))

	local function npcRejoinStep(): string?
		-- CM2-SPAWNbF: stocks itself, so a failed step 37 does not cascade.
		ensureDouglas(1)
		local visitId = npcVisit(8)
		local reserved = poll(function()
			local customer = findNpc(npcSnapshot(), visitId)
			return customer ~= nil and NPC_RESERVED_STATES[customer.state] == true
		end, 60 + GameConfig.Customers.Npc.BrowseMaxSeconds)
		check(reserved, visitId .. " never reserved its tree")
		rejoin(R.userId)
		local clean = poll(function()
			if npcOnPlot(R.plotId) ~= 0 or npcObjectsLeft({ R.plotId }) ~= nil then
				return false
			end
			local snapshot = snap(R.userId)
			for _, placement in snapshot.placements do
				if placement.reserved then
					return false
				end
			end
			return displayedCount(R.plotId) == snapshot.placementCount and strayHumanoids() == 0
		end, 5)
		check(
			clean,
			string.format(
				"after rejoin: %d visit(s) on the plot, %s, %d stray Humanoid(s)",
				npcOnPlot(R.plotId),
				tostring(npcObjectsLeft({ R.plotId })),
				strayHumanoids()
			)
		)
		return "the rejoin removed the customer, its car and the reservation"
	end
	addStep("39", "NPC_REJOIN_CLEANUP", { "03" }, withNpcCleanup(npcRejoinStep))

	-- Fix round 1 (P5): a customer from the live arrival loop (not npcVisit) buys a tree.
	local function npcRealArrivalStep(): string?
		ensureDouglas(2)
		local known: { [string]: boolean } = {}
		for _, customer in npcSnapshot().visits do
			known[customer.visitId] = true
		end
		local start = snap(R.userId)
		call("npcNextArrival", { userId = R.userId, profile = 8 })
		call("pauseCustomers", false)
		local visitId: string? = nil
		local arrived = poll(function()
			for _, customer in npcSnapshot().visits do
				if not known[customer.visitId] and customer.plotId == R.plotId and customer.customerNumber == 8 then
					visitId = customer.visitId
					return true
				end
			end
			return false
		end, 12)
		call("pauseCustomers", true)
		check(arrived and visitId ~= nil, "no live arrival with customer number 8 within 12 s")
		local id = visitId :: string
		local customer: any = nil
		local waiting = poll(function()
			-- CM2-N2: the player checks out the customer at the counter.
			serveCounter()
			customer = findNpc(npcSnapshot(), id)
			check(customer ~= nil, id .. " vanished before WaitingAtCar")
			return customer.state == "WaitingAtCar"
		end, 150 + GameConfig.Customers.Npc.BrowseMaxSeconds)
		check(
			waiting,
			string.format("%s not WaitingAtCar within %d s", id, 150 + GameConfig.Customers.Npc.BrowseMaxSeconds)
		)
		local history = table.concat(customer.history, ">")
		check(#customer.history == #NPC_FULL_PATH, id .. " history " .. history)
		for index, state in NPC_FULL_PATH do
			check(customer.history[index] == state, id .. " history " .. history)
		end
		check(customer.snaps == 0, id .. " snapped " .. customer.snaps .. " time(s): " .. snapLogOf(id))
		local number = customer.orderNumber
		check(type(number) == "number", id .. " has no order number")
		loadAndAwaitDeparture(id, number)
		local final = snap(R.userId)
		check(
			final.sales >= start.sales + 1,
			string.format("sales %d -> %d, expected at least +1", start.sales, final.sales)
		)
		return "live arrival bought order #" .. tostring(number)
	end
	addStep("40", "NPC_REAL_ARRIVAL", { "03" }, withNpcCleanup(npcRealArrivalStep))

	-- CM2-PARK: on a 1-space car park the next live car is held until the space frees.
	local function heldOnR(): boolean
		for _, entry in npcSnapshot().held do
			if entry.plotId == R.plotId then
				return true
			end
		end
		return false
	end

	local function npcOneSpaceStep(): string?
		ensureDouglas(2)
		local start = snap(R.userId)
		call("setProgression", { userId = R.userId, parkingTier = 1 })
		local ok, failure = pcall(function()
			local plot = plotFolder(R.plotId)
			local visuals = plot and plot:FindFirstChild("ProgressionVisuals")
			check(visuals ~= nil, "R's plot has no ProgressionVisuals")
			local folder = visuals :: Instance
			local pads = 0
			for _, child in folder:GetChildren() do
				if string.sub(child.Name, 1, 8) == "Parking_" then
					pads += 1
				end
			end
			check(
				pads == 1 and folder:FindFirstChild("Parking_1") ~= nil,
				pads .. " Parking_ at tier 1, expected Parking_1"
			)
			for _, name in { "CarPark_DriveL", "CarPark_Sign", "CarPark_Lamp_1", "CarPark_Lamp_2" } do
				check(folder:FindFirstChild(name) ~= nil, "R's car park has no " .. name)
			end
			check(folder:FindFirstChild("CarPark_DriveR") == nil, "R's car park shows CarPark_DriveR at tier 1")
			for _, name in { "CarPark_Lamp_1", "CarPark_Lamp_2" } do
				local head = (folder:FindFirstChild(name) :: Instance):FindFirstChild("Head")
				check(head ~= nil and head:FindFirstChild("NightLight") ~= nil, name .. ".Head has no NightLight")
			end
			local first = npcVisit(8)
			local firstVisit = findNpc(npcSnapshot(), first)
			check(
				firstVisit ~= nil and firstVisit.space == 1,
				first .. " is on space " .. tostring(firstVisit and firstVisit.space)
			)
			call("npcNextArrival", { userId = R.userId, profile = 20 })
			call("pauseCustomers", false)
			check(poll(heldOnR, 12), "no held car on R's plot within 12 s")
			check(npcOnPlot(R.plotId) == 1, npcOnPlot(R.plotId) .. " visits on R's 1-space plot, expected 1")
			local customer: any = nil
			local waiting = poll(function()
				serveCounter()
				customer = findNpc(npcSnapshot(), first)
				check(customer ~= nil, first .. " vanished before WaitingAtCar")
				return customer.state == "WaitingAtCar"
			end, 150 + GameConfig.Customers.Npc.BrowseMaxSeconds)
			check(
				waiting,
				string.format("%s not WaitingAtCar within %d s", first, 150 + GameConfig.Customers.Npc.BrowseMaxSeconds)
			)
			loadAndAwaitDeparture(first, customer.orderNumber)
			local arrived = poll(function()
				for _, visit in npcSnapshot().visits do
					if visit.plotId == R.plotId and visit.customerNumber == 20 and visit.space == 1 then
						return not heldOnR()
					end
				end
				return false
			end, 12)
			call("pauseCustomers", true)
			check(arrived, "customer 20 did not arrive on space 1 (held car released) within 12 s")
			local final = snap(R.userId)
			check(
				final.drivePastCustomers == start.drivePastCustomers,
				string.format("drive-pasts %d -> %d", start.drivePastCustomers, final.drivePastCustomers)
			)
		end)
		call("pauseCustomers", true)
		call("setProgression", { userId = R.userId, parkingTier = 4 })
		check(ok, tostring(failure))
		return "one space: car 2 held, entered after car 1 left, no drive-past"
	end
	addStep("78", "NPC_ONE_SPACE", { "03" }, withNpcCleanup(npcOneSpaceStep))

	-- CM2-BROWSE: states a visit passes before it browses.
	local BEFORE_BROWSE = { Arriving = true, WalkingIn = true, Browsing = true }

	-- CM2-BROWSE: a buying customer strolls past 2-4 displayed trees and buys the last one.
	local function npcBrowseStep(): string?
		ensureDouglas(4)
		local groups = Customers.Npc.CollisionGroups
		check(
			game:GetService("PhysicsService"):CollisionGroupsAreCollidable(groups.Npc, groups.Player) == false,
			groups.Npc .. " and " .. groups.Player .. " collide"
		)
		local visitId = npcVisit(8)
		local customer: any = nil
		local past = poll(function()
			customer = findNpc(npcSnapshot(), visitId)
			check(customer ~= nil, visitId .. " vanished while browsing")
			return not BEFORE_BROWSE[customer.state]
		end, 90)
		check(past, string.format("%s still %s after 90 s", visitId, tostring(customer and customer.state)))
		local browse = customer.browse
		check(type(browse) == "table" and type(browse.looks) == "table", visitId .. " snapshot has no browse")
		local planned = browse.planned
		check(
			type(planned) == "number" and planned >= 2 and planned <= 4,
			string.format("%s planned %s stops, expected 2-4", visitId, tostring(planned))
		)
		local looks = browse.looks
		check(#looks == planned, string.format("%s looked at %d of %d stops", visitId, #looks, planned))
		local seen: { [string]: boolean } = {}
		local limit = Customers.Npc.ArriveRadius + 0.5
		for index, look in looks do
			check(not seen[look.placementId], visitId .. " looked at " .. tostring(look.placementId) .. " twice")
			seen[look.placementId] = true
			check(look.snapped ~= true, string.format("%s snapped to stop %d (%s)", visitId, index, look.placementId))
			check(
				type(look.distance) == "number" and look.distance <= limit,
				string.format(
					"%s stop %d (%s) looked from %s studs, limit %.1f",
					visitId,
					index,
					look.placementId,
					tostring(look.distance),
					limit
				)
			)
		end
		check(
			looks[#looks].placementId == customer.placementId,
			string.format(
				"%s last look %s, chosen %s",
				visitId,
				tostring(looks[#looks].placementId),
				tostring(customer.placementId)
			)
		)
		check(customer.snaps == 0, visitId .. " snapped " .. customer.snaps .. " time(s): " .. snapLogOf(visitId))
		return string.format("browse buy: %d stops, chosen last", planned)
	end
	addStep("83", "NPC_BROWSE", { "03" }, withNpcCleanup(npcBrowseStep))

	-- CM2-BROWSE: 4 browsing customers on R's plot plus load NPCs on the other plots (24 in all)
	-- keep the server work within budget.
	local function npcBrowsePerfStep(): string?
		ensureDouglas(12)
		local snapsBefore = npcSnapshot().customerSnaps
		local ids: { string } = {}
		for _, profile in { 8, 20, 32, 8 } do
			table.insert(ids, npcVisit(profile))
		end
		local result = call("npcLoadTest", { seconds = 20, staff = false })
		local detail = string.format(
			"spawned %d, peak %d, snaps %d, left %d, server worst %.1f ms (gate 16)",
			result.spawned,
			result.peakLive,
			result.snaps,
			result.left,
			result.serverWorstMs
		)
		check(result.serverOk, "server frame work above 16 ms | " .. detail)
		check(result.snaps == 0, "load NPCs snapped | " .. detail)
		check(result.left == 0, "load NPCs left over | " .. detail)
		local after = npcSnapshot()
		for _, visitId in ids do
			check(findNpc(after, visitId) ~= nil, visitId .. " gone after the load test | " .. detail)
		end
		if after.customerSnaps ~= snapsBefore then
			local logs: { string } = {}
			for _, visitId in ids do
				table.insert(logs, visitId .. ": " .. snapLogOf(visitId))
			end
			error(
				string.format(
					"customer snaps %d -> %d | %s",
					snapsBefore,
					after.customerSnaps,
					table.concat(logs, "; ")
				),
				0
			)
		end
		return string.format("browse perf: worst %.1f ms, peak %d", result.serverWorstMs, result.peakLive)
	end
	addStep("84", "NPC_BROWSE_PERF", { "03" }, withNpcCleanup(npcBrowsePerfStep))

	-- CM2-N2: step 41 (Steps/Checkout.lua) uses these.
	ctx.npcVisit = npcVisit
	ctx.ensureDouglas = ensureDouglas
end
