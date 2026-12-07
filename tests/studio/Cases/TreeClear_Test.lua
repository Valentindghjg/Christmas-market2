--!strict
-- CM2-HOTFIX5 (docs/plans/CM2-HOTFIX5.md): trees test decor by the art's Collider_Body footprint
-- (DecorPlacement.TreeClear) and the canopy radius (Placement.CanopyRadius); only loosens.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
	local DecorPlacement = require(Shared:WaitForChild("DecorPlacement"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Stocking = require(Shared:WaitForChild("Stocking"))
	local expect = t.expect

	-- Collider_Body X x Z and its offset per id, measured from assets/art/source/Decor/*/build.py.
	local MEASURED: { [string]: { number } } = {
		MarketGiftPile = { 3.6, 3.4, 0, 0 },
		MarketSnowyBench = { 6.0, 1.8, 0, 0.05 },
		MarketFirewoodStack = { 4.4, 1.6, 0, 0 },
		MarketSkateSign = { 2.8, 1.8, 0, 0 },
		MarketSantaMailbox = { 2.0, 1.6, 0, 0 },
		MarketLanternRow = { 9.4, 1.4, 0, 0.1 },
		MarketLightArch = { 9.6, 1.4, 0, 0 },
		MarketCarouselHorse = { 3.8, 4.8, 0, 0.2 },
		MarketChristmasPyramid = { 5.6, 5.6, 0, 0 },
		WinterSnowLantern = { 3.4, 3.4, 0, 0 },
		WinterIceSculpture = { 2.6, 2.6, 0, 0 },
		WinterCountdownClock = { 2.4, 2.4, 0, 0 },
		WinterSnowCastle = { 7.4, 7.4, 0, 0 },
		AdventWreath = { 2.8, 1.6, 0, 0 },
		AdventStarLantern = { 2.8, 2.0, 0.05, 0 },
		AdventCandyLamp = { 2.0, 0.9, 0.1, 0 },
		AdventSnowman = { 2.0, 1.9, 0, 0.05 },
		AdventGingerbreadHut = { 4.0, 3.6, 0, 0 },
		AdventReindeerSleigh = { 2.6, 9.4, 0, 0.12 },
		CandleArch = { 5.6, 1.2, 0, 0 },
		CandleLanternPost = { 1.2, 1.2, 0, 0 },
		CandleWreathStand = { 2.2, 2.2, 0, 0 },
		CandleMiniFir = { 2.4, 2.4, 0, 0 },
		CandleStarSled = { 2.4, 4.5, 0, 0.15 },
		FrostSnowflakeArch = { 5.6, 1.2, 0, 0 },
		FrostIceLantern = { 1.3, 1.3, 0, 0 },
		FrostIgloo = { 4.0, 4.4, 0, 0.2 },
		FrostPolarBear = { 2.6, 4.8, 0, 0.1 },
		FrostCrystalFir = { 2.6, 2.6, 0, 0 },
		DecorLanternBoardwalk = { 9.8, 2.8, 0, 0 },
		DecorFarmTruck = { 5.4, 11.4, 0, 0 },
		DecorSnowGlobe = { 4.6, 4.6, 0, 0 },
		DecorWorkshopElf = { 3.8, 3.8, 0, 0 },
		DecorToyTrain = { 5.6, 11.6, 0, 0 },
		DecorSnowMaker = { 3.6, 3.6, 0, 0 },
		DecorFatherChristmas = { 3.8, 3.8, 0, 0 },
		DecorPhotoCorner = { 9.6, 5.6, 0, 0 },
		DecorVillageExpress = { 5.0, 17.6, 0, 0 },
		CocoaMachine = { 3.6, 2.6, 0, 1.6 },
	}

	local CX, CZ = 0, -50
	local YAWS = { 0, 45, 90, 135 }
	local SIZES = { "Small", "Medium", "Large" }
	local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
	local MAX_LEVEL = GameConfig.Progression.LotExpansion.maxLevel

	local function fixture(id: string, yaw: number): (Stocking.LayoutInput, Stocking.Box)
		local box = DecorFootprint.box(id, CX, CZ, yaw)
		assert(box ~= nil, "no box for " .. id)
		return { lotExpansion = MAX_LEVEL, trees = {}, decor = { box } }, box
	end

	-- The half extent of the placed base along x and z (diagonal: (hx + hz) * sqrt(1/2) both).
	local function extents(box: Stocking.Box): (number, number)
		local base = box.base
		assert(base ~= nil, "box without a base")
		if base.diagonal then
			local half = (base.hx + base.hz) * math.sqrt(0.5)
			return half, half
		end
		return base.hx, base.hz
	end

	-- The tree spot `offset` beyond the base edge on `side` ({sx, sz}).
	local function sideSpot(box: Stocking.Box, side: { number }, offset: number): (number, number)
		local ex, ez = extents(box)
		return CX + side[1] * (ex + offset), CZ + side[2] * (ez + offset)
	end

	local function decorCheck(id: string, yaw: number, x: number, z: number, sizeId: string): (boolean, string?)
		local input: Stocking.LayoutInput = { lotExpansion = MAX_LEVEL, trees = { { x = x, z = z, sizeId = sizeId } } }
		return DecorPlacement.check(input, id, CX, CZ, yaw)
	end

	t.test("TreeClear covers every decor id", function()
		for _, id in ipairs(DecorFootprint.ids()) do
			local clear = GameConfig.DecorPlacement.TreeClear[id]
			assert(clear ~= nil, "no TreeClear for " .. id)
			local measured = MEASURED[id]
			assert(measured ~= nil, "no MEASURED for " .. id)
			local size = DecorFootprint.size(id) :: DecorFootprint.Size
			expect.truthy(clear.x <= size.sizeX)
			expect.truthy(clear.z <= size.sizeZ)
			local wantX = measured[1] + 2 * math.abs(measured[3])
			local wantZ = measured[2] + 2 * math.abs(measured[4])
			assert(wantX - 0.001 <= clear.x and clear.x <= wantX + 0.1, id .. " TreeClear x " .. clear.x)
			assert(wantZ - 0.001 <= clear.z and clear.z <= wantZ + 0.1, id .. " TreeClear z " .. clear.z)
		end
	end)

	t.test("canopy radius within the spacing circle", function()
		local canopy = GameConfig.Placement.CanopyRadius
		for _, sizeId in ipairs(SIZES) do
			expect.truthy(canopy[sizeId] <= GameConfig.Placement.FootprintRadius[sizeId])
			expect.equal(Stocking.canopyRadius(sizeId), canopy[sizeId])
		end
		expect.equal(canopy.Small, 1.9)
		expect.equal(canopy.Medium, 2.5)
		expect.equal(canopy.Large, 3.3)
	end)

	t.test("tree beside every decor fits", function()
		for _, id in ipairs(DecorFootprint.ids()) do
			for _, yaw in ipairs(YAWS) do
				local input, box = fixture(id, yaw)
				for _, sizeId in ipairs(SIZES) do
					for _, side in ipairs(SIDES) do
						local x, z = sideSpot(box, side, Stocking.canopyRadius(sizeId) + 0.05)
						local ok, code = Stocking.check(input, x, z, sizeId)
						assert(
							ok,
							string.format("%s yaw %d %s at (%.2f, %.2f): %s", id, yaw, sizeId, x, z, tostring(code))
						)
						local placeOk, placeCode = decorCheck(id, yaw, x, z, sizeId)
						assert(
							placeOk,
							string.format(
								"%s yaw %d beside %s at (%.2f, %.2f): %s",
								id,
								yaw,
								sizeId,
								x,
								z,
								tostring(placeCode)
							)
						)
					end
				end
			end
		end
	end)

	t.test("overlap is still rejected", function()
		for _, id in ipairs(DecorFootprint.ids()) do
			for _, yaw in ipairs(YAWS) do
				local input, box = fixture(id, yaw)
				for _, sizeId in ipairs(SIZES) do
					local ok, code = Stocking.check(input, CX, CZ, sizeId)
					assert(
						not ok and code == "TooClose",
						string.format("%s yaw %d %s centre: %s", id, yaw, sizeId, tostring(code))
					)
					local placeOk, placeCode = decorCheck(id, yaw, CX, CZ, sizeId)
					assert(
						not placeOk and placeCode == "TooClose",
						string.format("%s yaw %d on %s: %s", id, yaw, sizeId, tostring(placeCode))
					)
					if yaw == 0 or yaw == 90 then
						for _, side in ipairs(SIDES) do
							local x, z = sideSpot(box, side, Stocking.canopyRadius(sizeId) - 0.05)
							local sideOk, sideCode = Stocking.check(input, x, z, sizeId)
							assert(
								not sideOk and sideCode == "TooClose",
								string.format(
									"%s yaw %d %s at (%.2f, %.2f): %s",
									id,
									yaw,
									sizeId,
									x,
									z,
									tostring(sideCode)
								)
							)
							local besideOk, besideCode = decorCheck(id, yaw, x, z, sizeId)
							assert(
								not besideOk and besideCode == "TooClose",
								string.format(
									"%s yaw %d beside %s at (%.2f, %.2f): %s",
									id,
									yaw,
									sizeId,
									x,
									z,
									tostring(besideCode)
								)
							)
						end
					end
				end
			end
		end
	end)

	t.test("tree clearance only loosens", function()
		for _, id in ipairs(DecorFootprint.ids()) do
			for _, yaw in ipairs(YAWS) do
				local _, box = fixture(id, yaw)
				for _, sizeId in ipairs(SIZES) do
					local r = Stocking.radius(sizeId)
					for dx = -14, 14 do
						for dz = -14, 14 do
							local x, z = CX + dx, CZ + dz
							if Stocking.treeHitsDecor(x, z, sizeId, box) and not Stocking.hitsBox(x, z, r, box) then
								error(
									string.format(
										"%s yaw %d %s at (%d, %d): new rule rejects, old allowed",
										id,
										yaw,
										sizeId,
										dx,
										dz
									)
								)
							end
						end
					end
				end
			end
		end
	end)

	t.test("a Large tree sits closer than before", function()
		local large = GameConfig.Placement.FootprintRadius.Large
		for _, id in ipairs(DecorFootprint.ids()) do
			local input = fixture(id, 0)
			local size = DecorFootprint.size(id) :: DecorFootprint.Size
			local x = CX + size.sizeX / 2 + large - 0.1
			local ok, code = Stocking.check(input, x, CZ, "Large")
			assert(ok, string.format("%s Large at x %.2f: %s", id, x, tostring(code)))
		end
	end)
end
