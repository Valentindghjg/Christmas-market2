--!strict
-- Playtest steps 58, 59 and 79 (full mode): the progression ladder (CM2-G9a, docs/archive/plans/CM2-G9a.md).
-- Installed by RunPlaytest.execute after Steps/Map. Both steps work on the shadow S only: step 58
-- buys every ladder kind once through the real actions (with setProgression fixtures for cash
-- and prerequisites) and restores S; step 59 moves S's stand through HQ 1-4 and its lot through
-- levels 0-6 and checks the G19 clearances, then restores S's visuals.
-- Step details (moved from docs/TEST_PLAN.md, CM2-FAST):
-- CM2-G9a: `58 PROGRESSION_LADDER` (S buys lot 1, parking 2, 3, 4 (CM2-PARK: $400, $1,200, $4,200
-- in order, tier 3 at tier 1 NotNextLevel, one bay with LineL, LineR, Stop per tier, CarPark_DriveR
-- from tier 2), HQ 2 and 4 and the Lot Manager once each through the real actions, a replayed
-- request and a second request charge nothing, the workshop unlocks, S restored) and
-- `59 HQ_FOOTPRINTS` (HQ 1-4 inside KeepClear `Stand` and clear of counter, parking and KeepClear
-- boxes; fence for lot levels 0-6) in `Steps/Progression.lua`.
-- CM2-PARK: `79 PARKING_MIGRATION` (needs 02): S on tier 3 keeps it across a rejoin; S's save
-- rewritten by `legacyParking` as schema 23 on tier 1 (then 2) loads as tier 2 (then 4), cash
-- unchanged, and within 5 s S's plot shows 2 (then 4) Parking_; S's LotWorker restored.
-- CM2-35a: `97 APPEAL_STATS` (needs 03, R): schema 29 with appeal and salesStats; two placed Medium
-- Douglas Firs (ordered when no bay holds two) raise appeal within 35 s; setAppeal 100 shows 100 %
-- and the +2 % cap; a customer served after polling adds its sales to today and a best seller;
-- a rejoin keeps appeal (>= 95) and the stats; appeal reset to 0. R's clock is set to the morning
-- first (CM2-97FIX).
return function(ctx: any)
	local DELIVERY_WAIT = ctx.DELIVERY_WAIT
	local GameConfig = ctx.GameConfig
	local HttpService = ctx.HttpService
	local NpcPath = ctx.NpcPath
	local S = ctx.S
	local act = ctx.act
	local actOk = ctx.actOk
	local addStep = ctx.addStep
	local advance = ctx.advance
	local awaitDelivery = ctx.awaitDelivery
	local bayWith = ctx.bayWith
	local call = ctx.call
	local check = ctx.check
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local shadowJoin = ctx.shadowJoin
	local snap = ctx.snap
	local R = ctx.R
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local priceToSell = ctx.priceToSell
	local npcVisit = ctx.npcVisit
	local serveCounter = ctx.serveCounter
	local rejoinUser = ctx.rejoin
	local withNpcCleanup = ctx.withNpcCleanup

	local Progression = require(ctx.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Progression")) :: any
	local LotArt = require(ctx.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LotArt")) :: any
	local BusinessState = require(ctx.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BusinessState")) :: any
	local Config = GameConfig.Progression
	local Placement = GameConfig.Placement

	type Box = { minX: number, maxX: number, minZ: number, maxZ: number }

	local function keepClear(id: string): Box
		for _, box in Placement.KeepClear do
			if box.id == id then
				return box
			end
		end
		error("KeepClear has no " .. id .. " box", 0)
	end

	local function overlaps(a: Box, b: Box): boolean
		return math.min(a.maxX, b.maxX) - math.max(a.minX, b.minX) > 0
			and math.min(a.maxZ, b.maxZ) - math.max(a.minZ, b.minZ) > 0
	end

	local function within(inner: Box, outer: Box, slack: number): boolean
		return inner.minX >= outer.minX - slack
			and inner.maxX <= outer.maxX + slack
			and inner.minZ >= outer.minZ - slack
			and inner.maxZ <= outer.maxZ + slack
	end

	local function boxText(box: Box): string
		return string.format("x %.2f..%.2f, z %.2f..%.2f", box.minX, box.maxX, box.minZ, box.maxZ)
	end

	-- Lot-frame AABB over the 8 corners of every BasePart of `root` (as step 37), or of `root`.
	local function lotBox(plot: Model, root: Instance): Box
		local center = (plot.PrimaryPart :: BasePart).Position
		local c = { x = center.X, z = center.Z }
		local box = { minX = math.huge, maxX = -math.huge, minZ = math.huge, maxZ = -math.huge }
		local parts: { BasePart } = {}
		if root:IsA("BasePart") then
			table.insert(parts, root)
		end
		for _, descendant in root:GetDescendants() do
			if descendant:IsA("BasePart") then
				table.insert(parts, descendant)
			end
		end
		for _, part in parts do
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local corner = part.CFrame:PointToWorldSpace(Vector3.new(sx, sy, sz) * part.Size / 2)
						local l = NpcPath.fromWorld(c, corner.X, corner.Z)
						box.minX, box.maxX = math.min(box.minX, l.x), math.max(box.maxX, l.x)
						box.minZ, box.maxZ = math.min(box.minZ, l.z), math.max(box.maxZ, l.z)
					end
				end
			end
		end
		check(#parts > 0, root:GetFullName() .. " has no parts")
		return box
	end

	local function summary(): any
		return actOk(S.userId, "Company.GetSummary", {})
	end

	local function setProgression(fields: any)
		call("setProgression", fields)
	end

	-- A response for failure messages: "ok data <data>" or the error code (and previousResult).
	local function responseText(response: any): string
		if type(response) ~= "table" then
			return tostring(response)
		end
		if response.ok == true then
			return "ok data " .. tostring(response.data)
		end
		local text = tostring(response.errorCode)
		if response.previousResult ~= nil then
			text ..= " (previous " .. tostring(response.previousResult) .. ")"
		end
		return text
	end

	local function expectCode(response: any, code: string, context: string)
		check(
			type(response) == "table" and response.ok == false and response.errorCode == code,
			string.format("%s: expected %s, got %s", context, code, responseText(response))
		)
	end

	local function sPlot(): Model
		local plot = plotFolder(S.plotId)
		check(
			plot ~= nil and plot:IsA("Model") and plot.PrimaryPart ~= nil,
			"no plot model for S " .. tostring(S.plotId)
		)
		return plot :: Model
	end

	local function visuals(): Instance
		local folder = sPlot():FindFirstChild("ProgressionVisuals")
		check(folder ~= nil, "S's plot has no ProgressionVisuals")
		return folder :: Instance
	end

	local function managerRow(data: any): any
		for _, role in data.staff.roles do
			if role.id == "LotManager" then
				return role
			end
		end
		error("summary has no LotManager row", 0)
	end

	-- Step 58: lot 1, parking 2, 3 and 4 and HQ 2 and 4 bought once each, the Lot Manager once, then the
	-- workshop unlocks; replays and second requests change nothing.
	local function ladderStep(): string
		local before = snap(S.userId)
		local remembered = {
			cash = before.cash,
			reputation = before.reputation,
			lotExpansion = before.progression.lotExpansion,
			parkingTier = before.progression.parkingTier,
			hqLevel = before.progression.hqLevel,
		}
		local rememberedManager = before.staff.LotManager or 0
		local ok, failure = pcall(function()
			setProgression({ cash = 0, reputation = 0, lotExpansion = 0, parkingTier = 1, hqLevel = 1 })
			-- CM2-STAFF2 (OWNER DECIDED 3/4; HQ 3 = 5, HQ 4 = 6 unchanged)
			check(summary().staff.capacity == 3, "staff capacity at HQ 1 is not 3")
			local lotNext = summary().progression.lotExpansion.next
			check(lotNext ~= nil and lotNext.target == 1, "lot offer target is not 1")
			check(lotNext.cashCost == 1200 and lotNext.ready == false, "lot offer is not $1,200 and not ready")
			expectCode(act(S.userId, "Progression.BuyLotExpansion", { level = 1 }), "InsufficientFunds", "broke lot")
			check(snap(S.userId).cash == 0, "a refused lot purchase changed cash")

			-- Lot 1: a replayed request ID and a second request charge once. The ID is unique per run:
			-- S's save keeps its recent request IDs across Play sessions (CM2-G9a A2).
			setProgression({ cash = 1200 })
			local lotRequestId = "g9_lot_1_" .. HttpService:GenerateGUID(false)
			local first = act(S.userId, "Progression.BuyLotExpansion", { level = 1 }, lotRequestId)
			if not (type(first) == "table" and first.ok == true and first.data == 1) then
				local now = snap(S.userId)
				check(
					false,
					string.format(
						"lot 1 purchase failed: %s; lotExpansion %s, hqLevel %s, cash %s, reputation %s",
						responseText(first),
						tostring(now.progression.lotExpansion),
						tostring(now.progression.hqLevel),
						tostring(now.cash),
						tostring(now.reputation)
					)
				)
			end
			local replay = act(S.userId, "Progression.BuyLotExpansion", { level = 1 }, lotRequestId)
			expectCode(replay, "DuplicateRequest", "replayed lot 1")
			check(
				replay.previousResult == "Success",
				"replayed lot 1: previousResult is " .. tostring(replay.previousResult)
			)
			expectCode(act(S.userId, "Progression.BuyLotExpansion", { level = 1 }), "AlreadyOwned", "second lot 1")
			local afterLot = snap(S.userId)
			check(afterLot.cash == 0 and afterLot.progression.lotExpansion == 1, "lot 1 not charged exactly once")
			check(sPlot():GetAttribute("LotExpansionLevel") == 1, "S's plot LotExpansionLevel is not 1")
			local world = workspace:FindFirstChild("ChristmasMarketWorld")
			local map = world and world:FindFirstChild("Map")
			local reserve = map and map:FindFirstChild("Reserve")
			local rows = reserve and reserve:FindFirstChild(S.plotId)
			check(rows ~= nil and rows:FindFirstChild("Row_1") == nil, "reserve Row_1 of S's plot is still shown")
			local fence = visuals():FindFirstChild("LotFence")
			check(fence ~= nil and fence:FindFirstChild("Back") ~= nil, "LotFence.Back is missing")

			-- Parking tiers 2, 3 and 4 (CM2-PARK): in order only, each for its exact price, one bay each.
			expectCode(act(S.userId, "Progression.BuyParking", { tier = 3 }), "NotNextLevel", "parking 3 at tier 1")
			for _, step in { { tier = 2, cost = 400 }, { tier = 3, cost = 1200 }, { tier = 4, cost = 4200 } } do
				setProgression({ cash = step.cost })
				actOk(S.userId, "Progression.BuyParking", { tier = step.tier })
				check(snap(S.userId).cash == 0, string.format("parking %d did not cost $%d", step.tier, step.cost))
				local spaces = 0
				for _, child in visuals():GetChildren() do
					if string.sub(child.Name, 1, 8) == "Parking_" then
						spaces += 1
						for _, mark in { "LineL", "LineR", "Stop" } do
							check(child:FindFirstChild(mark) ~= nil, child.Name .. " has no " .. mark)
						end
					end
				end
				check(
					spaces == step.tier,
					string.format("%d Parking_ parts at tier %d, expected %d", spaces, step.tier, step.tier)
				)
				-- CM2-PARK Amendment 1: the right drive comes with space 2.
				check(visuals():FindFirstChild("CarPark_DriveR") ~= nil, "no CarPark_DriveR at tier " .. step.tier)
			end
			expectCode(act(S.userId, "Progression.BuyParking", { tier = 4 }), "AlreadyOwned", "second parking 4")

			-- HQ 2 (Timber Pavilion).
			setProgression({ cash = 2500, reputation = 250 })
			actOk(S.userId, "Progression.BuyHQ", { level = 2 })
			local stand = sPlot():FindFirstChild("StarterSalesTent")
			check(stand ~= nil and stand:GetAttribute("HqLevel") == 2, "StarterSalesTent HqLevel is not 2")
			check(summary().staff.capacity == 4, "staff capacity at HQ 2 is not 4")

			-- HQ 4 (Mountain Chalet), then the Lot Manager and the workshop.
			setProgression({ lotExpansion = 5, hqLevel = 3, cash = 600000, reputation = 3000 })
			actOk(S.userId, "Progression.BuyHQ", { level = 4 })
			local atFour = summary()
			check(atFour.staff.capacity == 6, "staff capacity at HQ 4 is not 6")
			check(managerRow(atFour).locked == false, "the Lot Manager is still locked at HQ 4")
			check(atFour.progression.workshop.unlocked == false, "the workshop unlocked without a Lot Manager")
			setProgression({ cash = 1250000 })
			actOk(S.userId, "Employee.Hire", { employeeId = "LotManager" })
			check(snap(S.userId).cash == 0, "the Lot Manager hire did not cost $1,250,000")
			expectCode(act(S.userId, "Employee.Hire", { employeeId = "LotManager" }), "AlreadyHired", "second hire")
			check(summary().progression.workshop.unlocked == true, "the workshop is still locked")
		end)
		setProgression(remembered)
		call("setStaff", { employeeId = "LotManager", count = rememberedManager })
		check(ok, tostring(failure))
		local restored = snap(S.userId)
		for key, value in remembered do
			local actual = if key == "cash" or key == "reputation" then restored[key] else restored.progression[key]
			check(
				actual == value,
				string.format("restore: %s is %s, expected %s", key, tostring(actual), tostring(value))
			)
		end
		check((restored.staff.LotManager or 0) == rememberedManager, "restore: LotManager differs")
		return "lot 1 once, parking 2, 3, 4 once, HQ 2 and 4, Lot Manager once, workshop unlocked, restored"
	end

	-- Step 59 (G19): every HQ tier stays inside the Stand box and clear of the counter, parking and
	-- the other KeepClear boxes; the fence follows each lot level. Amendment 1: every failure of
	-- HQ 1-4 and lot 0-6 is collected (each level in its own pcall) and reported after the restore.
	local function footprintStep(): string
		local WorldService = require(ctx.Services:WaitForChild("WorldService")) :: any
		local plot = sPlot()
		local standBox = keepClear("Stand")
		local failures: { string } = {}
		local function note(ok: any, message: string): boolean
			if not ok then
				table.insert(failures, message)
				return false
			end
			return true
		end
		local hqOneScale = 1
		local hqFour: Box? = nil
		for level = 1, Config.HQ.maxLevel do
			local ran, err = pcall(function()
				if not note(WorldService.applyHQVisual(S.plotId, level), "applyHQVisual refused level " .. level) then
					return
				end
				local stand = plot:FindFirstChild("StarterSalesTent")
				if not note(stand ~= nil, "no StarterSalesTent at HQ " .. level) then
					return
				end
				local box = lotBox(plot, stand :: Instance)
				note(
					within(box, standBox, 0.05),
					string.format("HQ %d exceeds Stand (%s): %s", level, boxText(standBox), boxText(box))
				)
				if level == 1 then
					local scale = (stand :: Instance):GetAttribute("FitScale")
					note(
						scale == nil or (type(scale) == "number" and scale > 0 and scale <= 1),
						"HQ 1 FitScale is " .. tostring(scale)
					)
					hqOneScale = if type(scale) == "number" then scale else 1
				else
					local footprint = Config.HQ.tiers[level].footprint
					note(
						within(box, footprint, 0.1),
						string.format("HQ %d exceeds its footprint: %s", level, boxText(box))
					)
					note((stand :: Instance):GetAttribute("HqLevel") == level, "HqLevel attribute is not " .. level)
				end
				local counter = plot:FindFirstChild("CheckoutCounter")
				if note(counter ~= nil, "S's plot has no CheckoutCounter") then
					note(
						not overlaps(box, lotBox(plot, counter :: Instance)),
						"HQ " .. level .. " overlaps the counter"
					)
				end
				for _, child in visuals():GetChildren() do
					if string.sub(child.Name, 1, 8) == "Parking_" then
						note(not overlaps(box, lotBox(plot, child)), "HQ " .. level .. " overlaps " .. child.Name)
					end
				end
				for _, id in { "Pickup", "Bays", "Spawn", "Sign", "Checkout" } do
					note(not overlaps(box, keepClear(id)), string.format("HQ %d overlaps KeepClear %s", level, id))
				end
				if level == Config.HQ.maxLevel then
					hqFour = box
				end
			end)
			note(ran, string.format("HQ %d: %s", level, tostring(err)))
		end
		for level = 0, Config.LotExpansion.maxLevel do
			local ran, err = pcall(function()
				if
					not note(
						WorldService.applyLotExpansionVisual(S.plotId, level),
						"applyLotExpansionVisual refused " .. level
					)
				then
					return
				end
				local folder = visuals()
				local pad = folder:FindFirstChild("LotExpansionPad")
				local depth = 54 + Placement.BackDepthPerLevel * level
				if not note(pad ~= nil and pad:IsA("BasePart"), string.format("level %d has no pad", level)) then
					return
				end
				note(
					math.abs((pad :: BasePart).Size.Z - depth) <= 0.01,
					string.format("level %d pad depth is not %d", level, depth)
				)
				local fence = folder:FindFirstChild("LotFence")
				if not note(fence ~= nil, string.format("level %d has no LotFence", level)) then
					return
				end
				note((fence :: Instance):GetAttribute("LotExpansionLevel") == level, "LotFence level is not " .. level)
				for _, expected in Progression.fenceBoxes(level) do
					local side = (fence :: Instance):FindFirstChild(expected.id)
					if not note(side ~= nil, string.format("level %d LotFence.%s is missing", level, expected.id)) then
						continue
					end
					for _, descendant in (side :: Instance):GetDescendants() do
						if descendant:IsA("BasePart") then
							local box = lotBox(plot, descendant)
							note(
								within(box, expected, 0.3),
								string.format("level %d %s.%s at %s", level, expected.id, descendant.Name, boxText(box))
							)
							note(not overlaps(box, standBox), string.format("level %d fence enters Stand", level))
						end
					end
				end
				-- CM2-VIBE3W: the string-light bulbs follow the fence boxes at every level.
				local lights = (fence :: Instance):FindFirstChild("StringLights")
				if note(lights ~= nil, string.format("level %d LotFence has no StringLights", level)) then
					local bulbs = (lights :: Instance):GetChildren()
					local expectedBulbs = #LotArt.railBulbs(level)
					note(
						#bulbs == expectedBulbs,
						string.format("level %d has %d bulbs, expected %d", level, #bulbs, expectedBulbs)
					)
					for _, bulb in bulbs do
						if bulb:IsA("BasePart") then
							local box = lotBox(plot, bulb)
							local near = false
							for _, expected in Progression.fenceBoxes(level) do
								if within(box, expected, 0.3) then
									near = true
									break
								end
							end
							note(
								near,
								string.format("level %d %s at %s is off the fence", level, bulb.Name, boxText(box))
							)
						end
					end
				end
			end)
			note(ran, string.format("lot %d: %s", level, tostring(err)))
		end
		local progression = snap(S.userId).progression
		WorldService.applyHQVisual(S.plotId, progression.hqLevel)
		WorldService.applyLotExpansionVisual(S.plotId, progression.lotExpansion)
		if #failures > 0 then
			local shown: { string } = {}
			for index = 1, math.min(12, #failures) do
				table.insert(shown, failures[index])
			end
			local joined = table.concat(shown, "; ")
			if #failures > 12 then
				joined ..= string.format("; +%d more", #failures - 12)
			end
			check(false, string.format("%d failures: %s", #failures, joined))
		end
		local four = hqFour :: Box
		return string.format(
			"Stand x %.2f..%.2f, z %.2f..%.2f; HQ 1 scale %.3f; HQ 1-4 inside (HQ 4 x %.1f..%.1f, z %.1f..%.1f), levels 0-6 fence ok, restored",
			standBox.minX,
			standBox.maxX,
			standBox.minZ,
			standBox.maxZ,
			hqOneScale,
			four.minX,
			four.maxX,
			four.minZ,
			four.maxZ
		)
	end

	-- Step 79 (CM2-PARK): a rejoin keeps the parking tier; an old schema 23 save on tier 1 or 2
	-- (legacyParking) loads as tier 2 or 4 with the same spaces and unchanged cash.
	local function parkingMigrationStep(): string
		local before = snap(S.userId)
		local cash = before.cash
		local lotWorker = before.staff.LotWorker or 0
		local out = false
		local function rejoin()
			shadowJoin(0)
			out = false
		end
		local function leave()
			call("shadowLeave", nil)
			out = true
		end
		local function parkingCount(): number
			local folder = sPlot():FindFirstChild("ProgressionVisuals")
			local count = 0
			for _, child in (if folder then folder:GetChildren() else {}) do
				if string.sub(child.Name, 1, 8) == "Parking_" then
					count += 1
				end
			end
			return count
		end
		local ok, failure = pcall(function()
			-- Case A: a rejoin keeps the tier.
			setProgression({ parkingTier = 3 })
			leave()
			rejoin()
			local tierA = snap(S.userId).progression.parkingTier
			check(tierA == 3, "rejoin: parking tier " .. tostring(tierA) .. ", expected 3")
			-- Cases B and C: old tier 1 -> 2, old tier 2 -> 4.
			for _, case in { { old = 1, new = 2 }, { old = 2, new = 4 } } do
				leave()
				call("legacyParking", { tier = case.old })
				rejoin()
				local now = snap(S.userId)
				check(
					now.progression.parkingTier == case.new,
					string.format(
						"old tier %d loaded as %s, expected %d",
						case.old,
						tostring(now.progression.parkingTier),
						case.new
					)
				)
				check(
					now.cash == cash,
					string.format("old tier %d: cash %s, expected %s", case.old, tostring(now.cash), tostring(cash))
				)
				local shown = poll(function()
					return parkingCount() == case.new
				end, 5)
				check(
					shown,
					string.format(
						"old tier %d: %d Parking_ on S's plot, expected %d",
						case.old,
						parkingCount(),
						case.new
					)
				)
			end
		end)
		if out then
			pcall(rejoin)
		end
		call("setStaff", { employeeId = "LotWorker", count = lotWorker })
		check(ok, tostring(failure))
		return "rejoin 3, old 1 -> 2, old 2 -> 4, cash kept"
	end

	-- Step 97 (CM2-35a): lot appeal builds while loaded, sales stats count a served customer, and
	-- both survive a rejoin.
	local function appealStatsStep(): string
		local function setAppeal(lot: number): any
			return call("setAppeal", { userId = R.userId, lot = lot })
		end
		local first = snap(R.userId)
		check(
			first.schemaVersion == BusinessState.SCHEMA_VERSION,
			"schemaVersion " .. tostring(first.schemaVersion) .. ", expected " .. tostring(BusinessState.SCHEMA_VERSION)
		)
		check(type(first.appeal.lot) == "number", "appeal.lot is not a number")
		check(type(first.salesStats.days) == "table", "salesStats.days is not a table")
		-- CM2-97FIX: the day runs on real time (1080 s); start at the morning so no rollover splits soldToday.
		call("setDay", { userId = R.userId, elapsed = 0 })

		-- Lowest allowed Douglas Fir price, as every NPC step sets it before a visit.
		priceToSell(R.userId)
		if bayWith(R.userId, 2) == nil then
			local data = orderTrees(R.userId, 2)
			advance(DELIVERY_WAIT)
			awaitDelivery(R.userId, data.orderId)
		end
		for _ = 1, 2 do
			local bay = bayWith(R.userId, 1)
			check(bay ~= nil, "no bay with a Medium Douglas Fir")
			placeOne(R.userId, bay :: number)
		end
		task.wait(35)
		local grown = snap(R.userId).appeal.lot
		check(grown > 0, "appeal after 35 s: " .. tostring(grown) .. ", expected > 0")

		local analytics = setAppeal(100)
		check(analytics.appeal.percent == 100, "appeal.percent " .. tostring(analytics.appeal.percent))
		check(
			analytics.appeal.maxBonusPercent == 2,
			"appeal.maxBonusPercent " .. tostring(analytics.appeal.maxBonusPercent)
		)
		local soldBefore = analytics.stats.soldToday
		local dayBefore = analytics.stats.day

		-- serveCounter does not wait: a fresh visit still walks and browses, so poll until the sale
		-- lands (a hired Cashier may serve instead of the prompt).
		local salesBefore = snap(R.userId).sales
		npcVisit(8)
		local limit = 120 + GameConfig.Customers.Npc.BrowseMaxSeconds
		local sold = poll(function()
			serveCounter()
			return snap(R.userId).sales > salesBefore
		end, limit)
		check(sold, string.format("no sale within %d s after npcVisit(8)", limit))
		analytics = setAppeal(100)
		local now = snap(R.userId)
		check(
			analytics.stats.day == dayBefore,
			string.format(
				"game day rolled over during the step: %s -> %s",
				tostring(dayBefore),
				tostring(analytics.stats.day)
			)
		)
		-- A profile may buy more than one tree, so compare against the sales delta.
		local delta = now.sales - salesBefore
		check(
			delta >= 1 and analytics.stats.soldToday == soldBefore + delta,
			string.format(
				"soldToday %s, expected %d (day %s)",
				tostring(analytics.stats.soldToday),
				soldBefore + delta,
				tostring(analytics.stats.day)
			)
		)
		local best = analytics.stats.bestSellers[1]
		check(best ~= nil and best.sold >= 1, "no best seller after a sale")
		check(
			analytics.stats.totalSold == now.sales,
			string.format("totalSold %s, sales %s", tostring(analytics.stats.totalSold), tostring(now.sales))
		)

		local before = now
		rejoinUser(R.userId)
		local after = snap(R.userId)
		check(after.appeal.lot >= 95, "appeal after rejoin " .. tostring(after.appeal.lot) .. ", expected >= 95")
		check(
			after.salesStats.treesBought == before.salesStats.treesBought,
			string.format(
				"treesBought %s, expected %s",
				tostring(after.salesStats.treesBought),
				tostring(before.salesStats.treesBought)
			)
		)
		local beforeDays, afterDays = before.salesStats.days, after.salesStats.days
		check(
			#afterDays == #beforeDays,
			string.format("%d stats days after rejoin, expected %d", #afterDays, #beforeDays)
		)
		local lastBefore, lastAfter = beforeDays[#beforeDays], afterDays[#afterDays]
		check(
			lastBefore ~= nil
				and lastAfter ~= nil
				and lastAfter.day == lastBefore.day
				and lastAfter.sold == lastBefore.sold,
			"last stats day changed across the rejoin"
		)
		setAppeal(0)
		return string.format("appeal %.2f after 35 s, sold today %d, kept across rejoin", grown, soldBefore + delta)
	end

	addStep("58", "PROGRESSION_LADDER", { "02" }, ladderStep)
	addStep("59", "HQ_FOOTPRINTS", { "02" }, footprintStep)
	addStep("79", "PARKING_MIGRATION", { "02" }, parkingMigrationStep)
	addStep("97", "APPEAL_STATS", { "03" }, withNpcCleanup(appealStatsStep)) -- CM2-35a
end
