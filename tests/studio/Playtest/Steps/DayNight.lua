--!strict
-- Playtest steps 60-61 (full mode): day/night per save (CM2-G12a, docs/archive/plans/CM2-G12a.md).
-- Installed by RunPlaytest.execute after Steps/Progression. Step 60 drives the real player's
-- day clock through dusk and a day rollover and checks the attributes, the summary and the
-- saved day after a rejoin; step 61 counts the server's night lights (all off on the server):
-- 22 lamps, 10 dressing lamps (CM2-10DW), 3 infrastructure lights (CM2-10IW), 2 plot-sign lights and
-- (CM2-GATEW) 2 gate lights per plot = 59, plus (CM2-PARK) one light per car park lamp
-- (`CarPark_Lamp_<k>`, 2 per occupied plot: plots whose ProgressionVisuals hold `CarPark_DriveL`),
-- so 63 with R and S; plus (CM2-VIBE3W) one light per `StringLights.LitRuns` entry on every plot
-- whose `LotFence` holds a `StringLights` model (2 per plot whose LotFence holds StringLights, at every
-- expansion level; the Part fallback fence has none); plus (CM2-G9d-b) one light per extra checkout
-- counter (`CheckoutCounter_2`/`_3`, as many per plot as its HQ level has stations beyond the first).
return function(ctx: any)
	local R = ctx.R
	local actOk = ctx.actOk
	local addStep = ctx.addStep
	local call = ctx.call
	local rejoin = ctx.rejoin
	local check = ctx.check
	local poll = ctx.poll
	local realPlayer = ctx.realPlayer
	local snap = ctx.snap

	local CollectionService = game:GetService("CollectionService")
	local TAG = ctx.GameConfig.DayCycle.NightLightTag
	local LAMP_COUNT = 22
	local DRESSING_LAMPS = 10 -- CM2-10DW
	local INFRA_LIGHTS = 3 -- CM2-10IW
	local PLOT_LIGHTS = 6 * 2
	local GATE_LIGHTS = 6 * 2 -- CM2-GATEW
	local LAMPS_PER_CAR_PARK = #ctx.GameConfig.Placement.CarPark.Fixtures.Lamps -- CM2-PARK

	local function setDay(elapsed: number): any
		return call("setDay", { userId = R.userId, elapsed = elapsed })
	end

	local function dayView(): any
		return call("dayView", R.userId)
	end

	addStep("60", "DAY_CYCLE", { "03" }, function()
		-- (a) dusk: the clock runs into the night; the arrival rate halves.
		setDay(719)
		local view: any = nil
		local night = poll(function()
			view = dayView()
			return view.night == true
		end, 4)
		check(night, "no night within 4 s after elapsed 719: " .. tostring(view and view.elapsed))
		check(view.arrivalRate == 0.5, "night arrival rate " .. tostring(view.arrivalRate))
		local player = realPlayer()
		check(
			player:GetAttribute("DayNumber") == view.day,
			string.format("DayNumber %s, view day %s", tostring(player:GetAttribute("DayNumber")), tostring(view.day))
		)
		local elapsedAttribute = player:GetAttribute("DayElapsed")
		check(
			type(elapsedAttribute) == "number" and elapsedAttribute >= 719,
			"DayElapsed " .. tostring(elapsedAttribute)
		)
		check(type(player:GetAttribute("DaySyncAt")) == "number", "DaySyncAt is not a number")

		-- (b) the summary carries the day and the night.
		local summary = actOk(R.userId, "Company.GetSummary", {})
		check(summary.day == view.day, string.format("summary day %s, view day %s", tostring(summary.day), view.day))
		check(summary.night == true, "summary night " .. tostring(summary.night))

		-- (c) the day rolls over and the attribute follows.
		local before = view.day
		setDay(1079)
		local rolled = poll(function()
			view = dayView()
			return view.day == before + 1 and view.elapsed < 6
		end, 5)
		check(
			rolled,
			string.format("no rollover within 5 s: day %s, elapsed %s", tostring(view.day), tostring(view.elapsed))
		)
		local attributeFollowed = poll(function()
			return realPlayer():GetAttribute("DayNumber") == before + 1
		end, 2)
		check(
			attributeFollowed,
			string.format("DayNumber %s, expected %d", tostring(realPlayer():GetAttribute("DayNumber")), before + 1)
		)

		-- (d) the rolled day is saved and survives a rejoin.
		call("flush", nil)
		rejoin(R.userId)
		local saved = snap(R.userId).dayCycle
		check(
			type(saved) == "table" and saved.day == before + 1,
			"day after rejoin " .. tostring(type(saved) == "table" and saved.day)
		)

		-- (e) back to the morning for the later steps.
		setDay(0)
		return string.format("day %d, night rate 0.5, rolled to %d, persisted", before, before + 1)
	end)

	addStep("61", "NIGHT_LIGHTS", {}, function()
		local tagged = CollectionService:GetTagged(TAG)
		local lights = 0
		for _, instance in tagged do
			check(instance:IsA("Light"), "tagged instance is not a Light: " .. instance:GetFullName())
			check((instance :: Light).Enabled == false, "night light enabled on the server: " .. instance:GetFullName())
			lights += 1
		end
		-- CM2-PARK: every occupied plot's car park adds one light per lamp.
		local world = workspace:FindFirstChild("ChristmasMarketWorld")
		local plots = world and world:FindFirstChild("Plots")
		local carParks = 0
		local stringLightPlots = 0
		local counterLights = 0
		for _, plot in (if plots then plots:GetChildren() else {}) do
			-- CM2-G9d-b: checkout stations 2 and 3 each add a counter with one light.
			local extra = 0
			for station = 2, 3 do
				local counter = plot:FindFirstChild("CheckoutCounter_" .. station)
				if counter then
					local own = 0
					for _, inner in counter:GetDescendants() do
						if inner:IsA("Light") and CollectionService:HasTag(inner, TAG) then
							own += 1
						end
					end
					check(own == 1, string.format("%s holds %d night lights", counter:GetFullName(), own))
					extra += 1
				end
			end
			local level = plot:GetAttribute("HqLevel")
			local stations = if type(level) == "number"
				then ctx.GameConfig.Progression.HQ.tiers[level].checkoutStations
				else 1
			check(
				extra == stations - 1,
				string.format(
					"%s has %d extra checkout counters, HQ level %s expects %d",
					plot.Name,
					extra,
					tostring(level),
					stations - 1
				)
			)
			counterLights += extra
			local visuals = plot:FindFirstChild("ProgressionVisuals")
			local fence = visuals and visuals:FindFirstChild("LotFence")
			if fence and fence:FindFirstChild("StringLights") then
				stringLightPlots += 1
			end
			if visuals and visuals:FindFirstChild("CarPark_DriveL") then
				carParks += 1
				for k = 1, LAMPS_PER_CAR_PARK do
					local lamp = visuals:FindFirstChild("CarPark_Lamp_" .. k)
					check(lamp ~= nil, plot.Name .. " has no CarPark_Lamp_" .. k)
					local own = 0
					for _, inner in (lamp :: Instance):GetDescendants() do
						if inner:IsA("Light") and CollectionService:HasTag(inner, TAG) then
							own += 1
						end
					end
					check(own == 1, string.format("%s holds %d night lights", (lamp :: Instance):GetFullName(), own))
				end
			end
		end
		local parkingLights = LAMPS_PER_CAR_PARK * carParks
		local stringLights = #ctx.GameConfig.StringLights.LitRuns * stringLightPlots -- CM2-VIBE3W
		local expected = LAMP_COUNT
			+ DRESSING_LAMPS
			+ INFRA_LIGHTS
			+ PLOT_LIGHTS
			+ GATE_LIGHTS
			+ parkingLights
			+ stringLights
			+ counterLights
		check(lights == expected, string.format("%d night lights, expected %d", lights, expected))

		local map = world and world:FindFirstChild("Map")
		check(map ~= nil, "ChristmasMarketWorld.Map is missing")
		local lamps = 0
		for _, descendant in (map :: Instance):GetDescendants() do
			local piece = descendant:GetAttribute("MapPiece")
			if descendant:IsA("Model") and type(piece) == "string" and string.match(piece, "^Lamp_%d%d$") then
				lamps += 1
				local group = descendant.Parent
				check(
					group ~= nil and group.Parent == map and (group.Name == "Square" or group.Name == "Street"),
					descendant:GetFullName() .. " is not under Map.Square or Map.Street"
				)
				local own = 0
				for _, inner in descendant:GetDescendants() do
					if inner:IsA("Light") and CollectionService:HasTag(inner, TAG) then
						own += 1
					end
				end
				check(own == 1, string.format("%s holds %d night lights", descendant:GetFullName(), own))
			end
		end
		check(lamps == LAMP_COUNT, string.format("%d lamp models, expected %d", lamps, LAMP_COUNT))

		local dressingLamps = 0
		for _, descendant in (map :: Instance):GetDescendants() do
			local piece = descendant:GetAttribute("MapPiece")
			if descendant:IsA("Model") and type(piece) == "string" and string.match(piece, "^Dress_%d%d_[NS]$") then
				local own = 0
				for _, inner in descendant:GetDescendants() do
					if inner:IsA("Light") and CollectionService:HasTag(inner, TAG) then
						own += 1
					end
				end
				local group = descendant.Parent
				if own == 1 and group ~= nil and group.Parent == map and group.Name == "Dressing" then
					dressingLamps += 1
				else
					check(own == 0, string.format("%s holds %d night lights", descendant:GetFullName(), own))
				end
			end
		end
		check(
			dressingLamps == DRESSING_LAMPS,
			string.format("%d dressing lamps, expected %d", dressingLamps, DRESSING_LAMPS)
		)

		local infraLights = 0
		for _, descendant in (map :: Instance):GetDescendants() do
			local piece = descendant:GetAttribute("MapPiece")
			if descendant:IsA("Model") and type(piece) == "string" and string.match(piece, "^Infra_%d%d") then
				local own = 0
				for _, inner in descendant:GetDescendants() do
					if inner:IsA("Light") and CollectionService:HasTag(inner, TAG) then
						own += 1
					end
				end
				local group = descendant.Parent
				if own == 1 and group ~= nil and group.Parent == map and group.Name == "Infrastructure" then
					infraLights += 1
				else
					check(own == 0, string.format("%s holds %d night lights", descendant:GetFullName(), own))
				end
			end
		end
		check(
			infraLights == INFRA_LIGHTS,
			string.format("%d infrastructure lights, expected %d", infraLights, INFRA_LIGHTS)
		)
		return string.format(
			"%d night lights off on the server, %d lamps and %d dressing lamps with one each, %d infrastructure lights, %d car park lights, %d extra counter lights",
			lights,
			lamps,
			dressingLamps,
			infraLights,
			parkingLights,
			counterLights
		)
	end)
end
