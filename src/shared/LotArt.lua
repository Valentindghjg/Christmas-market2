--!strict
-- Lot and HQ art in the world (CM2-13W, docs/archive/plans/CM2-13W.md): which art path each lot element
-- uses, how it is turned to the road and where the lot fence pieces stand. Pure data and maths;
-- LotArtWorld and LotFenceWorld clone the models.
local GameConfig = require(script.Parent.GameConfig)

local LotArt = {}

export type Choice = {
	path: string,
	mode: string,
	template: any?,
	code: string?,
}

-- A piece in the lot frame; `kind` is "Rail" or "Post", `box` the fenceBoxes id ("Decor" for decor fences).
export type Piece = {
	box: string,
	kind: string,
	x: number,
	z: number,
	dirX: number,
	dirZ: number,
}

export type Box = { minX: number, maxX: number, minZ: number, maxZ: number }

-- A lot greenery slot in the lot frame; `run` is "Front" or "Left" (CM2-VIBE3W).
export type GreenerySlot = { code: string, x: number, z: number, run: string }
export type GreeneryArt = {
	w: number,
	l: number,
	h: number,
	triangles: number,
	meshParts: number,
	fallback: string?,
}
export type Bulb = { box: string, x: number, z: number, color: string, lit: boolean }

LotArt.PATHS = {
	Counter = "Props/CheckoutCounter",
	Bay = "Props/ReceivingBay",
	Bundle = "Props/TreeBundle",
	Rail = "Environment/FenceRail8",
	Post = "Environment/FencePost",
	Gate = "Props/LotGate",
	NettingMachine = "Props/NettingMachineManual", -- CM2-NET2 art slot
	TreeNet = "Props/TreeNet", -- CM2-NET2 art slot
	NettingElectric = "Props/NettingMachineElectric", -- CM2-NET4
	NettingRack = "Props/NettingRack", -- CM2-NET4
}

LotArt.RAIL_LENGTH = 8 -- FenceRail8 post spacing
-- Rail extent behind and ahead of its centre along the run, and its half-width: the start post is at
-- model +X = +L/2, the rails run to -X; the v3 post is 0.9 wide (MODEL_INTEGRATION CM2-GATE).
LotArt.RAIL_BEHIND = 4.45
LotArt.RAIL_AHEAD = 3.95
LotArt.PIECE_HALF = 0.45
LotArt.FENCE_OFFSET = 0.45 -- fence line beyond the lot edge = centre of the 0.3-thick fenceBoxes
LotArt.FENCE_BASE_DROP = 0.55 -- base = map ground top 0, behind the lot edge; never floats
LotArt.GATE_X = GameConfig.Placement.Gate.X -- the gate's lot-frame x, centred in the front fence (CM2-LOTLAY)
LotArt.GATE_OFFSET = 1.0 -- beyond LotHalfDepth, so the posts stay off the placeable lot
LotArt.GATE_POST_X = GameConfig.Placement.Gate.PostX -- post centre from the gate pivot along the run
LotArt.GATE_POST_HALF = GameConfig.Placement.Gate.PostHalf -- 1.5 x 1.5 posts
LotArt.BUNDLE_ROW = 1.0
LotArt.BUNDLE_SPACING = 1.2

-- CM2-VIBE3W (PROVISIONAL, docs "Greenery (CM2-VIBE3)"): W x L x H, triangle and MeshPart budget of the
-- six greenery models; `fallback` names the Part stand-in (a bush), nil when the model is simply skipped.
LotArt.GREENERY_ART = {
	["Environment/BushA"] = { w = 4.6, l = 3.0, h = 2.4, triangles = 360, meshParts = 3, fallback = "Bush" },
	["Environment/BushB"] = { w = 3.2, l = 2.2, h = 1.8, triangles = 280, meshParts = 3, fallback = "Bush" },
	["Environment/BushC"] = { w = 2.2, l = 1.6, h = 1.3, triangles = 200, meshParts = 3, fallback = "Bush" },
	["Environment/GrassTuftA"] = { w = 1.6, l = 1.6, h = 1.5, triangles = 80, meshParts = 1, fallback = nil },
	["Environment/GrassTuftB"] = { w = 1.8, l = 1.8, h = 1.1, triangles = 80, meshParts = 1, fallback = nil },
	["Environment/Stump"] = { w = 3.6, l = 2.1, h = 1.2, triangles = 260, meshParts = 3, fallback = nil },
} :: { [string]: GreeneryArt }

LotArt.GREENERY_CODES = {
	BA = "Environment/BushA",
	BB = "Environment/BushB",
	BC = "Environment/BushC",
	TA = "Environment/GrassTuftA",
	TB = "Environment/GrassTuftB",
	ST = "Environment/Stump",
} :: { [string]: string }

-- The 16 slots outside the level-0 fence (lot frame x, z toward the road); index = the nn of
-- `Greenery_<nn>`. Front: along the road fence; Left: along the left fence.
LotArt.GREENERY = {
	{ code = "BA", x = -36.0, z = 29.7, run = "Front" },
	{ code = "TA", x = -32.4, z = 29.0, run = "Front" },
	{ code = "TB", x = -29.5, z = 29.1, run = "Front" },
	{ code = "TA", x = -17.0, z = 29.0, run = "Front" },
	{ code = "TA", x = -11.4, z = 29.0, run = "Front" },
	{ code = "TA", x = 11.4, z = 29.0, run = "Front" },
	{ code = "TB", x = 17.0, z = 29.1, run = "Front" },
	{ code = "ST", x = 31.0, z = 29.3, run = "Front" },
	{ code = "BA", x = 36.2, z = 29.7, run = "Front" },
	{ code = "TA", x = 39.4, z = 29.0, run = "Front" },
	{ code = "BB", x = -42.4, z = 20, run = "Left" },
	{ code = "TA", x = -42.1, z = 16.5, run = "Left" },
	{ code = "BC", x = -42.1, z = 8, run = "Left" },
	{ code = "TB", x = -42.2, z = -2, run = "Left" },
	{ code = "BB", x = -42.4, z = -12, run = "Left" },
	{ code = "TA", x = -42.1, z = -16, run = "Left" },
} :: { GreenerySlot }

local counterBox = GameConfig.Customers.Npc.Path.Counter
LotArt.COUNTER = {
	x = (counterBox.minX + counterBox.maxX) / 2,
	z = (counterBox.minZ + counterBox.maxZ) / 2,
}

-- The centre of checkout station `station`'s counter box in the lot frame (station nil/1 =
-- LotArt.COUNTER; 2, 3 = Npc.Path.ExtraStations, CM2-G9d-b).
function LotArt.counterAt(station: number?): { x: number, z: number }
	if station == nil or station == 1 then
		return LotArt.COUNTER
	end
	local extra = GameConfig.Customers.Npc.Path.ExtraStations[station :: number]
	if extra == nil then
		error("unknown checkout station")
	end
	local box = extra.Counter
	return { x = (box.minX + box.maxX) / 2, z = (box.minZ + box.maxZ) / 2 }
end

-- The netting machine centre in the lot frame (CM2-NET1).
LotArt.NETTING = { x = GameConfig.Netting.Machine.x, z = GameConfig.Netting.Machine.z }
-- A netted tree is squeezed to this share of its width; the TreeNet art is this tall at scale 1 (CM2-NET1 A1).
LotArt.NET_SQUEEZE = 0.5
LotArt.TREE_NET_HEIGHT = 10

-- The ScaleTo factor that makes the TreeNet art as tall as the tree.
function LotArt.netScale(treeHeight: number): number
	if type(treeHeight) ~= "number" or not (treeHeight > 0) then
		error("LotArt.netScale needs a positive tree height")
	end
	return treeHeight / LotArt.TREE_NET_HEIGHT
end

local function isNumber(value: any): boolean
	return type(value) == "number" and value == value
end

function LotArt.hqLevel(level: any): number
	if not isNumber(level) then
		return 1
	end
	return math.clamp(math.floor(level), 1, GameConfig.Progression.HQ.maxLevel)
end

function LotArt.hqPath(level: any): string
	return "Buildings/" .. GameConfig.Progression.HQ.tiers[LotArt.hqLevel(level)].id
end

-- The centre of the tier's footprint in the lot frame.
function LotArt.hqCentre(level: any): (number, number)
	local f = GameConfig.Progression.HQ.tiers[LotArt.hqLevel(level)].footprint
	return (f.minX + f.maxX) / 2, (f.minZ + f.maxZ) / 2
end

-- Model -Z (the art's front) then points at the road: plots 1-3 face +1.
function LotArt.roadYaw(facing: number): number
	if facing == 1 then
		return math.pi
	end
	return 0
end

-- The yaw of a greenery slot: the front run faces the road; the left run faces -x (its width runs along z).
function LotArt.greeneryYaw(slot: GreenerySlot, facing: number): number
	if slot.run == "Left" then
		return math.pi / 2
	end
	return LotArt.roadYaw(facing)
end

-- The lot-frame footprint of a greenery slot: W along x on the front run, along z on the left run.
function LotArt.greeneryBox(slot: GreenerySlot): Box
	local art = LotArt.GREENERY_ART[LotArt.GREENERY_CODES[slot.code]]
	local halfX, halfZ = art.w / 2, art.l / 2
	if slot.run == "Left" then
		halfX, halfZ = halfZ, halfX
	end
	return { minX = slot.x - halfX, maxX = slot.x + halfX, minZ = slot.z - halfZ, maxZ = slot.z + halfZ }
end

-- Triangles, MeshParts and models of one lot's greenery (maxima per art entry).
function LotArt.greeneryBudget(): (number, number, number)
	local triangles, meshParts = 0, 0
	for _, slot in LotArt.GREENERY do
		local art = LotArt.GREENERY_ART[LotArt.GREENERY_CODES[slot.code]]
		triangles += art.triangles
		meshParts += art.meshParts
	end
	return triangles, meshParts, #LotArt.GREENERY
end

-- Yaw that points model -X along the lot-frame run (dirX, dirZ).
function LotArt.runYaw(dirX: number, dirZ: number, facing: number): number
	return math.atan2(dirZ * facing, -dirX)
end

function LotArt.choose(root: any, find: (any, string) -> (any, string?), path: string): Choice
	local template, code = find(root, path)
	if template ~= nil then
		return { path = path, mode = "Art", template = template, code = nil }
	end
	return { path = path, mode = "Primitive", template = nil, code = code or "MissingArtAsset" }
end

-- Fills the axis-aligned run (x0, z0) -> (x1, z1) with FenceRail8 rails, each 8.4 studs from its start post
-- to its far end (RAIL_BEHIND + RAIL_AHEAD), evenly spaced so the last rail ends exactly at (x1, z1).
local function run(pieces: { Piece }, box: string, x0: number, z0: number, x1: number, z1: number)
	local length = math.abs(x1 - x0) + math.abs(z1 - z0)
	local dirX, dirZ = (x1 - x0) / length, (z1 - z0) / length
	local span = LotArt.RAIL_BEHIND + LotArt.RAIL_AHEAD
	local count = math.max(1, math.ceil((length - span) / LotArt.RAIL_LENGTH) + 1)
	local step = if count > 1 then (length - span) / (count - 1) else 0
	for k = 0, count - 1 do
		local behindX, behindZ = x0 + dirX * step * k, z0 + dirZ * step * k
		table.insert(pieces, {
			box = box,
			kind = "Rail",
			x = behindX + dirX * LotArt.RAIL_BEHIND,
			z = behindZ + dirZ * LotArt.RAIL_BEHIND,
			dirX = dirX,
			dirZ = dirZ,
		})
	end
end

-- The lot fence pieces at expansion level `level` (CM2-LOTLAY): the back run (10 rails and a corner
-- post), the left run over the full depth, the road side as FrontLeft and FrontRight around the
-- centred gate gap (4 rails each, a corner post at the right end) and, from level 1, the right run
-- behind the starter lot (BackDepthPerLevel / RAIL_LENGTH rails per level). 27 + 2 x level.
function LotArt.fenceSegments(level: any): { Piece }
	local growth = 0
	if isNumber(level) then
		growth = math.clamp(math.floor(level), 0, GameConfig.Progression.LotExpansion.maxLevel)
	end
	local placement = GameConfig.Placement
	local half = placement.LotHalfWidth
	local back = placement.LotHalfDepth + placement.BackDepthPerLevel * growth
	local zb = -(back + LotArt.FENCE_OFFSET)
	local zf = placement.LotHalfDepth + LotArt.FENCE_OFFSET
	local hx = half + 0.45
	local length = LotArt.RAIL_LENGTH
	local pieces: { Piece } = {}
	for k = 0, (2 * half) // length - 1 do
		table.insert(
			pieces,
			{ box = "Back", kind = "Rail", x = -half + length * (k + 0.5), z = zb, dirX = 1, dirZ = 0 }
		)
	end
	table.insert(pieces, { box = "Back", kind = "Post", x = half, z = zb, dirX = 1, dirZ = 0 })
	run(pieces, "Left", -hx, zf, -hx, zb)
	local postFace = LotArt.GATE_POST_X + LotArt.GATE_POST_HALF -- the front runs stop at the gate posts' outer faces
	run(pieces, "FrontLeft", -postFace, zf, -hx, zf)
	run(pieces, "FrontRight", postFace, zf, hx, zf)
	table.insert(pieces, { box = "FrontRight", kind = "Post", x = hx, z = zf, dirX = 1, dirZ = 0 })
	if growth >= 1 then
		local count = growth * placement.BackDepthPerLevel // length
		for k = 0, count - 1 do
			table.insert(pieces, {
				box = "Right",
				kind = "Rail",
				x = half + 0.45,
				z = -(placement.LotHalfDepth + 0.45) - length * (k + 0.5),
				dirX = 0,
				dirZ = -1,
			})
		end
	end
	return pieces
end

local function bulbColor(index: number): string
	local colors = GameConfig.StringLights.Colors
	return colors[(index - 1) % #colors + 1]
end

-- The string-light bulbs on the fence top rails (CM2-VIBE3W): five per Rail piece, spaced
-- BulbSpacing along the run around the piece centre; colours cycle per fence box; the middle
-- bulb of each LitRuns box also carries a PointLight (`lit`). 5 x (25 + 2 x level).
function LotArt.railBulbs(level: any): { Bulb }
	local config = GameConfig.StringLights
	local bulbs: { Bulb } = {}
	local perBox: { [string]: { Bulb } } = {}
	for _, piece in LotArt.fenceSegments(level) do
		if piece.kind == "Rail" then
			local list = perBox[piece.box]
			if list == nil then
				list = {}
				perBox[piece.box] = list
			end
			for k = 1, config.BulbsPerRail do
				local offset = (k - (config.BulbsPerRail + 1) / 2) * config.BulbSpacing
				local bulb: Bulb = {
					box = piece.box,
					x = piece.x + piece.dirX * offset,
					z = piece.z + piece.dirZ * offset,
					color = bulbColor(#list + 1),
					lit = false,
				}
				table.insert(list, bulb)
				table.insert(bulbs, bulb)
			end
		end
	end
	for _, box in config.LitRuns do
		local list = perBox[box]
		if list ~= nil then
			list[math.ceil(#list / 2)].lit = true
		end
	end
	return bulbs
end

-- The gate beam's bulbs (CM2-VIBE3W): GateBulbs along x around the gate pivot.
function LotArt.gateBulbs(): { { x: number, color: string } }
	local config = GameConfig.StringLights
	local bulbs: { { x: number, color: string } } = {}
	for k = 1, config.GateBulbs do
		table.insert(bulbs, { x = (k - (config.GateBulbs + 1) / 2) * config.BulbSpacing, color = bulbColor(k) })
	end
	return bulbs
end

-- A decorative fence: one rail at (x, z) and its end post 4 studs ahead along +X.
function LotArt.decorPieces(x: number, z: number): { Piece }
	return {
		{ box = "Decor", kind = "Rail", x = x, z = z, dirX = 1, dirZ = 0 },
		{ box = "Decor", kind = "Post", x = x + 4, z = z, dirX = 1, dirZ = 0 },
	}
end

-- The lot-frame footprint of a piece: a post +-0.45 on both axes, a rail from 4.45 behind to 3.95
-- ahead of its centre along the run and +-0.45 across.
function LotArt.pieceBox(piece: Piece): Box
	local half = LotArt.PIECE_HALF
	if piece.kind == "Post" then
		return { minX = piece.x - half, maxX = piece.x + half, minZ = piece.z - half, maxZ = piece.z + half }
	end
	local backX, backZ = piece.x - LotArt.RAIL_BEHIND * piece.dirX, piece.z - LotArt.RAIL_BEHIND * piece.dirZ
	local aheadX, aheadZ = piece.x + LotArt.RAIL_AHEAD * piece.dirX, piece.z + LotArt.RAIL_AHEAD * piece.dirZ
	local acrossX, acrossZ = half * math.abs(piece.dirZ), half * math.abs(piece.dirX)
	return {
		minX = math.min(backX, aheadX) - acrossX,
		maxX = math.max(backX, aheadX) + acrossX,
		minZ = math.min(backZ, aheadZ) - acrossZ,
		maxZ = math.max(backZ, aheadZ) + acrossZ,
	}
end

-- The gate pivot in the lot frame (x, z) at the road edge (CM2-GATEW).
function LotArt.gatePose(): (number, number)
	return LotArt.GATE_X, GameConfig.Placement.LotHalfDepth + LotArt.GATE_OFFSET
end

-- The gate's two posts (left then right) as lot-frame boxes.
function LotArt.gatePostBoxes(): { Box }
	local x, z = LotArt.gatePose()
	local boxes: { Box } = {}
	for _, side in { -1, 1 } do
		local cx = x + side * LotArt.GATE_POST_X
		table.insert(boxes, {
			minX = cx - LotArt.GATE_POST_HALF,
			maxX = cx + LotArt.GATE_POST_HALF,
			minZ = z - LotArt.GATE_POST_HALF,
			maxZ = z + LotArt.GATE_POST_HALF,
		})
	end
	return boxes
end

-- Bundle k on the deck: the rise above the deck top (rows of three) and the world z offset.
function LotArt.bundleOffset(k: number): (number, number)
	return (k // 3) * LotArt.BUNDLE_ROW, -LotArt.BUNDLE_SPACING + (k % 3) * LotArt.BUNDLE_SPACING
end

return LotArt
