--!strict
-- Playtest steps 92 and 92b (full mode): placing decor from the crate (CM2-DECO3,
-- docs/plans/CM2-DECO3.md). Installed by RunPlaytest.execute right after Steps/Decor. Drives the
-- real player R through Decor.Place / Decor.PickUp; crate counts come from the `decorCrate` hook.
-- Free spots come from scanning the decor Grid with DecorPlacement.check on the snapshot.
-- `92 DECOR_PLACE` (needs 03, 91): customers paused; `decorClear`; crate GiftPile 2, LanternRow 1.
-- (a) GiftPile placed, crate 1; `Decor_<placementId>` is "Art", its collider CanCollide in the
-- stand's collision group with the `DecorPickUp` prompt. (b) the same request ID is
-- `DuplicateRequest`. (c) (35, -10) in the bays is `InvalidPlacement`. (d) LanternRow at yaw 90:
-- the model yaw equals DecorPlacement.worldYaw within 0.01. (e) GiftPile picked up: crate 2, model
-- gone. (f) after `flush` and `rejoin` the LanternRow is back. Always `decorClear` and
-- `decorGate {clear = true}` afterwards.
-- `92b DECOR_LOOK` (needs 92): first every id's model `ArtAssets/Decor/<id>` (all missing ones in one
-- fail, gate never forced open; Amendment 1); Winter ids join once WinterEnabled (c2); lot expansion max; all ids placed (34; 38 with Winter) at yaw 0 in the back area; each
-- "Art", extents within the envelope + 0.05, Neon only in Glow/Lights/Flames/Flame/Star; holds 60 s
-- (ServerStorage `PlaytestDecorLookReady`) for the playtester's screenshots; picks all up.
-- `92c LAYOUT_MOVE` (needs 03, 92; CM2-32/33a): Decor.Move of GiftPile A (same id, attributes,
-- crate unchanged), refused onto B and into the bays, replay DuplicateRequest, the Cocoa Machine
-- moved as one, B picked up, both moves kept after `flush` and `rejoin`. With ServerStorage
-- `PlaytestHoldLayout` it holds up to 180 s for the playtester (Amendment 1); `pauseCustomers` goes
-- back to the state it found.
-- `116 TREE_BESIDE_DECOR` (needs 03, 92; CM2-HOTFIX5): lot expansion max; every 92b id placed at
-- (0, -50) at yaw 0, 90 or 45 in turn: "Art", Collider_Body solid and sized as measured (collision
-- unchanged); a Medium Douglas probe inside the clearance is `TooClose`; trees on the four sides
-- just outside the base and the canopy radius are placed (a side blocked only by this step's own
-- trees is skipped; +x always fits); with ServerStorage `PlaytestHoldTreeBeside` it holds up to 12 s
-- per id (`PlaytestTreeBesideReady` = id); trees stored back, decor picked up; `pauseCustomers`
-- goes back to the state it found. Amendment 1: every tree within CLEAR_RADIUS of (0, -50) is
-- stored first and placed back in cleanup (also on failure); a DecorPlacement.check pre-check
-- reports "<id> spot blocked: <code>"; the result adds the moved and restored counts.
return function(ctx: any)
	local ArtLibrary = ctx.ArtLibrary
	local GameConfig = ctx.GameConfig
	local HttpService = ctx.HttpService
	local R = ctx.R
	local ReplicatedStorage = ctx.ReplicatedStorage
	local ServerStorage = ctx.ServerStorage
	local act = ctx.act
	local addStep = ctx.addStep
	local advance = ctx.advance -- CM2-HOTFIX5
	local awaitDelivery = ctx.awaitDelivery -- CM2-HOTFIX5
	local bayWith = ctx.bayWith -- CM2-HOTFIX5
	local call = ctx.call
	local check = ctx.check
	local orderTrees = ctx.orderTrees -- CM2-HOTFIX5
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local rejoin = ctx.rejoin
	local snap = ctx.snap
	local stockPayload = ctx.stockPayload -- CM2-HOTFIX5

	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
	local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))
	local DecorShop = require(Shared:WaitForChild("DecorShop"))
	local Stocking = require(Shared:WaitForChild("Stocking"))

	local GIFT = "MarketGiftPile"
	local LANTERNS = "MarketLanternRow"
	local GRID = GameConfig.DecorPlacement.Grid
	local STRUCTURE_GROUP = GameConfig.Customers.Npc.CollisionGroups.Structure
	local NEON_PARTS = { Glow = true, Lights = true, Flames = true, Flame = true, Star = true }
	local WORLD_WAIT = 5
	local LIMIT_PAUSE = 1.1 -- 10 actions per 10 s per action kind
	local HOLD_SECONDS = 60

	local function codeOf(response: any): string
		return tostring(type(response) == "table" and response.errorCode or response)
	end

	local function newId(): string
		return "deco3_" .. HttpService:GenerateGUID(false)
	end

	local function placeDecor(itemId: string, x: number, z: number, yaw: number, requestId: string?): any
		return act(R.userId, "Decor.Place", { itemId = itemId, x = x, z = z, yaw = yaw }, requestId or newId())
	end

	local function pickUp(placementId: string): any
		return act(R.userId, "Decor.PickUp", { placementId = placementId }, newId())
	end

	local function crate(id: string): number
		local inventory = snap(R.userId).decorInventory
		return if type(inventory) == "table" then inventory[id] or 0 else 0
	end

	local function decorFolder(): Instance?
		local plot = plotFolder(R.plotId)
		return plot and plot:FindFirstChild("Decor")
	end

	local function decorModel(placementId: string): Model?
		local folder = decorFolder()
		local model = folder and folder:FindFirstChild("Decor_" .. placementId)
		return if model and model:IsA("Model") then model else nil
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

	-- The first free spot on the Grid for itemId at yaw (z from zFrom toward zTo), or nil.
	local function freeSpot(input: Stocking.LayoutInput, itemId: string, yaw: number, zFrom: number, zTo: number)
		local half = GameConfig.Placement.LotHalfWidth
		local step = if zTo >= zFrom then 1 else -1
		for z = zFrom, zTo, step do
			for x = -half, half, 1 do
				local sx = math.floor(x / GRID + 0.5) * GRID
				local sz = math.floor(z / GRID + 0.5) * GRID
				if DecorPlacement.check(input, itemId, sx, sz, yaw) then
					return sx, sz
				end
			end
		end
		return nil, nil
	end

	local function modelYaw(model: Model): number
		local look = model:GetPivot().LookVector
		return math.atan2(-look.X, -look.Z)
	end

	local function angleGap(a: number, b: number): number
		local gap = (a - b) % (2 * math.pi)
		return math.min(gap, 2 * math.pi - gap)
	end

	local function facingOf(): number
		local plot = plotFolder(R.plotId) :: Model
		return Stocking.facing((plot.PrimaryPart :: BasePart).Position.Z)
	end

	local function colliderOf(model: Model): BasePart?
		local collider = model:FindFirstChild("Collider_Body", true)
		return if collider and collider:IsA("BasePart") then collider else nil
	end

	-- 92 --------------------------------------------------------------------------------------

	local function placeBody(): string
		call("pauseCustomers", true)
		call("decorGate", { clear = true })
		call("decorClear", { userId = R.userId })
		check(call("decorCrate", { userId = R.userId, itemId = GIFT, count = 2 }) == true, "decorCrate GiftPile")
		check(call("decorCrate", { userId = R.userId, itemId = LANTERNS, count = 1 }) == true, "decorCrate LanternRow")

		-- (a) GiftPile on a free spot.
		local gx, gz = freeSpot(layoutOf(snap(R.userId)), GIFT, 0, 26, -26)
		check(gx ~= nil, "no free spot for the GiftPile")
		local requestId = newId()
		local placed = placeDecor(GIFT, gx :: number, gz :: number, 0, requestId)
		check(type(placed) == "table" and placed.ok == true, "GiftPile place failed: " .. codeOf(placed))
		local giftId = placed.data.placementId :: string
		check(giftId == "decor:" .. requestId, "placement id " .. tostring(giftId))
		check(crate(GIFT) == 1, string.format("GiftPile crate %d after place, expected 1", crate(GIFT)))
		check(
			poll(function()
				return decorModel(giftId) ~= nil
			end, WORLD_WAIT),
			"no Decor_" .. giftId .. " model"
		)
		local gift = decorModel(giftId) :: Model
		check(gift:GetAttribute("LotArtMode") == "Art", "GiftPile mode " .. tostring(gift:GetAttribute("LotArtMode")))
		local collider = colliderOf(gift)
		check(collider ~= nil and collider.CanCollide, "GiftPile collider missing or not solid")
		check(
			(collider :: BasePart).CollisionGroup == STRUCTURE_GROUP,
			"GiftPile collider group " .. (collider :: BasePart).CollisionGroup
		)
		local prompt = (collider :: BasePart):FindFirstChild("DecorPickUp")
		check(prompt ~= nil and prompt:IsA("ProximityPrompt"), "GiftPile has no DecorPickUp prompt")

		-- (b) replay.
		local replay = placeDecor(GIFT, gx :: number, gz :: number, 0, requestId)
		check(codeOf(replay) == "DuplicateRequest", "GiftPile replay returned " .. codeOf(replay))
		check(crate(GIFT) == 1, "GiftPile crate moved on a replay")

		-- (c) the bays stay clear.
		local bays = placeDecor(GIFT, 35, -10, 0)
		check(codeOf(bays) == "InvalidPlacement", "GiftPile in the bays returned " .. codeOf(bays))
		check(crate(GIFT) == 1, "GiftPile crate moved on a refused place")

		-- (d) LanternRow turned 90.
		local lx, lz = freeSpot(layoutOf(snap(R.userId)), LANTERNS, 90, 26, -26)
		check(lx ~= nil, "no free spot for the LanternRow")
		local lanterns = placeDecor(LANTERNS, lx :: number, lz :: number, 90)
		check(type(lanterns) == "table" and lanterns.ok == true, "LanternRow place failed: " .. codeOf(lanterns))
		local lanternId = lanterns.data.placementId :: string
		check(
			poll(function()
				return decorModel(lanternId) ~= nil
			end, WORLD_WAIT),
			"no Decor_" .. lanternId .. " model"
		)
		local expected = DecorPlacement.worldYaw(facingOf(), 90)
		local gap = angleGap(modelYaw(decorModel(lanternId) :: Model), expected)
		check(gap <= 0.01, string.format("LanternRow yaw off by %.3f rad", gap))

		-- (e) pick the GiftPile up.
		local picked = pickUp(giftId)
		check(type(picked) == "table" and picked.ok == true, "GiftPile pick up failed: " .. codeOf(picked))
		check(crate(GIFT) == 2, string.format("GiftPile crate %d after pick up, expected 2", crate(GIFT)))
		check(
			poll(function()
				return decorModel(giftId) == nil
			end, WORLD_WAIT),
			"GiftPile model still stands"
		)

		-- (f) the LanternRow survives a rejoin.
		call("flush", nil)
		rejoin(R.userId)
		local kept = false
		for _, entry in ipairs(snap(R.userId).decorPlacements or {}) do
			kept = kept or (entry.id == lanternId and entry.itemId == LANTERNS and entry.yaw == 90)
		end
		check(kept, "LanternRow placement lost on rejoin")
		check(
			poll(function()
				return decorModel(lanternId) ~= nil
			end, WORLD_WAIT),
			"LanternRow model missing after rejoin"
		)
		return string.format(
			"GiftPile at (%.1f, %.1f) Art, solid, prompt; replay DuplicateRequest; bays InvalidPlacement; "
				.. "LanternRow yaw 90 off %.3f; picked up; kept after rejoin",
			gx :: number,
			gz :: number,
			gap
		)
	end

	addStep("92", "DECOR_PLACE", { "03", "91" }, function()
		local ok, result = pcall(placeBody)
		pcall(call, "decorClear", { userId = R.userId })
		pcall(call, "decorGate", { clear = true })
		if not ok then
			error(result, 0)
		end
		return result
	end)

	-- 92b -------------------------------------------------------------------------------------

	local function neonOutside(model: Model): string?
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part.Material == Enum.Material.Neon then
				local allowed = false
				local current: Instance? = part
				while current ~= nil and current ~= model do
					if NEON_PARTS[current.Name] then
						allowed = true
						break
					end
					current = current.Parent
				end
				if not allowed then
					return part:GetFullName()
				end
			end
		end
		return nil
	end

	-- Amendment 1: every id's model must be in ArtAssets before anything is granted; the gate stays
	-- cleared (never forced open), so missing art is reported, not hidden.
	local function missingArt(ids: { string }): string?
		local root = ArtLibrary.root(ReplicatedStorage)
		local missing = {}
		for _, id in ipairs(ids) do
			local model, code = ArtLibrary.find(root, DecorFootprint.artPath(id))
			if model == nil then
				table.insert(missing, id .. "=" .. tostring(code))
			end
		end
		if #missing == 0 then
			return nil
		end
		local folders = 0
		for _, child in ReplicatedStorage:GetChildren() do
			if child.Name == "ArtAssets" then
				folders += 1
			end
		end
		return string.format("missing art: %s (ArtAssets folders: %d)", table.concat(missing, ", "), folders)
	end

	local function lookBody(): string
		call("pauseCustomers", true)
		call("decorGate", { clear = true })
		call("decorClear", { userId = R.userId })
		local ids = {}
		-- CM2-SEASON2-c Amendment 1 A2: the Winter ids join once WinterEnabled (c2) ties them to their models.
		local winterOn = GameConfig.MarketSeason.WinterEnabled == true
		for _, id in ipairs(DecorFootprint.ids()) do
			local item = DecorShop.item(id)
			local winterSkipped = not winterOn and item ~= nil and item.season == "Winter"
			if id ~= GameConfig.CocoaMachine.Id and not winterSkipped then -- CM2-COCOA1: step 96 (g) checks the machine
				table.insert(ids, id)
			end
		end
		local expectedIds = if winterOn then 38 else 34 -- 25 + 9 premium (CM2-DECORECON-b) + 4 Winter (c2)
		check(#ids == expectedIds, string.format("%d decor ids, expected %d", #ids, expectedIds))
		local missing = missingArt(ids)
		check(missing == nil, tostring(missing))
		call("setProgression", { userId = R.userId, lotExpansion = GameConfig.Progression.LotExpansion.maxLevel })
		for _, id in ipairs(ids) do
			check(call("decorCrate", { userId = R.userId, itemId = id, count = 1 }) == true, "decorCrate " .. id)
		end
		local back = -(GameConfig.Placement.LotHalfDepth + 1)
		local deepest = -(
			GameConfig.Placement.LotHalfDepth
			+ GameConfig.Placement.BackDepthPerLevel * GameConfig.Progression.LotExpansion.maxLevel
		)
		local failures: { string } = {}
		local placedIds: { [string]: string } = {}
		for _, id in ipairs(ids) do
			local x, z = freeSpot(layoutOf(snap(R.userId)), id, 0, deepest, back)
			if x == nil then
				table.insert(failures, id .. " no free back-area spot")
			else
				local response = placeDecor(id, x :: number, z :: number, 0)
				if type(response) == "table" and response.ok == true then
					placedIds[id] = response.data.placementId
				else
					table.insert(failures, id .. " place failed: " .. codeOf(response))
				end
				task.wait(LIMIT_PAUSE)
			end
		end
		for _, id in ipairs(ids) do
			local placementId = placedIds[id]
			if placementId ~= nil then
				local found = poll(function()
					return decorModel(placementId) ~= nil
				end, WORLD_WAIT)
				local model = decorModel(placementId)
				if not found or model == nil then
					table.insert(failures, id .. " has no model")
				else
					local mode = model:GetAttribute("LotArtMode")
					if mode ~= "Art" then
						table.insert(failures, id .. " is " .. tostring(mode))
					end
					local size = DecorFootprint.size(id) :: DecorFootprint.Size
					local extents = model:GetExtentsSize()
					if
						extents.X > size.sizeX + 0.05
						or extents.Z > size.sizeZ + 0.05
						or extents.Y > size.height + 0.05
					then
						table.insert(
							failures,
							string.format(
								"%s extents %.2f x %.2f x %.2f exceed %d x %d x %d",
								id,
								extents.X,
								extents.Z,
								extents.Y,
								size.sizeX,
								size.sizeZ,
								size.height
							)
						)
					end
					local neon = neonOutside(model)
					if neon ~= nil then
						table.insert(failures, id .. " has Neon outside the glow parts: " .. neon)
					end
				end
			end
		end
		ServerStorage:SetAttribute("PlaytestDecorLookReady", true)
		task.wait(HOLD_SECONDS)
		ServerStorage:SetAttribute("PlaytestDecorLookReady", nil)
		for _, id in ipairs(ids) do
			local placementId = placedIds[id]
			if placementId ~= nil then
				local response = pickUp(placementId)
				if not (type(response) == "table" and response.ok == true) then
					table.insert(failures, id .. " pick up failed: " .. codeOf(response))
				end
				task.wait(LIMIT_PAUSE)
			end
		end
		check(#failures == 0, table.concat(failures, "; "))
		return string.format(
			"%d decor placed at yaw 0 in the back area: Art, within envelopes, Neon only in glow parts; held ",
			#ids
		) .. HOLD_SECONDS .. " s; all picked up"
	end

	addStep("92b", "DECOR_LOOK", { "92" }, function()
		local ok, result = pcall(lookBody)
		ServerStorage:SetAttribute("PlaytestDecorLookReady", nil)
		pcall(call, "decorClear", { userId = R.userId })
		pcall(call, "decorGate", { clear = true })
		if not ok then
			error(result, 0)
		end
		return result
	end)

	-- 92c (CM2-32/33a) ------------------------------------------------------------------------

	local COCOA = GameConfig.CocoaMachine.Id

	local function moveDecor(placementId: string, x: number, z: number, yaw: number, requestId: string?): any
		return act(R.userId, "Decor.Move", { placementId = placementId, x = x, z = z, yaw = yaw }, requestId or newId())
	end

	local function entryOf(placementId: string): any
		for _, entry in ipairs(snap(R.userId).decorPlacements or {}) do
			if entry.id == placementId then
				return entry
			end
		end
		return nil
	end

	-- The snapshot layout without the entry `ignoreId` (the one being moved).
	local function layoutWithout(ignoreId: string): Stocking.LayoutInput
		local data = snap(R.userId)
		local input = layoutOf(data)
		input.decor = DecorPlacement.boxes(data.decorPlacements or {}, ignoreId)
		return input
	end

	-- The snapshot layout without `ignoreId`, every other decor box at yaw 45. The 45° box holds the
	-- 0°/90° boxes, so a spot that fits at 45 against these can be turned freely (CM2-32/33a A2).
	local function turnedWithout(ignoreId: string): Stocking.LayoutInput
		local data = snap(R.userId)
		local input = layoutOf(data)
		local list = {}
		for _, entry in ipairs(data.decorPlacements or {}) do
			local copy = table.clone(entry)
			copy.yaw = 45
			table.insert(list, copy)
		end
		input.decor = DecorPlacement.boxes(list, ignoreId)
		return input
	end

	-- The first free spot for the entry other than its current x/z where it also fits at 45, or nil.
	local function newSpot(entry: any, yaw: number): (number?, number?)
		local input = layoutWithout(entry.id)
		local turned = turnedWithout(entry.id)
		local half = GameConfig.Placement.LotHalfWidth
		for z = 26, -26, -1 do
			for x = -half, half, 1 do
				local sx = math.floor(x / GRID + 0.5) * GRID
				local sz = math.floor(z / GRID + 0.5) * GRID
				if
					(sx ~= entry.x or sz ~= entry.z)
					and DecorPlacement.check(input, entry.itemId, sx, sz, yaw)
					and DecorPlacement.check(turned, entry.itemId, sx, sz, 45)
				then
					return sx, sz
				end
			end
		end
		return nil, nil
	end

	local function placeAt(itemId: string): string
		local x, z = freeSpot(layoutOf(snap(R.userId)), itemId, 0, 26, -26)
		check(x ~= nil, "no free spot for " .. itemId)
		local placed = placeDecor(itemId, x :: number, z :: number, 0)
		check(type(placed) == "table" and placed.ok == true, itemId .. " place failed: " .. codeOf(placed))
		return placed.data.placementId :: string
	end

	local function layoutBody(): string
		-- 1. setup.
		call("pauseCustomers", true)
		check(call("decorGate", { open = true }) == true, "decorGate open")
		call("decorClear", { userId = R.userId })
		check(call("decorCrate", { userId = R.userId, itemId = GIFT, count = 2 }) == true, "decorCrate GiftPile")
		check(call("cocoaOwned", { userId = R.userId, owned = true }) == true, "cocoaOwned true")

		-- 2. GiftPile A and B and the machine.
		local a = placeAt(GIFT)
		local b = placeAt(GIFT)
		local machine = placeAt(COCOA)

		-- 3. A moves to a new free spot at yaw 90.
		local before = entryOf(a)
		check(before ~= nil, "GiftPile A missing")
		local ax, az = newSpot(before, 90)
		check(ax ~= nil, "no new free spot for GiftPile A")
		local requestId = newId()
		local moved = moveDecor(a, ax :: number, az :: number, 90, requestId)
		check(type(moved) == "table" and moved.ok == true, "A move failed: " .. codeOf(moved))
		check(moved.data.placementId == a, "placement id changed to " .. tostring(moved.data.placementId))
		check(
			poll(function()
				local model = decorModel(a)
				return model ~= nil
					and model:GetAttribute("LotX") == ax
					and model:GetAttribute("LotZ") == az
					and model:GetAttribute("Yaw") == 90
			end, WORLD_WAIT),
			"Decor_" .. a .. " attributes do not show the move"
		)
		check(crate(GIFT) == 0, string.format("GiftPile crate %d after the move, expected 0", crate(GIFT)))

		-- 4. refused moves leave A unchanged.
		local bEntry = entryOf(b)
		check(bEntry ~= nil, "GiftPile B missing")
		local onB = moveDecor(a, bEntry.x, bEntry.z, 0)
		check(codeOf(onB) == "InvalidPlacement", "A onto B returned " .. codeOf(onB))
		local bays = moveDecor(a, 35, -10, 0)
		check(codeOf(bays) == "InvalidPlacement", "A into the bays returned " .. codeOf(bays))
		local still = entryOf(a)
		check(still ~= nil and still.x == ax and still.z == az and still.yaw == 90, "A moved on a refused move")

		-- 5. replay.
		local replay = moveDecor(a, ax :: number, az :: number, 90, requestId)
		check(codeOf(replay) == "DuplicateRequest", "replay returned " .. codeOf(replay))

		-- 6. the machine moves as one.
		local machineEntry = entryOf(machine)
		check(machineEntry ~= nil, "machine entry missing")
		local mx, mz = newSpot(machineEntry, 0)
		check(mx ~= nil, "no new free spot for the machine")
		local machineMoved = moveDecor(machine, mx :: number, mz :: number, 0)
		check(
			type(machineMoved) == "table" and machineMoved.ok == true,
			"machine move failed: " .. codeOf(machineMoved)
		)
		local machines = 0
		for _, entry in ipairs(snap(R.userId).decorPlacements or {}) do
			if entry.itemId == COCOA then
				machines += 1
			end
		end
		check(machines == 1, string.format("%d machine entries, expected 1", machines))
		local summary = act(R.userId, "Company.GetSummary", {}, newId())
		local cocoa = type(summary) == "table" and summary.ok == true and summary.data.cocoa or nil
		check(type(cocoa) == "table" and cocoa.owned == true and cocoa.placed == true, "cocoa not owned and placed")

		-- 7. B goes back into the crate.
		local picked = pickUp(b)
		check(type(picked) == "table" and picked.ok == true, "B pick up failed: " .. codeOf(picked))
		check(crate(GIFT) == 1, string.format("GiftPile crate %d after pick up, expected 1", crate(GIFT)))
		check(
			poll(function()
				return decorModel(b) == nil
			end, WORLD_WAIT),
			"GiftPile B model still stands"
		)

		-- 8. the moves survive a rejoin.
		call("flush", nil)
		rejoin(R.userId)
		local keptA = entryOf(a)
		check(keptA ~= nil and keptA.x == ax and keptA.z == az and keptA.yaw == 90, "A move lost on rejoin")
		local keptMachine = entryOf(machine)
		check(
			keptMachine ~= nil and keptMachine.x == mx and keptMachine.z == mz and keptMachine.yaw == 0,
			"machine move lost on rejoin"
		)
		local detail = string.format(
			"A moved to (%.1f, %.1f) yaw 90, same id; onto B and bays InvalidPlacement; replay DuplicateRequest; "
				.. "machine moved to (%.1f, %.1f), owned and placed; B picked up; kept after rejoin",
			ax :: number,
			az :: number,
			mx :: number,
			mz :: number
		)

		-- 9. Optional hold for the playtester's client checks of layout mode (CM2-32/33a Amendment 1).
		if ServerStorage:GetAttribute("PlaytestHoldLayout") == true then
			ServerStorage:SetAttribute("PlaytestLayoutA", a)
			ServerStorage:SetAttribute("PlaytestLayoutMachine", machine)
			ServerStorage:SetAttribute("PlaytestLayoutReady", true)
			local read = poll(function()
				return ServerStorage:GetAttribute("PlaytestLayoutRead") == true
			end, 180)
			ServerStorage:SetAttribute("PlaytestLayoutA", nil)
			ServerStorage:SetAttribute("PlaytestLayoutMachine", nil)
			ServerStorage:SetAttribute("PlaytestLayoutReady", nil)
			ServerStorage:SetAttribute("PlaytestLayoutRead", nil)
			if not read then
				detail ..= " layout not read"
			end
		end
		return detail
	end

	addStep("92c", "LAYOUT_MOVE", { "03", "92" }, function()
		local paused = call("customersPaused") == true
		local ok, result = pcall(layoutBody)
		pcall(call, "pauseCustomers", paused)
		pcall(call, "cocoaOwned", { userId = R.userId, owned = false })
		pcall(call, "decorClear", { userId = R.userId })
		pcall(call, "decorGate", { clear = true })
		if not ok then
			error(result, 0)
		end
		return result
	end)

	-- 116 (CM2-HOTFIX5) -----------------------------------------------------------------------

	-- Collider_Body X x Z per id (docs/plans/CM2-HOTFIX5.md, measured from the art's build.py).
	local MEASURED: { [string]: { number } } = {
		MarketGiftPile = { 3.6, 3.4 },
		MarketSnowyBench = { 6.0, 1.8 },
		MarketFirewoodStack = { 4.4, 1.6 },
		MarketSkateSign = { 2.8, 1.8 },
		MarketSantaMailbox = { 2.0, 1.6 },
		MarketLanternRow = { 9.4, 1.4 },
		MarketLightArch = { 9.6, 1.4 },
		MarketCarouselHorse = { 3.8, 4.8 },
		MarketChristmasPyramid = { 5.6, 5.6 },
		WinterSnowLantern = { 3.4, 3.4 },
		WinterIceSculpture = { 2.6, 2.6 },
		WinterCountdownClock = { 2.4, 2.4 },
		WinterSnowCastle = { 7.4, 7.4 },
		AdventWreath = { 2.8, 1.6 },
		AdventStarLantern = { 2.8, 2.0 },
		AdventCandyLamp = { 2.0, 0.9 },
		AdventSnowman = { 2.0, 1.9 },
		AdventGingerbreadHut = { 4.0, 3.6 },
		AdventReindeerSleigh = { 2.6, 9.4 },
		CandleArch = { 5.6, 1.2 },
		CandleLanternPost = { 1.2, 1.2 },
		CandleWreathStand = { 2.2, 2.2 },
		CandleMiniFir = { 2.4, 2.4 },
		CandleStarSled = { 2.4, 4.5 },
		FrostSnowflakeArch = { 5.6, 1.2 },
		FrostIceLantern = { 1.3, 1.3 },
		FrostIgloo = { 4.0, 4.4 },
		FrostPolarBear = { 2.6, 4.8 },
		FrostCrystalFir = { 2.6, 2.6 },
		DecorLanternBoardwalk = { 9.8, 2.8 },
		DecorFarmTruck = { 5.4, 11.4 },
		DecorSnowGlobe = { 4.6, 4.6 },
		DecorWorkshopElf = { 3.8, 3.8 },
		DecorToyTrain = { 5.6, 11.6 },
		DecorSnowMaker = { 3.6, 3.6 },
		DecorFatherChristmas = { 3.8, 3.8 },
		DecorPhotoCorner = { 9.6, 5.6 },
		DecorVillageExpress = { 5.0, 17.6 },
	}
	local BESIDE_X, BESIDE_Z = 0, -50
	local BESIDE_YAWS = { 0, 90, 45 }
	local BESIDE_SIDES = { { "+x", 1, 0 }, { "-x", -1, 0 }, { "+z", 0, 1 }, { "-z", 0, -1 } }
	local MEDIUM_CANOPY = GameConfig.Placement.CanopyRadius.Medium
	local BESIDE_HOLD = 12
	local RETRY_WAIT = 2
	local RETRIES = 3
	local CLEAR_RADIUS = 18 -- largest half extent 8.8 + side offset 2.6 + Medium 2.8 + Large 3.5, rounded up
	local besideTrees: { string } = {} -- placement ids this step placed and has not stored yet
	local besideMoved: { any } = {} -- the save's trees stored to clear the disc, to place back

	-- One action with a fresh request id; on RateLimited it waits and resends, at most RETRIES times.
	local function actRetry(action: string, payload: any): any
		local response = act(R.userId, action, payload, newId())
		local tries = 0
		while codeOf(response) == "RateLimited" and tries < RETRIES do
			tries += 1
			task.wait(RETRY_WAIT)
			response = act(R.userId, action, payload, newId())
		end
		return response
	end

	-- The 92b id list: every crate decor id, the Winter ids only while Winter is enabled, no machine.
	local function besideIds(): { string }
		local winterOn = GameConfig.MarketSeason.WinterEnabled == true
		local ids = {}
		for _, id in ipairs(DecorFootprint.ids()) do
			local item = DecorShop.item(id)
			local winterSkipped = not winterOn and item ~= nil and item.season == "Winter"
			if id ~= GameConfig.CocoaMachine.Id and not winterSkipped then
				table.insert(ids, id)
			end
		end
		return ids
	end

	-- One Medium Douglas Fir at (x, z) from a bay holding one; returns the response.
	local function placeTree(x: number, z: number): any
		local bay = bayWith(R.userId, 1)
		check(bay ~= nil, "no bay with a Medium Douglas Fir")
		local response = actRetry("Stock.Place", stockPayload(bay :: number, x, z, 1))
		if type(response) == "table" and response.ok == true then
			for _, placementId in ipairs(response.data.placementIds or {}) do
				table.insert(besideTrees, placementId)
			end
		end
		return response
	end

	-- Stores every tree this step still has on the lot; returns the failures.
	local function storeBeside(): { string }
		local failures = {}
		for _, placementId in ipairs(besideTrees) do
			local response = actRetry("Stock.Store", { placementId = placementId })
			if not (type(response) == "table" and response.ok == true) then
				table.insert(failures, placementId .. " store failed: " .. codeOf(response))
			end
		end
		table.clear(besideTrees)
		return failures
	end

	-- Stores every save tree within CLEAR_RADIUS of the test spot; remembers each one stored.
	local function clearBeside()
		for _, placement in ipairs(snap(R.userId).placements or {}) do
			local x, z = placement.x, placement.z
			if
				type(x) == "number"
				and type(z) == "number"
				and math.sqrt((x - BESIDE_X) ^ 2 + (z - BESIDE_Z) ^ 2) <= CLEAR_RADIUS
			then
				local response = actRetry("Stock.Store", { placementId = placement.placementId })
				check(type(response) == "table" and response.ok == true, "116 clear: Stock.Store " .. codeOf(response))
				table.insert(besideMoved, {
					speciesId = placement.speciesId,
					sizeId = placement.sizeId,
					x = x,
					z = z,
					-- the snapshot carries no rotation; 0 when absent.
					rotation = if type(placement.rotation) == "number" then placement.rotation else 0,
				})
			end
		end
	end

	-- Places every stored save tree back at its spot, in order; returns (restored, failed).
	local function restoreBeside(): (number, number)
		local restored, failed = 0, 0
		for _, entry in ipairs(besideMoved) do
			local bay = nil
			for _, candidate in snap(R.userId).bays or {} do
				local counts = candidate.counts
				if
					candidate.speciesId == entry.speciesId
					and type(counts) == "table"
					and (counts[entry.sizeId] or 0) >= 1
				then
					bay = candidate.index
					break
				end
			end
			local response = if bay == nil
				then nil
				else actRetry("Stock.Place", {
					bay = bay,
					speciesId = entry.speciesId,
					sizeId = entry.sizeId,
					x = entry.x,
					z = entry.z,
					rotation = entry.rotation,
					count = 1,
					gap = 0.5,
				})
			if type(response) == "table" and response.ok == true then
				restored += 1
			else
				failed += 1
			end
		end
		table.clear(besideMoved)
		return restored, failed
	end

	-- The snapshot layout without the trees this step placed.
	local function layoutWithoutBeside(): Stocking.LayoutInput
		local data = snap(R.userId)
		local input = layoutOf(data)
		local mine = {}
		for _, placementId in ipairs(besideTrees) do
			mine[placementId] = true
		end
		local trees = {}
		for _, placement in ipairs(data.placements or {}) do
			if not mine[placement.placementId] and type(placement.x) == "number" and type(placement.z) == "number" then
				table.insert(trees, { x = placement.x, z = placement.z, sizeId = placement.sizeId })
			end
		end
		input.trees = trees
		return input
	end

	-- The placed decor's collider: solid and within 0.05 of MEASURED; returns a failure or nil.
	local function colliderFailure(id: string, model: Model): string?
		if model:GetAttribute("LotArtMode") ~= "Art" then
			return id .. " is " .. tostring(model:GetAttribute("LotArtMode"))
		end
		local collider = colliderOf(model)
		if collider == nil or not collider.CanCollide then
			return id .. " Collider_Body missing or not solid"
		end
		local measured = MEASURED[id]
		if measured == nil then
			return id .. " has no MEASURED entry"
		end
		local size = collider.Size
		if math.abs(size.X - measured[1]) > 0.05 or math.abs(size.Z - measured[2]) > 0.05 then
			return string.format(
				"%s Collider_Body %.2f x %.2f, measured %.2f x %.2f",
				id,
				size.X,
				size.Z,
				measured[1],
				measured[2]
			)
		end
		return nil
	end

	-- One id: place, collider, probe, four sides, optional hold, clean up. Returns (placed, skipped).
	local function besideOne(id: string, yaw: number, failures: { string }): (number, number)
		check(call("decorCrate", { userId = R.userId, itemId = id, count = 1 }) == true, "decorCrate " .. id)
		local fitsSpot, spotCode = DecorPlacement.check(layoutOf(snap(R.userId)), id, BESIDE_X, BESIDE_Z, yaw)
		if not fitsSpot then
			table.insert(failures, string.format("%s spot blocked: %s", id, tostring(spotCode)))
			return 0, 0
		end
		local placedDecor = actRetry("Decor.Place", { itemId = id, x = BESIDE_X, z = BESIDE_Z, yaw = yaw })
		if not (type(placedDecor) == "table" and placedDecor.ok == true) then
			table.insert(failures, string.format("%s place at yaw %d failed: %s", id, yaw, codeOf(placedDecor)))
			return 0, 0
		end
		local decorId = placedDecor.data.placementId :: string
		local placed, skipped = 0, 0
		local ok, err = pcall(function()
			-- the model and its collider (collision unchanged).
			local found = poll(function()
				return decorModel(decorId) ~= nil
			end, WORLD_WAIT)
			local model = decorModel(decorId)
			if not found or model == nil then
				table.insert(failures, id .. " has no model")
			else
				local failure = colliderFailure(id, model)
				if failure ~= nil then
					table.insert(failures, failure)
				end
			end

			local base = DecorFootprint.base(id, BESIDE_X, BESIDE_Z, yaw)
			check(base ~= nil, "no base for " .. id)
			local b = base :: DecorFootprint.Base
			local ex, ez = b.hx, b.hz
			if b.diagonal then
				local half = (b.hx + b.hz) * math.sqrt(0.5)
				ex, ez = half, half
			end

			-- the probe inside the clearance (a 45 degree corner is not on the x axis: the centre).
			local probeX = if b.diagonal then BESIDE_X else Stocking.round(BESIDE_X + ex + MEDIUM_CANOPY - 0.5)
			local probe = placeTree(probeX, BESIDE_Z)
			if codeOf(probe) ~= "TooClose" then
				table.insert(
					failures,
					string.format(
						"%s yaw %d probe at x %.2f returned %s, expected TooClose",
						id,
						yaw,
						probeX,
						codeOf(probe)
					)
				)
			end

			-- the four sides just outside the base and the canopy.
			for _, side in ipairs(BESIDE_SIDES) do
				local x = Stocking.round(BESIDE_X + side[2] * (ex + MEDIUM_CANOPY + 0.1))
				local z = Stocking.round(BESIDE_Z + side[3] * (ez + MEDIUM_CANOPY + 0.1))
				local fits, code = Stocking.check(layoutOf(snap(R.userId)), x, z, "Medium")
				if fits then
					local response = placeTree(x, z)
					if type(response) == "table" and response.ok == true then
						placed += 1
					else
						table.insert(
							failures,
							string.format("%s yaw %d %s at (%.2f, %.2f): %s", id, yaw, side[1], x, z, codeOf(response))
						)
					end
				elseif side[1] == "+x" then
					table.insert(
						failures,
						string.format("%s yaw %d +x at (%.2f, %.2f) does not fit: %s", id, yaw, x, z, tostring(code))
					)
				elseif code == "TooClose" and Stocking.check(layoutWithoutBeside(), x, z, "Medium") then
					skipped += 1
				else
					table.insert(
						failures,
						string.format(
							"%s yaw %d %s at (%.2f, %.2f) blocked by %s, not by this step's trees",
							id,
							yaw,
							side[1],
							x,
							z,
							tostring(code)
						)
					)
				end
			end

			-- the optional hold for the playtester's screenshot.
			if ServerStorage:GetAttribute("PlaytestHoldTreeBeside") == true then
				ServerStorage:SetAttribute("PlaytestTreeBesideReady", id)
				poll(function()
					return ServerStorage:GetAttribute("PlaytestTreeBesideReady") == nil
				end, BESIDE_HOLD)
				ServerStorage:SetAttribute("PlaytestTreeBesideReady", nil)
			end
		end)
		if not ok then
			table.insert(failures, id .. ": " .. tostring(err))
		end
		for _, failure in ipairs(storeBeside()) do
			table.insert(failures, id .. " " .. failure)
		end
		local picked = actRetry("Decor.PickUp", { placementId = decorId })
		if not (type(picked) == "table" and picked.ok == true) then
			table.insert(failures, id .. " pick up failed: " .. codeOf(picked))
		end
		return placed, skipped
	end

	local function besideBody(): string
		call("pauseCustomers", true)
		call("decorGate", { clear = true })
		call("decorClear", { userId = R.userId })
		clearBeside()
		call("setProgression", { userId = R.userId, lotExpansion = GameConfig.Progression.LotExpansion.maxLevel })
		local ids = besideIds()

		-- four Medium Douglas Fir in a bay (as 36 ROW_FILL).
		if bayWith(R.userId, 4) == nil then
			check(snap(R.userId).cash >= 4 * ctx.UNIT_PRICE, "cash below " .. 4 * ctx.UNIT_PRICE)
			local data = orderTrees(R.userId, 4)
			advance(ctx.DELIVERY_WAIT)
			awaitDelivery(R.userId, data.orderId)
		end
		check(bayWith(R.userId, 4) ~= nil, "no bay with 4 Medium Douglas Fir")

		local failures: { string } = {}
		local trees, skipped = 0, 0
		for index, id in ipairs(ids) do
			local yaw = BESIDE_YAWS[(index - 1) % #BESIDE_YAWS + 1]
			local placed, skips = besideOne(id, yaw, failures)
			trees += placed
			skipped += skips
		end
		check(#failures == 0, table.concat(failures, "; "))
		return string.format("ids %d, trees %d, skipped %d", #ids, trees, skipped)
	end

	addStep("116", "TREE_BESIDE_DECOR", { "03", "92" }, function()
		local paused = call("customersPaused") == true
		table.clear(besideMoved)
		local ok, result = pcall(besideBody)
		pcall(storeBeside)
		ServerStorage:SetAttribute("PlaytestTreeBesideReady", nil)
		pcall(call, "decorClear", { userId = R.userId })
		local moved = #besideMoved
		local restoreOk, restored, restoreFailed = pcall(restoreBeside)
		if not restoreOk then
			restored, restoreFailed = 0, moved
		end
		pcall(call, "pauseCustomers", paused)
		pcall(call, "decorGate", { clear = true })
		local counts = string.format("moved %d, restored %d", moved, restored)
		if restoreFailed > 0 then
			counts ..= string.format(", restore failed %d", restoreFailed)
		end
		if not ok then
			error(tostring(result) .. " (" .. counts .. ")", 0)
		end
		check(restoreFailed == 0, result .. ", " .. counts)
		return result .. ", " .. counts
	end)
end
