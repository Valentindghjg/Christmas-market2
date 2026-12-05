--!strict
-- Playtest steps 73, 101 and 103 (CM2-BUS) (full mode). Step 73: vehicle art in the world (CM2-14W, docs/archive/plans/CM2-14W.md).
-- Installed by RunPlaytest.execute after Steps/LotArt. On every free plot (neither the player's
-- nor the shadow's), all at once: (a) the supplier truck pulls in with 9 `TreeBundle`s on its bed
-- (`syncReceiving` with 12 arriving), (b) it leaves empty, (c) four numbered customer cars park
-- (9301..9304) with the art of `carStyle(n)` and its `CAR_COLORS` paint, and (d) four loaded cars
-- leave with the roof tree resting on the cargo anchor (lowest of all parts), welded, moves with the car
-- (CM2-TRAFFIC: sampled every 0.25 s until each car is 30 studs away or gone, at most 40 s). Poses are
-- read off the models; the receiving view and the plot are reset at the end.
return function(ctx: any)
	local R = ctx.R
	local S = ctx.S
	local GameConfig = ctx.GameConfig
	local addStep = ctx.addStep
	local check = ctx.check
	local poll = ctx.poll
	local plotFolder = ctx.plotFolder

	local Shared = ctx.ReplicatedStorage:WaitForChild("Shared")
	local MapLayout = require(Shared:WaitForChild("MapLayout")) :: any -- CM2-TRAFFIC step 101
	local NpcPath = require(Shared:WaitForChild("NpcPath")) :: any
	local Stocking = require(Shared:WaitForChild("Stocking")) :: any
	local VehicleArt = require(Shared:WaitForChild("VehicleArt")) :: any

	local POSITION_TOLERANCE = 0.05
	local TRUCK_X = 46
	local TRUCK_Y = 0.05
	local TRUCK_LANE_DEPTH = -22 -- bay 1
	local CAR_Y = 0.82
	local BUNDLE_HEADROOM = 2.1
	local ORDER_NUMBERS = { 9301, 9302, 9303, 9304 }
	local LEAVE_SECONDS = 40 -- CM2-TRAFFIC 73 (d)
	local LEAVE_DISTANCE = 30

	-- CM2-BUS Amendment 1: one line per traffic fallback, `reason:kind:id@plot/space t=<t> bus=<state>/<left
	-- ago> <stage>` ("-" where a field is missing); used by 101 (e), 103 (f) and 103 (g).
	local function fallbackText(log: { any }?): string
		local parts = {}
		for _, entry in log or {} do
			table.insert(
				parts,
				string.format(
					"%s:%s:%s@%s/%s t=%.1f bus=%s/%s %s",
					tostring(entry.reason),
					tostring(entry.kind),
					tostring(entry.id),
					tostring(entry.plotId),
					tostring(entry.space),
					tonumber(entry.t) or 0,
					if entry.busState ~= nil then tostring(entry.busState) else "-",
					if type(entry.busLeftAgo) == "number" then string.format("%.1f", entry.busLeftAgo) else "-",
					if entry.stage ~= nil then tostring(entry.stage) else "-"
				)
			)
		end
		return table.concat(parts, " ")
	end

	local function facingOf(plot: Model): number
		return Stocking.facing((plot.PrimaryPart :: BasePart).Position.Z)
	end

	-- A world point in the lot frame of `plot`: (x - cx, (z - cz) * facing).
	local function lotFrame(plot: Model, point: Vector3): (number, number)
		local c = (plot.PrimaryPart :: BasePart).Position
		return point.X - c.X, (point.Z - c.Z) * facingOf(plot)
	end

	local function expectPose(label: string, plot: Model, pivot: CFrame, x: number, z: number, y: number)
		local lx, lz = lotFrame(plot, pivot.Position)
		local offset = math.max(math.abs(lx - x), math.abs(lz - z), math.abs(pivot.Position.Y - y))
		check(
			offset <= POSITION_TOLERANCE,
			string.format(
				"%s at lot (%.2f, %.2f) y %.3f, expected (%.2f, %.2f) y %.3f",
				label,
				lx,
				lz,
				pivot.Position.Y,
				x,
				z,
				y
			)
		)
	end

	local function expectLook(label: string, pivot: CFrame, expectedSign: number)
		check(
			math.sign(pivot.LookVector.Z) == expectedSign and math.abs(pivot.LookVector.Z) >= 0.999,
			string.format("%s look z %.3f, expected sign %d", label, pivot.LookVector.Z, expectedSign)
		)
	end

	-- Bottom of a part's oriented box.
	local function partBottom(part: BasePart): number
		local cf = part.CFrame
		local size = part.Size
		local half = (
			math.abs(cf.RightVector.Y) * size.X
			+ math.abs(cf.UpVector.Y) * size.Y
			+ math.abs(cf.LookVector.Y) * size.Z
		) / 2
		return cf.Position.Y - half
	end

	local function lowest(model: Model): number
		local bottom = math.huge
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") then
				bottom = math.min(bottom, partBottom(descendant))
			end
		end
		return bottom
	end

	local function freePlots(): { Model }
		local plots: { Model } = {}
		for _, plotId in GameConfig.PersonalPlotIds do
			if plotId ~= R.plotId and plotId ~= S.plotId then
				local plot = plotFolder(plotId)
				if plot ~= nil and plot:IsA("Model") and plot.PrimaryPart ~= nil then
					table.insert(plots, plot)
				end
			end
		end
		return plots
	end

	addStep("73", "VEHICLE_ART", { "02a" }, function()
		local WorldService = require(ctx.Services:WaitForChild("WorldService")) :: any
		local receiving = GameConfig.Receiving
		local plots = freePlots()
		local sides: { [number]: boolean } = {}
		for _, plot in plots do
			sides[facingOf(plot)] = true
		end
		check(#plots >= 2, string.format("%d free plots, expected at least 2", #plots))
		check(sides[1] == true and sides[-1] == true, "the free plots do not cover both road sides")

		local trucks, cars = 0, 0
		local ok, err = pcall(function()
			-- (a) The truck arrives with nine bundles.
			for _, plot in plots do
				check(
					WorldService.syncReceiving(plot.Name, {
						[1] = {
							speciesId = "NobleFir",
							counts = { Small = 0, Medium = 0, Large = 0 },
							total = 0,
							arriving = 12,
							arrivesIn = receiving.TruckPullInSeconds,
						},
					}),
					"syncReceiving refused " .. plot.Name
				)
			end
			task.wait(receiving.TruckPullInSeconds + 1)
			local arrived: { Model } = {}
			for _, plot in plots do
				local label = plot.Name .. " DeliveryTruck"
				local truck = plot:FindFirstChild("DeliveryTruck")
				check(truck ~= nil and truck:IsA("Model"), label .. " is missing")
				local model = truck :: Model
				check(model:GetAttribute("VehicleArtMode") == "Art", label .. " is not art")
				check(
					model:GetAttribute("VehicleArtPath") == VehicleArt.TRUCK_PATH,
					label .. " path is " .. tostring(model:GetAttribute("VehicleArtPath"))
				)
				expectPose(label, plot, model:GetPivot(), TRUCK_X, TRUCK_LANE_DEPTH, TRUCK_Y)
				expectLook(label, model:GetPivot(), facingOf(plot))
				local cargo = model:FindFirstChild("Cargo")
				check(cargo ~= nil and cargo:IsA("Model"), label .. " has no Cargo")
				local top = WorldService.carCargoTop(model).Position.Y
				local bundles = 0
				for _, child in (cargo :: Model):GetChildren() do
					if child:IsA("Model") and child.Name == "Bundle" then
						bundles += 1
						local box, size = child:GetBoundingBox()
						local bottom, ceiling = box.Position.Y - size.Y / 2, box.Position.Y + size.Y / 2
						check(
							bottom >= top - POSITION_TOLERANCE,
							string.format("%s bundle bottom %.3f below the cargo top %.3f", label, bottom, top)
						)
						check(
							ceiling <= top + BUNDLE_HEADROOM,
							string.format("%s bundle top %.3f above %.3f", label, ceiling, top + BUNDLE_HEADROOM)
						)
					end
				end
				check(bundles == 9, string.format("%s carries %d bundles, expected 9", label, bundles))
				table.insert(arrived, model)
				trucks += 1
			end

			-- (b) The truck leaves empty.
			for _, plot in plots do
				WorldService.syncReceiving(plot.Name, {
					[1] = {
						speciesId = "NobleFir",
						counts = { Small = 0, Medium = 0, Large = 0 },
						total = 0,
						arriving = 0,
						arrivesIn = -1,
					},
				})
			end
			for index, plot in plots do
				check(arrived[index]:FindFirstChild("Cargo") == nil, plot.Name .. " truck keeps its Cargo")
			end
			check(
				poll(function()
					for _, plot in plots do
						if plot:FindFirstChild("DeliveryTruck") ~= nil then
							return false
						end
					end
					return true
				end, receiving.TruckLeaveSeconds + 2),
				"a delivery truck stayed on its plot"
			)

			-- (c) Four numbered cars park.
			for _, plot in plots do
				local orders: { any } = {}
				for space, orderNumber in ORDER_NUMBERS do
					table.insert(orders, {
						orderNumber = orderNumber,
						speciesId = "NobleFir",
						sizeId = "Medium",
						heightTenths = 0,
						parkingSpace = space,
						expiresAt = 0,
						carried = false,
					})
				end
				check(
					WorldService.syncCustomerOrders(plot.Name, { orders = orders }, nil),
					"syncCustomerOrders refused " .. plot.Name
				)
			end
			task.wait(2.5)
			for _, plot in plots do
				local folder = plot:FindFirstChild("CustomerOrders") :: Instance
				for space, orderNumber in ORDER_NUMBERS do
					local label = string.format("%s CustomerCar_%d", plot.Name, orderNumber)
					local car = folder:FindFirstChild("CustomerCar_" .. orderNumber)
					check(car ~= nil and car:IsA("Model"), label .. " is missing")
					local model = car :: Model
					local artPath, colour = VehicleArt.carStyle(orderNumber)
					check(model:GetAttribute("VehicleArtMode") == "Art", label .. " is not art")
					check(
						model:GetAttribute("VehicleArtPath") == artPath,
						label .. " path is " .. tostring(model:GetAttribute("VehicleArtPath"))
					)
					local paint = model:FindFirstChild("Paint", true)
					check(paint ~= nil and paint:IsA("BasePart"), label .. " has no Paint")
					local rgb = VehicleArt.CAR_COLORS[colour]
					local color = (paint :: BasePart).Color
					check(
						math.abs(math.round(color.R * 255) - rgb[1]) <= 1
							and math.abs(math.round(color.G * 255) - rgb[2]) <= 1
							and math.abs(math.round(color.B * 255) - rgb[3]) <= 1,
						string.format(
							"%s Paint is %d,%d,%d, expected %d,%d,%d",
							label,
							math.round(color.R * 255),
							math.round(color.G * 255),
							math.round(color.B * 255),
							rgb[1],
							rgb[2],
							rgb[3]
						)
					)
					local spot = NpcPath.parkingSpot(space)
					expectPose(label, plot, model:GetPivot(), spot.x, spot.z, CAR_Y)
					expectLook(label, model:GetPivot(), -facingOf(plot))
					local root = model.PrimaryPart
					check(root ~= nil and root.Name == "ArtRoot", label .. " PrimaryPart is not ArtRoot")
					check(
						(root :: BasePart):FindFirstChild("Label") ~= nil
							and (root :: BasePart):FindFirstChild("LoadOrder") ~= nil,
						label .. " ArtRoot has no Label or LoadOrder"
					)
					check(
						WorldService.findOrderTarget(plot.Name, "Car", orderNumber) == root,
						label .. " findOrderTarget is not its ArtRoot"
					)
					cars += 1
				end
			end

			-- (d) The cars leave loaded.
			local parkedPivots: { [Model]: CFrame } = {}
			local roofOffsets: { [Model]: CFrame } = {}
			local labels: { [Model]: string } = {}
			for _, plot in plots do
				local before = plot:FindFirstChild("CustomerOrders") :: Instance
				for _, parked in before:GetChildren() do
					if parked:IsA("Model") then
						parkedPivots[parked] = parked:GetPivot()
					end
				end
				check(
					WorldService.syncCustomerOrders(plot.Name, { orders = {}, loadedNumbers = ORDER_NUMBERS }, nil),
					"syncCustomerOrders refused (d) " .. plot.Name
				)
				local folder = plot:FindFirstChild("CustomerOrders") :: Instance
				local leaving = 0
				for _, child in folder:GetChildren() do
					if child.Name == "LeavingCar" and child:IsA("Model") then
						leaving += 1
						local label = plot.Name .. " LeavingCar"
						local roof = child:FindFirstChild("RoofTree")
						check(roof ~= nil and roof:IsA("Model"), label .. " has no RoofTree")
						local clearance = lowest(roof :: Model) - WorldService.carCargoTop(child).Position.Y
						check(
							clearance >= -0.05 and clearance <= 0.3,
							string.format("%s roof tree rests %.3f from the cargo anchor", label, clearance)
						)
						if roof ~= nil and roof:IsA("Model") then
							local parts = 0
							for _, part in roof:GetDescendants() do
								if part:IsA("BasePart") then
									parts += 1
									local welded = false
									for _, weld in part:GetChildren() do
										if
											weld:IsA("WeldConstraint")
											and weld.Enabled
											and weld.Part0 == child.PrimaryPart
											and weld.Part1 == part
										then
											welded = true
										end
									end
									check(
										welded,
										string.format("%s roof part %s has no weld to the car", label, part.Name)
									)
								end
							end
							check(parts > 0, label .. " roof tree has no parts")
							roofOffsets[child] = child:GetPivot():ToObjectSpace(roof:GetPivot())
							labels[child] = label
						end
					end
				end
				check(leaving == #ORDER_NUMBERS, string.format("%s has %d leaving cars", plot.Name, leaving))
			end
			-- CM2-TRAFFIC: the cars back out one at a time per plot side (road traffic) or drive off in 2 s
			-- (traffic off). Every 0.25 s for up to 40 s: each car moves off its parked pivot and gets 30
			-- studs away or is destroyed; its roof tree never slides on it.
			local moved: { [Model]: boolean } = {}
			local away: { [Model]: boolean } = {}
			local deadline = os.clock() + LEAVE_SECONDS
			repeat
				local pending = false
				for car, rel in roofOffsets do
					if not away[car] then
						if car.Parent == nil then
							away[car] = true
						else
							local roof = car:FindFirstChild("RoofTree")
							if roof ~= nil and roof:IsA("Model") then
								local now = car:GetPivot():ToObjectSpace(roof:GetPivot())
								local slide = (now.Position - rel.Position).Magnitude
								check(
									slide <= 0.01,
									string.format("%s roof tree slid %.3f on the car", labels[car], slide)
								)
							end
							local distance = (car:GetPivot().Position - parkedPivots[car].Position).Magnitude
							moved[car] = moved[car] or distance > 0.1
							away[car] = distance >= LEAVE_DISTANCE
							pending = pending or not away[car]
						end
					end
				end
				if pending then
					task.wait(0.25)
				end
			until not pending or os.clock() > deadline
			for car in roofOffsets do
				check(moved[car] == true, labels[car] .. " did not drive off")
				check(
					away[car] == true,
					string.format("%s not %d studs away within %d s", labels[car], LEAVE_DISTANCE, LEAVE_SECONDS)
				)
			end
			check(
				poll(function()
					for _, plot in plots do
						local folder = plot:FindFirstChild("CustomerOrders")
						if folder ~= nil and folder:FindFirstChild("LeavingCar") ~= nil then
							return false
						end
					end
					return true
				end, 5),
				"a leaving car stayed on its plot"
			)
		end)
		for _, plot in plots do
			WorldService.syncReceiving(plot.Name, nil)
		end
		if not ok then
			error(tostring(err), 0)
		end
		return string.format("trucks=%d cars=%d", trucks, cars)
	end)

	-- CM2-TRAFFIC step 101 TRAFFIC_ROAD (road mode, customers paused): (a) customer 8's VisitCar_ enters at
	-- the west end, parks at its pad within CarArriveCapSeconds and the customer gets out only once it is
	-- Parked; (b) given up, the car backs onto its near lane and is destroyed only at the west end; (c)
	-- AmbientCount ambient cars within 40 s, none inside a Cars_<i> keep-out box for 20 s; (d) moving cars
	-- stay MIN_GAP apart over (a)-(c); (e) trafficLoad: no fallback (log printed), nothing left, the budget
	-- gate (one client). (a)-(e) only when the server shipped with traffic on (trafficEnable true); (f) always:
	-- traffic off, one VisitCar_ parks by the old drive within 4 s, no Traffic folder. Ends with traffic off.
	local MIN_GAP = 8.9
	local LOAD_MIN_MEAN_HZ, LOAD_MIN_HZ, LOAD_MAX_KBPS = 55, 40, 200 -- CM2-TRAFFIC Amendment 2 budget gate

	local function visitCarOf(plotId: string): Model?
		local plot = plotFolder(plotId)
		local folder = plot and plot:FindFirstChild("CustomerOrders")
		if folder == nil then
			return nil
		end
		for _, child in folder:GetChildren() do
			if child:IsA("Model") and string.sub(child.Name, 1, 9) == "VisitCar_" then
				return child
			end
		end
		return nil
	end

	local function parkedOffset(plot: Model, pivot: CFrame, space: number): number
		local spot = NpcPath.parkingSpot(space)
		local lx, lz = lotFrame(plot, pivot.Position)
		return math.max(math.abs(lx - spot.x), math.abs(lz - spot.z), math.abs(pivot.Position.Y - CAR_Y))
	end

	addStep(
		"101",
		"TRAFFIC_ROAD",
		{ "03" },
		ctx.withNpcCleanup(function()
			local traffic = GameConfig.Traffic
			local npcSnapshot = ctx.npcSnapshot
			local findNpc = ctx.findNpc
			local call = ctx.call
			local plot = plotFolder(R.plotId)
			check(plot ~= nil and plot:IsA("Model") and plot.PrimaryPart ~= nil, "R has no plot model")
			local lot = plot :: Model
			-- (f) Traffic off: the old 2-s drive, no Traffic folder, the snapshot says disabled.
			local function offPath()
				call("trafficEnable", { enabled = false })
				call("npcReset", nil)
				ctx.ensureDouglas(1)
				local visitId = ctx.npcVisit(8)
				local visit = findNpc(npcSnapshot(), visitId)
				check(visit ~= nil, visitId .. " missing")
				check(
					poll(function()
						local car = visitCarOf(R.plotId)
						return car ~= nil and parkedOffset(lot, car:GetPivot(), visit.space) <= POSITION_TOLERANCE
					end, 4),
					"traffic off: no VisitCar_ at its parked pivot within 4 s"
				)
				local world = workspace:FindFirstChild("ChristmasMarketWorld")
				check(world == nil or world:FindFirstChild("Traffic") == nil, "traffic off: a Traffic folder exists")
				check(call("trafficSnapshot", nil).disabled == true, "traffic off: trafficSnapshot is not disabled")
			end

			-- Amendment 4: the preflight turned traffic off; on only for (a)-(e) when it ships on.
			local shipped = call("trafficEnable", { enabled = false }).shipped == true

			local minGap = math.huge
			local function sampleGap()
				local cars = call("trafficSnapshot", nil).cars
				for i = 1, #cars do
					for j = i + 1, #cars do
						local a, b = cars[i], cars[j]
						if a.state == "Lane" and b.state == "Lane" then
							local gap = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
							minGap = math.min(minGap, gap)
							check(gap >= MIN_GAP, string.format("%s and %s only %.2f apart", a.id, b.id, gap))
						end
					end
				end
			end

			local arriveSeconds, load = 0, nil :: any
			local ok, err = pcall(function()
				if not shipped then
					return
				end
				check(call("trafficEnable", { enabled = true }).enabled == true, "trafficEnable true refused")
				call("trafficMode", { mode = "road" })
				-- (a) Arrival from the west end.
				ctx.ensureDouglas(1)
				local started = os.clock()
				local visitId = ctx.npcVisit(8)
				local visit = findNpc(npcSnapshot(), visitId)
				check(visit ~= nil, visitId .. " missing")
				local space = visit.space
				local car: Model? = nil
				check(
					poll(function()
						car = visitCarOf(R.plotId)
						return car ~= nil
					end, 2),
					"no VisitCar_ on R's plot"
				)
				local model = car :: Model
				local firstX = model:GetPivot().Position.X
				check(firstX <= traffic.SpawnX + 5, string.format("VisitCar_ first seen at x %.1f", firstX))
				local parkedAt: number? = nil
				local walkedIn = false
				local deadline = started + GameConfig.Customers.Npc.CarArriveCapSeconds + 2
				while os.clock() < deadline and not walkedIn do
					sampleGap()
					if parkedAt == nil and parkedOffset(lot, model:GetPivot(), space) <= POSITION_TOLERANCE then
						parkedAt = os.clock()
					end
					local current = findNpc(npcSnapshot(), visitId)
					if current ~= nil and current.state ~= "Arriving" then
						walkedIn = true
						check(
							model:GetAttribute("TrafficState") == "Parked",
							string.format(
								"%s left Arriving with its car %s",
								visitId,
								tostring(model:GetAttribute("TrafficState"))
							)
						)
					else
						task.wait(0.25)
					end
				end
				check(walkedIn, visitId .. " never got out of its car")
				check(parkedAt ~= nil, "VisitCar_ never reached its parked pose")
				arriveSeconds = (parkedAt :: number) - started
				check(
					arriveSeconds <= GameConfig.Customers.Npc.CarArriveCapSeconds,
					string.format("VisitCar_ parked after %.1f s", arriveSeconds)
				)

				-- (b) Giving up: the car backs onto its near lane and leaves at the west end.
				call("npcGiveUp", visitId)
				local nearLane, lastX = false, math.huge
				local lastSample = 0
				local gone = false
				local leaveDeadline = os.clock() + 120
				while os.clock() < leaveDeadline do
					if model.Parent == nil then
						gone = true
						break
					end
					local position = model:GetPivot().Position
					lastX = position.X
					if math.abs(math.abs(position.Z) - traffic.LaneZ) <= 0.5 and model.Name == "LeavingCar" then
						nearLane = true
					end
					if os.clock() - lastSample >= 0.25 then
						lastSample = os.clock()
						sampleGap()
					end
					task.wait()
				end
				check(gone, "the leaving VisitCar_ was not destroyed within 120 s")
				check(nearLane, "the leaving car never reached a lane")
				check(lastX <= traffic.SpawnX + 10, string.format("the leaving car was destroyed at x %.1f", lastX))

				-- (c) Ambient cars drive the loop and never enter a lot.
				local world = workspace:FindFirstChild("ChristmasMarketWorld")
				local trafficFolder = world and world:FindFirstChild("Traffic")
				check(trafficFolder ~= nil, "no Traffic folder")
				local function ambientCars(): { Model }
					local list: { Model } = {}
					for _, child in (trafficFolder :: Instance):GetChildren() do
						if child:IsA("Model") and string.sub(child.Name, 1, 11) == "AmbientCar_" then
							table.insert(list, child)
						end
					end
					return list
				end
				check(
					poll(function()
						sampleGap()
						return #ambientCars() >= traffic.AmbientCount
					end, 40),
					string.format("fewer than %d AmbientCar_ within 40 s", traffic.AmbientCount)
				)
				local keepOut = {}
				for _, box in MapLayout.keepOut() do
					if string.sub(box.id or "", 1, 5) == "Cars_" then
						table.insert(keepOut, box)
					end
				end
				local watchEnd = os.clock() + 20
				while os.clock() < watchEnd do
					sampleGap()
					for _, ambient in ambientCars() do
						local position = ambient:GetPivot().Position
						for _, box in keepOut do
							check(
								not (
										position.X >= box.minX
										and position.X <= box.maxX
										and position.Z >= box.minZ
										and position.Z <= box.maxZ
									),
								string.format("%s inside %s", ambient.Name, tostring(box.id))
							)
						end
					end
					task.wait(0.25)
				end

				-- (e) Load: one visit car every LoadSpawnSeconds, plots round-robin, for 60 s.
				call("npcReset", nil)
				load = call("trafficLoad", { seconds = 60 })
				check(
					load.fallbacks == 0,
					string.format("trafficLoad fallbacks %d %s", load.fallbacks, fallbackText(load.fallbackLog))
				)
				check(load.left == 0, string.format("trafficLoad left %d cars", load.left))
				check(
					load.meanHz >= LOAD_MIN_MEAN_HZ and load.minHz >= LOAD_MIN_HZ and load.meanSendKbps <= LOAD_MAX_KBPS,
					string.format(
						"budget gate: meanHz %.1f (>= %d), minHz %.1f (>= %d), kbps %.1f (<= %d)",
						load.meanHz,
						LOAD_MIN_MEAN_HZ,
						load.minHz,
						LOAD_MIN_HZ,
						load.meanSendKbps,
						LOAD_MAX_KBPS
					)
				)
			end)
			call("trafficMode", { mode = "direct" })
			local offOk, offErr = pcall(offPath)
			call("trafficEnable", { enabled = false })
			if not ok then
				error(tostring(err), 0)
			end
			if not offOk then
				error(tostring(offErr), 0)
			end
			if not shipped then
				return "disabled; off path ok"
			end
			return string.format(
				"arrive=%.1f min=%.2f hz=%.1f/%.1f kbps=%.1f; off path ok",
				arriveSeconds,
				minGap,
				load.meanHz,
				load.minHz,
				load.meanSendKbps
			)
		end)
	)

	-- CM2-BUS step 103 BUS_ROUTE (road mode, customers paused as in 78; traffic on for the step, off
	-- again at its end, also on failure): (a) the tutorial is done (Skip) and >= 2 trees are displayed;
	-- (b) a Bus_ under Traffic within 40 s; (c) with customer 8 forced and one bus arrival pending, the
	-- bus dwells at R's stop (pivot within 0.5 of its centre) and a Customer_ with NpcPassenger gets off
	-- within 4 of the door, no VisitCar_; (d) it reaches the counter within 200 s and is served: no new
	-- customer order, sold; (e) it waits at the stop with its tree within 60 s and is gone within 150 s,
	-- boarded >= 1, stranded 0; (f) two finished bus runs, no new traffic fallback, the bus and a car on
	-- the same lane (abs dz < 3) >= 11.4 apart in x; (g) step 101's budget gate with the bus running.
	local BUS_GAP = 11.4
	local BUS_POSE_TOLERANCE = 0.5
	local DOOR_RADIUS = 4

	local function trafficFolder(): Instance?
		local world = workspace:FindFirstChild("ChristmasMarketWorld")
		return world and world:FindFirstChild("Traffic")
	end

	local function busModel(): Model?
		local folder = trafficFolder()
		if folder == nil then
			return nil
		end
		for _, child in folder:GetChildren() do
			if
				child:IsA("Model")
				and string.sub(child.Name, 1, 4) == "Bus_"
				and child:GetAttribute("TrafficKind") == "Bus"
			then
				return child
			end
		end
		return nil
	end

	local function passengerAvatar(visitId: string): Model?
		local plot = plotFolder(R.plotId)
		local folder = plot and plot:FindFirstChild("Customers")
		if folder == nil then
			return nil
		end
		for _, child in folder:GetChildren() do
			if child:IsA("Model") and child:GetAttribute("NpcVisitId") == visitId then
				return child
			end
		end
		return nil
	end

	addStep(
		"103",
		"BUS_ROUTE",
		{ "03" },
		ctx.withNpcCleanup(function()
			local call = ctx.call
			local snap = ctx.snap
			local npcSnapshot = ctx.npcSnapshot
			local findNpc = ctx.findNpc
			local TrafficPath = require(Shared:WaitForChild("TrafficPath")) :: any

			-- The preflight turned traffic off; this step turns it on and leaves it off.
			local shipped = call("trafficEnable", { enabled = false }).shipped == true
			if not shipped or GameConfig.Traffic.Bus.Enabled ~= true then
				return "disabled"
			end

			local minGap = math.huge
			local lastSample = 0
			local function sampleBus()
				if os.clock() - lastSample < 0.25 then
					return
				end
				lastSample = os.clock()
				local cars = call("trafficSnapshot", nil).cars or {}
				for _, a in cars do
					if a.kind == "Bus" then
						for _, b in cars do
							if b.id ~= a.id and math.abs(a.z - b.z) < 3 then
								local gap = math.abs(a.x - b.x)
								minGap = math.min(minGap, gap)
								check(gap >= BUS_GAP, string.format("bus and %s only %.2f apart in x", b.id, gap))
							end
						end
					end
				end
			end
			-- Polls `condition` every frame (bus samples every 0.25 s) for at most `seconds`.
			local function waitFor(condition: () -> boolean, seconds: number): boolean
				local deadline = os.clock() + seconds
				while os.clock() < deadline do
					sampleBus()
					if condition() then
						return true
					end
					task.wait()
				end
				return false
			end

			local alight, sale, board, art = 0, 0, 0, "?"
			local load = nil :: any
			local ok, err = pcall(function()
				-- (a) Passengers come only after the tutorial; two trees on display.
				local tutorial = snap(R.userId).tutorial
				if type(tutorial) ~= "table" or tutorial.step ~= "Done" then
					ctx.actOk(R.userId, "Tutorial.Skip", {})
				end
				ctx.ensureDouglas(2)
				check(
					poll(function()
						return ctx.displayedCount(R.plotId) == snap(R.userId).placementCount
					end, 4),
					"DisplayedTrees differs from placementCount before the bus"
				)
				call("npcReset", nil)
				check(call("trafficEnable", { enabled = true }).enabled == true, "trafficEnable true refused")
				call("trafficMode", { mode = "road" })
				local statsBefore = call("trafficSnapshot", nil).stats
				local fallbacksBefore = statsBefore.fallbacks
				local logBefore = #(statsBefore.fallbackLog or {})
				local npcBefore = call("busSnapshot", nil).npc

				-- (b) The bus drives the loop.
				check(
					waitFor(function()
						return busModel() ~= nil
					end, 40),
					"no Bus_ under Traffic within 40 s"
				)
				art = tostring((busModel() :: Model):GetAttribute("VehicleArtMode"))

				-- (c) One forced arrival rides the bus to R's stop.
				call("npcNextArrival", { userId = R.userId, profile = 8 })
				local forced = call("busForce", { userId = R.userId })
				local stopId = forced.stop
				local stop = nil
				for _, entry in TrafficPath.busStops() do
					if entry.id == stopId then
						stop = entry
					end
				end
				check(stop ~= nil, "busForce named no stop: " .. tostring(stopId))
				local forcedAt = os.clock()
				local dwelling = waitFor(function()
					local model = busModel()
					return model ~= nil and model:GetAttribute("BusStop") == stopId
				end, 150)
				check(dwelling, "the bus did not dwell at stop " .. tostring(stopId) .. " within 150 s")
				local pivot = (busModel() :: Model):GetPivot().Position
				local off = math.sqrt((pivot.X - stop.x) ^ 2 + (pivot.Z - stop.z) ^ 2)
				check(off <= BUS_POSE_TOLERANCE, string.format("the dwelling bus is %.2f off the stop centre", off))
				local visitId: string? = nil
				local nearDoor = waitFor(function()
					for _, visit in npcSnapshot().visits do
						if visit.plotId == R.plotId and visit.passenger == stopId then
							visitId = visit.visitId
						end
					end
					local avatar = if visitId ~= nil then passengerAvatar(visitId :: string) else nil
					if avatar == nil or avatar:GetAttribute("NpcPassenger") ~= true then
						return false
					end
					local p = avatar:GetPivot().Position
					return math.sqrt((p.X - stop.door.x) ^ 2 + (p.Z - stop.door.z) ^ 2) <= DOOR_RADIUS
				end, GameConfig.Traffic.Bus.DwellSeconds)
				check(nearDoor, "no Customer_ with NpcPassenger within 4 of the bus door during the dwell")
				alight = os.clock() - forcedAt
				local passenger = visitId :: string
				local visitCar = (plotFolder(R.plotId) :: Instance):FindFirstChild("CustomerOrders")
				if visitCar ~= nil then
					for _, child in visitCar:GetChildren() do
						check(string.sub(child.Name, 1, 9) ~= "VisitCar_", "a passenger came with " .. child.Name)
					end
				end

				-- (d) It buys at the counter without an order.
				local ordersBefore = #snap(R.userId).customerOrders
				local saleStart = os.clock()
				check(
					waitFor(function()
						local visit = findNpc(npcSnapshot(), passenger)
						return visit ~= nil and (visit.state == "CheckingOut" or visit.sold == true)
					end, 200),
					passenger .. " never reached the counter within 200 s"
				)
				local current = findNpc(npcSnapshot(), passenger)
				if current ~= nil and current.state == "CheckingOut" then
					ctx.serveCounter()
				end
				check(
					waitFor(function()
						local visit = findNpc(npcSnapshot(), passenger)
						return visit ~= nil and visit.sold == true
					end, 10),
					passenger .. " was not sold"
				)
				sale = os.clock() - saleStart
				check(#snap(R.userId).customerOrders == ordersBefore, "a bus passenger's sale made a customer order")

				-- (e) Back to the stop with the tree, then away on the bus.
				local boardStart = os.clock()
				check(
					waitFor(function()
						local visit = findNpc(npcSnapshot(), passenger)
						return visit ~= nil and visit.state == "WaitingForBus" and visit.carrying == true
					end, 60),
					passenger .. " did not wait at the stop with its tree within 60 s"
				)
				check(
					waitFor(function()
						return findNpc(npcSnapshot(), passenger) == nil
					end, 150),
					passenger .. " was not gone within 150 s"
				)
				board = os.clock() - boardStart
				local npcAfter = call("busSnapshot", nil).npc
				check(npcAfter.boarded - npcBefore.boarded >= 1, "no passenger boarded")
				check(npcAfter.stranded == npcBefore.stranded, "a passenger was stranded")

				-- (f) Two finished runs, no traffic fallback.
				check(
					waitFor(function()
						return (call("busSnapshot", nil).runs or 0) >= 2
					end, 150),
					"fewer than 2 bus runs"
				)
				local statsAfter = call("trafficSnapshot", nil).stats
				local newEntries = {}
				for index = logBefore + 1, #(statsAfter.fallbackLog or {}) do
					table.insert(newEntries, statsAfter.fallbackLog[index])
				end
				check(
					statsAfter.fallbacks == fallbacksBefore,
					"traffic fallbacks rose while the bus ran " .. fallbackText(newEntries)
				)

				-- (g) Step 101's budget gate with the bus running.
				call("npcReset", nil)
				load = call("trafficLoad", { seconds = 60 })
				check(
					load.fallbacks == 0,
					string.format("trafficLoad fallbacks %d %s", load.fallbacks, fallbackText(load.fallbackLog))
				)
				check(load.left == 0, string.format("trafficLoad left %d cars", load.left))
				check(
					load.meanHz >= LOAD_MIN_MEAN_HZ and load.minHz >= LOAD_MIN_HZ and load.meanSendKbps <= LOAD_MAX_KBPS,
					string.format(
						"budget gate: meanHz %.1f (>= %d), minHz %.1f (>= %d), kbps %.1f (<= %d)",
						load.meanHz,
						LOAD_MIN_MEAN_HZ,
						load.minHz,
						LOAD_MIN_HZ,
						load.meanSendKbps,
						LOAD_MAX_KBPS
					)
				)
			end)
			pcall(call, "trafficMode", { mode = "direct" })
			pcall(call, "trafficEnable", { enabled = false })
			if not ok then
				error(tostring(err), 0)
			end
			return string.format(
				"alight=%.1f sale=%.1f board=%.1f hz=%.1f/%.1f kbps=%.1f art=%s",
				alight,
				sale,
				board,
				load.meanHz,
				load.minHz,
				load.meanSendKbps,
				art
			)
		end)
	)
end
