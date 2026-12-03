--!strict
-- Playtest step 96 (full mode): the hot chocolate vending machine (CM2-COCOA1,
-- docs/plans/CM2-COCOA1.md). Installed by RunPlaytest.execute after Steps/Passersby (it uses
-- ensureDouglas from Steps/Npc). Drives the real player R through Cocoa.Buy, Decor.Place and
-- Decor.PickUp; the roll is forced with `cocoaRoll`, ownership reset with `cocoaOwned`.
-- `96 COCOA_MACHINE` (needs 03, 92): customers paused; `cocoaOwned {owned = false}`, `decorClear`;
-- without `ArtAssets/Decor/CocoaMachine` the gate is forced open and the run records "Primitive",
-- else "Art". (a) cash 10000: Cocoa.Buy {} ok, cash 7500; the same request ID `DuplicateRequest`, a
-- new one `AlreadyOwned`, cash 7500. (b) the crate lists CocoaMachine x1; Decor.Place on a free
-- back-area spot at yaw 0; `Decor_<id>` has ItemId CocoaMachine. (c) `cocoaRoll {mode = "buy"}`,
-- npcVisit 1: within 40 s DrinkingCocoa, the root within 2.5 studs (XZ) of `CupSpot` (art) or the
-- R3 stand point, a `CocoaCup` child, cash exactly +25 within 2 s; within 6 s Browsing and the cup
-- gone; within 150 s the visit leaves, no snap on the cocoa leg. (d) `cocoaRoll {mode = "skip"}`:
-- the next visit has no cocoa state. (e) Decor.PickUp: crate x1; flush + rejoin: still owned.
-- (f) always: `cocoaRoll {mode = "auto"}`, `cocoaOwned {owned = false}`, `decorClear`,
-- `decorGate {clear = true}`. (g) the look check (yaw 0 and 90, lit panel, customer on the pad)
-- is done by hand from screenshots.
return function(ctx: any)
	local ArtLibrary = ctx.ArtLibrary
	local GameConfig = ctx.GameConfig
	local HttpService = ctx.HttpService
	local NpcPath = ctx.NpcPath
	local R = ctx.R
	local ReplicatedStorage = ctx.ReplicatedStorage
	local act = ctx.act
	local actOk = ctx.actOk
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local findNpc = ctx.findNpc
	local npcSnapshot = ctx.npcSnapshot
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local rejoin = ctx.rejoin
	local snap = ctx.snap
	local snapLogOf = ctx.snapLogOf
	local withNpcCleanup = ctx.withNpcCleanup

	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local CocoaMachine = require(Shared:WaitForChild("CocoaMachine"))
	local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
	local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))
	local Stocking = require(Shared:WaitForChild("Stocking"))

	local ID = GameConfig.CocoaMachine.Id
	local PRICE = GameConfig.CocoaMachine.Price
	local CUP = GameConfig.CocoaMachine.CupPrice
	local GRID = GameConfig.DecorPlacement.Grid
	local WORLD_WAIT = 5
	local COCOA_STATES = { WalkingToCocoa = true, DrinkingCocoa = true }

	local function codeOf(response: any): string
		return tostring(type(response) == "table" and response.errorCode or response)
	end

	local function newId(): string
		return "cocoa1_" .. HttpService:GenerateGUID(false)
	end

	local function cash(): number
		return snap(R.userId).cash
	end

	local function crateCount(): number
		local crate = actOk(R.userId, "Company.GetSummary", {}).decorCrate
		for _, item in ipairs(if type(crate) == "table" and type(crate.items) == "table" then crate.items else {}) do
			if item.id == ID then
				return item.count
			end
		end
		return 0
	end

	local function plotCenter(): Vector3
		local plot = plotFolder(R.plotId) :: Model
		return (plot.PrimaryPart :: BasePart).Position
	end

	local function decorModel(placementId: string): Model?
		local plot = plotFolder(R.plotId)
		local folder = plot and plot:FindFirstChild("Decor")
		local model = folder and folder:FindFirstChild("Decor_" .. placementId)
		return if model and model:IsA("Model") then model else nil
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

	-- The first free back-area spot on the Grid at yaw 0 (DECO3 freeSpot), or nil.
	local function freeSpot(input: Stocking.LayoutInput): (number?, number?)
		local half = GameConfig.Placement.LotHalfWidth
		local back = -(GameConfig.Placement.LotHalfDepth + 1)
		local deepest = -(
			GameConfig.Placement.LotHalfDepth + GameConfig.Placement.BackDepthPerLevel * (input.lotExpansion or 0)
		)
		for z = back, deepest, -1 do
			for x = -half, half, 1 do
				local sx = math.floor(x / GRID + 0.5) * GRID
				local sz = math.floor(z / GRID + 0.5) * GRID
				if DecorPlacement.check(input, ID, sx, sz, 0) then
					return sx, sz
				end
			end
		end
		for z = 26, -26, -1 do
			for x = -half, half, 1 do
				local sx = math.floor(x / GRID + 0.5) * GRID
				local sz = math.floor(z / GRID + 0.5) * GRID
				if DecorPlacement.check(input, ID, sx, sz, 0) then
					return sx, sz
				end
			end
		end
		return nil, nil
	end

	-- The world XZ the buyer should stand on: the art's CupSpot, else the R3 stand point.
	local function standPoint(placementId: string, entry: any): Vector3
		local model = decorModel(placementId)
		local spot = model and model:FindFirstChild("CupSpot", true)
		if spot and spot:IsA("Attachment") then
			return spot.WorldPosition
		end
		local center = plotCenter()
		local stand = CocoaMachine.spots(entry, Stocking.facing(center.Z))
		local w = NpcPath.toWorld({ x = center.X, z = center.Z }, stand)
		return Vector3.new(w.x, center.Y, w.z)
	end

	local function body(): string
		call("pauseCustomers", true)
		call("cocoaRoll", { mode = "auto" })
		check(call("cocoaOwned", { userId = R.userId, owned = false }) == true, "cocoaOwned false")
		call("decorClear", { userId = R.userId })
		call("decorGate", { clear = true })
		local hasArt = ArtLibrary.find(ArtLibrary.root(ReplicatedStorage), DecorFootprint.artPath(ID)) ~= nil
		if not hasArt then
			check(call("decorGate", { open = true }) == true, "decorGate open")
		end
		local mode = if hasArt then "Art" else "Primitive"

		-- (a) bought once.
		call("setProgression", { userId = R.userId, cash = 10000 })
		local requestId = newId()
		local bought = act(R.userId, "Cocoa.Buy", {}, requestId)
		check(type(bought) == "table" and bought.ok == true, "Cocoa.Buy failed: " .. codeOf(bought))
		check(cash() == 10000 - PRICE, string.format("cash %d after the buy, expected %d", cash(), 10000 - PRICE))
		local replay = act(R.userId, "Cocoa.Buy", {}, requestId)
		check(codeOf(replay) == "DuplicateRequest", "replay returned " .. codeOf(replay))
		local again = act(R.userId, "Cocoa.Buy", {}, newId())
		check(codeOf(again) == "AlreadyOwned", "second buy returned " .. codeOf(again))
		check(cash() == 10000 - PRICE, "cash moved on a replay or a second buy")

		-- (b) crate x1, placed.
		check(crateCount() == 1, string.format("crate lists the machine x%d, expected 1", crateCount()))
		local x, z = freeSpot(layoutOf(snap(R.userId)))
		check(x ~= nil, "no free spot for the machine")
		local placed = act(R.userId, "Decor.Place", { itemId = ID, x = x, z = z, yaw = 0 }, newId())
		check(type(placed) == "table" and placed.ok == true, "Decor.Place failed: " .. codeOf(placed))
		local placementId = placed.data.placementId :: string
		check(
			poll(function()
				return decorModel(placementId) ~= nil
			end, WORLD_WAIT),
			"no Decor_" .. placementId .. " model"
		)
		local machine = decorModel(placementId) :: Model
		check(machine:GetAttribute("ItemId") == ID, "Decor model ItemId " .. tostring(machine:GetAttribute("ItemId")))
		check(
			machine:GetAttribute("LotArtMode") == mode,
			string.format("machine is %s, expected %s", tostring(machine:GetAttribute("LotArtMode")), mode)
		)
		local entry = { id = placementId, itemId = ID, x = x :: number, z = z :: number, yaw = 0 }

		-- (c) a buyer takes a cup.
		ctx.ensureDouglas(1)
		call("cocoaRoll", { mode = "buy" })
		local cashBefore = cash()
		local visitId = call("npcVisit", { userId = R.userId, profile = 1 })
		check(
			poll(function()
				return stateOf(visitId) == "DrinkingCocoa"
			end, 40),
			"no DrinkingCocoa within 40 s (state " .. tostring(stateOf(visitId)) .. ")"
		)
		local avatar = avatarOf(visitId)
		check(avatar ~= nil, "buyer avatar missing")
		local root = (avatar :: Model):FindFirstChild("HumanoidRootPart") :: BasePart
		local target = standPoint(placementId, entry)
		local dx, dz = root.Position.X - target.X, root.Position.Z - target.Z
		local distance = math.sqrt(dx * dx + dz * dz)
		check(distance <= 2.5, string.format("buyer %.2f studs from the stand spot", distance))
		check((avatar :: Model):FindFirstChild("CocoaCup") ~= nil, "buyer holds no CocoaCup")
		check(
			poll(function()
				return cash() == cashBefore + CUP
			end, 2),
			string.format("cash %d, expected %d", cash(), cashBefore + CUP)
		)
		check(
			poll(function()
				return stateOf(visitId) == "Browsing"
			end, 6),
			"no Browsing within 6 s after the cup (state " .. tostring(stateOf(visitId)) .. ")"
		)
		local after = avatarOf(visitId)
		check(after == nil or after:FindFirstChild("CocoaCup") == nil, "cup still held while browsing")
		check(
			poll(function()
				return stateOf(visitId) == nil
			end, 150),
			"buyer visit still live after 150 s"
		)
		local snaps = snapLogOf(visitId)
		check(string.find(snaps, "WalkingToCocoa", 1, true) == nil, "snap on the cocoa leg: " .. snaps)

		-- (d) a skipped roll.
		call("cocoaRoll", { mode = "skip" })
		ctx.ensureDouglas(1)
		local skipId = call("npcVisit", { userId = R.userId, profile = 1 })
		local cocoaSeen = false
		local browsed = poll(function()
			local visit = findNpc(npcSnapshot(), skipId)
			if visit == nil then
				return true
			end
			for _, state in ipairs(visit.history or {}) do
				cocoaSeen = cocoaSeen or COCOA_STATES[state] == true
			end
			return table.find(visit.history or {}, "Browsing") ~= nil and visit.state ~= "Browsing"
		end, 90)
		check(browsed, "skipped visit never left Browsing")
		check(not cocoaSeen, "skipped visit entered a cocoa state")
		call("npcReset", nil)

		-- (e) picked up and kept.
		local picked = act(R.userId, "Decor.PickUp", { placementId = placementId }, newId())
		check(type(picked) == "table" and picked.ok == true, "Decor.PickUp failed: " .. codeOf(picked))
		check(crateCount() == 1, string.format("crate lists the machine x%d after pick up", crateCount()))
		call("flush", nil)
		rejoin(R.userId)
		check(snap(R.userId).cocoaMachine == true, "machine not owned after rejoin")
		return string.format(
			"%s; bought -$%d once, replay DuplicateRequest, AlreadyOwned; placed; buyer %.2f studs from the spot, "
				.. "cup, +$%d, browsed, left; skip had no cocoa state; picked up, owned after rejoin",
			mode,
			PRICE,
			distance,
			CUP
		)
	end

	addStep(
		"96",
		"COCOA_MACHINE",
		{ "03", "92" },
		withNpcCleanup(function()
			local ok, result = pcall(body)
			pcall(call, "cocoaRoll", { mode = "auto" })
			pcall(call, "cocoaOwned", { userId = R.userId, owned = false })
			pcall(call, "decorClear", { userId = R.userId })
			pcall(call, "decorGate", { clear = true })
			if not ok then
				error(result, 0)
			end
			return result
		end)
	)
end
