--!strict
-- CM2-40: layout math and money format for the HUD, the Lot Manager and the dialogs.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local UiTheme = require(Shared:WaitForChild("UiTheme"))
	local UiStyle = require(Shared:WaitForChild("UiStyle"))
	local expect = t.expect

	-- Safe-area sizes (W x H): the first three are phones.
	local MATRIX = {
		{ name = "phone 667x317", w = 667, h = 317, compact = true },
		{ name = "android 780x302", w = 780, h = 302, compact = true },
		{ name = "notched phone 750x332", w = 750, h = 332, compact = true },
		{ name = "tablet 1024x710", w = 1024, h = 710, compact = false },
		{ name = "tablet 960x542", w = 960, h = 542, compact = false },
		{ name = "pc 1920x1022", w = 1920, h = 1022, compact = false },
	}
	local DIALOGS = { "Picker", "DeleteConfirm", "Team", "Finder", "Quests" }
	-- CM2-UI3: phone safe-area sizes (W x H) and the box sizes {w, h} the layouts returned before
	-- CM2-UI3; no phone box may exceed these (22a3 (a)). CM2-UIREF-HUD re-based hud, rail6 and rail8 on the approved
	-- #p3; the 20 % sum stays with CM2-UI3H / PC-15.
	local PHONES = { { 667, 317 }, { 780, 302 }, { 750, 332 }, { 666, 374 }, { 780, 281 } }
	local BASELINE = {
		["667x317"] = {
			manager = { 651, 301 },
			hud = { 156, 153 },
			toast = { 387, 44 },
			actionBar = { 233, 44 },
			rail6 = { 126, 172 },
			rail8 = { 126, 232 },
			stocking = { 333, 154 },
			tutorial = { 387, 56 },
			tutorialDocked = { 116, 56 },
			Advent = { 651, 301 },
			DeleteConfirm = { 651, 301 },
			Event = { 651, 301 },
			Decor = { 651, 301 }, -- CM2-DECO1
			Finder = { 651, 301 },
			Music = { 466, 253 },
			Radio = { 466, 253 }, -- CM2-RADIO1
			Picker = { 651, 301 },
			Quests = { 651, 301 },
			Return = { 651, 200 },
			Vip = { 466, 220 }, -- CM2-HOTFIX1-B
			Shop = { 651, 301 },
			Team = { 651, 301 },
			plotPanel = { 520, 176 },
			plotConfirm = { 360, 120 },
		},
		["780x302"] = {
			manager = { 764, 286 },
			hud = { 156, 153 },
			toast = { 460, 44 },
			actionBar = { 273, 44 },
			rail6 = { 126, 172 },
			rail8 = { 126, 232 },
			stocking = { 390, 154 },
			tutorial = { 500, 56 },
			tutorialDocked = { 116, 56 },
			Advent = { 760, 286 },
			DeleteConfirm = { 760, 286 },
			Event = { 760, 286 },
			Decor = { 760, 286 }, -- CM2-DECO1
			Finder = { 760, 286 },
			Music = { 546, 241 },
			Radio = { 546, 241 }, -- CM2-RADIO1
			Picker = { 760, 286 },
			Quests = { 760, 286 },
			Return = { 760, 200 },
			Vip = { 546, 220 }, -- CM2-HOTFIX1-B
			Shop = { 760, 286 },
			Team = { 760, 286 },
			plotPanel = { 520, 176 },
			plotConfirm = { 360, 120 },
		},
		["750x332"] = {
			manager = { 734, 316 },
			hud = { 156, 153 },
			toast = { 460, 44 },
			actionBar = { 262, 44 },
			rail6 = { 126, 172 },
			rail8 = { 126, 232 },
			stocking = { 375, 154 },
			tutorial = { 470, 56 },
			tutorialDocked = { 116, 56 },
			Advent = { 734, 316 },
			DeleteConfirm = { 734, 316 },
			Event = { 734, 316 },
			Decor = { 734, 316 }, -- CM2-DECO1
			Finder = { 734, 316 },
			Music = { 525, 265 },
			Radio = { 525, 265 }, -- CM2-RADIO1
			Picker = { 734, 316 },
			Quests = { 734, 316 },
			Return = { 734, 200 },
			Vip = { 525, 220 }, -- CM2-HOTFIX1-B
			Shop = { 734, 316 },
			Team = { 734, 316 },
			plotPanel = { 520, 176 },
			plotConfirm = { 360, 120 },
		},
		["666x374"] = {
			manager = { 650, 358 },
			hud = { 156, 153 },
			toast = { 386, 44 },
			actionBar = { 233, 44 },
			rail6 = { 126, 172 },
			rail8 = { 126, 232 },
			stocking = { 333, 154 },
			tutorial = { 386, 56 },
			tutorialDocked = { 116, 56 },
			Advent = { 650, 358 },
			DeleteConfirm = { 650, 358 },
			Event = { 650, 358 },
			Decor = { 650, 358 }, -- CM2-DECO1
			Finder = { 650, 358 },
			Music = { 466, 299 },
			Radio = { 466, 299 }, -- CM2-RADIO1
			Picker = { 650, 358 },
			Quests = { 650, 358 },
			Return = { 650, 200 },
			Vip = { 466, 220 }, -- CM2-HOTFIX1-B
			Shop = { 650, 358 },
			Team = { 650, 358 },
			plotPanel = { 520, 176 },
			plotConfirm = { 360, 120 },
		},
		["780x281"] = {
			manager = { 764, 265 },
			hud = { 156, 153 },
			toast = { 460, 44 },
			actionBar = { 273, 44 },
			rail6 = { 126, 172 },
			rail8 = { 126, 232 },
			stocking = { 390, 154 },
			tutorial = { 500, 56 },
			tutorialDocked = { 116, 56 },
			Advent = { 760, 265 },
			DeleteConfirm = { 760, 265 },
			Event = { 760, 265 },
			Decor = { 760, 265 }, -- CM2-DECO1
			Finder = { 760, 265 },
			Music = { 546, 224 },
			Radio = { 546, 224 }, -- CM2-RADIO1
			Picker = { 760, 265 },
			Quests = { 760, 265 },
			Return = { 760, 200 },
			Vip = { 546, 220 }, -- CM2-HOTFIX1-B
			Shop = { 760, 265 },
			Team = { 760, 265 },
			plotPanel = { 520, 176 },
			plotConfirm = { 360, 120 },
		},
	}

	local function absolute(parent, relative)
		return { x = parent.x + relative.x, y = parent.y + relative.y, w = relative.w, h = relative.h }
	end

	local function noNegativeSize(b)
		expect.truthy(b.w >= 0)
		expect.truthy(b.h >= 0)
	end

	t.test("formats money with thousands separators", function()
		expect.equal(UiTheme.formatMoney(0), "0")
		expect.equal(UiTheme.formatMoney(56), "56")
		expect.equal(UiTheme.formatMoney(1615), "1,615")
		expect.equal(UiTheme.formatMoney(1250000), "1,250,000")
		expect.equal(UiTheme.formatMoney(-1200), "-1,200")
		expect.equal(UiTheme.formatMoney(12.7), "12")
	end)

	t.test("world label layouts are complete", function()
		for _, id in ipairs({ "Bay", "DisplayTree", "CarNumber", "PickupOrder", "Speech", "Vip" }) do
			local layout = UiTheme.WorldLabels[id]
			expect.truthy(layout ~= nil)
			expect.truthy(layout.w > 0)
			expect.truthy(layout.h > 0)
			expect.truthy(layout.textSize > 0)
			expect.truthy(layout.height > 0)
			expect.truthy(layout.maxDistance > 0)
			expect.truthy(layout.stagger >= 0)
		end
		expect.equal(UiTheme.WorldLabels.PickupOrder.wrap, false)
		expect.equal(UiTheme.WorldLabels.CarNumber.wrap, false)
		-- CM2-LIVEFIX1: the VIP badge is wide enough for its text on one line.
		expect.truthy(UiTheme.WorldLabels.Vip.w >= 280)
		expect.equal(UiTheme.WorldLabels.Vip.wrap, false)
	end)

	-- CM2-LIVEFIX1: the five radio tiles fill the list box (one row on desktop, 3 + 2 on phones) and the
	-- Batch 21 pieces fall back to today's glyphs.
	t.test("radio tiles fill the window (CM2-LIVEFIX1)", function()
		local tiles = UiTheme.RadioTiles
		for _, size in ipairs({ { 1920, 1080, false }, { 666, 295, true } }) do
			local m = UiTheme.metrics(size[1], size[2])
			local label = string.format("%dx%d", size[1], size[2])
			expect.equal(m.compact, size[3])
			local list = UiTheme.dialogLayout(m, UiTheme.Dialogs.Radio).list
			assert(list ~= nil, label .. ": no list box")
			local cols, cellW, cellH, iconPx = UiTheme.radioTiles(5, list.w, list.h, m.compact)
			local rows = math.ceil(5 / cols)
			local usedW = cols * cellW + (cols - 1) * tiles.gap
			local usedH = rows * cellH + (rows - 1) * tiles.gap
			assert(usedW <= list.w and usedW > list.w - cols - 1, label .. ": tiles do not fill the width")
			assert(usedH <= list.h and usedH > list.h - rows - 1, label .. ": tiles do not fill the height")
			if m.compact then
				expect.equal(cols, 3)
				assert(cellH >= 44, label .. ": tile below MinTouch")
				assert(iconPx >= 32, label .. ": icon too small")
			else
				expect.equal(cols, 5)
				assert(iconPx >= 64, label .. ": icon too small")
			end
		end
		local art, tinted = UiTheme.iconPieces("radiojolly")
		expect.equal(art, "art_radio_jolly")
		expect.equal(tinted, "icon_music")
		art, tinted = UiTheme.iconPieces("radioheader")
		expect.equal(art, "art_radio_header")
		expect.equal(tinted, "icon_music")
	end)

	t.test("toast height follows its text (CM2-TOASTFIT)", function()
		for _, size in ipairs({ { w = 1564, h = 730 }, { w = 666, h = 374 } }) do
			local row = UiTheme.hudLayout(UiTheme.metrics(size.w, size.h), 4).toast
			local line = math.ceil(UiTheme.TextSize.Body * 1.2)
			for lines = 1, 2 do
				local text = lines * line
				local height = UiTheme.toastHeight(text, line)
				expect.truthy(height >= text + 2 * 8)
				expect.truthy(height >= 32)
				expect.truthy(height <= text + 20)
				expect.truthy(lines == 2 or height <= row.h)
			end
			-- more than two lines are capped at two
			expect.equal(UiTheme.toastHeight(10 * line, line), UiTheme.toastHeight(2 * line, line))
		end
	end)

	t.test("goal pop constants (CM2-GOALPOP)", function()
		expect.equal(UiTheme.GoalBannerSeconds, 6)
		expect.truthy(UiTheme.RailAlert.size >= 24)
		expect.truthy(UiTheme.RailAlert.size <= UiTheme.HudTiles.compact.tile.h)
		expect.truthy(UiTheme.RailAlert.inset >= 0)
	end)

	t.test("picks compact for phones and regular for tablets and PC", function()
		for _, size in ipairs(MATRIX) do
			expect.equal(UiTheme.metrics(size.w, size.h).compact, size.compact)
		end
		local tiny = UiTheme.metrics(1, 1)
		expect.truthy(tiny.compact)
		expect.truthy(tiny.railMaxHeight >= 0)
		local layout = UiTheme.hudLayout(tiny, 4)
		noNegativeSize(layout.hud)
		noNegativeSize(layout.rail)
		noNegativeSize(layout.toast)
		noNegativeSize(layout.actionBar)
		noNegativeSize(layout.manager)
		for _, pill in ipairs(layout.pills) do
			noNegativeSize(pill.box)
		end
		local managerLayout = UiTheme.managerLayout(tiny, layout.manager)
		noNegativeSize(managerLayout.header)
		noNegativeSize(managerLayout.title)
		noNegativeSize(managerLayout.close)
		noNegativeSize(managerLayout.tabBar)
		noNegativeSize(managerLayout.body)
		for _, tab in ipairs(managerLayout.tabs) do
			noNegativeSize(tab)
		end
		for _, name in ipairs(DIALOGS) do
			local dialog = UiTheme.dialogLayout(tiny, UiTheme.Dialogs[name])
			noNegativeSize(dialog.frame)
			expect.truthy(dialog.innerWidth >= 0)
			expect.truthy(dialog.innerHeight >= 0)
			if dialog.list then
				noNegativeSize(dialog.list)
			end
			if dialog.footer then
				noNegativeSize(dialog.footer)
			end
			if dialog.rightHeader then
				noNegativeSize(dialog.rightHeader)
			end
		end
	end)

	t.test("keeps the HUD inside the safe area without overlaps", function()
		for _, size in ipairs(MATRIX) do
			local m = UiTheme.metrics(size.w, size.h)
			local layout = UiTheme.hudLayout(m, 4)
			local boxes = {
				hud = layout.hud,
				rail = layout.rail,
				toast = layout.toast,
				actionBar = layout.actionBar,
			}
			for _, b in pairs(boxes) do
				expect.truthy(UiTheme.inside(b, size.w, size.h))
			end
			-- The pills sit inside the HUD box; the other areas never share pixels.
			local separate = { "hud", "rail", "toast", "actionBar" }
			for first = 1, #separate do
				for second = first + 1, #separate do
					expect.falsy(UiTheme.overlaps(boxes[separate[first]], boxes[separate[second]]))
				end
			end
			local ids = {}
			for index, pill in ipairs(layout.pills) do
				ids[pill.id] = true
				local placed = absolute(layout.hud, pill.box)
				expect.truthy(UiTheme.inside(placed, size.w, size.h))
				for other = index + 1, #layout.pills do
					expect.falsy(UiTheme.overlaps(placed, absolute(layout.hud, layout.pills[other].box)))
				end
			end
			expect.truthy(ids.Cash)
			expect.truthy(ids.Reputation)
			expect.truthy(ids.Lot)
			expect.truthy(ids.Day)
			if m.compact then
				expect.truthy(layout.rail.y + layout.rail.h <= size.h - 96)
			end
		end
	end)

	-- CM2-RAILSKIN: every rail button shares one style; the text size follows the button width.
	t.test("rail text size", function()
		expect.equal(UiTheme.railTextSize(136), 15)
		expect.equal(UiTheme.railTextSize(100), 15)
		expect.equal(UiTheme.railTextSize(99), 13)
		expect.equal(UiTheme.railTextSize(72), 13)
	end)

	t.test("rail badge leaves text room", function()
		local icon = UiTheme.Icon
		for _, size in ipairs(MATRIX) do
			local m = UiTheme.metrics(size.w, size.h)
			local pad = if m.compact then icon.padCompact else icon.pad
			local left = if m.compact then icon.leftCompact else icon.left
			local gap = if m.compact then icon.gapCompact else icon.gap
			for _, count in ipairs({ 6, 8, 9 }) do
				for _, b in ipairs(UiTheme.hudLayout(m, count).railButtons) do
					if b.w >= UiTheme.RailFullWidth then
						expect.truthy(b.w - pad - (left + icon.badgePad) - gap >= 80)
					end
				end
			end
		end
	end)

	t.test("one heading style without outline", function()
		expect.equal(UiTheme.Heading.stroke, 0)
		expect.equal(UiTheme.Heading.textSize, UiTheme.TextSize.Title)
		expect.truthy(UiTheme.Fonts[UiTheme.Heading.role] ~= nil)
	end)

	t.test("plotNumber", function()
		expect.equal(UiTheme.plotNumber("Plot_01"), "1")
		expect.equal(UiTheme.plotNumber("Plot_12"), "12")
		expect.equal(UiTheme.plotNumber(nil), "?")
		expect.equal(UiTheme.plotNumber("X"), "X")
	end)

	t.test("contains", function()
		local outer = { x = 10, y = 10, w = 100, h = 50 }
		expect.truthy(UiTheme.contains(outer, { x = 20, y = 20, w = 10, h = 10 }, 0))
		expect.truthy(UiTheme.contains(outer, { x = 10, y = 10, w = 100, h = 50 }, 0))
		expect.truthy(UiTheme.contains(outer, { x = 9, y = 10, w = 100, h = 50 }, 1))
		expect.truthy(UiTheme.contains(outer, { x = 10, y = 10, w = 101, h = 51 }, 1))
		expect.falsy(UiTheme.contains(outer, { x = 8, y = 10, w = 100, h = 50 }, 1))
		expect.falsy(UiTheme.contains(outer, { x = 10, y = 10, w = 100, h = 53 }, 1))
	end)

	t.test("fits the Lot Manager on every screen", function()
		for _, size in ipairs(MATRIX) do
			local m = UiTheme.metrics(size.w, size.h)
			local layout = UiTheme.hudLayout(m, 4)
			expect.truthy(UiTheme.inside(layout.manager, size.w, size.h))
			local inner = UiTheme.managerLayout(m, layout.manager)
			if not m.compact then
				expect.falsy(inner.tabScrolls)
			end
			expect.equal(#inner.tabs, #UiTheme.LotManagerTabs)
			for _, tab in ipairs(inner.tabs) do
				expect.truthy(tab.w >= (if m.compact then 44 else 88))
				expect.truthy(tab.h >= 44)
			end
			expect.truthy(inner.body.w >= 340)
			expect.truthy(inner.body.h >= 160)
			expect.falsy(UiTheme.overlaps(inner.title, inner.close))
			expect.truthy(inner.cash ~= nil)
			expect.falsy(UiTheme.overlaps(inner.title, inner.cash))
			expect.falsy(UiTheme.overlaps(inner.cash, inner.close))
			local company = inner.company
			if company then
				expect.falsy(UiTheme.overlaps(company, inner.title))
				expect.falsy(UiTheme.overlaps(company, inner.cash))
				expect.falsy(UiTheme.overlaps(company, inner.close))
			end
		end
	end)

	-- CM2-G14: the stocking bar stays in the safe area, clear of the HUD and the toast.
	t.test("keeps the stocking bar inside the safe area", function()
		local ids = {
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
		local function checkBar(w: number, h: number)
			local m = UiTheme.metrics(w, h)
			local bar = UiTheme.stockingBarLayout(m)
			local hud = UiTheme.hudLayout(m, 4)
			expect.truthy(UiTheme.inside(bar.frame, w, h))
			expect.falsy(UiTheme.overlaps(bar.frame, hud.hud))
			expect.falsy(UiTheme.overlaps(bar.frame, hud.toast))
			expect.truthy(UiTheme.inside(bar.header, bar.frame.w, bar.frame.h))
			expect.truthy(UiTheme.inside(bar.reason, bar.frame.w, bar.frame.h))
			for index, id in ipairs(ids) do
				local control = bar.controls[id]
				expect.truthy(control ~= nil)
				expect.truthy(control.w >= UiTheme.MinTouch)
				expect.truthy(control.h >= UiTheme.MinTouch)
				expect.truthy(UiTheme.inside(control, bar.frame.w, bar.frame.h))
				expect.falsy(UiTheme.overlaps(control, bar.header))
				expect.falsy(UiTheme.overlaps(control, bar.reason))
				for other = index + 1, #ids do
					expect.falsy(UiTheme.overlaps(control, bar.controls[ids[other]]))
				end
			end
			if m.compact then
				expect.truthy(bar.twoRows)
				-- CM2-UIREF-HUD A2: right of the tile column, ending left of the pill stack.
				expect.truthy(bar.frame.x >= 144 and bar.frame.x <= math.floor(0.3 * w))
				expect.truthy(bar.frame.x + bar.frame.w <= math.floor(0.8 * w) + 1)
			end
			return bar
		end
		for _, size in ipairs(MATRIX) do
			checkBar(size.w, size.h)
		end
		expect.truthy(checkBar(720, 520).twoRows)
		expect.falsy(checkBar(1920, 1022).twoRows)
		local tiny = UiTheme.stockingBarLayout(UiTheme.metrics(1, 1))
		for _, b in ipairs({ tiny.frame, tiny.header, tiny.reason }) do
			expect.truthy(b.x >= 0 and b.y >= 0)
			noNegativeSize(b)
		end
		for _, control in pairs(tiny.controls) do
			expect.truthy(control.x >= 0 and control.y >= 0)
			noNegativeSize(control)
		end
	end)

	-- CM2-VIBE4f: the controls group as S/M/L segments, a spacing stepper and a double-wide Place.
	t.test("groups the stocking controls (CM2-VIBE4f)", function()
		for _, size in ipairs(MATRIX) do
			local bar = UiTheme.stockingBarLayout(UiTheme.metrics(size.w, size.h))
			local c = bar.controls
			expect.truthy(c.SizeSmall.x < c.SizeMedium.x and c.SizeMedium.x < c.SizeLarge.x)
			expect.equal(c.SizeSmall.y, c.SizeMedium.y)
			expect.equal(c.SizeMedium.y, c.SizeLarge.y)
			expect.truthy(c.GapDown.x < c.Gap.x and c.Gap.x < c.GapUp.x)
			expect.equal(c.GapDown.y, c.Gap.y)
			expect.equal(c.Gap.y, c.GapUp.y)
			expect.equal(c.Place.w, 2 * c.SizeSmall.w + 6)
			for id, control in pairs(c) do
				if id ~= "Place" then
					expect.equal(control.w, c.SizeSmall.w)
				end
				expect.truthy(control.w >= UiTheme.MinTouch)
				expect.truthy(control.h >= UiTheme.MinTouch)
			end
		end
	end)

	t.test("desktop stocking bar clears the bottom (CM2-VIBE4f)", function()
		for _, size in ipairs(MATRIX) do
			local m = UiTheme.metrics(size.w, size.h)
			if not m.compact then
				local frame = UiTheme.stockingBarLayout(m).frame
				expect.truthy(frame.y + frame.h <= m.height - 24)
			end
		end
	end)

	t.test("fits the picker, delete confirm, Team panel and finder on every screen", function()
		for _, size in ipairs(MATRIX) do
			local m = UiTheme.metrics(size.w, size.h)
			for _, name in ipairs(DIALOGS) do
				local spec = UiTheme.Dialogs[name]
				local dialog = UiTheme.dialogLayout(m, spec)
				expect.truthy(UiTheme.inside(dialog.frame, size.w, size.h))
				expect.truthy(dialog.frame.y >= 0)
				local list = dialog.list
				local footer = dialog.footer
				if list and footer then
					expect.truthy(list.h >= spec.minList)
					expect.truthy(UiTheme.inside(list, dialog.innerWidth, dialog.innerHeight))
					expect.truthy(UiTheme.inside(footer, dialog.innerWidth, dialog.innerHeight))
					expect.falsy(UiTheme.overlaps(list, footer))
					if m.compact then
						expect.truthy(footer.w >= 200)
						local header = dialog.rightHeader
						expect.truthy(header ~= nil)
						if header and name == "Picker" then
							expect.equal(header.x, footer.x)
							expect.equal(header.y, footer.y + footer.h - 44)
							expect.truthy(
								header.x + header.w + 8 <= footer.x + footer.w - (math.floor(0.4 * footer.w) - 4)
							)
						end
					end
				end
				if name == "DeleteConfirm" then
					expect.equal(list, nil)
					expect.equal(footer, nil)
					expect.truthy(
						dialog.innerHeight
							>= (if m.compact then spec.compactContentHeight or 0 else spec.contentHeight or 0)
					)
				end
			end
		end
	end)

	t.test("save row stacks name, kind, state and buttons", function()
		local r = UiTheme.SaveRow
		expect.truthy(r.nameHeight >= 2 * r.nameTextSize)
		expect.truthy(r.kindHeight >= 2 * r.textSize)
		expect.truthy(r.stateHeight >= r.textSize + 2)
		expect.equal(r.nameHeight + r.kindHeight + r.stateHeight + UiTheme.MinTouch, r.height - 2 * r.padding)
		expect.equal(r.textSize, UiTheme.TextSize.Small)
	end)

	t.test("picker list shows two whole save rows and part of a third", function()
		local sizes = { { 1564, 724 }, { 1024, 724 }, { 1920, 1022 } }
		for _, size in sizes do
			local m = UiTheme.metrics(size[1], size[2])
			local d = UiTheme.dialogLayout(m, UiTheme.Dialogs.Picker)
			local r = UiTheme.SaveRow
			expect.equal(m.compact, false)
			expect.truthy(d.list ~= nil)
			expect.truthy(d.footer ~= nil)
			expect.truthy(d.list.y + d.list.h <= d.footer.y)
			expect.truthy(d.list.h >= 2 * r.height + 2 * r.listGap + 16)
			expect.truthy(d.list.h < 3 * r.height + 2 * r.listGap)
		end
		-- Accepted cost (PROVISIONAL): at 1024x710 two rows and 10 px of a third show.
		local m = UiTheme.metrics(1024, 710)
		local d = UiTheme.dialogLayout(m, UiTheme.Dialogs.Picker)
		local r = UiTheme.SaveRow
		expect.truthy(d.list ~= nil)
		expect.truthy(d.list.h >= 2 * r.height + r.listGap)
	end)

	-- CM2-49: the tutorial hint bar sits below the toast row, between the rail columns.
	t.test("places the tutorial bar clear of the HUD, toast, rail and stocking bar", function()
		for _, size in ipairs({ { 667, 375 }, { 1024, 768 }, { 1564, 730 }, { 1920, 1080 } }) do
			local w, h = size[1], size[2]
			local m = UiTheme.metrics(w, h)
			local bar = UiTheme.tutorialBarLayout(m)
			local hud = UiTheme.hudLayout(m, 9)
			-- No button of a rail that does not scroll reaches under the bar, whatever the count.
			for count = 1, 9 do
				local layout = UiTheme.hudLayout(m, count)
				if not layout.railScrolls then
					for _, relative in ipairs(layout.railButtons) do
						expect.falsy(UiTheme.overlaps(bar.frame, absolute(layout.rail, relative)))
					end
				end
			end
			expect.truthy(UiTheme.inside(bar.frame, w, h))
			expect.falsy(UiTheme.overlaps(bar.frame, hud.hud))
			expect.falsy(UiTheme.overlaps(bar.frame, hud.toast))
			expect.falsy(UiTheme.overlaps(bar.frame, hud.rail))
			expect.falsy(UiTheme.overlaps(bar.frame, UiTheme.stockingBarLayout(m).frame))
			expect.truthy(bar.skip.w >= UiTheme.MinTouch)
			expect.truthy(bar.skip.h >= UiTheme.MinTouch)
			expect.truthy(bar.text.w > 0)
		end
	end)

	-- CM2-UVF10: with stocking mode open on a phone the tutorial bar docks to the Skip button.
	t.test("docks the tutorial bar beside the stocking bar on phones (CM2-UVF10)", function()
		local sizes = {
			{ 666, 374 },
			{ 667, 375 },
			{ 666, 316 },
			{ 667, 317 },
			{ 780, 302 },
			{ 750, 332 },
			{ 1024, 768 },
			{ 1022, 709 },
		}
		for _, size in ipairs(sizes) do
			local w, h = size[1], size[2]
			local m = UiTheme.metrics(w, h)
			local d = UiTheme.tutorialBarLayout(m, true)
			local plain = UiTheme.tutorialBarLayout(m)
			local s = UiTheme.stockingBarLayout(m)
			local hud = UiTheme.hudLayout(m, 7)
			expect.truthy(UiTheme.inside(d.frame, w, h))
			expect.falsy(UiTheme.overlaps(d.frame, s.frame))
			expect.falsy(UiTheme.overlaps(d.frame, hud.hud))
			expect.falsy(UiTheme.overlaps(d.frame, hud.toast))
			expect.falsy(UiTheme.overlaps(d.frame, hud.rail))
			expect.truthy(d.skip.w >= UiTheme.MinTouch)
			expect.truthy(d.skip.h >= UiTheme.MinTouch)
			expect.truthy(UiTheme.inside(d.skip, d.frame.w, d.frame.h))
			expect.truthy(plain.showText)
			if m.compact then
				expect.falsy(d.showText)
				expect.equal(d.frame.w, UiTheme.TutorialBar.skipWidth + 2 * UiTheme.TutorialBar.padding)
				expect.equal(d.frame.x + d.frame.w, w - m.margin)
			else
				expect.truthy(d.showText)
				for _, key in ipairs({ "x", "y", "w", "h" }) do
					expect.equal(d.frame[key], plain.frame[key])
					expect.equal(d.skip[key], plain.skip[key])
					expect.equal(d.text[key], plain.text[key])
				end
			end
		end
	end)

	t.test("compact stocking bar gives the reason two lines (CM2-UVF10)", function()
		for _, size in ipairs({ { 666, 316 }, { 667, 317 }, { 780, 302 }, { 750, 332 }, { 666, 374 } }) do
			local m = UiTheme.metrics(size[1], size[2])
			local bar = UiTheme.stockingBarLayout(m)
			expect.equal(bar.frame.h, 154)
			expect.truthy(bar.reason.h >= 2 * UiTheme.TextSize.Small + 4)
			expect.truthy(bar.header.h >= UiTheme.TextSize.Body + 2)
			expect.falsy(UiTheme.overlaps(bar.header, bar.reason))
			expect.truthy(bar.reason.y + bar.reason.h <= bar.controls.SizeSmall.y)
			local ids = {}
			for id in pairs(bar.controls) do
				table.insert(ids, id)
			end
			for index, id in ipairs(ids) do
				local control = bar.controls[id]
				expect.truthy(UiTheme.inside(control, bar.frame.w, bar.frame.h))
				expect.falsy(UiTheme.overlaps(control, bar.header))
				expect.falsy(UiTheme.overlaps(control, bar.reason))
				for other = index + 1, #ids do
					expect.falsy(UiTheme.overlaps(control, bar.controls[ids[other]]))
				end
			end
		end
		local pc = UiTheme.stockingBarLayout(UiTheme.metrics(1920, 1022))
		expect.falsy(pc.twoRows)
		expect.equal(pc.header.h, 22)
		expect.equal(pc.reason.h, 20)
		local regular = UiTheme.stockingBarLayout(UiTheme.metrics(720, 520))
		expect.truthy(regular.twoRows)
		expect.equal(regular.controls.SizeSmall.y, 52)
		expect.equal(regular.reason.h, 20)
	end)

	-- CM2-PLACEBAR: sizes the placement bar tests run at (desktop, tablet, wide phone, every phone).
	local function placeBarSizes(): { { number } }
		local sizes = { { 1568, 730 }, { 1024, 710 }, { 960, 542 }, { 720, 520 }, { 1920, 1022 }, { 844, 390 } }
		for _, size in ipairs(PHONES) do
			table.insert(sizes, size)
		end
		return sizes
	end

	t.test("placement bar text clears the garland (CM2-PLACEBAR)", function()
		for _, size in ipairs(placeBarSizes()) do
			local m = UiTheme.metrics(size[1], size[2])
			local bar = UiTheme.stockingBarLayout(m)
			local label = `{size[1]}x{size[2]}`
			local garland = UiTheme.festiveGarlandBox(bar.frame.w, m.compact)
			expect.equal(bar.garland.x, garland.x, label)
			expect.equal(bar.garland.y, garland.y, label)
			expect.equal(bar.garland.w, garland.w, label)
			expect.equal(bar.garland.h, garland.h, label)
			expect.truthy(bar.reason.y >= garland.y + garland.h, label)
			expect.truthy(bar.reason.y >= 0, label)
			expect.truthy(bar.reason.y + bar.reason.h <= bar.controls.SizeSmall.y, label)
			if m.compact then
				expect.equal(bar.waiting, nil, label)
				expect.truthy(bar.header.y >= garland.y + garland.h, label)
			else
				local waiting = bar.waiting :: UiTheme.Box
				expect.truthy(waiting ~= nil, label)
				expect.truthy(waiting.y >= garland.y + garland.h, label)
				expect.falsy(UiTheme.overlaps(bar.reason, waiting), label)
				expect.truthy(UiTheme.inside(bar.reason, bar.frame.w, bar.frame.h), label)
				expect.truthy(UiTheme.inside(waiting, bar.frame.w, bar.frame.h), label)
				expect.truthy(waiting.y + waiting.h <= bar.controls.SizeSmall.y, label)
			end
		end
	end)

	t.test("placement bar title fits its plaque (CM2-PLACEBAR)", function()
		local GameConfig = require(Shared:WaitForChild("GameConfig"))
		local longest = ""
		for _, speciesId in ipairs(GameConfig.SpeciesOrder) do
			local name = GameConfig.speciesShortName(speciesId)
			if #name > #longest then
				longest = name
			end
		end
		local text = "Placing " .. longest
		local est = math.ceil(#text * UiTheme.TextSize.Body * 0.62)
		local F, I = UiTheme.Festive, UiTheme.Icon
		for _, size in ipairs(placeBarSizes()) do
			local m = UiTheme.metrics(size[1], size[2])
			local bar = UiTheme.stockingBarLayout(m)
			local label = `{size[1]}x{size[2]}`
			if m.compact then
				expect.truthy(
					bar.header.w >= est + 2 * F.plaquePad + I.leftCompact + I.gapCompact + F.plaqueSlack,
					label
				)
				expect.truthy(bar.header.h >= UiTheme.TextSize.Body + 2, label)
			else
				local width = UiTheme.plaqueWidth(est, I.left + I.gap, bar.frame.w)
				expect.equal(width, est + 2 * F.plaquePad + I.left + I.gap + F.plaqueSlack, label)
				expect.truthy(16 + width <= bar.frame.w, label)
			end
		end
	end)

	t.test("Rotate key cap clears the Rotate icon (CM2-PLACEBAR)", function()
		for _, size in ipairs(placeBarSizes()) do
			local m = UiTheme.metrics(size[1], size[2])
			local bar = UiTheme.stockingBarLayout(m)
			local label = `{size[1]}x{size[2]}`
			for _, id in ipairs({ "Rotate", "Row", "Store", "Done" }) do
				local control = bar.controls[id]
				expect.truthy(UiTheme.contains(control, UiTheme.topIconBox(control), 0), `{label} {id}`)
			end
			local rotate = bar.controls.Rotate
			expect.equal(bar.keyCap ~= nil, rotate.w >= 50, label)
			if bar.keyCap then
				expect.falsy(UiTheme.overlaps(bar.keyCap, UiTheme.topIconBox(rotate)), label)
				expect.truthy(UiTheme.contains(rotate, bar.keyCap, 0), label)
			end
		end
		for _, size in ipairs({ { 1568, 730 }, { 1024, 710 }, { 844, 390 } }) do
			expect.truthy(UiTheme.stockingBarLayout(UiTheme.metrics(size[1], size[2])).keyCap ~= nil, `{size[1]}`)
		end
		expect.equal(UiTheme.stockingBarLayout(UiTheme.metrics(667, 317)).keyCap, nil)
	end)

	t.test("Pricing card fits the page and keeps 44 px controls (CM2-UVF12)", function()
		for _, size in ipairs({ { 666, 374 }, { 667, 375 }, { 666, 324 }, { 780, 302 } }) do
			local m = UiTheme.metrics(size[1], size[2])
			local manager = UiTheme.hudLayout(m, 0).manager
			local body = UiTheme.managerLayout(m, manager).body
			local card = UiTheme.pricingCardLayout(m)
			if size[2] >= 374 then
				-- The page clip is about 180 px high at 666x374 (CM2-UVF11 playtest): card <= page - 8.
				expect.truthy(card.cardHeight <= 172)
				expect.truthy(card.cardHeight <= body.h - 58 - 8)
			end
			expect.truthy(card.controlsHeight >= UiTheme.MinTouch)
			expect.truthy(card.controlsY + card.controlsHeight <= card.cardHeight)
			expect.truthy(card.pitch >= card.cardHeight)
			expect.falsy(UiTheme.overlaps(card.sizes, card.price))
		end
		local pc = UiTheme.pricingCardLayout(UiTheme.metrics(1920, 1022))
		expect.equal(pc.cardHeight, 180)
		expect.equal(pc.pitch, 188)
		expect.equal(pc.controlsY, 128)
		expect.truthy(pc.controlsY + pc.controlsHeight <= pc.cardHeight)
		local compactCard = UiTheme.pricingCardLayout(UiTheme.metrics(666, 374))
		expect.equal(compactCard.controlsY, 112)
		expect.truthy(compactCard.controlsY + compactCard.controlsHeight <= compactCard.cardHeight)
	end)

	-- CM2-PP: the plot picker panel and its confirm frame.
	t.test("fits the plot picker on every screen", function()
		local panelChildren =
			{ "title", "prevButton", "nextButton", "plotNumber", "status", "message", "back", "choose" }
		local confirmChildren = { "confirmText", "yes", "no" }
		local touch = { "prevButton", "nextButton", "back", "choose", "yes", "no" }
		for _, size in ipairs(MATRIX) do
			local m = UiTheme.metrics(size.w, size.h)
			local layout: any = UiTheme.plotPickerLayout(m)
			expect.truthy(UiTheme.inside(layout.panel, m.width, m.height))
			expect.truthy(UiTheme.inside(layout.confirm, m.width, m.height))
			for _, id in ipairs(panelChildren) do
				expect.truthy(UiTheme.inside(layout[id], layout.panel.w, layout.panel.h))
			end
			for _, id in ipairs(confirmChildren) do
				expect.truthy(UiTheme.inside(layout[id], layout.confirm.w, layout.confirm.h))
			end
			for _, id in ipairs(touch) do
				expect.truthy(layout[id].w >= UiTheme.MinTouch)
				expect.truthy(layout[id].h >= UiTheme.MinTouch)
			end
			for first = 1, #panelChildren do
				for second = first + 1, #panelChildren do
					expect.falsy(UiTheme.overlaps(layout[panelChildren[first]], layout[panelChildren[second]]))
				end
			end
			for first = 1, #confirmChildren do
				for second = first + 1, #confirmChildren do
					expect.falsy(UiTheme.overlaps(layout[confirmChildren[first]], layout[confirmChildren[second]]))
				end
			end
		end
	end)

	-- CM2-UI3: no phone box grows beyond the sizes recorded before CM2-UI3.
	t.test("phone boxes stay within the CM2-UI3 baseline", function()
		for _, size in ipairs(PHONES) do
			local key = size[1] .. "x" .. size[2]
			local m = UiTheme.metrics(size[1], size[2])
			local current: { [string]: any } = {
				manager = UiTheme.hudLayout(m, 0).manager,
				hud = UiTheme.hudLayout(m, 0).hud,
				toast = UiTheme.hudLayout(m, 0).toast,
				actionBar = UiTheme.hudLayout(m, 0).actionBar,
				rail6 = UiTheme.hudLayout(m, 6).rail,
				rail8 = UiTheme.hudLayout(m, 8).rail,
				stocking = UiTheme.stockingBarLayout(m).frame,
				tutorial = UiTheme.tutorialBarLayout(m, false).frame,
				tutorialDocked = UiTheme.tutorialBarLayout(m, true).frame,
				plotPanel = UiTheme.plotPickerLayout(m).panel,
				plotConfirm = UiTheme.plotPickerLayout(m).confirm,
			}
			for name, spec in pairs(UiTheme.Dialogs) do
				current[name] = UiTheme.dialogLayout(m, spec).frame
			end
			local base: { [string]: { number } } = BASELINE[key]
			for name, b in pairs(current) do
				expect.truthy(base[name] ~= nil)
				expect.truthy(b.w <= base[name][1])
				expect.truthy(b.h <= base[name][2])
			end
		end
	end)

	-- CM2-UI3: the confirm frame clears the panel on every screen (22a (g)).
	t.test("plot picker confirm clears the panel (22a (g))", function()
		local sizes = {}
		for _, size in ipairs(PHONES) do
			table.insert(sizes, { size[1], size[2] })
		end
		for _, size in ipairs(MATRIX) do
			table.insert(sizes, { size.w, size.h })
		end
		for _, size in ipairs(sizes) do
			local m = UiTheme.metrics(size[1], size[2])
			local layout: any = UiTheme.plotPickerLayout(m)
			local c = layout.confirm
			expect.falsy(UiTheme.overlaps(c, layout.panel))
			expect.falsy(UiTheme.overlaps(c, absolute(layout.panel, layout.title)))
			expect.falsy(UiTheme.overlaps(c, absolute(layout.panel, layout.status)))
			expect.truthy(UiTheme.inside(c, m.width, m.height))
			local ids = { "confirmText", "yes", "no" }
			for _, id in ipairs(ids) do
				expect.truthy(UiTheme.inside(layout[id], c.w, c.h))
			end
			expect.truthy(layout.yes.w >= 44 and layout.yes.h >= 44)
			expect.truthy(layout.no.w >= 44 and layout.no.h >= 44)
			for first = 1, #ids do
				for second = first + 1, #ids do
					expect.falsy(UiTheme.overlaps(layout[ids[first]], layout[ids[second]]))
				end
			end
			if size[1] == 780 and size[2] == 281 then
				expect.equal(c.h, 64)
			elseif size[1] == 666 and size[2] == 374 then
				expect.equal(c.h, 120)
			end
		end
	end)

	-- CM2-UI3: phone windows, buttons and text meet the compact limits (PRODUCT_SPEC, OWNER DECIDED).
	t.test("phone windows, buttons and text meet the compact limits", function()
		local function within(b, low, high)
			expect.truthy(b.h >= low and b.h <= high)
		end
		for _, size in ipairs(PHONES) do
			local m = UiTheme.metrics(size[1], size[2])
			local picker: any = UiTheme.plotPickerLayout(m)
			local maxW, maxH = math.floor(0.7 * size[1]), math.floor(0.8 * size[2])
			for _, frame in ipairs({ picker.panel, picker.confirm }) do
				expect.truthy(frame.w <= maxW)
				expect.truthy(frame.h <= maxH)
			end
			for _, b in ipairs(UiTheme.hudLayout(m, 8).railButtons) do
				within(UiTheme.hitBox(b), 44, 52)
			end
			within(UiTheme.hitBox(UiTheme.actionTileLayout(m, 1)[1]), 44, 52)
			for _, b in pairs(UiTheme.stockingBarLayout(m).controls) do
				within(b, 44, 52)
			end
			for _, id in ipairs({ "prevButton", "nextButton", "back", "choose", "yes", "no" }) do
				within(picker[id], 44, 52)
			end
			within(UiTheme.tutorialBarLayout(m, false).skip, 44, 52)
			local manager = UiTheme.managerLayout(m, UiTheme.hudLayout(m, 0).manager)
			within(manager.close, 44, 52)
			for _, b in ipairs(manager.tabs) do
				within(b, 44, 52)
			end
		end
		local sizes = UiTheme.TextSize
		for _, value in ipairs({ sizes.Body, sizes.Input, sizes.Chip, UiTheme.TutorialBar.textSize }) do
			expect.truthy(value >= 14 and value <= 16)
		end
		for _, value in ipairs({ sizes.Title, UiTheme.SaveRow.nameTextSize, UiTheme.PlotPicker.numberTextSize }) do
			expect.truthy(value <= 24)
		end
	end)

	local function expectBox(b, x, y, w, h)
		expect.equal(b.x, x)
		expect.equal(b.y, y)
		expect.equal(b.w, w)
		expect.equal(b.h, h)
	end

	-- 22a3c, then UI v3: the phone Lot Manager fills the safe area (owner 98 % exception) with icon-only tiles.
	t.test("phone Lot Manager fits the 98 % exception (UI v3)", function()
		for _, size in ipairs(PHONES) do
			local m = UiTheme.metrics(size[1], size[2])
			local manager = UiTheme.hudLayout(m, 0).manager
			expectBox(manager, m.margin, m.margin, size[1] - 2 * m.margin, size[2] - 2 * m.margin)
			expect.truthy(UiTheme.inside(manager, size[1], size[2]))
			local base = BASELINE[size[1] .. "x" .. size[2]]
			if base then
				expect.truthy(manager.w <= base.manager[1])
				expect.truthy(manager.h <= base.manager[2])
			end
			local inner = UiTheme.managerLayout(m, manager)
			local cw, ch = manager.w - 2 * inner.padding, manager.h - 2 * inner.padding
			local cash = inner.cash :: UiTheme.Box
			local parts = { inner.title, cash, inner.close, inner.tabBar, inner.body }
			if inner.company then
				table.insert(parts, inner.company)
			end
			for index, b in ipairs(parts) do
				noNegativeSize(b)
				expect.truthy(UiTheme.inside(b, cw, ch))
				for other = index + 1, #parts do
					expect.falsy(UiTheme.overlaps(b, parts[other]))
				end
			end
			for index, tab in ipairs(inner.tabs) do
				expect.equal(tab.x, 0)
				expect.equal(tab.y, (index - 1) * (tab.h + 6))
				if inner.tabScrolls then
					expect.equal(tab.w, inner.tabBar.w - 6)
				end
				expect.truthy(tab.h >= 44 and tab.h <= 52)
				expect.truthy(tab.w >= 44)
				expect.truthy(UiTheme.inside(tab, inner.tabBar.w, math.huge))
			end

			local body = inner.body
			local card = UiTheme.pricingCardLayout(m)
			expect.truthy(324 <= body.w - 8)
			expect.truthy(card.cardHeight <= body.h)
			expect.truthy(UiTheme.inside(card.price, 324, card.cardHeight))
			expect.truthy(card.controlsY + card.controlsHeight <= card.cardHeight)
		end
		local small = UiTheme.metrics(780, 281)
		local smallManager = UiTheme.hudLayout(small, 0).manager
		expectBox(smallManager, 8, 8, 764, 265)
		expectBox(UiTheme.managerLayout(small, smallManager).body, 58, 50, 694, 203)
	end)

	-- CM2-UIREF-LM: the desktop and phone Lot Manager boxes follow mockup #s4 / #p4.
	t.test("Lot Manager follows the mockup (CM2-UIREF-LM)", function()
		local ids = {}
		for _, tab in ipairs(UiTheme.LotManagerTabs) do
			table.insert(ids, tab.id)
		end
		expect.equal(table.concat(ids, ","), "Supplier,Catalog,Pricing,Employees,Land,Analytics")

		local pcMetrics = UiTheme.metrics(1920, 1022)
		local manager = UiTheme.hudLayout(pcMetrics, 0).manager
		expectBox(manager, 160, 55, 1600, 912)
		local inner = UiTheme.managerLayout(pcMetrics, manager)
		expectBox(inner.tabBar, 0, 56, 240, 832)
		expectBox(inner.body, 256, 56, 1320, 832)
		expectBox(inner.close, 1552, -20, 44, 44)
		expectBox(inner.cash, 1326, 0, 220, 44)
		expectBox(inner.company :: UiTheme.Box, 376, 0, 942, 44)
		for index, tab in ipairs(inner.tabs) do
			expectBox(tab, 0, (index - 1) * 132, 240, 120)
		end
		expect.falsy(inner.tabScrolls)
		expectBox(UiTheme.hudLayout(UiTheme.metrics(960, 542), 0).manager, 12, 12, 936, 518)

		local phone = UiTheme.metrics(844, 390)
		local phoneManager = UiTheme.hudLayout(phone, 0).manager
		expectBox(phoneManager, 8, 8, 828, 374)
		local phoneInner = UiTheme.managerLayout(phone, phoneManager)
		for index, tab in ipairs(phoneInner.tabs) do
			expectBox(tab, 0, (index - 1) * 53, 52, 47)
		end
		expectBox(phoneInner.body, 58, 50, 758, 312)
		expectBox(phoneInner.cash, 626, 0, 140, 44)
		expectBox(phoneInner.company :: UiTheme.Box, 196, 0, 424, 44)
		expect.falsy(phoneInner.tabScrolls)
	end)

	-- CM2-LMTABS: the stat grid of the Catalog and Analytics tiles fits every body width.
	t.test("statGridLayout fits every screen", function()
		for _, size in ipairs(MATRIX) do
			local m = UiTheme.metrics(size.w, size.h)
			local manager = UiTheme.hudLayout(m, 0).manager
			local W = math.floor(UiTheme.managerLayout(m, manager).body.w)
			for _, count in ipairs({ 4, 6 }) do
				local layout = UiTheme.statGridLayout(m, W, count)
				expect.equal(#layout.cells, count)
				expect.truthy(UiTheme.inside(layout.title, W, math.huge))
				local bottom = 0
				for index, cell in ipairs(layout.cells) do
					noNegativeSize(cell)
					expect.truthy(cell.x >= 0 and cell.x + cell.w <= W)
					expect.truthy(cell.y >= layout.title.y + layout.title.h)
					bottom = math.max(bottom, cell.y + cell.h)
					for other = index + 1, count do
						expect.falsy(UiTheme.overlaps(cell, layout.cells[other]))
					end
					for _, inner in ipairs({ layout.icon, layout.label, layout.value, layout.note }) do
						noNegativeSize(inner)
						expect.truthy(UiTheme.inside(inner, cell.w, cell.h))
					end
					expect.falsy(UiTheme.overlaps(layout.icon, layout.label))
					expect.falsy(UiTheme.overlaps(layout.label, layout.value))
					expect.falsy(UiTheme.overlaps(layout.value, layout.note))
				end
				expect.equal(layout.height, bottom)
				expect.equal(layout.height, layout.cells[count].y + layout.cells[count].h)
			end
		end
	end)

	t.test("statGridLayout columns", function()
		local m = UiTheme.metrics(1920, 1022)
		local function columns(W: number): number
			local layout = UiTheme.statGridLayout(m, W, 6)
			local count = 0
			for _, cell in ipairs(layout.cells) do
				if cell.y == layout.cells[1].y then
					count += 1
				end
			end
			return count
		end
		expect.equal(columns(1320), 3)
		expect.equal(columns(640), 2)
		expect.equal(columns(400), 1)
		local empty = UiTheme.statGridLayout(m, 1320, 0)
		expect.equal(#empty.cells, 0)
		expect.equal(empty.height, empty.title.h + 12 + empty.empty.h)
	end)

	-- CM2-UIREF-LMb: the Supplier centre follows mockup #s4 / #p4 (suggested order, species cards, "Your order").
	local function supplierScreens()
		local sizes = {}
		for _, size in ipairs(MATRIX) do
			table.insert(sizes, { size.w, size.h })
		end
		for _, size in ipairs(PHONES) do
			table.insert(sizes, size)
		end
		return sizes
	end
	-- Page content size of the Supplier page: the Lot Manager body without the ClipInset and scroll bar.
	local function supplierPage(size)
		local m = UiTheme.metrics(size[1], size[2])
		local body = UiTheme.managerLayout(m, UiTheme.hudLayout(m, 0).manager).body
		return m, body.w - 22, body.h - 16
	end

	t.test("supplier centre follows the mockup (CM2-UIREF-LMb)", function()
		local pc = UiTheme.metrics(1920, 1022)
		local big = UiTheme.supplierCentreLayout(pc, 1298, 816, false)
		expectBox(big.order :: UiTheme.Box, 918, 0, 380, 816)
		expectBox(big.info, 858, 6, 44, 44)
		expectBox(big.refresh, 690, 6, 160, 44)
		expectBox(big.list, 0, 84, 902, 732)
		expect.equal(big.bar, nil)
		expect.equal(big.textSize, 15)
		local sell = UiTheme.supplierCentreLayout(pc, 1298, 816, true)
		expect.equal(sell.order, nil)
		expect.equal(sell.bar, nil)
		expect.equal(sell.list.w, 1298)

		local phone = UiTheme.metrics(844, 390)
		local small = UiTheme.supplierCentreLayout(phone, 736, 296, false)
		expectBox(small.order :: UiTheme.Box, 536, 0, 200, 296)
		expectBox(small.refresh, 392, 0, 84, 44)
		expectBox(small.list, 0, 72, 528, 224)
		expect.equal(small.textSize, 14)

		local stacked = UiTheme.supplierCentreLayout(phone, 555, 219, false)
		expect.equal(stacked.order, nil)
		expectBox(stacked.bar :: UiTheme.Box, 0, 167, 555, 52)
		expectBox(stacked.barPlace :: UiTheme.Box, 395, 171, 160, 44)
		expectBox(stacked.barClear :: UiTheme.Box, 331, 171, 56, 44)
		expectBox(stacked.barTotal :: UiTheme.Box, 0, 167, 323, 52)
		expect.equal(stacked.list.y + stacked.list.h, 159)

		local wide = UiTheme.supplierListLayout(pc, 878, false, 4)
		expectBox(wide.recommend :: UiTheme.Box, 0, 0, 878, 100)
		expectBox(wide.recButton :: UiTheme.Box, 606, 14, 260, 72)
		expectBox(wide.recText :: UiTheme.Box, 12, 0, 586, 100)
		expect.truthy(wide.wide)
		expect.equal(wide.cardsTop, 112)
		expect.equal(wide.cardHeight, 56 + 3 * 88 + 12)
		expect.equal(wide.cardPitch, wide.cardHeight + 12)
		expect.equal(wide.contentHeight, 112 + 4 * wide.cardPitch - 12)
		expectBox(wide.rarity, 12 + 878 - 24 - 160, 0, 160, 56)
		expect.equal(wide.nameSize, 22)
		local narrow = UiTheme.supplierListLayout(phone, 506, false, 4)
		expect.falsy(narrow.wide)
		expectBox(narrow.recButton :: UiTheme.Box, 382, 4, 118, 44)
		expect.equal(narrow.cardsTop, 64)
		expect.equal(narrow.cardHeight, 28 + 3 * 56 + 6)
		expect.equal(narrow.contentHeight, 64 + 4 * narrow.cardPitch - 8)
		expect.equal(narrow.nameSize, 15)
		local sellList = UiTheme.supplierListLayout(pc, 878, true, 2)
		expect.equal(sellList.recommend, nil)
		expect.equal(sellList.cardsTop, 0)
		expect.equal(sellList.contentHeight, 2 * sellList.cardPitch - 12)
		expect.equal(UiTheme.supplierListLayout(pc, 878, true, 0).contentHeight, 0)
		-- A phone-width list stays compact even on a big screen (the list is narrower than 640).
		expect.falsy(UiTheme.supplierListLayout(pc, 600, false, 1).wide)

		local buyRow = UiTheme.supplierSizeRowLayout(856, false, true)
		expectBox(buyRow.max, 752, 12, 96, 60)
		expectBox(buyRow.minus, 534, 12, 60, 60)
		expectBox(buyRow.arrow :: UiTheme.Box, 498, 28, 28, 28)
		expectBox(buyRow.nameLine, 100, 4, 390, 38)
		expectBox(buyRow.picture, 8, 6, 72, 72)
		expect.equal(buyRow.height, 84)
		expect.equal(buyRow.sell, nil)
		local sellRow = UiTheme.supplierSizeRowLayout(856, true, true)
		expectBox(sellRow.sell :: UiTheme.Box, 728, 12, 120, 60)
		expect.equal(sellRow.arrow, nil)
		local compactRow = UiTheme.supplierSizeRowLayout(400, false, false)
		expect.equal(compactRow.height, 52)
		expectBox(compactRow.max, 340, 4, 56, 44)
		expectBox(compactRow.picture, 4, 5, 42, 42)

		local column = UiTheme.supplierOrderLayout(pc, 380, 816)
		expectBox(column.placeOrder, 20, 598, 340, 72)
		expectBox(column.lines, 20, 72, 340, 410)
		expectBox(column.recentTitle :: UiTheme.Box, 20, 682, 340, 24)
		expect.equal(#column.recent, 4)
		expect.equal(column.totalSize, 32)
		local bar = UiTheme.supplierOrderLayout(phone, 200, 296)
		expectBox(bar.placeOrder, 8, 244, 184, 44)
		expectBox(bar.count, 8, 162, 124, 44)
		expect.equal(bar.recentTitle, nil)
		expect.equal(#bar.recent, 0)
	end)

	t.test("supplier centre fits every screen", function()
		for _, size in ipairs(supplierScreens()) do
			local m, W, H = supplierPage(size)
			for _, sellView in ipairs({ false, true }) do
				local centre = UiTheme.supplierCentreLayout(m, W, H, sellView)
				local boxes =
					{ centre.modeBuy, centre.modeSell, centre.refresh, centre.info, centre.status, centre.list }
				if centre.order then
					table.insert(boxes, centre.order)
				end
				if centre.bar then
					table.insert(boxes, centre.bar)
				end
				for index, b in ipairs(boxes) do
					expect.truthy(UiTheme.inside(b, W, H))
					for other = index + 1, #boxes do
						expect.falsy(UiTheme.overlaps(b, boxes[other]))
					end
				end
				expect.truthy(UiTheme.inside(centre.infoCard, W, H))
				expect.truthy(centre.list.h > 0)
				for _, b in ipairs({ centre.modeBuy, centre.modeSell, centre.info, centre.refresh }) do
					expect.truthy(b.w >= UiTheme.MinTouch)
					expect.truthy(b.h >= UiTheme.MinTouch)
				end
				if sellView then
					expect.equal(centre.order, nil)
					expect.equal(centre.bar, nil)
				elseif W < (if m.compact then 600 else 786) then
					expect.equal(centre.order, nil)
					local bar = centre.bar :: UiTheme.Box
					local parts = {
						centre.barTotal :: UiTheme.Box,
						centre.barClear :: UiTheme.Box,
						centre.barPlace :: UiTheme.Box,
					}
					for index, b in ipairs(parts) do
						expect.truthy(UiTheme.inside({ x = b.x, y = b.y - bar.y, w = b.w, h = b.h }, bar.w, bar.h))
						for other = index + 1, #parts do
							expect.falsy(UiTheme.overlaps(b, parts[other]))
						end
					end
					for _, b in ipairs({ parts[2], parts[3] }) do
						expect.truthy(b.w >= UiTheme.MinTouch)
						expect.truthy(b.h >= UiTheme.MinTouch)
					end
					expect.truthy(centre.list.y + centre.list.h <= bar.y)
				else
					expect.equal(centre.bar, nil)
					expect.truthy(centre.order ~= nil)
				end
			end
		end
		-- The 667 x 317 phone stacks the order bar under the list.
		local m, W, H = supplierPage({ 667, 317 })
		expect.truthy(W < 600)
		expect.truthy(UiTheme.supplierCentreLayout(m, W, H, false).bar ~= nil)
		-- CM2-UICENTER: the centred manager keeps the 1024 x 710 tablet stacked; 1112 x 768 is the first width with the column.
		local tm, tW, tH = supplierPage({ 1024, 710 })
		expect.truthy(UiTheme.supplierCentreLayout(tm, tW, tH, false).bar ~= nil)
		local bm, bW, bH = supplierPage({ 1112, 768 })
		expect.equal(bW, 786)
		local wide = UiTheme.supplierCentreLayout(bm, bW, bH, false)
		expect.truthy(wide.order ~= nil)
		expect.equal(wide.list.w, 390)
	end)

	-- CM2-LMFIX (a): the Lot Manager cash pill hugs its value and never touches the company name or the close button.
	t.test("manager cash pill hugs its value (CM2-LMFIX)", function()
		local screens = { { 1920, 1022 }, { 1565, 730 }, { 844, 390 }, { 667, 317 } }
		local texts = { "$0", "$4,473", "$999,999,999", "loading…" }
		for _, size in ipairs(screens) do
			local m = UiTheme.metrics(size[1], size[2])
			local inner = UiTheme.managerLayout(m, UiTheme.hudLayout(m, 0).manager)
			local slot = inner.cash
			local c = if m.compact then UiTheme.ManagerCash.compact else UiTheme.ManagerCash.regular
			local fixed = 2 * c.padX + c.badge + c.gap
			for index, text in ipairs(texts) do
				local layout = UiTheme.managerCashLayout(m, slot, text)
				local pill, badge, value = layout.pill, layout.badge, layout.value
				local width = UiTheme.hudTextWidth(text, layout.textSize)
				expect.equal(layout.textSize, c.text)
				expect.equal(pill.x + pill.w, slot.x + slot.w)
				expect.truthy(pill.x >= slot.x)
				expect.truthy(pill.y >= slot.y and pill.y + pill.h <= slot.y + slot.h)
				expect.equal(pill.w, math.min(slot.w, fixed + width))
				expect.falsy(UiTheme.overlaps(pill, inner.close))
				if inner.company then
					expect.falsy(UiTheme.overlaps(pill, inner.company))
				end
				if index <= 3 then
					expect.truthy(value.x + width <= pill.w - c.padX)
					expect.truthy(layout.textSize >= 0.6 * pill.h)
					expect.truthy(pill.w - badge.w - width <= 2 * c.padX + c.gap)
					expect.truthy(c.padX <= 16 and c.gap <= 16)
					expect.truthy(UiTheme.inside(badge, pill.w, pill.h))
					expect.falsy(UiTheme.overlaps(badge, value))
				end
			end
		end
	end)

	-- CM2-LMFIX (b): the selected tab is flat gold with dark text and no outline; the label fits its tile.
	t.test("lot manager tab labels read (CM2-LMFIX)", function()
		local function linear(channel: number): number
			local value = channel / 255
			return if value <= 0.03928 then value / 12.92 else ((value + 0.055) / 1.055) ^ 2.4
		end
		local function luminance(rgb: { number }): number
			return 0.2126 * linear(rgb[1]) + 0.7152 * linear(rgb[2]) + 0.0722 * linear(rgb[3])
		end
		local function ratio(foreground: string, background: string): number
			local a = luminance(UiTheme.Colors[foreground])
			local b = luminance(UiTheme.Colors[background])
			return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
		end
		expect.truthy(ratio("DarkText", "TabGold") >= 4.5)
		expect.truthy(ratio("Cream", "Pine") >= 4.5)
		expect.falsy(UiStyle.outlined("TabGold"))
		expect.falsy(UiStyle.outlined("Pine"))
		expect.equal(UiStyle.buttonSkin("Pine", { selected = false, disabled = false, pressed = false }), nil)
		local weight = UiTheme.Fonts.Title.weight
		expect.truthy(weight == "Regular" or weight == "Medium" or weight == "SemiBold" or weight == "Bold")
		expect.truthy(UiTheme.TextSize.Title >= 15)
		local Localization = require(Shared:WaitForChild("Localization"))
		local m = UiTheme.metrics(1920, 1022)
		local inner = UiTheme.managerLayout(m, UiTheme.hudLayout(m, 0).manager)
		local icon = UiTheme.Icon
		for index, tab in ipairs(UiTheme.LotManagerTabs) do
			for _, language in ipairs({ "en", "de" }) do
				local label = Localization.get(language, tab.labelKey)
				local used = icon.pad + icon.left + icon.gap + UiTheme.hudTextWidth(label, UiTheme.TextSize.Title)
				expect.truthy(used + icon.pad <= inner.tabs[index].w)
			end
		end
	end)

	-- CM2-LMFIX (c)/(d): the status line sits between the switch row and the list; the first card starts below it.
	t.test("supplier status and first card clear the switch row (CM2-LMFIX)", function()
		for _, size in ipairs(supplierScreens()) do
			local m, W, H = supplierPage(size)
			for _, sellView in ipairs({ false, true }) do
				local centre = UiTheme.supplierCentreLayout(m, W, H, sellView)
				local row = { centre.modeBuy, centre.modeSell, centre.refresh, centre.info }
				local rowBottom = 0
				for _, b in ipairs(row) do
					rowBottom = math.max(rowBottom, b.y + b.h)
				end
				local status, list = centre.status, centre.list
				expect.truthy(status.y >= rowBottom)
				expect.truthy(status.y + status.h <= list.y)
				local sides = UiTheme.clipPadding(6)
				local LW = list.w - sides.left - sides.right
				local listLayout = UiTheme.supplierListLayout(m, LW, sellView, 4)
				local card = {
					x = list.x + sides.left,
					y = list.y + sides.top + listLayout.cardsTop,
					w = LW,
					h = listLayout.cardHeight,
				}
				expect.truthy(card.y >= list.y + sides.top)
				for _, b in ipairs(row) do
					expect.falsy(UiTheme.overlaps(card, b))
				end
				expect.falsy(UiTheme.overlaps(card, status))
			end
		end
	end)

	-- CM2-UIFIX1: the 1564x730 batch viewport (gui 1564x672 under CoreUISafeInsets, top bar rise 58).
	t.test("studio batch 1564x730 windows (CM2-UIFIX1)", function()
		local m = UiTheme.metrics(1564, 672, { rise = 58, left = 200, right = 1564 })
		local menu = UiTheme.computerMenuLayout(m, 2)
		expectBox(menu.panel, 568, 216, 428, 262)
		local plaqueTop = menu.panel.y - UiTheme.Festive.plaqueOverhang
		expect.equal(plaqueTop, 194)
		expect.equal(plaqueTop, 672 - (menu.panel.y + menu.panel.h))
		expect.equal(672 - (menu.panel.y + menu.panel.h), 194)
		-- CM2-LAYOUT5 A3 D3: light panels end above the action tile row.
		local quests = UiTheme.dialogLayout(m, UiTheme.Dialogs.Quests).frame
		expectBox(quests, 522, 34, 520, 544)
		expect.equal(quests.y - 22, 12)
		expect.equal(672 - (quests.y + quests.h), 94)
		local advent = UiTheme.dialogLayout(m, UiTheme.Dialogs.Advent).frame
		expectBox(advent, 462, 34, 640, 544)
		expect.equal(advent.y - 22, 12)
		expect.equal(672 - (advent.y + advent.h), 94)
		local hud = UiTheme.hudLayout(m, 0)
		expectBox(hud.manager, 12, 12, 1540, 648)
		expect.equal(hud.hud.y + 58, 20)
	end)

	t.test("light dialogs clear the tiles (A3)", function()
		local screens = {
			UiTheme.metrics(1564, 672, { rise = 58, left = 200, right = 1564 }),
			UiTheme.metrics(1564, 730),
			UiTheme.metrics(1366, 768),
		}
		local checked = 0
		for _, m in ipairs(screens) do
			local limit = UiTheme.actionRowTop(m) - UiTheme.festiveOutset(m) - 4
			for _, spec in pairs(UiTheme.Dialogs) do
				if spec.keepTiles then
					checked += 1
					local frame = UiTheme.dialogLayout(m, spec).frame
					expect.truthy(frame.y + frame.h <= limit)
					expect.truthy(frame.y >= m.margin + 22)
				end
			end
		end
		expect.equal(checked, 3 * 8)
	end)

	-- CM2-WBCARD: the Welcome back card is 520 x 260 on desktop, capped at 200 on phones; Quests unchanged.
	t.test("Welcome back card layout (CM2-WBCARD)", function()
		local m = UiTheme.metrics(1564, 730)
		local card = UiTheme.dialogLayout(m, UiTheme.Dialogs.Return).frame
		expect.equal(card.w, 520)
		expect.equal(card.h, 260)
		expect.truthy(card.h <= 0.55 * card.w)
		expect.equal(card.x, math.floor((m.width - card.w) / 2))
		expect.equal(
			UiTheme.dialogLayout(m, UiTheme.Dialogs.Quests).frame.h,
			math.min(600, math.floor(m.height * 0.86), m.height - 2 * m.margin - UiTheme.Festive.plaqueOverhang)
		)
		for _, size in ipairs({ { 666, 374 }, { 844, 390 } }) do
			local pm = UiTheme.metrics(size[1], size[2])
			local frame = UiTheme.dialogLayout(pm, UiTheme.Dialogs.Return).frame
			local quests = UiTheme.dialogLayout(pm, UiTheme.Dialogs.Quests).frame
			expect.truthy(pm.compact)
			expect.truthy(frame.h <= 200)
			expect.truthy(frame.x >= pm.margin and frame.x + frame.w <= pm.width - pm.margin)
			expect.truthy(frame.y >= pm.margin and frame.y + frame.h <= pm.height - pm.margin)
			expect.equal(quests.h, math.min(pm.height - 2 * pm.margin, math.floor(0.8 * pm.height)))
		end
		expect.equal(UiTheme.ReturnRows.textSize, 20)
	end)

	-- CM2-UIFIX1: the desktop cash pill sits 6 px left of the corner close; phones keep today's boxes.
	t.test("manager cash pill clears the corner close (CM2-UIFIX1)", function()
		local screens = {
			UiTheme.metrics(1564, 672, { rise = 58, left = 200, right = 1564 }),
			UiTheme.metrics(1920, 1022),
			UiTheme.metrics(1280, 720),
		}
		for index, m in ipairs(screens) do
			local manager = UiTheme.hudLayout(m, 0).manager
			local inner = UiTheme.managerLayout(m, manager)
			expect.falsy(m.compact)
			expectBox(
				inner.close,
				UiTheme.cornerCloseBox(manager.w, 12, 12).x,
				UiTheme.cornerCloseBox(manager.w, 12, 12).y,
				44,
				44
			)
			for _, text in ipairs({ "$0", "$4,473", "$999,999,999" }) do
				local pill = UiTheme.managerCashLayout(m, inner.cash, text).pill
				expect.equal(pill.x + pill.w, inner.close.x - 6)
				expect.falsy(UiTheme.overlaps(pill, inner.close))
				expect.falsy(UiTheme.overlaps(pill, inner.title))
				if inner.company then
					expect.falsy(UiTheme.overlaps(pill, inner.company))
				end
				if index == 1 then
					expect.equal(12 + 12 + pill.x + pill.w, 1510)
					expect.equal(12 + 12 + inner.close.x, 1516)
					expect.equal(12 + 12 + pill.y, 28)
				end
			end
		end
		for _, size in ipairs(PHONES) do
			local m = UiTheme.metrics(size[1], size[2])
			local manager = UiTheme.hudLayout(m, 0).manager
			local inner = UiTheme.managerLayout(m, manager)
			local cw = manager.w - 2 * inner.padding
			expectBox(inner.close, cw - 44, 0, 44, 44)
			expect.equal(inner.cash.x, inner.close.x - 6 - 140)
			expect.equal(inner.cash.w, 140)
		end
	end)

	-- CM2-UIFIX1 (R2): the first Supplier card sits 120 px below the list top in the buy view (ClipInset 8 + band 112).
	t.test("supplier first card offset at 1564x730 (CM2-UIFIX1)", function()
		local m, W, H = supplierPage({ 1564, 672 })
		local buy = UiTheme.supplierCentreLayout(m, W, H, false)
		local LW = buy.list.w - 16
		expect.truthy(LW >= 640)
		expect.equal(UiTheme.ClipInset + UiTheme.supplierListLayout(m, LW, false, 4).cardsTop, 120)
		local sell = UiTheme.supplierCentreLayout(m, W, H, true)
		local sellLW = sell.list.w - 16
		expect.equal(UiTheme.ClipInset + UiTheme.supplierListLayout(m, sellLW, true, 4).cardsTop, 8)
	end)

	-- CM2-LMSTYLE-0: the generic tab layout is the Supplier layout under new names.
	local function sameBox(a, b)
		expect.equal(a == nil, b == nil)
		if a ~= nil and b ~= nil then
			expectBox(a, b.x, b.y, b.w, b.h)
		end
	end

	t.test("tab layout equals the supplier layout (CM2-LMSTYLE-0)", function()
		for _, size in ipairs(supplierScreens()) do
			local m, W, H = supplierPage(size)
			for _, sellView in ipairs({ false, true }) do
				local old = UiTheme.supplierCentreLayout(m, W, H, sellView)
				local f = UiTheme.tabFrameLayout(m, W, H, not sellView, 2)
				sameBox(f.summary, old.order)
				sameBox(f.bar, old.bar)
				sameBox(f.barPrimary, old.barPlace)
				sameBox(f.barSecondary, old.barClear)
				sameBox(f.barTotal, old.barTotal)
				sameBox(f.info, old.info)
				sameBox(f.pill, old.refresh)
				sameBox(f.actions[1], old.modeBuy)
				sameBox(f.actions[2], old.modeSell)
				sameBox(f.status, old.status)
				sameBox(f.list, old.list)
				sameBox(f.infoCard, old.infoCard)
				expect.equal(f.textSize, old.textSize)
				expect.equal(#f.actions, 2)
				local LW = old.list.w - 22
				local oldList = UiTheme.supplierListLayout(m, LW, sellView, 4)
				local l = UiTheme.tabListLayout(m, LW, not sellView, 3, 4)
				sameBox(l.banner, oldList.recommend)
				sameBox(l.bannerButton, oldList.recButton)
				sameBox(l.bannerText, oldList.recText)
				sameBox(l.name, oldList.name)
				sameBox(l.tag, oldList.rarity)
				for _, key in ipairs({
					"cardsTop",
					"pad",
					"header",
					"rowHeight",
					"rowPitch",
					"cardHeight",
					"cardGap",
					"cardPitch",
					"contentHeight",
					"nameSize",
					"wide",
				}) do
					expect.equal(l[key], oldList[key])
				end
				local RW = LW - 2 * l.pad
				local oldRow = UiTheme.supplierSizeRowLayout(RW, sellView, l.wide)
				local r = UiTheme.tabRowLayout(RW, l.wide, sellView, not sellView)
				sameBox(r.extra, oldRow.sell)
				sameBox(r.arrow, oldRow.arrow)
				for _, key in ipairs({ "max", "plus", "qty", "minus", "picture", "nameLine", "infoLine" }) do
					sameBox(r[key], oldRow[key])
				end
				expect.equal(r.height, oldRow.height)
				if old.order then
					local oldSummary = UiTheme.supplierOrderLayout(m, math.floor(old.order.w), math.floor(old.order.h))
					local summary = UiTheme.tabSummaryLayout(m, math.floor(old.order.w), math.floor(old.order.h))
					sameBox(summary.title, oldSummary.title)
					sameBox(summary.lines, oldSummary.lines)
					sameBox(summary.count, oldSummary.count)
					sameBox(summary.secondary, oldSummary.clear)
					sameBox(summary.total, oldSummary.total)
					sameBox(summary.primary, oldSummary.placeOrder)
					sameBox(summary.recentTitle, oldSummary.recentTitle)
					expect.equal(#summary.recent, #oldSummary.recent)
					expect.equal(summary.titleSize, oldSummary.titleSize)
					expect.equal(summary.totalSize, oldSummary.totalSize)
					expect.equal(summary.buttonSize, oldSummary.buttonSize)
				end
			end
		end
	end)

	t.test("tab layout pins the supplier numbers (CM2-LMSTYLE-0)", function()
		local m, W, H = supplierPage({ 1565, 730 })
		expect.equal(W, 1239)
		expect.equal(H, 610)
		local f = UiTheme.tabFrameLayout(m, W, H, true, 2)
		expectBox(f.actions[1], 0, 6, 240, 44)
		expectBox(f.actions[2], 248, 6, 240, 44)
		expectBox(f.pill, 631, 6, 160, 44)
		expectBox(f.info, 799, 6, 44, 44)
		expectBox(f.status, 0, 60, 843, 20)
		expectBox(f.list, 0, 84, 843, 526)
		expectBox(f.summary :: UiTheme.Box, 859, 0, 380, 610)
		expect.equal(f.textSize, 15)
		expect.equal(f.barTotalSize, 20)
		local LW = 821
		local l = UiTheme.tabListLayout(m, LW, true, 3, 4)
		expectBox(l.banner :: UiTheme.Box, 0, 0, 821, 100)
		expectBox(l.bannerButton :: UiTheme.Box, 549, 14, 260, 72)
		expect.equal(l.cardHeight, 332)
		expect.equal(l.cardPitch, 344)
		expect.equal(l.nameSize, 22)
		expect.equal(l.stepSize, 24)
		expect.equal(l.qtySize, 20)
		expect.equal(l.bannerTextMax, 22)
		local r = UiTheme.tabRowLayout(797, l.wide, false, true)
		expectBox(r.minus, 475, 12, 60, 60)
		expectBox(r.qty, 543, 12, 74, 60)
		expectBox(r.plus, 625, 12, 60, 60)
		expectBox(r.max, 693, 12, 96, 60)
		local sellRow = UiTheme.tabRowLayout(1193, l.wide, true, false)
		expectBox(sellRow.extra :: UiTheme.Box, 1065, 12, 120, 60)
		local s = UiTheme.tabSummaryLayout(m, 380, 610)
		expectBox(s.title, 20, 20, 340, 44)
		expectBox(s.primary, 20, 392, 340, 72)
		expect.equal(s.titleSize, 22)
		expect.equal(s.totalSize, 32)
		expect.equal(s.buttonSize, 22)

		local pm, pW, pH = supplierPage({ 844, 390 })
		expect.equal(pW, 736)
		expect.equal(pH, 296)
		local pf = UiTheme.tabFrameLayout(pm, pW, pH, true, 2)
		expectBox(pf.actions[1], 0, 0, 160, 44)
		expectBox(pf.actions[2], 168, 0, 160, 44)
		expectBox(pf.pill, 392, 0, 84, 44)
		expectBox(pf.info, 484, 0, 44, 44)
		expectBox(pf.status, 0, 48, 528, 20)
		expectBox(pf.list, 0, 72, 528, 224)
		expectBox(pf.summary :: UiTheme.Box, 536, 0, 200, 296)
		expect.equal(pf.textSize, 14)
		expect.equal(pf.barTotalSize, 16)
		local pl = UiTheme.tabListLayout(pm, 506, true, 3, 4)
		expectBox(pl.banner :: UiTheme.Box, 0, 0, 506, 52)
		expectBox(pl.bannerButton :: UiTheme.Box, 382, 4, 118, 44)
		expect.equal(pl.cardHeight, 202)
		expect.equal(pl.cardPitch, 210)
		expect.equal(pl.nameSize, 15)
		expect.equal(pl.stepSize, 17)
		expect.equal(pl.qtySize, 15)
		expect.equal(pl.bannerTextMax, 15)
		local pr = UiTheme.tabRowLayout(494, pl.wide, false, true)
		expectBox(pr.minus, 290, 4, 44, 44)
		expectBox(pr.qty, 338, 4, 44, 44)
		expectBox(pr.plus, 386, 4, 44, 44)
		expectBox(pr.max, 434, 4, 56, 44)
		local ps = UiTheme.tabSummaryLayout(pm, 200, 296)
		expectBox(ps.title, 8, 8, 184, 24)
		expectBox(ps.primary, 8, 244, 184, 44)
		expect.equal(ps.titleSize, 15)
		expect.equal(ps.totalSize, 20)
		expect.equal(ps.buttonSize, 15)
	end)

	t.test("supplier rows larger (CM2-SUPPROWS)", function()
		local wide = UiTheme.tabRowLayout(797, true, false, true)
		expectBox(wide.picture, 8, 6, 72, 72)
		expect.equal(wide.nameLine.x, 100)
		expect.equal(wide.textSize, 19)
		expectBox(wide.minus, 475, 12, 60, 60)
		expectBox(wide.qty, 543, 12, 74, 60)
		expectBox(wide.plus, 625, 12, 60, 60)
		expectBox(wide.max, 693, 12, 96, 60)
		local compact = UiTheme.tabRowLayout(494, false, false, true)
		expectBox(compact.picture, 4, 5, 42, 42)
		expect.equal(compact.nameLine.x, 54)
		expect.equal(compact.textSize, 15)
		expect.truthy(compact.nameLine.w >= 200)
		expectBox(compact.minus, 290, 4, 44, 44)
		expectBox(compact.qty, 338, 4, 44, 44)
		expectBox(compact.plus, 386, 4, 44, 44)
		expectBox(compact.max, 434, 4, 56, 44)
		local sell = UiTheme.tabRowLayout(494, false, true, false)
		expect.truthy(sell.nameLine.w >= 120)
		expectBox(sell.extra :: UiTheme.Box, 394, 4, 96, 44)
	end)

	t.test("pricing row layout pins (CM2-LMSTYLE-a)", function()
		local wide = UiTheme.pricingRowLayout(797, true)
		expectBox(wide.minus5, 421, 12, 60, 60)
		expectBox(wide.minus1, 489, 12, 60, 60)
		expectBox(wide.price, 557, 12, 96, 60)
		expectBox(wide.plus1, 661, 12, 60, 60)
		expectBox(wide.plus5, 729, 12, 60, 60)
		expectBox(wide.well, 487, 10, 236, 64)
		expectBox(wide.picture, 8, 14, 56, 56)
		expectBox(wide.sentiment, 72, 4, 341, 76)
		expectBox(wide.wholesale, 8, 4, 781, 38)
		expectBox(wide.margin, 8, 42, 781, 38)
		expectBox(wide.sizes, 8, 4, 781, 76)
		expect.equal(wide.height, 84)
		local narrow = UiTheme.pricingRowLayout(494, false)
		expectBox(narrow.minus5, 242, 4, 44, 44)
		expectBox(narrow.minus1, 290, 4, 44, 44)
		expectBox(narrow.price, 338, 4, 56, 44)
		expectBox(narrow.plus1, 398, 4, 44, 44)
		expectBox(narrow.plus5, 446, 4, 44, 44)
		expectBox(narrow.well, 288, 2, 156, 48)
		expectBox(narrow.picture, 4, 8, 36, 36)
		expectBox(narrow.sentiment, 44, 4, 194, 44)
		expectBox(narrow.wholesale, 4, 4, 486, 22)
		expectBox(narrow.margin, 4, 26, 486, 22)
		expectBox(narrow.sizes, 4, 4, 486, 44)
		expect.equal(narrow.height, 52)
	end)

	t.test("pricing tab fits every screen (CM2-LMSTYLE-a)", function()
		for _, size in ipairs(supplierScreens()) do
			local m, W, H = supplierPage(size)
			local frame = UiTheme.tabFrameLayout(m, W, H, true, 2)
			if frame.summary == nil then
				frame = UiTheme.tabFrameLayout(m, W, H, false, 2)
			end
			local LW = frame.list.w - 22
			local l = UiTheme.tabListLayout(m, LW, true, 3, 4)
			local RW = LW - 2 * l.pad
			local rl = UiTheme.pricingRowLayout(RW, l.wide)
			expect.equal(rl.height, l.rowHeight)
			local row1 = { rl.picture, rl.sentiment, rl.well, rl.minus5, rl.minus1, rl.price, rl.plus1, rl.plus5 }
			for index, b in ipairs(row1) do
				expect.truthy(UiTheme.inside(b, RW, rl.height))
				-- The well sits behind the minus/plus buttons and the price, so only the others must be disjoint.
				if b ~= rl.well then
					for other = index + 1, #row1 do
						if row1[other] ~= rl.well then
							expect.falsy(UiTheme.overlaps(b, row1[other]))
						end
					end
				end
			end
			expect.truthy(UiTheme.overlaps(rl.picture, rl.well) == false)
			expect.truthy(UiTheme.overlaps(rl.sentiment, rl.well) == false)
			for _, b in ipairs({ rl.wholesale, rl.margin, rl.sizes }) do
				expect.truthy(UiTheme.inside(b, RW, rl.height))
			end
			expect.falsy(UiTheme.overlaps(rl.wholesale, rl.margin))
			for _, b in ipairs({ rl.minus5, rl.minus1, rl.price, rl.plus1, rl.plus5 }) do
				expect.truthy(b.w >= UiTheme.MinTouch)
				expect.truthy(b.h >= UiTheme.MinTouch)
			end
			expect.truthy(rl.sentiment.w >= 56)
			expect.truthy(frame.textSize >= 14)
			expect.truthy(l.stepSize >= frame.textSize)
			expect.truthy(l.qtySize >= frame.textSize)
			expect.truthy(l.nameSize >= frame.textSize)
			if frame.summary ~= nil then
				expect.truthy(frame.summary.x - frame.list.w <= 16)
				expect.equal(frame.summary.x + frame.summary.w, W)
			end
		end
		local m, W, H = supplierPage({ 1565, 730 })
		local frame = UiTheme.tabFrameLayout(m, W, H, true, 2)
		expect.equal(frame.list.w - 22, 821)
		expectBox(frame.summary :: UiTheme.Box, 859, 0, 380, 610)
		local pm, pW, pH = supplierPage({ 844, 390 })
		local pf = UiTheme.tabFrameLayout(pm, pW, pH, true, 2)
		expect.truthy(pf.summary ~= nil)
		expect.equal(pf.list.w - 22, 506)
	end)

	t.test("staff row layout pins (CM2-LMSTYLE-b)", function()
		local wide = UiTheme.staffRowLayout(797, true)
		expectBox(wide.hire, 569, 12, 220, 60)
		expectBox(wide.picture, 8, 14, 56, 56)
		expectBox(wide.roleLine, 72, 4, 489, 26)
		expectBox(wide.infoLine, 72, 32, 489, 26)
		expectBox(wide.bar :: UiTheme.Box, 72, 64, 200, 10)
		expectBox(wide.text, 72, 4, 489, 76)
		expect.equal(wide.height, 84)
		local narrow = UiTheme.staffRowLayout(494, false)
		expectBox(narrow.hire, 350, 4, 140, 44)
		expectBox(narrow.picture, 4, 8, 36, 36)
		expectBox(narrow.roleLine, 44, 4, 302, 22)
		expectBox(narrow.infoLine, 44, 26, 302, 22)
		expect.equal(narrow.bar, nil)
		expectBox(narrow.text, 44, 4, 302, 44)
		expect.equal(narrow.height, 52)
	end)

	t.test("employees tab fits every screen (CM2-LMSTYLE-b)", function()
		for _, size in ipairs(supplierScreens()) do
			local m, W, H = supplierPage(size)
			local frame = UiTheme.tabFrameLayout(m, W, H, true, 1)
			if frame.summary == nil then
				frame = UiTheme.tabFrameLayout(m, W, H, false, 1)
			end
			local LW = frame.list.w - 22
			local l = UiTheme.tabListLayout(m, LW, true, 1, 4)
			local RW = LW - 2 * l.pad
			local rl = UiTheme.staffRowLayout(RW, l.wide)
			expect.equal(rl.height, l.rowHeight)
			for _, b in ipairs({ rl.picture, rl.roleLine, rl.infoLine, rl.hire, rl.text }) do
				expect.truthy(UiTheme.inside(b, RW, rl.height))
			end
			expect.equal(rl.bar ~= nil, l.wide)
			if rl.bar ~= nil then
				expect.truthy(UiTheme.inside(rl.bar, RW, rl.height))
			end
			expect.falsy(UiTheme.overlaps(rl.picture, rl.roleLine))
			expect.falsy(UiTheme.overlaps(rl.picture, rl.hire))
			expect.falsy(UiTheme.overlaps(rl.roleLine, rl.hire))
			local beside = { rl.infoLine, rl.text }
			if rl.bar ~= nil then
				table.insert(beside, rl.bar)
			end
			for _, b in ipairs(beside) do
				expect.falsy(UiTheme.overlaps(b, rl.picture))
				expect.falsy(UiTheme.overlaps(b, rl.hire))
			end
			expect.falsy(UiTheme.overlaps(rl.roleLine, rl.infoLine))
			if rl.bar ~= nil then
				expect.falsy(UiTheme.overlaps(rl.infoLine, rl.bar))
				expect.falsy(UiTheme.overlaps(rl.roleLine, rl.bar))
			end
			expect.truthy(rl.hire.w >= UiTheme.MinTouch)
			expect.truthy(rl.hire.h >= UiTheme.MinTouch)
			expect.truthy(rl.roleLine.w >= 160)
			expect.truthy(frame.textSize >= 14)
			expect.truthy(l.nameSize >= frame.textSize)
			if frame.summary ~= nil then
				expect.truthy(frame.summary.x - frame.list.w <= 16)
				expect.equal(frame.summary.x + frame.summary.w, W)
			end
		end
		local m, W, H = supplierPage({ 1565, 730 })
		local frame = UiTheme.tabFrameLayout(m, W, H, true, 1)
		expect.equal(frame.list.w - 22, 821)
		expect.truthy(frame.summary ~= nil)
		expectBox(frame.summary :: UiTheme.Box, 859, 0, 380, 610)
		local l = UiTheme.tabListLayout(m, 821, true, 1, 4)
		expect.truthy(l.wide)
	end)

	t.test("land row layout pins (CM2-LMSTYLE-c)", function()
		local wide = UiTheme.landRowLayout(797, true, 84)
		expectBox(wide.buy, 569, 12, 220, 60)
		expectBox(wide.picture, 8, 14, 56, 56)
		expectBox(wide.statusLine, 72, 4, 489, 26)
		expectBox(wide.nextLine, 72, 32, 489, 26)
		expectBox(wide.needs, 8, 0, 384, 84)
		expectBox(wide.gets, 404, 0, 385, 84)
		expect.equal(wide.height, 84)
		local narrow = UiTheme.landRowLayout(494, false, 164)
		expectBox(narrow.buy, 350, 4, 140, 44)
		expectBox(narrow.picture, 4, 8, 36, 36)
		expectBox(narrow.statusLine, 44, 4, 302, 22)
		expectBox(narrow.nextLine, 44, 26, 302, 22)
		expectBox(narrow.needs, 4, 0, 486, 79)
		expectBox(narrow.gets, 4, 85, 486, 79)
		expect.equal(narrow.height, 52)
		local m, W, H = supplierPage({ 1565, 730 })
		local frame = UiTheme.tabFrameLayout(m, W, H, true, 1)
		local ll = UiTheme.landListLayout(m, frame.list.w - 22, 4)
		expect.equal(frame.list.w - 22, 821)
		expect.truthy(ll.list.wide)
		expect.equal(ll.rowsPerCard, 2)
		expect.equal(ll.detailsY, 144)
		expect.equal(ll.detailsHeight, 84)
		expect.equal(ll.list.cardHeight, 244)
		expect.equal(ll.list.contentHeight, 1012)
		local pm = UiTheme.metrics(667, 317)
		local pl = UiTheme.landListLayout(pm, 506, 4)
		expect.falsy(pl.list.wide)
		expect.equal(pl.rowsPerCard, 4)
		expect.equal(pl.detailsY, 84)
		expect.equal(pl.detailsHeight, 164)
		expect.equal(pl.list.cardHeight, 258)
		expect.equal(pl.list.contentHeight, 1056)
	end)

	t.test("land tab fits every screen (CM2-LMSTYLE-c)", function()
		for _, size in ipairs(supplierScreens()) do
			local m, W, H = supplierPage(size)
			local frame = UiTheme.tabFrameLayout(m, W, H, true, 1)
			if frame.summary == nil then
				frame = UiTheme.tabFrameLayout(m, W, H, false, 1)
			end
			local LW = frame.list.w - 22
			local ll = UiTheme.landListLayout(m, LW, 4)
			local l = ll.list
			local RW = LW - 2 * l.pad
			local rl = UiTheme.landRowLayout(RW, l.wide, ll.detailsHeight)
			expect.equal(rl.height, l.rowHeight)
			expect.equal(ll.rowsPerCard, if l.wide then 2 else 4)
			expect.equal(ll.detailsY + ll.detailsHeight + 4 + l.pad, l.cardHeight)
			for _, b in ipairs({ rl.picture, rl.statusLine, rl.nextLine, rl.buy }) do
				expect.truthy(UiTheme.inside(b, RW, rl.height))
			end
			for _, b in ipairs({ rl.needs, rl.gets }) do
				expect.truthy(UiTheme.inside(b, RW, ll.detailsHeight))
			end
			expect.falsy(UiTheme.overlaps(rl.picture, rl.statusLine))
			expect.falsy(UiTheme.overlaps(rl.picture, rl.buy))
			expect.falsy(UiTheme.overlaps(rl.statusLine, rl.buy))
			expect.falsy(UiTheme.overlaps(rl.nextLine, rl.picture))
			expect.falsy(UiTheme.overlaps(rl.nextLine, rl.buy))
			expect.falsy(UiTheme.overlaps(rl.statusLine, rl.nextLine))
			expect.falsy(UiTheme.overlaps(rl.needs, rl.gets))
			expect.truthy(rl.buy.w >= UiTheme.MinTouch)
			expect.truthy(rl.buy.h >= UiTheme.MinTouch)
			expect.truthy(rl.statusLine.w >= 160)
			expect.truthy(rl.needs.h >= 3 * frame.textSize)
			expect.truthy(rl.gets.h >= 3 * frame.textSize)
			expect.truthy(frame.textSize >= 14)
			if frame.summary ~= nil then
				expect.truthy(frame.summary.x - frame.list.w <= 16)
				expect.equal(frame.summary.x + frame.summary.w, W)
			end
		end
	end)

	t.test("supplier size rows fit both views", function()
		for _, size in ipairs(supplierScreens()) do
			local m, W, H = supplierPage(size)
			for _, sellView in ipairs({ false, true }) do
				local centre = UiTheme.supplierCentreLayout(m, W, H, sellView)
				local LW = centre.list.w - 22
				local listLayout = UiTheme.supplierListLayout(m, LW, sellView, 4)
				local RW = LW - 2 * listLayout.pad
				local row = UiTheme.supplierSizeRowLayout(RW, sellView, listLayout.wide)
				expect.equal(row.height, listLayout.rowHeight)
				local boxes = { row.minus, row.qty, row.plus, row.max, row.picture, row.nameLine, row.infoLine }
				if row.sell then
					table.insert(boxes, row.sell)
				end
				if row.arrow then
					table.insert(boxes, row.arrow)
				end
				expect.equal(row.sell ~= nil, sellView)
				expect.equal(row.arrow == nil, sellView)
				for index, b in ipairs(boxes) do
					expect.truthy(UiTheme.inside(b, RW, row.height))
					for other = index + 1, #boxes do
						expect.falsy(UiTheme.overlaps(b, boxes[other]))
					end
				end
				local controls = { row.minus, row.qty, row.plus, row.max }
				if row.sell then
					table.insert(controls, row.sell)
				end
				for _, b in ipairs(controls) do
					expect.truthy(b.w >= UiTheme.MinTouch)
					expect.truthy(b.h >= UiTheme.MinTouch)
				end
				expect.truthy(row.nameLine.w >= 80)
				expect.truthy(listLayout.header + 3 * listLayout.rowPitch + listLayout.pad == listLayout.cardHeight)
			end
		end
	end)

	t.test("supplier order column", function()
		for _, spec in ipairs({
			{ UiTheme.metrics(1920, 1022), 380, 816 },
			{ UiTheme.metrics(844, 390), 200, 296 },
		}) do
			local m, OW, OH = spec[1], spec[2], spec[3]
			local layout = UiTheme.supplierOrderLayout(m, OW, OH)
			local boxes = { layout.title, layout.lines, layout.count, layout.clear, layout.total, layout.placeOrder }
			if layout.recentTitle then
				table.insert(boxes, layout.recentTitle)
			end
			for _, b in ipairs(layout.recent) do
				table.insert(boxes, b)
			end
			for index, b in ipairs(boxes) do
				expect.truthy(UiTheme.inside(b, OW, OH))
				for other = index + 1, #boxes do
					expect.falsy(UiTheme.overlaps(b, boxes[other]))
				end
			end
			for _, b in ipairs({ layout.clear, layout.placeOrder }) do
				expect.truthy(b.w >= UiTheme.MinTouch)
				expect.truthy(b.h >= UiTheme.MinTouch)
			end
			expect.truthy(layout.lines.h > 0)
		end
	end)

	-- CM2-UICLIP: the ClipInset constants and helpers.
	t.test("clip inset covers every stroke and hover growth", function()
		local style = UiTheme.Style
		local widest = math.max(style.StrokeControl, style.StrokeSelected, style.StrokeCard)
		expect.truthy(UiTheme.ClipInset >= widest + UiTheme.Motion.hoverGrowMax + 2)
		expect.equal(UiTheme.ClipInset, 8)
	end)

	t.test("clipPadding and clipBox", function()
		local sides = UiTheme.clipPadding(6)
		expect.equal(sides.left, 8)
		expect.equal(sides.right, 14)
		expect.equal(sides.top, 8)
		expect.equal(sides.bottom, 8)
		local box = UiTheme.clipBox({ x = 0, y = 52, w = 168, h = 564 })
		expect.equal(box.x, -8)
		expect.equal(box.y, 44)
		expect.equal(box.w, 184)
		expect.equal(box.h, 580)
	end)

	t.test("Lot Manager layouts fit the clip-padded page", function()
		local sizes = {}
		for _, size in ipairs(MATRIX) do
			table.insert(sizes, { size.w, size.h })
		end
		for _, size in ipairs(PHONES) do
			table.insert(sizes, size)
		end
		for _, size in ipairs(sizes) do
			local m = UiTheme.metrics(size[1], size[2])
			local manager = UiTheme.hudLayout(m, 0).manager
			local body = UiTheme.managerLayout(m, manager).body
			local w = body.w - 2 * UiTheme.ClipInset - 6
			if m.compact then
				expect.truthy(324 <= w)
			end
		end
	end)

	t.test("tab bar clip box stays in the manager", function()
		for _, size in ipairs(MATRIX) do
			local m = UiTheme.metrics(size.w, size.h)
			local manager = UiTheme.hudLayout(m, 4).manager
			local inner = UiTheme.managerLayout(m, manager)
			local clip = UiTheme.clipBox(inner.tabBar)
			if m.compact then
				for _, tab in ipairs(inner.tabs) do
					expect.truthy(tab.w <= inner.tabBar.w - (if inner.tabScrolls then 4 else 0))
				end
			else
				local cw = manager.w - 2 * inner.padding
				local ch = manager.h - 2 * inner.padding
				local room =
					{ x = -inner.padding, y = -inner.padding, w = cw + 2 * inner.padding, h = ch + 2 * inner.padding }
				expect.truthy(UiTheme.contains(room, clip, 0))
				expect.truthy(clip.x + clip.w <= inner.body.x)
			end
		end
	end)

	-- 22a3b: every dialog fits 70 % x 80 % of the safe area on phones.
	t.test("phone dialogs fit 70 % x 80 % of the safe area (22a3b)", function()
		for _, size in ipairs(PHONES) do
			local m = UiTheme.metrics(size[1], size[2])
			for name, spec in pairs(UiTheme.Dialogs) do
				local d = UiTheme.dialogLayout(m, spec)
				expect.truthy(d.frame.w <= math.floor(0.7 * size[1]))
				expect.truthy(d.frame.h <= math.floor(0.8 * size[2]))
				expect.truthy(UiTheme.inside(d.frame, size[1], size[2]))
				local list, footer = d.list, d.footer
				if list and footer then
					expect.truthy(list.h >= spec.minList)
					expect.truthy(UiTheme.inside(list, d.innerWidth, d.innerHeight))
					expect.truthy(UiTheme.inside(footer, d.innerWidth, d.innerHeight))
					expect.falsy(UiTheme.overlaps(list, footer))
					expect.truthy(footer.w >= 200)
					expect.equal(footer.h, spec.compactFooterHeight or spec.footerHeight)
					if spec.compactTop then
						expect.truthy(footer.y >= spec.compactTop + 8)
					end
					local header = d.rightHeader
					if header and not spec.compactHeaderInFooter then
						expect.truthy(header.y + 44 + 8 <= footer.y)
					end
					if name == "Picker" then
						expect.equal(footer.h, 200)
						expect.truthy(math.floor(0.25 * footer.w) - 6 >= 44)
					elseif name == "Team" then
						expect.truthy(0.5 * footer.w - 4 >= 44)
					end
				end
				if name == "DeleteConfirm" then
					expect.truthy(d.innerHeight >= 194)
				end
			end
			if size[1] == 780 and size[2] == 281 then
				local frame = UiTheme.dialogLayout(m, UiTheme.Dialogs.Picker).frame
				expect.equal(frame.w, 546)
				expect.equal(frame.h, 224)
			end
		end
	end)

	-- 22a3b: the compact Finder footer and the compact delete confirm row fit their areas.
	t.test("compact Finder footer and delete row fit (22a3b)", function()
		local function check(
			boxes: { [string]: any },
			w: number,
			h: number,
			minY: number,
			exclusive: { [string]: string }
		)
			local keys = {}
			for key in pairs(boxes) do
				table.insert(keys, key)
			end
			table.sort(keys)
			for _, key in ipairs(keys) do
				local b = boxes[key]
				expect.truthy(UiTheme.inside(b, w, h))
				expect.truthy(b.h >= 44 and b.h <= 52)
				expect.truthy(b.w >= 44)
				expect.truthy(b.y >= minY)
			end
			for first = 1, #keys do
				for second = first + 1, #keys do
					local a, b = keys[first], keys[second]
					if exclusive[a .. "/" .. b] == nil then
						expect.falsy(UiTheme.overlaps(boxes[a], boxes[b]))
					end
				end
			end
		end
		for _, size in ipairs(PHONES) do
			local m = UiTheme.metrics(size[1], size[2])
			local finder = UiTheme.dialogLayout(m, UiTheme.Dialogs.Finder)
			expect.truthy(finder.footer ~= nil)
			local footer = finder.footer :: UiTheme.Box
			local exclusive = { ["OwnListing/StartHint"] = "x", ["StartListing/StopListing"] = "x" }
			check(UiTheme.finderFooterCompact(footer.w), footer.w, 148, 0, exclusive)
			local confirm = UiTheme.dialogLayout(m, UiTheme.Dialogs.DeleteConfirm)
			check(UiTheme.deleteConfirmRow(confirm.innerWidth), confirm.innerWidth, 194, 146, {})
		end
	end)

	-- CM2-43: text and background colour pairs the UI uses meet WCAG contrast (AA body 4.5, large
	-- or placeholder text 3.0), and the text sizes stay readable on a phone.
	t.test("text colour pairs meet WCAG contrast", function()
		local function linear(channel: number): number
			local value = channel / 255
			return if value <= 0.03928 then value / 12.92 else ((value + 0.055) / 1.055) ^ 2.4
		end
		local function luminance(rgb: { number }): number
			return 0.2126 * linear(rgb[1]) + 0.7152 * linear(rgb[2]) + 0.0722 * linear(rgb[3])
		end
		-- scale multiplies both colours: the kit gradient tints fill and text alike (worst case at the bottom).
		local function ratio(foreground: string, background: string, scale: number?): number
			local k = scale or 1
			local a = luminance(UiTheme.Colors[foreground]) * k
			local b = luminance(UiTheme.Colors[background]) * k
			return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
		end
		local pairs4_5 = {
			{ "DarkText", "Panel" },
			{ "DarkText", "Row" },
			{ "DarkText", "ListWell" },
			{ "DarkText", "Sand" },
			{ "DarkText", "Selected" },
			{ "DarkText", "SandHover" },
			{ "DarkText", "Disabled" },
			{ "DarkText", "Cream" },
			{ "DarkText", "Toast" },
		}
		for _, pair in ipairs(pairs4_5) do
			expect.truthy(ratio(pair[1], pair[2]) >= 7)
		end
		-- CM2-VIBE4c: Muted body text, DarkText 7:1 and GoldText on the cards it sits on.
		for _, background in ipairs({ "Panel", "Cream", "ListWell", "Sand", "Selected", "Disabled" }) do
			expect.truthy(ratio("DarkText", background) >= 7)
			expect.truthy(ratio("Muted", background) >= 4.5)
		end
		for _, background in ipairs({ "Panel", "Selected" }) do
			expect.truthy(ratio("GoldText", background) >= 4.5)
		end
		-- Light text on the skin fills is outlined (TextStroke), so those pairs are checked in their own test.
		expect.truthy(ratio("Placeholder", "Cream") >= 3.0)
		-- CM2-VIBE4a: the caramel accent is never a text fill but must read against a card (non-text 3.0).
		expect.truthy(ratio("Gold", "Panel") >= 3.0)
		expect.truthy(UiTheme.TextSize.Small >= 13)
		expect.truthy(UiTheme.TextSize.Body >= UiTheme.TextSize.Small)
	end)

	-- CM2-VIBE4c: light text sits on an outlined fill: the text must read against the fill (3:1, large text)
	-- and its dark outline against the text (7:1).
	t.test("outlined light text", function()
		local function linear(channel: number): number
			local value = channel / 255
			return if value <= 0.03928 then value / 12.92 else ((value + 0.055) / 1.055) ^ 2.4
		end
		local function luminance(rgb: { number }): number
			return 0.2126 * linear(rgb[1]) + 0.7152 * linear(rgb[2]) + 0.0722 * linear(rgb[3])
		end
		local function ratio(foreground: string, background: string): number
			local a = luminance(UiTheme.Colors[foreground])
			local b = luminance(UiTheme.Colors[background])
			return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
		end
		local checked = 0
		for fill in pairs(UiStyle.LightTextFills) do
			expect.truthy(UiStyle.outlined(fill))
			expect.truthy(ratio("Cream", fill) >= 3)
			expect.truthy(ratio("Cream", "TextStroke") >= 7)
			checked += 1
		end
		expect.equal(checked, 4)
	end)

	-- CM2-VIBE4d: festive window chrome (frame, snow cap, garland) and image icons.
	t.test("festive outsets fit the window padding", function()
		local f = UiTheme.Festive
		expect.truthy(f.outsetCompact + f.ring * UiTheme.Skin.compactDecor <= 10)
		expect.truthy(f.ring - f.outset <= 6)
		expect.equal(UiTheme.festiveOutset(UiTheme.metrics(667, 317)), f.outsetCompact)
		expect.equal(UiTheme.festiveOutset(UiTheme.metrics(1920, 1022)), f.outset)
	end)

	-- CM2-UIOPEN: the Studio hook's tab name parsing.
	t.test("lotManagerTabId parses the hook's tab name", function()
		expect.equal(UiTheme.lotManagerTabId(nil), "Supplier")
		expect.equal(UiTheme.lotManagerTabId(""), "Supplier")
		expect.equal(UiTheme.lotManagerTabId("pricing"), "Pricing")
		expect.equal(UiTheme.lotManagerTabId("LAND"), "Land")
		expect.equal(UiTheme.lotManagerTabId("Catalog"), "Catalog")
		expect.equal(UiTheme.lotManagerTabId(5), nil)
	end)

	t.test("Lot Manager tabs have icons", function()
		local UiAssets = require(Shared:WaitForChild("UiAssets"))
		for _, tab in ipairs(UiTheme.LotManagerTabs) do
			expect.truthy(tab.icon ~= nil)
			expect.truthy(UiAssets.Pieces[select(2, UiTheme.iconPieces(tab.icon))] ~= nil)
		end
	end)

	-- CM2-UIREF-ICONS: art piece and tinted fallback per icon name.
	t.test("iconPieces", function()
		local UiAssets = require(Shared:WaitForChild("UiAssets"))
		local art, tinted = UiTheme.iconPieces("shop")
		expect.equal(art, "art_tile_shop")
		expect.equal(tinted, "icon_shop")
		art, tinted = UiTheme.iconPieces("layout")
		expect.equal(art, "art_tile_layout")
		expect.equal(tinted, "icon_row")
		art, tinted = UiTheme.iconPieces("decorate")
		expect.equal(art, "art_tile_decorate")
		expect.equal(tinted, "icon_decor")
		expect.equal(UiTheme.ArtIcons.decor, nil)
		art, tinted = UiTheme.iconPieces("emblem")
		expect.equal(art, "art_emblem_save")
		expect.equal(tinted, "icon_tree")
		art, tinted = UiTheme.iconPieces("close")
		expect.equal(art, nil)
		expect.equal(tinted, "icon_close")
		art, tinted = UiTheme.iconPieces("barn")
		expect.equal(art, "art_barn")
		expect.equal(tinted, "icon_lotmanager")
		art, tinted = UiTheme.iconPieces("statusno")
		expect.equal(art, "art_status_no")
		expect.equal(tinted, "icon_close")
		art, tinted = UiTheme.iconPieces("hot")
		expect.equal(art, "art_icon_hot")
		expect.equal(tinted, "icon_chevronleft")
		art, tinted = UiTheme.iconPieces("team3")
		expect.equal(art, "art_team_3")
		expect.equal(tinted, "icon_team3")
		expect.equal(UiAssets.Pieces.icon_team3, nil)
		for name, key in pairs(UiTheme.IconFallback) do
			expect.truthy(UiAssets.Pieces["icon_" .. key] ~= nil, name)
		end
	end)

	-- CM2-UIREF-ICONS2: the claim icon of a quest row.
	t.test("questStatusIcon", function()
		expect.equal(UiTheme.questStatusIcon(true, true, true), "statusdone")
		expect.equal(UiTheme.questStatusIcon(false, true, true), "statuslocked")
		expect.equal(UiTheme.questStatusIcon(false, false, true), "place")
		expect.equal(UiTheme.questStatusIcon(false, false, false), "statusopen")
	end)

	-- CM2-UIREF-ICONS2: species, team size and close art maps.
	t.test("batch 2 icon maps", function()
		local GameConfig = require(Shared:WaitForChild("GameConfig"))
		local count = 0
		for _, speciesId in ipairs(GameConfig.unlockedSpecies(1)) do
			local icon = UiTheme.SpeciesIcons[speciesId]
			expect.truthy(icon, speciesId)
			expect.truthy(UiTheme.ArtIcons[icon], speciesId)
			count += 1
		end
		expect.equal(count, 4)
		for key in pairs(UiTheme.SpeciesIcons) do
			expect.truthy(table.find(GameConfig.SpeciesOrder, key), key)
		end
		for size, icon in pairs(UiTheme.TeamSizeIcons) do
			expect.truthy(UiTheme.ArtIcons[icon], size)
		end
		local artValues = {}
		for _, art in pairs(UiTheme.ArtSkins) do
			artValues[art] = true
		end
		for art in pairs(UiTheme.CloseArt) do
			expect.truthy(artValues[art], art)
		end
	end)

	-- CM2-TREEICONS: every species shows its own picture (the tree glyph until it is ready).
	t.test("CM2-TREEICONS every species has a picture", function()
		local GameConfig = require(Shared:WaitForChild("GameConfig"))
		local MarketGoods = require(Shared:WaitForChild("MarketGoods"))
		local UiAssets = require(Shared:WaitForChild("UiAssets"))
		local seen = {}
		local distinct = 0
		for _, speciesId in ipairs(GameConfig.SpeciesOrder) do
			local icon = UiTheme.SpeciesIcons[speciesId]
			expect.truthy(icon, speciesId)
			expect.truthy(UiTheme.ArtIcons[icon] or UiTheme.PendingArt[icon], speciesId)
			expect.equal(UiTheme.IconFallback[icon], "tree", speciesId)
			if icon == "treespruce" then
				expect.equal(speciesId, "BlueSpruce")
			end
			if not seen[icon] then
				seen[icon] = true
				distinct += 1
			end
		end
		expect.equal(#GameConfig.SpeciesOrder, 21)
		expect.equal(distinct, 21)
		local pending = {
			treebalsam = "art_tree_balsam",
			treenorway = "art_tree_norway",
			treewhitepine = "art_tree_whitepine",
			treeconcolor = "art_tree_concolor",
			treeserbian = "art_tree_serbian",
			treenordmann = "art_tree_nordmann",
			treekorean = "art_tree_korean",
			treespanish = "art_tree_spanish",
			treegolden = "art_tree_golden",
			treecypress = "art_tree_cypress",
			treecedar = "art_tree_cedar",
			treegiantnoble = "art_tree_giantnoble",
			treefrostcrown = "art_product_TreeFrostcrown",
			treehollyberry = "art_product_TreeHollyberry",
			treecandlelight = "art_product_EventTreeCandlelight",
			treestarlight = "art_product_EventTreeStarlight",
			treesnowberry = "art_product_EventTreeSnowberry",
		}
		for icon, key in pairs(pending) do
			expect.equal(UiTheme.PendingArt[icon], key, icon)
		end
		for _, key in ipairs({
			"art_product_TreeFrostcrown",
			"art_product_TreeHollyberry",
			"art_product_EventTreeCandlelight",
			"art_product_EventTreeStarlight",
			"art_product_EventTreeSnowberry",
		}) do
			local piece = UiAssets.Pieces[key]
			expect.truthy(piece, key)
			expect.truthy(piece.id ~= 0, key)
		end
		expect.equal(MarketGoods.icon("BalsamFir"), "treebalsam")
		expect.equal(MarketGoods.icon("FrostcrownFir"), "treefrostcrown")
	end)

	-- CM2-UIREF-ICONS3: staff role, pricing sentiment and Advent door icon maps.
	t.test("batch 3 icon maps", function()
		local GameConfig = require(Shared:WaitForChild("GameConfig"))
		local PricingView = require(Shared:WaitForChild("PricingView"))
		local UiAssets = require(Shared:WaitForChild("UiAssets"))
		local staffCount = 0
		for _, role in ipairs(GameConfig.Staff.Roles) do
			expect.truthy(UiTheme.StaffIcons[role], role)
			expect.truthy(UiTheme.ArtIcons[UiTheme.StaffIcons[role]], role)
			staffCount += 1
		end
		expect.equal(staffCount, 7) -- CM2-NET3, CM2-STAFF2, CM2-G9d-b
		for key in pairs(UiTheme.StaffIcons) do
			expect.truthy(table.find(GameConfig.Staff.Roles, key), key)
		end
		local moodCount = 0
		for key in pairs(PricingView.SENTIMENT_KEYS) do
			expect.truthy(UiTheme.SentimentIcons[key], key)
			expect.truthy(UiTheme.ArtIcons[UiTheme.SentimentIcons[key]], key)
			moodCount += 1
		end
		expect.equal(moodCount, 4)
		for key in pairs(UiTheme.SentimentIcons) do
			expect.truthy(PricingView.SENTIMENT_KEYS[key], key)
		end
		expect.equal(UiTheme.AdventIcons.door, "adventdoor")
		expect.equal(UiTheme.AdventIcons.special, "adventspecial")
		expect.truthy(UiTheme.ArtIcons[UiTheme.AdventIcons.door])
		expect.truthy(UiTheme.ArtIcons[UiTheme.AdventIcons.special])
		local art, tinted = UiTheme.iconPieces("staffcashier")
		expect.equal(art, "art_staff_cashier")
		expect.equal(tinted, "icon_employees")
		art, tinted = UiTheme.iconPieces("moodfair")
		expect.equal(art, "art_mood_fair")
		expect.equal(tinted, "icon_moodfair")
		expect.equal(UiAssets.Pieces.icon_moodfair, nil)
		expect.equal(UiTheme.Icon.corner, 16)
		expect.equal(UiTheme.Icon.cornerInset, 2)
	end)

	-- CM2-EVENTART: the event header icon and the pack pictures follow the ready art.
	t.test("event art maps (CM2-EVENTART)", function()
		local all = function(_piece: string): boolean
			return true
		end
		local tileOnly = function(piece: string): boolean
			return piece == "art_tile_event"
		end
		local none = function(_piece: string): boolean
			return false
		end
		local expected = {
			Advent1 = { "eventadvent1", "art_event_candlelight" },
			Advent2 = { "eventadvent2", "art_event_frost" },
			Advent3 = { "eventadvent3", "art_event_fair" },
			Advent4 = { "eventadvent4", "art_event_christmaseve" },
		}
		for id, pair in pairs(expected) do
			expect.equal(UiTheme.eventHeaderIcon(id, all), pair[1])
			expect.equal(UiTheme.ArtIcons[pair[1]], pair[2])
			expect.equal(UiTheme.IconFallback[pair[1]], "event")
			expect.equal(UiTheme.eventHeaderIcon(id, tileOnly), "tileevent")
			expect.equal(UiTheme.eventHeaderIcon(id, none), "event")
		end
		-- An unknown id, nil and a number never pick an event picture (no ipairs: nil would end the list).
		local strays: { any } = { "Advent9", false, 5 }
		strays[2] = nil
		for index = 1, 3 do
			local name = UiTheme.eventHeaderIcon(strays[index], all)
			expect.equal(string.sub(name, 1, 11) == "eventadvent", false)
			expect.equal(name, "tileevent")
		end
		expect.equal(UiTheme.eventHeaderIcon(nil, none), "event")
		local packs = {
			CandlelightPack = "art_event_candlelight",
			FrostPack = "art_event_frost",
			FairPack = "art_event_fair",
			ChristmasEvePack = "art_event_christmaseve",
		}
		for itemKey, art in pairs(packs) do
			expect.equal(UiTheme.eventPackArt(itemKey, all), art)
			expect.equal(UiTheme.eventPackArt(itemKey, none), nil)
		end
		expect.equal(UiTheme.eventPackArt("CashBundle", all), nil)
		expect.equal(UiTheme.eventPackArt(nil, all), nil)
		expect.equal(UiTheme.CommunityArt, "art_community_boost")
		expect.equal(UiTheme.VipToastArt, "art_vip_guest")
	end)

	-- CM2-PLACEICONS: the placement bar's icon names, their art and their tinted fallbacks.
	t.test("placement bar icon maps (CM2-PLACEICONS)", function()
		local UiAssets = require(Shared:WaitForChild("UiAssets"))
		local expected = {
			Rotate = "barrotate",
			Row = "barrow",
			Store = "barreturn",
			Place = "barplace",
			GapDown = "bargapless",
			GapUp = "bargapmore",
			Done = "bardone",
		}
		local count = 0
		for id, name in pairs(UiTheme.StockingIcons) do
			expect.equal(expected[id], name, id)
			expect.truthy(UiTheme.ArtIcons[name], name)
			expect.truthy(UiAssets.Pieces[UiTheme.ArtIcons[name]], name)
			count += 1
		end
		expect.equal(count, 7)
		local fallbacks = {
			barrotate = "icon_rotate",
			barrow = "icon_row",
			barreturn = "icon_returnbay",
			barplace = "icon_place",
			bargapless = "icon_minus",
			bargapmore = "icon_plus",
			bardone = "icon_close",
		}
		local fallbackCount = 0
		for name, piece in pairs(fallbacks) do
			local _, tinted = UiTheme.iconPieces(name)
			expect.equal(tinted, piece, name)
			expect.truthy(UiAssets.Pieces[piece], piece)
			fallbackCount += 1
		end
		expect.equal(fallbackCount, 7)
		expect.equal(UiTheme.ArtIcons.bardone, "art_status_done")
	end)

	t.test("iconShown falls back (CM2-PLACEICONS)", function()
		local function all(_piece: string): boolean
			return true
		end
		local function none(_piece: string): boolean
			return false
		end
		local function onlyTinted(piece: string): boolean
			return piece == "icon_rotate"
		end
		local piece, isArt = UiTheme.iconShown("barrotate", all)
		expect.equal(piece, "art_btn_rotate")
		expect.equal(isArt, true)
		piece, isArt = UiTheme.iconShown("barrotate", onlyTinted)
		expect.equal(piece, "icon_rotate")
		expect.equal(isArt, false)
		piece, isArt = UiTheme.iconShown("barrotate", none)
		expect.equal(piece, nil)
		expect.equal(isArt, false)
		piece, isArt = UiTheme.iconShown("close", all)
		expect.equal(piece, "icon_close")
		expect.equal(isArt, false)
	end)

	-- CM2-UIREF-ICONSb: art skin piece and v2 piece per skin name.
	t.test("skinPieces", function()
		local art, v2 = UiTheme.skinPieces("btn_primary")
		expect.equal(art, "art_btn_gold")
		expect.equal(v2, "btn_primary")
		art, v2 = UiTheme.skinPieces("plaque")
		expect.equal(art, "art_title_plaque")
		expect.equal(v2, "plaque")
		art, v2 = UiTheme.skinPieces("btn_disabled")
		expect.equal(art, nil)
		expect.equal(v2, "btn_disabled")
		art, v2 = UiTheme.skinPieces("btn_close_corner")
		expect.equal(art, "art_btn_x")
		expect.equal(v2, "btn_close_square")
		art, v2 = UiTheme.skinPieces("btn_close_square")
		expect.equal(art, "art_btn_close")
		expect.equal(v2, "btn_close")
		art, v2 = UiTheme.skinPieces("btn_close")
		expect.equal(art, "art_btn_red")
		expect.equal(v2, "btn_close")
		art, v2 = UiTheme.skinPieces("btn_owned") -- CM2-OWNEDART
		expect.equal(art, "art_btn_owned")
		expect.equal(v2, "btn_owned")
	end)

	t.test("icon sizes fit a 44 px control", function()
		local icon = UiTheme.Icon
		expect.truthy(icon.top + 6 + 16 <= UiTheme.MinTouch)
		expect.truthy(icon.pad + icon.left + icon.gap <= 40)
		expect.truthy(icon.padCompact + icon.leftCompact + icon.gapCompact <= 40)
	end)

	-- Amendment 2026-11-28: the title plaque straddles the top edge and the Close sits on the corner.
	local function windowFrames(m)
		local frames = { { name = "manager", box = UiTheme.hudLayout(m, 0).manager } }
		for name, spec in pairs(UiTheme.Dialogs) do
			table.insert(frames, { name = name, box = UiTheme.dialogLayout(m, spec).frame })
		end
		return frames
	end

	t.test("corner close stays on screen", function()
		local f = UiTheme.Festive
		for _, size in ipairs(MATRIX) do
			if not size.compact then
				local m = UiTheme.metrics(size.w, size.h)
				for _, entry in ipairs(windowFrames(m)) do
					local b = entry.box
					local square = {
						x = b.x + b.w + f.closeOut - f.closeSize,
						y = b.y - f.closeOut,
						w = f.closeSize,
						h = f.closeSize,
					}
					expect.truthy(UiTheme.inside(square, m.width, m.height))
				end
			end
		end
	end)

	-- CM2-VIBE4e fixes from VIBE4d.
	t.test("desktop footers drop the Close strip", function()
		local m = UiTheme.metrics(1920, 1022)
		local shop = UiTheme.dialogLayout(m, UiTheme.Dialogs.Shop)
		expect.truthy(shop.footer ~= nil and shop.list ~= nil)
		expect.equal(shop.footer.h, 0)
		expect.equal(shop.list.y + shop.list.h, shop.innerHeight)
		local finder = UiTheme.dialogLayout(m, UiTheme.Dialogs.Finder)
		expect.truthy(finder.footer ~= nil)
		expect.equal(finder.footer.h, 148)
		-- Phones drop it too (CM2-POLISH).
		local phone = UiTheme.dialogLayout(UiTheme.metrics(667, 317), UiTheme.Dialogs.Shop)
		expect.truthy(phone.footer ~= nil and phone.list ~= nil)
		expect.equal(phone.footer.h, 0)
		expect.equal(phone.list.w, phone.innerWidth)
	end)

	-- CM2-POLISH (a): on phones the Shop list takes the full inner width; the corner X sits clear of it.
	t.test("phone Shop list takes the full width (CM2-POLISH)", function()
		for _, size in ipairs(PHONES) do
			local w, h = size[1], size[2]
			local d = UiTheme.dialogLayout(UiTheme.metrics(w, h), UiTheme.Dialogs.Shop)
			local list, footer = d.list, d.footer
			expect.truthy(list ~= nil and footer ~= nil)
			if list and footer then
				expect.equal(list.x, 0)
				expect.equal(list.w, d.innerWidth)
				expect.equal(list.y, 92)
				expect.equal(list.y + list.h, d.innerHeight)
				expect.equal(footer.h, 0)
				expect.equal(d.rightHeader, nil)
				local c = UiTheme.cornerCloseBox(d.frame.w, 12, 12)
				local corner = { x = d.frame.x + 12 + c.x, y = d.frame.y + 12 + c.y, w = 44, h = 44 }
				local screenList = { x = d.frame.x + 12, y = d.frame.y + 12 + 92, w = list.w, h = list.h }
				expect.truthy(UiTheme.inside(corner, w, h))
				expect.falsy(UiTheme.overlaps(corner, screenList))
			end
		end
	end)

	-- CM2-POLISH A2 (F4): on phones, with the computer menu open, the tutorial bar sits at the bottom, clear of the
	-- menu's tiles.
	t.test("phone tutorial bar below the computer tiles (CM2-POLISH A2)", function()
		local pad = UiTheme.ComputerMenu.compact.pad
		for _, size in ipairs(PHONES) do
			local m = UiTheme.metrics(size[1], size[2])
			expect.truthy(m.compact)
			local b = UiTheme.tutorialBarLayout(m, false, true).frame
			expect.equal(b.y + b.h, m.height - m.margin)
			for n = 2, 4 do
				local menu = UiTheme.computerMenuLayout(m, n)
				for index, tile in ipairs(menu.tiles) do
					local screenTile =
						{ x = menu.panel.x + pad + tile.x, y = menu.panel.y + pad + tile.y, w = tile.w, h = tile.h }
					if UiTheme.overlaps(b, screenTile) then
						error(string.format("%dx%d count %d tile %d under the bar", size[1], size[2], n, index))
					end
				end
			end
		end
	end)

	t.test("plaque clears header rows and the plot picker", function()
		local f = UiTheme.Festive
		expect.truthy(f.plaqueHeight / 2 - f.plaqueOverhang + f.plaqueClear >= 0)
		expect.truthy(f.plaqueHeight / 2 - 12 + 2 <= f.plaqueClear)
		for _, size in ipairs(MATRIX) do
			if not size.compact then
				local m = UiTheme.metrics(size.w, size.h)
				local layout = UiTheme.plotPickerLayout(m)
				expect.truthy(layout.confirm.y + layout.confirm.h <= layout.panel.y - f.plaqueOverhang)
				local plaque = {
					x = math.floor((m.width - f.plaqueMaxWidth) / 2),
					y = layout.panel.y - f.plaqueOverhang,
					w = f.plaqueMaxWidth,
					h = f.plaqueHeight,
				}
				local hudLayout = UiTheme.hudLayout(m, 0)
				expect.truthy(UiTheme.inside(plaque, m.width, m.height))
				expect.falsy(UiTheme.overlaps(plaque, hudLayout.hud))
				expect.falsy(UiTheme.overlaps(plaque, hudLayout.toast))
			end
		end
	end)

	-- CM2-VIBE4e: HUD status sign.
	t.test("clock text", function()
		expect.equal(UiTheme.clockText(0), "0:00")
		expect.equal(UiTheme.clockText(14.5), "14:30")
		expect.equal(UiTheme.clockText(23.99), "23:50")
		expect.equal(UiTheme.clockText(24.2), "0:10")
	end)

	t.test("mini cards stay clear", function()
		for _, size in ipairs(MATRIX) do
			local m = UiTheme.metrics(size.w, size.h)
			local boxes = UiTheme.miniCardBoxes(m, 2)
			if size.compact then
				expect.equal(#boxes, 0)
			else
				local layout = UiTheme.hudLayout(m, 9)
				local bar = UiTheme.tutorialBarLayout(m).frame
				for _, card in ipairs(boxes) do
					expect.truthy(UiTheme.inside(card, m.width, m.height))
					expect.falsy(UiTheme.overlaps(card, layout.hud))
					expect.falsy(UiTheme.overlaps(card, layout.toast))
					expect.falsy(UiTheme.overlaps(card, bar))
					expect.falsy(UiTheme.overlaps(card, layout.rail))
				end
			end
		end
		expect.equal(#UiTheme.miniCardBoxes(UiTheme.metrics(1920, 1022), 2), 2)
		expect.equal(#UiTheme.miniCardBoxes(UiTheme.metrics(1920, 1022), 0), 0)
	end)

	-- CM2-OFFERPOP: the rotating offer popup sits under the toast row, clear of rail, sign, toast and cards.
	t.test("offer popup clears the HUD", function()
		local sizes = {}
		for _, size in ipairs(MATRIX) do
			table.insert(sizes, { w = size.w, h = size.h })
		end
		for _, size in ipairs(PHONES) do
			table.insert(sizes, { w = size[1], h = size[2] })
		end
		for _, size in ipairs(sizes) do
			local m = UiTheme.metrics(size.w, size.h)
			local layout = UiTheme.offerPopupLayout(m)
			expect.truthy(layout ~= nil)
			local placed = assert(layout, "offer popup layout")
			local o = UiTheme.festiveOutset(m)
			local frame = placed.frame
			local grown = { x = frame.x - o, y = frame.y - o, w = frame.w + 2 * o, h = frame.h + 2 * o }
			expect.truthy(UiTheme.inside(grown, m.width, m.height))
			local hud = UiTheme.hudLayout(m, 4)
			expect.falsy(UiTheme.overlaps(grown, hud.rail))
			expect.falsy(UiTheme.overlaps(grown, hud.sign))
			expect.falsy(UiTheme.overlaps(grown, hud.toast))
			for _, card in ipairs(UiTheme.miniCardBoxes(m, 3)) do
				expect.falsy(UiTheme.overlaps(grown, card))
			end
			expect.truthy(frame.w >= UiTheme.Festive.garlandMinWidth)
			local pad = UiTheme.OfferPopup.pad
			local content = { x = 0, y = 0, w = frame.w - 2 * pad, h = frame.h - 2 * pad }
			local children = { placed.picture, placed.from, placed.name, placed.price, placed.buy, placed.close }
			for _, child in ipairs(children) do
				expect.truthy(UiTheme.contains(content, child, 0))
			end
			if placed.showDescription then
				expect.truthy(UiTheme.contains(content, placed.description, 0))
			end
			expect.falsy(UiTheme.overlaps(placed.buy, placed.close))
			expect.falsy(UiTheme.overlaps(placed.buy, placed.price))
			expect.falsy(UiTheme.overlaps(placed.buy, placed.name))
			expect.falsy(UiTheme.overlaps(placed.close, placed.price))
			expect.falsy(UiTheme.overlaps(placed.close, placed.name))
			expect.falsy(UiTheme.overlaps(placed.price, placed.name))
			expect.truthy(placed.buy.h >= UiTheme.MinTouch)
			expect.truthy(placed.close.h >= UiTheme.MinTouch)
			expect.equal(placed.showDescription, not m.compact)
		end
		-- CM2-UIHALF: the half-size pill stack no longer reaches over the toast row at 960x542, so the popup
		-- keeps its place under the toast row.
		local tablet = UiTheme.metrics(960, 542)
		local tabletToast = UiTheme.hudLayout(tablet, 4).toast
		expect.equal(
			assert(UiTheme.offerPopupLayout(tablet), "offer popup layout").frame.y,
			tabletToast.y + tabletToast.h + 8 + UiTheme.festiveOutset(tablet)
		)
		expect.equal(UiTheme.offerPopupLayout(UiTheme.metrics(400, 200)), nil)
	end)

	-- CM2-SHOPAPPEAL-a: the offer's bottom row (Not now | price | Buy) and the Get cash button.
	t.test("offer bottom row and Get cash", function()
		local sizes = {}
		for _, size in ipairs(MATRIX) do
			table.insert(sizes, { w = size.w, h = size.h })
		end
		for _, size in ipairs(PHONES) do
			table.insert(sizes, { w = size[1], h = size[2] })
		end
		for _, size in ipairs(sizes) do
			local m = UiTheme.metrics(size.w, size.h)
			local placed = assert(UiTheme.offerPopupLayout(m), "offer popup layout")
			local pad = UiTheme.OfferPopup.pad
			local content = { x = 0, y = 0, w = placed.frame.w - 2 * pad, h = placed.frame.h - 2 * pad }
			local row = { placed.notNow, placed.price, placed.buy }
			for index, item in ipairs(row) do
				expect.truthy(UiTheme.contains(content, item, 0))
				expect.truthy(item.h >= UiTheme.MinTouch)
				expect.truthy(item.w > 0)
				for other = index + 1, #row do
					expect.falsy(UiTheme.overlaps(item, row[other]))
				end
				expect.falsy(UiTheme.overlaps(item, placed.close))
				expect.falsy(UiTheme.overlaps(item, placed.name))
			end
			expect.equal(
				placed.notNow.w,
				if m.compact then UiTheme.OfferPopup.compactNotNowWidth else UiTheme.OfferPopup.notNowWidth
			)
			local box = UiTheme.getCashBox(m)
			expect.truthy(box ~= nil)
			local cash = assert(box, "get cash box")
			expect.equal(cash.w, 140)
			expect.equal(cash.h, 44)
			expect.truthy(UiTheme.inside(cash, m.width, m.height))
			local toast = UiTheme.hudLayout(m, 0).toast
			expect.equal(cash.y, toast.y + toast.h + 4)
			local hud = UiTheme.hudLayout(m, 4)
			expect.falsy(UiTheme.overlaps(cash, hud.rail))
			expect.falsy(UiTheme.overlaps(cash, hud.sign))
			for _, card in ipairs(UiTheme.miniCardBoxes(m, 3)) do
				expect.falsy(UiTheme.overlaps(cash, card))
			end
		end
		expect.equal(UiTheme.getCashBox(UiTheme.metrics(200, 60)), nil)
	end)

	-- CM2-RC10-FIX4: Get cash hides over any window but the Lot Manager, where it docks in the header left of
	-- the cash pill, clear of every Lot Manager control.
	t.test("Get cash docks in the Lot Manager header (CM2-RC10-FIX4)", function()
		local sizes = {}
		for _, size in ipairs(MATRIX) do
			table.insert(sizes, { w = size.w, h = size.h })
		end
		table.insert(sizes, { w = 1919, h = 1080 })
		table.insert(sizes, { w = 666, h = 374 })
		local function shifted(manager, b)
			return { x = manager.x + b.x, y = manager.y + b.y, w = b.w, h = b.h }
		end
		for _, size in ipairs(sizes) do
			local m = UiTheme.metrics(size.w, size.h)
			expect.equal(UiTheme.getCashBox(m, "Decor"), nil)
			expect.equal(UiTheme.getCashBox(m, "Shop"), nil)
			expect.equal(UiTheme.getCashBox(m, "Base"), nil)
			local old = UiTheme.getCashBox(m)
			local plain = UiTheme.getCashBox(m, nil)
			expect.equal(plain == nil, old == nil)
			if old ~= nil and plain ~= nil then
				expect.equal(plain.x, old.x)
				expect.equal(plain.y, old.y)
				expect.equal(plain.w, old.w)
				expect.equal(plain.h, old.h)
			end
			local manager = UiTheme.hudLayout(m, 0).manager
			local L = UiTheme.managerLayout(m, manager)
			local docked = UiTheme.getCashBox(m, "LotManager")
			if L.company == nil or (L.company :: any).w < 140 then
				expect.equal(docked, nil)
			end
			if size.w == 1919 or size.w == 666 then
				expect.truthy(docked ~= nil)
			end
			if docked ~= nil then
				expect.equal(docked.w, 140)
				expect.equal(docked.h, 44)
				expect.truthy(UiTheme.inside(docked, m.width, m.height))
				expect.equal(docked.y, manager.y + L.padding)
				local content = { x = manager.x + L.padding, y = manager.y + L.padding }
				expect.falsy(UiTheme.overlaps(docked, shifted(content, L.close)))
				expect.falsy(UiTheme.overlaps(docked, shifted(content, L.cash)))
				expect.falsy(UiTheme.overlaps(docked, shifted(content, L.title)))
				-- Tab tiles are relative to the tab bar.
				local tabBar = shifted(content, L.tabBar)
				for _, tab in ipairs(L.tabs) do
					expect.falsy(UiTheme.overlaps(docked, shifted(tabBar, tab)))
				end
				expect.falsy(UiTheme.overlaps(docked, shifted(content, L.body)))
			end
		end
	end)

	-- CM2-SHOPAPPEAL-b: the HUD "+" left of the cash pill: a tap area of at least HitMin, on screen, clear of
	-- the toast row and the rail.
	t.test("cash plus: tap area on screen, clear of toast and rail", function()
		type Size = { w: number, h: number, topbar: { rise: number, left: number, right: number }?, pin: boolean? }
		local sizes: { Size } = {}
		for _, size in ipairs(MATRIX) do
			table.insert(sizes, { w = size.w, h = size.h })
		end
		for _, size in ipairs(PHONES) do
			table.insert(sizes, { w = size[1], h = size[2] })
		end
		-- Amendment 3: the real Studio inputs (phone 666x374 = gui 666x295 under a 58 px top bar; desktop).
		table.insert(sizes, { w = 666, h = 295, topbar = { rise = 58, left = 200, right = 666 }, pin = true })
		table.insert(sizes, { w = 1564, h = 672, topbar = { rise = 58, left = 200, right = 1564 } })
		for _, size in ipairs(sizes) do
			local m = UiTheme.metrics(size.w, size.h, size.topbar)
			local p = if m.compact then UiTheme.HudPills.compact else UiTheme.HudPills.regular
			for _, count in ipairs({ 0, 4, 9 }) do
				local layout = UiTheme.hudLayout(m, count)
				local plus = layout.cashPlus
				expect.equal(plus.w, p.cash)
				expect.equal(plus.h, p.cash)
				local hit = absolute(layout.hud, layout.cashPlusHit)
				expect.equal(layout.cashPlusHit.w, math.max(p.cash, UiTheme.HitMin))
				expect.equal(layout.cashPlusHit.h, math.max(p.cash, UiTheme.HitMin))
				local label = string.format("%dx%d rail %d", size.w, size.h, count)
				local face = absolute(layout.hud, plus)
				assert(UiTheme.contains(hit, face, 0), label .. ": face outside the tap area")
				assert(hit.w >= UiTheme.HitMin and hit.h >= UiTheme.HitMin, label .. ": tap area below HitMin")
				assert(
					UiTheme.onScreen({ x = 0, y = 0, w = m.width, h = m.height }, m.topbar, hit, 0),
					label .. ": tap area off screen"
				)
				if size.pin then
					expect.equal(layout.hud.y, -50)
					expect.equal(hit.y, -58)
					expect.equal(plus.y - layout.cashPlusHit.y, 8)
				end
				assert(not UiTheme.overlaps(hit, layout.toast), label .. ": tap area on the toast row")
				assert(not UiTheme.overlaps(hit, layout.rail), label .. ": tap area on the rail")
				assert(not UiTheme.overlaps(face, absolute(layout.hud, layout.pills[1].box)), label .. ": on the pill")
			end
		end
	end)

	-- CM2-SHOPAPPEAL-b: the decor offer's chip sits in the content, clear of the picture, close and bottom row.
	t.test("offer chip: in content, clear of the other boxes", function()
		local sizes = {}
		for _, size in ipairs(MATRIX) do
			table.insert(sizes, { w = size.w, h = size.h })
		end
		for _, size in ipairs(PHONES) do
			table.insert(sizes, { w = size[1], h = size[2] })
		end
		for _, size in ipairs(sizes) do
			local m = UiTheme.metrics(size.w, size.h)
			local placed = assert(UiTheme.offerPopupLayout(m), "offer popup layout")
			local pad = UiTheme.OfferPopup.pad
			local content = { x = 0, y = 0, w = placed.frame.w - 2 * pad, h = placed.frame.h - 2 * pad }
			local chip = placed.chip
			expect.truthy(chip.w > 0 and chip.h > 0)
			expect.truthy(UiTheme.contains(content, chip, 0))
			for _, other in ipairs({ placed.picture, placed.close, placed.price, placed.buy, placed.notNow }) do
				expect.falsy(UiTheme.overlaps(chip, other))
			end
			expect.equal(placed.chipInFrom, placed.description.h < 30)
			if placed.chipInFrom then
				expect.equal(chip, placed.from)
			else
				expect.equal(chip.h, 30)
				expect.falsy(UiTheme.overlaps(chip, placed.name))
				expect.falsy(UiTheme.overlaps(chip, placed.from))
			end
		end
	end)

	-- CM2-COMMBOOST: the community pop-up on the PC frame and the phone.
	t.test("community popup fits", function()
		for _, size in ipairs({ { 1564, 730 }, { 844, 390 }, { 666, 374 } }) do
			local m = UiTheme.metrics(size[1], size[2])
			local placed = assert(UiTheme.communityPopupLayout(m), "community popup layout")
			local o = UiTheme.festiveOutset(m)
			local frame = placed.frame
			local grown = { x = frame.x - o, y = frame.y - o, w = frame.w + 2 * o, h = frame.h + 2 * o }
			expect.truthy(UiTheme.inside(grown, m.width, m.height))
			for _, button in ipairs({ placed.join, placed.claim, placed.close }) do
				expect.truthy(button.h >= 44)
			end
			expect.falsy(UiTheme.overlaps(placed.join, placed.claim))
			expect.falsy(UiTheme.overlaps(placed.join, placed.close))
			expect.falsy(UiTheme.overlaps(placed.claim, placed.close))
			expect.falsy(UiTheme.overlaps(placed.title, placed.close))
			expect.falsy(UiTheme.overlaps(placed.body, placed.join))
			expect.falsy(UiTheme.overlaps(placed.body, placed.claim))
			expect.falsy(UiTheme.overlaps(placed.body, placed.close)) -- CM2-HOTFIX3
			expect.truthy(placed.body.h >= 30)
			expect.truthy(placed.title.w >= 200)
		end
	end)

	-- CM2-EVENTART: the community picture sits left of the body and overlaps nothing; without it nothing moves.
	t.test("community popup with picture (CM2-EVENTART)", function()
		for _, size in ipairs({ { 1564, 730 }, { 844, 390 }, { 666, 374 } }) do
			local m = UiTheme.metrics(size[1], size[2])
			local placed = assert(UiTheme.communityPopupLayout(m, true), "community popup layout")
			local picture = assert(placed.picture, "picture box")
			for _, other in ipairs({ placed.title, placed.body, placed.join, placed.claim, placed.close }) do
				expect.falsy(UiTheme.overlaps(picture, other))
			end
			expect.falsy(UiTheme.overlaps(placed.body, placed.close)) -- CM2-HOTFIX3
			expect.truthy(placed.body.w >= 200)
			expect.truthy(placed.body.h >= 30)
			local plain = assert(UiTheme.communityPopupLayout(m), "plain layout")
			local before = assert(UiTheme.communityPopupLayout(m, false), "layout without picture")
			expect.equal(plain.picture, nil)
			expect.equal(before.picture, nil)
			for _, name in ipairs({ "frame", "close", "title", "body", "join", "claim" }) do
				local a = (plain :: any)[name]
				local b = (before :: any)[name]
				expect.equal(a.x, b.x)
				expect.equal(a.y, b.y)
				expect.equal(a.w, b.w)
				expect.equal(a.h, b.h)
			end
			-- Without the picture the body starts at x 0 and ends 52 px before the right edge (CM2-HOTFIX3).
			local cw = plain.frame.w - 2 * UiTheme.CommunityPopup.pad
			expect.equal(plain.body.x, 0)
			expect.equal(plain.body.w, cw - 52)
		end
	end)

	t.test("snow cap spans the tile", function()
		local box = UiTheme.snowCapBox(44, 0, 0, 2)
		expect.equal(box.x, -46)
		expect.equal(box.y, 0)
		expect.equal(box.w, 48)
		-- Tile width 136 with the cap at the padding origin (44): the cap runs from -2 to 140.
		expect.equal(44 + box.x, -2)
		expect.equal((136 - 44 - 0) + box.w, 140)
		local none = UiTheme.snowCapBox(0, 0, 0, 0)
		expect.equal(none.x, 0)
		expect.equal(none.y, 0)
		expect.equal(none.w, 0)
		local padded = UiTheme.snowCapBox(10, 6, 4, 2)
		expect.equal(padded.x, -12)
		expect.equal(padded.y, -4)
		expect.equal(padded.w, 20)
	end)

	-- CM2-KID2: the computer tray and the sign details are checked on the matrix and two short phones.
	local function traySizes(): { { number } }
		local list: { { number } } = { { 666, 354 }, { 665, 296 } }
		for _, size in ipairs(MATRIX) do
			table.insert(list, { size.w, size.h })
		end
		return list
	end

	t.test("puts the computer buttons on their pages", function()
		local pages = {}
		for name, page in pairs(UiTheme.ComputerPage) do
			table.insert(pages, name .. "=" .. page)
		end
		table.sort(pages)
		local joined = table.concat(pages, ",")
		expect.equal(
			joined,
			"ComputerBackButton=Settings,ComputerSettingsButton=Main,"
				.. "DecorButton=Main," -- CM2-DECO1
				.. "FinderButton=Settings,LotManagerButton=Main,MusicButton=Settings,"
				.. "SavesButton=Settings,TeamButton=Settings"
		)
		expect.falsy(string.find(joined, "ComputerCloseButton=Main", 1, true))
		expect.equal((UiTheme :: any).computerTrayLayout, nil)
	end)

	t.test("places the panel garland", function()
		local sizes: { { number } } = { { 666, 354 } }
		for _, size in ipairs(MATRIX) do
			table.insert(sizes, { size.w, size.h })
		end
		for _, size in ipairs(sizes) do
			local m = UiTheme.metrics(size[1], size[2])
			local panels: { any } = {}
			for n = 1, 4 do
				table.insert(panels, UiTheme.hudLayout(m, n).rail)
			end
			for index, panel in ipairs(panels) do
				local label = string.format("%dx%d panel %d", size[1], size[2], index)
				local garland = UiTheme.panelGarlandBox(panel, m.compact)
				local function check(ok: boolean, what: string)
					if not ok then
						error(label .. " " .. what)
					end
				end
				-- CM2-UIHALF: a half-size phone column of one tile is narrower than the garland's minimum width.
				if not garland then
					check(panel.w < UiTheme.PanelGarland.minWidth, "has no garland")
					continue
				end
				check(garland.x >= 0 and garland.y >= 0, "on screen at the top left")
				check(garland.x + garland.w <= m.width, "on screen at the right")
				check(garland.h == (if m.compact then 10 else 20), "height " .. garland.h)
			end
		end
		expect.equal(UiTheme.panelGarlandBox({ x = 8, y = 8, w = 59, h = 100 }, false), nil)
	end)

	-- CM2-PCMENU: the lot computer menu is a centred window; the tiles reflow and never shrink.
	t.test("computer menu is centred and fits (CM2-PCMENU)", function()
		local sizes: { { number } } = {}
		for _, size in ipairs(traySizes()) do
			table.insert(sizes, size)
		end
		for _, size in ipairs(PHONES) do
			table.insert(sizes, size)
		end
		table.insert(sizes, { 1565, 672 })
		table.insert(sizes, { 1024, 652 })
		table.insert(sizes, { 720, 520 })
		table.insert(sizes, { 844, 390 })
		for _, size in ipairs(sizes) do
			local m = UiTheme.metrics(size[1], size[2])
			local over = if m.compact then 0 else UiTheme.Festive.plaqueOverhang
			for count = 0, 5 do
				local menu = UiTheme.computerMenuLayout(m, count)
				local label = string.format("%dx%d count %d", size[1], size[2], count)
				local function check(ok: boolean, what: string)
					if not ok then
						error(label .. " " .. what)
					end
				end
				check(#menu.tiles == count, "tile count")
				local panel = menu.panel
				local top = panel.y - over
				local bottom = m.height - (panel.y + panel.h)
				local left = panel.x
				local right = m.width - (panel.x + panel.w)
				check(top >= m.margin and bottom >= m.margin, "vertical gaps " .. top .. "/" .. bottom)
				check(left >= m.margin and right >= m.margin, "horizontal gaps " .. left .. "/" .. right)
				check(math.abs(top - bottom) <= 8, "vertical centring " .. top .. "/" .. bottom)
				check(math.abs(left - right) <= 8, "horizontal centring " .. left .. "/" .. right)
				local content = { x = 0, y = 0, w = panel.w - 24, h = panel.h - 24 }
				check(UiTheme.inside(menu.title, content.w, content.h), "title in content")
				if menu.close then
					check(m.compact, "close only on phones")
					check(UiTheme.inside(menu.close, content.w, content.h), "close in content")
					check(not UiTheme.overlaps(menu.close, menu.title), "close over title")
				else
					check(not m.compact, "phones have a close")
				end
				check(menu.tile >= (if m.compact then 88 else 140), "tile size " .. menu.tile)
				check(menu.icon >= 0.55 * menu.tile, "icon size " .. menu.icon)
				check(menu.tile - menu.labelTop - 4 >= menu.text, "label room")
				check(menu.text >= UiTheme.HudTextMin, "text size")
				check(UiTheme.hudTextWidth("Lot Manager", UiTheme.HudTextMin) <= menu.tile - 8, "label width")
				for index, b in ipairs(menu.tiles) do
					check(b.w == menu.tile and b.h == menu.tile, "square tile " .. index)
					check(UiTheme.inside(b, content.w, content.h), "tile in content " .. index)
					check(not UiTheme.overlaps(b, menu.title), "tile over title " .. index)
					if menu.close then
						check(not UiTheme.overlaps(b, menu.close), "tile over close " .. index)
					end
					for other = index + 1, #menu.tiles do
						check(not UiTheme.overlaps(b, menu.tiles[other]), "tiles apart " .. index)
					end
				end
			end
		end
		local desktop = UiTheme.computerMenuLayout(UiTheme.metrics(1920, 1022), 2)
		expect.equal(desktop.tile, 180)
		expect.equal(desktop.panel.w, 428)
	end)

	t.test("computer tile art falls back to the glyph (CM2-PCMENU)", function()
		expect.equal(UiTheme.computerTileArt("LotManagerButton", {}), nil)
		local pieces = { art_tile_lotmanager = { id = 1 } }
		expect.equal(UiTheme.computerTileArt("LotManagerButton", pieces), "art_tile_lotmanager")
		expect.equal(UiTheme.computerTileArt("ComputerSettingsButton", pieces), nil)
		expect.equal(UiTheme.computerTileArt("SavesButton", pieces), nil)
		expect.equal(UiTheme.computerTileArt("LotManagerButton", {}), nil)
		-- CM2-ADVTILE: the real piece names match (the un-prefixed names never did).
		local UiAssets = require(Shared:WaitForChild("UiAssets"))
		expect.equal(UiTheme.computerTileArt("LotManagerButton", UiAssets.Pieces), "art_tile_lotmanager")
		expect.equal(UiTheme.computerTileArt("ComputerSettingsButton", UiAssets.Pieces), "art_tile_settings")
	end)

	t.test("Settings tiles resolve to a present art key (CM2-PCSETICONS)", function()
		local UiAssets = require(Shared:WaitForChild("UiAssets"))
		local expected = {
			SavesButton = "art_emblem_save",
			TeamButton = "art_team_3",
			ComputerBackButton = "art_arrow_left",
			FinderButton = "art_settings_find_players",
			MusicButton = "art_settings_sound",
		}
		for tile, key in pairs(expected) do
			expect.equal(UiTheme.ComputerMenu.art[tile], key)
			expect.equal(UiTheme.ComputerPage[tile], "Settings")
			local resolved = UiTheme.computerTileArt(tile, UiAssets.Pieces)
			expect.truthy(resolved ~= nil)
			expect.truthy(UiAssets.Pieces[resolved :: string] ~= nil)
		end
		-- before the upload: the new pieces missing or id 0 -> the existing fallback
		expect.equal(UiTheme.computerTileArt("FinderButton", {}), nil)
		local before = { art_team_1 = { id = 1 }, art_icon_radio = { id = 1 }, art_settings_sound = { id = 0 } }
		expect.equal(UiTheme.computerTileArt("FinderButton", before), "art_team_1")
		expect.equal(UiTheme.computerTileArt("MusicButton", before), "art_icon_radio")
		local after = { art_settings_find_players = { id = 5 }, art_team_1 = { id = 1 } }
		expect.equal(UiTheme.computerTileArt("FinderButton", after), "art_settings_find_players")
		for _, fallback in pairs(UiTheme.ComputerMenu.artFallback) do
			expect.truthy(UiAssets.Pieces[fallback] ~= nil and UiAssets.Pieces[fallback].id ~= 0)
		end
	end)

	t.test("Advent and Event tile art (CM2-ADVTILE)", function()
		local UiAssets = require(Shared:WaitForChild("UiAssets"))
		expect.equal(UiTheme.ArtIcons.tileadvent, "art_tile_advent")
		expect.equal(UiTheme.ArtIcons.tileevent, "art_tile_event")
		expect.truthy(UiAssets.Pieces.art_tile_advent ~= nil)
		expect.truthy(UiAssets.Pieces.art_tile_event ~= nil)
		local _, calendarTint = UiTheme.iconPieces("tileadvent")
		local _, eventTint = UiTheme.iconPieces("tileevent")
		expect.equal(calendarTint, "icon_calendar")
		expect.equal(eventTint, "icon_event")
		expect.truthy(UiAssets.Pieces.icon_calendar ~= nil)
		expect.truthy(UiAssets.Pieces.icon_event ~= nil)
		for _, name in ipairs({ "tileadvent", "tileevent" }) do
			local art = UiTheme.iconPieces(name)
			local shown, isArt = UiTheme.iconShown(name, function(_piece: string)
				return true
			end)
			expect.equal(shown, art)
			expect.equal(isArt, true)
		end
		local shown, isArt = UiTheme.iconShown("tileadvent", function(piece: string)
			return piece == "icon_calendar"
		end)
		expect.equal(shown, "icon_calendar")
		expect.equal(isArt, false)
		shown, isArt = UiTheme.iconShown("tileadvent", function(_piece: string)
			return false
		end)
		expect.equal(shown, nil)
		expect.equal(isArt, false)
	end)

	t.test("tutorial finds the Lot Manager tile (CM2-PCMENU)", function()
		local path = UiTheme.ComputerMenu.tutorialPath
		expect.equal(table.concat(path, "/"), "HudRailUI/ComputerTray/LotManagerButton")
		expect.equal(UiTheme.ComputerPage.LotManagerButton, "Main")
		local function node(children: { [string]: any }): any
			return {
				FindFirstChild = function(_self: any, name: string): any
					return children[name]
				end,
			}
		end
		local leaf = node({})
		local root = node({ HudRailUI = node({ ComputerTray = node({ LotManagerButton = leaf }) }) })
		expect.equal(UiTheme.findByPath(root, path), leaf)
		local without = node({ HudRailUI = node({}) })
		expect.equal(UiTheme.findByPath(without, path), nil)
	end)

	t.test("sign details under the pills", function()
		for _, size in ipairs(traySizes()) do
			local m = UiTheme.metrics(size[1], size[2])
			local layout = UiTheme.hudLayout(m, 3)
			local details = UiTheme.signDetailsLayout(m)
			expect.equal(details.frame.y, layout.hud.y + layout.hud.h + 8)
			expect.equal(details.frame.w, layout.hud.w)
			expect.truthy(UiTheme.inside(details.frame, m.width, m.height))
			expect.falsy(UiTheme.overlaps(details.frame, layout.sign))
			expect.truthy(UiTheme.inside(details.status, details.frame.w, details.frame.h))
		end
	end)

	-- CM2-UIREF-HUD: the tile column, the pills and the action tiles follow the mockup (#s3, #p3).
	t.test("HUD follows #s3", function()
		local m = UiTheme.metrics(1920, 1080)
		local columns = UiTheme.tileColumnLayout(m, { "Square", "Square", "Wide" })
		expectBox(columns.column, 24, 467, 147, 145)
		expectBox(columns.tiles[1], 0, 0, 70, 79)
		expectBox(columns.tiles[2], 77, 0, 70, 79)
		expectBox(columns.tiles[3], 0, 88, 147, 57)
		local layout = UiTheme.hudLayout(m, 0)
		expectBox(layout.hud, 1740, 20, 160, 153)
		expectBox(layout.pills[1].box, 0, 0, 160, 42)
		expect.equal(layout.pills[1].id, "Cash")
		expect.equal(#layout.pills, 4)
		expectBox(UiTheme.actionTileLayout(m, 1)[1], 928, 998, 64, 64)
		expect.equal(UiTheme.actionTileLayout(m, 2)[1].x, 890)
	end)

	t.test("phone HUD follows #p3", function()
		local m = UiTheme.metrics(844, 390)
		local columns = UiTheme.tileColumnLayout(m, { "Square", "Square", "Wide", "Square" })
		expect.equal(columns.column.x, 10)
		expectBox(columns.column, 10, 133, 95, 124)
		expectBox(UiTheme.hudLayout(m, 0).hud, 708, 8, 128, 95)
		expectBox(UiTheme.actionTileLayout(m, 1)[1], 400, 347, 44, 33)
	end)

	t.test("phone HUD stays under 20 %", function()
		local sizes: { { number } } = { { 844, 390 } }
		for _, size in ipairs(PHONES) do
			table.insert(sizes, { size[1], size[2] })
		end
		for _, size in ipairs(sizes) do
			local m = UiTheme.metrics(size[1], size[2])
			local columns = UiTheme.tileColumnLayout(m, { "Square", "Square", "Wide", "Square", "Square" })
			local area = columns.column.w * columns.column.h
			local layout = UiTheme.hudLayout(m, 0)
			area += layout.hud.w * layout.hud.h
			area += UiTheme.actionTileLayout(m, 1)[1].w * UiTheme.actionTileLayout(m, 1)[1].h
			expect.truthy(area <= 0.2 * size[1] * size[2])
		end
	end)

	-- CM2-UIHALF: the sizes the half-size HUD tests run on, and the column shapes used there.
	local HALF_SHAPES = { "Square", "Square", "Wide", "Square", "Square" }
	local function halfSizes(): { { number } }
		local sizes: { { number } } = { { 1568, 730 }, { 1024, 710 }, { 1920, 1022 }, { 844, 390 } }
		for _, size in ipairs(PHONES) do
			table.insert(sizes, { size[1], size[2] })
		end
		return sizes
	end

	-- CM2-UIHALF (R1): desktop and tablet at <= 0.55 per dimension, phones at <= 0.55 area and <= 0.85 per dimension.
	t.test("HUD at half size", function()
		for _, size in ipairs(halfSizes()) do
			local m = UiTheme.metrics(size[1], size[2])
			local label = string.format("%dx%d", size[1], size[2])
			local column = UiTheme.tileColumnLayout(m, HALF_SHAPES).column
			local hud = UiTheme.hudLayout(m, 0).hud
			local actions: { UiTheme.Box } = {}
			for _, b in ipairs(UiTheme.actionTileLayout(m, 1)) do
				table.insert(actions, b)
			end
			for _, b in ipairs(UiTheme.actionTileLayout(m, 2)) do
				table.insert(actions, b)
			end
			local function check(b: UiTheme.Box, baseW: number, baseH: number, what: string)
				if m.compact then
					if b.w * b.h > 0.55 * baseW * baseH then
						error(string.format("%s %s area %dx%d over 0.55 of %dx%d", label, what, b.w, b.h, baseW, baseH))
					end
					if b.w > 0.85 * baseW or b.h > 0.85 * baseH then
						error(string.format("%s %s %dx%d over 0.85 of %dx%d", label, what, b.w, b.h, baseW, baseH))
					end
				elseif b.w > 0.55 * baseW or b.h > 0.55 * baseH then
					error(string.format("%s %s %dx%d over 0.55 of %dx%d", label, what, b.w, b.h, baseW, baseH))
				end
			end
			if m.compact then
				check(column, 126, 170, "column")
				check(hud, 156, 153, "pills")
				for _, b in ipairs(actions) do
					check(b, 52, 52, "action")
				end
			else
				check(column, 270, 428, "column")
				check(hud, 300, 296, "pills")
				for _, b in ipairs(actions) do
					check(b, 128, 128, "action")
				end
			end
		end
	end)

	t.test("HUD tiles 10 % larger (CM2-HUDTILE10)", function()
		for _, key in ipairs({ "regular", "compact" }) do
			local cfg = UiTheme.HudTiles[key]
			expect.equal(cfg.wide.w, 2 * cfg.tile.w + cfg.gap)
		end
		local regular = UiTheme.HudTiles.regular
		expect.equal(regular.tile.w, 70)
		expect.equal(regular.tile.h, 79)
		expect.equal(regular.wide.w, 147)
		expect.equal(regular.wide.h, 57)
		for _, size in ipairs({ { 666, 374 }, { 844, 390 } }) do
			local m = UiTheme.metrics(size[1], size[2])
			local column = UiTheme.tileColumnLayout(m, HALF_SHAPES).column
			expect.truthy(column.y + column.h <= UiTheme.actionTileLayout(m, 1)[1].y - 8)
		end
	end)

	-- CM2-ADVTILE: the tile snow cap (tile box grown by the overhang) stays inside the rail frame.
	t.test("tile snow cap stays inside the rail (CM2-ADVTILE)", function()
		local UiAssets = require(Shared:WaitForChild("UiAssets"))
		local sizes = halfSizes()
		table.insert(sizes, { 1565, 730 })
		table.insert(sizes, { 667, 317 })
		local inset = UiTheme.RailInset
		for _, size in ipairs(sizes) do
			local m = UiTheme.metrics(size[1], size[2])
			local label = string.format("%dx%d", size[1], size[2])
			local column = UiTheme.tileColumnLayout(m, HALF_SHAPES).column
			local tiles = UiTheme.tileColumnLayout(m, HALF_SHAPES).tiles
			for index, tile in ipairs(tiles) do
				local cap =
					UiTheme.tileSnowBox({ x = tile.x + inset, y = tile.y + inset, w = tile.w, h = tile.h }, m.compact)
				if
					cap.h <= 0
					or cap.x < 0
					or cap.y < 0
					or cap.x + cap.w > column.w + 2 * inset
					or cap.y + cap.h > column.h + 2 * inset
				then
					error(label .. " tile " .. index .. " snow cap leaves the rail frame")
				end
			end
		end
		expect.equal(UiTheme.ArtSkins.snow_cap, "art_snow_cap")
		expect.equal(UiTheme.SkinFallback.snow_cap, "snow_tile")
		local piece = UiAssets.Pieces.art_snow_cap
		expect.equal(piece.size[1], 105)
		expect.equal(piece.size[2], 33)
		local slice = piece.slice :: { number }
		expect.equal(slice[1], 72)
		expect.equal(slice[2], 40)
		expect.equal(slice[3], 348)
		expect.equal(slice[4], 44)
		expect.truthy(math.abs(UiTheme.snowCapSliceScale(10, 132) - 0.0758) < 0.001)
		expect.equal(UiTheme.snowCapSliceScale(10, 0), 1)
	end)

	t.test("HUD text floor", function()
		expect.equal(UiTheme.HudTextMin, 12)
		local floor = UiTheme.HudTextMin
		for _, variant in ipairs({ "regular", "compact" }) do
			local c = (UiTheme.HudTiles :: any)[variant]
			local p = (UiTheme.HudPills :: any)[variant]
			for _, value in ipairs({ c.text, c.wideText, p.cashText, p.labelText, p.valueText }) do
				expect.truthy(value >= floor)
			end
			if c.key > 0 then
				expect.truthy(math.floor(c.key * 0.55) >= floor)
			end
			expect.truthy(c.badgeTop + c.badge + 2 + c.text <= c.tile.h)
			expect.truthy(c.wideBadge <= c.wide.h)
			expect.truthy(2 * math.floor(c.actionHeight * 0.08) + c.actionBadge + c.text <= c.actionHeight)
			expect.truthy(p.badge <= p.cash)
			expect.truthy(p.rowBadge <= p.row)
			expect.truthy(p.cashText <= p.cash)
			expect.truthy(p.valueText <= p.row)
		end
	end)

	-- CM2-UICENTER: the sizes and topbar cases of the centring tests: desktop D, phones P, each without and with a topbar.
	local function centreCases(): { { label: string, w: number, h: number, topbar: UiTheme.Topbar? } }
		local sizes: { { number } } = { { 1565, 672 }, { 1024, 652 }, { 1920, 1022 }, { 844, 390 } }
		for _, size in ipairs(PHONES) do
			table.insert(sizes, { size[1], size[2] })
		end
		local cases = {}
		for _, size in ipairs(sizes) do
			local label = string.format("%dx%d", size[1], size[2])
			table.insert(cases, { label = label, w = size[1], h = size[2], topbar = nil })
			local rise = if UiTheme.metrics(size[1], size[2]).compact then 44 else 58
			table.insert(cases, {
				label = label .. " topbar",
				w = size[1],
				h = size[2],
				topbar = { rise = rise, left = 160, right = size[1] },
			})
		end
		return cases
	end

	t.test("windows are centred (CM2-UICENTER)", function()
		for id, spec in pairs(UiTheme.Dialogs) do
			expect.equal(spec.plaque == true, id ~= "DeleteConfirm")
		end
		for _, case in ipairs(centreCases()) do
			local m = UiTheme.metrics(case.w, case.h, case.topbar)
			local windows: { { name: string, b: UiTheme.Box, spec: UiTheme.DialogSpec?, frame: UiTheme.Box? } } = {
				{ name = "manager", b = UiTheme.hudLayout(m, 0).manager },
			}
			for id, spec in pairs(UiTheme.Dialogs) do
				local frame = UiTheme.dialogLayout(m, spec).frame
				local over = if not m.compact and spec.plaque then UiTheme.Festive.plaqueOverhang else 0
				table.insert(windows, {
					name = id,
					b = { x = frame.x, y = frame.y - over, w = frame.w, h = frame.h + over },
					spec = spec,
					frame = frame,
				})
			end
			-- CM2-LAYOUT5 A3 D3: a light panel moved up to end above the action tiles is not centred.
			local limit = UiTheme.actionRowTop(m) - UiTheme.festiveOutset(m) - 4
			for _, window in ipairs(windows) do
				local b = window.b
				local left, right = b.x, m.width - b.x - b.w
				local top, bottom = b.y, m.height - b.y - b.h
				local what = case.label .. " " .. window.name
				local spec, frame = window.spec, window.frame
				if spec == nil or frame == nil or math.abs(top - bottom) <= 8 then
					expect.truthy(math.abs(top - bottom) <= 8, what .. " vertical")
				else
					local minTop = m.margin + (if spec.plaque then UiTheme.Festive.plaqueOverhang else 0)
					local moved = spec.keepTiles == true
						and bottom > top
						and (frame.y + frame.h == limit or frame.y == minTop)
						and (m.compact or frame.y + frame.h <= limit)
					expect.truthy(moved, what .. " moved (A3)")
				end
				expect.truthy(math.abs(left - right) <= 8, what .. " horizontal")
				expect.truthy(math.min(left, right, top, bottom) >= m.margin, what .. " margin")
			end
		end
	end)

	t.test("tile column centred (CM2-UICENTER)", function()
		local shapeSets = {
			{ "Square", "Square", "Wide", "Square", "Square" },
			{ "Square", "Square", "Wide", "Square" },
			{ "Square", "Square", "Wide" },
		}
		for _, case in ipairs(centreCases()) do
			local m = UiTheme.metrics(case.w, case.h, case.topbar)
			local rise = m.topbar.rise
			for _, shapes in ipairs(shapeSets) do
				local layout = UiTheme.tileColumnLayout(m, shapes)
				local column = layout.column
				local what = case.label .. " " .. #shapes .. " tiles"
				expect.equal(column.x, UiTheme.HudTiles[if m.compact then "compact" else "regular"].left, what)
				local off = column.y + rise + column.h / 2 - (m.height + rise) / 2
				if m.compact then
					local over = UiTheme.hitOverhang(true)
					local limit = m.height - m.margin - 96 - column.h - over
					expect.truthy(math.abs(off) <= 8 or (column.y == limit and off < 0), what .. " centre")
					for _, tile in ipairs(layout.tiles) do
						local hit =
							UiTheme.hitBox({ x = column.x + tile.x, y = column.y + tile.y, w = tile.w, h = tile.h })
						expect.truthy(hit.y + hit.h <= m.height - m.margin - 96, what .. " thumbstick reserve")
					end
				else
					expect.truthy(math.abs(off) <= 8, what .. " centre")
				end
			end
		end
	end)

	t.test("pills in the top-right corner (CM2-UICENTER)", function()
		for _, case in ipairs(centreCases()) do
			local m = UiTheme.metrics(case.w, case.h, case.topbar)
			local p = UiTheme.HudPills[if m.compact then "compact" else "regular"]
			local hud = UiTheme.hudLayout(m, 0).hud
			expect.equal(hud.x + hud.w, case.w - p.right, case.label)
			if case.topbar then
				expect.equal(hud.y + case.topbar.rise, p.right, case.label)
				expect.truthy(UiTheme.onScreen({ x = 0, y = 0, w = case.w, h = case.h }, m.topbar, hud, 0), case.label)
			else
				expect.equal(hud.y, p.right, case.label)
			end
		end
		-- The pills stay inside the gui where the free topbar span does not cover them.
		local plain = UiTheme.hudLayout(UiTheme.metrics(1565, 672), 0).hud
		for _, bar in ipairs({
			{ rise = 58, left = 160, right = 1565 - 40 },
			{ rise = 58, left = plain.x, right = 1565 },
		}) do
			local m = UiTheme.metrics(1565, 672, bar)
			expect.equal(UiTheme.hudLayout(m, 0).hud.y, UiTheme.HudPills.regular.right)
		end
	end)

	t.test("pill texts fit (CM2-UICENTER)", function()
		local floor = UiTheme.HudTextMin
		for _, case in ipairs(centreCases()) do
			local m = UiTheme.metrics(case.w, case.h, case.topbar)
			local p = UiTheme.HudPills[if m.compact then "compact" else "regular"]
			local titles: { [string]: string? } = { Reputation = "Reputation", Lot = "Your lot" }
			local values: { [string]: { string } } = {
				Cash = { "$99,999,999" },
				Reputation = { UiTheme.shortCount(9999999), "99999" },
				Day = { "Day 999 \u{B7} 23:59" },
				Lot = { "Closed", "Paused", "Open" },
			}
			for _, placed in ipairs(UiTheme.hudLayout(m, 0).pills) do
				local text = UiTheme.pillTextLayout(m, placed.id, placed.box, titles[placed.id])
				local what = case.label .. " " .. placed.id
				for _, sample in ipairs(values[placed.id]) do
					expect.truthy(UiTheme.hudTextWidth(sample, floor) <= text.value.w, what .. " value " .. sample)
				end
				local pad = (placed.box.h - (if placed.id == "Cash" then p.badge else p.rowBadge)) // 2
				local limit = if placed.id == "Lot" then placed.box.w - pad else placed.box.w - p.textRight
				expect.truthy(text.value.x >= 0 and text.value.x + text.value.w <= limit, what .. " value inside")
				if text.title then
					expect.truthy(
						UiTheme.hudTextWidth(titles[placed.id] :: string, floor) <= text.title.w,
						what .. " title fits"
					)
					expect.truthy(
						text.title.x >= 0 and text.title.x + text.title.w <= text.value.x,
						what .. " title clears value"
					)
				end
				if placed.id == "Reputation" and not m.compact then
					expect.truthy(text.title ~= nil, what .. " title shows")
				end
			end
		end
	end)

	t.test("shortCount (CM2-UICENTER)", function()
		local expected: { { number | string } } = {
			{ 0, "0" },
			{ 25549, "25549" },
			{ 99999, "99999" },
			{ 100000, "100K" },
			{ 999999, "999K" },
			{ 1e6, "1.0M" },
			{ 9999999, "9.9M" },
			{ 1e7, "10M" },
			{ 999999999, "999M" },
			{ 1e9, "1B" },
			{ -5, "0" },
			{ 0 / 0, "0" },
		}
		for _, pair in ipairs(expected) do
			expect.equal(UiTheme.shortCount(pair[1] :: number), pair[2])
		end
	end)

	t.test("hudTextWidth (CM2-UICENTER)", function()
		expect.equal(UiTheme.hudTextWidth("", 12), 0)
		expect.equal(UiTheme.hudTextWidth("99999", 12), 38)
		expect.equal(UiTheme.hudTextWidth("Day 999 \u{B7} 23:59", 12), 93)
		expect.equal(UiTheme.hudTextWidth(" ", 10), 3)
	end)

	t.test("HUD hit areas never overlap", function()
		for _, size in ipairs(halfSizes()) do
			local m = UiTheme.metrics(size[1], size[2])
			local column = UiTheme.tileColumnLayout(m, HALF_SHAPES)
			local hud = UiTheme.hudLayout(m, 0).hud
			for _, actionCount in ipairs({ 1, 2 }) do
				local label = string.format("%dx%d with %d action tiles", size[1], size[2], actionCount)
				local hits: { { name: string, hit: UiTheme.Box } } = {}
				local lowest = 0
				for index, tile in ipairs(column.tiles) do
					local placed =
						{ x = column.column.x + tile.x, y = column.column.y + tile.y, w = tile.w, h = tile.h }
					local hit = UiTheme.hitBox(placed)
					lowest = math.max(lowest, hit.y + hit.h)
					if
						placed.x - hit.x > UiTheme.RailInset
						or placed.y - hit.y > UiTheme.RailInset
						or hit.x + hit.w - placed.x - placed.w > UiTheme.RailInset
						or hit.y + hit.h - placed.y - placed.h > UiTheme.RailInset
					then
						error(label .. " tile " .. index .. " hit box reaches past RailInset")
					end
					table.insert(hits, { name = "tile" .. index, hit = hit })
				end
				table.insert(hits, { name = "pills", hit = UiTheme.hitBox(hud) })
				for index, b in ipairs(UiTheme.actionTileLayout(m, actionCount)) do
					table.insert(hits, { name = "action" .. index, hit = UiTheme.hitBox(b) })
				end
				for first, a in ipairs(hits) do
					if a.hit.w < 44 or a.hit.h < 44 then
						error(string.format("%s %s hit box %dx%d under 44", label, a.name, a.hit.w, a.hit.h))
					end
					if not UiTheme.inside(a.hit, m.width, m.height) then
						error(label .. " " .. a.name .. " hit box leaves the screen")
					end
					for second = first + 1, #hits do
						if UiTheme.overlaps(a.hit, hits[second].hit) then
							error(label .. " " .. a.name .. " overlaps " .. hits[second].name)
						end
					end
				end
				if m.compact and lowest > m.height - m.margin - 96 then
					error(label .. " column hit boxes reach the thumbstick reserve")
				end
			end
		end
	end)

	-- CM2-UIREF-HUD A5: the Lot Manager, the base layer and the dialog panels are shown without the HUD.
	t.test("dialogs hide the HUD", function()
		expect.truthy(UiTheme.hudHiddenBy(true, false, nil))
		expect.truthy(UiTheme.hudHiddenBy(false, true, nil))
		for _, held in ipairs({ "Shop", "Quests", "Advent", "Event", "Finder", "Team", "Music" }) do
			expect.truthy(UiTheme.hudHiddenBy(false, false, held))
		end
		expect.falsy(UiTheme.hudHiddenBy(false, false, nil))
		for _, held in ipairs({ "Stocking", "BreakAreaMode", "JoinPad", "Offer" }) do
			expect.falsy(UiTheme.hudHiddenBy(false, false, held))
		end
	end)

	t.test("HUD parts never overlap", function()
		local sizes = {
			{ 1920, 1080 },
			{ 1366, 768 },
			{ 1024, 768 },
			{ 800, 600 },
			{ 844, 390 },
			{ 667, 375 },
			{ 666, 316 },
		}
		for _, size in ipairs(sizes) do
			local m = UiTheme.metrics(size[1], size[2])
			local layout = UiTheme.hudLayout(m, 0)
			local columns = UiTheme.tileColumnLayout(m, { "Square", "Square", "Wide", "Square", "Square" })
			local parts = {
				column = columns.column,
				pills = layout.hud,
				toast = layout.toast,
				bar = UiTheme.tutorialBarLayout(m).frame,
				barDocked = UiTheme.tutorialBarLayout(m, true).frame,
			}
			for index, placed in ipairs(UiTheme.actionTileLayout(m, 1)) do
				parts["action1_" .. index] = placed
			end
			for index, placed in ipairs(UiTheme.actionTileLayout(m, 2)) do
				parts["action2_" .. index] = placed
			end
			local names = {}
			for name in pairs(parts) do
				table.insert(names, name)
			end
			table.sort(names)
			for first = 1, #names do
				expect.truthy(UiTheme.inside(parts[names[first]], size[1], size[2]))
				for second = first + 1, #names do
					-- One action layout at a time, and the docked bar replaces the full one.
					local pair = names[first] .. "/" .. names[second]
					local skip = string.sub(names[first], 1, 7) == "action1"
							and string.sub(names[second], 1, 7) == "action2"
						or string.sub(names[first], 1, 7) == "action2" and string.sub(names[second], 1, 7) == "action1"
						or (names[first] == "bar" and names[second] == "barDocked")
						or (names[first] == "barDocked" and names[second] == "bar")
					if not skip and UiTheme.overlaps(parts[names[first]], parts[names[second]]) then
						error(string.format("%s overlap at %dx%d", pair, size[1], size[2]))
					end
				end
			end
		end
	end)

	t.test("probe screen check accepts the free top-bar row", function()
		local g = { x = 0, y = 0, w = 1564, h = 672 }
		local tb = { rise = 58, left = 160, right = 1564 }
		local none = { rise = 0, left = 0, right = 1564 }
		local function box(x: number, y: number, w: number, h: number)
			return { x = x, y = y, w = w, h = h }
		end
		expect.truthy(UiTheme.onScreen(g, tb, box(1098, -34, 116, 36), 1))
		expect.truthy(UiTheme.onScreen(g, tb, box(1220, -34, 72, 36), 1))
		expect.truthy(UiTheme.onScreen(g, tb, box(1298, -34, 136, 36), 1))
		expect.truthy(UiTheme.onScreen(g, tb, box(1440, -22, 100, 24), 1))
		expect.truthy(UiTheme.onScreen(g, tb, box(10, 10, 50, 20), 1))
		expect.falsy(UiTheme.onScreen(g, none, box(1098, -34, 116, 36), 1))
		-- Left of the free span, above the row, past the right edge and below the gui.
		expect.falsy(UiTheme.onScreen(g, tb, box(100, -34, 116, 36), 1))
		expect.falsy(UiTheme.onScreen(g, tb, box(1098, -70, 116, 36), 1))
		expect.falsy(UiTheme.onScreen(g, tb, box(1500, -34, 100, 36), 1))
		expect.falsy(UiTheme.onScreen(g, tb, box(10, 660, 50, 20), 1))
	end)

	t.test("compact save panel keeps a whole card on a phone", function()
		for _, height in ipairs({ 252, 299 }) do
			local rows = UiTheme.savePanelCompactRows(height, 0)
			expect.truthy(rows.cardsHeight >= rows.cardHeight)
			expect.equal(rows.bottomY + 52, height)
		end
		expect.truthy(UiTheme.savePanelCompactRows(252, 2).cardsHeight >= 44)
	end)

	t.test("plaque width fits the title and clears the close X", function()
		expect.equal(UiTheme.plaqueWidth(161, 28, 0), 219)
		expect.equal(UiTheme.plaqueWidth(161, 28, 300), 180)
		expect.equal(UiTheme.plaqueWidth(400, 28, 1000), 360)
		expect.equal(UiTheme.plaqueWidth(160.4, 0, 600), 191)
		expect.equal(UiTheme.plaqueWidth(161, 28, 100), 0)
	end)

	t.test("text extent follows padding and alignment", function()
		local function box(x: number, y: number, w: number, h: number)
			return { x = x, y = y, w = w, h = h }
		end
		local label = box(100, 0, 217, 44)
		local pad = { left = 42, right = 14, top = 0, bottom = 0 }
		local left = UiTheme.textExtent(label, pad, 161, 20, "Left", "Center")
		expect.equal(left.x, 142)
		expect.equal(left.y, 12)
		expect.equal(left.w, 161)
		expect.equal(left.h, 20)
		expect.equal(UiTheme.textExtent(label, pad, 161, 20, "Center", "Center").x, 142)
		expect.equal(UiTheme.textExtent(label, pad, 161, 20, "Right", "Center").x, 142)
		local creep = { left = 70, right = 14, top = 0, bottom = 0 }
		expect.equal(UiTheme.textExtent(label, creep, 161, 20, "Left", "Center").x, 170)
	end)

	t.test("plaque problem catches the CM2-PLAQUE readings", function()
		local function box(x: number, y: number, w: number, h: number)
			return { x = x, y = y, w = w, h = h }
		end
		local plaque = box(100, -22, 217, 44)
		local fitting = box(142, -10, 161, 20)
		-- Pre-fix: the padding crept to 70, so the drawn text runs past the plaque's right edge.
		expect.equal(UiTheme.plaqueProblem(plaque, box(170, -10, 161, 20), nil, false, nil), "text")
		expect.equal(UiTheme.plaqueProblem(plaque, fitting, nil, false, nil), nil)
		-- KID2a: the title was truncated after the padding outgrew the box.
		expect.equal(UiTheme.plaqueProblem(plaque, fitting, nil, true, nil), "trunc")
		expect.equal(UiTheme.plaqueProblem(plaque, fitting, box(300, -10, 20, 20), false, nil), "icon")
		expect.equal(UiTheme.plaqueProblem(plaque, fitting, nil, false, box(300, -8, 44, 44)), "close")
		expect.equal(UiTheme.plaqueProblem(plaque, fitting, nil, false, box(400, -8, 44, 44)), nil)
	end)

	t.test("rolledValue eases and clamps", function()
		expect.equal(UiTheme.rolledValue(100, 140, 0), 100)
		expect.equal(UiTheme.rolledValue(100, 140, 1), 140)
		expect.equal(UiTheme.rolledValue(100, 140, 0.5), 135)
		expect.equal(UiTheme.rolledValue(100, 140, 2), 140)
		expect.equal(UiTheme.rolledValue(100, 140, -1), 100)
	end)

	-- CM2-STORM: the snowstorm banner top-centre, clear of the pills, the tile column and the toast.
	t.test("storm banner layout", function()
		local sizes = { { 1565, 730 }, { 1024, 710 }, { 1920, 1022 }, { 844, 390 } }
		for _, size in ipairs(PHONES) do
			table.insert(sizes, size)
		end
		for _, size in ipairs(sizes) do
			local w, h = size[1], size[2]
			local m = UiTheme.metrics(w, h)
			local banner = UiTheme.stormBannerLayout(m)
			local hud = UiTheme.hudLayout(m, 5)
			expect.truthy(banner.frame.w >= 140)
			expect.truthy(UiTheme.inside(banner.frame, w, h))
			expect.falsy(UiTheme.overlaps(banner.frame, hud.hud))
			expect.falsy(UiTheme.overlaps(banner.frame, hud.rail))
			expect.falsy(UiTheme.overlaps(banner.frame, hud.toast))
			expect.truthy(UiTheme.inside(banner.text, banner.frame.w, banner.frame.h))
		end
	end)

	-- CM2-ADVART: the door grid sits inside the board's cream panel at every tested size.
	t.test("Advent door grid inside the board (CM2-ADVART)", function()
		local B = UiTheme.AdventBoard
		local sizes = {
			{
				name = "1565x730",
				m = UiTheme.metrics(1565, 730),
				cols = 6,
				cell = { 81, 69 },
				board = { 0, 4, 616, 404 },
				grid = { 39, 64, 538, 313 },
			},
			-- CM2-LAYOUT5 A3 D3: the Advent panel ends above the action tiles here (frame 560 -> 544).
			{
				name = "1564x672",
				m = UiTheme.metrics(1564, 672, { rise = 58, left = 200, right = 1564 }),
				cols = 6,
				cell = { 79, 67 },
				board = { 6, 0, 603, 395 },
				grid = { 44, 59, 527, 305 },
			},
			{
				name = "1024x710",
				m = UiTheme.metrics(1024, 710),
				cols = 6,
				cell = { 81, 69 },
				board = { 0, 4, 616, 404 },
				grid = { 39, 64, 538, 313 },
			},
			{ name = "844x390", m = UiTheme.metrics(844, 390), cols = 4, cell = { 55, 44 } },
			{ name = "667x317", m = UiTheme.metrics(667, 317), cols = 3, cell = { 54, 44 } },
		}
		for _, size in ipairs(sizes) do
			local list = UiTheme.dialogLayout(size.m, UiTheme.Dialogs.Advent).list
			expect.truthy(list ~= nil, size.name)
			local area = list :: UiTheme.Box
			local L = UiTheme.adventBoardLayout(area, true)
			expect.truthy(L.art, size.name)
			expect.truthy(L.board.x >= 0 and L.board.y >= 0, size.name)
			expect.truthy(L.board.x + L.board.w <= area.w and L.board.y + L.board.h <= area.h, size.name)
			expect.truthy(math.abs(L.board.w / L.board.h - B.aspect) <= 0.02, size.name)
			local g = L.grid
			expect.truthy(g.x >= L.board.x + L.board.w * B.inner.left, size.name)
			expect.truthy(g.y >= L.board.y + L.board.h * B.inner.top, size.name)
			expect.truthy(g.x + g.w <= L.board.x + L.board.w * B.inner.right, size.name)
			expect.truthy(g.y + g.h <= L.board.y + L.board.h * B.inner.bottom, size.name)
			local cw = g.w - 2 * UiTheme.ClipInset - B.scrollBar
			local ch = g.h - 2 * UiTheme.ClipInset
			expect.truthy(L.columns * L.cellW + (L.columns - 1) * B.gap <= cw, size.name)
			expect.truthy(L.cellW >= UiTheme.MinTouch and L.cellH >= UiTheme.MinTouch, size.name)
			expect.equal(L.columns, size.cols, size.name)
			expect.equal(L.cellW, size.cell[1], size.name)
			expect.equal(L.cellH, size.cell[2], size.name)
			if not size.m.compact then
				expect.truthy(L.canvasHeight <= ch, size.name)
				expect.truthy(L.cellW >= 72 and L.cellH >= 60, size.name)
				expectBox(L.board, table.unpack(size.board))
				expectBox(g, table.unpack(size.grid))
			end
		end
	end)

	t.test("Advent board and doors fall back without art (CM2-ADVART)", function()
		local UiAssets = require(Shared:WaitForChild("UiAssets"))
		local list = { x = 0, y = 0, w = 616, h = 412 }
		local L = UiTheme.adventBoardLayout(list, false)
		expect.falsy(L.art)
		expectBox(L.board, 0, 0, 616, 412)
		expectBox(L.grid, 0, 0, 616, 412)
		expect.equal(L.columns, 6)
		expect.equal(L.cellW, 0)
		expect.equal(L.cellH, 0)
		-- opened wins over ready; door 24 is bit 23.
		expect.equal(UiTheme.adventDoorState(1, 3, 1), "opened")
		expect.equal(UiTheme.adventDoorState(2, 3, 1), "missed")
		expect.equal(UiTheme.adventDoorState(3, 3, 1), "ready")
		expect.equal(UiTheme.adventDoorState(1, 0, 0), "closed")
		expect.equal(UiTheme.adventDoorState(4, 3, 1), "closed")
		expect.equal(UiTheme.adventDoorState(24, 24, 0), "ready")
		expect.equal(UiTheme.adventDoorState(24, 24, bit32.lshift(1, 23)), "opened")
		expect.equal(UiTheme.adventDoorState(24, 23, 0), "closed")
		-- CM2-ADVNEW: doors before the profile's first day are plain past doors.
		expect.equal(UiTheme.adventDoorState(2, 8, 0, 6), "before")
		expect.equal(UiTheme.adventDoorState(5, 8, 0, 6), "before")
		expect.equal(UiTheme.adventDoorState(6, 8, 0, 6), "missed")
		expect.equal(UiTheme.adventDoorState(7, 8, 0, 6), "missed")
		expect.equal(UiTheme.adventDoorState(8, 8, 0, 6), "ready")
		expect.equal(UiTheme.adventDoorState(9, 8, 0, 6), "closed")
		expect.equal(UiTheme.adventDoorState(2, 8, 2, 6), "opened")
		expect.equal(UiTheme.adventDoorState(2, 8, 0, 0), "missed")
		expect.equal(UiTheme.adventDoorState(2, 8, 0, nil), "missed")
		for _, state in ipairs({ "closed", "ready", "opened", "missed", "before", "special" }) do
			expect.truthy(UiAssets.Pieces[UiTheme.AdventDoorArt[state]], state)
		end
		expect.truthy(UiAssets.Pieces[UiTheme.AdventBoard.piece])
		expect.equal(UiAssets.Pieces[UiTheme.AdventBoard.piece].size[1], 256)
		expect.equal(UiAssets.Pieces[UiTheme.AdventBoard.piece].size[2], 168)
		expect.truthy(UiAssets.Pieces[UiTheme.ArtIcons.adventwreath])
		expect.truthy(UiAssets.Pieces["icon_" .. UiTheme.IconFallback.adventwreath])
	end)

	t.test("Advent plate readable (CM2-ADVART)", function()
		local function linear(channel: number): number
			local value = channel / 255
			return if value <= 0.03928 then value / 12.92 else ((value + 0.055) / 1.055) ^ 2.4
		end
		local function luminance(rgb: { number }): number
			return 0.2126 * linear(rgb[1]) + 0.7152 * linear(rgb[2]) + 0.0722 * linear(rgb[3])
		end
		local a, b = luminance(UiTheme.Colors.DarkText), luminance(UiTheme.Colors.Cream)
		expect.truthy((math.max(a, b) + 0.05) / (math.min(a, b) + 0.05) >= 4.5)
		local B = UiTheme.AdventBoard
		expect.truthy(B.plate[3] >= 16)
		expect.truthy(B.plateCompact[3] >= 12)
		expect.truthy(B.badge >= 24)
		expect.truthy(B.plateCompact[1] <= 54 and B.plateCompact[2] <= 44)
	end)

	-- CM2-ONB4: the goal bar sits inside the goal card's padded content, under the text.
	t.test("goal bar fits the card", function()
		for _, size in ipairs({ { 1920, 1080 }, { 844, 390 } }) do
			local card = UiTheme.hudLayout(UiTheme.metrics(size[1], size[2]), 0).toast
			local bar = UiTheme.goalBar(card.w, card.h)
			local contentW = card.w - UiTheme.GoalBar.textLeft
			expect.truthy(bar.w > 0)
			expect.truthy(bar.x >= 0 and bar.x + bar.w <= contentW)
			expect.truthy(bar.y >= 0)
			expect.truthy(card.h - (bar.y + bar.h) >= 0)
			expect.equal(UiTheme.goalTextBottom(), 18) -- CM2-HOTFIX1-A: GoalBar.bottom 10
			expect.truthy(card.h - UiTheme.goalTextBottom() >= 20)
		end
	end)

	-- CM2-DECO1
	t.test("decor shop tile and grid", function()
		local UiAssets = require(Shared:WaitForChild("UiAssets"))
		expect.equal(UiTheme.ComputerPage.DecorButton, "Main")
		expect.truthy(UiAssets.Pieces[UiTheme.ArtIcons.decorshop])
		expect.truthy(UiAssets.Pieces["icon_" .. UiTheme.IconFallback.decorshop])
		for _, size in ipairs({ { 844, 390 }, { 1920, 1080 } }) do
			local m = UiTheme.metrics(size[1], size[2])
			local list = UiTheme.dialogLayout(m, UiTheme.Dialogs.Decor).list
			expect.truthy(list)
			local columns = UiTheme.decorShopColumns((list :: any).w - 6, m.compact)
			expect.truthy(columns >= 1 and columns <= 3)
		end
		expect.equal(UiTheme.decorShopColumns(844, true), 3)
		expect.equal(UiTheme.decorShopColumns(100, true), 1)
		expect.equal(UiTheme.decorShopColumns(1920, false), 3)
		expect.equal(UiTheme.decorShopColumns(346, false), 2)
		-- CM2-LIVEFIX1: the cells share the inner width (clip padding off), 3 columns on desktop.
		local grid = UiTheme.DecorShopGrid
		local pad = UiTheme.clipPadding(6)
		local desktop = UiTheme.metrics(1920, 1080)
		local desktopList = UiTheme.dialogLayout(desktop, UiTheme.Dialogs.Decor).list
		assert(desktopList ~= nil, "no desktop decor list")
		local inner = desktopList.w - pad.left - pad.right
		local cols, cellW, cellH = UiTheme.decorShopCell(inner, false)
		expect.equal(cols, 3)
		expect.truthy(3 * cellW + 2 * grid.gap <= inner)
		expect.truthy(3 * cellW + 2 * grid.gap >= inner - 3)
		expect.equal(cellH, cellW + grid.bodyExtra)
		local phone = UiTheme.metrics(666, 295)
		local phoneList = UiTheme.dialogLayout(phone, UiTheme.Dialogs.Decor).list
		assert(phoneList ~= nil, "no phone decor list")
		local _, phoneW = UiTheme.decorShopCell(phoneList.w - pad.left - pad.right, phone.compact)
		expect.truthy(phoneW >= grid.compactCell)
	end)

	-- CM2-ADVREVEAL
	t.test("Advent reveal items (CM2-ADVREVEAL)", function()
		local function kinds(items: any): string
			local names = {}
			for _, item in ipairs(items) do
				table.insert(names, item.kind)
			end
			return table.concat(names, ",")
		end
		local cash = UiTheme.adventRevealItems({ cash = 500 })
		expect.equal(#cash, 1)
		expect.equal(cash[1].kind, "cash")
		expect.equal(cash[1].amount, 500)
		local special = UiTheme.adventRevealItems({
			cash = 3000,
			reputation = 250,
			boostSeconds = 0,
			decor = "AdventStarLantern",
		})
		expect.equal(kinds(special), "cash,reputation,decor")
		expect.equal(special[3].id, "AdventStarLantern")
		local decor = UiTheme.adventRevealItems({ decor = "AdventWreath" })
		expect.equal(#decor, 1)
		expect.equal(decor[1].kind, "decor")
		expect.equal(UiTheme.adventRevealItems({ boostSeconds = 900 })[1].amount, 15)
		expect.equal(UiTheme.adventRevealItems({ boostSeconds = 61 })[1].amount, 2)
		expect.equal(#UiTheme.adventRevealItems({ cash = 0, reputation = 0, boostSeconds = 0 }), 0)
		expect.equal(#UiTheme.adventRevealItems({ cash = 0 / 0, reputation = -5, decor = "" }), 0)
		expect.equal(#UiTheme.adventRevealItems(nil), 0)
		local config = UiTheme.AdventReveal
		expect.truthy(config.popSeconds + config.rollSeconds + config.extrasSeconds + config.holdSeconds <= 5)
	end)

	-- CM2-ADVREVEAL (kid reveal)
	t.test("Advent kid view for all 24 doors (CM2-ADVREVEAL)", function()
		local Localization = require(Shared:WaitForChild("Localization"))
		local AdventCalendar = require(Shared:WaitForChild("AdventCalendar"))
		local function view(door: number): any
			local result = UiTheme.adventKidView(UiTheme.adventRevealItems(AdventCalendar.rewardFor(door)))
			expect.truthy(result ~= nil)
			return result
		end
		local function word(v: any): string
			local key, args = UiTheme.adventKidWord(v, v.amount or 0)
			return Localization.format("en", key, table.unpack(args))
		end
		expect.equal(UiTheme.adventKidView({}), nil)
		local kinds = { cash = true, reputation = true, boost = true, decor = true, special = true }
		for door = 1, 24 do
			local v = view(door)
			expect.truthy(kinds[v.kind])
			expect.truthy(v.picture ~= "")
			expect.truthy(v.wordKey ~= "")
			local text = word(v)
			expect.truthy(text ~= "")
			expect.truthy(string.find(string.lower(text), "min", 1, true) == nil)
			expect.truthy(#text <= 16)
		end
		for _, door in ipairs({ 4, 10, 15, 21 }) do
			expect.equal(view(door).kind, "boost")
			expect.equal(word(view(door)), "x2 CASH!")
		end
		for _, door in ipairs({ 6, 13, 20, 24 }) do
			local v = view(door)
			expect.equal(v.kind, "special")
			expect.equal(#v.chips, 2)
			expect.equal(word(v), "MEGA GIFT!")
		end
		expect.equal(view(5).kind, "decor")
		expect.equal(word(view(1)), "+$500!")
		expect.equal(word(view(2)), "+100 ★!")
	end)

	t.test("Advent kid config (CM2-ADVREVEAL)", function()
		local Localization = require(Shared:WaitForChild("Localization"))
		local config = UiTheme.AdventReveal
		expect.equal(config.kidStyle, true)
		expect.truthy(config.kidPopSeconds + config.kidRollSeconds + config.kidThumpSeconds <= 1.5)
		expect.truthy(config.kidConfettiSeconds <= 1.5)
		expect.truthy(config.kidSparkleSeconds <= 1.5)
		expect.truthy(config.kidPopSeconds + config.kidRollSeconds + config.extrasSeconds + config.holdSeconds <= 5)
		expect.truthy(config.kidCompactHeight <= 390 - 2 * 24)
		for _, key in ipairs({
			"adventKidCash",
			"adventKidRep",
			"adventKidBoost",
			"adventKidDecor",
			"adventKidSpecial",
			"adventKidX2",
		}) do
			for _, language in ipairs({ "en", "de" }) do
				expect.truthy(Localization.Strings[language][key] ~= nil)
			end
		end
	end)

	-- CM2-DECORBADGE: the plate shows the owner's picture once ready, else the gold button skin.
	t.test("decor badge skin pick", function()
		expect.equal(UiTheme.decorBadgeSkin(true), "art_decor_badge")
		expect.equal(UiTheme.decorBadgeSkin(false), "btn_primary")
		expect.equal(UiTheme.ArtSkins.btn_primary, "art_btn_gold")
	end)

	-- CM2-DECORBADGE: the badge with its glow stays below the Limited pill (24 px + 4 px gap) and
	-- keeps at least 100 px of width on desktop and compact cells.
	t.test("decor badge fits under the Limited pill", function()
		local grid = UiTheme.DecorShopGrid
		local badge = UiTheme.DecorBadge
		for _, cell in ipairs({ grid.cell, grid.compactCell }) do
			local picture = (cell + grid.bodyExtra) * grid.pictureShare
			local top = picture - badge.bottomGap - grid.badgeHeight - badge.glowPad
			expect.truthy(top > 24 + 4)
			expect.truthy(cell - 2 * badge.inset >= 100)
			-- CM2-LIVEFIX1: the body holds name 18 + price 24 + Buy 44 above the 6 px pad.
			expect.truthy((cell + grid.bodyExtra) * (1 - grid.pictureShare) - 6 >= 86)
		end
	end)

	-- CM2-SHOPAPPEAL-c: the purchase toast top-centre, on screen, clear of the rail, the sign and the toast row.
	t.test("social toast row", function()
		type Size = { w: number, h: number, topbar: { rise: number, left: number, right: number }? }
		local sizes: { Size } = {}
		for _, size in ipairs(MATRIX) do
			table.insert(sizes, { w = size.w, h = size.h })
		end
		for _, size in ipairs(PHONES) do
			table.insert(sizes, { w = size[1], h = size[2] })
		end
		-- CM2-SHOPAPPEAL-c Amendment 2: the real Studio inputs (phone 666x374 = gui 666x295 under a 58 px top bar; desktop).
		table.insert(sizes, { w = 666, h = 295, topbar = { rise = 58, left = 200, right = 666 } })
		table.insert(sizes, { w = 1564, h = 672, topbar = { rise = 58, left = 200, right = 1564 } })
		for _, size in ipairs(sizes) do
			local m = UiTheme.metrics(size.w, size.h, size.topbar)
			local placed = UiTheme.socialToastLayout(m)
			local label = string.format("%dx%d", size.w, size.h)
			local frame = placed.frame
			assert(frame.w > 0 and frame.h > 0, label .. ": empty toast")
			assert(UiTheme.inside(frame, m.width, m.height), label .. ": toast off screen")
			local hud = UiTheme.hudLayout(m, 4)
			assert(not UiTheme.overlaps(frame, hud.rail), label .. ": toast on the rail")
			assert(not UiTheme.overlaps(frame, hud.sign), label .. ": toast on the sign")
			assert(not UiTheme.overlaps(frame, UiTheme.hudLayout(m, 0).toast), label .. ": toast on the toast row")
			-- CM2-SHOPAPPEAL-c Amendment 2: the toast never covers the HUD "+" tap area.
			local l0 = UiTheme.hudLayout(m, 4)
			local plus = {
				x = l0.hud.x + l0.cashPlusHit.x,
				y = l0.hud.y + l0.cashPlusHit.y,
				w = l0.cashPlusHit.w,
				h = l0.cashPlusHit.h,
			}
			assert(not UiTheme.overlaps(frame, plus), label .. ": toast on the +")
			assert(UiTheme.inside(placed.icon, frame.w, frame.h), label .. ": icon outside")
			assert(UiTheme.inside(placed.text, frame.w, frame.h), label .. ": text outside")
		end
	end)

	-- CM2-SHOPAPPEAL-c: the buyer's celebration card at the offer popup sizes: clear of the HUD, a 44 px action,
	-- picture, title, close and action apart.
	t.test("celebration card", function()
		local sizes = {}
		for _, size in ipairs(MATRIX) do
			table.insert(sizes, { w = size.w, h = size.h })
		end
		for _, size in ipairs(PHONES) do
			table.insert(sizes, { w = size[1], h = size[2] })
		end
		for _, size in ipairs(sizes) do
			local m = UiTheme.metrics(size.w, size.h)
			local label = string.format("%dx%d", size.w, size.h)
			local placed = assert(UiTheme.celebrationLayout(m), label .. ": no celebration layout")
			local o = UiTheme.festiveOutset(m)
			local frame = placed.frame
			local grown = { x = frame.x - o, y = frame.y - o, w = frame.w + 2 * o, h = frame.h + 2 * o }
			assert(UiTheme.inside(grown, m.width, m.height), label .. ": card off screen")
			local hud = UiTheme.hudLayout(m, 4)
			assert(not UiTheme.overlaps(grown, hud.rail), label .. ": card on the rail")
			assert(not UiTheme.overlaps(grown, hud.sign), label .. ": card on the sign")
			assert(not UiTheme.overlaps(grown, UiTheme.hudLayout(m, 0).toast), label .. ": card on the toast row")
			for _, card in ipairs(UiTheme.miniCardBoxes(m, 3)) do
				assert(not UiTheme.overlaps(grown, card), label .. ": card on a mini card")
			end
			assert(placed.action.h >= UiTheme.MinTouch, label .. ": action below 44 px")
			local pad = UiTheme.PurchaseCelebration.pad
			local content = { x = 0, y = 0, w = frame.w - 2 * pad, h = frame.h - 2 * pad }
			local parts = { placed.picture, placed.title, placed.close, placed.action }
			for index, part in ipairs(parts) do
				assert(part.w > 0 and part.h > 0, label .. ": empty part " .. index)
				assert(UiTheme.contains(content, part, 0), label .. ": part outside " .. index)
				for other = index + 1, #parts do
					assert(
						not UiTheme.overlaps(part, parts[other]),
						label .. ": parts overlap " .. index .. "/" .. other
					)
				end
			end
		end
	end)

	-- CM2-HOTFIX1-A: the deliver line fits every screen below the toast row; the goal bar stays inside the card.
	t.test("deliver line and goal bar fit", function()
		for _, size in ipairs(MATRIX) do
			local m = UiTheme.metrics(size.w, size.h)
			local layout = UiTheme.hudLayout(m, 4)
			local line = UiTheme.deliverLine(m)
			expect.truthy(line.w > 0)
			expect.truthy(UiTheme.inside(line, size.w, size.h))
			expect.falsy(UiTheme.overlaps(line, layout.toast))
			expect.falsy(UiTheme.overlaps(line, layout.rail))
			local toast = layout.toast
			local bar = UiTheme.goalBar(toast.w, toast.h)
			expect.truthy(toast.h - (bar.y + bar.h) >= UiTheme.Skin.lip + 4)
			expect.truthy(toast.h - UiTheme.goalTextBottom() >= 20)
		end
	end)

	-- CM2-HOTFIX1-B: Lot Manager tab icon ~45 px and text up to 30 px on PC; phone icons inside the tiles.
	t.test("Lot Manager tab icon and text size", function()
		local pc = UiTheme.metrics(1920, 1080)
		local pcLayout = UiTheme.managerLayout(pc, UiTheme.hudLayout(pc, 4).manager)
		expect.truthy(pcLayout.tabIcon >= 40 and pcLayout.tabIcon <= 48)
		expect.truthy(pcLayout.tabText >= 28 and pcLayout.tabText <= 32)
		for _, size in ipairs(MATRIX) do
			local m = UiTheme.metrics(size.w, size.h)
			local inner = UiTheme.managerLayout(m, UiTheme.hudLayout(m, 4).manager)
			for _, tab in ipairs(inner.tabs) do
				if m.compact then
					expect.truthy(inner.tabIcon + 16 <= tab.w)
					expect.truthy(inner.tabIcon + 16 <= tab.h)
					expect.truthy(inner.tabIcon >= 16)
				else
					expect.truthy(UiTheme.Icon.pad + inner.tabIcon + UiTheme.Icon.gap + 60 <= tab.w)
					expect.truthy(inner.tabIcon + 8 <= tab.h)
				end
			end
		end
	end)

	-- CM2-HOTFIX1-B: the VIP window's dialog spec and its pending art with fallback glyphs.
	t.test("VIP window art and dialog", function()
		expect.truthy(UiTheme.Dialogs.Vip ~= nil)
		expect.equal(UiTheme.PendingArt.vipportrait, "art_vip_portrait")
		expect.equal(UiTheme.PendingArt.vipshop, "art_vip_shop")
		expect.equal(UiTheme.PendingArt.vipsendaway, "art_vip_send_away")
		expect.equal(UiTheme.IconFallback.vipportrait, "employees")
		expect.equal(UiTheme.IconFallback.vipshop, "shop")
		expect.equal(UiTheme.IconFallback.vipsendaway, "chevronleft")
	end)

	-- CM2-ART22: big button skins, the VIP portrait size and the daily tiles by state.
	t.test("ART22 button skins and VIP portrait", function()
		expect.equal(UiTheme.ArtSkins.btn_go, "art_btn_big_green")
		expect.equal(UiTheme.ArtSkins.btn_wood, "art_btn_big_wood")
		expect.equal(UiTheme.SkinFallback.btn_wood, nil)
		expect.truthy(UiTheme.VipPortraitIcon >= 56)
	end)

	t.test("ART22 daily tile pieces", function()
		local days = 7
		-- next day 3, claimable: days 1-2 claimed, 3 today, 4-6 plain, 7 the gift
		expect.equal(UiTheme.dailyTilePiece(1, 3, true, days), "art_day_tile_claimed")
		expect.equal(UiTheme.dailyTilePiece(2, 3, true, days), "art_day_tile_claimed")
		expect.equal(UiTheme.dailyTilePiece(3, 3, true, days), "art_day_tile_today")
		expect.equal(UiTheme.dailyTilePiece(4, 3, true, days), "art_day_tile")
		expect.equal(UiTheme.dailyTilePiece(7, 3, true, days), "art_day_tile_big")
		-- not claimable: the next day is not highlighted
		expect.equal(UiTheme.dailyTilePiece(3, 3, false, days), "art_day_tile")
		-- day 7 to claim: today wins over the gift; claimed wins once past
		expect.equal(UiTheme.dailyTilePiece(7, 7, true, days), "art_day_tile_today")
		expect.equal(UiTheme.dailyTilePiece(7, 7, false, days), "art_day_tile_big")
		expect.equal(UiTheme.dailyTilePiece(6, 7, true, days), "art_day_tile_claimed")
		for _, piece in UiTheme.DailyTileArt do
			expect.equal(UiTheme.SkinFit[piece], true, piece)
		end
	end)

	t.test("ART22 fitted slice scale", function()
		-- a square 56 px tile draws the 352 px art at 56/352 on both axes (no stretched edge band)
		expect.equal(UiTheme.fitSliceScale(56, 56, 352, 352), 56 / 352)
		expect.equal(UiTheme.fitSliceScale(88, 88, 352, 352), 0.25)
		-- not square: the smaller fit wins
		expect.equal(UiTheme.fitSliceScale(80, 56, 352, 352), 56 / 352)
		expect.equal(UiTheme.fitSliceScale(0, 56, 352, 352), 0)
		expect.equal(UiTheme.fitSliceScale(56, 56, 0, 352), 0)
	end)

	-- CM2-AUDITFIX1a (AU-41): toast seconds by word count, clamped to 3..5.5.
	t.test("toast seconds", function()
		local function near(actual: number, expected: number)
			expect.truthy(math.abs(actual - expected) < 1e-9)
		end
		near(UiTheme.toastSeconds("Saved"), 3)
		near(UiTheme.toastSeconds("Double cash for 30 minutes!"), 3.4)
		near(UiTheme.toastSeconds("one two three four five six seven eight"), 4.8)
		near(UiTheme.toastSeconds(string.rep("word ", 20)), 5.5)
		-- Format codes and numbers are no words.
		near(UiTheme.toastSeconds("%d %s 12 trees sold today now"), 3.4)
	end)

	-- CM2-AUDITFIX1c (C-06): the claim count in the label (regular) or in the red circle (compact).
	t.test("rail count", function()
		local withCount, badge = UiTheme.railCount(false, 0)
		expect.equal(withCount, false)
		expect.equal(badge, nil)
		withCount, badge = UiTheme.railCount(false, 3)
		expect.equal(withCount, true)
		expect.equal(badge, nil)
		withCount, badge = UiTheme.railCount(true, 3)
		expect.equal(withCount, false)
		expect.equal(badge, "3")
		withCount, badge = UiTheme.railCount(true, 120)
		expect.equal(withCount, false)
		expect.equal(badge, "99")
		withCount, badge = UiTheme.railCount(true, 0)
		expect.equal(withCount, false)
		expect.equal(badge, nil)
	end)

	-- CM2-AUDITFIX1c (C-07): the lot picker's control hint by preferred input.
	t.test("plot picker hint key", function()
		expect.equal(UiTheme.plotPickerHintKey("KeyboardAndMouse"), "plotPickerHint")
		expect.equal(UiTheme.plotPickerHintKey("Gamepad"), "plotPickerHintGamepad")
		expect.equal(UiTheme.plotPickerHintKey("Touch"), "plotPickerHintTouch")
		expect.equal(UiTheme.plotPickerHintKey("Unknown"), "plotPickerHintTouch")
	end)

	-- CM2-AUDITFIX1c (C-02): the permanent goal card (the toast row) stays clear of the rail, the sign, the
	-- reminder cards, the boost chips and the storm banner.
	t.test("goal card clear at four sizes", function()
		for _, size in ipairs({ { 666, 316 }, { 666, 374 }, { 1280, 662 }, { 1920, 1022 } }) do
			local m = UiTheme.metrics(size[1], size[2])
			local layout = UiTheme.hudLayout(m, 4)
			local card = layout.toast
			local label = string.format("%dx%d", size[1], size[2])
			local others: { { name: string, box: UiTheme.Box } } = {
				{ name = "rail", box = layout.rail },
				{ name = "sign", box = layout.sign },
				{ name = "storm", box = UiTheme.stormBannerLayout(m).frame },
			}
			for index, mini in ipairs(UiTheme.miniCardBoxes(m, 2, 1)) do
				table.insert(others, { name = "mini" .. index, box = mini })
			end
			for _, count in ipairs({ 1, 2 }) do
				for index, chip in ipairs(UiTheme.boostChipLayout(m, count)) do
					table.insert(others, { name = string.format("chip%d/%d", index, count), box = chip.frame })
				end
			end
			for _, other in ipairs(others) do
				if UiTheme.overlaps(card, other.box) then
					error(string.format("%s: goal card overlaps %s", label, other.name))
				end
			end
		end
	end)
end
