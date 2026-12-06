--!strict
-- CM2-UI1: pure interaction and decoration specs for the UI kit. No Instances: the client UiKit
-- turns these plain values into UIScale, UICorner, UIStroke and UIGradient children, and
-- tests/studio/Cases/UiStyle_Test.lua checks them headlessly. Look values are PROVISIONAL.
local UiTheme = require(script.Parent.UiTheme)

local UiStyle = {}

export type Kind = "button" | "tab" | "card" | "window" | "header"

export type DecorSpec = {
	className: string,
	name: string,
	props: { [string]: any },
}

export type InteractionSpec = {
	scale: number,
	time: number,
	style: "Quad" | "Back",
	direction: "Out",
}

local function spec(scale: number, time: number, style: "Quad" | "Back"): InteractionSpec
	return { scale = scale, time = time, style = style, direction = "Out" }
end

-- state: "idle", "hover", "press", "touchPress" or "release"; unknown states are idle.
function UiStyle.interaction(state: string, hovering: boolean?): InteractionSpec
	local motion = UiTheme.Motion
	if state == "hover" then
		return spec(motion.hoverScale, motion.hoverTime, "Quad")
	elseif state == "press" or state == "touchPress" then
		return spec(motion.pressScale, motion.pressTime, "Quad")
	elseif state == "release" then
		return spec(if hovering == true then motion.hoverScale else 1, motion.releaseTime, "Back")
	end
	return spec(1, motion.hoverTime, "Quad")
end

local function corner(radius: number): DecorSpec
	return { className = "UICorner", name = "Corner", props = { CornerRadius = radius } }
end

local function outline(thickness: number): DecorSpec
	return {
		className = "UIStroke",
		name = "Outline",
		props = {
			Thickness = thickness,
			ApplyStrokeMode = "Border",
			Color = "Outline",
			Transparency = UiTheme.Style.StrokeTransparency,
		},
	}
end

local function shade(): DecorSpec
	return {
		className = "UIGradient",
		name = "Shade",
		props = { Rotation = 90, Top = 1, Bottom = UiTheme.Style.GradientBottom },
	}
end

-- props.Color names a UiTheme.Colors entry; UiKit resolves it.
function UiStyle.decorations(kind: string): { DecorSpec }
	local style = UiTheme.Style
	if kind == "button" or kind == "tab" then
		return {
			{ className = "UIScale", name = "Press", props = { Scale = 1 } },
			corner(UiTheme.CornerRadius.Button),
			outline(style.StrokeControl),
			shade(),
		}
	elseif kind == "card" then
		return { corner(UiTheme.CornerRadius.Row), outline(style.StrokeCard) }
	elseif kind == "window" then
		return {
			corner(UiTheme.CornerRadius.Panel),
			outline(style.StrokeControl),
			shade(),
			{ className = "UIScale", name = "Open", props = { Scale = 1 } },
		}
	elseif kind == "header" then
		return { corner(UiTheme.CornerRadius.Button), shade() }
	end
	return {}
end

-- CM2-UI2: fills that carry Cream text; every other fill carries DarkText.
local LightTextFills: { [string]: boolean } = table.freeze({
	Primary = true,
	Header = true,
	Red = true,
	Valid = true,
})
UiStyle.LightTextFills = LightTextFills

-- CM2-VIBE4c: light text on these fills gets the dark TextOutline (same set as LightTextFills).
function UiStyle.outlined(fill: string): boolean
	return LightTextFills[fill] == true
end

-- CM2-UICLIP: a growing scale (> 1) is capped so the total growth stays within Motion.hoverGrowMax px.
function UiStyle.cappedScale(scale: number, width: number, height: number): number
	if scale <= 1 then
		return scale
	end
	return math.min(scale, 1 + UiTheme.Motion.hoverGrowMax / math.max(width, height, 1))
end

-- Total px a hovering control grows (the larger side times the capped hover scale minus 1).
function UiStyle.hoverGrowth(width: number, height: number): number
	local longest = math.max(width, height, 1)
	return (UiStyle.cappedScale(UiTheme.Motion.hoverScale, width, height) - 1) * longest
end

-- fill names a UiTheme.Colors entry; returns the name of the text colour.
function UiStyle.textOn(fill: string): string
	return if LightTextFills[fill] == true then "Cream" else "DarkText"
end

-- CM2-VIBE4a: the fill a button takes while hovered or pressed (nil: no fill change).
function UiStyle.hoverFill(fill: string): string?
	if fill == "Primary" then
		return "Header"
	elseif fill == "Sand" then
		return "SandHover"
	end
	return nil
end

export type SkinState = {
	selected: boolean,
	disabled: boolean,
	pressed: boolean,
	kind: string?,
	corner: boolean?,
	ownedArt: boolean?,
	goArt: boolean?, -- CM2-HOTFIX1-B: the green "go" art is ready
	woodArt: boolean?, -- CM2-ART22: the big wood art is ready
}

local SecondaryFills: { [string]: boolean } = {
	Sand = true,
	SandHover = true,
	Panel = true,
	Row = true,
	Cream = true,
	Selected = true,
}

-- CM2-VIBE4c: the UiAssets piece a button wears for its fill and state (nil: flat code look). First rule wins.
function UiStyle.buttonSkin(fill: string?, state: SkinState): string?
	if state.kind == "owned" and state.ownedArt == true then
		return "btn_owned"
	elseif state.disabled then
		return "btn_disabled"
	elseif state.kind == "go" then
		-- CM2-HOTFIX1-B: the green art once it is ready; the flat fill until then.
		return if state.goArt == true then "btn_go" else nil
	elseif state.kind == "wood" then
		-- CM2-ART22: the big wood art once it is ready; the gold art until then.
		if state.woodArt == true then
			return "btn_wood"
		end
		return if state.pressed then "btn_primary_pressed" else "btn_primary"
	elseif state.kind == "gold" then
		return if state.pressed then "btn_primary_pressed" else "btn_primary"
	elseif state.kind == "close" then
		return if state.corner == true then "btn_close_corner" else "btn_close"
	elseif state.kind == "card" then
		return "card_lip"
	elseif state.selected then
		return "card_lip_active"
	end
	if fill == "Primary" or fill == "Header" then
		return if state.pressed then "btn_primary_pressed" else "btn_primary"
	elseif fill == "Red" then
		return "btn_close"
	elseif fill == "Valid" then
		return "badge_white"
	elseif fill ~= nil and SecondaryFills[fill] == true then
		return if state.pressed then "btn_secondary_pressed" else "btn_secondary"
	end
	return nil
end

-- CM2-OWNEDART: text colour name a skin piece forces (nil: the target's own colour stays).
function UiStyle.skinText(piece: string?): string?
	if piece == "btn_disabled" then
		return "Muted"
	elseif piece == "btn_owned" or piece == "btn_go" or piece == "btn_wood" then
		return "Cream"
	end
	return nil
end

-- CM2-OWNEDART: whether text on a skin piece gets the dark TextOutline.
function UiStyle.skinOutlined(fill: string?, piece: string): boolean
	return piece == "btn_owned"
		or piece == "btn_go"
		or piece == "btn_wood"
		or (fill ~= nil and UiStyle.outlined(fill) and piece ~= "btn_disabled")
end

-- Px of chunky lip at the bottom of a piece; the text proxy leaves it free.
function UiStyle.pieceLip(piece: string): number
	if string.sub(piece, 1, 4) == "btn_" or string.sub(piece, 1, 5) == "card_" or piece == "pill_lip" then
		return UiTheme.Skin.lip
	end
	return 0
end

-- A disabled button gets no hover or press motion.
function UiStyle.interactive(active: boolean, disabled: boolean?): boolean
	return active and disabled ~= true
end

-- CM2-KID3: an icon badge sits left of a label's text, inside its left padding (UIPadding also moves
-- children). basePad is the padding without the badge; the badge's left edge stays at basePad.
-- padLeft is the padding while the badge shows; x is the badge's offset relative to the padded edge.
function UiStyle.badgeSlot(basePad: number, size: number, gap: number): { padLeft: number, x: number }
	return { padLeft = basePad + size + gap, x = -(size + gap) }
end

UiStyle.StatusBadge = table.freeze({ size = 20, gap = 6 })
UiStyle.ToastBadge = table.freeze({ size = 28, gap = 8 })

return UiStyle
