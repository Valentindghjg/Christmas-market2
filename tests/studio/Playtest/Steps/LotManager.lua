--!strict
-- Playtest step 98 (full mode): the Lot Manager at the HQ computer (CM2-G9c, docs/plans/CM2-G9c.md).
-- Installed by RunPlaytest.execute after Steps/Netting. Shadow S only; the body runs in a pcall, the
-- cleanup always runs, then a body failure is rethrown.
-- Step details:
-- `98 LOT_MANAGER` (needs 46, S): (a) S's cash, reputation, ladder fields and Lot Manager remembered;
-- customers paused; due deliveries landed; every bay tree of S sold back; storageUsed < 6.
-- (b) `setProgression { lotExpansion = 5, hqLevel = 4, cash = 50000, lotManager = 1 }`, HQ 4 visual,
-- supplier restocked; cash0 and analytics.spent remembered. (c) `Staff_LotManager` within 20 s; R's
-- summary unaffected. (d) S's Lot Manager `AtComputer` within 60 s, snaps <= 1, summary row "Working".
-- (e) root <= 3 studs from the HQ `ComputerSpot`, in front of it along the HQ pivot's LookVector, root in
-- the NPC collision group, distance along LookVector within 0.5 of DeskOffset * FitScale, every CanCollide
-- HQ part in a 1x4x1 box at the root non-collidable with the root's group, feet within 1 stud of the
-- floor. (f) within 30 s one
-- `order:lotmanager:` delivery group; cash drop and spent rise both equal its summed cost. (g) after
-- DeliverySeconds + 1 the group is no longer pending within 8 s and S's bays hold its trees. (h) over
-- 25 s no second `order:lotmanager:` group; lastOrder "Stocked". (i) energy 21 -> LeavingHQ or
-- WalkingToBreak within 30 s, Resting within 60 s. (j) cleanup: Lot Manager 0, no `Staff_LotManager`
-- within 3 s, S's progression and HQ visual restored, customers resumed.
return function(ctx: any)
	local DELIVERY_WAIT = ctx.DELIVERY_WAIT
	local R = ctx.R
	local S = ctx.S
	local actOk = ctx.actOk
	local addStep = ctx.addStep
	local advance = ctx.advance
	local call = ctx.call
	local check = ctx.check
	local findStaff = ctx.findStaff
	local invoke = ctx.invoke
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local snap = ctx.snap
	local staffSnapshot = ctx.staffSnapshot
	local withNpcCleanup = ctx.withNpcCleanup

	local PREFIX = "order:" .. ctx.GameConfig.LotManagerJob.RequestPrefix
	local ROLE = "LotManager"

	local function summaryOf(userId: number): any
		return actOk(userId, "Company.GetSummary", {})
	end

	local function managerRow(summary: any): any
		for _, row in summary.staff.roles do
			if row.id == ROLE then
				return row
			end
		end
		return nil
	end

	-- S's Lot Manager entry in the staff snapshot, or nil.
	local function managerEntry(): any
		for _, entry in staffSnapshot().staff do
			if entry.plotId == S.plotId and entry.companyId ~= nil and entry.role == ROLE then
				return entry
			end
		end
		return nil
	end

	-- The Lot Manager's delivery rows of a summary, by groupId.
	local function lotManagerGroups(summary: any): { [string]: { any } }
		local groups: { [string]: { any } } = {}
		for _, row in summary.deliveries do
			if type(row.groupId) == "string" and string.sub(row.groupId, 1, #PREFIX) == PREFIX then
				groups[row.groupId] = groups[row.groupId] or {}
				table.insert(groups[row.groupId], row)
			end
		end
		return groups
	end

	local function groupCount(groups: { [string]: { any } }): number
		local count = 0
		for _ in groups do
			count += 1
		end
		return count
	end

	-- The model of the plot's HQ (first child Model with an HqLevel attribute), or nil.
	local function hqOf(plotId: string): Model?
		local plot = plotFolder(plotId)
		if plot == nil then
			return nil
		end
		for _, child in plot:GetChildren() do
			if child:IsA("Model") and child:GetAttribute("HqLevel") ~= nil then
				return child
			end
		end
		return nil
	end

	local remembered: any = nil

	local function lotManagerBody(): string
		-- (a) remember S; empty its bays.
		local before = snap(S.userId)
		remembered = {
			cash = before.cash,
			reputation = before.reputation,
			lotExpansion = before.progression.lotExpansion,
			parkingTier = before.progression.parkingTier,
			hqLevel = before.progression.hqLevel,
			lotManager = before.staff.LotManager or 0,
		}
		call("pauseCustomers", true)
		advance(DELIVERY_WAIT)
		local landed = poll(function()
			return #snap(S.userId).pendingOrders == 0
		end, 8)
		check(landed, "S still has pending orders after a delivery wait")
		for _, bay in snap(S.userId).bays do
			for sizeId, count in bay.counts do
				if count > 0 and bay.speciesId ~= "" then
					actOk(
						S.userId,
						"Supplier.SellBack",
						{ speciesId = bay.speciesId, sizeId = sizeId, quantity = count }
					)
				end
			end
		end
		local used = summaryOf(S.userId).receiving.storageUsed
		check(used < 6, "S's storageUsed is " .. tostring(used) .. " after the sell-back")

		-- (b) HQ 4, $50,000, a hired Lot Manager, fresh supplier stock.
		local rBefore = summaryOf(R.userId)
		call("setProgression", { lotExpansion = 5, hqLevel = 4, cash = 50000, lotManager = 1 })
		local WorldService = require(ctx.Services:WaitForChild("WorldService")) :: any
		WorldService.applyHQVisual(S.plotId, 4)
		invoke("supplierRestock", S.userId)
		local start = summaryOf(S.userId)
		local cash0, spent0 = start.cash, start.analytics.spent
		check(cash0 == 50000, "S's cash is " .. tostring(cash0) .. ", expected 50000")

		-- (c) the avatar appears; R is unaffected.
		check(
			poll(function()
				return findStaff(S.plotId, ROLE) ~= nil
			end, 20),
			"no Staff_LotManager on S within 20 s"
		)
		local rAfter = summaryOf(R.userId)
		check(managerRow(rAfter).hired == managerRow(rBefore).hired, "R's Lot Manager row changed with S's hire")
		check(
			groupCount(lotManagerGroups(rAfter)) == groupCount(lotManagerGroups(rBefore)),
			"R got a Lot Manager order"
		)

		-- (d) at the computer.
		local atComputer = poll(function()
			local entry = managerEntry()
			return entry ~= nil and entry.state == "AtComputer"
		end, 60)
		local entry = managerEntry()
		check(
			atComputer,
			"S's Lot Manager not AtComputer within 60 s (state " .. tostring(entry and entry.state) .. ")"
		)
		check(entry.snaps <= 1, "the Lot Manager snapped " .. tostring(entry.snaps) .. " times")
		local working = poll(function()
			return managerRow(summaryOf(S.userId)).status == "Working"
		end, 3)
		check(working, "S's Lot Manager row is not Working")

		-- (e) the avatar stands at the desk in front of the ComputerSpot, clear of the HQ, on its floor.
		local hq = hqOf(S.plotId)
		check(hq ~= nil, "S's plot has no HQ model")
		local spot = (hq :: Model):FindFirstChild("ComputerSpot", true)
		check(spot ~= nil and spot:IsA("BasePart"), "S's HQ has no ComputerSpot")
		local model = findStaff(S.plotId, ROLE) :: Model
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
		check(root ~= nil, "Staff_LotManager has no HumanoidRootPart")
		local spotPos = (spot :: BasePart).Position
		local offset = root.Position - spotPos
		local horizontal = Vector3.new(offset.X, 0, offset.Z).Magnitude
		check(horizontal <= 3, string.format("root %.2f studs from the ComputerSpot", horizontal))
		local look = (hq :: Model):GetPivot().LookVector
		check(offset:Dot(look) > 0, "the Lot Manager stands behind the ComputerSpot")
		check(
			root.CollisionGroup == ctx.GameConfig.Customers.Npc.CollisionGroups.Npc,
			"Lot Manager root not in the NPC collision group"
		)
		local fitScale = (hq :: Model):GetAttribute("FitScale")
		local scale = if type(fitScale) == "number" then fitScale else 1
		local along = Vector3.new(offset.X, 0, offset.Z):Dot(look)
		check(
			math.abs(along - ctx.GameConfig.LotManagerJob.DeskOffset * scale) <= 0.5,
			string.format("desk point %.2f studs in front of the ComputerSpot", along)
		)
		-- Merged art MeshParts have house-wide boxes and the HQ's solid collider blocks players only, so
		-- each CanCollide HQ part in the box must not collide with the Lot Manager's group.
		local PhysicsService = game:GetService("PhysicsService")
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { hq :: Model }
		for _, part in workspace:GetPartBoundsInBox(CFrame.new(root.Position), Vector3.new(1, 4, 1), params) do
			if part.CanCollide then
				check(
					not PhysicsService:CollisionGroupsAreCollidable(root.CollisionGroup, part.CollisionGroup),
					"HQ part " .. part:GetFullName() .. " collides with the Lot Manager"
				)
			end
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		check(humanoid ~= nil, "Staff_LotManager has no Humanoid")
		local feet = root.Position.Y - root.Size.Y / 2 - (humanoid :: Humanoid).HipHeight
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.FilterDescendantsInstances = { model }
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -20, 0), rayParams)
		check(hit ~= nil, "no floor under the Lot Manager")
		check(
			math.abs(feet - (hit :: RaycastResult).Position.Y) <= 1,
			string.format("feet %.2f studs from the floor", feet - (hit :: RaycastResult).Position.Y)
		)

		-- (f) one Lot Manager order, paid with company cash through the order path.
		local groups: { [string]: { any } } = {}
		local ordered = poll(function()
			groups = lotManagerGroups(summaryOf(S.userId))
			return groupCount(groups) >= 1
		end, 30)
		check(ordered, "no order:lotmanager: delivery on S within 30 s")
		check(groupCount(groups) == 1, "more than one Lot Manager order group")
		local groupId: string = ""
		local mine: { any } = {}
		for id, rows in groups do
			groupId, mine = id, rows
		end
		local cost = 0
		local wanted: { [string]: number } = {}
		for _, row in mine do
			cost += row.cost
			local key = row.speciesId .. ":" .. row.sizeId
			wanted[key] = (wanted[key] or 0) + row.quantity
		end
		local paid = summaryOf(S.userId)
		check(cash0 - paid.cash == cost, string.format("cash dropped %d, expected %d", cash0 - paid.cash, cost))
		check(
			paid.analytics.spent - spent0 == cost,
			string.format("spent rose %d, expected %d", paid.analytics.spent - spent0, cost)
		)

		-- (g) the delivery lands in S's bays.
		advance(DELIVERY_WAIT)
		local arrived = poll(function()
			for _, row in summaryOf(S.userId).deliveries do
				if row.groupId == groupId and row.status == "Pending" then
					return false
				end
			end
			return true
		end, 8)
		check(arrived, groupId .. " still pending 8 s after its due time")
		local held: { [string]: number } = {}
		for _, bay in snap(S.userId).bays do
			for sizeId, count in bay.counts do
				local key = bay.speciesId .. ":" .. sizeId
				held[key] = (held[key] or 0) + count
			end
		end
		for key, quantity in wanted do
			check(
				(held[key] or 0) >= quantity,
				string.format("bays hold %d %s, ordered %d", held[key] or 0, key, quantity)
			)
		end

		-- (h) stocked: no second order.
		local deadline = os.clock() + 25
		while os.clock() < deadline do
			check(groupCount(lotManagerGroups(summaryOf(S.userId))) <= 1, "a second Lot Manager order within 25 s")
			task.wait(1)
		end
		local last = managerEntry()
		check(last ~= nil and last.lastOrder == "Stocked", "lastOrder is " .. tostring(last and last.lastOrder))

		-- (i) tired: out of the HQ to the break area.
		call("setStaffEnergy", { employeeId = ROLE, energy = 21 })
		local leaving = poll(function()
			local now = managerEntry()
			return now ~= nil and (now.state == "LeavingHQ" or now.state == "WalkingToBreak" or now.state == "Resting")
		end, 30)
		check(leaving, "the Lot Manager did not leave the computer within 30 s")
		local rested = poll(function()
			local now = managerEntry()
			return now ~= nil and now.state == "Resting"
		end, 60)
		check(rested, "the Lot Manager is not Resting within 60 s")
		return string.format(
			"Lot Manager at the computer ordered %s for $%d; delivered; stocked; rested",
			groupId,
			cost
		)
	end

	-- (j) cleanup: S keeps its remembered progression and no Lot Manager avatar.
	local function lotManagerCleanup()
		call("setStaff", { employeeId = ROLE, count = 0 })
		local gone = poll(function()
			return findStaff(S.plotId, ROLE) == nil
		end, 3)
		if remembered ~= nil then
			call("setProgression", remembered)
			local WorldService = require(ctx.Services:WaitForChild("WorldService")) :: any
			WorldService.applyHQVisual(S.plotId, remembered.hqLevel)
		end
		call("pauseCustomers", false)
		check(gone, "Staff_LotManager left on S after cleanup")
	end

	local function lotManagerStep(): string
		remembered = nil
		local ok, result = pcall(lotManagerBody)
		lotManagerCleanup()
		if not ok then
			error(result, 0)
		end
		return result
	end

	addStep("98", "LOT_MANAGER", { "46" }, withNpcCleanup(lotManagerStep))
end
