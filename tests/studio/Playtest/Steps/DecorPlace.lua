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
return function(ctx: any)
	local ArtLibrary = ctx.ArtLibrary
	local GameConfig = ctx.GameConfig
	local HttpService = ctx.HttpService
	local R = ctx.R
	local ReplicatedStorage = ctx.ReplicatedStorage
	local ServerStorage = ctx.ServerStorage
	local act = ctx.act
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local rejoin = ctx.rejoin
	local snap = ctx.snap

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
end
