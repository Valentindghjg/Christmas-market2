--!strict
-- CM2-BOOSTHUD (docs/plans/CM2-BOOSTHUD.md): the Cash Rush HUD chip: countdown text, the client countdown,
-- the server attribute value, the timed-boost list (no passes), visibility and the chip layout.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BoostHud = require(Shared:WaitForChild("BoostHud"))
	local Localization = require(Shared:WaitForChild("Localization"))
	local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
	local UiAssets = require(Shared:WaitForChild("UiAssets"))
	local UiTheme = require(Shared:WaitForChild("UiTheme"))
	local expect = t.expect

	local SIZES = {
		{ 666, 374 },
		{ 667, 317 },
		{ 780, 302 },
		{ 750, 332 },
		{ 780, 281 },
		{ 720, 405 },
		{ 960, 542 },
		{ 1024, 710 },
		{ 1280, 720 },
		{ 1366, 768 },
		{ 1920, 1022 },
	}

	local function label(w: number, h: number, what: string): string
		return string.format("%dx%d: %s", w, h, what)
	end

	t.test("format: mm:ss, h:mm:ss", function()
		local cases = {
			{ 0, "00:00" },
			{ 59, "00:59" },
			{ 1800, "30:00" },
			{ 3599, "59:59" },
			{ 3600, "1:00:00" },
			{ 3661, "1:01:01" },
			{ 57600, "16:00:00" },
			{ -5, "00:00" },
		}
		for _, case in ipairs(cases) do
			expect.equal(BoostHud.formatLeft(case[1]), case[2])
		end
	end)

	t.test("countdown", function()
		expect.equal(BoostHud.shownSeconds(65, 0, 5), 65)
		expect.equal(BoostHud.shownSeconds(65, 3.7, 5), 62)
		expect.equal(BoostHud.shownSeconds(65, 12, 5), 60)
		expect.equal(BoostHud.shownSeconds(3, 5, 5), 0)
		expect.equal(BoostHud.shownSeconds(0, 1, 5), 0)
		expect.equal(BoostHud.shownSeconds(nil, 0, 5), 0)
		expect.equal(BoostHud.shownSeconds(0 / 0, 0, 5), 0)
	end)

	t.test("server value", function()
		expect.equal(BoostHud.serverValue(nil), 0)
		expect.equal(BoostHud.serverValue(-1), 0)
		expect.equal(BoostHud.serverValue(0 / 0), 0)
		expect.equal(BoostHud.serverValue("9"), 0)
		expect.equal(BoostHud.serverValue(12.7), 12)
		expect.equal(BoostHud.serverValue(1e9), 57600)
	end)

	t.test("timed list: no passes", function()
		expect.equal(#BoostHud.Timed, 1)
		for _, entry in ipairs(BoostHud.Timed) do
			local product = ShopConfig.byKey(entry.product)
			expect.truthy(product ~= nil)
			assert(product ~= nil, entry.product .. " missing")
			expect.truthy(product.grant ~= nil and type(product.grant.boostSeconds) == "number")
			if product.category == "Passes" or product.kind == "Pass" then
				error(entry.product .. " is a pass")
			end
			expect.truthy(UiAssets.Pieces[entry.art] ~= nil)
			expect.equal(type(Localization.Strings.en[entry.nameKey]), "string")
			expect.equal(type(Localization.Strings.de[entry.nameKey]), "string")
		end
		expect.equal(Localization.Strings.en.boostChipCashX2, "x2 Cash")
		expect.equal(Localization.Strings.de.boostChipCashX2, "x2 Geld")
	end)

	t.test("visibility", function()
		expect.equal(BoostHud.shownSeconds(0, 0, 5), 0)
		expect.equal(BoostHud.shownSeconds(0, 3, 5), 0)
		local function ctx(over: { [string]: any })
			local value: { [string]: any } = {
				hudVisible = true,
				detailsOpen = false,
				compact = false,
				heldModal = nil,
				tutorialStep = "Done",
			}
			for key, inner in pairs(over) do
				value[key] = inner
			end
			return value :: any
		end
		expect.falsy(BoostHud.visible(ctx({ detailsOpen = true })))
		expect.falsy(BoostHud.visible(ctx({ hudVisible = false })))
		expect.falsy(BoostHud.visible(ctx({ compact = true, heldModal = "Stocking", tutorialStep = "Stock" })))
		expect.truthy(BoostHud.visible(ctx({ compact = true, heldModal = "Stocking", tutorialStep = "Done" })))
		expect.truthy(BoostHud.visible(ctx({ compact = false, heldModal = "Stocking", tutorialStep = "Stock" })))
		expect.truthy(BoostHud.visible(ctx({})))
	end)

	t.test("layout: no overlap", function()
		for _, size in ipairs(SIZES) do
			local w, h = size[1], size[2]
			local m = UiTheme.metrics(w, h)
			local chips = UiTheme.boostChipLayout(m, 1)
			if #chips ~= 1 then
				error(label(w, h, "no chip"))
			end
			local frame = chips[1].frame
			if not UiTheme.inside(frame, w, h) then
				error(label(w, h, "chip off screen"))
			end
			local hud = UiTheme.hudLayout(m, 0)
			local railed = UiTheme.hudLayout(m, 8)
			local others: { [string]: UiTheme.Box? } = {
				hud = hud.hud,
				toast = hud.toast,
				rail = railed.rail,
				tutorialBar = UiTheme.tutorialBarLayout(m).frame,
				tutorialLow = UiTheme.tutorialBarLayout(m, false, true).frame,
				cash = UiTheme.getCashBox(m, nil),
				deliver = UiTheme.deliverLine(m),
				socialToast = UiTheme.socialToastLayout(m).frame,
				storm = UiTheme.stormBannerLayout(m).frame,
			}
			local offer = UiTheme.offerPopupLayout(m)
			if offer ~= nil then
				others.offer = offer.frame
			end
			local celebration = UiTheme.celebrationLayout(m)
			if celebration ~= nil then
				others.celebration = celebration.frame
			end
			for index, tile in ipairs(UiTheme.actionTileLayout(m, 5)) do
				others["action" .. index] = tile
			end
			for name, other in pairs(others) do
				if other ~= nil and UiTheme.overlaps(frame, other) then
					error(label(w, h, "chip overlaps " .. name))
				end
			end
			local inner = { x = 0, y = 0, w = frame.w, h = frame.h }
			for _, part in ipairs({ "icon", "name", "timer" }) do
				local child = (chips[1] :: any)[part]
				if not UiTheme.contains(inner, child, 0) or child.w <= 0 or child.h <= 0 then
					error(label(w, h, part .. " outside the chip"))
				end
			end
		end
		expect.equal(#UiTheme.boostChipLayout(UiTheme.metrics(1280, 720), 0), 0)
		expect.equal(UiTheme.boostStripHeight(UiTheme.metrics(1280, 720), 0), 0)
	end)

	t.test("layout: text fits, cards move", function()
		local c = UiTheme.BoostChip
		local desktops = 0
		for _, size in ipairs(SIZES) do
			local w, h = size[1], size[2]
			local m = UiTheme.metrics(w, h)
			local chip = UiTheme.boostChipLayout(m, 1)[1]
			if UiTheme.hudTextWidth("x2 Cash", c.minText) > chip.name.w then
				error(label(w, h, "name does not fit"))
			end
			if UiTheme.hudTextWidth("16:00:00", c.minText) > chip.timer.w then
				error(label(w, h, "timer does not fit"))
			end
			local reserve = UiTheme.miniCardBoxes(m, 3)
			if not m.compact and #reserve == 3 then
				desktops += 1
				local cards = UiTheme.miniCardBoxes(m, 2, 1)
				if #cards ~= 2 then
					error(label(w, h, "cards missing with one chip"))
				end
				local bottom = reserve[3].y + reserve[3].h
				for _, card in ipairs(cards) do
					if UiTheme.overlaps(card, chip.frame) then
						error(label(w, h, "card overlaps the chip"))
					end
					if card.y + card.h > bottom then
						error(label(w, h, "card below the 3-card reserve"))
					end
				end
			end
		end
		expect.truthy(desktops >= 3)
	end)
end
