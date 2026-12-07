--!strict
-- UI tokens and pure layout math (CM2-40). No Instances: the client UiKit and the screens apply
-- these numbers, and tests/studio/Cases/UiTheme_Test.lua checks them for every device size.
-- All values are PROVISIONAL engineering values (docs/archive/plans/CM2-40.md). Sizes are pixel offsets
-- computed from the ScreenGui's AbsoluteSize (the safe area); there is no UIScale.
local UiTheme = {}

export type Box = { x: number, y: number, w: number, h: number }

export type WorldLabelLayout = {
	w: number,
	h: number,
	textSize: number,
	wrap: boolean,
	height: number,
	stagger: number,
	maxDistance: number,
}

-- CM2-HUDSIGN: rise = px of the top-bar row above the gui top; left/right = its free span in gui x.
export type Topbar = { rise: number, left: number, right: number }

export type Metrics = {
	width: number,
	height: number,
	compact: boolean,
	margin: number,
	railWidth: number,
	railGap: number,
	railTop: number,
	railMaxHeight: number,
	topbar: Topbar,
}

export type DialogSpec = {
	listTop: number,
	footerHeight: number,
	minList: number,
	maxWidth: number,
	maxHeight: number,
	widthScale: number,
	heightScale: number,
	contentHeight: number?,
	-- Phone-only overrides (22a3b, PROVISIONAL): footer height, content height, the right header in
	-- the footer's bottom row (left 60 %), and the height of the full-width rows above both columns.
	compactFooterHeight: number?,
	compactContentHeight: number?,
	compactHeaderInFooter: boolean?,
	compactTop: number?,
	-- CM2-UICENTER: the window straddles a title plaque that reaches plaqueOverhang px above the frame.
	plaque: boolean?,
	-- CM2-WBCARD: phone-only height cap of the frame (only specs that set it change).
	compactMaxHeight: number?,
	-- CM2-LAYOUT5 A3 D3: a light panel that ends above the action tile row (moved up, on desktop also shrunk).
	keepTiles: boolean?,
}

export type TabDef = { id: string, labelKey: string, module: string, icon: string? }

export type HudLayout = {
	hud: Box,
	sign: Box,
	pills: { { id: string, box: Box } },
	cashPlus: Box, -- CM2-SHOPAPPEAL-b: the "+" left of the cash pill, Hud-relative
	cashPlusHit: Box, -- CM2-SHOPAPPEAL-b: the "+" tap area, Hud-relative, kept on screen
	rail: Box,
	railButtons: { Box },
	railScrolls: boolean,
	railCanvas: number,
	toast: Box,
	actionBar: Box,
	manager: Box,
}

-- CM2-PCMENU: panel is a screen box; title, close and tiles are relative to the content box (inside the padding).
export type ComputerMenuLayout = {
	panel: Box,
	title: Box,
	close: Box?,
	tiles: { Box },
	tile: number,
	icon: number,
	iconTop: number,
	labelTop: number,
	text: number,
}

export type ManagerLayout = {
	padding: number,
	header: Box,
	title: Box,
	close: Box,
	cash: Box,
	company: Box?,
	tabBar: Box,
	tabs: { Box },
	body: Box,
	tabScrolls: boolean,
	tabIcon: number, -- CM2-HOTFIX1-B: tab icon size in px
	tabText: number, -- CM2-HOTFIX1-B: tab text max size in px (desktop; phones are icon-only)
}

-- CM2-LMFIX: pill is a screen box inside the header slot; badge and value are relative to the pill.
export type ManagerCashLayout = { pill: Box, badge: Box, value: Box, textSize: number }

-- CM2-UIREF-LMb: the Supplier centre (mockup #s4/#p4). Boxes are relative to the page content box.
export type SupplierCentreLayout = {
	order: Box?,
	bar: Box?,
	barPlace: Box?,
	barClear: Box?,
	barTotal: Box?,
	info: Box,
	refresh: Box,
	modeBuy: Box,
	modeSell: Box,
	status: Box,
	list: Box,
	infoCard: Box,
	textSize: number,
}

export type SupplierListLayout = {
	recommend: Box?,
	recButton: Box?,
	recText: Box?,
	cardsTop: number,
	pad: number,
	header: number,
	rowHeight: number,
	rowPitch: number,
	cardHeight: number,
	cardGap: number,
	cardPitch: number,
	name: Box,
	rarity: Box,
	contentHeight: number,
	nameSize: number,
	wide: boolean,
}

export type SupplierSizeRowLayout = {
	sell: Box?,
	max: Box,
	plus: Box,
	qty: Box,
	minus: Box,
	arrow: Box?,
	picture: Box,
	nameLine: Box,
	infoLine: Box,
	height: number,
}

export type SupplierOrderLayout = {
	title: Box,
	lines: Box,
	count: Box,
	clear: Box,
	total: Box,
	placeOrder: Box,
	recentTitle: Box?,
	recent: { Box },
	titleSize: number,
	totalSize: number,
	buttonSize: number,
}

-- CM2-LMSTYLE-0: generic tab layout types (the Supplier tab and the other Lot Manager tabs share them).
export type TabFrameLayout = {
	summary: Box?,
	bar: Box?,
	barPrimary: Box?,
	barSecondary: Box?,
	barTotal: Box?,
	barTotalSize: number,
	info: Box,
	pill: Box,
	actions: { Box },
	status: Box,
	list: Box,
	infoCard: Box,
	textSize: number,
}

export type TabListLayout = {
	banner: Box?,
	bannerButton: Box?,
	bannerText: Box?,
	cardsTop: number,
	pad: number,
	header: number,
	rowHeight: number,
	rowPitch: number,
	cardHeight: number,
	cardGap: number,
	cardPitch: number,
	name: Box,
	tag: Box,
	contentHeight: number,
	nameSize: number,
	stepSize: number,
	qtySize: number,
	bannerTextMax: number,
	wide: boolean,
}

export type TabRowLayout = {
	extra: Box?,
	max: Box,
	plus: Box,
	qty: Box,
	minus: Box,
	arrow: Box?,
	picture: Box,
	nameLine: Box,
	infoLine: Box,
	textSize: number,
	height: number,
}

export type PricingRowLayout = {
	minus5: Box,
	minus1: Box,
	price: Box,
	plus1: Box,
	plus5: Box,
	well: Box,
	picture: Box,
	sentiment: Box,
	wholesale: Box,
	margin: Box,
	sizes: Box,
	height: number,
}

export type StaffRowLayout = {
	hire: Box,
	picture: Box,
	roleLine: Box,
	infoLine: Box,
	text: Box,
	bar: Box?,
	height: number,
}

export type LandListLayout = {
	list: TabListLayout,
	rowsPerCard: number,
	detailsY: number,
	detailsHeight: number,
}

export type LandRowLayout = {
	buy: Box,
	picture: Box,
	statusLine: Box,
	nextLine: Box,
	needs: Box,
	gets: Box,
	height: number,
}

export type TabSummaryLayout = {
	title: Box,
	lines: Box,
	count: Box,
	secondary: Box,
	total: Box,
	primary: Box,
	recentTitle: Box?,
	recent: { Box },
	titleSize: number,
	totalSize: number,
	buttonSize: number,
}

-- CM2-LMTABS: the title and a grid of stat cards (Catalog, Analytics) on a W px wide page.
export type StatGridLayout = {
	title: Box,
	empty: Box,
	cells: { Box },
	icon: Box,
	label: Box,
	value: Box,
	note: Box,
	height: number,
	textSize: number,
	valueSize: number,
	titleSize: number,
}

export type PricingCardLayout = {
	cardHeight: number,
	pitch: number,
	name: Box,
	sentiment: Box,
	wholesaleTypical: Box,
	margin: Box,
	sizes: Box,
	price: Box,
	controlsY: number,
	controlsHeight: number,
}

export type DialogLayout = {
	compact: boolean,
	frame: Box,
	innerWidth: number,
	innerHeight: number,
	list: Box?,
	footer: Box?,
	leftWidth: number,
	rightHeader: Box?,
}

export type TutorialBarLayout = {
	frame: Box,
	text: Box,
	skip: Box,
	showText: boolean,
}

-- Plot picker (CM2-PP): panel and confirm are screen boxes; the panel children are relative to the
-- panel, confirmText/yes/no to the confirm frame.
export type PlotPickerLayout = {
	panel: Box,
	title: Box,
	prevButton: Box,
	nextButton: Box,
	plotNumber: Box,
	status: Box,
	message: Box,
	back: Box,
	choose: Box,
	confirm: Box,
	confirmText: Box,
	yes: Box,
	no: Box,
}

export type StockingBarLayout = {
	frame: Box,
	header: Box,
	reason: Box,
	waiting: Box?,
	garland: Box,
	keyCap: Box?,
	controls: { [string]: Box },
	twoRows: boolean,
}

-- Rotating offer popup (CM2-OFFERPOP): `frame` is a screen box; the children are relative to the padded content.
export type OfferPopupLayout = {
	frame: Box,
	picture: Box,
	from: Box,
	name: Box,
	description: Box,
	price: Box,
	buy: Box,
	close: Box,
	notNow: Box, -- CM2-SHOPAPPEAL-a
	showDescription: boolean,
	chip: Box, -- CM2-SHOPAPPEAL-b: the decor offer's "+X% customers" chip
	chipInFrom: boolean, -- the chip takes the From line (true) or the description (false)
}

-- CM2-COMMBOOST: the community pop-up's boxes (close .. claim relative to the padded frame).
export type CommunityPopupLayout = {
	frame: Box,
	close: Box,
	title: Box,
	body: Box,
	join: Box,
	claim: Box,
	picture: Box?,
}

-- UI colours as RGB tuples; they stay separate from ArtPalette (3D materials).
UiTheme.Colors = {
	-- CM2-VIBE4c: Figma v2 palette (PROVISIONAL look values).
	Panel = { 255, 248, 236 },
	Cream = { 255, 251, 244 },
	Toast = { 255, 251, 244 },
	Row = { 255, 251, 244 },
	ListWell = { 234, 217, 188 },
	SandHover = { 234, 217, 188 },
	Sand = { 244, 230, 204 },
	Selected = { 255, 235, 200 },
	Gold = { 142, 85, 25 },
	GoldText = { 107, 63, 20 },
	Header = { 178, 113, 38 },
	Primary = { 200, 131, 47 },
	Red = { 178, 58, 50 },
	Disabled = { 240, 228, 206 },
	DarkText = { 58, 42, 28 },
	Muted = { 107, 88, 69 },
	Placeholder = { 150, 130, 108 },
	Outline = { 205, 181, 140 },
	Shadow = { 58, 42, 28 },
	Valid = { 95, 138, 90 },
	Brick = { 168, 85, 63 },
	Wood = { 154, 106, 64 },
	PlaqueText = { 255, 243, 223 },
	TextStroke = { 107, 63, 20 },
	PlaqueStroke = { 78, 46, 21 },
	Pine = { 63, 107, 78 },
	-- CM2-LMFIX: mean of art_tab_gold (selected Lot Manager tab), flat fallback and contrast reference
	TabGold = { 240, 178, 52 },
	PineTint = { 220, 235, 221 },
	Snow = { 255, 255, 255 },
	-- Untinted image colour for art icons (CM2-UISCAN).
	ArtTint = { 255, 255, 255 },
} :: { [string]: { number } }

-- CM2-VIBE4c: FredokaOne for Title and Body, Builder Sans SemiBold for the light role.
local FREDOKA = "rbxasset://fonts/families/FredokaOne.json"
local BUILDER = "rbxasset://fonts/families/BuilderSans.json"
UiTheme.Fonts = {
	Title = { family = FREDOKA, weight = "Regular" },
	Body = { family = FREDOKA, weight = "Regular" },
	Light = { family = BUILDER, weight = "SemiBold" },
} :: { [string]: { family: string, weight: string } }
UiTheme.TextSize =
	{ Title = 22, Body = 15, Small = 13, Chip = 16, Input = 16, Arrow = 36, WorldArrow = 40, GoalMin = 10 }

UiTheme.MinTouch = 44
UiTheme.CornerRadius = { Button = 12, Row = 12, Panel = 14 }

-- CM2-VIBE4c skin kit (PROVISIONAL): 9-slice scale, chunky lip, press shift and text outlines in px.
UiTheme.Skin = {
	sliceScale = 0.25,
	compactDecor = 0.5,
	lip = 4,
	pressShift = 2,
	hoverTint = { 244, 244, 244 },
	textOutline = 1.5,
	plaqueOutline = 2.5,
	z = { frame = -2, decor = -1, skin = 0, text = 1, icon = 2 },
}

-- CM2-VIBE4d festive window chrome (PROVISIONAL): px at full size; on compact screens every value except
-- outsetCompact is scaled by Skin.compactDecor. plaque* and close* belong to the desktop title plaque across
-- the top edge and the Close on the corner (amendment 2026-11-28).
UiTheme.Festive = {
	outset = 8,
	outsetCompact = 4,
	ring = 12,
	-- CM2-HUDSIGN: px the HUD sign's frame reaches below its content.
	signOutsetBottom = 4,
	shadowSpread = 24,
	shadowDrop = 6,
	snowHeight = 24,
	-- CM2-UIPOLISH: px a rail tile's or mini card's snow cap reaches past each side edge (desktop).
	snowOverhang = 2,
	garlandHeight = 20,
	garlandMinWidth = 320,
	plaquePad = 14,
	tileSnow = { 120, 32 },
	tileGarland = { 200, 34 },
	plaqueHeight = 44,
	plaqueOverhang = 22,
	plaqueMaxWidth = 360,
	-- CM2-PLAQUE: px of rounding room so a measured title never truncates in its plaque.
	plaqueSlack = 2,
	closeSize = 44,
	closeOut = 8,
	-- Header-row items beside the Title start this many px below the top of the content (clear of the plaque's lower half).
	plaqueClear = 12,
}

-- CM2-VIBE4d image icons on buttons and labels (PROVISIONAL): px of the icon, its inset from the control edge
-- and the gap to the text; the Compact values apply on phones. badgePad grows a badge behind an icon.
UiTheme.Icon = {
	left = 20,
	leftCompact = 16,
	top = 18,
	pad = 10,
	padCompact = 8,
	gap = 8,
	gapCompact = 6,
	badgePad = 6,
	-- CM2-UIREF-ICONS3: the corner art (Advent doors) in px and its inset from the control corner (PROVISIONAL).
	corner = 16,
	cornerInset = 2,
}

-- CM2-UI1 kit tokens (PROVISIONAL): strokes in px, transparencies 0..1.
UiTheme.Style = {
	StrokeControl = 1,
	StrokeSelected = 2,
	StrokeCard = 1,
	StrokeTransparency = 0,
	GradientBottom = 0.96,
	ShadowOffset = 3,
	ShadowTransparency = 0.82,
	DimTransparency = 0.45,
	HeaderInset = 2,
}

-- CM2-UIFIX (PROVISIONAL): every heading is Bold 22 with no stroke (a stroke fills the letters on cream).
UiTheme.Heading = { role = "Title", textSize = UiTheme.TextSize.Title, stroke = 0 }
-- Desktop rail: px between the rail edge and its buttons, room for the 2 px Border stroke and the hover scale.
UiTheme.RailInset = 6
-- CM2-ADVTILE (PROVISIONAL): px height of a HUD tile's snow cap on desktop (compact scales by Skin.compactDecor).
UiTheme.TileSnowHeight = 10
UiTheme.RailScrollBar = 4
-- Rail buttons at least this wide use the Body text size; narrower (phone overflow) cells shrink the text.
UiTheme.RailFullWidth = 100
UiTheme.RailTextMin = 9
function UiTheme.railTextSize(width: number): number
	return if width >= UiTheme.RailFullWidth then UiTheme.TextSize.Body else UiTheme.TextSize.Small
end
-- CM2-KID2 (PROVISIONAL): the buttons of the lot computer tray and the page each one is on.
UiTheme.ComputerPage = {
	LotManagerButton = "Main",
	ComputerSettingsButton = "Main",
	SavesButton = "Settings",
	TeamButton = "Settings",
	FinderButton = "Settings",
	MusicButton = "Settings",
	ComputerBackButton = "Settings",
} :: { [string]: string }
-- CM2-KID2 (PROVISIONAL): seconds the sign details stay open after a tap.
UiTheme.SignDetailsSeconds = 6
-- CM2-PCMENU (PROVISIONAL): the lot computer menu window. tile / gap / pad / edge / titleH / titleGap / text in px;
-- iconShare and iconTopShare are shares of the tile; close is the phone corner close; art maps a tile to its
-- UiAssets piece; tutorialPath is where the tutorial finds the Lot Manager tile.
UiTheme.ComputerMenu = {
	regular = { tile = 180, minTile = 140, gap = 20, pad = 12, edge = 12, titleH = 30, titleGap = 16, text = 20 },
	compact = { tile = 96, minTile = 88, gap = 10, pad = 12, edge = 8, titleH = 44, titleGap = 8, text = 14 },
	iconShare = 0.6,
	iconTopShare = 0.08,
	close = 44,
	labelPad = 4,
	-- CM2-ADVTILE: art_-prefixed piece names (the un-prefixed names never matched a UiAssets piece).
	art = {
		LotManagerButton = "art_tile_lotmanager",
		ComputerSettingsButton = "art_tile_settings",
		-- CM2-PCSETICONS: the Settings page tiles.
		SavesButton = "art_emblem_save",
		TeamButton = "art_team_3",
		ComputerBackButton = "art_arrow_left",
		FinderButton = "art_settings_find_players",
		MusicButton = "art_settings_sound",
	} :: { [string]: string },
	-- CM2-PCSETICONS: existing piece a tile shows until its own art is uploaded (never a flat glyph).
	artFallback = {
		FinderButton = "art_team_1",
		MusicButton = "art_icon_radio",
	} :: { [string]: string },
	tutorialPath = { "HudRailUI", "ComputerTray", "LotManagerButton" } :: { string },
}

-- Times in seconds, scales as UIScale values.
UiTheme.Motion = {
	hoverScale = 1.05,
	hoverTime = 0.15,
	pressScale = 0.95,
	pressTime = 0.08,
	releaseTime = 0.15,
	openScale = 0.95,
	openTime = 0.18,
	closeTime = 0.12,
	toastTime = 0.2,
	toastSlide = 12,
	tabTime = 0.2,
	indicatorHeight = 4,
	-- CM2-UICLIP (PROVISIONAL): cap in px on the total hover growth of a control (any anchor).
	hoverGrowMax = 3,
}

-- CM2-UICLIP (PROVISIONAL): px kept free inside every clipping list, page and bar: selected stroke,
-- capped hover growth and 2 px margin (Back overshoot).
UiTheme.ClipInset = math.max(UiTheme.Style.StrokeSelected + UiTheme.Motion.hoverGrowMax + 2, 8)

-- Padding of a clipping container: I on every side, the right side also holds the scroll bar.
function UiTheme.clipPadding(scrollBar: number): { left: number, right: number, top: number, bottom: number }
	local inset = UiTheme.ClipInset
	return { left = inset, right = inset + scrollBar, top = inset, bottom = inset }
end

-- Engine content on every client: no asset ID, upload or licence (CM2-UI1 deviation from 22a (b)).
UiTheme.ClickSound = { id = "rbxasset://sounds/volume_slider.ogg", volume = 0.5 }

function UiTheme.fontFace(role: string): Font
	local font = UiTheme.Fonts[role]
	return Font.new(font.family, Enum.FontWeight[font.weight])
end
UiTheme.CompactHeight = 520
UiTheme.CompactWidth = 720

-- World billboard layouts (CM2-UVF2, PROVISIONAL): w/h in px, height in studs above the adornee.
UiTheme.WorldLabels = {
	Bay = {
		w = 200,
		h = 28,
		textSize = UiTheme.TextSize.Small,
		wrap = false,
		height = 5,
		stagger = 0,
		maxDistance = 60,
	},
	DisplayTree = {
		w = 220,
		h = 44,
		textSize = UiTheme.TextSize.Small,
		wrap = true,
		height = 1.0, -- studs above the tree top (CM2-12W)
		stagger = 0,
		maxDistance = 40,
	},
	CarNumber = {
		w = 130,
		h = 30,
		textSize = UiTheme.TextSize.Chip,
		wrap = false,
		height = 6,
		stagger = 0,
		maxDistance = 60,
	},
	PickupOrder = {
		w = 240,
		h = 30,
		textSize = UiTheme.TextSize.Body,
		wrap = false,
		height = 1.5, -- studs above the tree top (CM2-12W)
		stagger = 2,
		maxDistance = 60,
	},
	Speech = {
		w = 170,
		h = 30,
		textSize = UiTheme.TextSize.Body,
		wrap = false,
		height = 3,
		stagger = 0,
		maxDistance = 60,
	},
	-- CM2-LIVEFIX1: the VIP guest's badge (scaled text, textSize is its cap).
	Vip = {
		w = 300,
		h = 34,
		textSize = UiTheme.TextSize.Body,
		wrap = false,
		height = 3,
		stagger = 0,
		maxDistance = 60,
	},
} :: { [string]: WorldLabelLayout }

-- The lot sign's SurfaceGuis (CM2-G15, PROVISIONAL): sizes in px, maxDistance in studs.
UiTheme.LotSign = {
	pixelsPerStud = 40,
	nameMaxTextSize = 34,
	nameMinTextSize = 14,
	lineTextSize = 28,
	padding = 8,
	maxDistance = 120,
}

-- The entrance gate's name board (CM2-GATEW, PROVISIONAL): SurfaceGui density, distance, text sizes.
UiTheme.LotGate = {
	pixelsPerStud = 40,
	nameMaxTextSize = 60,
	nameMinTextSize = 18,
	padding = 10,
	maxDistance = 150,
}

-- Map signs and leaderboard titles (CM2-10W, PROVISIONAL): SurfaceGui density, distance, text sizes.
UiTheme.MapSign = {
	pixelsPerStud = 40,
	maxDistance = 150,
	maxTextSize = 72,
	minTextSize = 14,
}

-- Leaderboard screens on the square (CM2-G12b, PROVISIONAL): SurfaceGui density and distance,
-- row layout in px on the 440 x 400 canvas (Screen 11 x 10 studs).
UiTheme.Leaderboard = {
	pixelsPerStud = 40,
	maxDistance = 150,
	padding = 12,
	rowHeight = 32,
	youGap = 10,
	rankWidth = 48,
	valueWidth = 140,
	textSize = 22,
}

-- The Lot Manager tabs in the OBSERVED order (REFERENCE_GAME_LIVE_TEST section 4).
UiTheme.LotManagerTabs = {
	{ id = "Supplier", labelKey = "tabSupplier", module = "SupplierTab", icon = "supplier" },
	{ id = "Catalog", labelKey = "catalog", module = "CatalogTab", icon = "catalog" },
	{ id = "Pricing", labelKey = "pricing", module = "PricingTab", icon = "pricing" },
	{ id = "Employees", labelKey = "employees", module = "EmployeesTab", icon = "employees" },
	{ id = "Land", labelKey = "land", module = "LandTab", icon = "land" },
	{ id = "Analytics", labelKey = "analytics", module = "AnalyticsTab", icon = "analytics" },
} :: { TabDef }

-- CM2-UIREF-ICONSb: UI v2 skin name -> the owner's illustrated skin piece (UiAssets name). UiSkins shows the
-- art once it is ready, the v2 piece until then, the flat code look until either is. Skins not listed keep v2.
UiTheme.ArtSkins = {
	window_frame = "art_window_frame",
	card_lip = "art_card_small",
	card_lip_active = "art_tab_gold",
	btn_primary = "art_btn_gold",
	btn_primary_pressed = "art_btn_gold",
	btn_secondary = "art_btn_cream",
	btn_secondary_pressed = "art_btn_cream",
	btn_close = "art_btn_red",
	pill_lip = "art_pill_card",
	garland_tile = "art_garland_strip",
	snow_tile = "art_snow_strip",
	plaque = "art_title_plaque",
	-- CM2-UIREF-ICONS2: the desktop corner close shows art_btn_x, then the square art_btn_close, then btn_close.
	btn_close_corner = "art_btn_x",
	btn_close_square = "art_btn_close",
	-- CM2-ADVTILE: the HUD tile snow cap (rounded ends and drips; 9-slice).
	snow_cap = "art_snow_cap",
	-- CM2-OWNEDART: the green "Owned" button (UiStyle.buttonSkin only picks it once the art is ready).
	btn_owned = "art_btn_owned",
	-- CM2-HOTFIX1-B: the green "go" button (UiStyle.buttonSkin only picks it once the art is ready).
	-- CM2-ART22: the big green pill of Batch 22 (was art_btn_green).
	btn_go = "art_btn_big_green",
	-- CM2-ART22: the big wood pill of Batch 22 (UiStyle.buttonSkin only picks it once the art is ready).
	btn_wood = "art_btn_big_wood",
} :: { [string]: string }

-- Skin name -> the next skin name tried when its art is not ready (default: the name's own v2 piece).
UiTheme.SkinFallback = {
	btn_close_corner = "btn_close_square",
	btn_close_square = "btn_close",
	-- CM2-ADVTILE: the strip art, then the v2 strip.
	snow_cap = "snow_tile",
} :: { [string]: string }

-- Art pieces that draw the close X themselves (the control then hides its own X icon and glyph).
UiTheme.CloseArt = {
	art_btn_x = true,
	art_btn_close = true,
} :: { [string]: boolean }

-- The art piece (nil without art) and the next skin name (the v2 piece name, or the next art skin) for a skin name.
function UiTheme.skinPieces(name: string): (string?, string)
	return UiTheme.ArtSkins[name], UiTheme.SkinFallback[name] or name
end

-- CM2-UIREF-ICONS: icon name (as passed to UiKit icons) -> the owner's illustrated piece (UiAssets name).
UiTheme.ArtIcons = {
	shop = "art_tile_shop",
	quests = "art_tile_quests",
	gift = "art_tile_gamepass",
	layout = "art_tile_layout",
	decorate = "art_tile_decorate",
	supplier = "art_tab_supplier",
	catalog = "art_tab_catalog",
	pricing = "art_tab_pricing",
	employees = "art_tab_employees",
	land = "art_tab_land",
	analytics = "art_tab_analytics",
	emblem = "art_emblem_save",
	cash = "art_icon_cash",
	reputation = "art_icon_reputation",
	arrowleft = "art_arrow_left",
	arrowright = "art_arrow_right",
	barn = "art_barn",
	-- CM2-UIREF-ICONS2
	statusdone = "art_status_done",
	statusno = "art_status_no",
	statusopen = "art_status_open",
	statuslocked = "art_status_locked",
	trash = "art_btn_trash",
	rename = "art_btn_rename",
	treedouglas = "art_tree_douglas",
	treefraser = "art_tree_fraser",
	treenoble = "art_tree_noble",
	treespruce = "art_tree_spruce",
	timer = "art_icon_timer",
	hot = "art_icon_hot",
	order = "art_icon_order",
	team1 = "art_team_1",
	team2 = "art_team_2",
	team3 = "art_team_3",
	team4 = "art_team_4",
	-- CM2-UIREF-ICONS3
	staffcashier = "art_staff_cashier",
	staffworker = "art_staff_worker",
	staffmanager = "art_staff_manager",
	moodbargain = "art_mood_bargain",
	moodfair = "art_mood_fair",
	moodpricey = "art_mood_pricey",
	moodtoohigh = "art_mood_toohigh",
	adventdoor = "art_advent_door",
	adventspecial = "art_advent_special",
	-- CM2-STORM: the snowstorm banner (no IconFallback entry)
	storm = "art_icon_storm",
	-- CM2-PLACEICONS
	barrotate = "art_btn_rotate",
	barrow = "art_btn_row",
	barreturn = "art_btn_return",
	barplace = "art_btn_place",
	bargapless = "art_btn_gap_less",
	bargapmore = "art_btn_gap_more",
	bardone = "art_status_done",
	-- CM2-ADVTILE
	tileadvent = "art_tile_advent",
	tileevent = "art_tile_event",
	-- CM2-ADVART
	adventwreath = "art_advent_wreath",
	-- CM2-EVENTART
	eventadvent1 = "art_event_candlelight",
	eventadvent2 = "art_event_frost",
	eventadvent3 = "art_event_fair",
	eventadvent4 = "art_event_christmaseve",
} :: { [string]: string }

-- CM2-SEASON2-c: icon name -> a winter piece not cut yet (Batches 18-20). iconPieces treats it as
-- art; until it is ready the icon falls back to its IconFallback glyph.
UiTheme.PendingArt = {
	good_firewood_bundle = "art_good_firewood_bundle",
	good_wool_scarf = "art_good_wool_scarf",
	good_snow_shovel = "art_good_snow_shovel",
	good_wooden_sled = "art_good_wooden_sled",
	good_knit_mittens = "art_good_knit_mittens",
	good_snow_boots = "art_good_snow_boots",
	good_ice_skates = "art_good_ice_skates",
	good_snowshoes = "art_good_snowshoes",
	good_winter_jacket = "art_good_winter_jacket",
	good_toboggan = "art_good_toboggan",
	good_ski_set = "art_good_ski_set",
	good_snowboard = "art_good_snowboard",
	good_sparkler_box = "art_good_sparkler_box",
	good_rocket_bundle = "art_good_rocket_bundle",
	good_firework_fountain = "art_good_firework_fountain",
	good_firework_battery = "art_good_firework_battery",
	eventnewyear = "art_event_newyear",
	eventicefestival = "art_event_icefestival",
	eventsnowgames = "art_event_snowgames",
} :: { [string]: string }

-- Icon name -> the tinted v2 icon key shown until the art is ready (default: the name itself).
-- trash, rename, order and team1..4 have no tinted piece (no entry): text as today.
UiTheme.IconFallback = {
	layout = "row",
	decorate = "decor",
	emblem = "tree",
	catalog = "tree",
	barn = "lotmanager",
	statusdone = "place",
	statusopen = "place",
	statuslocked = "place",
	statusno = "close",
	treedouglas = "tree",
	treefraser = "tree",
	treenoble = "tree",
	treespruce = "tree",
	timer = "clock",
	hot = "chevronleft",
	-- CM2-UIREF-ICONS3: mood faces and Advent art have no tinted piece (no entry): text as today.
	staffcashier = "employees",
	staffworker = "employees",
	staffmanager = "employees",
	-- CM2-PLACEICONS: the placement bar icons fall back to today's tinted icon.
	barrotate = "rotate",
	barrow = "row",
	barreturn = "returnbay",
	barplace = "place",
	bargapless = "minus",
	bargapmore = "plus",
	bardone = "close",
	-- CM2-ADVTILE
	tileadvent = "calendar",
	tileevent = "event",
	-- CM2-ADVART
	adventwreath = "calendar",
	-- CM2-EVENTART
	eventadvent1 = "event",
	eventadvent2 = "event",
	eventadvent3 = "event",
	eventadvent4 = "event",
	-- CM2-SEASON2-c: winter goods and New Year events
	good_firewood_bundle = "gift",
	good_wool_scarf = "gift",
	good_snow_shovel = "gift",
	good_wooden_sled = "gift",
	good_knit_mittens = "gift",
	good_snow_boots = "gift",
	good_ice_skates = "gift",
	good_snowshoes = "gift",
	good_winter_jacket = "gift",
	good_toboggan = "gift",
	good_ski_set = "gift",
	good_snowboard = "gift",
	good_sparkler_box = "gift",
	good_rocket_bundle = "gift",
	good_firework_fountain = "gift",
	good_firework_battery = "gift",
	eventnewyear = "event",
	eventicefestival = "event",
	eventsnowgames = "event",
} :: { [string]: string }

-- CM2-EVENTART: event id -> its header icon name; pack item key -> its picture; community and VIP art.
UiTheme.EventHeaderArt = {
	Advent1 = "eventadvent1",
	Advent2 = "eventadvent2",
	Advent3 = "eventadvent3",
	Advent4 = "eventadvent4",
	-- CM2-SEASON2-c
	NewYear = "eventnewyear",
	IceFestival = "eventicefestival",
	SnowGames = "eventsnowgames",
} :: { [string]: string }
UiTheme.EventPackArt = {
	CandlelightPack = "art_event_candlelight",
	FrostPack = "art_event_frost",
	FairPack = "art_event_fair",
	ChristmasEvePack = "art_event_christmaseve",
	-- CM2-SEASON2-c
	CountdownPack = "art_event_newyear",
	IceFestivalPack = "art_event_icefestival",
	SnowGamesPack = "art_event_snowgames",
} :: { [string]: string }
UiTheme.CommunityArt = "art_community_boost"
UiTheme.VipToastArt = "art_vip_guest"
UiTheme.SeasonToastArt = "art_season_winter" -- CM2-SEASON2-c

-- The event window's header icon: the running event's picture once ready, else the event tile art, else "event".
function UiTheme.eventHeaderIcon(eventId: any, ready: (piece: string) -> boolean): string
	local name = if type(eventId) == "string" then UiTheme.EventHeaderArt[eventId] else nil
	local art = if name ~= nil then (UiTheme.iconPieces(name)) else nil
	if name ~= nil and art ~= nil and ready(art) then
		return name
	elseif ready("art_tile_event") then
		return "tileevent"
	end
	return "event"
end

-- A pack row's picture key once ready, else nil (the row keeps today's look).
function UiTheme.eventPackArt(itemKey: any, ready: (piece: string) -> boolean): string?
	local key = if type(itemKey) == "string" then UiTheme.EventPackArt[itemKey] else nil
	if key ~= nil and ready(key) then
		return key
	end
	return nil
end

-- CM2-UIREF-ICONS2: species id -> its illustrated tree icon name; team size -> its icon name.
UiTheme.SpeciesIcons = {
	DouglasFir = "treedouglas",
	FrasierFir = "treefraser",
	NobleFir = "treenoble",
	BlueSpruce = "treespruce",
	BalsamFir = "treebalsam", -- CM2-TREEICONS
	NorwaySpruce = "treenorway", -- CM2-TREEICONS
	EasternWhitePine = "treewhitepine", -- CM2-TREEICONS
	ConcolorFir = "treeconcolor", -- CM2-TREEICONS
	SerbianSpruce = "treeserbian", -- CM2-TREEICONS
	NordmannFir = "treenordmann", -- CM2-TREEICONS
	KoreanFir = "treekorean", -- CM2-TREEICONS
	SpanishFir = "treespanish", -- CM2-TREEICONS
	GoldenSpruce = "treegolden", -- CM2-TREEICONS
	BlueIceCypress = "treecypress", -- CM2-TREEICONS
	WeepingBlueAtlasCedar = "treecedar", -- CM2-TREEICONS
	GiantNobleFir = "treegiantnoble", -- CM2-TREEICONS
	FrostcrownFir = "treefrostcrown", -- CM2-V2-SPT
	HollyberrySpruce = "treehollyberry", -- CM2-V2-SPT
	CandlelightFir = "treecandlelight", -- CM2-EVENTROBUX
	StarlightSpruce = "treestarlight", -- CM2-EVENTROBUX
	SnowberryPine = "treesnowberry", -- CM2-EVENTROBUX
} :: { [string]: string }
-- CM2-TREEICONS: the 5 Robux trees show their uploaded product pictures, the 12 others their Batch 24/25
-- pieces once uploaded; every one shows the tree glyph until its picture is ready.
UiTheme.PendingArt.treebalsam = "art_tree_balsam"
UiTheme.PendingArt.treenorway = "art_tree_norway"
UiTheme.PendingArt.treewhitepine = "art_tree_whitepine"
UiTheme.PendingArt.treeconcolor = "art_tree_concolor"
UiTheme.PendingArt.treeserbian = "art_tree_serbian"
UiTheme.PendingArt.treenordmann = "art_tree_nordmann"
UiTheme.PendingArt.treekorean = "art_tree_korean"
UiTheme.PendingArt.treespanish = "art_tree_spanish"
UiTheme.PendingArt.treegolden = "art_tree_golden"
UiTheme.PendingArt.treecypress = "art_tree_cypress"
UiTheme.PendingArt.treecedar = "art_tree_cedar"
UiTheme.PendingArt.treegiantnoble = "art_tree_giantnoble"
UiTheme.PendingArt.treefrostcrown = "art_product_TreeFrostcrown"
UiTheme.PendingArt.treehollyberry = "art_product_TreeHollyberry"
UiTheme.PendingArt.treecandlelight = "art_product_EventTreeCandlelight"
UiTheme.PendingArt.treestarlight = "art_product_EventTreeStarlight"
UiTheme.PendingArt.treesnowberry = "art_product_EventTreeSnowberry"
UiTheme.IconFallback.treebalsam = "tree"
UiTheme.IconFallback.treenorway = "tree"
UiTheme.IconFallback.treewhitepine = "tree"
UiTheme.IconFallback.treeconcolor = "tree"
UiTheme.IconFallback.treeserbian = "tree"
UiTheme.IconFallback.treenordmann = "tree"
UiTheme.IconFallback.treekorean = "tree"
UiTheme.IconFallback.treespanish = "tree"
UiTheme.IconFallback.treegolden = "tree"
UiTheme.IconFallback.treecypress = "tree"
UiTheme.IconFallback.treecedar = "tree"
UiTheme.IconFallback.treegiantnoble = "tree"
UiTheme.IconFallback.treefrostcrown = "tree"
UiTheme.IconFallback.treehollyberry = "tree"
UiTheme.IconFallback.treecandlelight = "tree"
UiTheme.IconFallback.treestarlight = "tree"
UiTheme.IconFallback.treesnowberry = "tree"

UiTheme.TeamSizeIcons = {
	Solo = "team1",
	Duo = "team2",
	Trio = "team3",
	Quad = "team4",
} :: { [string]: string }

-- CM2-UIREF-ICONS3: staff role -> its icon name; Pricing sentiment key -> its mood face; Advent door kind -> corner art.
UiTheme.StaffIcons = {
	Cashier = "staffcashier",
	LotWorker = "staffworker",
	LotManager = "staffmanager",
	Netter = "staffworker", -- CM2-NET3: reuses the worker icon
	LotWorker2 = "staffworker", -- CM2-STAFF2
	Cashier2 = "staffcashier", -- CM2-G9d-b
	Cashier3 = "staffcashier", -- CM2-G9d-b
} :: { [string]: string }

-- CM2-LMSTYLE-c: Land card kind -> its picture icon.
UiTheme.LandIcons = {
	LotExpansion = "land",
	Parking = "land",
	HQ = "barn",
	Workshop = "decorate",
	ElectricNetter = "staffworker", -- CM2-NET4
	Rebirth = "cash", -- CM2-REBIRTH
} :: { [string]: string }

UiTheme.SentimentIcons = {
	Bargain = "moodbargain",
	Fair = "moodfair",
	Pricey = "moodpricey",
	TooHigh = "moodtoohigh",
} :: { [string]: string }

UiTheme.AdventIcons = {
	door = "adventdoor",
	special = "adventspecial",
} :: { [string]: string }

-- CM2-ADVART (PROVISIONAL): door state -> its illustrated door piece; the owner backdrop board and its layout numbers.
UiTheme.AdventDoorArt = {
	closed = "art_advent_door_closed",
	ready = "art_advent_door_ready",
	opened = "art_advent_door_opened",
	missed = "art_advent_door_closed", -- CM2-ADVRULES: the closed art, tinted grey
	before = "art_advent_door_closed", -- CM2-ADVNEW: plain past door, untinted
	special = "art_advent_special",
} :: { [string]: string }

UiTheme.AdventBoard = {
	piece = "art_advent_backdrop",
	aspect = 1024 / 672,
	inner = { left = 0.056, top = 0.138, right = 0.944, bottom = 0.934 },
	inset = 4,
	gap = 6,
	scrollBar = 6,
	columns = { 6, 4, 3 },
	plate = { 30, 22, 16 }, -- w, h, text
	plateCompact = { 24, 18, 12 },
	badge = 24,
	artInset = 4,
	readyScale = 1.08,
	pulseScale = 0.04,
	pulseTime = 0.9,
	missedTint = { 150, 150, 150 }, -- CM2-ADVRULES: RGB multiplied onto the closed-door art
}

export type AdventBoardLayout = {
	art: boolean,
	board: Box,
	grid: Box,
	columns: number,
	cellW: number,
	cellH: number,
	canvasHeight: number,
}

-- "opened" if bit door-1 of `opened` is set, "ready" if it is today's door, "missed" if its day
-- has passed (CM2-ADVRULES), "before" if it passed before the profile's first day `firstDay`
-- (CM2-ADVNEW, display only), else "closed" (today 0 keeps every unopened door closed).
function UiTheme.adventDoorState(door: number, today: number, opened: number, firstDay: number?): string
	if bit32.band(opened, bit32.lshift(1, door - 1)) ~= 0 then
		return "opened"
	elseif door == today then
		return "ready"
	elseif door < today and firstDay ~= nil and door < firstDay then
		return "before"
	elseif door < today then
		return "missed"
	end
	return "closed"
end

-- Boxes relative to the list. Without art the grid fills the list as before (cell 0 = the caller's own cell size).
function UiTheme.adventBoardLayout(list: Box, art: boolean): AdventBoardLayout
	if not art then
		return {
			art = false,
			board = { x = 0, y = 0, w = list.w, h = list.h },
			grid = { x = 0, y = 0, w = list.w, h = list.h },
			columns = 6,
			cellW = 0,
			cellH = 0,
			canvasHeight = 0,
		}
	end
	local b = UiTheme.AdventBoard
	local bw = math.min(list.w, math.floor(list.h * b.aspect))
	local bh = math.floor(bw / b.aspect)
	local board = { x = math.floor((list.w - bw) / 2), y = math.floor((list.h - bh) / 2), w = bw, h = bh }
	local gx = board.x + math.ceil(board.w * b.inner.left) + b.inset
	local gy = board.y + math.ceil(board.h * b.inner.top) + b.inset
	local gr = board.x + math.floor(board.w * b.inner.right) - b.inset
	local gb = board.y + math.floor(board.h * b.inner.bottom) - b.inset
	local grid = { x = gx, y = gy, w = gr - gx, h = gb - gy }
	local cw = grid.w - 2 * UiTheme.ClipInset - b.scrollBar
	local ch = grid.h - 2 * UiTheme.ClipInset
	local columns = 3
	for _, c in ipairs(b.columns) do
		if math.floor((cw - (c - 1) * b.gap) / c) >= UiTheme.MinTouch then
			columns = c
			break
		end
	end
	local cellW = math.floor((cw - (columns - 1) * b.gap) / columns)
	local rows = math.ceil(24 / columns)
	local cellH = math.max(UiTheme.MinTouch, math.min(math.floor((ch - (rows - 1) * b.gap) / rows), cellW))
	return {
		art = true,
		board = board,
		grid = grid,
		columns = columns,
		cellW = cellW,
		cellH = cellH,
		canvasHeight = rows * cellH + (rows - 1) * b.gap,
	}
end

-- CM2-PLACEICONS: placement bar control id -> its icon name.
UiTheme.StockingIcons = {
	Rotate = "barrotate",
	Row = "barrow",
	Store = "barreturn",
	Place = "barplace",
	GapDown = "bargapless",
	GapUp = "bargapmore",
	Done = "bardone",
} :: { [string]: string }

-- The quest claim icon: claimed done, locked, complete place (the claim arrow), else open.
function UiTheme.questStatusIcon(claimed: boolean, locked: boolean, complete: boolean): string
	if claimed then
		return "statusdone"
	elseif locked then
		return "statuslocked"
	elseif complete then
		return "place"
	end
	return "statusopen"
end

-- The art piece (nil without art) and the tinted piece name for an icon name.
-- CM2-SEASON2-c: a PendingArt piece counts as art (shown once ready).
function UiTheme.iconPieces(name: string): (string?, string)
	return UiTheme.ArtIcons[name] or UiTheme.PendingArt[name], "icon_" .. (UiTheme.IconFallback[name] or name)
end

-- The piece an icon shows: the art once ready, else the tinted piece once ready, else nil (CM2-PLACEICONS).
function UiTheme.iconShown(name: string, ready: (piece: string) -> boolean): (string?, boolean)
	local art, tinted = UiTheme.iconPieces(name)
	if art ~= nil and ready(art) then
		return art, true
	elseif ready(tinted) then
		return tinted, false
	end
	return nil, false
end

-- CM2-UIOPEN: the tab id a Studio test hook names (case-insensitive); empty or missing means the first
-- tab (Tree Supplier), an unknown name gives nil.
function UiTheme.lotManagerTabId(name: any): string?
	if name == nil or name == "" then
		return UiTheme.LotManagerTabs[1].id
	end
	if type(name) ~= "string" then
		return nil
	end
	local wanted = string.lower(name)
	for _, tab in ipairs(UiTheme.LotManagerTabs) do
		if string.lower(tab.id) == wanted then
			return tab.id
		end
	end
	return nil
end

-- Picker heightScale 0.92 (CM2-UVF5): the list shows two whole save rows and part of a third (from 724 px safe height with the
-- 22 px plaque overhang of CM2-VIBE4d, which starts the frame lower).
UiTheme.Dialogs = {
	Picker = {
		plaque = true,
		listTop = 60,
		footerHeight = 200,
		minList = 120,
		maxWidth = 480,
		maxHeight = 600,
		widthScale = 0.92,
		heightScale = 0.92,
		compactHeaderInFooter = true,
	},
	DeleteConfirm = {
		listTop = 0,
		footerHeight = 0,
		minList = 0,
		maxWidth = 480,
		maxHeight = 600,
		widthScale = 0.92,
		heightScale = 0.86,
		contentHeight = 246,
		compactContentHeight = 194,
	},
	Team = {
		plaque = true,
		keepTiles = true,
		listTop = 120,
		footerHeight = 148,
		minList = 56,
		maxWidth = 420,
		maxHeight = 560,
		widthScale = 0.92,
		heightScale = 0.8,
		compactTop = 30,
	},
	-- Shop and Event minList 100 (22a3b, PROVISIONAL): one 96 px product row fits on the 780x281 phone.
	Shop = {
		plaque = true,
		keepTiles = true,
		listTop = 92,
		footerHeight = 0,
		compactFooterHeight = 0,
		minList = 100,
		maxWidth = 560,
		maxHeight = 600,
		widthScale = 0.94,
		heightScale = 0.86,
		compactTop = 82,
	},
	Finder = {
		plaque = true,
		listTop = 72,
		footerHeight = 148,
		minList = 64,
		maxWidth = 420,
		maxHeight = 560,
		widthScale = 0.92,
		heightScale = 0.8,
		compactFooterHeight = 148,
		compactTop = 30,
	},
	-- Daily rewards and quests panel (CM2-G11).
	Quests = {
		plaque = true,
		keepTiles = true,
		listTop = 40,
		footerHeight = 52,
		minList = 120,
		maxWidth = 520,
		maxHeight = 600,
		widthScale = 0.92,
		heightScale = 0.86,
	},
	-- CM2-WBCARD: the Welcome back card, about half as tall as wide (phones capped at 200).
	Return = {
		plaque = true,
		listTop = 40,
		footerHeight = 52,
		minList = 96,
		maxWidth = 520,
		maxHeight = 260,
		widthScale = 0.92,
		heightScale = 0.86,
		compactMaxHeight = 200,
	},
	-- CM2-HOTFIX1-B: the VIP window (portrait, "pays 10x" line, Let him shop / Send away).
	Vip = {
		plaque = true,
		listTop = 40,
		footerHeight = 52,
		minList = 96,
		maxWidth = 440,
		maxHeight = 300,
		widthScale = 0.92,
		heightScale = 0.86,
		compactMaxHeight = 220,
	},
	-- Advent calendar panel (CM2-A1): the Quests dialog with room for title and hint.
	Advent = {
		plaque = true,
		keepTiles = true,
		listTop = 64,
		footerHeight = 52,
		minList = 120,
		maxWidth = 640, -- CM2-ADVART: 560 -> 640 (PROVISIONAL)
		maxHeight = 560,
		widthScale = 0.92,
		heightScale = 0.86,
	},
	-- Event shop panel (CM2-45): title, countdown and hint above the item list.
	Event = {
		plaque = true,
		keepTiles = true,
		listTop = 92,
		footerHeight = 52,
		minList = 100,
		maxWidth = 560,
		maxHeight = 600,
		widthScale = 0.94,
		heightScale = 0.86,
	},
	-- CM2-DECO1: decor shop panel, title only above the grid (PROVISIONAL).
	Decor = {
		plaque = true,
		keepTiles = true,
		listTop = 40,
		footerHeight = 52,
		minList = 120,
		maxWidth = 560,
		maxHeight = 600,
		widthScale = 0.94,
		heightScale = 0.86,
	},
	-- Sound panel (CM2-MUSIC, CM2-G18): title, a Music row and an Effects row (value line plus buttons each).
	Music = {
		plaque = true,
		keepTiles = true,
		listTop = 40,
		footerHeight = 52,
		minList = 158,
		maxWidth = 380,
		maxHeight = 290,
		widthScale = 0.92,
		heightScale = 0.6,
	},
	-- HQ radio picker (CM2-RADIO1): title, a grid of five choice tiles (CM2-LIVEFIX1).
	Radio = {
		plaque = true,
		keepTiles = true,
		listTop = 40,
		footerHeight = 24,
		compactFooterHeight = 52,
		minList = 120,
		maxWidth = 560,
		maxHeight = 240,
		widthScale = 0.94,
		heightScale = 0.6,
	},
} :: { [string]: DialogSpec }

-- CM2-LIVEFIX1 (PROVISIONAL): the radio picker's choice tiles fill its list box; gap between tiles, the
-- label strip at the tile bottom, the icon's top/side pad and its size range (px).
UiTheme.RadioTiles = { gap = 8, labelHeight = 28, iconPad = 8, minIcon = 24, maxIcon = 84 }

-- Columns, cell width, cell height and icon size of `count` radio tiles in a w x h box: one row on
-- desktop, three columns on phones (5 tiles reflow to 3 + 2).
function UiTheme.radioTiles(count: number, w: number, h: number, compact: boolean): (number, number, number, number)
	local tiles = UiTheme.RadioTiles
	local cols = if compact then 3 else count
	local rows = math.ceil(count / cols)
	local cellW = math.floor((w - tiles.gap * (cols - 1)) / cols)
	local cellH = math.floor((h - tiles.gap * (rows - 1)) / rows)
	local iconPx = math.clamp(
		math.min(cellW - 2 * tiles.iconPad, cellH - tiles.labelHeight - 2 * tiles.iconPad),
		tiles.minIcon,
		tiles.maxIcon
	)
	return cols, cellW, cellH, iconPx
end

-- Shop category bar (CM2-UVF8): fixed bar, seven tabs share the width; text scales between minText and maxText.
UiTheme.ShopCategoryBar = { gap = 6, maxText = 13, minText = 9 }

-- Save picker row (CM2-UVF4): name, kind and state on their own lines above the buttons. listGap is the space between list entries.
export type SaveRowLayout = {
	height: number,
	padding: number,
	nameTextSize: number,
	nameHeight: number,
	textSize: number,
	kindHeight: number,
	stateHeight: number,
	listGap: number,
}
UiTheme.SaveRow = {
	height = 136,
	padding = 6,
	nameTextSize = 18,
	nameHeight = 36,
	textSize = UiTheme.TextSize.Small,
	kindHeight = 28,
	stateHeight = 16,
	listGap = 8,
} :: SaveRowLayout

-- Snowstorm banner top-centre (CM2-STORM, client/StormBanner.client.lua). PROVISIONAL.
UiTheme.StormBanner = {
	maxWidth = 300,
	height = 48,
	compactMaxWidth = 240,
	compactHeight = 36,
	textSize = 20,
	compactTextSize = 15,
	displayOrder = 9,
	pad = 6,
}

-- Guided tutorial hint bar, arrows and highlight (CM2-49). PROVISIONAL.
UiTheme.TutorialBar = {
	maxWidth = 560,
	height = 56,
	padding = 6,
	skipWidth = 104,
	textSize = 15,
	arrowSize = 56, -- CM2-TUTDROP, PROVISIONAL (was 44)
	arrowGap = 4, -- CM2-TUTDROP, PROVISIONAL
	edgeMargin = 4, -- CM2-TUTDROP, PROVISIONAL
	pulseSeconds = 0.8, -- CM2-TUTDROP, PROVISIONAL
	pulseStrokeMin = 3, -- CM2-TUTDROP, PROVISIONAL
	pulseStrokeMax = 6, -- CM2-TUTDROP, PROVISIONAL
	pulseStrokeStill = 4, -- CM2-TUTDROP, PROVISIONAL
	pulseNudge = 8, -- CM2-TUTDROP, PROVISIONAL
	scrollPad = 12, -- CM2-TUTDROP, PROVISIONAL
	highlightPad = 4,
	worldArrowStuds = 6,
	worldArrowSize = 72, -- CM2-TUT5, PROVISIONAL: the big world pointer
	worldArrowBobStuds = 1, -- CM2-TUT5, PROVISIONAL
	worldArrowBobSeconds = 0.8, -- CM2-TUT5, PROVISIONAL
	refreshSeconds = 0.25,
	doneSeconds = 5,
	confirmSeconds = 3,
	displayOrder = 12,
}

-- CM2-AUDITFIX1b (C-03): the post-tutorial stock coach shows while at most `displayAtMost` free
-- trees stand on the lot, for `showSeconds`, then waits `cooldownSeconds`. PROVISIONAL.
UiTheme.TutorialCoach = table.freeze({ displayAtMost = 2, showSeconds = 20, cooldownSeconds = 90 })

-- CM2-ONB4: progress bar of the ladder goal inside the HUD goal card (PROVISIONAL); `textLeft`
-- is the card's text inset past the goal icon. CM2-HOTFIX1-A: bottom 10 and right 16 keep the bar inside the
-- card frame's lip.
UiTheme.GoalBar = { height = 6, bottom = 10, right = 16, textLeft = 44 }

-- Box of the goal bar in the card's padded content coordinates.
function UiTheme.goalBar(cardW: number, cardH: number): Box
	local config = UiTheme.GoalBar
	return {
		x = 0,
		y = cardH - config.bottom - config.height,
		w = math.max(0, cardW - config.textLeft - config.right),
		h = config.height,
	}
end

-- Bottom padding of the card text while the bar is shown.
function UiTheme.goalTextBottom(): number
	return UiTheme.GoalBar.height + UiTheme.GoalBar.bottom + 2
end

-- CM2-GOALPOP (PROVISIONAL): seconds a new goal pops in the goal card; the red "!" badge on the Quests tile
-- (square `size` px, `inset` px from the tile's top-right corner, `text` px glyph).
UiTheme.GoalBannerSeconds = 6
UiTheme.RailAlert = table.freeze({ size = 24, inset = 2, text = 16 })

-- CM2-AUDITFIX1c (C-06): a rail tile's claim count. Regular tiles put it in the label (true); compact tiles keep
-- the plain label and show the count (at most 99) in the red circle.
function UiTheme.railCount(compact: boolean, count: number): (boolean, string?)
	if not compact then
		return count > 0, nil
	end
	if count > 0 then
		return false, tostring(math.min(count, 99))
	end
	return false, nil
end

-- CM2-DECO1: the Decor tile on the lot computer's main page, its art icon (tinted fallback
-- "decor") and the decor shop grid (PROVISIONAL): cell / compactCell / gap in px, pictureShare
-- of the cell height for the model picture, at most maxCols columns.
UiTheme.ComputerPage.DecorButton = "Main"
UiTheme.ArtIcons.decorshop = "art_icon_decor_shop"
UiTheme.IconFallback.decorshop = "decor"
-- CM2-LIVEFIX1: the HQ radio's Batch 21 pieces (uploaded with PC-57) and the glyphs shown if one is not ready.
UiTheme.PendingArt.radiojolly = "art_radio_jolly"
UiTheme.PendingArt.radiocalm = "art_radio_calm"
UiTheme.PendingArt.radiodreamy = "art_radio_dreamy"
UiTheme.PendingArt.radiomerry = "art_radio_merry"
UiTheme.PendingArt.radiooff = "art_radio_off"
UiTheme.PendingArt.radioheader = "art_radio_header"
UiTheme.IconFallback.radiojolly = "music"
UiTheme.IconFallback.radiocalm = "tree"
UiTheme.IconFallback.radiodreamy = "night"
UiTheme.IconFallback.radiomerry = "gift"
UiTheme.IconFallback.radiooff = "close"
UiTheme.IconFallback.radioheader = "music"
-- CM2-HOTFIX1-B: the VIP window's pieces (Batch 23, CM2-ART22) and the glyphs shown until they are ready.
UiTheme.PendingArt.vipportrait = "art_vip_portrait"
UiTheme.PendingArt.vipshop = "art_vip_shop"
UiTheme.PendingArt.vipsendaway = "art_vip_send_away"
UiTheme.IconFallback.vipportrait = "employees"
UiTheme.IconFallback.vipshop = "shop"
UiTheme.IconFallback.vipsendaway = "chevronleft"
-- CM2-ART22: the VIP window portrait's icon size in px (Batch 23 art; the glyph keeps the same box).
UiTheme.VipPortraitIcon = 64

-- CM2-ART22: the daily-reward day tiles (Batch 22, 9-slice). A claimed day shows the tick, the day to claim
-- now the bow, the last day of the streak the gift, every other day the plain tile.
UiTheme.DailyTileArt = table.freeze({
	normal = "art_day_tile",
	today = "art_day_tile_today",
	claimed = "art_day_tile_claimed",
	big = "art_day_tile_big",
})

-- The day tile piece for day `index` of `dayCount` (claimed wins over today, today over the last day's gift).
function UiTheme.dailyTilePiece(index: number, nextDay: number, claimable: boolean, dayCount: number): string
	local art = UiTheme.DailyTileArt
	if index < nextDay then
		return art.claimed
	elseif index == nextDay and claimable then
		return art.today
	elseif index == dayCount then
		return art.big
	end
	return art.normal
end

-- CM2-ART22: 9-slice pieces drawn at one uniform scale fitted to the target (no stretched edge bands; the
-- day tiles carry their bow and gift in the top band). The targets keep the piece's aspect (square tiles).
UiTheme.SkinFit = table.freeze({
	art_day_tile = true,
	art_day_tile_today = true,
	art_day_tile_claimed = true,
	art_day_tile_big = true,
})

-- SliceScale that draws a pixelWidth x pixelHeight image uniformly inside a width x height target.
function UiTheme.fitSliceScale(width: number, height: number, pixelWidth: number, pixelHeight: number): number
	if pixelWidth <= 0 or pixelHeight <= 0 then
		return 0
	end
	return math.max(0, math.min(width / pixelWidth, height / pixelHeight))
end
-- CM2-LIVEFIX1: cell is the minimum cell width (the grid stretches cells to fill the width), bodyExtra
-- the px of the cell height below a square, badgeHeight the "+X% customers" chip height.
UiTheme.DecorShopGrid =
	{ cell = 150, compactCell = 120, gap = 10, pictureShare = 0.55, bodyExtra = 90, badgeHeight = 34, maxCols = 3 }

-- Columns of the decor shop grid for a grid `width` in px.
function UiTheme.decorShopColumns(width: number, compact: boolean): number
	local grid = UiTheme.DecorShopGrid
	local cell = if compact then grid.compactCell else grid.cell
	return math.clamp(math.floor((width + grid.gap) / (cell + grid.gap)), 1, grid.maxCols)
end

-- CM2-LIVEFIX1: columns, cell width and cell height of the decor grid for its inner width (clip padding
-- already taken off); the cells share the width.
function UiTheme.decorShopCell(inner: number, compact: boolean): (number, number, number)
	local grid = UiTheme.DecorShopGrid
	local cols = UiTheme.decorShopColumns(inner, compact)
	local cellW = math.floor((inner - grid.gap * (cols - 1)) / cols)
	return cols, cellW, cellW + grid.bodyExtra
end

-- CM2-DECORBADGE: the glowing gold "+X% customers" pill on decor cells (PROVISIONAL look values,
-- px and seconds). artKey is the owner's picture (CM2-DECORBADGE-ART), frameSkin the gold fallback.
UiTheme.DecorBadge = { -- CM2-DECORBADGE
	height = 30,
	inset = 6,
	bottomGap = 4,
	glowPad = 4,
	glowTransparency = 0.55,
	pulseScale = 1.05,
	pulseTime = 1.2,
	maxText = 18,
	minText = 10,
	outline = 2,
	textStroke = 1.5,
	artKey = "art_decor_badge",
	frameSkin = "btn_primary",
}

-- The skin for the badge plate: the owner's picture once it is ready, else the gold button skin.
function UiTheme.decorBadgeSkin(artReady: boolean): string
	return if artReady then UiTheme.DecorBadge.artKey else UiTheme.DecorBadge.frameSkin
end

UiTheme.TutorialTrail = { -- CM2-ONB3B, PROVISIONAL
	width = 1.6, -- CM2-TUT5, PROVISIONAL (was 1.2)
	lift = 0.3,
	transparency = 0.35,
	lightEmission = 1,
	segments = 10,
	colorName = "Primary",
}

UiTheme.FirstSaleBurst = { -- CM2-ONB3B, PROVISIONAL
	coins = 12,
	coinSize = 18,
	coinColorName = "Primary",
	spreadMin = 120,
	spreadMax = 220,
	spreadSeconds = 0.35,
	flySeconds = 0.6,
	confetti = 30,
	confettiSize = { 8, 14 },
	confettiSeconds = 1.6,
	confettiColorNames = { "Red", "Primary", "Valid", "Cream", "Pine" },
	rollSeconds = 1.2,
	zIndex = 50,
}

-- The cash figure while it rolls up (CM2-ONB3B): ease-out cubic from `from` to `to`.
function UiTheme.rolledValue(from: number, to: number, alpha: number): number
	local a = math.clamp(alpha, 0, 1)
	local e = 1 - (1 - a) ^ 3
	return math.floor(from + (to - from) * e + 0.5)
end

-- CM2-ADVREVEAL, PROVISIONAL: the centre-screen reveal card when an Advent door opens (px).
UiTheme.AdventReveal = {
	displayOrder = 40,
	width = 320,
	height = 300,
	compactWidth = 260,
	compactHeight = 230,
	symbolSize = 112,
	compactSymbolSize = 80,
	shineSize = 190,
	compactShineSize = 140,
	amountTextSize = 40,
	compactAmountTextSize = 30,
	chipSize = 40,
	popFrom = 0.6,
	popSeconds = 0.25,
	rollSeconds = 1.2,
	extrasSeconds = 0.2,
	holdSeconds = 2.2,
	shineRgb = { 255, 214, 110 },
	shineTurnSeconds = 4,
	-- CM2-ADVREVEAL (kid reveal), PROVISIONAL. kidStyle = false restores the card above and the footer text.
	kidStyle = true,
	kidWidth = 340,
	kidHeight = 320,
	kidCompactWidth = 270,
	kidCompactHeight = 240,
	kidSymbolSize = 150,
	kidCompactSymbolSize = 104,
	kidShineSize = 240,
	kidCompactShineSize = 170,
	kidWordTextSize = 44,
	kidCompactWordTextSize = 32,
	kidBadgeTextSize = 34,
	kidCompactBadgeTextSize = 26,
	kidChipSize = 44,
	kidChipTextSize = 22,
	kidPopFrom = 0.5,
	kidPopSeconds = 0.4,
	kidRollSeconds = 0.8,
	kidThumpScale = 1.25,
	kidThumpSeconds = 0.2,
	kidSparkles = 10,
	kidSparkleSize = { 10, 16 },
	kidSparkleSpread = { 80, 150 },
	kidSparkleSeconds = 0.9,
	kidConfetti = 14,
	kidConfettiSize = { 6, 12 },
	kidConfettiSeconds = 1.2,
	kidRowIconSize = 44,
	kidRowTextSize = 26,
}

-- What a door gave, from the server's Advent.Open data (CM2-ADVREVEAL): cash, reputation, boost
-- (minutes, rounded up), decor. A value counts when it is a finite number > 0 (floored) or, for
-- decor, a non-empty string. Item 1 is the main item, the rest are extras.
function UiTheme.adventRevealItems(data: any): { { kind: string, amount: number?, id: string? } }
	local items: { { kind: string, amount: number?, id: string? } } = {}
	if type(data) ~= "table" then
		return items
	end
	local function counted(value: any): number?
		if type(value) == "number" and value == value and value < math.huge and value >= 1 then
			return math.floor(value)
		end
		return nil
	end
	local cash = counted(data.cash)
	if cash then
		table.insert(items, { kind = "cash", amount = cash })
	end
	local reputation = counted(data.reputation)
	if reputation then
		table.insert(items, { kind = "reputation", amount = reputation })
	end
	local boostSeconds = counted(data.boostSeconds)
	if boostSeconds then
		table.insert(items, { kind = "boost", amount = math.ceil(boostSeconds / 60) })
	end
	if type(data.decor) == "string" and data.decor ~= "" then
		table.insert(items, { kind = "decor", id = data.decor })
	end
	return items
end

export type AdventKidView = {
	kind: string,
	picture: string,
	wordKey: string,
	amount: number?,
	decorId: string?,
	chips: { { kind: string, amount: number?, id: string? } },
}

-- The kid reveal of a door (CM2-ADVREVEAL): one picture, one short word, the extras as chips.
-- nil for no items.
function UiTheme.adventKidView(items: { { kind: string, amount: number?, id: string? } }): AdventKidView?
	if #items == 0 then
		return nil
	end
	local decorItem: { kind: string, amount: number?, id: string? }? = nil
	local numbers: { { kind: string, amount: number?, id: string? } } = {}
	for _, item in ipairs(items) do
		if item.kind == "decor" then
			decorItem = decorItem or item
		elseif item.kind == "cash" or item.kind == "reputation" then
			table.insert(numbers, item)
		end
	end
	if decorItem ~= nil and #numbers > 0 then
		return {
			kind = "special",
			picture = "decor",
			wordKey = "adventKidSpecial",
			decorId = decorItem.id,
			chips = numbers,
		}
	end
	if decorItem ~= nil and #items == 1 then
		return { kind = "decor", picture = "decor", wordKey = "adventKidDecor", decorId = decorItem.id, chips = {} }
	end
	local main = items[1]
	local chips: { { kind: string, amount: number?, id: string? } } = {}
	for index = 2, #items do
		table.insert(chips, items[index])
	end
	if main.kind == "cash" then
		return {
			kind = "cash",
			picture = "art_reveal_cash",
			wordKey = "adventKidCash",
			amount = main.amount,
			chips = chips,
		}
	elseif main.kind == "reputation" then
		return {
			kind = "reputation",
			picture = "art_reveal_reputation",
			wordKey = "adventKidRep",
			amount = main.amount,
			chips = chips,
		}
	elseif main.kind == "boost" then
		return { kind = "boost", picture = "art_pass_cash_x2", wordKey = "adventKidBoost", chips = chips }
	end
	return { kind = "decor", picture = "decor", wordKey = "adventKidDecor", decorId = main.id, chips = chips }
end

-- The word key and format arguments of a kid view at `value` (cash and reputation count up).
function UiTheme.adventKidWord(view: AdventKidView, value: number): (string, { any })
	if view.kind == "cash" then
		return view.wordKey, { UiTheme.formatMoney(value) }
	elseif view.kind == "reputation" then
		return view.wordKey, { value }
	end
	return view.wordKey, {}
end

-- Plot picker at session start (CM2-PP). PROVISIONAL. CM2-SPAWN: from titleText on, sizes are
-- mockup px at 1920x1080 (the client scales them); labelOffset, dash* and panelShift are studs.
UiTheme.PlotPicker = {
	cameraHeight = 55,
	cameraBack = 60,
	tweenSeconds = 0.6,
	displayOrder = 21,
	numberTextSize = 18,
	titleText = 88,
	numberText = 46,
	arrowSize = { 140, 180 },
	arrowInset = 36,
	cardSize = { 780, 334 },
	cardBottom = 16,
	statusText = 72,
	lineText = 30,
	pickSize = { 560, 100 },
	pickText = 46,
	hintText = 24,
	labelOffset = 18,
	labelSize = { 300, 60 },
	dashLength = 4,
	dashGap = 3,
	dashWidth = 0.6,
	dashColor = { 246, 199, 102 },
	panelShift = 30,
	easeSeconds = 1.2,
}

-- CM2-AUDITFIX1c (C-07): the lot picker's control hint by `UserInputService.PreferredInput` name.
function UiTheme.plotPickerHintKey(inputName: string): string
	if inputName == "KeyboardAndMouse" then
		return "plotPickerHint"
	elseif inputName == "Gamepad" then
		return "plotPickerHintGamepad"
	end
	return "plotPickerHintTouch"
end

-- Save panel of the join from the air (CM2-SPAWN, PROVISIONAL): mockup px at 1920x1080.
UiTheme.SavePanel = {
	displayOrder = 22,
	size = { 800, 1040 },
	inset = 20,
	titleText = 78,
	subText = 32,
	tabHeight = 76,
	tabText = 30,
	emblem = 112,
	nameText = 46,
	statText = 27,
	renameSize = { 148, 56 },
	startHeight = 100,
	startText = 46,
	trashWidth = 118,
	newHeight = 112,
	newText = 42,
	bottomHeight = 64,
	firstEmblem = 260,
	firstStartHeight = 150,
	firstStartText = 72,
	-- CM2-SPAWN A2: a phone (metrics compact) uses these fixed px instead.
	compact = {
		top = 26,
		side = 12,
		gap = 6,
		bottomPad = 8,
		button = 44,
		start = 48,
		cardPad = 6,
		emblem = 40,
		nameText = 16,
		statText = 14,
		buttonText = 15,
		startText = 18,
		hintText = 18,
		firstStart = 52,
	},
}

-- CM2-SPAWN A2: the rows of the phone save panel. The card list sits between the tabs and the
-- bottom buttons; an error (errorLines > 0) takes its room from the list.
function UiTheme.savePanelCompactRows(
	panelHeight: number,
	errorLines: number
): {
	tabsY: number,
	cardsY: number,
	cardsHeight: number,
	errorY: number,
	bottomY: number,
	cardHeight: number,
}
	local c = UiTheme.SavePanel.compact
	local bottomY = panelHeight - c.bottomPad - c.button
	local errorHeight = if errorLines > 0 then errorLines * c.statText + 4 else 0
	local errorY = bottomY - (if errorHeight > 0 then errorHeight + c.gap else 0)
	local cardsY = c.top + c.button + c.gap
	return {
		tabsY = c.top,
		cardsY = cardsY,
		cardsHeight = math.max(0, errorY - c.gap - cardsY),
		errorY = errorY,
		bottomY = bottomY,
		cardHeight = 3 * c.cardPad + c.button + c.start,
	}
end

-- Layout constants.
local GAP = 8
local BUTTON_HEIGHT = 44
-- CM2-UIFIX1: px from the desktop cash pill to the corner close (LMFIX L1)
local MANAGER_CLOSE_GAP = 6
local HUD_HEIGHT = 74
local STATUS_HEIGHT = 30
local RAIL_SIDE_PADDING = 8
local THUMB_RESERVE = 96
local TOAST_MAX_WIDTH = 460
local MANAGER_MAX_WIDTH = 1600 -- mockup #s4 (CM2-UIREF-LM)
local MANAGER_MAX_HEIGHT = 912 -- mockup #s4 (CM2-UIREF-LM)
local PHONE_MANAGER_PADDING = 6 -- PROVISIONAL (22a3c)
local PHONE_TAB_WIDTH = 52 -- mockup #p4: icon-only tiles (CM2-UIREF-LM)
local TAB_SCROLLBAR = 6 -- PROVISIONAL (22a3c)

local function box(x: number, y: number, w: number, h: number): Box
	return { x = x, y = y, w = math.max(0, w), h = math.max(0, h) }
end

-- CM2-UIREF-HUD (OBSERVED, mockup #s3 / #p3): the left tile column, the action tiles and the top-right pills, in px
-- for a regular and a compact screen. The key cap sits keyOffset px outside the tile's top-right corner (PROVISIONAL).
-- The compact tile, badge, text and action sizes follow the phone rule "buttons 44-52 px" (PROVISIONAL, scaled from
-- #p3).
-- CM2-UIHALF: about half size on every device (tiles, pills, action tiles); HitMin / HudTextMin are the floors.
-- CM2-HUDTILE10: tiles ×1.1 on desktop; phones +5 % per side (UIHALF area cap).
UiTheme.HitMin = 44
UiTheme.HudTextMin = 12
-- CM2-WBCARD: text size of the non-rail rows of the Welcome back card.
UiTheme.ReturnRows = { textSize = 20, compactTextSize = 16 }
UiTheme.HudTiles = {
	regular = {
		tile = { w = 70, h = 79 },
		wide = { w = 147, h = 57 },
		gap = 7,
		rowGap = 9,
		left = 24,
		badge = 44,
		wideBadge = 40,
		badgeTop = 7,
		widePad = 9,
		text = 14,
		wideText = 17,
		action = 64,
		actionHeight = 64,
		actionGap = 12,
		actionBottom = 18,
		actionBadge = 36,
		key = 22,
		keyOffset = 7,
	},
	compact = {
		tile = { w = 46, h = 36 },
		wide = { w = 95, h = 34 },
		gap = 3,
		rowGap = 9,
		left = 10,
		badge = 17,
		wideBadge = 21,
		badgeTop = 2,
		widePad = 4,
		text = 12,
		wideText = 12,
		action = 44,
		actionHeight = 33,
		actionGap = 8,
		actionBottom = 10,
		actionBadge = 16,
		key = 0,
		keyOffset = 0,
	},
}
UiTheme.HudPills = {
	order = { "Cash", "Reputation", "Lot", "Day" },
	titleGap = 4,
	-- Em factors of FredokaOne (PROVISIONAL); narrow = space . , : ' and U+00B7.
	glyph = { wide = 0.62, narrow = 0.3 },
	regular = {
		width = 160,
		cash = 42,
		row = 32,
		gap = 5,
		right = 20,
		badge = 28,
		rowBadge = 24,
		cashText = 22,
		labelText = 12,
		valueText = 15,
		textRight = 10,
		valueWidth = 38,
	},
	compact = {
		width = 128,
		cash = 26,
		row = 20,
		gap = 3,
		right = 8,
		badge = 18,
		rowBadge = 14,
		cashText = 16,
		labelText = 12,
		valueText = 12,
		textRight = 6,
		valueWidth = 38,
	},
}
-- CM2-LMFIX: Lot Manager cash pill (PROVISIONAL). $999,999,999: 200 <= 220 desktop, 139 <= 140 phone.
UiTheme.ManagerCash = {
	regular = { height = 36, padX = 8, badge = 28, gap = 6, text = 22 },
	compact = { height = 26, padX = 4, badge = 18, gap = 4, text = 16 },
}

local function hudTiles(m: Metrics)
	return if m.compact then UiTheme.HudTiles.compact else UiTheme.HudTiles.regular
end

local function hudPills(m: Metrics)
	return if m.compact then UiTheme.HudPills.compact else UiTheme.HudPills.regular
end

-- Px from the screen edge that the tile column and the pill stack reach, plus the gap: the toast row and the
-- tutorial bar fit between them.
local function hudSide(m: Metrics): number
	local tiles, pills = hudTiles(m), hudPills(m)
	return math.max(tiles.left + tiles.wide.w, pills.right + pills.width) + GAP
end

-- A5: the HUD (tile column, pills, action tiles) hides behind the Lot Manager, the base layer (save picker) and
-- every dialog panel of `UiTheme.Dialogs` (mockup #s1, #s2, #s4 show windows without it). Stocking, the break area,
-- the join pad and the offer keep it.
function UiTheme.hudHiddenBy(managerOpen: boolean, baseLayer: boolean, held: string?): boolean
	return managerOpen or baseLayer or (held ~= nil and UiTheme.Dialogs[held] ~= nil)
end

-- CM2-UIHALF: the tap area of a HUD element: the box grown to at least HitMin x HitMin around its centre.
function UiTheme.hitBox(b: Box): Box
	local hw = math.max(b.w, UiTheme.HitMin)
	local hh = math.max(b.h, UiTheme.HitMin)
	return box(b.x - (hw - b.w) // 2, b.y - (hh - b.h) // 2, hw, hh)
end

-- CM2-UIHALF: px a column tile's tap area reaches above the first and below the last tile (0 regular, 6 compact).
function UiTheme.hitOverhang(compact: boolean): number
	local c = if compact then UiTheme.HudTiles.compact else UiTheme.HudTiles.regular
	return math.max(0, math.ceil((UiTheme.HitMin - math.min(c.tile.h, c.wide.h)) / 2))
end

-- The left tile column: rows of two squares, a "Wide" fills a row. `column` is a screen box, the tiles are
-- relative to it. The column keeps the margin from the top and the bottom (phones also the thumbstick reserve).
function UiTheme.tileColumnLayout(m: Metrics, shapes: { string }): { column: Box, tiles: { Box } }
	local c = hudTiles(m)
	local tiles: { Box } = {}
	local y = 0
	local width = 0
	local rowHeight = 0
	local pending = 0 -- squares in the open row
	local function closeRow()
		if pending > 0 then
			y += rowHeight + c.rowGap
			width = math.max(width, pending * c.tile.w + (pending - 1) * c.gap)
			pending = 0
			rowHeight = 0
		end
	end
	for index, shape in ipairs(shapes) do
		if shape == "Wide" then
			closeRow()
			tiles[index] = box(0, y, c.wide.w, c.wide.h)
			width = math.max(width, c.wide.w)
			y += c.wide.h + c.rowGap
		else
			tiles[index] = box(pending * (c.tile.w + c.gap), y, c.tile.w, c.tile.h)
			rowHeight = c.tile.h
			pending += 1
			if pending == 2 then
				closeRow()
			end
		end
	end
	closeRow()
	local height = math.max(0, y - c.rowGap)
	local reserve = if m.compact then THUMB_RESERVE else 0
	local over = UiTheme.hitOverhang(m.compact)
	-- CM2-UICENTER: centred on the screen below the topbar rise.
	local centred = math.floor((m.height - m.topbar.rise - height) / 2)
	local top = math.max(m.margin + over, math.min(centred, m.height - m.margin - reserve - height - over))
	return { column = box(c.left, top, width, height), tiles = tiles }
end

-- `count` action tiles in a centred row at the bottom of the screen (screen boxes).
function UiTheme.actionTileLayout(m: Metrics, count: number): { Box }
	local c = hudTiles(m)
	local n = math.max(0, math.floor(count))
	local boxes: { Box } = {}
	local rowWidth = n * c.action + math.max(0, n - 1) * c.actionGap
	-- The row never starts under the left tile column.
	local x0 = math.max(math.floor((m.width - rowWidth) / 2), c.left + c.wide.w + GAP)
	for index = 1, n do
		boxes[index] = box(
			x0 + (index - 1) * (c.action + c.actionGap),
			m.height - c.actionBottom - c.actionHeight,
			c.action,
			c.actionHeight
		)
	end
	return boxes
end

-- CM2-LAYOUT5 A3 D3: the top of the action tile row's hit area (a tile lower than HitMin grows its tap area
-- evenly above and below).
function UiTheme.actionRowTop(m: Metrics): number
	local c = hudTiles(m)
	return m.height - c.actionBottom - c.actionHeight - math.max(0, math.ceil((UiTheme.HitMin - c.actionHeight) / 2))
end

-- Px the festive frame reaches outside a window on this screen.
function UiTheme.festiveOutset(m: Metrics): number
	return if m.compact then UiTheme.Festive.outsetCompact else UiTheme.Festive.outset
end

-- CM2-UIPOLISH: offset (added to scale 1 for x/w) of a snow cap that spans a padded control edge to edge,
-- grown by overhang px on each side; y lifts it back over the top padding.
function UiTheme.snowCapBox(
	padLeft: number,
	padRight: number,
	padTop: number,
	overhang: number
): { x: number, y: number, w: number }
	return { x = -padLeft - overhang, y = -padTop, w = padLeft + padRight + 2 * overhang }
end

-- CM2-ADVTILE: SliceScale that draws a 9-slice cap of pixelHeight source px at capHeight logical px.
function UiTheme.snowCapSliceScale(capHeight: number, pixelHeight: number): number
	return if pixelHeight > 0 then capHeight / pixelHeight else 1
end

-- CM2-ADVTILE: the HUD tile snow cap's box in the rail frame's coordinates (the tile box grown by the overhang).
function UiTheme.tileSnowBox(tile: Box, compact: boolean): Box
	local o = if compact then 0 else UiTheme.Festive.snowOverhang
	local k = if compact then UiTheme.Skin.compactDecor else 1
	return { x = tile.x - o, y = tile.y, w = tile.w + 2 * o, h = UiTheme.TileSnowHeight * k }
end

-- CM2-UIPOLISH: px of the HUD sign's snow that reach into its content (12 desktop, 6 compact).
function UiTheme.signSnowClear(compact: boolean): number
	local k = if compact then UiTheme.Skin.compactDecor else 1
	return math.max(0, (UiTheme.Festive.snowHeight - UiTheme.Festive.ring) * k)
end

-- CM2-HUDSIGN: px the HUD sign's frame reaches outside its content (12 desktop, 6 compact).
function UiTheme.signOutset(compact: boolean): number
	return UiTheme.Festive.ring * (if compact then UiTheme.Skin.compactDecor else 1)
end

function UiTheme.metrics(width: number, height: number, topbar: Topbar?): Metrics
	local w = math.max(0, math.floor(width))
	local h = math.max(0, math.floor(height))
	local compact = h < UiTheme.CompactHeight or w < UiTheme.CompactWidth
	local margin = if compact then 8 else 12
	local railWidth = if compact then 124 else 148
	local railGap = if compact then 4 else 6
	local railTop = if compact then margin else math.max(margin, math.floor(h * 0.3))
	local reserve = if compact then THUMB_RESERVE else 0
	local bar = if topbar
		then {
			rise = math.max(0, math.floor(topbar.rise)),
			left = math.floor(topbar.left),
			right = math.floor(topbar.right),
		}
		else { rise = 0, left = 0, right = w }
	return {
		width = w,
		height = h,
		compact = compact,
		margin = margin,
		railWidth = railWidth,
		railGap = railGap,
		railTop = railTop,
		railMaxHeight = math.max(0, h - railTop - margin - reserve),
		topbar = bar,
	}
end

-- CM2-TOASTFIT: the centre toast is only as tall as its text plus 2 x 8 px padding, at least 32 px and
-- at most two lines; `lineHeight` is one text line in px, `textHeight` the measured block.
UiTheme.ToastFit = table.freeze({ padding = 8, minHeight = 32, maxLines = 2 })
function UiTheme.toastHeight(textHeight: number, lineHeight: number): number
	local text = math.min(math.max(textHeight, 0), UiTheme.ToastFit.maxLines * math.max(lineHeight, 1))
	return math.max(UiTheme.ToastFit.minHeight, math.ceil(text) + 2 * UiTheme.ToastFit.padding)
end

function UiTheme.hudLayout(m: Metrics, railButtons: number): HudLayout
	-- CM2-UIREF-HUD: the pill stack top-right; the sign box is the same stack.
	local p = hudPills(m)
	-- CM2-UICENTER: top margin = right margin; raised into the topbar only inside its free span.
	local hudX = m.width - p.right - p.width
	local raised = m.topbar.rise > 0 and hudX >= m.topbar.left + GAP and hudX + p.width <= m.topbar.right
	local hud = box(hudX, if raised then p.right - m.topbar.rise else p.right, p.width, p.cash + 3 * p.row + 3 * p.gap)
	local pills: { { id: string, box: Box } } = {}
	for index, id in ipairs(UiTheme.HudPills.order) do
		pills[index] = if index == 1
			then { id = id, box = box(0, 0, p.width, p.cash) }
			else { id = id, box = box(0, p.cash + p.gap + (index - 2) * (p.row + p.gap), p.width, p.row) }
	end
	-- CM2-SHOPAPPEAL-b: the "+" that opens the shop on Cash, a cash-pill-high square left of it (Hud-relative).
	local cashPlus = box(-(p.cash + p.gap), 0, p.cash, p.cash)
	-- Its tap area (hitBox) moved down only as far as needed to keep its top on screen, i.e. gui y >= -topbar rise
	-- (Amendment 3; the Hud may sit raised into the top bar).
	local plusHit = UiTheme.hitBox(cashPlus)
	local cashPlusHit = box(plusHit.x, math.max(plusHit.y, -(hud.y + m.topbar.rise)), plusHit.w, plusHit.h)

	local squares: { string } = {}
	for index = 1, math.max(0, math.floor(railButtons)) do
		squares[index] = "Square"
	end
	local column = UiTheme.tileColumnLayout(m, squares)
	local rail = column.column

	local toastWidth = math.max(0, math.min(TOAST_MAX_WIDTH, m.width - 2 * hudSide(m)))
	local toast = box(math.floor((m.width - toastWidth) / 2), m.margin + HUD_HEIGHT + GAP, toastWidth, BUTTON_HEIGHT)
	local actionBar =
		box(math.floor(m.width * 0.40), m.height - m.margin - BUTTON_HEIGHT, math.floor(m.width * 0.35), BUTTON_HEIGHT)

	local manager: Box
	if m.compact then
		-- Phones: the whole safe area (owner 98 % exception, DECISION_LOG 2026-12-01 "UI v3 HTML mockup approved").
		manager = box(m.margin, m.margin, math.max(0, m.width - 2 * m.margin), math.max(0, m.height - 2 * m.margin))
	else
		-- CM2-UICENTER: centred on both axes. The header plaque sits inside the frame.
		local managerWidth = math.max(0, math.min(m.width - 2 * m.margin, MANAGER_MAX_WIDTH))
		local managerHeight = math.max(0, math.min(m.height - 2 * m.margin, MANAGER_MAX_HEIGHT))
		manager = box(
			math.floor((m.width - managerWidth) / 2),
			math.floor((m.height - managerHeight) / 2),
			managerWidth,
			managerHeight
		)
	end

	return {
		hud = hud,
		sign = hud,
		pills = pills,
		cashPlus = cashPlus,
		cashPlusHit = cashPlusHit,
		rail = rail,
		railButtons = column.tiles,
		railScrolls = false,
		railCanvas = rail.h,
		toast = toast,
		actionBar = actionBar,
		manager = manager,
	}
end

-- CM2-HOTFIX1-A (PROVISIONAL): the target-car marker while carrying a customer's tree: glow pulse (Hz), arrow
-- bounce (studs), arrow size (px) and lift (studs above the car label), label scale, the other car labels'
-- dim transparency and the HUD line's height and max width (px, regular and compact).
UiTheme.Deliver = table.freeze({
	pulseHz = 1.2,
	bounceStuds = 0.6,
	arrowSize = 56,
	arrowLift = 4,
	labelScale = 1.3,
	dim = 0.55,
	lineH = 36,
	lineHCompact = 30,
	lineMaxW = 420,
	lineMaxWCompact = 300,
	-- Amendment 1: the target label's width follows its text (px padding per side, max width, min text, em per char).
	labelPad = 10,
	labelMaxW = 300,
	labelMinText = 12,
	charW = 0.6,
})

-- CM2-HOTFIX1-A: the "Bring tree #N to car #N" line, centred 8 px below the toast row.
function UiTheme.deliverLine(m: Metrics): Box
	local c = UiTheme.Deliver
	local maxW = if m.compact then c.lineMaxWCompact else c.lineMaxW
	local w = math.max(0, math.min(maxW, m.width - 2 * hudSide(m)))
	local h = if m.compact then c.lineHCompact else c.lineH
	local toast = UiTheme.hudLayout(m, 4).toast
	return box(math.floor((m.width - w) / 2), toast.y + toast.h + 8, w, h)
end

-- CM2-UICENTER: width in px of `text` at `size`, estimated from the FredokaOne em factors in HudPills.glyph.
function UiTheme.hudTextWidth(text: string, size: number): number
	local glyph = UiTheme.HudPills.glyph
	local sum = 0
	for _, code in utf8.codes(text) do
		local narrow = code == 32 or code == 46 or code == 44 or code == 58 or code == 39 or code == 0xB7
		sum += size * (if narrow then glyph.narrow else glyph.wide)
	end
	return math.ceil(sum)
end

-- CM2-UICENTER: the reputation line as a short count: 99999, 100K, 1.0M, 10M, 1B (number formatting, not text).
function UiTheme.shortCount(n: number): string
	local value = n
	if value ~= value or value == math.huge or value == -math.huge or value < 0 then
		value = 0
	end
	local v = math.floor(value)
	if v < 1e5 then
		return string.format("%d", v)
	elseif v < 1e6 then
		return string.format("%dK", math.floor(v / 1e3))
	elseif v < 1e7 then
		return string.format("%.1fM", math.floor(v / 1e5) / 10)
	elseif v < 1e9 then
		return string.format("%dM", math.floor(v / 1e6))
	end
	return string.format("%dB", math.floor(v / 1e9))
end

-- CM2-UICENTER: the text boxes of one pill, relative to the pill. `title` is nil when the title does not fit at
-- HudTextMin (then the Reputation value takes the whole width).
export type PillText = { title: Box?, value: Box, valueMax: number }

function UiTheme.pillTextLayout(m: Metrics, id: string, pill: Box, titleText: string?): PillText
	local p = hudPills(m)
	local badge = if id == "Cash" then p.badge else p.rowBadge
	local pad = (pill.h - badge) // 2
	local left = 2 * pad + badge
	local right = pill.w - p.textRight
	local value = box(left, 0, right - left, pill.h)
	local valueMax = p.valueText
	local titleBox: Box? = nil
	if id == "Cash" then
		valueMax = p.cashText
	elseif id == "Reputation" then
		local valueBox = box(right - p.valueWidth, 0, p.valueWidth, pill.h)
		titleBox = box(left, 0, valueBox.x - UiTheme.HudPills.titleGap - left, pill.h)
		value = valueBox
	elseif id == "Lot" then
		local tagW = math.floor(pill.w * 0.38)
		value = box(pill.w - pad - tagW, pad, tagW, pill.h - 2 * pad)
		titleBox = box(left, 0, value.x - pad - left, pill.h)
		valueMax = p.labelText
	end
	local title: Box? = nil
	if titleBox ~= nil and titleText ~= nil and UiTheme.hudTextWidth(titleText, UiTheme.HudTextMin) <= titleBox.w then
		title = titleBox
	end
	if id == "Reputation" and title == nil then
		value = box(left, 0, right - left, pill.h)
	end
	return { title = title, value = value, valueMax = valueMax }
end

-- CM2-KID2: px of the LED garland on the top edge of the rail backing and the computer tray. Panels narrower
-- than minWidth get none; the compact outset is its own value, the compact height scales by Skin.compactDecor.
UiTheme.PanelGarland = { minWidth = 60, side = 4, outset = 8, outsetCompact = 4 }

-- The garland's screen box over `panel`, or nil where the panel is too narrow or empty.
function UiTheme.panelGarlandBox(panel: Box, compact: boolean): Box?
	local garland = UiTheme.PanelGarland
	if panel.w < garland.minWidth or panel.h <= 0 then
		return nil
	end
	local h = UiTheme.Festive.garlandHeight * (if compact then UiTheme.Skin.compactDecor else 1)
	local outset = if compact then garland.outsetCompact else garland.outset
	return box(panel.x + garland.side, math.max(0, panel.y - outset), panel.w - 2 * garland.side, h)
end

-- CM2-PCMENU: the lot computer menu, a centred Lot Manager-style window of square tiles. `panel` is a screen box;
-- title, close and tiles are relative to the content box (the panel inside its padding). The last row is centred.
-- Desktop counts the title plaque overhang above the panel into the centring. Tiles reflow, they never shrink below
-- minTile.
function UiTheme.computerMenuLayout(m: Metrics, count: number): ComputerMenuLayout
	local cfg = UiTheme.ComputerMenu
	local c = if m.compact then cfg.compact else cfg.regular
	local n = math.max(0, math.floor(count))
	local k = math.max(n, 1)
	local over = if m.compact then 0 else UiTheme.Festive.plaqueOverhang
	local availW = m.width - 2 * m.margin - 2 * c.pad - 2 * c.edge
	local availH = m.height - 2 * m.margin - over - 2 * c.pad - c.titleH - c.titleGap - c.edge
	local cols = math.clamp(math.floor((availW + c.gap) / (c.tile + c.gap)), 1, k)
	local rows = math.ceil(k / cols)
	local tile = math.max(
		c.minTile,
		math.min(
			c.tile,
			math.floor((availW - (cols - 1) * c.gap) / cols),
			math.floor((availH - (rows - 1) * c.gap) / rows)
		)
	)
	local gridW = cols * tile + (cols - 1) * c.gap
	local contentW = 2 * c.edge + gridW
	local contentH = c.titleH + c.titleGap + rows * tile + (rows - 1) * c.gap + c.edge
	local w = contentW + 2 * c.pad
	local h = contentH + 2 * c.pad
	local panel = box(math.floor((m.width - w) / 2), over + math.floor((m.height - over - h) / 2), w, h)

	local tiles: { Box } = {}
	for i = 1, n do
		local row = (i - 1) // cols
		local col = (i - 1) % cols
		local inRow = math.min(cols, n - row * cols)
		local x0 = c.edge + math.floor((gridW - inRow * tile - (inRow - 1) * c.gap) / 2)
		tiles[i] = box(x0 + col * (tile + c.gap), c.titleH + c.titleGap + row * (tile + c.gap), tile, tile)
	end

	local icon = math.floor(tile * cfg.iconShare)
	local iconTop = math.floor(tile * cfg.iconTopShare)
	return {
		panel = panel,
		title = box(0, 0, contentW - (if m.compact then cfg.close + 8 else 0), c.titleH),
		close = if m.compact then box(contentW - cfg.close, 0, cfg.close, cfg.close) else nil,
		tiles = tiles,
		tile = tile,
		icon = icon,
		iconTop = iconTop,
		labelTop = iconTop + icon + cfg.labelPad,
		text = c.text,
	}
end

-- CM2-PCMENU: the art piece of a computer menu tile, or nil where the tile has none or the piece is missing.
function UiTheme.computerTileArt(name: string, pieces: { [string]: any }): string?
	local function ready(piece: string?): boolean
		local entry = if piece ~= nil then pieces[piece] else nil
		return entry ~= nil and not (type(entry) == "table" and entry.id == 0)
	end
	local art = UiTheme.ComputerMenu.art[name]
	if ready(art) then
		return art
	end
	local fallback = UiTheme.ComputerMenu.artFallback[name]
	if ready(fallback) then
		return fallback
	end
	return nil
end

-- CM2-PCMENU: walks FindFirstChild along `path`; nil at the first missing step.
function UiTheme.findByPath(root: any, path: { string }): any
	local node = root
	for _, name in ipairs(path) do
		if node == nil then
			return nil
		end
		node = node:FindFirstChild(name)
	end
	return node
end

-- CM2-UIREF-HUD: the details frame under the pill stack (screen box); the status line is relative to the frame.
function UiTheme.signDetailsLayout(m: Metrics): { frame: Box, status: Box }
	local l = UiTheme.hudLayout(m, 0)
	return {
		frame = box(l.hud.x, l.hud.y + l.hud.h + GAP, l.hud.w, 16 + STATUS_HEIGHT),
		status = box(8, 8, l.hud.w - 16, STATUS_HEIGHT),
	}
end

-- CM2-VIBE4e: the reminder cards below the status sign (PROVISIONAL): px of one card and the gaps.
UiTheme.MiniCard = { width = 220, height = 60, gap = 10, top = 14 }

-- Boxes of `count` stacked reminder cards under the HUD, right-aligned with it. Phones get none; so does a
-- screen where any card would touch the toast row or the tutorial bar, or leave the screen.
-- CM2-BOOSTHUD: `chips` boost chips shown under the pill stack push the first card down by their strip.
function UiTheme.miniCardBoxes(m: Metrics, count: number, chips: number?): { Box }
	local boxes: { Box } = {}
	if m.compact then
		return boxes
	end
	local card = UiTheme.MiniCard
	local layout = UiTheme.hudLayout(m, 0)
	local hud = layout.hud
	local bar = UiTheme.tutorialBarLayout(m).frame
	local strip = UiTheme.boostStripHeight(m, chips or 0)
	for index = 1, math.max(0, math.floor(count)) do
		local placed = box(
			hud.x + hud.w - card.width,
			hud.y + hud.h + card.top + strip + (index - 1) * (card.height + card.gap),
			card.width,
			card.height
		)
		if
			not UiTheme.inside(placed, m.width, m.height)
			or UiTheme.overlaps(placed, layout.toast)
			or UiTheme.overlaps(placed, bar)
		then
			return {}
		end
		table.insert(boxes, placed)
	end
	return boxes
end

-- CM2-BOOSTHUD: the timed-boost chips under the pill stack (px, PROVISIONAL): height, gap between chips, icon
-- padding, timer width, text right inset, gap between name and timer, text size limits.
UiTheme.BoostChip = table.freeze({
	height = 32,
	compactHeight = 24,
	gap = 4,
	pad = 3,
	compactPad = 2,
	timerW = 58,
	compactTimerW = 46,
	textRight = 10,
	compactTextRight = 6,
	textGap = 2,
	maxText = 15,
	compactMaxText = 12,
	minText = 9,
})

-- CM2-BOOSTHUD: `count` chips stacked under the pill stack, as wide as it. `frame` is a screen box; icon, name
-- and timer are relative to the frame. Empty when a chip would leave the screen or touch the toast row or the
-- tutorial bar.
function UiTheme.boostChipLayout(m: Metrics, count: number): { { frame: Box, icon: Box, name: Box, timer: Box } }
	local c = UiTheme.BoostChip
	local h = if m.compact then c.compactHeight else c.height
	local pad = if m.compact then c.compactPad else c.pad
	local timerW = if m.compact then c.compactTimerW else c.timerW
	local textRight = if m.compact then c.compactTextRight else c.textRight
	local layout = UiTheme.hudLayout(m, 0)
	local hud = layout.hud
	local bar = UiTheme.tutorialBarLayout(m).frame
	local chips: { { frame: Box, icon: Box, name: Box, timer: Box } } = {}
	for index = 1, math.max(0, math.floor(count)) do
		local frame = box(hud.x, hud.y + hud.h + GAP + (index - 1) * (h + c.gap), hud.w, h)
		if
			not UiTheme.inside(frame, m.width, m.height)
			or UiTheme.overlaps(frame, layout.toast)
			or UiTheme.overlaps(frame, bar)
		then
			return {}
		end
		local w = frame.w
		table.insert(chips, {
			frame = frame,
			icon = box(pad, pad, h - 2 * pad, h - 2 * pad),
			name = box(h + 2, 0, w - h - 2 - textRight - timerW - c.textGap, h),
			timer = box(w - textRight - timerW, 0, timerW, h),
		})
	end
	return chips
end

-- CM2-BOOSTHUD: px the chip strip takes under the pill stack (0 without chips), the gap to the stack included.
function UiTheme.boostStripHeight(m: Metrics, count: number): number
	local n = math.max(0, math.floor(count))
	if n <= 0 then
		return 0
	end
	local c = UiTheme.BoostChip
	local h = if m.compact then c.compactHeight else c.height
	return n * h + (n - 1) * c.gap + GAP
end

-- CM2-OFFERPOP: the rotating offer popup (PROVISIONAL). Widths stay >= Festive.garlandMinWidth so the garland shows.
UiTheme.OfferPopup = {
	width = 340,
	height = 150,
	compactWidth = 320,
	compactHeight = 120,
	pad = 10,
	picture = 56,
	compactPicture = 40,
	buyWidth = 140,
	notNowWidth = 84, -- CM2-SHOPAPPEAL-a: the "Not now" button left in the bottom row
	compactNotNowWidth = 76,
}

-- A popup frame of w x h under the toast row, centred. nil where the frame (grown by the festive outset)
-- leaves the screen or touches the rail, the sign, the toast row or the reminder cards.
local function popupFrame(m: Metrics, w: number, h: number): Box?
	local o = UiTheme.festiveOutset(m)
	local toast = UiTheme.hudLayout(m, 0).toast
	local frame = box(math.floor((m.width - w) / 2), toast.y + toast.h + GAP + o, w, h)
	local grown = box(frame.x - o, frame.y - o, frame.w + 2 * o, frame.h + 2 * o)
	local hud = UiTheme.hudLayout(m, 4)
	-- A rail that wraps a button into an overflow row reaches under the toast row: drop below it, once.
	if UiTheme.overlaps(grown, hud.rail) then
		frame = box(frame.x, hud.rail.y + hud.rail.h + o, w, h)
		grown = box(frame.x - o, frame.y - o, frame.w + 2 * o, frame.h + 2 * o)
	end
	-- The pill stack reaches down over the toast row on narrow screens: drop below it, once.
	if UiTheme.overlaps(grown, hud.sign) then
		frame = box(frame.x, hud.sign.y + hud.sign.h + GAP + o, w, h)
		grown = box(frame.x - o, frame.y - o, frame.w + 2 * o, frame.h + 2 * o)
	end
	if not UiTheme.inside(grown, m.width, m.height) then
		return nil
	end
	if UiTheme.overlaps(grown, hud.rail) or UiTheme.overlaps(grown, hud.sign) or UiTheme.overlaps(grown, toast) then
		return nil
	end
	for _, card in ipairs(UiTheme.miniCardBoxes(m, 3)) do
		if UiTheme.overlaps(grown, card) then
			return nil
		end
	end
	return frame
end

-- The offer popup under the toast row, centred. nil where the frame (grown by the festive outset) leaves the
-- screen or touches the rail, the sign, the toast row or the reminder cards.
function UiTheme.offerPopupLayout(m: Metrics): OfferPopupLayout?
	local spec = UiTheme.OfferPopup
	local w = if m.compact then spec.compactWidth else spec.width
	local h = if m.compact then spec.compactHeight else spec.height
	local pic = if m.compact then spec.compactPicture else spec.picture
	local frame = popupFrame(m, w, h)
	if frame == nil then
		return nil
	end
	local pad = spec.pad
	local cw = w - 2 * pad
	local ch = h - 2 * pad
	local tx = pic + 8
	local tw = cw - tx - UiTheme.MinTouch - 8
	local description = box(tx, 44, cw - tx, ch - 44 - 44 - 6)
	-- CM2-SHOPAPPEAL-a: bottom row Not now | price | Buy.
	local nw = if m.compact then spec.compactNotNowWidth else spec.notNowWidth
	local from = box(tx, 0, tw, 18)
	-- CM2-SHOPAPPEAL-b: the decor chip takes the description where it is tall enough, else the From line.
	local chipInFrom = description.h < 30
	local chip = if chipInFrom then from else box(tx, 44, cw - tx, 30)
	return {
		frame = frame,
		picture = box(0, 0, pic, pic),
		close = box(cw - UiTheme.MinTouch, 0, UiTheme.MinTouch, UiTheme.MinTouch),
		from = from,
		name = box(tx, 18, tw, 24),
		description = description,
		showDescription = description.h >= 18,
		chip = chip,
		chipInFrom = chipInFrom,
		notNow = box(0, ch - 44, nw, 44),
		price = box(nw + 8, ch - 44, cw - spec.buyWidth - nw - 16, 44),
		buy = box(cw - spec.buyWidth, ch - 44, spec.buyWidth, 44),
	}
end

-- CM2-SHOPAPPEAL-a: the Get cash button (140 x 44) centred 4 px under the toast row. nil where it leaves the
-- screen or touches the rail, the sign or the reminder cards. The offer popup hides it while it shows.
-- CM2-RC10-FIX4: `modal` is the open window. "LotManager" docks it at the right end of the header's
-- company-name slot (left of the cash pill; nil without room); any other window hides it (nil).
function UiTheme.getCashBox(m: Metrics, modal: string?): Box?
	if modal == "LotManager" then
		local manager = UiTheme.hudLayout(m, 0).manager
		local L = UiTheme.managerLayout(m, manager)
		local company = L.company
		if company == nil or company.w < 140 then
			return nil
		end
		local docked =
			box(manager.x + L.padding + company.x + company.w - 140, manager.y + L.padding + company.y, 140, 44)
		if not UiTheme.inside(docked, m.width, m.height) then
			return nil
		end
		return docked
	elseif modal ~= nil then
		return nil
	end
	local toast = UiTheme.hudLayout(m, 0).toast
	local width, height = 140, 44
	local placed = box(math.floor((m.width - width) / 2), toast.y + toast.h + 4, width, height)
	if not UiTheme.inside(placed, m.width, m.height) then
		return nil
	end
	local hud = UiTheme.hudLayout(m, 4)
	if UiTheme.overlaps(placed, hud.rail) or UiTheme.overlaps(placed, hud.sign) then
		return nil
	end
	for _, card in ipairs(UiTheme.miniCardBoxes(m, 3)) do
		if UiTheme.overlaps(placed, card) then
			return nil
		end
	end
	return placed
end

-- CM2-SHOPAPPEAL-c: the buyer's purchase celebration card, placed like the offer popup (PROVISIONAL).
UiTheme.PurchaseCelebration = {
	width = 340,
	height = 150,
	compactWidth = 320,
	compactHeight = 120,
	pad = 10,
	picture = 72,
	compactPicture = 56,
	burstScale = 1.6,
	sparkles = 10,
	confetti = 24,
	pieceSize = { 10, 18 },
	seconds = 1.6,
	showSeconds = 10,
	holdMaxSeconds = 10, -- Amendment 1: hover holds the card at most this much longer
	hintSeconds = 3,
	displayOrder = 26,
	colorNames = { "Red", "Primary", "Valid", "Cream", "Pine" },
}

export type CelebrationLayout = {
	frame: Box,
	picture: Box,
	burst: Box,
	title: Box,
	close: Box,
	action: Box,
}

-- CM2-SHOPAPPEAL-c: the celebration card under the toast row, centred: picture left with the burst behind it,
-- the title, the X top-right and the action button along the bottom. nil where popupFrame finds no room.
function UiTheme.celebrationLayout(m: Metrics): CelebrationLayout?
	local spec = UiTheme.PurchaseCelebration
	local w = if m.compact then spec.compactWidth else spec.width
	local h = if m.compact then spec.compactHeight else spec.height
	local pic = if m.compact then spec.compactPicture else spec.picture
	local frame = popupFrame(m, w, h)
	if frame == nil then
		return nil
	end
	local cw = w - 2 * spec.pad
	local ch = h - 2 * spec.pad
	local burstSize = math.floor(pic * spec.burstScale)
	local burstAt = math.floor((pic - burstSize) / 2)
	return {
		frame = frame,
		picture = box(0, 0, pic, pic),
		burst = box(burstAt, burstAt, burstSize, burstSize),
		title = box(pic + 8, 0, cw - pic - 60, ch - 50),
		close = box(cw - 44, 0, 44, 44),
		action = box(pic + 8, ch - 44, cw - pic - 8, 44),
	}
end

-- CM2-COMMBOOST: the community pop-up, placed like the offer popup.
UiTheme.CommunityPopup = {
	width = 360,
	height = 150,
	compactWidth = 340,
	compactHeight = 128,
	pad = 10,
	buttonWidth = 150,
	compactButtonWidth = 140,
}

-- The community pop-up under the toast row, centred; nil where popupFrame finds no room.
-- CM2-EVENTART: with picture the art sits left of the body, square at the body's height.
function UiTheme.communityPopupLayout(m: Metrics, picture: boolean?): CommunityPopupLayout?
	local spec = UiTheme.CommunityPopup
	local w = if m.compact then spec.compactWidth else spec.width
	local h = if m.compact then spec.compactHeight else spec.height
	local bw = if m.compact then spec.compactButtonWidth else spec.buttonWidth
	local frame = popupFrame(m, w, h)
	if frame == nil then
		return nil
	end
	local cw = w - 2 * spec.pad
	local ch = h - 2 * spec.pad
	local body = box(0, 26, cw - 52, ch - 74) -- CM2-HOTFIX3: clear of the close button
	local pictureBox: Box? = nil
	if picture == true then
		local ph = ch - 74
		pictureBox = box(0, 26, ph, ph)
		body = box(ph + 8, 26, cw - ph - 8 - 52, ch - 74)
	end
	return {
		frame = frame,
		close = box(cw - 44, 0, 44, 44),
		title = box(0, 0, cw - 52, 24),
		body = body,
		join = box(0, ch - 44, bw, 44),
		claim = box(cw - bw, ch - 44, bw, 44),
		picture = pictureBox,
	}
end

-- 14.5 -> "14:30": Lighting.ClockTime as hours and ten-minute steps.
function UiTheme.clockText(clockTime: number): string
	local h = math.floor(clockTime) % 24
	local m = math.floor((clockTime % 1) * 6) * 10
	return string.format("%d:%02d", h, m)
end

-- CM2-49: the hint bar sits top-centre below the toast row, between the rail columns.
-- CM2-UVF10: with `docked` on a compact screen (stocking mode open) the bar shrinks to the Skip
-- button, top-right below the HUD, clear of the stocking bar and the toast row.
-- CM2-POLISH A2 (F4): with `low` on a compact screen (computer menu open) the undocked bar sits at
-- the bottom, clear of the menu's tiles.
function UiTheme.tutorialBarLayout(m: Metrics, docked: boolean?, low: boolean?): TutorialBarLayout
	local config = UiTheme.TutorialBar
	local p = config.padding
	local hud = UiTheme.hudLayout(m, 0).hud
	if docked == true and m.compact then
		local dockedWidth = config.skipWidth + 2 * p
		return {
			frame = box(m.width - m.margin - dockedWidth, hud.y + hud.h + GAP, dockedWidth, config.height),
			text = box(p, p, 0, BUTTON_HEIGHT),
			skip = box(p, p, config.skipWidth, BUTTON_HEIGHT),
			showText = false,
		}
	end
	local w = math.min(config.maxWidth, m.width - 2 * hudSide(m))
	local y = m.margin + HUD_HEIGHT + GAP + BUTTON_HEIGHT + GAP
	if low == true and m.compact then
		y = m.height - m.margin - config.height
	end
	return {
		frame = box(math.floor((m.width - w) / 2), y, w, config.height),
		text = box(p, p, w - 3 * p - config.skipWidth, BUTTON_HEIGHT),
		skip = box(w - p - config.skipWidth, p, config.skipWidth, BUTTON_HEIGHT),
		showText = true,
	}
end

-- CM2-STORM: the snowstorm banner top-centre between the tile column and the pill stack, above the toast row.
function UiTheme.stormBannerLayout(m: Metrics): { frame: Box, text: Box }
	local config = UiTheme.StormBanner
	local maxWidth = if m.compact then config.compactMaxWidth else config.maxWidth
	local h = if m.compact then config.compactHeight else config.height
	local pad = config.pad
	local w = math.min(maxWidth, m.width - 2 * hudSide(m))
	return {
		frame = box(math.floor((m.width - w) / 2), m.margin, w, h),
		text = box(pad, 4, w - 2 * pad, h - 8),
	}
end

-- CM2-SHOPAPPEAL-c: the server-wide purchase toast, in the storm banner's slot top-centre (PROVISIONAL).
UiTheme.SocialToast = {
	maxWidth = 340,
	compactMaxWidth = 260,
	height = 48,
	compactHeight = 36,
	textSize = 18,
	compactTextSize = 14,
	pad = 6,
	displayOrder = 9,
	waitSeconds = 8,
}

-- CM2-SHOPAPPEAL-c: the purchase toast top-centre between the tile column and the pill stack: icon left, text right.
function UiTheme.socialToastLayout(m: Metrics): { frame: Box, icon: Box, text: Box }
	local config = UiTheme.SocialToast
	local maxWidth = if m.compact then config.compactMaxWidth else config.maxWidth
	local h = if m.compact then config.compactHeight else config.height
	local pad = config.pad
	local w = math.min(maxWidth, m.width - 2 * hudSide(m))
	return {
		frame = box(math.floor((m.width - w) / 2), m.margin, w, h),
		icon = box(pad, pad, h - 2 * pad, h - 2 * pad),
		text = box(h, 4, w - h - pad, h - 8),
	}
end

-- CM2-UIREF-LM (mockup #s4 / #p4): header row (title plaque, company name, cash, red X), a left column of big
-- tiles and the body. The company box is nil where it would be narrower than 120 px.
function UiTheme.managerLayout(m: Metrics, manager: Box): ManagerLayout
	local padding = if m.compact then PHONE_MANAGER_PADDING else 12
	local cw = math.max(0, manager.w - 2 * padding)
	local ch = math.max(0, manager.h - 2 * padding)
	local titleWidth = if m.compact then 190 else UiTheme.Festive.plaqueMaxWidth
	local cashWidth = if m.compact then 140 else 220
	local gap = if m.compact then 6 else GAP
	local companyGap = if m.compact then 6 else 16
	local header = box(0, 0, cw, BUTTON_HEIGHT)
	local title = box(0, 0, titleWidth, BUTTON_HEIGHT)
	local close = if m.compact
		then box(cw - BUTTON_HEIGHT, 0, BUTTON_HEIGHT, BUTTON_HEIGHT)
		else UiTheme.cornerCloseBox(manager.w, padding, padding)
	local cashRight = if m.compact then close.x - gap else close.x - MANAGER_CLOSE_GAP
	local cash = box(cashRight - cashWidth, 0, cashWidth, BUTTON_HEIGHT)
	local companyX = titleWidth + companyGap
	local companyWidth = cash.x - gap - companyX
	local company: Box? = if companyWidth < 120 then nil else box(companyX, 0, companyWidth, BUTTON_HEIGHT)

	local tabs: { Box } = {}
	local count = #UiTheme.LotManagerTabs
	if m.compact then
		-- Phones: a column of icon-only tiles, scrolling when it does not fit (22a3c, mockup #p4).
		local tabBar = box(0, 50, PHONE_TAB_WIDTH, ch - 50)
		local tileHeight = math.max(BUTTON_HEIGHT, math.min(52, math.floor((tabBar.h - (count - 1) * 6) / count)))
		local scrolls = count * tileHeight + (count - 1) * 6 > tabBar.h
		local tileWidth = PHONE_TAB_WIDTH - (if scrolls then TAB_SCROLLBAR else 0)
		for index = 1, count do
			table.insert(tabs, box(0, (index - 1) * (tileHeight + 6), tileWidth, tileHeight))
		end
		return {
			padding = padding,
			header = header,
			title = title,
			close = close,
			cash = cash,
			company = company,
			tabBar = tabBar,
			tabs = tabs,
			body = box(58, 50, cw - 58, ch - 50),
			tabScrolls = scrolls,
			-- CM2-HOTFIX1-B: icon-only tiles; tabText is unused here.
			tabIcon = math.min(28, tileWidth - 16, tileHeight - 16),
			tabText = UiTheme.TextSize.Title,
		}
	end
	local tabBar = box(0, 56, 240, ch - 56)
	local tileHeight = math.max(BUTTON_HEIGHT, math.min(120, math.floor((tabBar.h - (count - 1) * 12) / count)))
	for index = 1, count do
		table.insert(tabs, box(0, (index - 1) * (tileHeight + 12), 240, tileHeight))
	end
	return {
		padding = padding,
		header = header,
		title = title,
		close = close,
		cash = cash,
		company = company,
		tabBar = tabBar,
		tabs = tabs,
		body = box(256, 56, cw - 256, ch - 56),
		tabScrolls = count * tileHeight + (count - 1) * 12 > tabBar.h,
		-- CM2-HOTFIX1-B: tile 240x120 (1920x1080) gives icon 45 / text 30.
		tabIcon = math.clamp(math.floor(tileHeight * 0.38), 24, 46),
		tabText = math.clamp(math.floor(tileHeight * 0.25), UiTheme.TextSize.Title, 30),
	}
end

-- CM2-LMFIX: the cash pill hugs its text, right-aligned and centred in `slot`; badge/value relative to the pill.
function UiTheme.managerCashLayout(m: Metrics, slot: Box, text: string): ManagerCashLayout
	local c = if m.compact then UiTheme.ManagerCash.compact else UiTheme.ManagerCash.regular
	local fixed = 2 * c.padX + c.badge + c.gap
	local w = math.min(slot.w, fixed + UiTheme.hudTextWidth(text, c.text))
	local h = math.min(slot.h, c.height)
	local pill = box(slot.x + slot.w - w, slot.y + (slot.h - h) // 2, w, h)
	local badge = box(c.padX, (h - c.badge) // 2, c.badge, c.badge)
	local value = box(c.padX + c.badge + c.gap, 0, math.max(0, w - fixed), h)
	return { pill = pill, badge = badge, value = value, textSize = c.text }
end

-- CM2-UIFIX1: the desktop corner close box in the content box of a window `windowW` wide (as UiKit.cornerClose).
function UiTheme.cornerCloseBox(windowW: number, padL: number, padT: number): Box
	local F = UiTheme.Festive
	return box(windowW - padL - F.closeSize + F.closeOut, -padT - F.closeOut, F.closeSize, F.closeSize)
end

-- CM2-LMSTYLE-0 (from CM2-UIREF-LMb): boxes of a Lot Manager tab centre inside the page content box (W x H). With a
-- summary the column sits right of the list; below 600 px (phones) or 786 px (big screens) it becomes a bottom bar.
-- Without a summary the list takes the width. `actionCount` action buttons sit left, the pill and the "i" right.
function UiTheme.tabFrameLayout(
	m: Metrics,
	W: number,
	H: number,
	withSummary: boolean,
	actionCount: number
): TabFrameLayout
	local big = not m.compact
	local stacked = W < (if big then 786 else 600)
	local summary: Box? = nil
	local bar: Box? = nil
	local barPrimary: Box? = nil
	local barSecondary: Box? = nil
	local barTotal: Box? = nil
	local L = W
	if withSummary then
		if not stacked then
			local oW = if big then 380 else 200
			summary = box(W - oW, 0, oW, H)
			L = W - oW - (if big then 16 else 8)
		else
			local barH = if big then 60 else 52
			local barBox = box(0, H - barH, W, barH)
			local place = box(W - 160, barBox.y + math.floor((barH - 44) / 2), 160, 44)
			local clear = box(place.x - 64, place.y, 56, 44)
			bar = barBox
			barPrimary = place
			barSecondary = clear
			barTotal = box(0, barBox.y, clear.x - 8, barH)
		end
	end
	local off = if big then 6 else 0
	local topH = if big then 56 else 44
	local rw = if big then 160 else 84
	local mw = math.min(if big then 240 else 160, math.floor((L - 68 - rw - (actionCount - 2) * 8) / actionCount))
	local iw = math.min(L, if big then 520 else 360)
	local ih = math.min(H - topH - 4, if big then 300 else 200)
	local listBottom = if bar then bar.y - 8 else H
	local actions: { Box } = {}
	for index = 1, actionCount do
		table.insert(actions, box((index - 1) * (mw + 8), off, mw, 44))
	end
	return {
		summary = summary,
		bar = bar,
		barPrimary = barPrimary,
		barSecondary = barSecondary,
		barTotal = barTotal,
		barTotalSize = if m.compact then 16 else 20,
		info = box(L - 44, off, 44, 44),
		pill = box(L - 52 - rw, off, rw, 44),
		actions = actions,
		status = box(0, topH + 4, L, 20),
		list = box(0, topH + 28, L, listBottom - topH - 28),
		infoCard = box(L - iw, topH + 4, iw, ih),
		textSize = if big then 15 else 14,
	}
end

-- CM2-UIREF-LMb: boxes of the Supplier centre inside the page content box (W x H); the Supplier view of
-- UiTheme.tabFrameLayout with two actions (Buy, Sell).
function UiTheme.supplierCentreLayout(m: Metrics, W: number, H: number, sellView: boolean): SupplierCentreLayout
	local f = UiTheme.tabFrameLayout(m, W, H, not sellView, 2)
	return {
		order = f.summary,
		bar = f.bar,
		barPlace = f.barPrimary,
		barClear = f.barSecondary,
		barTotal = f.barTotal,
		info = f.info,
		refresh = f.pill,
		modeBuy = f.actions[1],
		modeSell = f.actions[2],
		status = f.status,
		list = f.list,
		infoCard = f.infoCard,
		textSize = f.textSize,
	}
end

-- CM2-LMSTYLE-0 (from CM2-UIREF-LMb): the cards inside the list (LW wide), each with `rowsPerCard` rows. With a banner
-- the list starts with a band. Card i starts at y = cardsTop + (i - 1) * cardPitch; its row r is
-- box(pad, header + (r - 1) * rowPitch, LW - 2 * pad, rowHeight).
function UiTheme.tabListLayout(
	m: Metrics,
	LW: number,
	withBanner: boolean,
	rowsPerCard: number,
	cards: number
): TabListLayout
	local wide = not m.compact and LW >= 640
	local banner: Box? = nil
	local bannerButton: Box? = nil
	local bannerText: Box? = nil
	local cardsTop = 0
	if withBanner then
		local rh = if wide then 100 else 52
		banner = box(0, 0, LW, rh)
		local rb = if wide then box(LW - 272, 14, 260, 72) else box(LW - 124, 4, 118, 44)
		bannerButton = rb
		bannerText = box(12, 0, rb.x - 20, rh)
		cardsTop = rh + 12
	end
	local pad = if wide then 12 else 6
	local header = if wide then 56 else 28
	local rowHeight = if wide then 84 else 52
	local rowPitch = rowHeight + 4
	local cardHeight = header + rowsPerCard * rowPitch + pad
	local cardGap = if wide then 12 else 8
	local cardPitch = cardHeight + cardGap
	local rarW = if wide then 160 else 90
	return {
		banner = banner,
		bannerButton = bannerButton,
		bannerText = bannerText,
		cardsTop = cardsTop,
		pad = pad,
		header = header,
		rowHeight = rowHeight,
		rowPitch = rowPitch,
		cardHeight = cardHeight,
		cardGap = cardGap,
		cardPitch = cardPitch,
		name = box(pad, 0, LW - 2 * pad - rarW, header),
		tag = box(LW - pad - rarW, 0, rarW, header),
		contentHeight = cardsTop + math.max(0, cards * cardPitch - cardGap),
		nameSize = if wide then 22 else 15,
		stepSize = if wide then 24 else 17,
		qtySize = if wide then 20 else 15,
		bannerTextMax = if wide then 22 else 15,
		wide = wide,
	}
end

-- CM2-UIREF-LMb: the species cards inside the list (LW wide); the Supplier view of UiTheme.tabListLayout
-- (three size rows per card, the suggested-order band in the buy view).
function UiTheme.supplierListLayout(m: Metrics, LW: number, sellView: boolean, cards: number): SupplierListLayout
	local l = UiTheme.tabListLayout(m, LW, not sellView, 3, cards)
	return {
		recommend = l.banner,
		recButton = l.bannerButton,
		recText = l.bannerText,
		cardsTop = l.cardsTop,
		pad = l.pad,
		header = l.header,
		rowHeight = l.rowHeight,
		rowPitch = l.rowPitch,
		cardHeight = l.cardHeight,
		cardGap = l.cardGap,
		cardPitch = l.cardPitch,
		name = l.name,
		rarity = l.tag,
		contentHeight = l.contentHeight,
		nameSize = l.nameSize,
		wide = l.wide,
	}
end

-- CM2-LMSTYLE-0 (from CM2-UIREF-LMb): one row (RW wide) laid out right to left; `withExtra` adds a wide button
-- left of MAX (the SELL button) and `withArrow` adds the demand arrow left of the stepper.
function UiTheme.tabRowLayout(RW: number, wide: boolean, withExtra: boolean, withArrow: boolean): TabRowLayout
	-- CM2-SUPPROWS: larger picture and text, text moved right (owner 2026-12-03).
	local b, q, mx, sw, h, cy, ps, aw, p2, g, shift, textSize
	if wide then
		b, q, mx, sw, h, cy, ps, aw, p2, g, shift, textSize = 60, 74, 96, 120, 84, 12, 72, 28, 8, 8, 12, 19
	else
		b, q, mx, sw, h, cy, ps, aw, p2, g, shift, textSize = 44, 44, 56, 96, 52, 4, 42, 20, 4, 4, 4, 15
	end
	local x = RW - p2
	local function take(w: number): Box
		local placed = box(x - w, cy, w, b)
		x -= w + g
		return placed
	end
	local extra: Box? = nil
	if withExtra then
		extra = take(sw)
	end
	local max = take(mx)
	local plus = take(b)
	local qty = take(q)
	local minus = take(b)
	local arrow: Box? = nil
	if withArrow then
		arrow = box(x - aw, math.floor((h - aw) / 2), aw, aw)
		x -= aw + g
	end
	local tx = p2 + ps + g + shift
	return {
		extra = extra,
		max = max,
		plus = plus,
		qty = qty,
		minus = minus,
		arrow = arrow,
		picture = box(p2, math.floor((h - ps) / 2), ps, ps),
		nameLine = box(tx, 4, math.max(0, x - tx), math.floor(h / 2) - 4),
		infoLine = box(tx, math.floor(h / 2), math.max(0, x - tx), math.floor(h / 2) - 4),
		textSize = textSize,
		height = h,
	}
end

-- CM2-LMSTYLE-a: the three rows of a Pricing card (RW wide). Row 1: species picture, sentiment text and the
-- -5/-1/price/+1/+5 stepper; row 2: wholesale/typical and margin; row 3: the Small/Medium/Large prices.
function UiTheme.pricingRowLayout(RW: number, wide: boolean): PricingRowLayout
	local b, q, h, cy, ps, p2, g
	if wide then
		b, q, h, cy, ps, p2, g = 60, 96, 84, 12, 56, 8, 8
	else
		b, q, h, cy, ps, p2, g = 44, 56, 52, 4, 36, 4, 4
	end
	local x = RW - p2
	local function take(w: number): Box
		local placed = box(x - w, cy, w, b)
		x -= w + g
		return placed
	end
	local plus5 = take(b)
	local plus1 = take(b)
	local price = take(q)
	local minus1 = take(b)
	local minus5 = take(b)
	local tx = p2 + ps + g
	return {
		minus5 = minus5,
		minus1 = minus1,
		price = price,
		plus1 = plus1,
		plus5 = plus5,
		well = box(minus1.x - 2, cy - 2, plus1.x + plus1.w - minus1.x + 4, b + 4),
		picture = box(p2, math.floor((h - ps) / 2), ps, ps),
		sentiment = box(tx, 4, math.max(0, x - tx), h - 8),
		wholesale = box(p2, 4, RW - 2 * p2, math.floor(h / 2) - 4),
		margin = box(p2, math.floor(h / 2), RW - 2 * p2, math.floor(h / 2) - 4),
		sizes = box(p2, 4, RW - 2 * p2, h - 8),
		height = h,
	}
end

-- CM2-LMSTYLE-b: the row of an Employees card (RW wide): picture, role and info lines (a text box for the
-- break-area hint), the energy bar on wide cards and the Hire button at the right.
function UiTheme.staffRowLayout(RW: number, wide: boolean): StaffRowLayout
	local h, bh, hw, ps, p2, g
	if wide then
		h, bh, hw, ps, p2, g = 84, 60, 220, 56, 8, 8
	else
		h, bh, hw, ps, p2, g = 52, 44, 140, 36, 4, 4
	end
	local hire = box(RW - p2 - hw, math.floor((h - bh) / 2), hw, bh)
	local tx = p2 + ps + g
	local tw = math.max(0, hire.x - g - tx)
	local roleLine, infoLine, bar
	if wide then
		roleLine = box(tx, 4, tw, 26)
		infoLine = box(tx, 32, tw, 26)
		bar = box(tx, 64, math.min(200, tw), 10)
	else
		roleLine = box(tx, 4, tw, 22)
		infoLine = box(tx, 26, tw, 22)
	end
	return {
		hire = hire,
		picture = box(p2, math.floor((h - ps) / 2), ps, ps),
		roleLine = roleLine,
		infoLine = infoLine,
		text = box(tx, 4, tw, h - 8),
		bar = bar,
		height = h,
	}
end

-- CM2-LMSTYLE-c: the Land list (LW wide): two rows per card (a details row below the icon row) on wide pages,
-- four on narrow ones so the stacked "You need" and "You get" boxes fit. The details row spans the card's
-- remaining rows (detailsY, detailsHeight) below row 1.
function UiTheme.landListLayout(m: Metrics, LW: number, cards: number): LandListLayout
	local rows = 2
	local l = UiTheme.tabListLayout(m, LW, false, rows, cards)
	if not l.wide then
		rows = 4
		l = UiTheme.tabListLayout(m, LW, false, rows, cards)
	end
	return {
		list = l,
		rowsPerCard = rows,
		detailsY = l.header + l.rowPitch,
		detailsHeight = (rows - 1) * l.rowPitch - 4,
	}
end

-- CM2-LMSTYLE-c: one Land card (RW wide). Row 1 is the Employees row (buy = the hire button, statusLine and
-- nextLine = its two text lines); the details boxes are relative to the details row (height detailsHeight):
-- side by side on wide pages, stacked on narrow ones.
function UiTheme.landRowLayout(RW: number, wide: boolean, detailsHeight: number): LandRowLayout
	local r = UiTheme.staffRowLayout(RW, wide)
	local p2, g = 4, 6
	if wide then
		p2, g = 8, 12
	end
	local needs, gets
	if wide then
		local w = math.floor((RW - 2 * p2 - g) / 2)
		needs = box(p2, 0, w, detailsHeight)
		gets = box(p2 + w + g, 0, RW - p2 - (p2 + w + g), detailsHeight)
	else
		local h = math.floor((detailsHeight - g) / 2)
		needs = box(p2, 0, RW - 2 * p2, h)
		gets = box(p2, h + g, RW - 2 * p2, detailsHeight - h - g)
	end
	return {
		buy = r.hire,
		picture = r.picture,
		statusLine = r.roleLine,
		nextLine = r.infoLine,
		needs = needs,
		gets = gets,
		height = r.height,
	}
end

-- CM2-UIREF-LMb: one species/size row (RW wide); the sell view adds a SELL button and drops the demand arrow.
function UiTheme.supplierSizeRowLayout(RW: number, sellView: boolean, wide: boolean): SupplierSizeRowLayout
	local r = UiTheme.tabRowLayout(RW, wide, sellView, not sellView)
	return {
		sell = r.extra,
		max = r.max,
		plus = r.plus,
		qty = r.qty,
		minus = r.minus,
		arrow = r.arrow,
		picture = r.picture,
		nameLine = r.nameLine,
		infoLine = r.infoLine,
		height = r.height,
	}
end

-- CM2-LMSTYLE-0 (from CM2-UIREF-LMb): the summary column (OW x OH), e.g. "Your order" of the buy view.
function UiTheme.tabSummaryLayout(m: Metrics, OW: number, OH: number): TabSummaryLayout
	if not m.compact then
		local p = 20
		local iw = OW - 40
		local recentTitle = box(p, OH - p - 114, iw, 24)
		local recent: { Box } = {}
		for index = 1, 4 do
			table.insert(recent, box(p, recentTitle.y + 26 + (index - 1) * 22, iw, 22))
		end
		local primary = box(p, recentTitle.y - 84, iw, 72)
		local total = box(p, primary.y - 60, iw, 52)
		local count = box(p, total.y - 48, iw - 104, 44)
		return {
			title = box(p, p, iw, 44),
			lines = box(p, p + 52, iw, math.max(0, count.y - p - 60)),
			count = count,
			secondary = box(p + iw - 96, count.y, 96, 44),
			total = total,
			primary = primary,
			recentTitle = recentTitle,
			recent = recent,
			titleSize = 22,
			totalSize = 32,
			buttonSize = 22,
		}
	end
	local p = 8
	local iw = OW - 16
	local primary = box(p, OH - 52, iw, 44)
	local total = box(p, primary.y - 34, iw, 30)
	local count = box(p, total.y - 48, iw - 60, 44)
	return {
		title = box(p, p, iw, 24),
		lines = box(p, 36, iw, math.max(0, count.y - 40)),
		count = count,
		secondary = box(p + iw - 56, count.y, 56, 44),
		total = total,
		primary = primary,
		recentTitle = nil,
		recent = {},
		titleSize = 15,
		totalSize = 20,
		buttonSize = 15,
	}
end

-- CM2-LMTABS (PROVISIONAL values): the title, the empty note and the stat cards of a Catalog or Analytics page W px
-- wide. Three columns from 900 px, two from 420 px, else one; the in-cell boxes are relative to the card.
function UiTheme.statGridLayout(m: Metrics, W: number, count: number): StatGridLayout
	local compact = m.compact
	local gap = if compact then 8 else 12
	local titleH = if compact then 28 else 40
	local cellH = if compact then 80 else 120
	local pad = if compact then 8 else 12
	local iconPx = if compact then 40 else 56
	local labelH = if compact then 18 else 24
	local valueH = if compact then 28 else 40
	local noteH = if compact then 18 else 24
	local columns = if W >= 900 then 3 elseif W >= 420 then 2 else 1
	local cellW = math.max(0, math.floor((W - (columns - 1) * gap) / columns))
	local cells: { Box } = {}
	for i = 1, count do
		local col = (i - 1) % columns
		local row = (i - 1) // columns
		table.insert(cells, box(col * (cellW + gap), titleH + gap + row * (cellH + gap), cellW, cellH))
	end
	local textX = 2 * pad + iconPx
	local textW = math.max(0, cellW - textX - pad)
	local last = cells[#cells]
	return {
		title = box(0, 0, W, titleH),
		empty = box(0, titleH + gap, W, cellH),
		cells = cells,
		icon = box(pad, (cellH - iconPx) // 2, iconPx, iconPx),
		label = box(textX, pad, textW, labelH),
		value = box(textX, pad + labelH, textW, valueH),
		note = box(textX, pad + labelH + valueH, textW, noteH),
		height = if last ~= nil then last.y + last.h else titleH + gap + cellH,
		textSize = if compact then 14 else 18,
		valueSize = if compact then 22 else 30,
		titleSize = if compact then 18 else 24,
	}
end

-- CM2-UIREF-LMb: the "Your order" column (OW x OH) of the buy view; the Supplier view of UiTheme.tabSummaryLayout.
function UiTheme.supplierOrderLayout(m: Metrics, OW: number, OH: number): SupplierOrderLayout
	local s = UiTheme.tabSummaryLayout(m, OW, OH)
	return {
		title = s.title,
		lines = s.lines,
		count = s.count,
		clear = s.secondary,
		total = s.total,
		placeOrder = s.primary,
		recentTitle = s.recentTitle,
		recent = s.recent,
		titleSize = s.titleSize,
		totalSize = s.totalSize,
		buttonSize = s.buttonSize,
	}
end

-- CM2-UVF12: Pricing card boxes relative to the card. Compact screens use a 160 px card so one
-- whole card with its 44 px -5/-1/+1/+5 row fits the phone page (>= 162 px high, 22a3c).
function UiTheme.pricingCardLayout(m: Metrics): PricingCardLayout
	if not m.compact then
		return {
			cardHeight = 180,
			pitch = 188,
			name = box(10, 6, 304, 20),
			sentiment = box(10, 28, 304, 18),
			wholesaleTypical = box(10, 48, 304, 30),
			margin = box(10, 80, 304, 18),
			sizes = box(10, 98, 304, 28),
			price = box(130, 128, 64, 44),
			controlsY = 128,
			controlsHeight = 44,
		}
	end
	return {
		cardHeight = 160,
		pitch = 168,
		name = box(10, 2, 304, 18),
		sentiment = box(10, 20, 304, 16),
		wholesaleTypical = box(10, 36, 304, 28),
		margin = box(10, 64, 304, 16),
		sizes = box(10, 80, 304, 28),
		price = box(130, 112, 64, BUTTON_HEIGHT),
		controlsY = 112,
		controlsHeight = BUTTON_HEIGHT,
	}
end

local COMPACT_FOOTER_MIN = 200

function UiTheme.dialogLayout(m: Metrics, spec: DialogSpec): DialogLayout
	local hasFooter = not (spec.footerHeight == 0 and spec.listTop == 0)
	local frame: Box
	if m.compact then
		-- Phones cap dialogs at 70 % x 80 % of the safe area (PRODUCT_SPEC "Compact on phone", 22a3b).
		local w = math.min(m.width - 2 * m.margin, 760, math.floor(0.7 * m.width))
		local h = math.min(m.height - 2 * m.margin, math.floor(0.8 * m.height))
		h = math.min(h, spec.compactMaxHeight or h)
		frame = box(math.floor((m.width - math.max(0, w)) / 2), math.floor((m.height - math.max(0, h)) / 2), w, h)
	else
		-- CM2-UICENTER: centred on both axes; a plaque that straddles the top edge counts into the window.
		local over = if spec.plaque then UiTheme.Festive.plaqueOverhang else 0
		local w = math.min(spec.maxWidth, math.floor(m.width * spec.widthScale), m.width - 2 * m.margin)
		local h = math.min(spec.maxHeight, math.floor(m.height * spec.heightScale), m.height - 2 * m.margin - over)
		frame = box(math.floor((m.width - w) / 2), over + math.floor((m.height - over - h) / 2), w, h)
	end
	if spec.keepTiles then
		-- CM2-LAYOUT5 A3 D3: a light panel (festive frame included) ends above the action tiles: moved up,
		-- on desktop also shrunk; the phone keeps its height.
		local limit = UiTheme.actionRowTop(m) - UiTheme.festiveOutset(m) - 4
		local minTop = m.margin + (if spec.plaque then UiTheme.Festive.plaqueOverhang else 0)
		if frame.y + frame.h > limit then
			local y = math.max(minTop, limit - frame.h)
			local h = if m.compact then frame.h else math.max(0, math.min(frame.h, limit - y))
			frame = box(frame.x, y, frame.w, h)
		end
	end
	local iw = math.max(0, frame.w - 24)
	local ih = math.max(0, frame.h - 24)

	local list: Box? = nil
	local footer: Box? = nil
	local rightHeader: Box? = nil
	local leftWidth = iw
	if m.compact then
		local footerHeight = spec.compactFooterHeight or spec.footerHeight
		if hasFooter and footerHeight == 0 then
			-- CM2-POLISH (a): no footer column on phones either (the Shop): the desktop shape, full-width list.
			leftWidth = iw
			list = box(0, spec.listTop, iw, ih - spec.listTop)
			footer = box(0, ih, iw, 0)
			rightHeader = nil
		else
			leftWidth = math.max(0, math.min(math.floor((iw - 12) * 0.55), iw - 12 - COMPACT_FOOTER_MIN))
		end
		if hasFooter and footerHeight > 0 then
			list = box(0, spec.listTop, leftWidth, ih - spec.listTop)
			footer = box(leftWidth + 12, ih - footerHeight, iw - 12 - leftWidth, footerHeight)
			if spec.compactHeaderInFooter then
				rightHeader =
					box(footer.x, footer.y + footer.h - BUTTON_HEIGHT, math.floor(0.6 * footer.w) - 4, BUTTON_HEIGHT)
			else
				rightHeader = box(leftWidth + 12, 0, iw - 12 - leftWidth, BUTTON_HEIGHT)
			end
		end
	elseif hasFooter then
		list =
			box(0, spec.listTop, iw, ih - spec.listTop - spec.footerHeight - (if spec.footerHeight > 0 then GAP else 0))
		footer = box(0, ih - spec.footerHeight, iw, spec.footerHeight)
	end

	return {
		compact = m.compact,
		frame = frame,
		innerWidth = iw,
		innerHeight = ih,
		list = list,
		footer = footer,
		leftWidth = leftWidth,
		rightHeader = rightHeader,
	}
end

-- Finder footer on phones (22a3b), relative to the footer (height 148): three size buttons, the
-- hint or own listing, then Start or Stop beside Close.
function UiTheme.finderFooterCompact(w: number): { [string]: Box }
	local unit = math.floor((w - 8) / 3)
	local half = math.floor((w - 6) / 2)
	local boxes: { [string]: Box } = {}
	for i, key in ipairs({ "Size_Duo", "Size_Trio", "Size_Quad" }) do
		boxes[key] = box((i - 1) * (unit + 4), 0, unit, 44)
	end
	boxes.StartHint = box(0, 50, w, 48)
	boxes.OwnListing = box(0, 50, w, 48)
	boxes.StartListing = box(0, 104, half, 44)
	boxes.StopListing = box(0, 104, half, 44)
	boxes.Close = box(half + 6, 104, w - half - 6, 44)
	return boxes
end

-- Delete confirm on phones (22a3b), relative to the dialog's inner area: compact delete confirm puts
-- name and buttons in one row (content 194 px).
function UiTheme.deleteConfirmRow(iw: number): { [string]: Box }
	local nameW = math.floor(iw * 0.5) - 4
	local bw = math.floor((iw - nameW - 16) / 2)
	return {
		ConfirmName = box(0, 150, nameW, 44),
		ConfirmDelete = box(nameW + 8, 150, bw, 44),
		Cancel = box(nameW + 16 + bw, 150, iw - nameW - 16 - bw, 44),
	}
end

-- Stocking bar (CM2-G14): one row of controls on regular screens, two rows on compact screens
-- or when one row would make the controls narrower than MinTouch. Control boxes are relative
-- to the frame; every value is clamped to >= 0. CM2-UVF10: the compact bar gives the reason two
-- lines (rows at y 58 and 106, still inside the 154 px frame).
local STOCKING_GAP = 6
local STOCKING_PADDING = 8
local STOCKING_MAX_WIDTH = 760
local STOCKING_DESKTOP_LIFT = 12 -- CM2-VIBE4f: the regular bar sits 12 px higher (>= 24 px from the screen bottom)
local STOCKING_SINGLE_ROW = {
	"SizeSmall",
	"SizeMedium",
	"SizeLarge",
	"Rotate",
	"Row",
	"GapDown",
	"Gap",
	"GapUp",
	"Store",
	"Done",
	"Place",
}
local STOCKING_TOP_ROW = { "SizeSmall", "SizeMedium", "SizeLarge", "Rotate", "Store", "Done" }
local STOCKING_BOTTOM_ROW = { "Row", "GapDown", "Gap", "GapUp", "Place" }

local function clampedBox(x: number, y: number, w: number, h: number): Box
	return { x = math.max(0, x), y = math.max(0, y), w = math.max(0, w), h = math.max(0, h) }
end

-- CM2-PLACEBAR: the festive garland's box inside a window of width `frameW` without UIPadding. Keep in step
-- with `UiKit.festive` (ring, outset, garland height and their compact scaling).
function UiTheme.festiveGarlandBox(frameW: number, compact: boolean): Box
	local F = UiTheme.Festive
	local k = if compact then UiTheme.Skin.compactDecor else 1
	local side = if compact then F.outsetCompact else F.outset
	local ring = F.ring * k
	return box(ring - side, ring - side - 2, frameW + 2 * side - 2 * ring, F.garlandHeight * k)
end

-- CM2-PLACEBAR: the "top" placed icon inside `control`, centred horizontally, 3 px below the top edge.
function UiTheme.topIconBox(control: Box): Box
	return {
		x = control.x + (control.w - UiTheme.Icon.top) / 2,
		y = control.y + 3,
		w = UiTheme.Icon.top,
		h = UiTheme.Icon.top,
	}
end

-- CM2-PLACEBAR (PROVISIONAL; 12 = HUD text floor): the key cap on the Rotate button.
UiTheme.StockingKeyCap = { size = 14, inset = 15, top = 3, textSize = 12 }

-- CM2-PLACEBAR: the key cap's box inside the placement bar, or nil where it would touch the Rotate icon.
function UiTheme.stockingKeyCap(rotate: Box): Box?
	local K = UiTheme.StockingKeyCap
	local cap = box(rotate.x + rotate.w - K.inset, rotate.y + K.top, K.size, K.size)
	local icon = UiTheme.topIconBox(rotate)
	if cap.x >= icon.x + icon.w + 1 then
		return cap
	end
	return nil
end

function UiTheme.stockingBarLayout(m: Metrics): StockingBarLayout
	local controls: { [string]: Box } = {}
	-- Place spans two cells (2 units + one gap).
	local function row(ids: { string }, y: number, unit: number)
		local x = STOCKING_PADDING
		for _, id in ipairs(ids) do
			local width = if id == "Place" then 2 * unit + STOCKING_GAP else unit
			controls[id] = clampedBox(x, y, width, BUTTON_HEIGHT)
			x += width + STOCKING_GAP
		end
	end
	local regularWidth = math.min(STOCKING_MAX_WIDTH, m.width - 2 * (m.margin + m.railWidth + RAIL_SIDE_PADDING))
	local singleUnit = math.floor((regularWidth - 2 * STOCKING_PADDING - 11 * STOCKING_GAP) / 12)
	if not m.compact and singleUnit >= UiTheme.MinTouch then
		local w = regularWidth
		row(STOCKING_SINGLE_ROW, 58, singleUnit)
		return {
			frame = clampedBox(
				math.floor((m.width - w) / 2),
				m.height - m.margin - 110 - STOCKING_DESKTOP_LIFT,
				w,
				110
			),
			header = clampedBox(8, 0, w - 16, 22),
			reason = clampedBox(8, 30, w - 184, 20),
			waiting = clampedBox(w - 168, 30, 160, 20),
			garland = UiTheme.festiveGarlandBox(w, false),
			keyCap = UiTheme.stockingKeyCap(controls.Rotate),
			controls = controls,
			twoRows = false,
		}
	end
	local w = if m.compact then math.floor(0.5 * m.width) else regularWidth
	local unit = math.floor((w - 2 * STOCKING_PADDING - 5 * STOCKING_GAP) / 6)
	-- CM2-PLACEBAR: rows at 60/108 on compact so the reason (y 28..58) clears the first row; the title and
	-- reason sit below the garland (the desktop header row overlaps it on purpose: the plaque straddles the edge).
	row(STOCKING_TOP_ROW, if m.compact then 60 else 52, unit)
	row(STOCKING_BOTTOM_ROW, if m.compact then 108 else 102, unit)
	local x: number
	if m.compact then
		-- The bar ends left of the pill stack and starts right of the tile column.
		local tiles, pills = UiTheme.HudTiles.compact, UiTheme.HudPills.compact
		local columnEnd = tiles.left + tiles.wide.w + GAP
		x = math.max(columnEnd, math.min(math.floor(0.3 * m.width), m.width - pills.right - pills.width - GAP - w))
	else
		x = math.floor((m.width - w) / 2)
	end
	return {
		frame = clampedBox(x, m.height - m.margin - 154 - (if m.compact then 0 else STOCKING_DESKTOP_LIFT), w, 154),
		header = if m.compact then clampedBox(8, 10, w - 16, 18) else clampedBox(8, 0, w - 16, 22),
		reason = if m.compact then clampedBox(8, 28, w - 16, 30) else clampedBox(8, 30, w - 184, 20),
		waiting = if m.compact then nil else clampedBox(w - 168, 30, 160, 20),
		garland = UiTheme.festiveGarlandBox(w, m.compact),
		keyCap = UiTheme.stockingKeyCap(controls.Rotate),
		controls = controls,
		twoRows = true,
	}
end

-- Plot picker (CM2-PP): a bottom panel (title, prev/next, plot number, status, message, Back,
-- Choose) and a centred confirm frame above it.
function UiTheme.plotPickerLayout(m: Metrics): PlotPickerLayout
	-- Phones cap both frames at 70 % of the width (PRODUCT_SPEC "Compact on phone").
	local cap = if m.compact then math.floor(0.7 * m.width) else math.huge
	local w = math.min(520, m.width - 2 * m.margin, cap)
	local panel = box(math.floor((m.width - w) / 2), m.height - m.margin - 176, w, 176)
	local half = math.floor((w - 36) / 2)
	local cw = math.min(360, m.width - 2 * m.margin, cap)
	local cx = math.floor((m.width - cw) / 2)
	-- Short screens get the one-row confirm (22a (g)): the 120 px frame would reach into the panel.
	local top = if m.compact then panel.y else panel.y - UiTheme.Festive.plaqueOverhang
	local tall = top >= 120 + 2 * m.margin
	local confirm: Box
	local confirmText: Box
	local yes: Box
	local no: Box
	if tall then
		confirm = box(cx, math.max(m.margin, math.floor((top - 120) / 2)), cw, 120)
		local ch = math.floor((cw - 36) / 2)
		confirmText = box(12, 10, cw - 24, 44)
		yes = box(12, 64, ch, 44)
		no = box(24 + ch, 64, cw - 36 - ch, 44)
	else
		confirm = box(cx, math.max(m.margin, math.floor((top - 64) / 2)), cw, 64)
		confirmText = box(12, 10, cw - 224, 44)
		yes = box(cw - 200, 10, 88, 44)
		no = box(cw - 100, 10, 88, 44)
	end
	return {
		panel = panel,
		title = box(12, 6, w - 24, 28),
		prevButton = box(12, 40, 52, 52),
		nextButton = box(w - 64, 40, 52, 52),
		plotNumber = box(72, 40, w - 144, 24),
		status = box(72, 64, w - 144, 32),
		message = box(12, 98, w - 24, 18),
		back = box(12, 120, half, 44),
		choose = box(24 + half, 120, w - 36 - half, 44),
		confirm = confirm,
		confirmText = confirmText,
		yes = yes,
		no = no,
	}
end

-- 1615 -> "1,615", -1200 -> "-1,200"; the fraction is dropped.
function UiTheme.formatMoney(value: number): string
	if value ~= value or value == math.huge or value == -math.huge then
		return "0"
	end
	local whole = math.floor(value)
	local sign = if whole < 0 then "-" else ""
	local digits = string.format("%d", math.abs(whole))
	local count = 1
	while count > 0 do
		digits, count = string.gsub(digits, "^(%d+)(%d%d%d)", "%1,%2")
	end
	return sign .. digits
end

-- True when the two boxes share a positive area.
function UiTheme.overlaps(a: Box, b: Box): boolean
	if a.w <= 0 or a.h <= 0 or b.w <= 0 or b.h <= 0 then
		return false
	end
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

function UiTheme.inside(b: Box, width: number, height: number): boolean
	return b.x >= 0 and b.y >= 0 and b.x + b.w <= width and b.y + b.h <= height
end

-- True when every edge of `inner` lies within `outer` grown by `tolerance` on each side.
function UiTheme.contains(outer: Box, inner: Box, tolerance: number): boolean
	return inner.x >= outer.x - tolerance
		and inner.y >= outer.y - tolerance
		and inner.x + inner.w <= outer.x + outer.w + tolerance
		and inner.y + inner.h <= outer.y + outer.h + tolerance
end

-- CM2-PLAQUE: width of a straddling title plaque (text, pads, icon, slack; clear of the close X).
function UiTheme.plaqueWidth(textWidth: number, iconSpace: number, hostWidth: number): number
	local F = UiTheme.Festive
	local w = math.ceil(textWidth) + 2 * F.plaquePad + iconSpace + F.plaqueSlack
	w = math.min(w, F.plaqueMaxWidth)
	if hostWidth > 0 then
		w = math.min(w, hostWidth - 2 * (F.closeSize + 16))
	end
	return math.max(w, 0)
end

-- CM2-PLAQUE: where a label draws its text (TextBounds placed by alignment inside the padded box).
function UiTheme.textExtent(
	labelBox: Box,
	pad: { left: number, right: number, top: number, bottom: number },
	boundsW: number,
	boundsH: number,
	alignX: string,
	alignY: string
): Box
	local cx = labelBox.x + pad.left
	local cw = labelBox.w - pad.left - pad.right
	local cy = labelBox.y + pad.top
	local ch = labelBox.h - pad.top - pad.bottom
	local x = if alignX == "Left" then cx elseif alignX == "Right" then cx + cw - boundsW else cx + (cw - boundsW) / 2
	local y = if alignY == "Top" then cy elseif alignY == "Bottom" then cy + ch - boundsH else cy + (ch - boundsH) / 2
	return { x = x, y = y, w = boundsW, h = boundsH }
end

-- CM2-PLAQUE: first problem of a title plaque, or nil.
function UiTheme.plaqueProblem(plaque: Box, text: Box, icon: Box?, truncated: boolean, close: Box?): string?
	if truncated then
		return "trunc"
	end
	if not UiTheme.contains(plaque, text, 1) then
		return "text"
	end
	if icon and not UiTheme.contains(plaque, icon, 1) then
		return "icon"
	end
	if close and UiTheme.overlaps(plaque, close) then
		return "close"
	end
	return nil
end

-- True when `inner` lies in the gui box, or in the gui box extended into the free part of the top-bar row.
function UiTheme.onScreen(guiBox: Box, topbar: Topbar, inner: Box, tolerance: number): boolean
	if UiTheme.contains(guiBox, inner, tolerance) then
		return true
	end
	if topbar.rise > 0 then
		local left = math.max(guiBox.x, topbar.left)
		local right = math.min(guiBox.x + guiBox.w, topbar.right)
		return UiTheme.contains(
			{ x = left, y = guiBox.y - topbar.rise, w = right - left, h = guiBox.h + topbar.rise },
			inner,
			tolerance
		)
	end
	return false
end

-- CM2-V2-HIDE A1: `grown` inside a scrolling frame's box `outer`: clear of the bar on the right while it shows,
-- and inside the canvas (height `canvasHeight`, scrolled by `scrollY`) vertically.
function UiTheme.fitsScroll(outer: Box, grown: Box, bar: number, scrollY: number, canvasHeight: number): boolean
	local canvasY = grown.y - outer.y + scrollY
	return grown.x >= outer.x
		and grown.x + grown.w <= outer.x + outer.w - bar
		and canvasY >= 0
		and canvasY + grown.h <= canvasHeight
end

-- `b` grown by ClipInset on every side (a clipping bar placed outward so its content box stays put).
function UiTheme.clipBox(b: Box): Box
	local inset = UiTheme.ClipInset
	return { x = b.x - inset, y = b.y - inset, w = b.w + 2 * inset, h = b.h + 2 * inset }
end

-- "Plot_01" -> "1" for the status line; nil -> "?"; anything else is shown as it is.
function UiTheme.plotNumber(plotId: unknown): string
	if plotId == nil then
		return "?"
	end
	local digits = if type(plotId) == "string" then string.match(plotId, "^Plot_(%d+)$") else nil
	if digits then
		return tostring(tonumber(digits))
	end
	return tostring(plotId)
end

-- CM2-AUDITFIX1a (audit AU-41): seconds a centre toast stays, by its word count. A word is a
-- token with a letter after removing format codes (as Localization_Test counts words).
function UiTheme.toastSeconds(text: string): number
	local words = 0
	for token in string.gmatch((string.gsub(text, "%%%a", "")), "%S+") do
		if string.find(token, "[%a\128-\255]") then
			words += 1
		end
	end
	return math.clamp(2 + 0.35 * words, 3, 5.5)
end

return UiTheme
