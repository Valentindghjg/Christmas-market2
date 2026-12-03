--!strict
-- Playtest steps 56-57 and 69 (full mode): the map in the world (CM2-10W, docs/archive/plans/CM2-10W.md).
-- Installed by RunPlaytest.execute (CM2-RF) after Steps/Tutorial. Step 56 scans the built
-- world; step 57 moves the reserve rows of the real plot through every lot expansion level.
return function(ctx: any)
	local R = ctx.R
	local ReplicatedStorage = ctx.ReplicatedStorage
	local addStep = ctx.addStep
	local check = ctx.check
	local emit = ctx.emit
	local plotFolder = ctx.plotFolder

	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local RunService = game:GetService("RunService")

	local REMOVED_NAMES = {
		SnowGround = true,
		OriginalGrayboxAssets = true,
		ImportedWinterScenery = true,
		ImportedMarketAlley = true,
	}
	local BOARD_KEYS = { "CashEarned", "Reputation", "HoursPlayed", "RobuxSpent", "Village" }

	local function mapOf(): Instance
		local world = workspace:FindFirstChild("ChristmasMarketWorld")
		local map = world and world:FindFirstChild("Map")
		check(map ~= nil, "ChristmasMarketWorld.Map is missing")
		return map :: Instance
	end

	-- Parts of the map between y 0.6 and 60 inside a world rectangle.
	local function mapParts(minX: number, maxX: number, minZ: number, maxZ: number): { BasePart }
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { mapOf() }
		local center = Vector3.new((minX + maxX) / 2, 30.3, (minZ + maxZ) / 2)
		return workspace:GetPartBoundsInBox(CFrame.new(center), Vector3.new(maxX - minX, 59.4, maxZ - minZ), params)
	end

	local function describe(parts: { BasePart }): string
		local names: { string } = {}
		for index = 1, math.min(5, #parts) do
			table.insert(names, parts[index]:GetFullName())
		end
		return table.concat(names, ", ")
	end

	-- The lot box at expansion level L in world coordinates: x cx-40..cx+49, depth
	-- -(27 + BackDepthPerLevel * L)..27 (BackDepthPerLevel 8 since CM2-G9a).
	local function lotBox(
		plot: { x: number, z: number, facing: number },
		level: number
	): (number, number, number, number)
		local near = plot.z + plot.facing * 27
		local far = plot.z - plot.facing * (27 + ctx.GameConfig.Placement.BackDepthPerLevel * level)
		return plot.x - 40, plot.x + 49, math.min(near, far), math.max(near, far)
	end

	local function textOf(parent: Instance?, partName: string, guiName: string): string?
		local part = parent and parent:FindFirstChild(partName)
		local gui = part and part:FindFirstChild(guiName)
		local label = gui and gui:FindFirstChild("Text")
		return if label and label:IsA("TextLabel") then label.Text else nil
	end

	addStep("56", "MAP_WORLD", {}, function()
		local MapLayout = require(Shared:WaitForChild("MapLayout")) :: any
		local Localization = require(Shared:WaitForChild("Localization")) :: any
		local map = mapOf()
		local world = map.Parent :: Instance

		-- (a) the legacy world placements are gone
		for _, descendant in world:GetDescendants() do
			check(
				not REMOVED_NAMES[descendant.Name] and string.match(descendant.Name, "^ForestTree%d+$") == nil,
				"legacy placement still present: " .. descendant:GetFullName()
			)
		end

		-- (b) every non-skipped, non-reserve piece is in the world once
		local placements = MapLayout.plan(ctx.ArtLibrary.root(ReplicatedStorage), ctx.ArtLibrary.find)
		local art, fallback, skip, expected = 0, 0, 0, 0
		for _, placement in placements do
			if placement.mode == "Art" then
				art += 1
			elseif placement.mode == "Fallback" then
				fallback += 1
			else
				skip += 1
			end
			if placement.mode ~= "Skip" and placement.piece.group ~= "Reserve" then
				expected += 1
			end
		end
		local reserve = map:FindFirstChild("Reserve")
		local placed = 0
		for _, descendant in map:GetDescendants() do
			if
				descendant:IsA("Model")
				and descendant:GetAttribute("MapPiece") ~= nil
				and not (reserve and descendant:IsDescendantOf(reserve))
			then
				placed += 1
			end
		end
		check(placed == expected, string.format("%d map pieces outside Reserve, plan says %d", placed, expected))

		-- (c) nothing of the map stands in a car lane, truck lane or the active lot
		local boxes: { [string]: any } = {}
		for _, box in MapLayout.keepOut() do
			boxes[box.id] = box
		end
		for index, plot in MapLayout.PLOTS do
			local plotModel = plotFolder(string.format("Plot_%02d", index))
			local level = if plotModel then (plotModel:GetAttribute("LotExpansionLevel") or 0) else 0
			local lotMinX, lotMaxX, lotMinZ, lotMaxZ = lotBox(plot, level)
			local cars, truck = boxes["Cars_" .. index], boxes["Truck_" .. index]
			for name, rect in
				{
					[string.format("Cars_%d", index)] = { cars.minX, cars.maxX, cars.minZ, cars.maxZ },
					[string.format("Truck_%d", index)] = { truck.minX, truck.maxX, truck.minZ, truck.maxZ },
					[string.format("Lot_%d level %d", index, level)] = { lotMinX, lotMaxX, lotMinZ, lotMaxZ },
				}
			do
				local parts = mapParts(rect[1], rect[2], rect[3], rect[4])
				check(#parts == 0, string.format("%s holds %d map parts: %s", name, #parts, describe(parts)))
			end
		end

		-- (d) four invisible boundary walls that collide
		local walls = map:FindFirstChild("Walls")
		local wallCount = 0
		for _, wall in if walls then walls:GetChildren() else {} do
			if string.match(wall.Name, "^BoundaryWall_") and wall:IsA("BasePart") then
				wallCount += 1
				check(wall.Transparency == 1 and wall.CanCollide, wall.Name .. " is visible or does not collide")
			end
		end
		check(wallCount == 4, wallCount .. " boundary walls, expected 4")

		-- (e) streaming
		check(workspace.StreamingEnabled, "workspace.StreamingEnabled is off")

		-- (f) no shadow cost from the many small pieces
		for _, groupName in { "Forest", "Rocks", "Mountains", "Reserve", "Greenery" } do
			local group = map:FindFirstChild(groupName)
			check(group ~= nil, "Map." .. groupName .. " is missing")
			for _, descendant in (group :: Instance):GetDescendants() do
				if descendant:IsA("BasePart") then
					check(not descendant.CastShadow, descendant:GetFullName() .. " casts a shadow")
				end
			end
		end

		-- (g) signs and boards carry their English text
		local street = map:FindFirstChild("Street")
		local square = map:FindFirstChild("Square")
		local welcome = textOf(street and street:FindFirstChild("Sign_Welcome"), "SignText", "SignGui")
		check(welcome == "Christmas Tree Village", "welcome sign says " .. tostring(welcome))
		for index = 1, 6 do
			local sign = street and street:FindFirstChild(string.format("Sign_Deliveries_Plot_%02d", index))
			local text = textOf(sign, "SignText", "SignGui")
			check(text == "DELIVERIES", string.format("delivery sign %d says %s", index, tostring(text)))
		end
		for _, key in BOARD_KEYS do
			local board = square and square:FindFirstChild("Board_" .. key)
			check(board ~= nil and board:FindFirstChild("Screen") ~= nil, "Board_" .. key .. " has no Screen")
			local title = textOf(board, "Title", "TitleGui")
			local expectedTitle = Localization.get("en", "board" .. key)
			check(title == expectedTitle, string.format("Board_%s title is %s", key, tostring(title)))
		end

		-- (g2) village infrastructure (CM2-10IW): 36 Beam wires between the poles, sign text on the art
		local infrastructure = map:FindFirstChild("Infrastructure")
		check(infrastructure ~= nil, "Map.Infrastructure is missing")
		local wires = 0
		for _, descendant in (infrastructure :: Instance):GetDescendants() do
			if descendant:IsA("Beam") and (descendant.Name == "WireABeam" or descendant.Name == "WireBBeam") then
				if descendant.Attachment0 ~= nil and descendant.Attachment1 ~= nil then
					wires += 1
				end
			end
		end
		check(wires == 36, string.format("%d wires, expected 36", wires))
		local signTexts = 0
		for _, piece in MapLayout.pieces() do
			local model = (infrastructure :: Instance):FindFirstChild(piece.id)
			if piece.signs ~= nil and model ~= nil then
				for _, sign in piece.signs do
					local text = textOf(model, "SignText_" .. sign.attachment, "SignGui")
					local expectedText = Localization.get("en", sign.textKey)
					check(
						text == expectedText,
						string.format("%s %s says %s", piece.id, sign.attachment, tostring(text))
					)
					signTexts += 1
				end
			end
		end
		local artRoot = ctx.ArtLibrary.root(ReplicatedStorage)
		if
			ctx.ArtLibrary.find(artRoot, "Props/RoadSignSpeed") ~= nil
			and ctx.ArtLibrary.find(artRoot, "Props/RoadSignDirection") ~= nil
		then
			check(signTexts == 6, string.format("%d sign texts, expected 6", signTexts))
		end

		-- (h) the server keeps its frame work with the map built
		-- CM2-VIBE2B A3: gates on server frame work (16 ms) like soak 03a; FPS is reported only (Studio shares one process with the client, CM2-RC5FIX).
		local frames = 0
		local started = os.clock()
		local connection = RunService.Heartbeat:Connect(function()
			frames += 1
		end)
		local function stat(name: string): number
			local readOk, value = pcall(function()
				return (game:GetService("Stats") :: any)[name]
			end)
			return if readOk and type(value) == "number" then value else -1
		end
		local windows = {}
		for _ = 1, 5 do
			task.wait(1)
			table.insert(windows, { physicsMs = stat("PhysicsStepTimeMs"), heartbeatMs = stat("HeartbeatTimeMs") })
		end
		connection:Disconnect()
		local fps = frames / (os.clock() - started)
		local StudioTestService = require(ctx.Services:WaitForChild("StudioTestService")) :: any
		local workOk, worstMs = StudioTestService.serverWorkOk(windows)
		check(workOk, string.format("server frame work %.1f ms, expected <= 16", worstMs))

		return string.format(
			"pieces %d (art %d, fallback %d, skip %d), overlaps 0, walls 4, streaming on, server fps %.0f (not gated), server work %.1f ms, wires %d, sign texts %d",
			#placements,
			art,
			fallback,
			skip,
			fps,
			worstMs,
			wires,
			signTexts
		)
	end)

	addStep("57", "MAP_RESERVE", { "02a" }, function()
		local MapLayout = require(Shared:WaitForChild("MapLayout")) :: any
		local MapWorld = require(ctx.Services:WaitForChild("MapWorld")) :: any
		local WorldService = require(ctx.Services:WaitForChild("WorldService")) :: any
		local plotId: string = R.plotId
		local plotModel = plotFolder(plotId)
		check(plotModel ~= nil, "no plot folder for " .. tostring(plotId))
		local plotIndex = tonumber(string.match(plotId, "%d+")) :: number
		local plot = MapLayout.PLOTS[plotIndex]
		local reserve = mapOf():FindFirstChild("Reserve")
		local rowsFolder = reserve and reserve:FindFirstChild(plotId)
		check(rowsFolder ~= nil, "no reserve folder for " .. plotId)
		local prev = (plotModel :: Instance):GetAttribute("LotExpansionLevel") or 0

		local function expectRows(hidden: number, context: string)
			local folder = rowsFolder :: Instance
			check(
				#folder:GetChildren() == 4 - hidden,
				string.format("%s: %d rows present, expected %d", context, #folder:GetChildren(), 4 - hidden)
			)
			for row = 1, 4 do
				local present = folder:FindFirstChild("Row_" .. row) ~= nil
				check(
					present == (row > hidden),
					string.format("%s: Row_%d present=%s", context, row, tostring(present))
				)
			end
			check(folder:GetAttribute("HiddenRows") == hidden, context .. ": HiddenRows attribute is wrong")
		end

		-- CM2-VIBE2: the lot ground and the expansion pad are warm straw (palette LotStraw, matte Sand).
		local ArtPalette = require(Shared:WaitForChild("ArtPalette")) :: any
		local straw = ArtPalette.LotStraw
		local function checkStraw(owner: Instance?, name: string, context: string)
			local ground = owner and owner:FindFirstChild(name)
			check(ground ~= nil and ground:IsA("BasePart"), string.format("%s: no %s", context, name))
			local part = ground :: BasePart
			local color = string.format(
				"%d,%d,%d",
				math.round(part.Color.R * 255),
				math.round(part.Color.G * 255),
				math.round(part.Color.B * 255)
			)
			local expected = table.concat(straw.rgb, ",")
			check(
				color == expected and part.Material == Enum.Material[straw.material],
				string.format(
					"%s: lot ground %s (%s), expected %s %s",
					context,
					color,
					part.Material.Name,
					expected,
					straw.material
				)
			)
		end
		for index = 1, 6 do
			local name = string.format("Plot_%02d", index)
			checkStraw(plotFolder(name), "LotGround", name)
		end
		local function checkPad(context: string)
			local visuals = (plotModel :: Instance):FindFirstChild("ProgressionVisuals")
			checkStraw(visuals, "LotExpansionPad", plotId .. " " .. context)
		end

		local hiddenCounts: { number } = {}
		local ok, failure = pcall(function()
			for level = 0, MapLayout.MAX_LEVEL do
				check(MapWorld.applyReserve(plotId, level), "applyReserve refused " .. plotId)
				local hidden = MapLayout.hiddenRowCount(level)
				table.insert(hiddenCounts, hidden)
				expectRows(hidden, "level " .. level)
				local minX, maxX, minZ, maxZ = lotBox(plot, level)
				local parts = mapParts(minX, maxX, minZ, maxZ)
				check(
					#parts == 0,
					string.format("level %d lot box holds %d map parts: %s", level, #parts, describe(parts))
				)
			end
			check(WorldService.applyLotExpansionVisual(plotId, 1), "applyLotExpansionVisual(1) failed")
			expectRows(1, "applyLotExpansionVisual 1")
			checkPad("level 1")
		end)
		check(WorldService.applyLotExpansionVisual(plotId, prev), "restoring the lot level failed")
		expectRows(MapLayout.hiddenRowCount(prev), "restored level " .. tostring(prev))
		checkPad("restored level " .. tostring(prev))
		check(ok, tostring(failure))
		return string.format(
			"hidden %s; restored level %s; lot ground %s",
			table.concat(hiddenCounts, ","),
			tostring(prev),
			table.concat(straw.rgb, ",")
		)
	end)

	-- Step 69 (CM2-FLICK, read-only): flat ground-level Parts must not share a top height where
	-- they overlap (z-fighting). Scans the world folder and the direct children of workspace.
	addStep("69", "SURFACE_GAPS", {}, function()
		local MapLayout = require(Shared:WaitForChild("MapLayout")) :: any
		local world = workspace:FindFirstChild("ChristmasMarketWorld")
		check(world ~= nil, "ChristmasMarketWorld is missing")

		local function underHumanoidModel(instance: Instance): boolean
			local current = instance.Parent
			while current and current ~= workspace do
				if current:IsA("Model") and current:FindFirstChildOfClass("Humanoid") then
					return true
				end
				current = current.Parent
			end
			return false
		end

		local pool: { Instance } = (world :: Instance):GetDescendants()
		for _, child in workspace:GetChildren() do
			table.insert(pool, child)
		end

		local tops: { any } = {}
		local named: { any } = {}
		local skipped = 0
		for _, instance in pool do
			if
				instance:IsA("Part")
				and instance.Shape == Enum.PartType.Block
				and instance.Transparency < 1
				and not underHumanoidModel(instance)
			then
				local cf = instance.CFrame
				local top = instance.Position.Y + instance.Size.Y / 2
				if top >= -4 and top <= 2 then
					local axisAligned = math.abs(cf.UpVector.Y) > 0.999
						and (math.abs(cf.RightVector.X) > 0.999 or math.abs(cf.RightVector.Z) > 0.999)
					if axisAligned then
						local halfX = instance.Size.X / 2
						local halfZ = instance.Size.Z / 2
						if math.abs(cf.RightVector.Z) > 0.999 then
							halfX, halfZ = halfZ, halfX
						end
						local entry = {
							id = instance:GetFullName(),
							minX = instance.Position.X - halfX,
							maxX = instance.Position.X + halfX,
							minZ = instance.Position.Z - halfZ,
							maxZ = instance.Position.Z + halfZ,
							top = top,
						}
						table.insert(tops, entry)
						table.insert(named, { name = instance.Name, entry = entry })
					else
						skipped += 1
					end
				end
			end
		end

		local found = MapLayout.coplanarPairs(tops, MapLayout.COPLANAR_TOLERANCE, MapLayout.COPLANAR_MIN_AREA)
		if #found > 0 then
			local prefix = "Workspace.ChristmasMarketWorld."
			local function short(id: string): string
				if string.find(id, prefix, 1, true) == 1 then
					return string.sub(id, #prefix + 1)
				end
				return id
			end
			for index, pair in found do
				emit(
					string.format(
						"69 PAIR %d/%d %s | %s area %.2f gap %.3f",
						index,
						#found,
						short(pair.a),
						short(pair.b),
						pair.area,
						pair.gap
					)
				)
			end
			check(
				false,
				string.format(
					"%d coplanar pairs, see 69 PAIR lines; first: %s | %s",
					#found,
					short(found[1].a),
					short(found[1].b)
				)
			)
		end
		check(workspace:FindFirstChild("Baseplate") == nil, "Workspace.Baseplate still present")

		-- Read (a) evidence: candidates that overlap the strips between lots and sidewalks.
		local seen: { [string]: boolean } = {}
		local stripNames: { string } = {}
		for _, plot in MapLayout.PLOTS do
			local stripMinZ, stripMaxZ = 20, 48
			if plot.z < 0 then
				stripMinZ, stripMaxZ = -48, -20
			end
			for _, item in named do
				local entry = item.entry
				local width = math.min(entry.maxX, plot.x + 40) - math.max(entry.minX, plot.x - 40)
				local depth = math.min(entry.maxZ, stripMaxZ) - math.max(entry.minZ, stripMinZ)
				if math.max(0, width) * math.max(0, depth) > 0.1 then
					local label = string.format("%s@%.2f", item.name, entry.top)
					if not seen[label] then
						seen[label] = true
						table.insert(stripNames, label)
					end
				end
			end
		end
		table.sort(stripNames)

		return string.format(
			"candidates %d, skipped %d, pairs 0, strip: %s, removed baseplate: %s",
			#tops,
			skipped,
			table.concat(stripNames, ", "),
			(world :: Instance):GetAttribute("RemovedBaseplate") or "none"
		)
	end)
end
