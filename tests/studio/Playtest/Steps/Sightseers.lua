--!strict
-- Playtest step 100 (full mode): decor appeal, sightseers and tips (CM2-35c,
-- docs/plans/CM2-35c.md). Installed by RunPlaytest.execute right after Steps/Cocoa. Drives the real
-- player R through Decor.Place and Decor.Move; the tip roll is forced with `decorTipRoll`, the
-- sightseer spawned with `sightseerVisit`, the counters read with `decorStats`.
-- `100 DECOR_SIGHTSEERS` (needs 03, 92): (1) customers paused, `npcReset`, `cocoaOwned {owned =
-- false}`, `decorClear`, `decorGate {open = true}`, crate LightArch x1, placed on a free spot at yaw
-- 0: percent 12, extra 10 (CM2-DECORECON-a). (2) Decor.Move to another free spot: percent still 12. (3) `decorTipRoll
-- {mode = "tip"}`, a sightseer: within 60 s ViewingDecor, the root within 3 studs (XZ) of the moved
-- entry's stand; within 2 s cash +tipFor(12) exactly; tipsToday, sightseersToday and visitsToday
-- up. (4) within 60 s the visit is gone, no WalkingToTree or Queued; sales, customerVisits and
-- walkedOut unchanged. (5) `decorTipRoll {mode = "none"}`, a second sightseer: a look, cash
-- unchanged 3 s later, visitsToday +1, tipsToday unchanged. (6) flush + rejoin: tipsTotal,
-- sightseersToday and visitsToday unchanged. (7) always: `decorTipRoll {mode = "auto"}`,
-- `pauseCustomers false`, `decorClear`, `decorCrate {count = 0}`, `decorGate {clear = true}`.
return function(ctx: any)
	local GameConfig = ctx.GameConfig
	local HttpService = ctx.HttpService
	local NpcPath = ctx.NpcPath
	local R = ctx.R
	local ReplicatedStorage = ctx.ReplicatedStorage
	local act = ctx.act
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local findNpc = ctx.findNpc
	local npcSnapshot = ctx.npcSnapshot
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local rejoin = ctx.rejoin
	local snap = ctx.snap
	local withNpcCleanup = ctx.withNpcCleanup

	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local DecorAppeal = require(Shared:WaitForChild("DecorAppeal"))
	local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))
	local Stocking = require(Shared:WaitForChild("Stocking"))

	local ARCH = "MarketLightArch"
	local GRID = GameConfig.DecorPlacement.Grid
	local NO_SHOP_STATES = { WalkingToTree = true, Queued = true }

	local function codeOf(response: any): string
		return tostring(type(response) == "table" and response.errorCode or response)
	end

	local function newId(): string
		return "dec35c_" .. HttpService:GenerateGUID(false)
	end

	local function placeDecor(itemId: string, x: number, z: number, yaw: number): any
		return act(R.userId, "Decor.Place", { itemId = itemId, x = x, z = z, yaw = yaw }, newId())
	end

	local function moveDecor(placementId: string, x: number, z: number, yaw: number): any
		return act(R.userId, "Decor.Move", { placementId = placementId, x = x, z = z, yaw = yaw }, newId())
	end

	-- The snapshot's layout as a check input (trees, level, break area, placed decor).
	local function layoutOf(data: any): Stocking.LayoutInput
		local trees = {}
		for _, placement in ipairs(data.placements or {}) do
			if type(placement.x) == "number" and type(placement.z) == "number" then
				table.insert(trees, { x = placement.x, z = placement.z, sizeId = placement.sizeId })
			end
		end
		local progression = data.progression
		local area = data.breakArea
		return {
			lotExpansion = if type(progression) == "table" then progression.lotExpansion else 0,
			trees = trees,
			breakArea = if type(area) == "table" then { x = area.x, z = area.z } else nil,
			decor = DecorPlacement.boxes(data.decorPlacements or {}),
		}
	end

	-- The first free spot on the Grid for itemId at yaw, skipping (skipX, skipZ), or nil.
	local function freeSpot(input: Stocking.LayoutInput, itemId: string, yaw: number, skipX: number?, skipZ: number?)
		local half = GameConfig.Placement.LotHalfWidth
		for z = 26, -26, -1 do
			for x = -half, half, 1 do
				local sx = math.floor(x / GRID + 0.5) * GRID
				local sz = math.floor(z / GRID + 0.5) * GRID
				if (sx ~= skipX or sz ~= skipZ) and DecorPlacement.check(input, itemId, sx, sz, yaw) then
					return sx, sz
				end
			end
		end
		return nil, nil
	end

	local function plotCenter(): Vector3
		local plot = plotFolder(R.plotId) :: Model
		return (plot.PrimaryPart :: BasePart).Position
	end

	local function facingOf(): number
		return Stocking.facing(plotCenter().Z)
	end

	local function entryOf(placementId: string): any
		for _, entry in ipairs(snap(R.userId).decorPlacements or {}) do
			if entry.id == placementId then
				return entry
			end
		end
		return nil
	end

	-- The world XZ of an entry's sightseer stand point (DecorAppeal.stops of that entry alone).
	local function standPoint(entry: any): Vector3
		local center = plotCenter()
		local stop = DecorAppeal.stops({ entry }, facingOf(), 0)[1]
		local w = NpcPath.toWorld({ x = center.X, z = center.Z }, stop.stand)
		return Vector3.new(w.x, center.Y, w.z)
	end

	local function avatarOf(visitId: string): Model?
		local plot = plotFolder(R.plotId)
		local customers = plot and plot:FindFirstChild("Customers")
		if customers == nil then
			return nil
		end
		for _, model in customers:GetChildren() do
			if model:IsA("Model") and model:GetAttribute("NpcVisitId") == visitId then
				return model
			end
		end
		return nil
	end

	local function stateOf(visitId: string): string?
		local visit = findNpc(npcSnapshot(), visitId)
		return if visit then visit.state else nil
	end

	local function stats(): any
		return call("decorStats", { userId = R.userId })
	end

	local function cash(): number
		return snap(R.userId).cash
	end

	local function body(): string
		-- (1) one LightArch at yaw 0.
		call("pauseCustomers", true)
		call("npcReset", nil)
		-- CM2-97FIX: start at the morning so no day rollover resets the per-day counters mid-step.
		call("setDay", { userId = R.userId, elapsed = 0 })
		check(call("cocoaOwned", { userId = R.userId, owned = false }) == true, "cocoaOwned false")
		call("decorClear", { userId = R.userId })
		check(call("decorGate", { open = true }) == true, "decorGate open")
		check(call("decorCrate", { userId = R.userId, itemId = ARCH, count = 1 }) == true, "decorCrate LightArch")
		local x, z = freeSpot(layoutOf(snap(R.userId)), ARCH, 0, nil, nil)
		check(x ~= nil, "no free spot for the LightArch")
		local placed = placeDecor(ARCH, x :: number, z :: number, 0)
		check(type(placed) == "table" and placed.ok == true, "LightArch place failed: " .. codeOf(placed))
		local archId = placed.data.placementId :: string
		local first = stats()
		check(first.percent == 12, "percent " .. tostring(first.percent) .. ", expected 12")
		check(first.extraStoppingPercent == 10, "extra " .. tostring(first.extraStoppingPercent) .. ", expected 10")

		-- (2) moved: the percent stays.
		local data = snap(R.userId)
		local input = layoutOf(data)
		input.decor = DecorPlacement.boxes(data.decorPlacements or {}, archId)
		local mx, mz = freeSpot(input, ARCH, 0, x, z)
		check(mx ~= nil, "no second spot for the LightArch")
		local moved = moveDecor(archId, mx :: number, mz :: number, 0)
		check(type(moved) == "table" and moved.ok == true, "Decor.Move failed: " .. codeOf(moved))
		check(stats().percent == 12, "percent changed after the move")
		local entry = entryOf(archId)
		check(entry ~= nil and entry.x == mx and entry.z == mz, "moved entry not at the new spot")

		-- (3) a tipping sightseer at the moved stand.
		local tip = DecorAppeal.tipFor(12)
		call("decorTipRoll", { mode = "tip" })
		local before = snap(R.userId)
		local beforeStats = stats()
		local cashBefore = before.cash
		local visitId = call("sightseerVisit", { userId = R.userId })
		check(
			poll(function()
				return stateOf(visitId) == "ViewingDecor"
			end, 60),
			"no ViewingDecor within 60 s (state " .. tostring(stateOf(visitId)) .. ")"
		)
		local avatar = avatarOf(visitId)
		check(avatar ~= nil, "sightseer avatar missing")
		local root = (avatar :: Model):FindFirstChild("HumanoidRootPart") :: BasePart
		local target = standPoint(entry)
		local dx, dz = root.Position.X - target.X, root.Position.Z - target.Z
		local distance = math.sqrt(dx * dx + dz * dz)
		check(distance <= 3, string.format("sightseer %.2f studs from the moved stand", distance))
		check(
			poll(function()
				return cash() == cashBefore + tip
			end, 2),
			string.format("cash %d, expected %d", cash(), cashBefore + tip)
		)
		local afterTip = stats()
		check(afterTip.tipsToday == beforeStats.tipsToday + tip, "tipsToday " .. tostring(afterTip.tipsToday))
		check(
			afterTip.sightseersToday == beforeStats.sightseersToday + 1,
			"sightseersToday " .. tostring(afterTip.sightseersToday)
		)
		check(afterTip.visitsToday == beforeStats.visitsToday + 1, "visitsToday " .. tostring(afterTip.visitsToday))

		-- (4) it leaves without shopping.
		local shopped = false
		local gone = poll(function()
			local visit = findNpc(npcSnapshot(), visitId)
			if visit == nil then
				return true
			end
			for _, state in ipairs(visit.history or {}) do
				shopped = shopped or NO_SHOP_STATES[state] == true
			end
			return false
		end, 60)
		check(gone, "sightseer still live after 60 s (state " .. tostring(stateOf(visitId)) .. ")")
		check(not shopped, "sightseer entered WalkingToTree or Queued")
		local after = snap(R.userId)
		check(after.sales == before.sales, "sales changed")
		check(after.customerVisits == before.customerVisits, "customerVisits changed")
		check(after.walkedOutCustomers == before.walkedOutCustomers, "walkedOut changed")

		-- (5) no tip on the second visit.
		call("decorTipRoll", { mode = "none" })
		local noTipStats = stats()
		local secondId = call("sightseerVisit", { userId = R.userId })
		check(
			poll(function()
				return stateOf(secondId) == "ViewingDecor"
			end, 60),
			"second sightseer: no ViewingDecor within 60 s (state " .. tostring(stateOf(secondId)) .. ")"
		)
		local cashSecond = cash()
		task.wait(3)
		check(cash() == cashSecond, "cash moved without a tip")
		local second = stats()
		check(second.visitsToday == noTipStats.visitsToday + 1, "second visitsToday " .. tostring(second.visitsToday))
		check(second.tipsToday == noTipStats.tipsToday, "tipsToday moved without a tip")
		call("npcReset", nil)

		-- (6) the counters survive a rejoin.
		call("flush", nil)
		rejoin(R.userId)
		local kept = stats()
		check(kept.tipsTotal == second.tipsTotal, "tipsTotal after rejoin " .. tostring(kept.tipsTotal))
		check(kept.sightseersToday == second.sightseersToday, "sightseersToday after rejoin")
		check(kept.visitsToday == second.visitsToday, "visitsToday after rejoin")
		return string.format(
			"12%% after place and move; sightseer %.2f studs from the moved stand, tip +$%d once; no shopping; "
				.. "no-tip visit counted; counters kept after rejoin",
			distance,
			tip
		)
	end

	addStep(
		"100",
		"DECOR_SIGHTSEERS",
		{ "03", "92" },
		withNpcCleanup(function()
			local ok, result = pcall(body)
			pcall(call, "decorTipRoll", { mode = "auto" })
			pcall(call, "pauseCustomers", false)
			pcall(call, "decorClear", { userId = R.userId })
			pcall(call, "decorCrate", { userId = R.userId, itemId = ARCH, count = 0 })
			pcall(call, "decorGate", { clear = true })
			if not ok then
				error(result, 0)
			end
			return result
		end)
	)
end
