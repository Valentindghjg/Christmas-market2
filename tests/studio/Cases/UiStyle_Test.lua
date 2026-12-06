--!strict
-- CM2-UI1: the pure style kit specs and the 22a tokens.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local UiStyle = require(Shared:WaitForChild("UiStyle"))
	local UiTheme = require(Shared:WaitForChild("UiTheme"))
	local expect = t.expect

	local function find(specs, className, name)
		local found = {}
		for _, item in ipairs(specs) do
			if item.className == className and item.name == name then
				table.insert(found, item)
			end
		end
		return found
	end

	t.test("interaction returns the CM2-UI scales and times", function()
		local idle = UiStyle.interaction("idle")
		expect.equal(idle.scale, 1)
		expect.equal(idle.time, 0.15)
		expect.equal(idle.style, "Quad")
		expect.equal(idle.direction, "Out")
		local hover = UiStyle.interaction("hover")
		expect.equal(hover.scale, 1.05)
		expect.equal(hover.time, 0.15)
		expect.equal(hover.style, "Quad")
		for _, state in ipairs({ "press", "touchPress" }) do
			local press = UiStyle.interaction(state)
			expect.equal(press.scale, 0.95)
			expect.equal(press.time, 0.08)
			expect.equal(press.style, "Quad")
		end
		local releaseHover = UiStyle.interaction("release", true)
		expect.equal(releaseHover.scale, 1.05)
		expect.equal(releaseHover.time, 0.15)
		expect.equal(releaseHover.style, "Back")
		expect.equal(UiStyle.interaction("release", false).scale, 1)
		expect.equal(UiStyle.interaction("release").scale, 1)
		local unknown = UiStyle.interaction("nonsense")
		expect.equal(unknown.scale, 1)
		expect.equal(unknown.style, "Quad")
	end)

	t.test("button and tab decorations", function()
		for _, kind in ipairs({ "button", "tab" }) do
			local specs = UiStyle.decorations(kind)
			expect.equal(#find(specs, "UIScale", "Press"), 1)
			local corner = find(specs, "UICorner", "Corner")
			expect.equal(#corner, 1)
			expect.equal(corner[1].props.CornerRadius, 12)
			local outline = find(specs, "UIStroke", "Outline")
			expect.equal(#outline, 1)
			expect.equal(outline[1].props.Thickness, 1)
			expect.equal(outline[1].props.ApplyStrokeMode, "Border")
			expect.equal(outline[1].props.Color, "Outline")
			expect.equal(outline[1].props.Transparency, 0)
			expect.equal(#find(specs, "UIGradient", "Shade"), 1)
		end
		expect.equal(#UiStyle.decorations("unknown"), 0)
	end)

	t.test("card and window decorations", function()
		local card = UiStyle.decorations("card")
		expect.equal(find(card, "UICorner", "Corner")[1].props.CornerRadius, 12)
		expect.equal(find(card, "UIStroke", "Outline")[1].props.Thickness, 1)
		local window = UiStyle.decorations("window")
		expect.equal(find(window, "UICorner", "Corner")[1].props.CornerRadius, 14)
		expect.equal(find(window, "UIStroke", "Outline")[1].props.Thickness, 1)
		expect.equal(#find(window, "UIGradient", "Shade"), 1)
		expect.equal(#find(window, "UIScale", "Open"), 1)
		expect.equal(#find(window, "UIScale", "Press"), 0)
	end)

	t.test("header decorations", function()
		local specs = UiStyle.decorations("header")
		expect.equal(#specs, 2)
		local corner = find(specs, "UICorner", "Corner")
		expect.equal(#corner, 1)
		expect.equal(corner[1].props.CornerRadius, 12)
		expect.equal(#find(specs, "UIGradient", "Shade"), 1)
		expect.equal(#find(specs, "UIStroke", "Outline"), 0)
		expect.equal(#find(specs, "UIScale", "Press"), 0)
	end)

	t.test("text colour follows the fill", function()
		for _, fill in ipairs({ "Primary", "Header", "Red", "Valid" }) do
			expect.equal(UiStyle.textOn(fill), "Cream")
		end
		for _, fill in ipairs({ "Panel", "Row", "ListWell", "Sand", "Selected", "Disabled", "Cream" }) do
			expect.equal(UiStyle.textOn(fill), "DarkText")
		end
	end)

	t.test("disabled buttons do not animate", function()
		expect.equal(UiStyle.interactive(true, nil), true)
		expect.equal(UiStyle.interactive(true, true), false)
		expect.equal(UiStyle.interactive(false, nil), false)
	end)

	t.test("gradient is a grey multiplier within 8 %", function()
		for _, kind in ipairs({ "button", "tab", "window" }) do
			local shade = find(UiStyle.decorations(kind), "UIGradient", "Shade")[1]
			expect.equal(shade.props.Top, 1)
			expect.truthy(shade.props.Bottom >= 0.92)
			expect.truthy(shade.props.Bottom <= 1)
		end
	end)

	t.test("motion and style tokens match 22a", function()
		local motion = UiTheme.Motion
		expect.equal(motion.hoverScale, 1.05)
		expect.equal(motion.hoverTime, 0.15)
		expect.equal(motion.pressScale, 0.95)
		expect.equal(motion.pressTime, 0.08)
		expect.equal(motion.releaseTime, 0.15)
		expect.equal(motion.openScale, 0.95)
		expect.equal(motion.openTime, 0.18)
		expect.equal(motion.closeTime, 0.12)
		expect.equal(motion.toastTime, 0.2)
		expect.equal(motion.toastSlide, 12)
		expect.equal(motion.tabTime, 0.2)
		expect.equal(motion.indicatorHeight, 4)
		local style = UiTheme.Style
		expect.equal(style.StrokeControl, 1)
		expect.equal(style.StrokeSelected, 2)
		expect.equal(style.StrokeCard, 1)
		expect.equal(style.StrokeTransparency, 0)
		expect.equal(style.GradientBottom, 0.96)
		expect.equal(style.ShadowOffset, 3)
		expect.equal(style.ShadowTransparency, 0.82)
		expect.equal(style.DimTransparency, 0.45)
		expect.equal(style.HeaderInset, 2)
		expect.equal(string.sub(UiTheme.ClickSound.id, 1, 11), "rbxasset://")
		expect.equal(UiTheme.ClickSound.volume, 0.5)
	end)

	-- CM2-UICLIP: hover growth never exceeds Motion.hoverGrowMax px, whatever the size.
	t.test("caps hover growth", function()
		local sizes = { { 44, 44 }, { 56, 44 }, { 140, 44 }, { 300, 44 }, { 2000, 48 } }
		for _, size in ipairs(sizes) do
			expect.truthy(UiStyle.hoverGrowth(size[1], size[2]) <= UiTheme.Motion.hoverGrowMax + 1e-9)
			expect.equal(UiStyle.cappedScale(0.95, size[1], size[2]), 0.95)
		end
		expect.equal(UiStyle.cappedScale(1.05, 44, 44), 1.05)
	end)

	t.test("font roles", function()
		local fredoka = "rbxasset://fonts/families/FredokaOne.json"
		local builder = "rbxasset://fonts/families/BuilderSans.json"
		for _, role in ipairs({ "Title", "Body" }) do
			expect.equal(UiTheme.Fonts[role].family, fredoka)
			expect.equal(UiTheme.Fonts[role].weight, "Regular")
		end
		expect.equal(UiTheme.Fonts.Light.family, builder)
		expect.equal(UiTheme.Fonts.Light.weight, "SemiBold")
	end)

	-- CM2-VIBE4c: skin choice per fill and state.
	t.test("button skin", function()
		local function state(overrides)
			local value = { selected = false, disabled = false, pressed = false, kind = nil }
			for key, entry in pairs(overrides or {}) do
				value[key] = entry
			end
			return value
		end
		expect.equal(UiStyle.buttonSkin("Primary", state()), "btn_primary")
		expect.equal(UiStyle.buttonSkin("Header", state()), "btn_primary")
		expect.equal(UiStyle.buttonSkin("Primary", state({ pressed = true })), "btn_primary_pressed")
		expect.equal(UiStyle.buttonSkin("Red", state()), "btn_close")
		expect.equal(UiStyle.buttonSkin("Valid", state()), "badge_white")
		for _, fill in ipairs({ "Sand", "SandHover", "Panel", "Row", "Cream", "Selected" }) do
			expect.equal(UiStyle.buttonSkin(fill, state()), "btn_secondary")
			expect.equal(UiStyle.buttonSkin(fill, state({ pressed = true })), "btn_secondary_pressed")
		end
		expect.equal(
			UiStyle.buttonSkin("Primary", state({ disabled = true, kind = "close", selected = true })),
			"btn_disabled"
		)
		expect.equal(UiStyle.buttonSkin("Sand", state({ kind = "close", selected = true })), "btn_close")
		expect.equal(
			UiStyle.buttonSkin("Sand", state({ kind = "close", selected = true, corner = true })),
			"btn_close_corner"
		)
		expect.equal(UiStyle.buttonSkin("Sand", state({ kind = "card", selected = true })), "card_lip")
		expect.equal(UiStyle.buttonSkin("Sand", state({ selected = true })), "card_lip_active")
		expect.equal(UiStyle.buttonSkin("Gold", state()), nil)
		expect.equal(UiStyle.buttonSkin(nil, state()), nil)
		expect.equal(UiStyle.outlined("Valid"), true)
		expect.equal(UiStyle.outlined("Sand"), false)
	end)

	-- CM2-OWNEDART: the green owned button wears its art only once it is ready.
	t.test("owned button skin", function()
		local function state(disabled: boolean, ownedArt: boolean?, kind: string?)
			return { selected = false, disabled = disabled, pressed = false, kind = kind, ownedArt = ownedArt }
		end
		expect.equal(UiStyle.buttonSkin("Gold", state(false, true, "owned")), "btn_owned")
		expect.equal(UiStyle.buttonSkin("Sand", state(false, true, "owned")), "btn_owned")
		expect.equal(UiStyle.buttonSkin("Gold", state(true, true, "owned")), "btn_owned")
		expect.equal(UiStyle.buttonSkin("Sand", state(true, true, "owned")), "btn_owned")
		-- no kind: the art flag changes nothing
		expect.equal(UiStyle.buttonSkin("Primary", state(false, true, nil)), "btn_primary")
		-- art missing (false or nil): today's look
		expect.equal(UiStyle.buttonSkin("Gold", state(false, false, "owned")), nil)
		expect.equal(UiStyle.buttonSkin("Sand", state(false, false, "owned")), "btn_secondary")
		expect.equal(UiStyle.buttonSkin("Gold", state(true, false, "owned")), "btn_disabled")
		expect.equal(UiStyle.buttonSkin("Gold", state(false, nil, "owned")), nil)
		expect.equal(UiStyle.buttonSkin("Sand", state(false, nil, "owned")), "btn_secondary")
		expect.equal(UiStyle.buttonSkin("Gold", state(true, nil, "owned")), "btn_disabled")
	end)

	-- CM2-HOTFIX1-B: green "go" art once ready (flat fill until then); "gold" wears the gold art.
	t.test("go and gold kinds", function()
		local function state(kind: string, disabled: boolean, pressed: boolean, goArt: boolean?)
			return { selected = false, disabled = disabled, pressed = pressed, kind = kind, goArt = goArt }
		end
		expect.equal(UiStyle.buttonSkin("Primary", state("go", false, false, true)), "btn_go")
		expect.equal(UiStyle.buttonSkin("Primary", state("go", false, false, nil)), nil)
		expect.equal(UiStyle.buttonSkin("Primary", state("go", false, false, false)), nil)
		expect.equal(UiStyle.buttonSkin("Primary", state("go", true, false, true)), "btn_disabled")
		expect.equal(UiStyle.buttonSkin("Gold", state("gold", false, false, nil)), "btn_primary")
		expect.equal(UiStyle.buttonSkin("Gold", state("gold", false, true, nil)), "btn_primary_pressed")
		expect.equal(UiStyle.skinText("btn_go"), "Cream")
		expect.equal(UiStyle.skinOutlined("Primary", "btn_go"), true)
	end)

	-- CM2-ART22: big wood art once ready; the gold art until then.
	t.test("wood kind", function()
		local function state(disabled: boolean, pressed: boolean, woodArt: boolean?)
			return { selected = false, disabled = disabled, pressed = pressed, kind = "wood", woodArt = woodArt }
		end
		expect.equal(UiStyle.buttonSkin("Gold", state(false, false, true)), "btn_wood")
		expect.equal(UiStyle.buttonSkin("Gold", state(false, true, true)), "btn_wood")
		expect.equal(UiStyle.buttonSkin("Gold", state(false, false, nil)), "btn_primary")
		expect.equal(UiStyle.buttonSkin("Gold", state(false, true, false)), "btn_primary_pressed")
		expect.equal(UiStyle.buttonSkin("Gold", state(true, false, true)), "btn_disabled")
		expect.equal(UiStyle.skinText("btn_wood"), "Cream")
		expect.equal(UiStyle.skinOutlined("Gold", "btn_wood"), true)
	end)

	t.test("skin text and outline", function()
		expect.equal(UiStyle.skinText("btn_owned"), "Cream")
		expect.equal(UiStyle.skinText("btn_disabled"), "Muted")
		expect.equal(UiStyle.skinText("btn_primary"), nil)
		expect.equal(UiStyle.skinText(nil), nil)
		expect.equal(UiStyle.skinOutlined("Gold", "btn_owned"), true)
		expect.equal(UiStyle.skinOutlined("Primary", "btn_primary"), true)
		expect.equal(UiStyle.skinOutlined("Primary", "btn_disabled"), false)
		expect.equal(UiStyle.skinOutlined("Sand", "btn_secondary"), false)
	end)

	t.test("piece lip", function()
		expect.equal(UiStyle.pieceLip("btn_primary"), 4)
		expect.equal(UiStyle.pieceLip("card_lip"), 4)
		expect.equal(UiStyle.pieceLip("pill_lip"), 4)
		expect.equal(UiStyle.pieceLip("well_sand"), 0)
		expect.equal(UiStyle.pieceLip("window_frame"), 0)
	end)

	-- CM2-VIBE4a: hovered and pressed buttons swap Primary and Sand for a darker fill.
	t.test("hover fill", function()
		expect.equal(UiStyle.hoverFill("Primary"), "Header")
		expect.equal(UiStyle.hoverFill("Sand"), "SandHover")
		expect.equal(UiStyle.hoverFill("Panel"), nil)
		expect.equal(UiStyle.hoverFill("Red"), nil)
	end)

	-- CM2-KID3: a badge sits inside the left padding, left of the text.
	t.test("badge slot", function()
		local status = UiStyle.badgeSlot(0, 20, 6)
		expect.equal(status.padLeft, 26)
		expect.equal(status.x, -26)
		local toast = UiStyle.badgeSlot(8, 28, 8)
		expect.equal(toast.padLeft, 44)
		expect.equal(toast.x, -36)
	end)

	t.test("badge slot keeps the badge between the base padding and the text", function()
		for _, basePad in ipairs({ 0, 4, 12 }) do
			for _, spec in ipairs({ UiStyle.StatusBadge, UiStyle.ToastBadge }) do
				local slot = UiStyle.badgeSlot(basePad, spec.size, spec.gap)
				expect.equal(slot.padLeft + slot.x, basePad)
				expect.equal(slot.padLeft + slot.x + spec.size, slot.padLeft - spec.gap)
				expect.truthy(slot.padLeft + slot.x + spec.size < slot.padLeft)
			end
		end
	end)
end
