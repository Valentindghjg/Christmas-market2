--!strict
-- Playtest step 113 (full mode): each fixture moves alone (CM2-LAYOUTFREE-b,
-- docs/plans/CM2-LAYOUTFREE-b.md). Installed by RunPlaytest.execute after Steps/HqMove (it uses
-- npcVisit and ensureDouglas). The plan names it 106; 106 is SAVE_TOLERANT, so it runs as 113.
-- `113 FIXTURE_MOVE` (needs 03, 104): setup: customers paused; R's HQ level, cash, staff remembered;
-- `fixturePlacement {reset = true}`, `setProgression {hqLevel = 2, lotExpansion = max(1, saved),
-- cash = 20000, electricNetter = 1}`, `decorClear`, Cashier and Cashier2 1, Netter and LotWorker 0.
-- (a) Checkout2 to the first free spot HqMove.checkInput finds on Grid 2 (yaw 0, not its own) ok;
-- `CheckoutCounter_2.CounterBase` within 0.5 stud (XZ) of its frame point; Cashier2 OnDuty within 2
-- studs of staffPoint(2, layout) within 30 s; a customer buys at station 2. (b) Checkout onto the
-- Stand (-8, -4, 0) KeepClear. (c) the Netting to the first free spot on Grid 2 outside the work
-- yard ok; `NettingMachine.MachineBase` within 0.5 stud of its frame point; Netter and LotWorker 1;
-- one customer buys; while the order is in the input rack or the machine a Netting move is NetBusy;
-- the order reaches the output rack and is loaded. (d) `flush`, `rejoin`: the 15 Fixture<Id>X/Z/Yaw
-- attributes equal the saved layout. Cleanup always: `fixturePlacement {reset = true}`,
-- electricNetter 0, staff, HQ level, cash and the pause state.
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
	local ensureDouglas = ctx.ensureDouglas
	local findNpc = ctx.findNpc
	local findOrder = ctx.findOrder
	local findStaff = ctx.findStaff
	local machineBase = ctx.machineBase
	local npcSnapshot = ctx.npcSnapshot
	local npcVisit = ctx.npcVisit
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local rejoin = ctx.rejoin
	local snap = ctx.snap
	local staffSnapshot = ctx.staffSnapshot
	local withNpcCleanup = ctx.withNpcCleanup

	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local HqFrame = require(Shared:WaitForChild("HqFrame"))
	local HqMove = require(Shared:WaitForChild("HqMove"))
	local LotArt = require(Shared:WaitForChild("LotArt"))

	local WORLD_WAIT = 5
	local GRID = 2
	local STAFF_ROLES = { "Cashier", "Cashier2", "Netter", "LotWorker" }

	local function codeOf(response: any): string
		return tostring(type(response) == "table" and response.errorCode or response)
	end

	local function moveFixture(fixtureId: string, spot): any
		return act(
			R.userId,
			"Fixture.Move",
			{ fixtureId = fixtureId, x = spot.x, z = spot.z, yaw = spot.yaw },
			"fixture_" .. HttpService:GenerateGUID(false)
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

	-- The layout the plot replicates.
	local function plotLayout(): HqFrame.Layout
		local model = plot()
		return HqFrame.layoutFrom(function(name: string): unknown
			return model:GetAttribute(name)
		end)
	end

	local function sameSpot(a: HqFrame.Placement, b: HqFrame.Placement): boolean
		return a.x == b.x and a.z == b.z and a.yaw == b.yaw
	end

	-- The snapshot's lot as a layout input in the plot's layout (trees, break area, lot level).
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
			hq = plotLayout(),
		}
	end

	-- The first spot on Grid 2 (yaw 0, x then z ascending) where fixture `id` fits, else nil.
	local function firstFree(id: string, skip: (spot: HqFrame.Placement) -> boolean): HqFrame.Placement?
		local input = snapshotInput()
		local placement = GameConfig.Placement
		local back = placement.LotHalfDepth + placement.BackDepthPerLevel * input.lotExpansion
		for x = -placement.LotHalfWidth, placement.LotHalfWidth, GRID do
			for z = -back, placement.LotHalfDepth, GRID do
				local spot = { x = x, z = z, yaw = 0 }
				if not skip(spot) and HqMove.checkInput(input, id, spot) then
					return spot
				end
			end
		end
		return nil
	end

	-- The XZ gap (studs) between a world part and lot point `p` in the frame of fixture `id`.
	local function gapTo(part: BasePart, layout: HqFrame.Layout, id: string, p: { x: number, z: number }): number
		local x, z = HqFrame.memberPoint(layout, id, p.x, p.z)
		local world = NpcPath.toWorld(plotCenter(), { x = x, z = z })
		return math.sqrt((part.Position.X - world.x) ^ 2 + (part.Position.Z - world.z) ^ 2)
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

	local function newOrderSince(known: { [number]: boolean }): number?
		for _, order in snap(R.userId).customerOrders do
			if not known[order.orderNumber] then
				return order.orderNumber
			end
		end
		return nil
	end

	local remembered: any = nil

	local function body(): string
		-- Setup.
		ctx.phase("setup")
		call("pauseCustomers", true)
		local before = snap(R.userId)
		remembered = {
			hqLevel = before.progression.hqLevel,
			cash = before.cash,
			staff = {},
		}
		for _, role in STAFF_ROLES do
			remembered.staff[role] = before.staff[role] or 0
		end
		call("fixturePlacement", { userId = R.userId, reset = true })
		local lotLevel = math.max(1, before.progression.lotExpansion or 0)
		call(
			"setProgression",
			{ userId = R.userId, hqLevel = 2, lotExpansion = lotLevel, cash = 20000, electricNetter = 1 }
		)
		call("decorClear", { userId = R.userId })
		for _, role in STAFF_ROLES do
			local count = if role == "Cashier" or role == "Cashier2" then 1 else 0
			call("setStaff", { userId = R.userId, employeeId = role, count = count })
		end
		ensureDouglas(2)

		-- (a) Checkout2 alone.
		ctx.phase("a checkout2")
		local home2 = HqFrame.defaultOf("Checkout2")
		local spot2 = firstFree("Checkout2", function(spot)
			return sameSpot(spot, home2)
		end)
		check(spot2 ~= nil, "no free Checkout2 spot on Grid 2")
		local to2 = spot2 :: HqFrame.Placement
		local moved2 = moveFixture("Checkout2", to2)
		check(type(moved2) == "table" and moved2.ok == true, "Fixture.Move Checkout2 failed: " .. codeOf(moved2))
		local layout = plotLayout()
		check(
			poll(function()
				layout = plotLayout()
				return sameSpot(layout.Checkout2, to2)
			end, WORLD_WAIT),
			"FixtureCheckout2X/Z/Yaw not the new spot within 5 s"
		)
		local counterGap = math.huge
		check(
			poll(function()
				local counter = plot():FindFirstChild("CheckoutCounter_2")
				local base = counter and counter:FindFirstChild("CounterBase", true)
				if not (base and base:IsA("BasePart")) then
					return false
				end
				counterGap = gapTo(base, layout, "Checkout2", LotArt.counterAt(2))
				return counterGap <= 0.5
			end, WORLD_WAIT),
			string.format("CheckoutCounter_2 %.2f studs from its frame point", counterGap)
		)
		local post = NpcPath.toWorld(plotCenter(), NpcPath.staffPoint(2, layout))
		local postGap = math.huge
		check(
			poll(function()
				local entry = staffEntry("Cashier2")
				local model = findStaff(R.plotId, "Cashier2")
				local root = model and model:FindFirstChild("HumanoidRootPart")
				if entry == nil or entry.state ~= "OnDuty" or not (root and root:IsA("BasePart")) then
					return false
				end
				local position = (root :: BasePart).Position
				postGap = math.sqrt((position.X - post.x) ^ 2 + (position.Z - post.z) ^ 2)
				return postGap <= 2
			end, 30),
			string.format("Cashier2 not OnDuty within 2 studs of staffPoint(2, layout) in 30 s (%.2f)", postGap)
		)
		local salesBefore = snap(R.userId).sales
		local visits = { npcVisit(8), npcVisit(20) }
		local station2Visit: string? = nil
		check(
			poll(function()
				for _, visitId in visits do
					local visit = visitOf(visitId)
					if visit ~= nil and visit.station == 2 and visit.sold == true then
						station2Visit = visitId
						return true
					end
				end
				return false
			end, 120),
			"no customer bought at the moved station 2 within 120 s"
		)
		check(snap(R.userId).sales > salesBefore, "the station-2 sale did not count")

		-- (b) A checkout onto the Stand.
		ctx.phase("b keep clear")
		local onStand = moveFixture("Checkout", { x = -8, z = -4, yaw = 0 })
		check(codeOf(onStand) == "KeepClear", "Checkout onto the Stand returned " .. codeOf(onStand))

		-- (c) The Netting outside the work yard; the staff netting follows it.
		ctx.phase("c netting")
		local yard = GameConfig.HqMove.WorkYard
		local spotN = firstFree("Netting", function(spot)
			return spot.x > yard.minX and spot.x < yard.maxX and spot.z > yard.minZ and spot.z < yard.maxZ
		end)
		check(spotN ~= nil, "no free Netting spot outside the work yard on Grid 2")
		local toN = spotN :: HqFrame.Placement
		local busyNow = moveFixture("Netting", toN)
		if codeOf(busyNow) == "NetBusy" then
			-- A station-2 order may still be in the machine; wait until it is loaded.
			check(
				poll(function()
					return #snap(R.userId).customerOrders == 0
				end, 120),
				"orders still open before the Netting move"
			)
			busyNow = moveFixture("Netting", toN)
		end
		check(type(busyNow) == "table" and busyNow.ok == true, "Fixture.Move Netting failed: " .. codeOf(busyNow))
		local machineGap = math.huge
		local centre = GameConfig.Netting.ElectricMachine
		check(
			poll(function()
				layout = plotLayout()
				if not sameSpot(layout.Netting, toN) then
					return false
				end
				machineGap = gapTo(machineBase(), layout, "Netting", centre)
				return machineGap <= 0.5
			end, WORLD_WAIT),
			string.format("NettingMachine %.2f studs from its frame point", machineGap)
		)
		call("setStaff", { userId = R.userId, employeeId = "Netter", count = 1 })
		call("setStaff", { userId = R.userId, employeeId = "LotWorker", count = 1 })
		local known: { [number]: boolean } = {}
		local loadedBefore = snap(R.userId).loadedOrders
		for _, order in snap(R.userId).customerOrders do
			known[order.orderNumber] = true
		end
		npcVisit(8)
		local orderNumber: number? = nil
		check(
			poll(function()
				orderNumber = newOrderSince(known)
				return orderNumber ~= nil
			end, 120),
			"no sale for the netting check within 120 s"
		)
		local number = orderNumber :: number
		local busyCode = "none"
		local sawOutput = false
		check(
			poll(function()
				local row = findOrder(snap(R.userId), number)
				if row ~= nil and (row.stage == "input" or row.stage == "machine") and busyCode == "none" then
					busyCode = codeOf(moveFixture("Netting", HqFrame.defaultOf("Netting")))
				end
				if row ~= nil and row.stage == "output" then
					sawOutput = true
				end
				return busyCode ~= "none" and sawOutput
			end, 90),
			string.format("order #%d: busy %s, output rack %s within 90 s", number, busyCode, tostring(sawOutput))
		)
		check(busyCode == "NetBusy", "a Netting move with a tree in the rack returned " .. busyCode)
		check(sameSpot(plotLayout().Netting, toN), "the Netting moved on a busy refusal")
		check(
			poll(function()
				return findOrder(snap(R.userId), number) == nil
			end, 90),
			"order #" .. number .. " not loaded within 90 s"
		)
		check(snap(R.userId).loadedOrders == loadedBefore + 1, "loadedOrders did not rise by 1")

		-- (d) Kept after a rejoin.
		ctx.phase("d rejoin")
		local saved = plotLayout()
		call("flush", nil)
		rejoin(R.userId)
		local mismatch = "none"
		check(
			poll(function()
				local now = plotLayout()
				for _, id in GameConfig.HqMove.FixtureIds do
					if not sameSpot(now[id], saved[id]) then
						mismatch = id
						return false
					end
				end
				return sameSpot(saved.Checkout2, to2) and sameSpot(saved.Netting, toN)
			end, WORLD_WAIT),
			"fixture attributes differ from the save after the rejoin: " .. mismatch
		)
		return string.format(
			"Checkout2 at (%d, %d), counter %.2f, Cashier2 %.2f studs, sold %s; Checkout on Stand KeepClear; "
				.. "Netting at (%d, %d), machine %.2f, NetBusy, order #%d via the output rack loaded; kept after rejoin",
			to2.x,
			to2.z,
			counterGap,
			postGap,
			tostring(station2Visit),
			toN.x,
			toN.z,
			machineGap,
			number
		)
	end

	-- Cleanup: the layout, the machine, staff, HQ level, cash and the pause state are always restored.
	local function cleanup()
		pcall(call, "fixturePlacement", { userId = R.userId, reset = true })
		pcall(call, "setProgression", { userId = R.userId, electricNetter = 0 })
		if remembered ~= nil then
			for _, role in STAFF_ROLES do
				pcall(call, "setStaff", { userId = R.userId, employeeId = role, count = remembered.staff[role] })
			end
			pcall(call, "setProgression", { userId = R.userId, hqLevel = remembered.hqLevel, cash = remembered.cash })
		end
		pcall(call, "pauseCustomers", true)
	end

	local function fixtureStep(): string
		remembered = nil
		local ok, result = pcall(body)
		cleanup()
		if not ok then
			error(result, 0)
		end
		return result
	end

	addStep("113", "FIXTURE_MOVE", { "03", "104" }, withNpcCleanup(fixtureStep))
end
