--!strict
return function(t)
	local GameConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameConfig"))
	local Progression = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Progression"))
	local expect = t.expect

	t.test("contains the observed size price rule", function()
		expect.equal(GameConfig.VERSION, 1)
		expect.equal(GameConfig.SizeMultipliers.Small, 0.8)
		expect.equal(GameConfig.SizeMultipliers.Medium, 1)
		expect.equal(GameConfig.SizeMultipliers.Large, 1.3)
	end)

	t.test("marks observed trees and unlocks", function()
		expect.equal(GameConfig.Trees.FrasierFir.evidence, GameConfig.Evidence.Observed)
		expect.equal(GameConfig.Progression.HQ.tiers[2].evidence, GameConfig.Evidence.Observed)
		expect.equal(GameConfig.Employees.Cashier.maxCount, 1)
	end)

	t.test("lists the species in supplier order", function()
		expect.equal(#GameConfig.SpeciesOrder, 21) -- CM2-V2-SPT: was 16, plus the two special trees; CM2-EVENTROBUX: plus 3
		local order = {
			"DouglasFir",
			"FrasierFir",
			"NobleFir",
			"BlueSpruce",
			"BalsamFir",
			"NorwaySpruce",
			"EasternWhitePine",
			"ConcolorFir",
			"SerbianSpruce",
			"NordmannFir",
			"KoreanFir",
			"SpanishFir",
			"GoldenSpruce",
			"BlueIceCypress",
			"WeepingBlueAtlasCedar",
			"GiantNobleFir",
			"FrostcrownFir",
			"HollyberrySpruce",
			"CandlelightFir",
			"StarlightSpruce",
			"SnowberryPine",
		}
		for index, speciesId in ipairs(order) do
			expect.equal(GameConfig.SpeciesOrder[index], speciesId)
		end
		local treeCount = 0
		for _ in pairs(GameConfig.Trees) do
			treeCount += 1
		end
		expect.equal(treeCount, 21) -- CM2-V2-SPT: was 16; CM2-EVENTROBUX: 21
		for _, speciesId in ipairs(GameConfig.SpeciesOrder) do
			expect.truthy(GameConfig.Trees[speciesId])
		end
	end)

	t.test("holds the observed wholesale for every species and size", function()
		local expected = {
			DouglasFir = { Small = 21, Medium = 28, Large = 41 },
			FrasierFir = { Small = 24, Medium = 32, Large = 46 },
			NobleFir = { Small = 28, Medium = 37, Large = 54 },
			BlueSpruce = { Small = 32, Medium = 42, Large = 61 },
		}
		for _, speciesId in ipairs(GameConfig.unlockedSpecies(1)) do
			for _, sizeId in ipairs(GameConfig.SizeIds) do
				expect.equal(GameConfig.wholesaleFor(speciesId, sizeId), expected[speciesId][sizeId])
			end
		end
	end)

	t.test("keeps the FrasierFir ID and shows the Fraser Fir spelling", function()
		expect.equal(GameConfig.Trees.FrasierFir.displayName, "Fraser Fir")
		expect.equal(GameConfig.Trees.DouglasFir.displayName, "Douglas Fir")
		expect.equal((GameConfig.Trees :: any).FraserFir, nil)
	end)

	t.test("marks rarity and evidence of the starter species", function()
		expect.equal(GameConfig.Trees.DouglasFir.rarity, "Common")
		expect.equal(GameConfig.Trees.FrasierFir.rarity, "Uncommon")
		expect.equal(GameConfig.Trees.NobleFir.rarity, "Rare")
		expect.equal(GameConfig.Trees.BlueSpruce.rarity, "Uncommon")
		for _, speciesId in ipairs(GameConfig.unlockedSpecies(1)) do
			expect.equal(GameConfig.Trees[speciesId].evidence, GameConfig.Evidence.Observed)
		end
		for level = 2, 4 do
			for _, speciesId in ipairs(GameConfig.speciesAtHqLevel(level)) do
				expect.equal(GameConfig.Trees[speciesId].evidence, GameConfig.Evidence.Provisional)
			end
		end
	end)

	t.test("gives every species complete integer pricing data", function()
		local function positiveInteger(value: unknown): boolean
			return type(value) == "number" and value == math.floor(value) and value > 0
		end
		for speciesId, tree in pairs(GameConfig.Trees) do
			expect.truthy(positiveInteger(tree.wholesale.Small))
			expect.truthy(positiveInteger(tree.wholesale.Medium))
			expect.truthy(positiveInteger(tree.wholesale.Large))
			expect.truthy(tree.wholesale.Small < tree.wholesale.Medium)
			expect.truthy(tree.wholesale.Medium < tree.wholesale.Large)
			expect.truthy(positiveInteger(GameConfig.typicalMediumFor(speciesId)))
			expect.equal(type(tree.displayName), "string")
			expect.truthy(#tree.displayName > 0)
		end
	end)

	-- CM2-G7: the "typical" price is about 5 x medium wholesale (REFERENCE_GAME_LIVE_TEST §4.3).
	t.test("derives the typical price from wholesale x 5", function()
		local Pricing = GameConfig.Pricing
		expect.equal(Pricing.BenchmarkMultiplier, 5)
		expect.equal(GameConfig.typicalMediumFor("DouglasFir"), 140)
		expect.equal(GameConfig.typicalMediumFor("FrasierFir"), 160)
		expect.equal(GameConfig.typicalMediumFor("NobleFir"), 184)
		expect.equal(GameConfig.typicalMediumFor("BlueSpruce"), 210)
		expect.equal(GameConfig.typicalMediumFor("Pine"), nil)
		expect.equal(GameConfig.typicalMediumFor(5), nil)
		expect.equal(#Pricing.Steps, 4)
		expect.equal(Pricing.Steps[1], -5)
		expect.equal(Pricing.Steps[2], -1)
		expect.equal(Pricing.Steps[3], 1)
		expect.equal(Pricing.Steps[4], 5)
		expect.truthy(Pricing.SentimentPercent.Bargain == 85)
		expect.truthy(Pricing.SentimentPercent.Bargain < Pricing.SentimentPercent.Fair)
		expect.truthy(Pricing.SentimentPercent.Fair == 110)
		expect.truthy(Pricing.SentimentPercent.Fair < Pricing.SentimentPercent.Pricey)
		expect.truthy(Pricing.SentimentPercent.Pricey == 130)
		expect.equal(Pricing.BudgetPercent.Min, 85)
		expect.equal(Pricing.BudgetPercent.Max, 155)
	end)

	-- CM2-G7a: an OBSERVED typical card that differs from the 5 x rule overrides it (Noble 184).
	t.test("takes observed typical prices over the 5x rule", function()
		local Pricing = GameConfig.Pricing
		expect.equal(Pricing.TypicalMediumOverride.NobleFir, 184)
		local keyCount = 0
		for speciesId, value in pairs(Pricing.TypicalMediumOverride) do
			keyCount += 1
			expect.truthy(GameConfig.Trees[speciesId])
			expect.truthy(type(value) == "number" and value == math.floor(value) and value > 0)
		end
		expect.equal(keyCount, 6) -- CM2-V2-SPT: was 1, plus the two special trees; CM2-EVENTROBUX: plus 3
		local expected = {
			140,
			160,
			184,
			210,
			225,
			240,
			255,
			280,
			300,
			320,
			340,
			380,
			440,
			480,
			520,
			580,
			1740,
			1740,
			2090,
			2090,
			2090,
		}
		for index, speciesId in ipairs(GameConfig.SpeciesOrder) do
			expect.equal(GameConfig.typicalMediumFor(speciesId), expected[index])
		end
		expect.equal(GameConfig.Trees.NobleFir.wholesale.Medium * Pricing.BenchmarkMultiplier, 185)
	end)

	-- CM2-G14: stocking spots and the delivery countdown.
	t.test("placement config is consistent", function()
		local Placement = GameConfig.Placement
		for _, sizeId in ipairs(GameConfig.SizeIds) do
			expect.truthy(Placement.FootprintRadius[sizeId] > 0)
		end
		expect.truthy(Placement.Gap.Default >= Placement.Gap.Min and Placement.Gap.Default <= Placement.Gap.Max)
		expect.truthy(Placement.RowMax >= 5)
		expect.equal(GameConfig.DeliverySeconds, 30)
		expect.truthy(#Placement.KeepClear > 0)
		for _, box in ipairs(Placement.KeepClear) do
			expect.equal(type(box.id), "string")
			expect.truthy(box.minX < box.maxX)
			expect.truthy(box.minZ < box.maxZ)
		end
	end)

	-- CM2-LOTLAY: the keep-clear boxes only moved inside the schema 23 footprint (old Parking box), so a
	-- saved layout that was legal before stays legal; this literal is the frozen copy of the 7 old boxes.
	t.test("keep-clear boxes stay inside schema 23", function()
		local frozen = {
			{ minX = -24, maxX = 8, minZ = -16, maxZ = 8 }, -- Stand
			{ minX = 11, maxX = 21, minZ = -18, maxZ = 1 }, -- Checkout
			{ minX = -29, maxX = 17, minZ = 13, maxZ = 27 }, -- Parking
			{ minX = 20, maxX = 39, minZ = 10, maxZ = 16 }, -- Pickup
			{ minX = -31, maxX = -25, minZ = 11, maxZ = 17 }, -- Spawn
			{ minX = 30, maxX = 40, minZ = -26, maxZ = 0 }, -- Bays
			{ minX = 18, maxX = 28, minZ = 21, maxZ = 25 }, -- Sign
		}
		expect.equal(#frozen, 7)
		for _, box in ipairs(GameConfig.Placement.KeepClear) do
			-- CM2-NET1: schema 26 clears the new Netting box (BusinessState.clearNettingBox).
			-- CM2-G9d-b: schema 31 clears Checkout2/3 (BusinessState.clearCheckoutBoxes); their contents
			-- are asserted in "keep-clear checkout stations 2 and 3" (Amendment 1 A4).
			if box.id == "Netting" or box.id == "Checkout2" or box.id == "Checkout3" then
				continue
			end
			local inside = false
			for _, old in ipairs(frozen) do
				if box.minX >= old.minX and box.maxX <= old.maxX and box.minZ >= old.minZ and box.maxZ <= old.maxZ then
					inside = true
				end
			end
			expect.truthy(inside)
		end
	end)

	-- CM2-BROWSE: the browse cap covers every stop's leg timeout and look.
	t.test("browse budget covers its stops", function()
		local Npc = GameConfig.Customers.Npc
		expect.truthy(
			Npc.BrowseMaxSeconds >= Npc.BrowseStopsMax * (Npc.BrowseLegTimeoutSeconds + Npc.BrowsePauseSeconds)
		)
		expect.truthy(1 <= Npc.BrowseStopsMin and Npc.BrowseStopsMin <= Npc.BrowseStopsMax)
	end)

	-- CM2-N1: walking customers fill the parking, and a reservation outlasts the longest walk.
	t.test("NPC budget matches plots and parking", function()
		local Npc = GameConfig.Customers.Npc
		expect.equal(Npc.MaxPerPlot, GameConfig.Progression.Parking.maxSpaces)
		expect.equal(#GameConfig.PersonalPlotIds, 6)
		expect.equal(Npc.MaxPerServer, 6 * 4)
		-- CM2-G9a: with the longest queue patience (HQ 4, 117 s); CM2-BROWSE: held from the browse start.
		local patience = Progression.queuePatienceFor(4)
		expect.truthy(
			Npc.ReservationSeconds
				>= Npc.BrowseMaxSeconds
					+ 2 * Npc.LegTimeoutSeconds
					+ Npc.PickUpSeconds
					+ patience
					+ Npc.CashierCheckoutSeconds
		)
		-- CM2-N2, CM2-BROWSE: the visit cap outlasts the longest regular visit; CM2-TRAFFIC: Arriving lasts
		-- up to CarArriveCapSeconds (431 <= 450).
		expect.truthy(Npc.CarArriveCapSeconds >= Npc.CarArriveSeconds)
		expect.truthy(GameConfig.Traffic.LoadSpawnSeconds > 0) -- CM2-TRAFFIC Amendment 3
		-- CM2-BUS: a passenger leg covers the longest stop-to-gate walk (~315 studs); followers queued
		-- behind a dwelling bus are not stuck.
		expect.truthy(GameConfig.Traffic.Bus.WalkLegSeconds * Npc.WalkSpeed >= 330)
		expect.truthy(GameConfig.Traffic.Bus.DwellSeconds + 3 < GameConfig.Traffic.StuckSeconds)
		expect.truthy(
			Npc.MaxVisitSeconds
				>= Npc.CarArriveCapSeconds
					+ 4 * Npc.LegTimeoutSeconds
					+ Npc.BrowseMaxSeconds
					+ Npc.PickUpSeconds
					+ patience
					+ Npc.CashierCheckoutSeconds
					+ GameConfig.Customers.PickupPatienceSeconds
					+ Npc.WaitAtCarExtraSeconds
		)
		expect.truthy(Npc.LoadSeconds >= 10 and Npc.LoadSeconds <= 120)
		-- Fix round 1: the aisle and queue clear the inflated boxes, and corners keep a margin.
		local stand
		for _, box in ipairs(GameConfig.Placement.KeepClear) do
			if box.id == "Stand" then
				stand = box
			end
		end
		expect.truthy(stand ~= nil)
		expect.truthy(Npc.Path.EntryDepth > stand.maxZ + Npc.Clearance)
		expect.truthy(Npc.Path.QueueSlots[1].z >= Npc.Path.Counter.maxZ + Npc.CounterClearance)
		expect.equal(#Npc.Path.QueueSlots, 4)
		expect.equal(#Npc.Path.EntryX, 4)
		expect.equal(#GameConfig.Placement.CarPark.X, 4)
		expect.truthy(Npc.CornerRadius < Npc.ArriveRadius)
		expect.truthy(Npc.Clearance - Npc.CornerRadius >= 2)
		local function checkRgb(rgb)
			expect.equal(#rgb, 3)
			for _, value in ipairs(rgb) do
				expect.truthy(type(value) == "number" and value == math.floor(value) and value >= 0 and value <= 255)
			end
		end
		for _, listName in ipairs({ "Skin", "Coat", "Pants", "Scarf", "Beanie" }) do
			for _, rgb in ipairs(Npc.Look[listName]) do
				checkRgb(rgb)
			end
		end
		checkRgb(Npc.Look.Boots)
	end)

	-- CM2-R5: main's BindToClose waits SHUTDOWN_WAIT_SECONDS = 25.
	t.test("unload retries fit the fail-closed window and the shutdown budget", function()
		local sum = 0
		for _, delay in ipairs(GameConfig.UnloadRetry.DelaysSeconds) do
			expect.truthy(type(delay) == "number" and delay == math.floor(delay) and delay > 0)
			sum += delay
		end
		expect.equal(sum, 78)
		expect.truthy(sum <= GameConfig.SaveFailClosedSeconds)
		expect.equal(GameConfig.UnloadRetry.ShutdownSeconds, 18)
		expect.truthy(GameConfig.UnloadRetry.ShutdownSeconds + 5 <= 25)
	end)

	-- CM2-G15: star thresholds, reputation per star and the lot sign's keep-clear box.
	t.test("review thresholds and sign spot", function()
		local Reviews = GameConfig.Reviews
		expect.equal(#Reviews.StarMaxSeconds, 4)
		for index = 2, #Reviews.StarMaxSeconds do
			expect.truthy(Reviews.StarMaxSeconds[index] > Reviews.StarMaxSeconds[index - 1])
		end
		expect.equal(#Reviews.ReputationByStars, 5)
		local Placement = GameConfig.Placement
		local sign
		for _, box in ipairs(Placement.KeepClear) do
			if box.id == "Sign" then
				sign = box
			end
		end
		expect.truthy(sign ~= nil)
		expect.truthy(sign.minX >= -Placement.LotHalfWidth and sign.maxX <= Placement.LotHalfWidth)
		expect.truthy(sign.minZ >= -Placement.LotHalfDepth and sign.maxZ <= Placement.LotHalfDepth)
		for _, box in ipairs(Placement.KeepClear) do
			if box ~= sign then
				local overlaps = sign.minX < box.maxX
					and box.minX < sign.maxX
					and sign.minZ < box.maxZ
					and box.minZ < sign.maxZ
				expect.falsy(overlaps)
			end
		end
		expect.truthy(sign.minX <= Reviews.SignX - 4 and sign.maxX >= Reviews.SignX + 4)
		expect.truthy(sign.minZ <= Reviews.SignZ - 0.4 and sign.maxZ >= Reviews.SignZ + 0.4)
	end)

	-- CM2-G15 Amendment 1: the decorative fences stay clear of the lot sign's box.
	t.test("lot sign clears the decorative fences", function()
		local Placement = GameConfig.Placement
		local sign
		for _, box in ipairs(Placement.KeepClear) do
			if box.id == "Sign" then
				sign = box
			end
		end
		expect.truthy(sign ~= nil)
		expect.equal(#Placement.DecorFences, 0) -- CM2-LOTLAY: the fence runs replaced the decorative fence
		for _, fence in ipairs(Placement.DecorFences) do
			expect.truthy(math.abs(fence.x) <= Placement.LotHalfWidth)
			expect.truthy(math.abs(fence.z) <= Placement.LotHalfDepth)
			local closestX = math.clamp(fence.x, sign.minX, sign.maxX)
			local closestZ = math.clamp(fence.z, sign.minZ, sign.maxZ)
			local distance = math.sqrt((fence.x - closestX) ^ 2 + (fence.z - closestZ) ^ 2)
			expect.truthy(distance > Placement.DecorFenceRadius)
		end
	end)

	-- CM2-25/26: visible staff, energy and the break area.
	t.test("staff config is consistent", function()
		local Staff = GameConfig.Staff
		expect.equal(Staff.MaxPerServer, #GameConfig.PersonalPlotIds * Staff.MaxPerPlot)
		expect.equal(Staff.MaxPerPlot, #Staff.Roles)
		expect.truthy(Staff.Energy.TiredAt < Staff.Energy.RestedAt)
		expect.truthy(Staff.Energy.RestedAt <= Staff.Energy.Max)
		expect.equal(Staff.CarrierUserId, 0)
		expect.equal(GameConfig.Customers.WorkerLoadSeconds, nil)
		for _, role in ipairs(Staff.Roles) do
			expect.truthy(GameConfig.Employees[role] ~= nil)
			expect.equal(GameConfig.Employees[role].maxCount, 1)
		end
		expect.equal(GameConfig.Employees.LotManager.hireCost, 1250000)
		expect.equal(GameConfig.Employees.LotManager.requiredHqTier, 4)
		expect.equal(#Staff.BreakArea.Logs, 4) -- CM2-STAFF2: the 5th rest point has no log
		expect.equal(#Staff.BreakArea.RestPoints, #Staff.Roles)
		local function colour(rgb)
			expect.equal(#rgb, 3)
			for _, channel in ipairs(rgb) do
				expect.truthy(channel >= 0 and channel <= 255 and channel == math.floor(channel))
			end
		end
		for key, value in pairs(Staff.Uniform) do
			if key == "Beanie" then
				for _, role in ipairs(Staff.Roles) do
					colour(value[role])
				end
			else
				colour(value)
			end
		end
	end)

	t.test("music config", function()
		local music = GameConfig.Music
		local count = #music.TrackIds
		expect.truthy(count >= 2 and count <= 4)
		local seen = {}
		for _, id in ipairs(music.TrackIds) do
			expect.truthy(type(id) == "number" and id > 0 and id < 2 ^ 53 and id == math.floor(id))
			expect.falsy(seen[id])
			seen[id] = true
		end
		local approved = { 9047801895, 140169923347660, 119871365837884, 1838667168 }
		expect.equal(count, #approved)
		for index, id in ipairs(approved) do
			expect.equal(music.TrackIds[index], id)
		end
		expect.truthy(music.DefaultVolume >= 0 and music.DefaultVolume <= 1)
		expect.truthy(music.TrackVolume > 0 and music.TrackVolume <= 1)
		expect.truthy(music.VolumeStep > 0 and music.VolumeStep <= 1)
		for _, key in { "FadeInSeconds", "FadeOutSeconds", "GapSeconds" } do
			expect.truthy(music[key] >= 0)
		end
		expect.truthy(music.SettingWaitSeconds > 0)
		expect.truthy(music.SendDebounceSeconds > 0)
		expect.truthy(music.SetLimit.limit >= 1 and music.SetLimit.window > 0)
	end)

	-- CM2-RADIO1: the picker order (OWNER DECIDED), labels in en and de, one slot per track.
	t.test("radio choices", function()
		local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
		local Localization = require(Shared:WaitForChild("Localization"))
		local MusicSettings = require(Shared:WaitForChild("MusicSettings"))
		local music = GameConfig.Music
		local order = { 1, 2, 3, 4, 0 }
		expect.equal(#music.RadioChoices, #order)
		for index, choice in ipairs(music.RadioChoices) do
			expect.equal(choice.track, order[index])
			expect.truthy(type(Localization.Strings.en[choice.labelKey]) == "string")
			expect.truthy(type(Localization.Strings.de[choice.labelKey]) == "string")
			expect.truthy(type(choice.icon) == "string" and choice.icon ~= "")
		end
		expect.equal(#music.TrackIds, MusicSettings.RADIO_SLOTS)
		expect.truthy(music.SwitchFadeSeconds > 0)
	end)

	-- CM2-G18S: the agents' pick of 2026-12-03 (docs/AUDIO.md).
	t.test("effects config", function()
		local effects = GameConfig.SoundEffects
		local allowed = { Cash = true, Notice = true, Error = true }
		local approved: { [string]: number } = { Cash = 17208380755, Error = 17208353912, Notice = 17208361335 }
		local tracks = {}
		for _, id in ipairs(GameConfig.Music.TrackIds) do
			tracks[id] = true
		end
		local seen = {}
		for key, id in pairs(effects.SoundIds) do
			expect.truthy(allowed[key])
			expect.truthy(type(id) == "number" and id > 0 and id < 2 ^ 53 and id == math.floor(id))
			expect.falsy(seen[id])
			expect.falsy(tracks[id])
			seen[id] = true
			expect.equal(approved[key], id)
		end
		for key, id in pairs(approved) do
			expect.equal(effects.SoundIds[key], id)
		end
		for _, volume in pairs(effects.Volumes) do
			expect.truthy(volume > 0 and volume <= 1)
		end
		expect.truthy(effects.DefaultVolume >= 0 and effects.DefaultVolume <= 1)
		expect.truthy(effects.MinGapSeconds > 0)
	end)

	-- CM2-V2-SNOW: the particle budget and the quality gate.
	t.test("snow config and rate by quality level", function()
		local snow = GameConfig.Snow
		expect.truthy(snow.Rate * snow.LifetimeMax <= snow.MaxParticles)
		expect.truthy(snow.LifetimeMin <= snow.LifetimeMax)
		expect.truthy(snow.SpeedMin <= snow.SpeedMax)
		expect.equal(GameConfig.snowRate(0), snow.Rate)
		expect.equal(GameConfig.snowRate(3), 0)
		expect.equal(GameConfig.snowRate(4), snow.Rate)
		expect.equal(GameConfig.snowRate(10), snow.Rate)
	end)

	-- CM2-STORM: storm snow rate per quality and its particle budget.
	t.test("storm snow rate and budget", function()
		expect.equal(GameConfig.stormSnowRate(0), 160)
		expect.equal(GameConfig.stormSnowRate(2), 60)
		expect.equal(GameConfig.stormSnowRate(5), 160)
		expect.equal(GameConfig.stormSnowRate(8), 300)
		expect.truthy(GameConfig.Storm.SnowRate * GameConfig.Snow.LifetimeMax <= GameConfig.Storm.MaxParticles)
	end)

	-- CM2-HQFX: particle and light budget, and the quality and distance gate.
	t.test("hq fx particle budget", function()
		local fx = GameConfig.HqFx
		expect.truthy(fx.MaxEmitters * fx.Smoke.Rate * fx.Smoke.LifetimeMax <= fx.MaxParticles)
		expect.truthy(fx.Smoke.LifetimeMin <= fx.Smoke.LifetimeMax)
		expect.truthy(fx.Smoke.SpeedMin <= fx.Smoke.SpeedMax)
		expect.truthy(fx.Light.Range > 0)
		expect.truthy(fx.Light.Brightness > 0)
		expect.truthy(fx.MaxLights <= 6)
	end)

	t.test("hq fx gate by quality and distance", function()
		expect.equal(GameConfig.hqFxOn(0, 10), true)
		expect.equal(GameConfig.hqFxOn(3, 10), false)
		expect.equal(GameConfig.hqFxOn(4, 10), true)
		expect.equal(GameConfig.hqFxOn(10, 200), true)
		expect.equal(GameConfig.hqFxOn(10, 200.5), false)
	end)

	-- CM2-NET1: the netting machine's KeepClear box at every lot level.
	t.test("netting machine keeps the lot clear at every level", function()
		local NpcPath = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("NpcPath"))
		local placement = GameConfig.Placement
		local machine = GameConfig.Netting.Machine
		local npc = GameConfig.Customers.Npc
		local box = nil
		for _, entry in ipairs(placement.KeepClear) do
			if entry.id == "Netting" then
				box = entry
			end
		end
		expect.truthy(box ~= nil)
		local function overlaps(a, b): boolean
			return a.minX < b.maxX and a.maxX > b.minX and a.minZ < b.maxZ and a.maxZ > b.minZ
		end
		for level = 0, GameConfig.Progression.LotExpansion.maxLevel do
			local back = placement.LotHalfDepth + placement.BackDepthPerLevel * level
			expect.truthy(box.minX >= -placement.LotHalfWidth and box.maxX <= placement.LotHalfWidth)
			expect.truthy(box.minZ >= -back and box.maxZ <= placement.LotHalfDepth)
		end
		for _, entry in ipairs(placement.KeepClear) do
			if entry.id ~= "Netting" then
				expect.falsy(overlaps(box, entry))
			end
		end
		for _, tier in ipairs(GameConfig.Progression.HQ.tiers) do
			expect.falsy(overlaps(box, tier.footprint))
		end
		expect.falsy(overlaps(box, npc.Path.Counter))
		for _, slot in ipairs(npc.Path.QueueSlots) do
			local around = {
				minX = slot.x - npc.Clearance,
				maxX = slot.x + npc.Clearance,
				minZ = slot.z - npc.Clearance,
				maxZ = slot.z + npc.Clearance,
			}
			expect.falsy(overlaps(box, around))
		end
		for _, fence in ipairs(NpcPath.gateFences()) do
			expect.falsy(overlaps(box, fence))
		end
		expect.truthy(box.maxX < 43) -- the delivery truck drives at x >= 43
		expect.truthy(box.maxZ < placement.CarPark.Apron.minDepth)
		local half = { x = machine.sizeX / 2, z = machine.sizeZ / 2 }
		expect.truthy(machine.x - half.x >= box.minX and machine.x + half.x <= box.maxX)
		expect.truthy(machine.z - half.z >= box.minZ and machine.z + half.z <= box.maxZ)
		local zone = npc.BrowseNettingZone
		expect.truthy(
			box.minX >= zone.minX and box.maxX <= zone.maxX and box.minZ >= zone.minZ and box.maxZ <= zone.maxZ
		)
		for _, centre in ipairs({ { x = 110, z = -75 }, { x = -110, z = 75 } }) do
			local world = NpcPath.toWorld(centre, { x = machine.x, z = machine.z })
			local back = NpcPath.fromWorld(centre, world.x, world.z)
			expect.truthy(math.abs(back.x - machine.x) < 1e-9 and math.abs(back.z - machine.z) < 1e-9)
		end
	end)

	-- CM2-ONB4: the goal ladder starts with "sell 2 trees" for $150.
	t.test("Goals present", function()
		local first = GameConfig.Goals.Ladder[1]
		expect.equal(first.kind, "SellTrees")
		expect.equal(first.target, 2)
		expect.equal(first.rewardCash, 150)
	end)

	-- CM2-DECO3: decor placement limits and the 16 non-shop footprints; the decor shop is on (R6).
	t.test("decor placement config", function()
		local config = GameConfig.DecorPlacement
		expect.equal(config.MaxPlaced, 40)
		expect.equal(config.YawStep, 45)
		expect.equal(config.Grid, 0.5)
		expect.equal(config.EdgeTolerance, 0.01)
		expect.equal(#config.Footprints, 25) -- CM2-DECORECON-b: 16 + 9 premium decor
		for _, entry in ipairs(config.Footprints) do
			expect.truthy(entry.sizeX > 0 and entry.sizeZ > 0 and entry.height > 0)
		end
		expect.equal(GameConfig.DecorShop.Enabled, true)
	end)

	-- CM2-NET3: the Netter employee (PROVISIONAL, DECISION_LOG 2026-11-30).
	t.test("netter config", function()
		local Staff = GameConfig.Staff
		local netter = GameConfig.Employees.Netter
		expect.equal(netter.hireCost, 1500)
		expect.equal(netter.maxCount, 1)
		expect.equal(netter.requiredHqTier, nil)
		expect.equal(netter.evidence, GameConfig.Evidence.Provisional)
		expect.truthy(Staff.NetterCarrierUserId ~= Staff.CarrierUserId)
		expect.truthy(Staff.NetterCarrierUserId ~= -999999)
		expect.truthy(Staff.NetterCarrierUserId < -8)
		expect.truthy(table.find(Staff.WorkingRoles, "Netter") ~= nil)
		expect.equal(Staff.OptionalRoles.Netter, true)
		local blue = Staff.Uniform.Beanie.Netter
		for _, role in ipairs({ "Cashier", "LotWorker", "LotManager" }) do
			local other = Staff.Uniform.Beanie[role]
			expect.truthy(other[1] ~= blue[1] or other[2] ~= blue[2] or other[3] ~= blue[3])
		end
	end)

	-- CM2-NET4: the electric machine with its racks stays inside KeepClear Netting; the staff stand outside.
	t.test("electric layout keeps clear", function()
		local NpcPath = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("NpcPath"))
		local Staff = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Staff"))
		local netting = GameConfig.Netting
		expect.equal(netting.ElectricCycleSeconds, 5)
		expect.equal(netting.InputCapacity, 5)
		expect.equal(netting.OutputCapacity, 5)
		expect.equal(netting.ElectricSaleBonus, 0.25)
		local machine = netting.ElectricMachine
		expect.equal(machine.id, "ElectricNetter")
		expect.equal(machine.x, 36)
		expect.equal(machine.z, 5)
		expect.equal(machine.cashCost, 10000)
		expect.equal(machine.requiredHqLevel, 2)
		expect.equal(machine.evidence, GameConfig.Evidence.Provisional)
		local box = nil
		for _, entry in ipairs(GameConfig.Placement.KeepClear) do
			if entry.id == "Netting" then
				box = entry
			end
		end
		expect.truthy(box ~= nil)
		local function inside(minX: number, maxX: number, minZ: number, maxZ: number)
			expect.truthy(minX >= box.minX and maxX <= box.maxX and minZ >= box.minZ and maxZ <= box.maxZ)
		end
		-- Machine 4 x 4.8 at (36, 5); racks 8 x 1.8 at z 5 -+ 3.9 (MODEL_INTEGRATION, lot z 0.2..9.8).
		inside(machine.x - 2, machine.x + 2, machine.z - 2.4, machine.z + 2.4)
		for _, offset in ipairs({ -3.9, 3.9 }) do
			inside(machine.x - 4, machine.x + 4, machine.z + offset - 0.9, machine.z + offset + 0.9)
		end
		local staff = GameConfig.Staff
		local points = { staff.InputRackApproach, staff.OutputRackApproach }
		for space = 1, 4 do
			table.insert(points, Staff.pickupApproach(space))
		end
		for _, point in ipairs(points) do
			for _, obstacle in ipairs(NpcPath.obstacles()) do
				local blocked = point.x > obstacle.minX
					and point.x < obstacle.maxX
					and point.z > obstacle.minZ
					and point.z < obstacle.maxZ
				expect.falsy(blocked)
			end
		end
	end)

	-- CM2-COCOA1: the vending machine (Price, BuyChance, CupPrice, ArrivalBoost PROVISIONAL).
	t.test("cocoa machine config", function()
		local EventConfig =
			require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("EventConfig"))
		local config = GameConfig.CocoaMachine
		expect.equal(config.Enabled, true)
		expect.equal(config.Id, "CocoaMachine")
		expect.equal(config.Price, 2500)
		expect.equal(config.BuyChance, 0.25)
		expect.equal(config.CupPrice, 25)
		expect.equal(config.ArrivalBoost, 0.10)
		expect.equal(config.sizeX, 4)
		expect.equal(config.sizeZ, 6)
		expect.equal(config.height, 7)
		expect.equal(config.StandOffset, 1.5)
		expect.equal(config.FaceOffset, 1.0)
		expect.equal(config.CupSeconds, 4)
		for _, item in ipairs(GameConfig.DecorShop.Items) do
			expect.truthy(item.id ~= config.Id)
		end
		expect.equal(table.find(GameConfig.Advent.DecorItems, config.Id), nil)
		for _, event in ipairs(EventConfig.Events) do
			for _, item in ipairs(event.items) do
				for _, decor in ipairs(item.decor) do
					expect.truthy(decor.id ~= config.Id)
				end
			end
		end
	end)

	-- CM2-G9d: the HQ 2 species (D1, D3).
	t.test("HQ 2 species follow the 5x rule", function()
		local expected = {
			BalsamFir = { Small = 34, Medium = 45, Large = 66 },
			NorwaySpruce = { Small = 36, Medium = 48, Large = 70 },
			EasternWhitePine = { Small = 38, Medium = 51, Large = 74 },
			ConcolorFir = { Small = 42, Medium = 56, Large = 81 },
		}
		for speciesId, sizes in pairs(expected) do
			local tree: any = GameConfig.Trees[speciesId]
			expect.equal(tree.requiredHqLevel, 2, speciesId)
			for _, sizeId in ipairs(GameConfig.SizeIds) do
				expect.equal(GameConfig.wholesaleFor(speciesId, sizeId), (sizes :: any)[sizeId], speciesId)
			end
			expect.equal(GameConfig.typicalMediumFor(speciesId), 5 * sizes.Medium, speciesId)
		end
		for _, speciesId in ipairs({ "DouglasFir", "FrasierFir", "NobleFir", "BlueSpruce" }) do
			local tree: any = GameConfig.Trees[speciesId]
			expect.equal(tree.requiredHqLevel, 1, speciesId)
		end
	end)

	t.test("species gate helpers", function()
		local starters = { "DouglasFir", "FrasierFir", "NobleFir", "BlueSpruce" }
		local newSpecies = { "BalsamFir", "NorwaySpruce", "EasternWhitePine", "ConcolorFir" }
		local one = GameConfig.unlockedSpecies(1)
		expect.equal(#one, 4)
		for index, speciesId in ipairs(starters) do
			expect.equal(one[index], speciesId)
		end
		local two = GameConfig.unlockedSpecies(2)
		expect.equal(#two, 8)
		for index = 1, 8 do
			expect.equal(two[index], GameConfig.SpeciesOrder[index])
		end
		local atTwo = GameConfig.speciesAtHqLevel(2)
		expect.equal(#atTwo, 4)
		for index, speciesId in ipairs(newSpecies) do
			expect.equal(atTwo[index], speciesId)
		end
		expect.falsy(GameConfig.speciesUnlocked("BalsamFir", 1))
		expect.truthy(GameConfig.speciesUnlocked("BalsamFir", 2))
		expect.falsy(GameConfig.speciesUnlocked("UnknownFir", 4))
	end)

	-- CM2-G9d-c: the HQ 3 species (E1-E3).
	t.test("HQ 3 species follow the 5x rule", function()
		local expected = {
			SerbianSpruce = { Small = 45, Medium = 60, Large = 88, rarity = "Common" },
			NordmannFir = { Small = 48, Medium = 64, Large = 93, rarity = "Uncommon" },
			KoreanFir = { Small = 51, Medium = 68, Large = 99, rarity = "Uncommon" },
			SpanishFir = { Small = 57, Medium = 76, Large = 111, rarity = "Rare" },
		}
		for speciesId, sizes in pairs(expected) do
			local tree: any = GameConfig.Trees[speciesId]
			expect.equal(tree.requiredHqLevel, 3, speciesId)
			expect.equal(tree.rarity, sizes.rarity, speciesId)
			for _, sizeId in ipairs(GameConfig.SizeIds) do
				expect.equal(GameConfig.wholesaleFor(speciesId, sizeId), (sizes :: any)[sizeId], speciesId)
			end
			expect.equal(GameConfig.typicalMediumFor(speciesId), 5 * sizes.Medium, speciesId)
		end
		expect.equal(GameConfig.speciesShortName("SerbianSpruce"), "Serb. Spruce")
		expect.equal(GameConfig.speciesShortName("NordmannFir"), "Nordmann Fir")
		local atThree = GameConfig.speciesAtHqLevel(3)
		expect.equal(#atThree, 4)
		for index, speciesId in ipairs({ "SerbianSpruce", "NordmannFir", "KoreanFir", "SpanishFir" }) do
			expect.equal(atThree[index], speciesId)
		end
	end)

	-- CM2-G9d-c: the HQ 4 species (E1-E3).
	t.test("HQ 4 species follow the 5x rule", function()
		local expected = {
			GoldenSpruce = { Small = 66, Medium = 88, Large = 128, rarity = "Uncommon" },
			BlueIceCypress = { Small = 72, Medium = 96, Large = 140, rarity = "Rare" },
			WeepingBlueAtlasCedar = { Small = 78, Medium = 104, Large = 152, rarity = "Rare" },
			GiantNobleFir = { Small = 87, Medium = 116, Large = 169, rarity = "Rare" },
		}
		for speciesId, sizes in pairs(expected) do
			local tree: any = GameConfig.Trees[speciesId]
			expect.equal(tree.requiredHqLevel, 4, speciesId)
			expect.equal(tree.rarity, sizes.rarity, speciesId)
			for _, sizeId in ipairs(GameConfig.SizeIds) do
				expect.equal(GameConfig.wholesaleFor(speciesId, sizeId), (sizes :: any)[sizeId], speciesId)
			end
			expect.equal(GameConfig.typicalMediumFor(speciesId), 5 * sizes.Medium, speciesId)
		end
		expect.equal(GameConfig.speciesShortName("BlueIceCypress"), "Ice Cypress")
		expect.equal(GameConfig.speciesShortName("WeepingBlueAtlasCedar"), "Atlas Cedar")
		expect.equal(GameConfig.speciesShortName("GiantNobleFir"), "Giant Noble")
		expect.equal(GameConfig.speciesShortName("GoldenSpruce"), "Golden Spruce")
		local atFour = GameConfig.speciesAtHqLevel(4)
		expect.equal(#atFour, 4)
		for index, speciesId in ipairs({ "GoldenSpruce", "BlueIceCypress", "WeepingBlueAtlasCedar", "GiantNobleFir" }) do
			expect.equal(atFour[index], speciesId)
		end
	end)

	-- CM2-G9d-b (D3): the keep-clear boxes of checkout stations 2 and 3 hold their counter and queue
	-- slots with CounterClearance and overlap none of Gate, Sign, Pickup, Stand.
	t.test("keep-clear checkout stations 2 and 3", function()
		local Npc = GameConfig.Customers.Npc
		local margin = Npc.CounterClearance
		local byId = {}
		for _, box in ipairs(GameConfig.Placement.KeepClear) do
			byId[box.id] = box
		end
		local function holds(box, minX: number, maxX: number, minZ: number, maxZ: number)
			expect.truthy(box.minX <= minX and box.maxX >= maxX and box.minZ <= minZ and box.maxZ >= maxZ)
		end
		for station = 2, 3 do
			local box = byId["Checkout" .. station]
			expect.truthy(box ~= nil)
			local extra = Npc.Path.ExtraStations[station]
			-- Amendment 1 (A4): the box holds its counter body and every queue slot.
			holds(box, extra.Counter.minX, extra.Counter.maxX, extra.Counter.minZ, extra.Counter.maxZ)
			for _, slot in ipairs(extra.QueueSlots) do
				holds(box, slot.x, slot.x, slot.z, slot.z)
			end
			local counter = extra.Counter
			holds(box, counter.minX - margin, counter.maxX + margin, counter.minZ - margin, counter.maxZ + margin)
			expect.equal(#extra.QueueSlots, #Npc.Path.QueueSlots)
			for _, slot in ipairs(extra.QueueSlots) do
				holds(box, slot.x - margin, slot.x + margin, slot.z - margin, slot.z + margin)
			end
			for _, otherId in ipairs({ "Gate", "Sign", "Pickup", "Stand" }) do
				local other = byId[otherId]
				local overlaps = box.minX < other.maxX
					and other.minX < box.maxX
					and box.minZ < other.maxZ
					and other.minZ < box.maxZ
				expect.falsy(overlaps)
			end
		end
	end)

	-- CM2-V2-SPT: the Robux special trees (R1-R5).
	t.test("special trees are configured", function()
		local count = #GameConfig.SpeciesOrder
		expect.equal(count, 21) -- CM2-EVENTROBUX: the last five are the Robux specials
		expect.equal(GameConfig.SpeciesOrder[count - 4], "FrostcrownFir")
		expect.equal(GameConfig.SpeciesOrder[count - 3], "HollyberrySpruce")
		expect.equal(GameConfig.SpeciesOrder[count - 2], "CandlelightFir")
		expect.equal(GameConfig.SpeciesOrder[count - 1], "StarlightSpruce")
		expect.equal(GameConfig.SpeciesOrder[count], "SnowberryPine")
		for _, speciesId in ipairs({ "FrostcrownFir", "HollyberrySpruce" }) do
			local tree = GameConfig.Trees[speciesId] :: any
			expect.equal(tree.special, true)
			expect.equal(tree.rarity, "Special")
			expect.equal(tree.requiredHqLevel, 1)
			expect.equal(tree.evidence, GameConfig.Evidence.Provisional)
			expect.equal(tree.wholesale.Small, 60)
			expect.equal(tree.wholesale.Medium, 80)
			expect.equal(tree.wholesale.Large, 115)
			expect.equal(GameConfig.typicalMediumFor(speciesId), 1740)
			expect.truthy(GameConfig.isSpecial(speciesId))
		end
		expect.equal(GameConfig.Trees.FrostcrownFir.displayName, "Frostcrown Fir")
		expect.equal(GameConfig.Trees.HollyberrySpruce.displayName, "Hollyberry Spruce")
		expect.equal(GameConfig.speciesShortName("HollyberrySpruce"), "Hollyberry")
		expect.equal(GameConfig.speciesShortName("FrostcrownFir"), "Frostcrown Fir")
		expect.falsy(GameConfig.isSpecial("DouglasFir"))
		expect.falsy(GameConfig.isSpecial("Nope"))
		expect.falsy(GameConfig.isSpecial(5))
		expect.equal(GameConfig.SpecialTrees.Interest, 1)
	end)

	t.test("special trees need the unlock set", function()
		local set = { FrostcrownFir = true }
		expect.falsy(GameConfig.speciesUnlocked("FrostcrownFir", 4))
		expect.falsy(GameConfig.speciesUnlocked("FrostcrownFir", 4, {}))
		expect.truthy(GameConfig.speciesUnlocked("FrostcrownFir", 4, set))
		expect.truthy(GameConfig.speciesUnlocked("FrostcrownFir", 1, set))
		expect.falsy(GameConfig.speciesUnlocked("HollyberrySpruce", 4, set))
		expect.falsy(GameConfig.speciesUnlocked("Nope", 4, set))
		local unlocked = GameConfig.unlockedSpecies(1, set)
		expect.equal(#unlocked, 5)
		for index, speciesId in ipairs({ "DouglasFir", "FrasierFir", "NobleFir", "BlueSpruce", "FrostcrownFir" }) do
			expect.equal(unlocked[index], speciesId)
		end
		for level = 1, 4 do
			for _, speciesId in ipairs(GameConfig.speciesAtHqLevel(level)) do
				expect.falsy(GameConfig.isSpecial(speciesId))
			end
		end
		local fromList = GameConfig.specialSet({ "FrostcrownFir", "DouglasFir", 3 })
		local keys = 0
		for _ in pairs(fromList) do
			keys += 1
		end
		expect.equal(keys, 1)
		expect.equal(fromList.FrostcrownFir, true)
		expect.equal(next(GameConfig.specialSet(nil)), nil)
		expect.equal(next(GameConfig.specialSet("FrostcrownFir")), nil)
	end)

	-- CM2-EVENTROBUX E1, E3: the event trees are three more Robux specials.
	t.test("event trees are configured", function()
		local count = #GameConfig.SpeciesOrder
		expect.equal(count, 21)
		local events = { "CandlelightFir", "StarlightSpruce", "SnowberryPine" }
		for index, speciesId in ipairs(events) do
			expect.equal(GameConfig.SpeciesOrder[count - 3 + index], speciesId)
			local tree = GameConfig.Trees[speciesId] :: any
			expect.equal(tree.special, true)
			expect.equal(tree.rarity, "Special")
			expect.equal(tree.requiredHqLevel, 1)
			expect.equal(tree.evidence, GameConfig.Evidence.Provisional)
			expect.equal(tree.wholesale.Small, 70)
			expect.equal(tree.wholesale.Medium, 95)
			expect.equal(tree.wholesale.Large, 135)
			expect.equal(GameConfig.typicalMediumFor(speciesId), 2090)
			expect.truthy(GameConfig.isSpecial(speciesId))
		end
		expect.equal(GameConfig.Trees.CandlelightFir.displayName, "Candlelight Fir")
		expect.equal(GameConfig.Trees.StarlightSpruce.displayName, "Starlight Spruce")
		expect.equal(GameConfig.Trees.SnowberryPine.displayName, "Snowberry Pine")
		expect.equal(GameConfig.speciesShortName("CandlelightFir"), "Candlelight")
		expect.equal(GameConfig.speciesShortName("StarlightSpruce"), "Starlight")
		expect.equal(GameConfig.speciesShortName("SnowberryPine"), "Snowberry Pine")
		local unlocked = GameConfig.unlockedSpecies(4, {})
		for _, speciesId in ipairs(events) do
			expect.equal(table.find(unlocked, speciesId), nil)
		end
	end)
end
