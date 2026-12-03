--!strict
-- Pure data and maths of the mountain-village map (CM2-10W, PROVISIONAL, contract in
-- docs/MODEL_INTEGRATION.md "Map layout (CM2-10)"). No Roblox types: the headless tests run it.
-- World frame: y up, road along X; a lot's frame is (lx, depth), world z = cz + facing * depth.
local GameConfig = require(script.Parent.GameConfig)
local LotArt = require(script.Parent.LotArt)

local MapLayout = {}

export type Box = { id: string?, minX: number, maxX: number, minZ: number, maxZ: number }
export type Piece = {
	id: string,
	artPath: string,
	group: string,
	x: number,
	y: number,
	z: number,
	yaw: number,
	scale: number,
	plot: number?,
	row: number?,
	textKey: string?,
	boardKey: string?,
	paint: { number }?,
	signs: { { attachment: string, textKey: string } }?,
}
export type Surface = {
	id: string,
	kind: string, -- "Part" or "Wedge"
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	yaw: number,
	material: string, -- Enum.Material name
	color: { number },
}
export type Wall = { id: string, x: number, y: number, z: number, sx: number, sy: number, sz: number }
export type Placement = { piece: Piece, mode: string, template: any }
export type Missing = { path: string, code: string }
export type ArtEntry = { w: number, l: number, h: number?, triangles: number, meshParts: number, fallback: string? }
export type Zone = {
	id: string,
	minX: number,
	maxX: number,
	minZ: number,
	maxZ: number,
	a: number,
	b: number,
	rocks: number,
}
export type PlotSpot = { x: number, z: number, facing: number }
export type FlatTop = { id: string, minX: number, maxX: number, minZ: number, maxZ: number, top: number }
export type CoplanarPair = { a: string, b: string, area: number, gap: number }

MapLayout.SEED = 1010
MapLayout.MAX_LEVEL = 6
-- CM2-FLICK: technical thresholds of the coplanar-surface check (not contract values).
MapLayout.COPLANAR_TOLERANCE = 0.02
MapLayout.COPLANAR_MIN_AREA = 0.1
-- CM2-VIBE2 (PROVISIONAL, docs "Forest wall (CM2-VIBE2)"): the near-tree rules the tests check.
MapLayout.NEAR_MIN_HEIGHT = 25.6 -- 1.6 x the 16-stud fir
MapLayout.NEAR_SPACING = 0.25 -- near pieces stand at least 0.25 x their mean width apart (centre to centre)
MapLayout.CANOPY = 0.8 -- the share of a footprint the crown fills in a sight-line projection
MapLayout.SIGHT_GAP = 2.0 -- the largest open stretch a sight line may keep
MapLayout.FIXED_CLEARANCE = 0.5 -- forest to fixed, dressing and infrastructure footprints

local BRIDGE = "Buildings/CoveredBridge"
local TREE = "Environment/VillageTree"
local BOARD = "Props/LeaderboardBoard"
local HOUSE = "Buildings/VillageHouse"
local SIGN = "Props/SignBoard"
local LAMP = "Props/LampPost"
local BENCH = "Props/Bench"
local FIR = "Environment/ForestFir"
local CLUSTER_A = "Environment/ForestClusterA"
local CLUSTER_B = "Environment/ForestClusterB"
local ROCK = "Environment/RockCluster"
local PEAK = "Environment/MountainPeak"
local RIDGE = "Environment/MountainRidge"
local SNOW_A = "Props/SnowPileA"
local SNOW_B = "Props/SnowPileB"
local SNOWMAN = "Props/Snowman"
local SLED = "Props/Sled"
local WOODSTACK = "Props/WoodStack"
local FIR_BARREL = "Props/FirBarrel"
local STAKE = "Props/SnowStake"
local HYDRANT = "Props/FireHydrant"
local BIN = "Props/TrashBin"
local UTILITY_BOX = "Props/UtilityBox"
local MAILBOX = "Props/MailboxCluster"
local RAIL = "Props/GuardRail"
local POLE = "Props/UtilityPole"
local SIGN_SPEED = "Props/RoadSignSpeed"
local SIGN_DIRECTION = "Props/RoadSignDirection"
local BUS_STOP = "Props/BusStop"
local SHED = "Buildings/GarageShed"
local SHOP = "Buildings/VillageShop"
local FIRE = "Buildings/FireStation"
local BUSH_A = "Environment/BushA"
local BUSH_B = "Environment/BushB"
local BUSH_C = "Environment/BushC"
local TUFT_A = "Environment/GrassTuftA"
local TUFT_B = "Environment/GrassTuftB"
local STUMP = "Environment/Stump"

-- W x L (docs "Map art"), triangle and MeshPart budget per model (docs "Map layout (CM2-10)").
MapLayout.ART = {
	[BRIDGE] = { w = 34.2, l = 56.2, triangles = 4000, meshParts = 10, fallback = "BridgeDeck" },
	[TREE] = { w = 29.89, l = 29.89, triangles = 4000, meshParts = 10, fallback = "VillageTree" },
	[BOARD] = { w = 14.0, l = 2.97, triangles = 1500, meshParts = 8, fallback = "Board" },
	[HOUSE] = { w = 23.15, l = 19.2, triangles = 3000, meshParts = 10, fallback = nil },
	[SIGN] = { w = 8.6, l = 1.0, triangles = 220, meshParts = 3, fallback = "Sign" },
	[LAMP] = { w = 1.13, l = 1.13, triangles = 160, meshParts = 3, fallback = "Lamp" },
	[BENCH] = { w = 4.96, l = 1.82, triangles = 240, meshParts = 3, fallback = nil },
	[FIR] = { w = 8.75, l = 8.67, h = 16, triangles = 240, meshParts = 3, fallback = "Fir" },
	[CLUSTER_A] = { w = 21.81, l = 20.56, h = 28, triangles = 1000, meshParts = 4, fallback = "ClusterA" },
	[CLUSTER_B] = { w = 14.26, l = 13.22, h = 20, triangles = 700, meshParts = 4, fallback = "ClusterB" },
	[ROCK] = { w = 7.4, l = 4.5, triangles = 300, meshParts = 3, fallback = nil },
	[PEAK] = { w = 220, l = 180, triangles = 1000, meshParts = 4, fallback = nil },
	[RIDGE] = { w = 300, l = 150, triangles = 1000, meshParts = 4, fallback = nil },
	[SNOW_A] = { w = 5.76, l = 3.83, triangles = 160, meshParts = 2, fallback = "SnowPileA" },
	[SNOW_B] = { w = 4.58, l = 4.64, triangles = 240, meshParts = 2, fallback = "SnowPileB" },
	[SNOWMAN] = { w = 3.5, l = 2.3, triangles = 560, meshParts = 3, fallback = nil },
	[SLED] = { w = 1.77, l = 3.99, triangles = 300, meshParts = 3, fallback = nil },
	[WOODSTACK] = { w = 5.6, l = 2.31, triangles = 520, meshParts = 3, fallback = nil },
	[FIR_BARREL] = { w = 2.4, l = 2.4, triangles = 360, meshParts = 3, fallback = "FirBarrel" },
	-- CM2-10IW: W x L are the CM2-10I maxima (docs "Village infrastructure (CM2-10I)").
	[STAKE] = { w = 0.4, l = 0.4, triangles = 60, meshParts = 2, fallback = "SnowStake" },
	[HYDRANT] = { w = 1.4, l = 1.4, triangles = 200, meshParts = 3, fallback = nil },
	[BIN] = { w = 1.6, l = 1.6, triangles = 220, meshParts = 3, fallback = nil },
	[UTILITY_BOX] = { w = 2.6, l = 1.6, triangles = 160, meshParts = 3, fallback = "UtilityBox" },
	[MAILBOX] = { w = 3.0, l = 1.2, triangles = 300, meshParts = 3, fallback = nil },
	[RAIL] = { w = 8.0, l = 1.0, triangles = 240, meshParts = 3, fallback = "GuardRail" },
	[POLE] = { w = 1.0, l = 3.0, triangles = 260, meshParts = 3, fallback = "UtilityPole" },
	[SIGN_SPEED] = { w = 2.2, l = 0.6, triangles = 160, meshParts = 3, fallback = nil },
	[SIGN_DIRECTION] = { w = 5.6, l = 0.6, triangles = 300, meshParts = 3, fallback = nil },
	[BUS_STOP] = { w = 7.6, l = 3.6, triangles = 400, meshParts = 3, fallback = nil },
	[SHED] = { w = 9.0, l = 9.0, triangles = 1400, meshParts = 6, fallback = nil },
	[SHOP] = { w = 24, l = 18, triangles = 3000, meshParts = 10, fallback = nil },
	[FIRE] = { w = 26, l = 20, triangles = 3000, meshParts = 10, fallback = nil },
	-- CM2-VIBE3W: the roadside greenery shares the lot greenery's entries.
	[BUSH_A] = LotArt.GREENERY_ART[BUSH_A],
	[BUSH_B] = LotArt.GREENERY_ART[BUSH_B],
	[BUSH_C] = LotArt.GREENERY_ART[BUSH_C],
	[TUFT_A] = LotArt.GREENERY_ART[TUFT_A],
	[TUFT_B] = LotArt.GREENERY_ART[TUFT_B],
	[STUMP] = LotArt.GREENERY_ART[STUMP],
} :: { [string]: ArtEntry }

MapLayout.COUNTS = {
	[BRIDGE] = 1,
	[TREE] = 1,
	[BOARD] = 5,
	[HOUSE] = 4,
	[SIGN] = 7,
	[LAMP] = 32,
	[BENCH] = 12,
	[FIR] = 86,
	[CLUSTER_A] = 90,
	[CLUSTER_B] = 65,
	[ROCK] = 28,
	[PEAK] = 6,
	[RIDGE] = 7,
	[SNOW_A] = 32,
	[SNOW_B] = 14,
	[SNOWMAN] = 8,
	[SLED] = 6,
	[WOODSTACK] = 6,
	[FIR_BARREL] = 16,
	[STAKE] = 14,
	[HYDRANT] = 5,
	[BIN] = 5,
	[UTILITY_BOX] = 2,
	[MAILBOX] = 5,
	[RAIL] = 16,
	[POLE] = 20,
	[SIGN_SPEED] = 2,
	[SIGN_DIRECTION] = 2,
	[BUS_STOP] = 2,
	[SHED] = 2,
	[SHOP] = 1,
	[FIRE] = 1,
	[BUSH_A] = 4,
	[BUSH_B] = 12,
	[BUSH_C] = 12,
	[TUFT_A] = 24,
	[TUFT_B] = 24,
	[STUMP] = 8,
} :: { [string]: number }

-- Plots 1-3 sit at z -75 facing +1 (toward the road), plots 4-6 at z 75 facing -1.
MapLayout.PLOTS = {
	{ x = -110, z = -75, facing = 1 },
	{ x = 0, z = -75, facing = 1 },
	{ x = 110, z = -75, facing = 1 },
	{ x = -110, z = 75, facing = -1 },
	{ x = 0, z = 75, facing = -1 },
	{ x = 110, z = 75, facing = -1 },
} :: { PlotSpot }

-- Far forest (CM2-VIBE2): disjoint zones; a / b = ForestClusterA / B, rocks = RockCluster.
MapLayout.ZONES = {
	{ id = "W_N", minX = -410, maxX = -242, minZ = 22, maxZ = 260, a = 6, b = 5, rocks = 4 },
	{ id = "W_S", minX = -410, maxX = -242, minZ = -260, maxZ = -22, a = 6, b = 5, rocks = 4 },
	{ id = "BK_N", minX = -194, maxX = 190, minZ = 200, maxZ = 260, a = 3, b = 4, rocks = 3 },
	{ id = "BK_S", minX = -194, maxX = 190, minZ = -260, maxZ = -200, a = 3, b = 4, rocks = 3 },
	{ id = "C_N", minX = 192, maxX = 410, minZ = 156, maxZ = 260, a = 3, b = 2, rocks = 2 },
	{ id = "C_S", minX = 192, maxX = 410, minZ = -260, maxZ = -156, a = 3, b = 2, rocks = 2 },
	{ id = "NE", minX = 194, maxX = 410, minZ = 78, maxZ = 156, a = 3, b = 2, rocks = 2 },
	{ id = "SE", minX = 194, maxX = 410, minZ = -156, maxZ = -78, a = 3, b = 2, rocks = 2 },
	{ id = "E", minX = 286, maxX = 410, minZ = -80, maxZ = 80, a = 2, b = 2, rocks = 2 },
} :: { Zone }

-- The four plot-gap rectangles (ForestFir only).
MapLayout.GAP_ZONES = {
	{ id = "Gap_W_N", minX = -58, maxX = -43, minZ = 51, maxZ = 153 },
	{ id = "Gap_W_S", minX = -58, maxX = -43, minZ = -153, maxZ = -51 },
	{ id = "Gap_E_N", minX = 52, maxX = 67, minZ = 51, maxZ = 153 },
	{ id = "Gap_E_S", minX = 52, maxX = 67, minZ = -153, maxZ = -51 },
} :: { Box }

-- CM2-VIBE2B (PROVISIONAL): four bands of four mixed trees behind each lot; `near` is the band's
-- nearest allowed edge in the lot frame (the hide rule), the trees stand 0..RESERVE_Z_JITTER deeper.
local RESERVE_BANDS: { { near: number, count: number } } = {
	{ near = 30.5, count = 4 },
	{ near = 38.5, count = 4 },
	{ near = 46.5, count = 4 },
	{ near = 54.5, count = 4 },
}
local RESERVE_MIX: { { artPath: string, count: number } } = {
	{ artPath = CLUSTER_A, count = 5 },
	{ artPath = CLUSTER_B, count = 4 },
	{ artPath = FIR, count = 3 },
}
-- CM2-VIBE2B reserve art deals: every 12-item sequence (bands 1-3 of 4) with 5 ClusterA, 4 ClusterB and
-- 3 ForestFir in which no two neighbours inside a band share art; built once, depth first.
local RESERVE_DEALS: { { string } } = {}
do
	local arts = { CLUSTER_A, CLUSTER_B, FIR }
	local remaining: { [string]: number } = {}
	for _, mix in RESERVE_MIX do
		remaining[mix.artPath] = mix.count
	end
	local sequence: { string } = {}
	local function build(position: number)
		if position > 12 then
			table.insert(RESERVE_DEALS, table.clone(sequence))
			return
		end
		for _, art in arts do
			local bandStart = position % 4 == 1
			if remaining[art] > 0 and (bandStart or sequence[position - 1] ~= art) then
				remaining[art] -= 1
				sequence[position] = art
				build(position + 1)
				sequence[position] = nil :: any
				remaining[art] += 1
			end
		end
	end
	build(1)
	assert(#RESERVE_DEALS == 1224, "MapLayout: reserve deal table")
end
local RESERVE_SCALES: { [string]: { number } } = {
	[CLUSTER_A] = { 0.95, 1.10 },
	[CLUSTER_B] = { 1.30, 1.45 },
	[FIR] = { 1.60, 1.90 },
}
local RESERVE_YAW_OFFSET = 10 -- degrees, +/- around a right angle
local RESERVE_Z_JITTER = 6
local RESERVE_MIN_SPREAD = 1.0 -- a band's centre z values span at least this much (no straight row)
local RESERVE_FAR = 75 -- far edge limit of the reserve
local SPACING_MARGIN = 0.25
MapLayout.SAME_ART_SCALE_GAP = 0.06 -- same-art neighbours in a band differ at least this much in scale
local HIDE_CLEARANCE = 3

-- CM2-VIBE2D (PROVISIONAL, docs "Forest wall (CM2-VIBE2)"): a plot gap reads as a forest edge, not a row. Six firs
-- of very different size per strip and a few bushes, tufts, a stump and a rock between them; the strips draw
-- only from their own stream (GAP_SEED). Crown radius = GAP_CROWN x scale (half the fir's 8.75 width).
MapLayout.GAP_SEED = 2911
MapLayout.GAP_CROWN = 4.375
MapLayout.GAP_CROWN_GAP = 2.0 -- open ground between two crowns
MapLayout.GAP_LATERAL_SD = 1.5 -- the strip's firs spread sideways by at least this (population SD of x)
MapLayout.GAP_BEND = 1.0 -- a fir stands at least this far off the line through its two neighbours
MapLayout.GAP_STEP_SPREAD = 6 -- the steps between the firs differ by at least this (max - min)
MapLayout.GAP_MAX_TREES = 6
MapLayout.GAP_SCALE_SPREAD = 0.6 -- largest - smallest fir scale
MapLayout.GAP_TALL_SCALE = 1.45
MapLayout.GAP_MAX_TALL = 2 -- at most this many firs at or above GAP_TALL_SCALE
local GAP_LEGACY_DRAWS = 236 -- the 4 x 59 draws of the old gap block, burnt from the main stream
local GAP_HALF, GAP_NEAR, GAP_FAR = 7.5, 51, 153
-- Per fir, largest first: scale low, scale high, nearest |z|.
local GAP_TREES: { { number } } = {
	{ 1.55, 1.70, 100 },
	{ 1.45, 1.62, 90 },
	{ 1.10, 1.35, 0 },
	{ 1.05, 1.30, 0 },
	{ 0.75, 1.00, 0 },
	{ 0.75, 1.00, 0 },
}
local GAP_FILL_SPACING, GAP_TUFT_REACH, GAP_LOT_GREEN_CLEAR = 0.3, 3, 1.0
local GAP_FILL: { { art: string, lo: number, hi: number, near: boolean } } = {
	{ art = BUSH_A, lo = 0.9, hi = 1.3, near = false },
	{ art = BUSH_B, lo = 0.9, hi = 1.3, near = false },
	{ art = BUSH_C, lo = 0.9, hi = 1.3, near = false },
	{ art = STUMP, lo = 0.9, hi = 1.1, near = false },
	{ art = ROCK, lo = 0.55, hi = 0.8, near = false },
	{ art = TUFT_A, lo = 0.9, hi = 1.3, near = true },
	{ art = TUFT_B, lo = 0.9, hi = 1.3, near = true },
	{ art = TUFT_A, lo = 0.9, hi = 1.3, near = true },
	{ art = TUFT_B, lo = 0.9, hi = 1.3, near = true },
}

local YAWS = { 0, 90, 180, 270 }
local WALL_YAWS = { 0, 180 } -- only WallEast_0 keeps a right angle; the other walls turn freely (CM2-VIBE2C)

-- Reserve hide rule -----------------------------------------------------------------------

-- Smallest lot expansion level whose lot edge comes within 3 studs of the band's nearest edge;
-- MAX_LEVEL + 1 when no level does.
function MapLayout.hideLevel(row: number): number
	local gap = RESERVE_BANDS[row].near
	for level = 0, MapLayout.MAX_LEVEL do
		local lotEdge = GameConfig.Placement.LotHalfDepth + GameConfig.Placement.BackDepthPerLevel * level
		if gap - lotEdge < HIDE_CLEARANCE then
			return level
		end
	end
	return MapLayout.MAX_LEVEL + 1
end

function MapLayout.hiddenRowCount(level: number): number
	local whole = math.floor(level)
	local count = 0
	for row = 1, #RESERVE_BANDS do
		if MapLayout.hideLevel(row) <= whole then
			count += 1
		end
	end
	return count
end

-- Boxes -----------------------------------------------------------------------------------

function MapLayout.footprint(piece: Piece): Box
	local art = MapLayout.ART[piece.artPath]
	local halfX, halfZ = art.w / 2, art.l / 2
	if piece.yaw % 90 == 0 then
		if piece.yaw % 180 ~= 0 then
			halfX, halfZ = halfZ, halfX
		end
	else
		-- CM2-VIBE2B: the rotated bounding box of any yaw.
		local rad = math.rad(piece.yaw)
		local c, s = math.abs(math.cos(rad)), math.abs(math.sin(rad))
		halfX, halfZ = (c * art.w + s * art.l) / 2, (s * art.w + c * art.l) / 2
	end
	halfX *= piece.scale
	halfZ *= piece.scale
	return {
		id = piece.id,
		minX = piece.x - halfX,
		maxX = piece.x + halfX,
		minZ = piece.z - halfZ,
		maxZ = piece.z + halfZ,
	}
end

function MapLayout.distance(a: Box, b: Box): number
	local dx = math.max(0, a.minX - b.maxX, b.minX - a.maxX)
	local dz = math.max(0, a.minZ - b.maxZ, b.minZ - a.maxZ)
	return math.sqrt(dx * dx + dz * dz)
end

-- The 19 keep-out boxes: the road and, per plot, the lot, car lane and truck lane.
function MapLayout.keepOut(): { Box }
	local boxes: { Box } = { { id = "Road", minX = -190, maxX = 190, minZ = -16, maxZ = 16 } }
	for index, plot in ipairs(MapLayout.PLOTS) do
		local sign = plot.z < 0 and 1 or -1 -- plots 1-3 use the contract z, plots 4-6 mirror it
		local function box(id: string, minX: number, maxX: number, nearZ: number, farZ: number)
			local z1, z2 = sign * nearZ, sign * farZ
			table.insert(boxes, {
				id = id .. "_" .. index,
				minX = plot.x + minX,
				maxX = plot.x + maxX,
				minZ = math.min(z1, z2),
				maxZ = math.max(z1, z2),
			})
		end
		box("Lot", -40, 49, -150, -48)
		local apron = GameConfig.Placement.CarPark.Apron -- CM2-LOTLAY: the parking outside the front fence
		box("Cars", apron.minX, apron.maxX, apron.minDepth - 75, apron.maxDepth - 75)
		box("Truck", 43, 49, -48, -16)
	end
	return boxes
end

-- Pieces ----------------------------------------------------------------------------------

local function fixed(id: string, artPath: string, group: string, x: number, y: number, z: number, yaw: number): Piece
	return { id = id, artPath = artPath, group = group, x = x, y = y, z = z, yaw = yaw, scale = 1 }
end

local function fixedPieces(): { Piece }
	local list: { Piece } = {}
	table.insert(list, fixed("CoveredBridge", BRIDGE, "Landmarks", -218, 0, 0, 90))
	table.insert(list, fixed("VillageTree", TREE, "Landmarks", 235, 0, 0, 0))

	local boards: { { key: string, x: number, z: number, yaw: number } } = {
		{ key = "CashEarned", x = 217, z = 36.5, yaw = 0 },
		{ key = "Reputation", x = 253, z = 36.5, yaw = 0 },
		{ key = "HoursPlayed", x = 217, z = -36.5, yaw = 180 },
		{ key = "RobuxSpent", x = 253, z = -36.5, yaw = 180 },
		{ key = "Village", x = 270, z = 0, yaw = 90 },
	}
	for _, entry in boards do
		local piece = fixed("Board_" .. entry.key, BOARD, "Square", entry.x, 0.35, entry.z, entry.yaw)
		piece.boardKey = entry.key
		piece.textKey = "board" .. entry.key
		table.insert(list, piece)
	end
	local houses: { { x: number, z: number, yaw: number, paint: { number } } } = {
		{ x = 212, z = 62, yaw = 0, paint = { 178, 64, 56 } },
		{ x = 258, z = 62, yaw = 0, paint = { 64, 104, 146 } },
		{ x = 212, z = -62, yaw = 180, paint = { 214, 186, 112 } },
		{ x = 258, z = -62, yaw = 180, paint = { 88, 132, 96 } },
	}
	for index, entry in houses do
		local piece = fixed("House_" .. index, HOUSE, "Square", entry.x, 0, entry.z, entry.yaw)
		piece.paint = entry.paint
		table.insert(list, piece)
	end
	local benches: { { x: number, z: number, yaw: number } } = {
		{ x = 262, z = 12, yaw = 90 },
		{ x = 262, z = -12, yaw = 90 },
		{ x = 208, z = 20, yaw = -90 },
		{ x = 208, z = -20, yaw = -90 },
	}
	for index, entry in benches do
		table.insert(list, fixed("Bench_" .. index, BENCH, "Square", entry.x, 0.35, entry.z, entry.yaw))
	end
	local squareLamps: { { x: number, z: number } } = {
		{ x = 194, z = 41 },
		{ x = 235, z = 41 },
		{ x = 276, z = 41 },
		{ x = 194, z = -41 },
		{ x = 235, z = -41 },
		{ x = 276, z = -41 },
		{ x = 276, z = 14 },
		{ x = 276, z = -14 },
	}
	for index, entry in squareLamps do
		table.insert(list, fixed(string.format("Lamp_%02d", index), LAMP, "Square", entry.x, 0.35, entry.z, 0))
	end

	local lampIndex = #squareLamps
	for _, x in { -165, -80, -38, 30, 70, 140, 182 } do
		for _, z in { 22, -22 } do
			lampIndex += 1
			table.insert(list, fixed(string.format("Lamp_%02d", lampIndex), LAMP, "Street", x, 0, z, 0))
		end
	end
	local welcome = fixed("Sign_Welcome", SIGN, "Street", -170, 0, 30, 0)
	welcome.textKey = "mapWelcome"
	table.insert(list, welcome)
	for index, plot in ipairs(MapLayout.PLOTS) do
		local sign = fixed(
			string.format("Sign_Deliveries_Plot_%02d", index),
			SIGN,
			"Street",
			plot.x + 57,
			0,
			plot.z + plot.facing * 52,
			index <= 3 and 180 or 0
		)
		sign.plot = index
		sign.textKey = "mapDeliveries"
		table.insert(list, sign)
	end

	local mountains: { { path: string, x: number, z: number, yaw: number } } = {
		{ path = RIDGE, x = -300, z = 350, yaw = 0 },
		{ path = PEAK, x = -60, z = 350, yaw = 0 },
		{ path = RIDGE, x = 190, z = 350, yaw = 0 },
		{ path = PEAK, x = 430, z = 340, yaw = 0 },
		{ path = PEAK, x = -300, z = -350, yaw = 180 },
		{ path = RIDGE, x = -60, z = -350, yaw = 180 },
		{ path = PEAK, x = 190, z = -350, yaw = 180 },
		{ path = RIDGE, x = 430, z = -340, yaw = 180 },
		{ path = RIDGE, x = -500, z = 175, yaw = -90 },
		{ path = RIDGE, x = -500, z = -175, yaw = -90 },
		{ path = PEAK, x = -760, z = 0, yaw = -90 },
		{ path = PEAK, x = 560, z = -150, yaw = 90 },
		{ path = RIDGE, x = 560, z = 150, yaw = 90 },
	}
	for index, entry in mountains do
		local id = string.format("Mountain_%02d", index)
		table.insert(list, fixed(id, entry.path, "Mountains", entry.x, 0, entry.z, entry.yaw))
	end
	return list
end

MapLayout.DRESSING_CODES = {
	A = SNOW_A,
	B = SNOW_B,
	SM = SNOWMAN,
	SL = SLED,
	WS = WOODSTACK,
	FB = FIR_BARREL,
	L = LAMP,
	BE = BENCH,
	F = FIR,
} :: { [string]: string }

-- CM2-10D placement contract (docs "Map dressing (CM2-10D)"): north half, mirrored to the south by dressingPieces.
MapLayout.DRESSING = {
	-- 1. Street (01-19)
	{ code = "L", x = -195, z = 22, yaw = 0 },
	{ code = "A", x = -187, z = 24, yaw = 0 },
	{ code = "FB", x = -180, z = 23.5, yaw = 0 },
	{ code = "SM", x = -158, z = 34, yaw = 0 },
	{ code = "BE", x = -152, z = 24, yaw = 0 },
	{ code = "B", x = -145, z = 26, yaw = 0 },
	{ code = "WS", x = -186, z = 40, yaw = 0 },
	{ code = "SL", x = -182, z = 36, yaw = 90 },
	{ code = "F", x = -150, z = 40, yaw = 0 },
	{ code = "B", x = -34, z = 27, yaw = 0 },
	{ code = "FB", x = -40, z = 34, yaw = 0 },
	{ code = "B", x = 76, z = 27, yaw = 0 },
	{ code = "WS", x = 73, z = 40, yaw = 0 },
	{ code = "FB", x = 70, z = 30, yaw = 0 },
	{ code = "BE", x = 176, z = 24.5, yaw = 0 },
	{ code = "SM", x = 170, z = 36, yaw = 0 },
	{ code = "A", x = 183, z = 40, yaw = 0 },
	{ code = "FB", x = 165, z = 30, yaw = 0 },
	{ code = "FB", x = 186, z = 26, yaw = 0 },
	-- 2. Approach road, bridge west end (20-33)
	{ code = "L", x = -252, z = 20, yaw = 0 },
	{ code = "L", x = -300, z = 20, yaw = 0 },
	{ code = "L", x = -350, z = 20, yaw = 0 },
	{ code = "L", x = -400, z = 20, yaw = 0 },
	{ code = "A", x = -272, z = 21, yaw = 0 },
	{ code = "A", x = -325, z = 21, yaw = 0 },
	{ code = "A", x = -375, z = 21, yaw = 0 },
	{ code = "B", x = -262, z = 25, yaw = 0 },
	{ code = "SM", x = -258, z = 34, yaw = 0 },
	{ code = "SL", x = -254, z = 31, yaw = 0 },
	{ code = "BE", x = -280, z = 25, yaw = 0 },
	{ code = "FB", x = -249, z = 22, yaw = 0 },
	{ code = "F", x = -262, z = 42, yaw = 0 },
	{ code = "F", x = -290, z = 45, yaw = 0 },
	-- 3. Stream banks (34-38)
	{ code = "A", x = -197, z = 60, yaw = 90 },
	{ code = "A", x = -197, z = 100, yaw = 90 },
	{ code = "A", x = -197, z = 140, yaw = 90 },
	{ code = "A", x = -238.5, z = 60, yaw = 90 },
	{ code = "A", x = -238.5, z = 120, yaw = 90 },
	-- 4. Square (39-47)
	{ code = "WS", x = 226, z = 62, yaw = 270 },
	{ code = "SM", x = 237, z = 58, yaw = 0 },
	{ code = "SL", x = 243, z = 57, yaw = 90 },
	{ code = "B", x = 195, z = 49, yaw = 0 },
	{ code = "A", x = 274, z = 49, yaw = 0 },
	{ code = "FB", x = 283, z = 20, yaw = 0 },
	{ code = "FB", x = 283, z = 40, yaw = 0 },
	{ code = "F", x = 235, z = 70, yaw = 0 },
	{ code = "B", x = 280, z = 62, yaw = 0 },
	-- 5. Plot gaps (48-49)
	{ code = "A", x = -50.5, z = 42, yaw = 0 },
	{ code = "A", x = 59.5, z = 42, yaw = 0 },
	-- 6. More (50-55)
	{ code = "A", x = -170, z = 42, yaw = 0 },
	{ code = "B", x = -310, z = 25, yaw = 0 },
	{ code = "F", x = -365, z = 30, yaw = 0 },
	{ code = "BE", x = -385, z = 22, yaw = 0 },
	{ code = "A", x = -197, z = 200, yaw = 90 },
	{ code = "A", x = -238.5, z = 180, yaw = 90 },
} :: { { code: string, x: number, z: number, yaw: number } }

local function dressingPieces(): { Piece }
	local list: { Piece } = {}
	for nn, e in ipairs(MapLayout.DRESSING) do
		local path = MapLayout.DRESSING_CODES[e.code]
		table.insert(list, fixed(string.format("Dress_%02d_N", nn), path, "Dressing", e.x, 0, e.z, e.yaw))
		table.insert(
			list,
			fixed(string.format("Dress_%02d_S", nn), path, "Dressing", e.x, 0, -e.z, (e.yaw + 180) % 360)
		)
	end
	return list
end

MapLayout.INFRA_CODES = {
	ST = STAKE,
	HY = HYDRANT,
	TB = BIN,
	UB = UTILITY_BOX,
	MB = MAILBOX,
	GR = RAIL,
	UP = POLE,
	RS = SIGN_SPEED,
	RD = SIGN_DIRECTION,
	BS = BUS_STOP,
	GS = SHED,
	VS = SHOP,
	FS = FIRE,
} :: { [string]: string }

-- CM2-10IW placement contract (docs "Village infrastructure (CM2-10I)"), sections 1-6: north half,
-- mirrored to the south by infraPieces; nn 01-36 (the stakes are expanded to seven entries).
MapLayout.INFRA_PAIRS = {
	-- 1. Poles (01-10)
	{ code = "UP", x = -395, z = 22.5, yaw = 0 },
	{ code = "UP", x = -342, z = 22.5, yaw = 0 },
	{ code = "UP", x = -292, z = 22.5, yaw = 0 },
	{ code = "UP", x = -177, z = 27, yaw = 0 },
	{ code = "UP", x = -75, z = 27, yaw = 0 }, -- CM2-PARK A1: out of the right drive (lot x 35)
	{ code = "UP", x = -53, z = 27, yaw = 0 },
	{ code = "UP", x = 35, z = 27, yaw = 0 }, -- CM2-PARK A1
	{ code = "UP", x = 53.5, z = 27, yaw = 0 },
	{ code = "UP", x = 145, z = 27, yaw = 0 }, -- CM2-PARK A1
	{ code = "UP", x = 168, z = 27, yaw = 0 },
	-- 2. Gap west (11-14)
	{ code = "BS", x = -43.6, z = 22.8, yaw = 0 },
	{ code = "TB", x = -44.5, z = 27.5, yaw = 0 },
	{ code = "MB", x = -48.5, z = 28, yaw = 0 },
	{ code = "UB", x = -56, z = 34, yaw = 0 },
	-- 3. Gap east (15-17)
	{ code = "GS", x = 60, z = 33, yaw = 270 },
	{ code = "MB", x = 65.5, z = 24.5, yaw = 0 },
	{ code = "TB", x = 67, z = 36, yaw = 0 },
	-- 4. Road (18-21)
	{ code = "HY", x = -161, z = 23.5, yaw = 0 },
	{ code = "HY", x = 188.3, z = 22, yaw = 0 },
	{ code = "RS", x = -256, z = 21.5, yaw = 90 },
	{ code = "RD", x = -186, z = 31, yaw = 0 },
	-- 5. Rails (22-29)
	{ code = "GR", x = -260, z = 17.9, yaw = 0 },
	{ code = "GR", x = -252, z = 17.9, yaw = 0 },
	{ code = "GR", x = -198, z = 26, yaw = 90 },
	{ code = "GR", x = -198, z = 34, yaw = 90 },
	{ code = "GR", x = -198, z = 42, yaw = 90 },
	{ code = "GR", x = -238, z = 26, yaw = 90 },
	{ code = "GR", x = -238, z = 34, yaw = 90 },
	{ code = "GR", x = -238, z = 42, yaw = 90 },
	-- 6. Stakes (30-36)
	{ code = "ST", x = -266, z = 17.9, yaw = 0 },
	{ code = "ST", x = -285, z = 17.9, yaw = 0 },
	{ code = "ST", x = -305, z = 17.9, yaw = 0 },
	{ code = "ST", x = -330, z = 17.9, yaw = 0 },
	{ code = "ST", x = -355, z = 17.9, yaw = 0 },
	{ code = "ST", x = -380, z = 17.9, yaw = 0 },
	{ code = "ST", x = -405, z = 17.9, yaw = 0 },
} :: { { code: string, x: number, z: number, yaw: number } }

-- Section 7 (37-41): the shop and the fire station face each other across the road; not mirrored.
MapLayout.INFRA_SINGLES = {
	{ code = "VS", x = 176, z = 62, yaw = 0 },
	{ code = "FS", x = 176, z = -62, yaw = 180 },
	{ code = "MB", x = 170, z = 49.5, yaw = 0 },
	{ code = "TB", x = 182, z = 49.5, yaw = 0 },
	{ code = "HY", x = 163, z = -49, yaw = 180 },
} :: { { code: string, x: number, z: number, yaw: number } }

local function signsOf(code: string, side: string): { { attachment: string, textKey: string } }?
	if code == "RS" then
		return { { attachment = "SignFront", textKey = "mapSignSpeed" } }
	elseif code == "RD" then
		-- The art's top arrow points model -X (west on the north sign), so N top reads "Bridge".
		local top, bottom = "mapSignBridge", "mapSignVillageSquare"
		if side == "S" then
			top, bottom = bottom, top
		end
		return {
			{ attachment = "SignTop", textKey = top },
			{ attachment = "SignBottom", textKey = bottom },
		}
	end
	return nil
end

local function infraPieces(): { Piece }
	local list: { Piece } = {}
	for nn, e in ipairs(MapLayout.INFRA_PAIRS) do
		local path = MapLayout.INFRA_CODES[e.code]
		local north = fixed(string.format("Infra_%02d_N", nn), path, "Infrastructure", e.x, 0, e.z, e.yaw)
		local south =
			fixed(string.format("Infra_%02d_S", nn), path, "Infrastructure", e.x, 0, -e.z, (e.yaw + 180) % 360)
		north.signs = signsOf(e.code, "N")
		south.signs = signsOf(e.code, "S")
		table.insert(list, north)
		table.insert(list, south)
	end
	for k, e in ipairs(MapLayout.INFRA_SINGLES) do
		local path = MapLayout.INFRA_CODES[e.code]
		local id = string.format("Infra_%02d", #MapLayout.INFRA_PAIRS + k)
		table.insert(list, fixed(id, path, "Infrastructure", e.x, 0, e.z, e.yaw))
	end
	return list
end

MapLayout.GREENERY_CODES = {
	BB = BUSH_B,
	BC = BUSH_C,
	TA = TUFT_A,
	TB = TUFT_B,
	ST = STUMP,
} :: { [string]: string }

-- CM2-VIBE3W placement contract (docs "Greenery (CM2-VIBE3)"): the roadside clusters (a bush with a
-- tuft pair, 01-24) and stumps (25-26) on the north half, mirrored to the south by greeneryPieces.
MapLayout.GREENERY = {
	{ code = "BB", x = -166, z = 25.5 },
	{ code = "TA", x = -168.2, z = 25.9 },
	{ code = "TB", x = -163.7, z = 25.2 },
	{ code = "BC", x = -74.5, z = 23 },
	{ code = "TA", x = -76.2, z = 23.4 },
	{ code = "TB", x = -72.7, z = 22.7 },
	{ code = "BB", x = 35.5, z = 23 },
	{ code = "TA", x = 33.3, z = 23.4 },
	{ code = "TB", x = 37.8, z = 22.7 },
	{ code = "BC", x = 58.5, z = 26 },
	{ code = "TA", x = 56.8, z = 26.4 },
	{ code = "TB", x = 60.3, z = 25.7 },
	{ code = "BB", x = 145.5, z = 23 },
	{ code = "TA", x = 143.3, z = 23.4 },
	{ code = "TB", x = 147.8, z = 22.7 },
	{ code = "BC", x = -410, z = 22 },
	{ code = "TA", x = -411.7, z = 22.4 },
	{ code = "TB", x = -408.2, z = 21.7 },
	{ code = "BB", x = -357, z = 22 },
	{ code = "TA", x = -359.2, z = 22.4 },
	{ code = "TB", x = -354.7, z = 21.7 },
	{ code = "BC", x = -300, z = 24 },
	{ code = "TA", x = -301.7, z = 24.4 },
	{ code = "TB", x = -298.2, z = 23.7 },
	{ code = "ST", x = 182, z = 25 },
	{ code = "ST", x = -310, z = 20.5 },
} :: { { code: string, x: number, z: number } }

local function greeneryPieces(): { Piece }
	local list: { Piece } = {}
	for nn, e in ipairs(MapLayout.GREENERY) do
		local path = MapLayout.GREENERY_CODES[e.code]
		table.insert(list, fixed(string.format("Green_%02d_N", nn), path, "Greenery", e.x, 0, e.z, 0))
		table.insert(list, fixed(string.format("Green_%02d_S", nn), path, "Greenery", e.x, 0, -e.z, 180))
	end
	return list
end

-- Wires (CM2-10IW): per side the poles 01 -> 10 in order, WireA to WireA and WireB to WireB.
function MapLayout.wires(): { { from: string, to: string, attachment: string } }
	local list: { { from: string, to: string, attachment: string } } = {}
	for _, side in ipairs({ "N", "S" }) do
		for k = 1, 9 do
			for _, attachment in ipairs({ "WireA", "WireB" }) do
				table.insert(list, {
					from = string.format("Infra_%02d_%s", k, side),
					to = string.format("Infra_%02d_%s", k + 1, side),
					attachment = attachment,
				})
			end
		end
	end
	return list
end

export type GapTree = { x: number, z: number, scale: number }

-- CM2-VIBE2D: the rules of a gap strip's firs (x, z, scale; z along the strip, signed). Returns the codes of every
-- broken rule, empty when the strip reads as a forest edge. Pure; the input is not mutated.
function MapLayout.gapStripIssues(trees: { GapTree }): { string }
	local issues: { string } = {}
	local sorted: { GapTree } = table.clone(trees)
	table.sort(sorted, function(left: GapTree, right: GapTree)
		return math.abs(left.z) < math.abs(right.z)
	end)
	local n = #sorted
	if n > MapLayout.GAP_MAX_TREES then
		table.insert(issues, "count")
	end
	local crowded = false
	for i = 1, n do
		for j = i + 1, n do
			local a, b = sorted[i], sorted[j]
			local dx, dz = a.x - b.x, math.abs(a.z) - math.abs(b.z)
			if math.sqrt(dx * dx + dz * dz) < MapLayout.GAP_CROWN * (a.scale + b.scale) + MapLayout.GAP_CROWN_GAP then
				crowded = true
			end
		end
	end
	if crowded then
		table.insert(issues, "crowns")
	end
	if n > 0 then
		local low, high = math.huge, -math.huge
		local tall = 0
		local sum = 0
		for _, tree in sorted do
			low = math.min(low, tree.scale)
			high = math.max(high, tree.scale)
			if tree.scale >= MapLayout.GAP_TALL_SCALE then
				tall += 1
			end
			sum += tree.x
		end
		if high - low < MapLayout.GAP_SCALE_SPREAD then
			table.insert(issues, "scales")
		end
		if tall > MapLayout.GAP_MAX_TALL then
			table.insert(issues, "tall")
		end
		local mean = sum / n
		local variance = 0
		for _, tree in sorted do
			variance += (tree.x - mean) ^ 2
		end
		if math.sqrt(variance / n) < MapLayout.GAP_LATERAL_SD then
			table.insert(issues, "lateral")
		end
	end
	local bent = false
	for i = 2, n - 1 do
		local a, b, c = sorted[i - 1], sorted[i], sorted[i + 1]
		local ax, az = a.x, math.abs(a.z)
		local rx, rz = c.x - ax, math.abs(c.z) - az
		local px, pz = b.x - ax, math.abs(b.z) - az
		local length = math.sqrt(rx * rx + rz * rz)
		local off = if length > 0 then math.abs(rx * pz - rz * px) / length else math.sqrt(px * px + pz * pz)
		if off < MapLayout.GAP_BEND then
			bent = true
		end
	end
	if bent then
		table.insert(issues, "bend")
	end
	if n >= 2 then
		local lowStep, highStep = math.huge, -math.huge
		for i = 2, n do
			local step = math.abs(sorted[i].z) - math.abs(sorted[i - 1].z)
			lowStep = math.min(lowStep, step)
			highStep = math.max(highStep, step)
		end
		if highStep - lowStep < MapLayout.GAP_STEP_SPREAD then
			table.insert(issues, "rhythm")
		end
	end
	return issues
end

local function overlaps(a: Box, b: Box, grow: number): boolean
	return a.minX - grow < b.maxX and b.minX - grow < a.maxX and a.minZ - grow < b.maxZ and b.minZ - grow < a.maxZ
end

-- Fresh generation (CM2-VIBE2): the reserve, the plot-gap firs, the near walls and the foreground
-- trees, then the far forest and rock zones, all from one Park-Miller stream so the layout is
-- identical on every server.
function MapLayout.generate(): { Piece }
	local state = MapLayout.SEED
	local function nextRandom(): number
		state = (state * 16807) % 2147483647
		return state / 2147483647
	end
	local function rand(lo: number, hi: number): number
		return lo + (hi - lo) * nextRandom()
	end
	local function pick(list: { number }): number
		return list[math.min(#list, math.floor(nextRandom() * #list) + 1)]
	end

	local list = fixedPieces()
	local generated: { Piece } = {}
	local boxes: { Box } = {}

	-- A near piece: tall tree standing in the lot reserve, a gap strip, a wall or the foreground.
	local function near(
		id: string,
		artPath: string,
		group: string,
		x: number,
		z: number,
		scale: number,
		yaw: number
	): Piece
		local piece = fixed(id, artPath, group, x, 0, z, yaw)
		piece.scale = scale
		table.insert(generated, piece)
		table.insert(boxes, MapLayout.footprint(piece))
		return piece
	end

	-- Half extents of a piece of this art, scale and yaw standing at the origin.
	local function halfExtents(artPath: string, scale: number, yaw: number): (number, number)
		local half = MapLayout.footprint({
			id = "",
			artPath = artPath,
			group = "",
			x = 0,
			y = 0,
			z = 0,
			yaw = yaw,
			scale = scale,
		})
		return half.maxX, half.maxZ
	end

	local placed: { Piece } = {} -- every reserve piece generated so far
	for plotIndex, plot in ipairs(MapLayout.PLOTS) do
		local deal = RESERVE_DEALS[math.floor(nextRandom() * #RESERVE_DEALS) + 1]
		for band, entry in ipairs(RESERVE_BANDS) do
			local previous: Piece? = nil
			local bandPieces: { Piece } = {}
			for i = 1, entry.count do
				local artPath = if band <= 3 then deal[(band - 1) * 4 + i] else FIR
				local range = RESERVE_SCALES[artPath]
				local id = string.format("Reserve_Plot_%02d_%d_%d", plotIndex, band, i)
				local piece: Piece? = nil
				for _ = 1, 100 do
					local scale = rand(range[1], range[2])
					local yaw = (pick(YAWS) + rand(-RESERVE_YAW_OFFSET, RESERVE_YAW_OFFSET)) % 360
					local hx, hz = halfExtents(artPath, scale, yaw)
					local lx = math.clamp(-40 + (i - 0.5) * 20 + rand(-6, 6), -40 + hx, 40 - hx)
					local n = entry.near + rand(0, math.min(RESERVE_Z_JITTER, RESERVE_FAR - entry.near - 2 * hz))
					local candidate =
						fixed(id, artPath, "Reserve", plot.x + lx, 0, plot.z - plot.facing * (n + hz), yaw)
					candidate.scale = scale
					local width = hx * 2
					local ok = true
					for _, other in placed do
						local otherBox = MapLayout.footprint(other)
						local meanWidth = (width + (otherBox.maxX - otherBox.minX)) / 2
						local distance = math.sqrt((candidate.x - other.x) ^ 2 + (candidate.z - other.z) ^ 2)
						if distance < MapLayout.NEAR_SPACING * meanWidth + SPACING_MARGIN then
							ok = false
							break
						end
					end
					if
						ok
						and previous ~= nil
						and previous.artPath == artPath
						and math.abs(scale - previous.scale) < MapLayout.SAME_ART_SCALE_GAP
					then
						ok = false
					end
					if ok and i == entry.count then
						local lowZ, highZ = candidate.z, candidate.z
						for _, member in bandPieces do
							lowZ = math.min(lowZ, member.z)
							highZ = math.max(highZ, member.z)
						end
						ok = highZ - lowZ >= RESERVE_MIN_SPREAD
					end
					if ok then
						piece = candidate
						break
					end
				end
				if piece == nil then
					error("MapLayout: cannot place " .. id)
				end
				piece.plot = plotIndex
				piece.row = band
				table.insert(generated, piece)
				table.insert(boxes, MapLayout.footprint(piece))
				table.insert(placed, piece)
				table.insert(bandPieces, piece)
				previous = piece
			end
		end
	end

	-- Plot gaps (CM2-VIBE2D): per strip 6 firs of very different size (the two largest toward the back) and 9 fill
	-- pieces between them, all from the strips' own stream. The old gap block's 4 x 59 draws are burnt from the main
	-- stream, so everything after the gaps stays as it was.
	for _ = 1, GAP_LEGACY_DRAWS do
		nextRandom()
	end
	local gapState = MapLayout.GAP_SEED
	local function gapRand(lo: number, hi: number): number
		gapState = (gapState * 16807) % 2147483647
		return lo + (hi - lo) * gapState / 2147483647
	end
	local strips: { { x: number, sign: number } } = {
		{ x = -50.5, sign = 1 },
		{ x = -50.5, sign = -1 },
		{ x = 59.5, sign = 1 },
		{ x = 59.5, sign = -1 },
	}
	-- The lot greenery in world boxes on every plot (the fill keeps clear of it).
	local lotGreen: { Box } = {}
	for _, plot in MapLayout.PLOTS do
		for _, slot in LotArt.GREENERY do
			local box = LotArt.greeneryBox(slot)
			local z1, z2 = plot.z + plot.facing * box.minZ, plot.z + plot.facing * box.maxZ
			table.insert(lotGreen, {
				minX = plot.x + box.minX,
				maxX = plot.x + box.maxX,
				minZ = math.min(z1, z2),
				maxZ = math.max(z1, z2),
			})
		end
	end
	local gapIndex, greenIndex = 0, 0
	for _, strip in strips do
		local trees: { { s: number, yaw: number, x: number, t: number, r: number } } = {}
		for attempt = 1, 200 do
			trees = {}
			local ok = true
			for _, class in GAP_TREES do
				local done = false
				for _ = 1, 200 do
					local s = gapRand(class[1], class[2])
					local yaw = YAWS[math.min(4, math.floor(gapRand(0, 4)) + 1)]
					local hx, hz = halfExtents(FIR, s, yaw)
					local r = MapLayout.GAP_CROWN * s
					local x = strip.x + gapRand(-(GAP_HALF - hx), GAP_HALF - hx)
					local t = gapRand(math.max(GAP_NEAR + hz, class[3]), GAP_FAR - hz)
					local clear = true
					for _, other in trees do
						local dx, dt = x - other.x, t - other.t
						if math.sqrt(dx * dx + dt * dt) < r + other.r + MapLayout.GAP_CROWN_GAP then
							clear = false
							break
						end
					end
					if clear then
						table.insert(trees, { s = s, yaw = yaw, x = x, t = t, r = r })
						done = true
						break
					end
				end
				if not done then
					ok = false
					break
				end
			end
			if ok then
				local candidates: { GapTree } = {}
				for _, tree in trees do
					table.insert(candidates, { x = tree.x, z = tree.t, scale = tree.s })
				end
				ok = #MapLayout.gapStripIssues(candidates) == 0
			end
			if ok then
				break
			end
			assert(attempt < 200, "MapLayout: gap strip")
		end

		local treeBoxes: { Box } = {}
		for _, tree in trees do
			gapIndex += 1
			local piece = near(
				string.format("GapFir_%02d", gapIndex),
				FIR,
				"Forest",
				tree.x,
				strip.sign * tree.t,
				tree.s,
				tree.yaw
			)
			table.insert(treeBoxes, MapLayout.footprint(piece))
		end

		local fills: { Box } = {} -- this strip's accepted fill footprints
		local anchors: { Box } = {} -- the fills that are not tufts: a tuft stands within reach of one
		for _, entry in GAP_FILL do
			greenIndex += 1
			local id = string.format("GapGreen_%02d", greenIndex)
			local placedFill = false
			for _ = 1, 400 do
				local s = gapRand(entry.lo, entry.hi)
				local yaw = gapRand(0, 360)
				local hx, hz = halfExtents(entry.art, s, yaw)
				local x = strip.x + gapRand(-(GAP_HALF - hx), GAP_HALF - hx)
				local t = gapRand(GAP_NEAR + hz, GAP_FAR - hz)
				local piece = fixed(id, entry.art, "Greenery", x, 0, strip.sign * t, yaw)
				piece.scale = s
				local box = MapLayout.footprint(piece)
				local clear = true
				for _, other in treeBoxes do
					if MapLayout.distance(box, other) < MapLayout.FIXED_CLEARANCE then
						clear = false
						break
					end
				end
				if clear then
					for _, other in lotGreen do
						if MapLayout.distance(box, other) < GAP_LOT_GREEN_CLEAR then
							clear = false
							break
						end
					end
				end
				if clear then
					for _, other in fills do
						if MapLayout.distance(box, other) < GAP_FILL_SPACING then
							clear = false
							break
						end
					end
				end
				if clear and entry.near then
					local reached = false
					for _, other in anchors do
						if MapLayout.distance(box, other) <= GAP_TUFT_REACH then
							reached = true
							break
						end
					end
					clear = reached
				end
				if clear then
					table.insert(generated, piece)
					table.insert(boxes, box)
					table.insert(fills, box)
					if not entry.near then
						table.insert(anchors, box)
					end
					placedFill = true
					break
				end
			end
			if not placedFill then
				error("MapLayout: cannot place " .. id)
			end
		end
	end

	local sides: { { name: string, sign: number } } = { { name = "S", sign = -1 }, { name = "N", sign = 1 } }
	for _, side in sides do
		local k, prevX, prevC = 0, 0, 0
		while k == 0 or prevX + prevC < 168 do
			k += 1
			assert(k <= 20, "MapLayout: back wall")
			local artPath = if nextRandom() < 0.3 then CLUSTER_B else CLUSTER_A
			local scale = if artPath == CLUSTER_B then rand(2.10, 3.00) else rand(1.55, 2.30)
			local yaw = rand(0, 360)
			local hx, hz = halfExtents(artPath, scale, yaw)
			local c = MapLayout.CANOPY * hx
			local x = if k == 1 then -192 + hx + rand(0, 3) else prevX + prevC + c - rand(2, 0.35 * (prevC + c))
			local z = side.sign * (153.5 + hz + rand(0, 12))
			near(string.format("WallBack_%s_%02d", side.name, k), artPath, "Forest", x, z, scale, yaw)
			prevX, prevC = x, c
		end
	end
	-- A side wall cluster turns freely as long as its half width stays within the old 19.9 limit.
	local function sideWall(id: string, inner: number, dir: number, z: number)
		local scale = rand(1.30, 1.45)
		for _ = 1, 50 do
			local yaw = rand(0, 360)
			local hx = halfExtents(CLUSTER_A, scale, yaw)
			if hx <= 19.9 then
				near(id, CLUSTER_A, "Forest", inner + dir * hx, z, scale, yaw)
				return
			end
		end
		error("MapLayout: cannot place " .. id)
	end
	local westZ = { 64.4, 83.2, 102.0, 120.8, 139.6 }
	for _, side in sides do
		for k, z in ipairs(westZ) do
			local id = string.format("WallWest_%s_%d", side.name, k)
			sideWall(id, -154.32, -1, side.sign * z)
		end
	end
	local eastZ = { 94, 109.2, 124.4, 139.6 }
	for _, side in sides do
		local firZ = if side.sign > 0 then 78.44 else 79.44 -- the shop and the fire station differ in depth
		near(string.format("WallEast_%s_0", side.name), FIR, "Forest", 176.5, side.sign * firZ, 1.6, pick(WALL_YAWS))
		for k, z in ipairs(eastZ) do
			local id = string.format("WallEast_%s_%d", side.name, k)
			sideWall(id, 162.32, 1, side.sign * z)
		end
	end

	-- Foreground: approach road, square side and north-east; north first per pair.
	local foreground: { { x: number, z: number } } = {
		{ x = -275, z = 65 },
		{ x = -345, z = 70 },
		{ x = 300, z = 55 },
		{ x = 330, z = 105 },
	}
	local foregroundIndex = 0
	for _, entry in foreground do
		for _, sign in { 1, -1 } do
			foregroundIndex += 1
			local id = string.format("Foreground_%02d", foregroundIndex)
			near(id, FIR, "Forest", entry.x, sign * entry.z, 2.2, pick(YAWS))
		end
	end

	-- The zones keep clear of every fixed (not the mountains), dressing and infrastructure piece.
	local dressing = dressingPieces()
	local infra = infraPieces()
	for _, piece in list do
		if piece.group ~= "Mountains" then
			table.insert(boxes, MapLayout.footprint(piece))
		end
	end
	for _, piece in dressing do
		table.insert(boxes, MapLayout.footprint(piece))
	end
	for _, piece in infra do
		table.insert(boxes, MapLayout.footprint(piece))
	end

	local counters = { [CLUSTER_A] = 0, [CLUSTER_B] = 0, [ROCK] = 0 }
	local prefixes = { [CLUSTER_A] = "ForestA_", [CLUSTER_B] = "ForestB_", [ROCK] = "Rock_" }
	local function place(zone: Zone, artPath: string, group: string)
		counters[artPath] += 1
		local id = string.format("%s%02d", prefixes[artPath], counters[artPath])
		for _ = 1, 200 do
			local piece = fixed(id, artPath, group, 0, 0, 0, 0)
			piece.scale = rand(1.45, 1.80)
			piece.yaw = (pick(YAWS) + rand(-25, 25)) % 360
			local half = MapLayout.footprint(piece) -- centred on the origin: half extents
			local hx, hz = half.maxX, half.maxZ
			if 2 * hx > zone.maxX - zone.minX or 2 * hz > zone.maxZ - zone.minZ then
				continue
			end
			piece.x = rand(zone.minX + hx, zone.maxX - hx)
			piece.z = rand(zone.minZ + hz, zone.maxZ - hz)
			local box = MapLayout.footprint(piece)
			local clear = true
			for _, other in boxes do
				if overlaps(box, other, 1) then
					clear = false
					break
				end
			end
			if clear then
				table.insert(generated, piece)
				table.insert(boxes, box)
				return
			end
		end
		error("MapLayout: cannot place " .. id)
	end
	for _, zone in MapLayout.ZONES do
		for _ = 1, zone.a do
			place(zone, CLUSTER_A, "Forest")
		end
		for _ = 1, zone.b do
			place(zone, CLUSTER_B, "Forest")
		end
		for _ = 1, zone.rocks do
			place(zone, ROCK, "Rocks")
		end
	end

	for _, piece in generated do
		table.insert(list, piece)
	end
	for _, piece in dressing do
		table.insert(list, piece)
	end
	for _, piece in infra do
		table.insert(list, piece)
	end
	for _, piece in greeneryPieces() do
		table.insert(list, piece)
	end
	return list
end

local cached: { Piece }? = nil
function MapLayout.pieces(): { Piece }
	if cached == nil then
		cached = MapLayout.generate()
	end
	return cached :: { Piece }
end

-- CM2-VIBE2: the largest uncovered stretch of [lo, hi] when every interval {from, to} is open
-- ground to nothing (a sight line through the tree wall). Pure; the input is not mutated.
function MapLayout.sightGap(intervals: { { number } }, lo: number, hi: number): number
	local sorted: { { number } } = table.clone(intervals)
	table.sort(sorted, function(left: { number }, right: { number })
		return left[1] < right[1]
	end)
	local largest = 0
	local covered = lo
	for _, interval in sorted do
		if interval[1] > covered then
			largest = math.max(largest, math.min(interval[1], hi) - covered)
		end
		covered = math.max(covered, interval[2])
		if covered >= hi then
			return largest
		end
	end
	return math.max(largest, hi - covered)
end

function MapLayout.budget(pieces: { Piece }): (number, number, number)
	local triangles, meshParts, models = 0, 0, 0
	for _, piece in pieces do
		local art = MapLayout.ART[piece.artPath]
		triangles += art.triangles
		meshParts += art.meshParts
		models += 1
	end
	return triangles, meshParts, models
end

-- Plan ------------------------------------------------------------------------------------

-- Decides per piece whether the library has its art ("Art"), a Part fallback exists
-- ("Fallback") or the piece is left out ("Skip"). find is called once per distinct path.
function MapLayout.plan(root: any, find: (any, string) -> (any, string?)): ({ Placement }, { Missing })
	local found: { [string]: { template: any } } = {}
	local missing: { Missing } = {}
	local placements: { Placement } = {}
	for _, piece in MapLayout.pieces() do
		local entry = found[piece.artPath]
		if entry == nil then
			local template, code = find(root, piece.artPath)
			entry = { template = template }
			found[piece.artPath] = entry
			if template == nil then
				table.insert(missing, { path = piece.artPath, code = code or "MissingArtAsset" })
			end
		end
		local mode = "Art"
		if entry.template == nil then
			mode = if MapLayout.ART[piece.artPath].fallback ~= nil then "Fallback" else "Skip"
		end
		table.insert(placements, { piece = piece, mode = mode, template = entry.template })
	end
	return placements, missing
end

-- Surfaces and walls ----------------------------------------------------------------------

function MapLayout.surfaces(): { Surface }
	local list: { Surface } = {}
	local function slab(
		id: string,
		minX: number,
		maxX: number,
		minZ: number,
		maxZ: number,
		top: number,
		thickness: number,
		material: string,
		color: { number }
	)
		table.insert(list, {
			id = id,
			kind = "Part",
			x = (minX + maxX) / 2,
			y = top - thickness / 2,
			z = (minZ + maxZ) / 2,
			sx = maxX - minX,
			sy = thickness,
			sz = maxZ - minZ,
			yaw = 0,
			material = material,
			color = color,
		})
	end
	slab("Ground_West", -560, -236, -380, 380, 0, 2, "Snow", { 238, 246, 250 })
	slab("Ground_East", -200, 560, -380, 380, 0, 2, "Snow", { 238, 246, 250 })
	-- Bank wedges: local +Z is the high side (top 0 falling to -3 toward the ice).
	local banks: { { id: string, x: number, yaw: number } } = {
		{ id = "Bank_West", x = -233, yaw = -90 },
		{ id = "Bank_East", x = -203, yaw = 90 },
	}
	for _, bank in banks do
		table.insert(list, {
			id = bank.id,
			kind = "Wedge",
			x = bank.x,
			y = -1.5,
			z = 0,
			sx = 760,
			sy = 3,
			sz = 6,
			yaw = bank.yaw,
			material = "Snow",
			color = { 226, 236, 242 },
		})
	end
	slab("Ice", -230, -206, -380, 380, -3, 1, "Ice", { 188, 220, 236 })
	slab("ApproachRoad", -560, -246, -16, 16, 0.35, 0.3, "Asphalt", { 54, 58, 61 })
	slab("Square", 190, 280, -45, 45, 0.35, 0.4, "Cobblestone", { 168, 160, 150 })
	slab("Sidewalk_N", -190, 190, 16, 20, 0.45, 0.5, "Concrete", { 198, 202, 206 })
	slab("Sidewalk_S", -190, 190, -20, -16, 0.45, 0.5, "Concrete", { 198, 202, 206 })
	for index, plot in ipairs(MapLayout.PLOTS) do
		local minZ, maxZ = -102, -20
		if index > 3 then
			minZ, maxZ = 20, 102
		end
		slab(
			string.format("TruckLane_Plot_%02d", index),
			plot.x + 43,
			plot.x + 49,
			minZ,
			maxZ,
			0.05,
			0.2,
			"Pebble",
			{ 150, 146, 140 }
		)
	end
	return list
end

-- CM2-FLICK: top rectangles of the flat (Part) surfaces; all have yaw 0. Wedges are skipped.
function MapLayout.surfaceTops(): { FlatTop }
	local tops: { FlatTop } = {}
	for _, surface in MapLayout.surfaces() do
		if surface.kind == "Part" then
			table.insert(tops, {
				id = surface.id,
				minX = surface.x - surface.sx / 2,
				maxX = surface.x + surface.sx / 2,
				minZ = surface.z - surface.sz / 2,
				maxZ = surface.z + surface.sz / 2,
				top = surface.y + surface.sy / 2,
			})
		end
	end
	return tops
end

-- CM2-FLICK: pairs of flat tops within `tolerance` in height whose footprints overlap by more
-- than `minArea`; those z-fight. Pure; the input is not mutated.
function MapLayout.coplanarPairs(tops: { FlatTop }, tolerance: number, minArea: number): { CoplanarPair }
	local sorted: { FlatTop } = table.clone(tops)
	table.sort(sorted, function(left: FlatTop, right: FlatTop)
		if left.top ~= right.top then
			return left.top < right.top
		end
		return left.id < right.id
	end)
	local pairsFound: { CoplanarPair } = {}
	for i = 1, #sorted do
		local first = sorted[i]
		local j = i + 1
		while j <= #sorted and sorted[j].top - first.top <= tolerance do
			local second = sorted[j]
			local width = math.min(first.maxX, second.maxX) - math.max(first.minX, second.minX)
			local depth = math.min(first.maxZ, second.maxZ) - math.max(first.minZ, second.minZ)
			local area = math.max(0, width) * math.max(0, depth)
			if area > minArea then
				table.insert(pairsFound, { a = first.id, b = second.id, area = area, gap = second.top - first.top })
			end
			j += 1
		end
	end
	return pairsFound
end

function MapLayout.walls(): { Wall }
	return {
		{ id = "BoundaryWall_N", x = 0, y = 40, z = 266, sx = 832, sy = 80, sz = 2 },
		{ id = "BoundaryWall_S", x = 0, y = 40, z = -266, sx = 832, sy = 80, sz = 2 },
		{ id = "BoundaryWall_E", x = 416, y = 40, z = 0, sx = 2, sy = 80, sz = 534 },
		{ id = "BoundaryWall_W", x = -416, y = 40, z = 0, sx = 2, sy = 80, sz = 534 },
	}
end

return MapLayout
