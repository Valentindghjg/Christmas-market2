--!strict
-- CM2-LAYOUTCAM (docs/plans/CM2-LAYOUTCAM.md): the pure maths and state machine of the overhead
-- camera in layout mode. No Roblox types; src/client/LayoutCamera.lua owns the camera.
local GameConfig = require(script.Parent.GameConfig)

local LayoutView = {}

-- PROVISIONAL (CM2-LAYOUTCAM): tween time, the screen insets kept free around the lot, the share
-- of the screen the bottom bar may take, the safety margin and the camera height limits.
LayoutView.CONFIG = {
	TweenSeconds = 0.6,
	TopInsetScale = 0.16,
	SideInsetScale = 0.10,
	MaxBottomScale = 0.5,
	Margin = 1.06,
	MinHeight = 30,
	MaxHeight = 400,
	-- CM2-LAYOUT5 R6 (PROVISIONAL): at most GlowMax pulsing glows; one pulse per GlowPeriod seconds
	-- between the fill transparencies GlowFillMin and GlowFillMax; outline transparency and colour.
	GlowMax = 24,
	GlowPeriod = 1.2,
	GlowFillMin = 0.2,
	GlowFillMax = 0.75,
	GlowOutline = 0,
	GlowColor = { 255, 214, 102 },
}

export type Bounds = { minX: number, maxX: number, minZ: number, maxZ: number }
export type View = { width: number, height: number, fov: number, insetBottom: number }
export type Frame = { centerX: number, centerZ: number, height: number }

local CONFIG = LayoutView.CONFIG

-- The lot rectangle in lot coordinates for a lot expansion level (non-finite counts as 0).
function LayoutView.bounds(level: number): Bounds
	local maxLevel = GameConfig.Progression.LotExpansion.maxLevel
	local value = level
	if value ~= value or value == math.huge or value == -math.huge then
		value = 0
	end
	value = math.clamp(math.floor(value), 0, maxLevel)
	local placement = GameConfig.Placement
	return {
		minX = -placement.LotHalfWidth,
		maxX = placement.LotHalfWidth,
		minZ = -(placement.LotHalfDepth + placement.BackDepthPerLevel * value),
		maxZ = placement.LotHalfDepth,
	}
end

local function insets(view: View): (number, number, number)
	local top = CONFIG.TopInsetScale * view.height
	local side = CONFIG.SideInsetScale * view.width
	local bottom = math.clamp(view.insetBottom, 0, CONFIG.MaxBottomScale * view.height)
	return top, side, bottom
end

-- Camera centre (lot x, z) and height above the ground so the whole lot fits between the insets.
function LayoutView.frame(level: number, view: View): Frame
	local bounds = LayoutView.bounds(level)
	local W, H = view.width, view.height
	local top, side, bottom = insets(view)
	local tV = math.tan(math.rad(view.fov) / 2)
	local tH = tV * W / H
	local F = H - top - bottom
	local G = W - 2 * side
	local hV = (bounds.maxZ - bounds.minZ) * H / (2 * tV * F)
	local hH = (bounds.maxX - bounds.minX) * W / (2 * tH * G)
	local height = math.clamp(math.max(hV, hH) * CONFIG.Margin, CONFIG.MinHeight, CONFIG.MaxHeight)
	local centerZ = (bounds.minZ + bounds.maxZ) / 2 + (H / 2 - (top + F / 2)) * height * tV / (H / 2)
	return { centerX = 0, centerZ = centerZ, height = height }
end

-- The screen pixel of the lot point (x, z) seen from the overhead frame.
function LayoutView.project(frame: Frame, view: View, x: number, z: number): (number, number)
	local W, H = view.width, view.height
	local tV = math.tan(math.rad(view.fov) / 2)
	local tH = tV * W / H
	local px = W / 2 + (x - frame.centerX) / (frame.height * tH) * W / 2
	local py = H / 2 + (z - frame.centerZ) / (frame.height * tV) * H / 2
	return px, py
end

export type State = "Idle" | "Entering" | "Overhead" | "Leaving"
export type Event = "enter" | "exit" | "exitNow" | "tweenDone"

local TRANSITIONS: { [string]: { [string]: { state: State, actions: { string } } } } = {
	Idle = {
		enter = { state = "Entering", actions = { "save", "lockControls", "tweenIn" } },
	},
	Entering = {
		exit = { state = "Leaving", actions = { "cancelTween", "tweenOut" } },
		exitNow = { state = "Idle", actions = { "cancelTween", "restore", "unlockControls" } },
		tweenDone = { state = "Overhead", actions = {} },
	},
	Overhead = {
		exit = { state = "Leaving", actions = { "tweenOut" } },
		exitNow = { state = "Idle", actions = { "restore", "unlockControls" } },
	},
	Leaving = {
		enter = { state = "Entering", actions = { "cancelTween", "tweenIn" } },
		exitNow = { state = "Idle", actions = { "cancelTween", "restore", "unlockControls" } },
		tweenDone = { state = "Idle", actions = { "restore", "unlockControls" } },
	},
}

-- The next state and the ordered actions for one event; an unlisted pair changes nothing.
function LayoutView.step(state: State, event: Event): (State, { string })
	local row = TRANSITIONS[state]
	local transition = row and row[event]
	if transition == nil then
		return state, {}
	end
	return transition.state, table.clone(transition.actions)
end

-- CM2-LAYOUT5 R5: the bar's hint key; an empty lot wins, then a selection, then the input kind.
-- CM2-RC10-FULLFIX: a selected HQ gets its own hint (it cannot be put away). CM2-LAYOUTFREE-a: so
-- does every selected fixture without Put away (`fixture`).
function LayoutView.hintKey(selected: boolean, empty: boolean, touch: boolean, fixture: boolean?): string
	if empty then
		return "layoutEmpty"
	elseif selected and fixture == true then
		return "layoutHintHq"
	elseif selected then
		return "layoutHintSelected"
	elseif touch then
		return "layoutHintTap"
	end
	return "layoutHintClick"
end

-- CM2-LAYOUT5: widths of the three action buttons (unit) and of the 1.5 times wider Done button in a
-- bar row of `inner` pixels with `gap` between the buttons; unit is capped at maxUnit.
function LayoutView.barButtons(inner: number, gap: number, maxUnit: number): (number, number)
	local unit = math.max(0, math.min(maxUnit, math.floor((inner - 3 * gap) / 4.5)))
	local done = math.floor(1.5 * unit)
	return unit, done
end

-- CM2-LAYOUTFREE-b2: the fixtures layout mode selects one by one, in glow order (the five
-- GameConfig.HqMove.FixtureIds, then the break area of CM2-LAYOUTFREE-a).
LayoutView.FIXTURE_ORDER = { "Stand", "Checkout", "Checkout2", "Checkout3", "Netting", "breakArea" }

-- CM2-LAYOUTFREE-b2: the plot child model name of each fixture selection id.
local FIXTURE_MODELS: { [string]: string } = {
	Stand = "StarterSalesTent",
	Checkout = "CheckoutCounter",
	Checkout2 = "CheckoutCounter_2",
	Checkout3 = "CheckoutCounter_3",
	Netting = "NettingMachine",
	breakArea = "BreakArea",
}

local FIXTURE_IDS: { [string]: string } = {}
for id, name in FIXTURE_MODELS do
	FIXTURE_IDS[name] = id
end

-- CM2-LAYOUTFREE-a, CM2-LAYOUTFREE-b2: the selection id of a direct plot child (one per fixture
-- model: the HQ, each checkout counter, the netting machine, the break area), else nil.
function LayoutView.fixtureId(childName: string): string?
	return FIXTURE_IDS[childName]
end

-- CM2-LAYOUTFREE-b2: the plot child model name of a fixture selection id, else nil.
function LayoutView.fixtureModelName(id: string): string?
	return FIXTURE_MODELS[id]
end

-- CM2-LAYOUTFREE-b2: whether `id` is a fixture selection id (in FIXTURE_ORDER).
function LayoutView.isFixture(id: unknown): boolean
	return type(id) == "string" and table.find(LayoutView.FIXTURE_ORDER, id) ~= nil
end

-- CM2-LAYOUTFREE-a: whether a selection can be put away (only decorations; not the fixtures).
function LayoutView.canPutAway(id: string?): boolean
	return type(id) == "string" and not LayoutView.isFixture(id)
end

-- CM2-LAYOUTFREE-b2: the header key of a fixture and, for a checkout, its station number.
local TITLE_KEYS: { [string]: { key: string, number: number? } } = {
	Stand = { key = "layoutHqTitle" },
	Checkout = { key = "layoutCheckoutTitle", number = 1 },
	Checkout2 = { key = "layoutCheckoutTitle", number = 2 },
	Checkout3 = { key = "layoutCheckoutTitle", number = 3 },
	Netting = { key = "landNetTitle" },
	breakArea = { key = "breakAreaTitle" },
}

function LayoutView.titleKey(id: string): (string, number?)
	local entry = TITLE_KEYS[id]
	if entry == nil then
		return "layoutTitle", nil
	end
	return entry.key, entry.number
end

export type PickKind = "Own" | "Fixed" | "Other" | "Ground" | "Outside" | "Busy"

local PICK_REASONS: { [string]: string } = {
	Fixed = "layoutReasonFixed",
	Other = "layoutReasonNotYours",
	Ground = "layoutReasonGround",
	Outside = "layoutReasonOutside",
	Busy = "layoutReasonBusy",
}

-- CM2-LAYOUT5 R4: the reason key for a tap that selected nothing; nil for an own decoration.
function LayoutView.pickReason(kind: PickKind): string?
	return PICK_REASONS[kind]
end

-- CM2-LAYOUT5 R6: the glow fill transparency t seconds after the mode opened (a sine pulse).
function LayoutView.glowFill(t: number): number
	return CONFIG.GlowFillMax
		- (CONFIG.GlowFillMax - CONFIG.GlowFillMin) * (0.5 + 0.5 * math.sin(2 * math.pi * t / CONFIG.GlowPeriod))
end

return LayoutView
