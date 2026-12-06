--!strict
-- Playtest step 105 (full mode): the free HQ move in layout mode (CM2-32/33b,
-- docs/plans/CM2-32-33b.md; CM2-LAYOUTFREE-b: the HQ moves alone, docs/plans/CM2-LAYOUTFREE-b.md).
-- Installed by RunPlaytest.execute after Steps/Stations (it uses npcVisit and ensureDouglas).
-- `105 HQ_MOVE` (needs 03, 104): (1) customers paused; R's HQ level, cash, Cashier and Cashier2
-- remembered; `setProgression {hqLevel = 2, lotExpansion = max(1, saved), cash = 20000}`,
-- `decorClear`, one Medium Douglas Fir on the lot, Cashier and Cashier2 1; HqMove.checkInput of the
-- Stand on the snapshot's lot says V0 and V90 are free (else FAIL "V0/V90 blocked: <code>"); trees
-- that hit V0/V90 go back to receiving (`Stock.Store`) before and after the Douglas Fir is ensured.
-- (2) Fixture.Move {fixtureId = "Stand"} V0 ok; within 5 s the plot's FixtureStandX/Z/Yaw are V0,
-- every CheckoutCounter*.CounterBase stays within 0.5 stud (XZ) of where it stood and ComputerSpot
-- moved by world z -8 x facing. (3) the replay is DuplicateRequest, (-8, 2, 0) KeepClear; one
-- customer; while it walks to, waits in or stands at the queue V90 is HqBusy. (4) within 30 s both
-- cashiers are OnDuty within 2 studs of their unmoved staffPoint(k); the visit is sold once. (5) V90
-- ok; after `flush` and `rejoin` the attributes are V90 and the HQ's HqLevel is 2. (6) With
-- ServerStorage `PlaytestHoldLayout` it holds up to 180 s for the playtester's client checks
-- (`layout select Stand`, Turn, Move ghost, Place!).
-- Cleanup always: `fixturePlacement {reset = true}`, HQ level, staff, cash and the pause state.
return function(ctx: any)
	local HttpService = ctx.HttpService
	local NpcPath = ctx.NpcPath
	local R = ctx.R
	local ReplicatedStorage = ctx.ReplicatedStorage
	local ServerStorage = ctx.ServerStorage
	local act = ctx.act
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local ensureDouglas = ctx.ensureDouglas
	local findNpc = ctx.findNpc
	local findStaff = ctx.findStaff
	local npcSnapshot = ctx.npcSnapshot
	local npcVisit = ctx.npcVisit
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local rejoin = ctx.rejoin
	local snap = ctx.snap
	local SIZE = ctx.SIZE
	local SPECIES = ctx.SPECIES
	local staffSnapshot = ctx.staffSnapshot
	local withNpcCleanup = ctx.withNpcCleanup

	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local HqFrame = require(Shared:WaitForChild("HqFrame"))
	local HqMove = require(Shared:WaitForChild("HqMove"))

	local V0 = { x = -8, z = -12, yaw = 0 }
	local V90 = { x = -8, z = -12, yaw = 90 } -- CM2-LAYOUTFREE-b: the Stand turned alone keeps the aisle open
	local WORLD_WAIT = 5
	local STORE_BATCH = 8
	local STORE_PAUSE = 11
	local BUSY_STATES = { WalkingToQueue = true, Queued = true, CheckingOut = true }

	local function codeOf(response: any): string
		return tostring(type(response) == "table" and response.errorCode or response)
	end

	local function newId(): string
		return "hqmove_" .. HttpService:GenerateGUID(false)
	end

	local function moveHq(spot, requestId: string?): any
		return act(
			R.userId,
			"Fixture.Move",
			{ fixtureId = "Stand", x = spot.x, z = spot.z, yaw = spot.yaw },
			requestId or newId()
		)
	end

	local function plot(): Model
		local model = plotFolder(R.plotId)
		check(model ~= nil and model:IsA("Model") and model.PrimaryPart ~= nil, "player plot has no PrimaryPart")
		return model :: Model
	end

	local function plotCenter(): { x: number, z: number }
		local position = (plot().PrimaryPart :: BasePart).Position
		return { x = position.X, z = position.Z }
	end

	local function facing(): number
		return if plotCenter().z < 0 then 1 else -1
	end

	local function attributesAre(spot): boolean
		local p = plot()
		return p:GetAttribute(HqFrame.attributeName("Stand", "X")) == spot.x
			and p:GetAttribute(HqFrame.attributeName("Stand", "Z")) == spot.z
			and p:GetAttribute(HqFrame.attributeName("Stand", "Yaw")) == spot.yaw
	end

	-- CM2-LAYOUTFREE-b: the world position of every CheckoutCounter*'s CounterBase by model name.
	local function counterBases(): { [string]: Vector3 }
		local found: { [string]: Vector3 } = {}
		for _, child in plot():GetChildren() do
			if child:IsA("Model") and string.sub(child.Name, 1, 15) == "CheckoutCounter" then
				local base = child:FindFirstChild("CounterBase", true)
				if base and base:IsA("BasePart") then
					found[child.Name] = base.Position
				end
			end
		end
		return found
	end

	local function computerSpot(): BasePart?
		local hq = plot():FindFirstChild("StarterSalesTent")
		local spot = hq and hq:FindFirstChild("ComputerSpot", true)
		return if spot and spot:IsA("BasePart") then spot else nil
	end

	-- The snapshot's lot as a layout input (trees, break area, decor boxes and the lot level).
	local function snapshotInput(): any
		local snapshot = snap(R.userId)
		local trees = {}
		for _, placement in snapshot.placements do
			if type(placement.x) == "number" and type(placement.z) == "number" then
				table.insert(trees, { x = placement.x, z = placement.z, sizeId = placement.sizeId })
			end
		end
		local area = snapshot.breakArea
		return {
			lotExpansion = snapshot.progression.lotExpansion,
			trees = trees,
			breakArea = if type(area) == "table" then { x = area.x, z = area.z } else nil,
			decor = {},
		}
	end

	-- One placement as a layout input on its own (no break area, no decor).
	local function singleTreeInput(snapshot: any, placement: any): any
		return {
			lotExpansion = snapshot.progression.lotExpansion,
			trees = { { x = placement.x, z = placement.z, sizeId = placement.sizeId } },
			breakArea = nil,
			decor = {},
		}
	end

	-- The first placement that blocks V0 or V90 on its own, with its code; nil when none does.
	local function firstBlocker(): (any, string?)
		local snapshot = snap(R.userId)
		for _, placement in snapshot.placements do
			if type(placement.x) == "number" and type(placement.z) == "number" then
				local input = singleTreeInput(snapshot, placement)
				local okV0, codeV0 = HqMove.checkInput(input, "Stand", V0)
				local okV90, codeV90 = HqMove.checkInput(input, "Stand", V90)
				if not (okV0 and okV90) then
					return placement, codeV0 or codeV90
				end
			end
		end
		return nil, nil
	end

	local function staffEntry(role: string): any
		for _, entry in staffSnapshot().staff do
			if entry.plotId == R.plotId and entry.role == role then
				return entry
			end
		end
		return nil
	end

	local function visitOf(visitId: string): any
		return findNpc(npcSnapshot(), visitId)
	end

	local remembered: any = nil

	local function body(): string
		-- 1. Setup.
		ctx.phase("1 setup")
		call("pauseCustomers", true)
		local before = snap(R.userId)
		remembered = {
			hqLevel = before.progression.hqLevel,
			cash = before.cash,
			Cashier = before.staff.Cashier or 0,
			Cashier2 = before.staff.Cashier2 or 0,
		}
		local lotLevel = math.max(1, before.progression.lotExpansion or 0)
		call("setProgression", { userId = R.userId, hqLevel = 2, lotExpansion = lotLevel, cash = 20000 })
		call("decorClear", { userId = R.userId })

		-- Trees that hit V0 or V90 on their own go back to receiving (rate window as in RowFill).
		local storedTotal = 0
		local function storeBlockers(): number
			local stored = 0
			local snapshot = snap(R.userId)
			for _, placement in snapshot.placements do
				if type(placement.x) == "number" and type(placement.z) == "number" then
					local input = singleTreeInput(snapshot, placement)
					local okV0, codeV0 = HqMove.checkInput(input, "Stand", V0)
					local okV90, codeV90 = HqMove.checkInput(input, "Stand", V90)
					if (not okV0 and codeV0 == "TooClose") or (not okV90 and codeV90 == "TooClose") then
						local r = act(R.userId, "Stock.Store", { placementId = placement.placementId })
						check(
							type(r) == "table" and r.ok == true,
							string.format(
								"105 setup: store %s at %s,%s: %s",
								tostring(placement.placementId),
								tostring(placement.x),
								tostring(placement.z),
								codeOf(r)
							)
						)
						stored += 1
						storedTotal += 1
						if storedTotal % STORE_BATCH == 0 then
							task.wait(STORE_PAUSE)
						end
					end
				end
			end
			return stored
		end

		ctx.phase("1 store blockers")
		local storedCount = storeBlockers()
		ensureDouglas(1)
		ctx.phase("1 store blockers")
		storedCount += storeBlockers()
		local douglasLeft = false
		for _, placement in snap(R.userId).placements do
			if placement.speciesId == SPECIES and placement.sizeId == SIZE and not placement.reserved then
				douglasLeft = true
				break
			end
		end
		check(douglasLeft, "105 setup: no Medium Douglas Fir left clear of V0/V90")
		call("setStaff", { userId = R.userId, employeeId = "Cashier", count = 1 })
		call("setStaff", { userId = R.userId, employeeId = "Cashier2", count = 1 })
		local input = snapshotInput()
		local okV0, codeV0 = HqMove.checkInput(input, "Stand", V0)
		local okV90, codeV90 = HqMove.checkInput(input, "Stand", V90)
		if not (okV0 and okV90) then
			local code = tostring(codeV0 or codeV90)
			local blocker, blockerCode = firstBlocker()
			if blocker ~= nil then
				check(
					false,
					string.format(
						"V0/V90 blocked: %s by %s@%s,%s",
						tostring(blockerCode),
						tostring(blocker.placementId),
						tostring(blocker.x),
						tostring(blocker.z)
					)
				)
			end
			check(false, string.format("V0/V90 blocked: %s", code))
		end

		-- 2. Fixture.Move of the Stand to V0: attributes and the computer follow, every counter stays.
		ctx.phase("2 move V0")
		local computerBefore = computerSpot()
		check(computerBefore ~= nil, "no ComputerSpot before the move")
		local fromPosition = (computerBefore :: BasePart).Position
		local countersBefore = counterBases()
		check(next(countersBefore) ~= nil, "no CheckoutCounter before the move")
		local requestId = newId()
		local moved = moveHq(V0, requestId)
		check(type(moved) == "table" and moved.ok == true, "Fixture.Move Stand V0 failed: " .. codeOf(moved))
		check(
			poll(function()
				return attributesAre(V0)
			end, WORLD_WAIT),
			"FixtureStandX/Z/Yaw not V0 within 5 s"
		)
		task.wait(1)
		local counterGap = 0
		local countersAfter = counterBases()
		for name, position in countersBefore do
			local after = countersAfter[name]
			check(after ~= nil, name .. " gone after the HQ move")
			local gap = math.sqrt((after.X - position.X) ^ 2 + (after.Z - position.Z) ^ 2)
			counterGap = math.max(counterGap, gap)
			check(gap <= 0.5, string.format("%s moved %.2f studs with the HQ", name, gap))
		end
		local computerAfter = computerSpot()
		check(computerAfter ~= nil, "no ComputerSpot after the move")
		local toPosition = (computerAfter :: BasePart).Position
		local dz = toPosition.Z - fromPosition.Z
		local dx = toPosition.X - fromPosition.X
		check(
			math.abs(dz - -8 * facing()) <= 0.5 and math.abs(dx) <= 0.5,
			string.format("ComputerSpot moved (%.2f, %.2f), expected (0, %d)", dx, dz, -8 * facing())
		)

		-- 3. Replay, a blocked spot, the busy guard.
		ctx.phase("3 refusals")
		local replay = moveHq(V0, requestId)
		check(codeOf(replay) == "DuplicateRequest", "replay returned " .. codeOf(replay))
		local blocked = moveHq({ x = -8, z = 2, yaw = 0 })
		check(codeOf(blocked) == "KeepClear", "(-8, 2, 0) returned " .. codeOf(blocked))
		local salesBefore = snap(R.userId).sales
		local visitId = npcVisit(8)
		local busyState: string? = nil
		check(
			poll(function()
				local visit = visitOf(visitId)
				if visit ~= nil and BUSY_STATES[visit.state] then
					busyState = visit.state
					return true
				end
				return false
			end, 90),
			visitId .. " never reached the checkout queue"
		)
		local busy = moveHq(V90)
		check(codeOf(busy) == "HqBusy", string.format("V90 while %s returned %s", tostring(busyState), codeOf(busy)))
		check(attributesAre(V0), "the HQ left V0 on a busy refusal")

		-- 4. Both cashiers stay at their unmoved posts; the visit is sold once.
		ctx.phase("4 cashiers")
		local center = plotCenter()
		local distances = { math.huge, math.huge }
		for station, role in ipairs({ "Cashier", "Cashier2" }) do
			local post = NpcPath.toWorld(center, NpcPath.staffPoint(station))
			check(
				poll(function()
					local entry = staffEntry(role)
					local model = findStaff(R.plotId, role)
					local root = model and model:FindFirstChild("HumanoidRootPart")
					if entry == nil or entry.state ~= "OnDuty" or not (root and root:IsA("BasePart")) then
						return false
					end
					local position = (root :: BasePart).Position
					distances[station] = math.sqrt((position.X - post.x) ^ 2 + (position.Z - post.z) ^ 2)
					return distances[station] <= 2
				end, 30),
				string.format("%s not OnDuty within 2 studs of staffPoint(%d) in 30 s", role, station)
			)
		end
		check(
			poll(function()
				local visit = visitOf(visitId)
				return visit ~= nil and visit.sold == true
			end, 60),
			visitId .. " not sold within 60 s"
		)
		task.wait(1)
		check(snap(R.userId).sales == salesBefore + 1, "the visit was not sold exactly once")

		-- 5. V90; kept after a rejoin.
		ctx.phase("5 V90 rejoin")
		check(
			poll(function()
				local visit = visitOf(visitId)
				return visit == nil or not BUSY_STATES[visit.state]
			end, 30),
			visitId .. " still at the checkout"
		)
		local turned = moveHq(V90)
		check(type(turned) == "table" and turned.ok == true, "Fixture.Move Stand V90 failed: " .. codeOf(turned))
		call("flush", nil)
		rejoin(R.userId)
		check(
			poll(function()
				local hq = plot():FindFirstChild("StarterSalesTent")
				return attributesAre(V90) and hq ~= nil and hq:GetAttribute("HqLevel") == 2
			end, WORLD_WAIT),
			"HQ not at V90 with HqLevel 2 after the rejoin"
		)
		local detail = string.format(
			"V0 moved, counters stayed (max %.2f studs), computer z %+d; replay DuplicateRequest, (-8,2) KeepClear, "
				.. "V90 HqBusy while %s; cashiers %.2f/%.2f studs; sold once; V90 kept after rejoin, stored %d",
			counterGap,
			-8 * facing(),
			tostring(busyState),
			distances[1],
			distances[2],
			storedCount
		)

		-- 6. Optional hold for the playtester's client checks (LAYOUTCAM screenshots).
		if ServerStorage:GetAttribute("PlaytestHoldLayout") == true then
			ServerStorage:SetAttribute("PlaytestHqReady", true)
			local read = poll(function()
				return ServerStorage:GetAttribute("PlaytestHqRead") == true
			end, 180)
			ServerStorage:SetAttribute("PlaytestHqReady", nil)
			ServerStorage:SetAttribute("PlaytestHqRead", nil)
			if not read then
				detail ..= " hq layout not read"
			end
		end
		return detail
	end

	-- Cleanup: the HQ frame, HQ level, staff, cash and the pause state are always restored.
	local function cleanup()
		pcall(call, "fixturePlacement", { userId = R.userId, reset = true })
		if remembered ~= nil then
			pcall(call, "setStaff", { userId = R.userId, employeeId = "Cashier2", count = remembered.Cashier2 })
			pcall(call, "setStaff", { userId = R.userId, employeeId = "Cashier", count = remembered.Cashier })
			pcall(call, "setProgression", { userId = R.userId, hqLevel = remembered.hqLevel, cash = remembered.cash })
		end
		pcall(call, "pauseCustomers", true)
	end

	local function hqMoveStep(): string
		remembered = nil
		local ok, result = pcall(body)
		cleanup()
		if not ok then
			error(result, 0)
		end
		return result
	end

	addStep("105", "HQ_MOVE", { "03", "104" }, withNpcCleanup(hqMoveStep))
end
