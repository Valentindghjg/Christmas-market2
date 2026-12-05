--!strict
-- Original palette for Blender-made art (CM2-AP; PROVISIONAL). Blender objects are named
-- <PartName>__<PaletteKey>; the pipeline paints MeshParts from this table, so models need
-- no textures. Pure data: usable from Lune tools and the game. Add keys freely; never
-- change an existing value without a DECISION_LOG entry.
export type PaletteEntry = { rgb: { number }, material: string }

local ArtPalette: { [string]: PaletteEntry } = {
	NeedleGreen = { rgb = { 46, 107, 69 }, material = "SmoothPlastic" },
	NeedleGreenShade = { rgb = { 28, 74, 50 }, material = "SmoothPlastic" },
	NeedleFrost = { rgb = { 196, 222, 214 }, material = "SmoothPlastic" },
	-- Tree species needles (CM2-12, PROVISIONAL)
	NeedleDeep = { rgb = { 30, 84, 66 }, material = "SmoothPlastic" },
	NeedleDeepShade = { rgb = { 18, 58, 46 }, material = "SmoothPlastic" },
	NeedleSage = { rgb = { 72, 120, 100 }, material = "SmoothPlastic" },
	NeedleSageShade = { rgb = { 48, 88, 74 }, material = "SmoothPlastic" },
	NeedleBlue = { rgb = { 88, 128, 146 }, material = "SmoothPlastic" },
	NeedleBlueShade = { rgb = { 58, 92, 112 }, material = "SmoothPlastic" },
	NeedleSilver = { rgb = { 150, 190, 186 }, material = "SmoothPlastic" },
	NeedleSilverShade = { rgb = { 104, 146, 146 }, material = "SmoothPlastic" },
	BarkBrown = { rgb = { 110, 72, 45 }, material = "SmoothPlastic" },
	BarkBrownShade = { rgb = { 78, 50, 32 }, material = "SmoothPlastic" },
	WoodWarm = { rgb = { 168, 112, 66 }, material = "SmoothPlastic" },
	WoodWarmShade = { rgb = { 122, 78, 44 }, material = "SmoothPlastic" },
	RoofRed = { rgb = { 170, 46, 46 }, material = "SmoothPlastic" },
	RoofRedShade = { rgb = { 122, 32, 36 }, material = "SmoothPlastic" },
	SnowWhite = { rgb = { 240, 244, 248 }, material = "SmoothPlastic" },
	SnowShade = { rgb = { 206, 218, 230 }, material = "SmoothPlastic" },
	StoneGray = { rgb = { 132, 138, 146 }, material = "SmoothPlastic" },
	StoneGrayShade = { rgb = { 96, 102, 112 }, material = "SmoothPlastic" },
	MetalDark = { rgb = { 52, 58, 64 }, material = "SmoothPlastic" },
	FabricCream = { rgb = { 232, 220, 196 }, material = "SmoothPlastic" },
	-- HQ tiers (CM2-13a, PROVISIONAL)
	FabricCreamShade = { rgb = { 200, 186, 160 }, material = "SmoothPlastic" },
	RoofGreen = { rgb = { 58, 104, 88 }, material = "SmoothPlastic" },
	RoofGreenShade = { rgb = { 40, 76, 64 }, material = "SmoothPlastic" },
	RoofSlate = { rgb = { 86, 94, 108 }, material = "SmoothPlastic" },
	RoofSlateShade = { rgb = { 62, 68, 82 }, material = "SmoothPlastic" },
	GoldAccent = { rgb = { 214, 170, 72 }, material = "SmoothPlastic" },
	LightWarm = { rgb = { 255, 214, 140 }, material = "Neon" },
	-- Vehicles (CM2-14, PROVISIONAL)
	CarPaint = { rgb = { 176, 52, 48 }, material = "SmoothPlastic" },
	GlassBlue = { rgb = { 150, 186, 204 }, material = "SmoothPlastic" },
	TruckGreen = { rgb = { 66, 124, 72 }, material = "SmoothPlastic" },
	TruckGreenShade = { rgb = { 44, 90, 52 }, material = "SmoothPlastic" },
	-- Map (CM2-10c, PROVISIONAL)
	MountainRock = { rgb = { 116, 126, 140 }, material = "SmoothPlastic" },
	MountainRockShade = { rgb = { 86, 96, 112 }, material = "SmoothPlastic" },
	-- Lot ground (CM2-VIBE2, PROVISIONAL)
	LotStraw = { rgb = { 206, 172, 116 }, material = "Sand" },
	-- Greenery (CM2-VIBE3, PROVISIONAL)
	BushGreen = { rgb = { 70, 138, 64 }, material = "SmoothPlastic" },
	BushGreenShade = { rgb = { 44, 98, 48 }, material = "SmoothPlastic" },
	GrassDry = { rgb = { 156, 150, 86 }, material = "SmoothPlastic" },
	-- String lights (CM2-VIBE3W, PROVISIONAL)
	BulbWarm = { rgb = { 255, 214, 140 }, material = "SmoothPlastic" },
	BulbAmber = { rgb = { 255, 166, 64 }, material = "SmoothPlastic" },
	BulbRed = { rgb = { 226, 64, 56 }, material = "SmoothPlastic" },
	BulbGreen = { rgb = { 92, 196, 110 }, material = "SmoothPlastic" },
	-- Lush trees (CM2-VIBE5, PROVISIONAL)
	ForestNeedle = { rgb = { 38, 122, 62 }, material = "SmoothPlastic" },
	ForestNeedleShade = { rgb = { 24, 88, 48 }, material = "SmoothPlastic" },
	NeedleLushDeep = { rgb = { 30, 110, 76 }, material = "SmoothPlastic" },
	NeedleLushDeepShade = { rgb = { 18, 76, 54 }, material = "SmoothPlastic" },
	NeedleLushGreen = { rgb = { 46, 136, 72 }, material = "SmoothPlastic" },
	NeedleLushGreenShade = { rgb = { 28, 96, 54 }, material = "SmoothPlastic" },
	NeedleLushSage = { rgb = { 80, 142, 106 }, material = "SmoothPlastic" },
	NeedleLushSageShade = { rgb = { 52, 104, 78 }, material = "SmoothPlastic" },
	NeedleLushBlue = { rgb = { 84, 136, 160 }, material = "SmoothPlastic" },
	NeedleLushBlueShade = { rgb = { 54, 98, 124 }, material = "SmoothPlastic" },
	NeedleLushSilver = { rgb = { 150, 200, 192 }, material = "SmoothPlastic" },
	NeedleLushSilverShade = { rgb = { 100, 152, 150 }, material = "SmoothPlastic" },
	NeedleLushHolly = { rgb = { 26, 114, 62 }, material = "SmoothPlastic" },
	NeedleLushHollyShade = { rgb = { 16, 80, 44 }, material = "SmoothPlastic" },
	-- CM2-G9d: HQ 2 sale species (Balsam, Norway, Pine, Concolor), each with its Shade core
	NeedleLushBalsam = { rgb = { 34, 100, 62 }, material = "SmoothPlastic" },
	NeedleLushBalsamShade = { rgb = { 20, 70, 44 }, material = "SmoothPlastic" },
	NeedleLushNorway = { rgb = { 40, 118, 58 }, material = "SmoothPlastic" },
	NeedleLushNorwayShade = { rgb = { 24, 84, 42 }, material = "SmoothPlastic" },
	NeedleLushPine = { rgb = { 70, 130, 84 }, material = "SmoothPlastic" },
	NeedleLushPineShade = { rgb = { 46, 96, 60 }, material = "SmoothPlastic" },
	NeedleLushConcolor = { rgb = { 120, 160, 150 }, material = "SmoothPlastic" },
	NeedleLushConcolorShade = { rgb = { 84, 122, 116 }, material = "SmoothPlastic" },
	-- CM2-G9d-c: HQ 3/4 sale species, each with its Shade core; ConeViolet for the Korean Fir cones
	NeedleLushSerbian = { rgb = { 36, 104, 74 }, material = "SmoothPlastic" },
	NeedleLushSerbianShade = { rgb = { 22, 72, 52 }, material = "SmoothPlastic" },
	NeedleLushNordmann = { rgb = { 22, 108, 60 }, material = "SmoothPlastic" },
	NeedleLushNordmannShade = { rgb = { 12, 74, 40 }, material = "SmoothPlastic" },
	NeedleLushKorean = { rgb = { 44, 112, 80 }, material = "SmoothPlastic" },
	NeedleLushKoreanShade = { rgb = { 28, 80, 58 }, material = "SmoothPlastic" },
	NeedleLushPinsapo = { rgb = { 74, 124, 116 }, material = "SmoothPlastic" },
	NeedleLushPinsapoShade = { rgb = { 48, 90, 84 }, material = "SmoothPlastic" },
	NeedleLushGolden = { rgb = { 176, 160, 66 }, material = "SmoothPlastic" },
	NeedleLushGoldenShade = { rgb = { 108, 112, 48 }, material = "SmoothPlastic" },
	NeedleLushIce = { rgb = { 138, 176, 206 }, material = "SmoothPlastic" },
	NeedleLushIceShade = { rgb = { 92, 128, 160 }, material = "SmoothPlastic" },
	NeedleLushAtlas = { rgb = { 112, 156, 160 }, material = "SmoothPlastic" },
	NeedleLushAtlasShade = { rgb = { 74, 112, 118 }, material = "SmoothPlastic" },
	-- Event trees (CM2-EVENTROBUX-m)
	NeedleLushCandle = { rgb = { 30, 94, 56 }, material = "SmoothPlastic" },
	NeedleLushCandleShade = { rgb = { 18, 64, 38 }, material = "SmoothPlastic" },
	NeedleLushStar = { rgb = { 40, 108, 128 }, material = "SmoothPlastic" },
	NeedleLushStarShade = { rgb = { 24, 74, 96 }, material = "SmoothPlastic" },
	NeedleLushSnowberry = { rgb = { 84, 126, 70 }, material = "SmoothPlastic" },
	NeedleLushSnowberryShade = { rgb = { 56, 92, 48 }, material = "SmoothPlastic" },
	SnowberryWhite = { rgb = { 252, 238, 242 }, material = "SmoothPlastic" },
	NeedleLushGiantNoble = { rgb = { 64, 128, 118 }, material = "SmoothPlastic" },
	NeedleLushGiantNobleShade = { rgb = { 40, 94, 86 }, material = "SmoothPlastic" },
	ConeViolet = { rgb = { 96, 70, 140 }, material = "SmoothPlastic" },
	-- Winter goods (CM2-SEASON2-b1, PROVISIONAL)
	WoolBlue = { rgb = { 64, 100, 168 }, material = "SmoothPlastic" },
	WrapRibbon = { rgb = { 210, 40, 90 }, material = "SmoothPlastic" },
}

return ArtPalette
