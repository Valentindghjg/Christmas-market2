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
	-- CM2-UI3; no phone box may exceed these (22a3 (a)). CM2-KID2 re-based hud and the rail6/rail8 widths on the
	-- 258 px strip: the narrower sign leaves the phone overflow row more room.
	local PHONES = { { 667, 317 }, { 780, 302 }, { 750, 332 }, { 666, 374 }, { 780, 281 } }
	local BASELINE = {
		["667x317"] = {
			manager = { 651, 301 },
			hud = { 258, 74 },
			toast = { 387, 44 },
			actionBar = { 233, 44 },
			rail6 = { 362, 205 },
			rail8 = { 124, 205 },
			stocking = { 333, 154 },
			tutorial = { 387, 56 },
			tutorialDocked = { 116, 56 },
			Advent = { 651, 301 },
			DeleteConfirm = { 651, 301 },
			Event = { 651, 301 },
			Finder = { 651, 301 },
			Music = { 466, 253 },
			Picker = { 651, 301 },
			Quests = { 651, 301 },
			Shop = { 651, 301 },
			Team = { 651, 301 },
			plotPanel = { 520, 176 },
			plotConfirm = { 360, 120 },
		},
		["780x302"] = {
			manager = { 764, 286 },
			hud = { 258, 74 },
			toast = { 460, 44 },
			actionBar = { 273, 44 },
			rail6 = { 362, 188 },
			rail8 = { 490, 190 },
			stocking = { 390, 154 },
			tutorial = { 500, 56 },
			tutorialDocked = { 116, 56 },
			Advent = { 760, 286 },
			DeleteConfirm = { 760, 286 },
			Event = { 760, 286 },
			Finder = { 760, 286 },
			Music = { 546, 241 },
			Picker = { 760, 286 },
			Quests = { 760, 286 },
			Shop = { 760, 286 },
			Team = { 760, 286 },
			plotPanel = { 520, 176 },
			plotConfirm = { 360, 120 },
		},
		["750x332"] = {
			manager = { 734, 316 },
			hud = { 258, 74 },
			toast = { 460, 44 },
			actionBar = { 262, 44 },
			rail6 = { 362, 188 },
			rail8 = { 462, 220 },
			stocking = { 375, 154 },
			tutorial = { 470, 56 },
			tutorialDocked = { 116, 56 },
			Advent = { 734, 316 },
			DeleteConfirm = { 734, 316 },
			Event = { 734, 316 },
			Finder = { 734, 316 },
			Music = { 525, 265 },
			Picker = { 734, 316 },
			Quests = { 734, 316 },
			Shop = { 734, 316 },
			Team = { 734, 316 },
			plotPanel = { 520, 176 },
			plotConfirm = { 360, 120 },
		},
		["666x374"] = {
			manager = { 650, 358 },
			hud = { 258, 74 },
			toast = { 386, 44 },
			actionBar = { 233, 44 },
			rail6 = { 240, 236 },
			rail8 = { 376, 262 },
			stocking = { 333, 154 },
			tutorial = { 386, 56 },
			tutorialDocked = { 116, 56 },
			Advent = { 650, 358 },
			DeleteConfirm = { 650, 358 },
			Event = { 650, 358 },
			Finder = { 650, 358 },
			Music = { 466, 299 },
			Picker = { 650, 358 },
			Quests = { 650, 358 },
			Shop = { 650, 358 },
			Team = { 650, 358 },
			plotPanel = { 520, 176 },
			plotConfirm = { 360, 120 },
		},
		["780x281"] = {
			manager = { 764, 265 },
			hud = { 258, 74 },
			toast = { 460, 44 },
			actionBar = { 273, 44 },
			rail6 = { 484, 169 },
			rail8 = { 124, 169 },
			stocking = { 390, 154 },
			tutorial = { 500, 56 },
			tutorialDocked = { 116, 56 },
			Advent = { 760, 265 },
			DeleteConfirm = { 760, 265 },
			Event = { 760, 265 },
			Finder = { 760, 265 },
			Music = { 546, 224 },
			Picker = { 760, 265 },
			Quests = { 760, 265 },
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
		for _, id in ipairs({ "Bay", "DisplayTree", "CarNumber", "PickupOrder", "Speech" }) do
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
		noNegativeSize(layout.status)
		noNegativeSize(layout.rail)
		noNegativeSize(layout.toast)
		noNegativeSize(layout.actionBar)
		noNegativeSize(layout.manager)
		for _, chip in ipairs(layout.chips) do
			noNegativeSize(chip.box)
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
			local status = absolute(layout.hud, layout.status)
			local boxes = {
				hud = layout.hud,
				status = status,
				rail = layout.rail,
				toast = layout.toast,
				actionBar = layout.actionBar,
			}
			for _, b in pairs(boxes) do
				expect.truthy(UiTheme.inside(b, size.w, size.h))
			end
			-- The status line sits inside the HUD strip; the other areas never share pixels.
			local separate = { "hud", "rail", "toast", "actionBar" }
			for first = 1, #separate do
				for second = first + 1, #separate do
					expect.falsy(UiTheme.overlaps(boxes[separate[first]], boxes[separate[second]]))
				end
			end
			expect.truthy(UiTheme.inside(status, layout.hud.x + layout.hud.w, layout.hud.y + layout.hud.h))
			local ids = {}
			for index, chip in ipairs(layout.chips) do
				ids[chip.id] = true
				local placed = absolute(layout.hud, chip.box)
				expect.truthy(UiTheme.inside(placed, size.w, size.h))
				expect.falsy(UiTheme.overlaps(placed, status))
				for other = index + 1, #layout.chips do
					expect.falsy(UiTheme.overlaps(placed, absolute(layout.hud, layout.chips[other].box)))
				end
			end
			expect.truthy(ids.Cash)
			expect.falsy(ids.Reputation)
			expect.falsy(ids.Lot)
			expect.truthy(ids.Day)
			if m.compact then
				expect.truthy(layout.rail.y + layout.rail.h <= size.h - 96)
			end
		end
	end)

	t.test("scrolls the rail instead of overflowing", function()
		local phone = UiTheme.metrics(667, 317)
		local crowded = UiTheme.hudLayout(phone, 8)
		expect.truthy(crowded.railScrolls)
		expect.equal(crowded.rail.h, phone.railMaxHeight)
		for _, size in ipairs(MATRIX) do
			local m = UiTheme.metrics(size.w, size.h)
			if m.compact then
				expect.falsy(UiTheme.hudLayout(m, 4).railScrolls)
			end
		end
	end)

	-- CM2-UVF13: every rail button (FinderButton is the fifth, rail order 70) stays a 44 px touch
	-- target, ends above the thumbstick ring (top 93 px above the GUI bottom) and clear of the HUD.
	t.test("keeps every phone rail button above the thumbstick", function()
		local sizes = { { w = 666, h = 316 }, { w = 667, h = 317 } }
		for _, size in ipairs(MATRIX) do
			if size.compact then
				table.insert(sizes, size)
			end
		end
		expect.equal(UiTheme.metrics(666, 316).railMaxHeight, 204)
		for _, size in ipairs(sizes) do
			local m = UiTheme.metrics(size.w, size.h)
			expect.truthy(m.compact)
			for count = 1, 5 do
				local layout = UiTheme.hudLayout(m, count)
				expect.equal(#layout.railButtons, count)
				expect.falsy(layout.railScrolls)
				local placed = {}
				for index, relative in ipairs(layout.railButtons) do
					local b = absolute(layout.rail, relative)
					expect.truthy(b.h >= 44)
					expect.truthy(b.w >= 72)
					expect.truthy(b.x >= layout.rail.x)
					expect.truthy(b.y >= layout.rail.y)
					expect.truthy(b.x + b.w <= layout.rail.x + layout.rail.w)
					expect.truthy(b.y + b.h <= layout.rail.y + layout.rail.h)
					expect.truthy(b.y + b.h <= size.h - 93 - 8)
					expect.truthy(b.x + b.w <= layout.hud.x - 8)
					expect.falsy(UiTheme.overlaps(b, layout.hud))
					expect.falsy(UiTheme.overlaps(b, layout.toast))
					for _, other in ipairs(placed) do
						expect.falsy(UiTheme.overlaps(b, other))
					end
					table.insert(placed, b)
					expect.truthy(index <= count)
				end
			end
		end
		local layout = UiTheme.hudLayout(UiTheme.metrics(666, 316), 5)
		expect.equal(layout.railButtons[5].x, 122)
		expect.equal(layout.railButtons[5].y, 0)
		expect.equal(layout.railButtons[5].w, 118)
		expect.equal(layout.railButtons[5].h, 44)
		expect.equal(layout.rail.x, 8)
		expect.equal(layout.rail.y, 8)
		expect.equal(layout.rail.w, 240)
		expect.equal(layout.rail.h, 188)
	end)

	-- CM2-HUDSIGN: the status sign (frame + snow) keeps the right margin and may rise into the top-bar row.
	local function signSizes(): { { number } }
		local list: { { number } } = { { 1920, 1080 }, { 1366, 768 }, { 1024, 710 } }
		for _, size in ipairs(MATRIX) do
			table.insert(list, { size.w, size.h })
		end
		for _, size in ipairs(PHONES) do
			table.insert(list, { size[1], size[2] })
		end
		return list
	end

	local function expectSignClear(m: UiTheme.Metrics, sign: UiTheme.Box, label: string)
		local layout = UiTheme.hudLayout(m, 5)
		local function clear(item: UiTheme.Box, name: string)
			if UiTheme.overlaps(item, sign) then
				error(label .. " " .. name)
			end
		end
		clear(layout.toast, "toast")
		if layout.toast.y < sign.y + sign.h + 4 then
			error(label .. " toast gap")
		end
		for i, card in ipairs(UiTheme.miniCardBoxes(m, 2)) do
			clear(card, "card" .. i)
		end
		clear(layout.rail, "rail")
		for i, b in ipairs(layout.railButtons) do
			clear({ x = layout.rail.x + b.x, y = layout.rail.y + b.y, w = b.w, h = b.h }, "railButton" .. i)
		end
	end

	t.test("status sign keeps the right margin", function()
		for _, size in ipairs(signSizes()) do
			local m = UiTheme.metrics(size[1], size[2])
			local layout = UiTheme.hudLayout(m, 0)
			local sign = layout.sign
			local side = UiTheme.signOutset(m.compact)
			expect.equal(sign.x + sign.w, m.width - m.margin)
			expect.equal(sign.y, m.margin - side)
			expect.equal(layout.hud.y, m.margin)
			expect.equal(sign.w, layout.hud.w + 2 * side)
			expect.truthy(sign.x >= 0)
			expectSignClear(m, sign, string.format("%dx%d plain", size[1], size[2]))
		end
	end)

	t.test("status sign rises into the free top-bar row", function()
		for _, size in ipairs(signSizes()) do
			local w, h = size[1], size[2]
			local rise = if UiTheme.metrics(w, h).compact then 44 else 58
			local m = UiTheme.metrics(w, h, { rise = rise, left = 160, right = w })
			local sign = UiTheme.hudLayout(m, 0).sign
			expect.equal(sign.y, m.margin - rise)
			expect.equal(sign.x + sign.w, m.width - m.margin)
			expect.truthy(sign.x >= 160 + 8)
			expectSignClear(m, sign, string.format("%dx%d raised", w, h))
			local plainToast = UiTheme.hudLayout(UiTheme.metrics(w, h), 0).toast
			local toast = UiTheme.hudLayout(m, 0).toast
			expect.equal(toast.x, plainToast.x)
			expect.equal(toast.y, plainToast.y)
		end
		local plain = UiTheme.metrics(1920, 1080)
		local signX = UiTheme.hudLayout(plain, 0).sign.x
		local narrow = UiTheme.metrics(1920, 1080, { rise = 58, left = 160, right = 1920 - 40 })
		expect.equal(UiTheme.hudLayout(narrow, 0).hud.y, narrow.margin)
		expect.equal(UiTheme.hudLayout(narrow, 0).sign.y, narrow.margin - 12)
		local blocked = UiTheme.metrics(1920, 1080, { rise = 58, left = signX, right = 1920 })
		expect.equal(UiTheme.hudLayout(blocked, 0).hud.y, blocked.margin)
		expect.equal(UiTheme.hudLayout(blocked, 0).sign.y, blocked.margin - 12)
	end)

	-- CM2-UIFIX: the desktop rail keeps RailInset (6 px) round its buttons.
	t.test("keeps the regular rail as one column", function()
		for _, size in ipairs({ { w = 1920, h = 1022 }, { w = 1024, h = 710 } }) do
			local m = UiTheme.metrics(size.w, size.h)
			for count = 1, 5 do
				local layout = UiTheme.hudLayout(m, count)
				expect.equal(layout.rail.w, m.railWidth)
				expect.equal(layout.rail.h, count * 44 + (count - 1) * m.railGap + 12)
				for index = 1, count do
					local b = layout.railButtons[index]
					expect.equal(b.x, 6)
					expect.equal(b.y, 6 + (index - 1) * (44 + m.railGap))
					expect.equal(b.w, m.railWidth - 12)
					expect.equal(b.h, 44)
				end
			end
		end
	end)

	-- CM2-UIFIX: no desktop rail button, its Border stroke or its hover scale reaches the rail edge.
	t.test("keeps desktop rail buttons and strokes inside the rail", function()
		for _, size in ipairs(MATRIX) do
			local m = UiTheme.metrics(size.w, size.h)
			if not m.compact then
				for count = 1, 9 do
					local layout = UiTheme.hudLayout(m, count)
					for _, relative in ipairs(layout.railButtons) do
						local b = absolute(layout.rail, relative)
						expect.truthy(b.x >= m.margin + UiTheme.RailInset)
						local grow = UiTheme.Style.StrokeControl + math.ceil(0.025 * b.w)
						local grown = { x = b.x - grow, y = b.y - grow, w = b.w + 2 * grow, h = b.h + 2 * grow }
						if layout.railScrolls then
							-- x stays clear of the scroll bar; the canvas holds the grown button vertically.
							expect.truthy(grown.x >= layout.rail.x)
							expect.truthy(grown.x + grown.w <= layout.rail.x + layout.rail.w - UiTheme.RailScrollBar)
							local canvasY = grown.y - layout.rail.y
							expect.truthy(canvasY >= 0 and canvasY + grown.h <= layout.railCanvas)
						else
							expect.truthy(UiTheme.contains(layout.rail, grown, 0))
						end
					end
				end
			end
		end
	end)

	-- CM2-KID2 F1: a short phone rail keeps RailInset, so no stroke or hover growth leaves it.
	t.test("keeps a short phone rail's strokes inside the rail", function()
		for _, size in ipairs({ { 666, 354 }, { 665, 296 }, { 667, 317 } }) do
			local m = UiTheme.metrics(size[1], size[2])
			expect.truthy(m.compact)
			for count = 1, 3 do
				local layout = UiTheme.hudLayout(m, count)
				expect.falsy(layout.railScrolls)
				for _, relative in ipairs(layout.railButtons) do
					expect.equal(relative.x, UiTheme.RailInset)
					local b = absolute(layout.rail, relative)
					local grow = UiTheme.Style.StrokeControl + math.ceil(0.025 * b.w)
					local grown = { x = b.x - grow, y = b.y - grow, w = b.w + 2 * grow, h = b.h + 2 * grow }
					expect.truthy(UiTheme.contains(layout.rail, grown, 0))
				end
			end
		end
	end)

	-- CM2-V2-HIDE: nine desktop buttons scroll at 1564x554 with 130 px buttons and an explicit canvas.
	t.test("lays out nine rail buttons on desktop", function()
		local layout = UiTheme.hudLayout(UiTheme.metrics(1564, 554), 9)
		expect.equal(layout.rail.x, 12)
		expect.equal(layout.rail.y, 166)
		expect.equal(layout.rail.w, 148)
		expect.equal(layout.rail.h, 376)
		expect.truthy(layout.railScrolls)
		for _, b in ipairs(layout.railButtons) do
			expect.equal(b.x, 6)
			expect.equal(b.w, 130)
		end
		expect.equal(layout.railCanvas, 456)
		local last = layout.railButtons[9]
		expect.equal(last.y + 44 + 6, 456)
		for _, size in ipairs({ { w = 1920, h = 1022 }, { w = 1024, h = 710 } }) do
			local roomy = UiTheme.hudLayout(UiTheme.metrics(size.w, size.h), 9)
			expect.falsy(roomy.railScrolls)
			expect.equal(roomy.railButtons[1].w, 136)
			expect.equal(roomy.railCanvas, roomy.rail.h)
			expect.equal(roomy.railCanvas, 456)
		end
		local one = UiTheme.hudLayout(UiTheme.metrics(1564, 554), 1)
		expect.falsy(one.railScrolls)
		expect.equal(one.railCanvas, one.rail.h)
		expect.equal(one.railCanvas, 56)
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

	-- CM2-V2-HIDE: nine phone buttons stay reachable whether the rail scrolls or not.
	t.test("keeps nine phone rail buttons reachable", function()
		for _, size in ipairs(PHONES) do
			local m = UiTheme.metrics(size[1], size[2])
			local layout = UiTheme.hudLayout(m, 9)
			for _, b in ipairs(layout.railButtons) do
				expect.equal(b.h, 44)
				expect.truthy(b.x >= 0)
				if layout.railScrolls then
					expect.truthy(b.x + b.w <= layout.rail.w - UiTheme.RailScrollBar)
					expect.truthy(b.y + b.h <= layout.railCanvas)
				else
					expect.truthy(UiTheme.contains({ x = 0, y = 0, w = layout.rail.w, h = layout.rail.h }, b, 0))
				end
			end
			if layout.railScrolls then
				expect.equal(layout.railCanvas, 9 * 44 + 8 * m.railGap)
			end
		end
	end)

	-- CM2-V2-HIDE A1: the scroll bar is subtracted once from the frame's box.
	t.test("fits scrolled rail strokes clear of the bar", function()
		local outer = { x = 12, y = 166, w = 148, h = 376 }
		local function fits(x, y, w, bar)
			return UiTheme.fitsScroll(outer, { x = x, y = y, w = w, h = 54 }, bar, 30, 406)
		end
		expect.truthy(fits(13, 137, 140, 4))
		expect.truthy(fits(13, 487, 140, 4))
		expect.falsy(fits(13, 137, 144, 4))
		expect.falsy(fits(13, 135, 140, 4))
		expect.falsy(fits(13, 490, 140, 4))
		expect.truthy(fits(13, 137, 147, 0))
	end)

	-- CM2-UIFIX: the save status is a plate under the chips, 8 px below them.
	t.test("puts the save status below the chips", function()
		for _, size in ipairs(MATRIX) do
			local m = UiTheme.metrics(size.w, size.h)
			local layout = UiTheme.hudLayout(m, 4)
			local status = absolute(layout.hud, layout.status)
			expect.truthy(layout.status.y >= 36 + 8)
			expect.truthy(UiTheme.inside(status, layout.hud.x + layout.hud.w, layout.hud.y + layout.hud.h))
			expect.truthy(UiTheme.inside(status, size.w, size.h))
			for _, chip in ipairs(layout.chips) do
				expect.falsy(UiTheme.overlaps(status, absolute(layout.hud, chip.box)))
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
			if not m.compact then
				expect.falsy(UiTheme.overlaps(layout.manager, layout.rail))
				expect.falsy(UiTheme.overlaps(layout.manager, layout.hud))
				expect.falsy(UiTheme.overlaps(layout.manager, absolute(layout.hud, layout.status)))
			end
			local inner = UiTheme.managerLayout(m, layout.manager)
			expect.falsy(inner.tabScrolls)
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
				expect.truthy(bar.frame.x >= math.floor(0.3 * w))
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
		expect.equal(pc.reason.h, 18)
		local regular = UiTheme.stockingBarLayout(UiTheme.metrics(720, 520))
		expect.truthy(regular.twoRows)
		expect.equal(regular.controls.SizeSmall.y, 52)
		expect.equal(regular.reason.h, 16)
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
				within(b, 44, 52)
			end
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
		expect.equal(table.concat(ids, ","), "Supplier,Pricing,Employees,Land")

		local pcMetrics = UiTheme.metrics(1920, 1022)
		local manager = UiTheme.hudLayout(pcMetrics, 0).manager
		expectBox(manager, 238, 94, 1600, 912)
		local inner = UiTheme.managerLayout(pcMetrics, manager)
		expectBox(inner.tabBar, 0, 56, 240, 832)
		expectBox(inner.body, 256, 56, 1320, 832)
		expectBox(inner.close, 1532, 0, 44, 44)
		expectBox(inner.cash, 1304, 0, 220, 44)
		expectBox(inner.company :: UiTheme.Box, 376, 0, 920, 44)
		for index, tab in ipairs(inner.tabs) do
			expectBox(tab, 0, (index - 1) * 132, 240, 120)
		end
		expect.falsy(inner.tabScrolls)
		expectBox(UiTheme.hudLayout(UiTheme.metrics(960, 542), 0).manager, 168, 94, 780, 436)

		local phone = UiTheme.metrics(844, 390)
		local phoneManager = UiTheme.hudLayout(phone, 0).manager
		expectBox(phoneManager, 8, 8, 828, 374)
		local phoneInner = UiTheme.managerLayout(phone, phoneManager)
		for index, tab in ipairs(phoneInner.tabs) do
			expectBox(tab, 0, (index - 1) * 58, 52, 52)
		end
		expectBox(phoneInner.body, 58, 50, 758, 312)
		expectBox(phoneInner.cash, 656, 0, 110, 44)
		expectBox(phoneInner.company :: UiTheme.Box, 196, 0, 454, 44)
		expect.falsy(phoneInner.tabScrolls)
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
		expectBox(buyRow.nameLine, 72, 4, 418, 38)
		expectBox(buyRow.picture, 8, 14, 56, 56)
		expect.equal(buyRow.height, 84)
		expect.equal(buyRow.sell, nil)
		local sellRow = UiTheme.supplierSizeRowLayout(856, true, true)
		expectBox(sellRow.sell :: UiTheme.Box, 728, 12, 120, 60)
		expect.equal(sellRow.arrow, nil)
		local compactRow = UiTheme.supplierSizeRowLayout(400, false, false)
		expect.equal(compactRow.height, 52)
		expectBox(compactRow.max, 340, 4, 56, 44)
		expectBox(compactRow.picture, 4, 8, 36, 36)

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
				elseif W < 600 then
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
	t.test("festive chrome clears the HUD", function()
		for _, size in ipairs(MATRIX) do
			if not size.compact then
				local m = UiTheme.metrics(size.w, size.h)
				local layout = UiTheme.hudLayout(m, 0)
				local o = UiTheme.festiveOutset(m)
				local grown = {
					x = layout.manager.x - o,
					y = layout.manager.y - o,
					w = layout.manager.w + 2 * o,
					h = layout.manager.h + 2 * o,
				}
				expect.falsy(UiTheme.overlaps(grown, layout.hud))
			end
		end
	end)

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
		expect.equal(UiTheme.lotManagerTabId("Catalog"), nil)
		expect.equal(UiTheme.lotManagerTabId(5), nil)
	end)

	t.test("Lot Manager tabs have icons", function()
		local UiAssets = require(Shared:WaitForChild("UiAssets"))
		for _, tab in ipairs(UiTheme.LotManagerTabs) do
			expect.truthy(tab.icon ~= nil)
			expect.truthy(UiAssets.Pieces["icon_" .. tostring(tab.icon)] ~= nil)
		end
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

	t.test("plaque clears the HUD", function()
		local f = UiTheme.Festive
		for _, size in ipairs(MATRIX) do
			if not size.compact then
				local m = UiTheme.metrics(size.w, size.h)
				local hud = UiTheme.hudLayout(m, 0).hud
				for _, entry in ipairs(windowFrames(m)) do
					-- The Lot Manager header plaque sits inside its frame (CM2-UIREF-LM).
					if entry.name ~= "manager" then
						local b = entry.box
						local half = f.plaqueMaxWidth / 2
						local plaque = {
							x = b.x + b.w / 2 - half,
							y = b.y - f.plaqueOverhang,
							w = f.plaqueMaxWidth,
							h = f.plaqueHeight,
						}
						expect.falsy(UiTheme.overlaps(plaque, hud))
					end
				end
			end
		end
	end)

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
		-- Phones keep their Shop footer.
		local phone = UiTheme.dialogLayout(UiTheme.metrics(667, 317), UiTheme.Dialogs.Shop)
		expect.truthy(phone.footer ~= nil)
		expect.equal(phone.footer.h, 52)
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

	t.test("HUD chips fill the strip", function()
		local layout = UiTheme.hudLayout(UiTheme.metrics(1920, 1022), 0)
		local widths = {}
		for _, chip in ipairs(layout.chips) do
			table.insert(widths, chip.box.w)
		end
		expect.equal(table.concat(widths, ","), "116,136")
		expect.equal(layout.hud.w, 258)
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
		-- Amendment 1: the wrapped rail at 780x281 pushes the popup below it.
		local wrapped = UiTheme.metrics(780, 281)
		local wrappedLayout = UiTheme.offerPopupLayout(wrapped)
		expect.truthy(wrappedLayout ~= nil)
		local wrappedRail = UiTheme.hudLayout(wrapped, 4).rail
		expect.truthy(
			assert(wrappedLayout, "offer popup layout").frame.y
				>= wrappedRail.y + wrappedRail.h + UiTheme.festiveOutset(wrapped)
		)
		expect.equal(UiTheme.offerPopupLayout(UiTheme.metrics(400, 200)), nil)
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

	t.test("Open pill clears the sign snow", function()
		expect.equal(UiTheme.signSnowClear(false), 12)
		expect.equal(UiTheme.signSnowClear(true), 6)
		-- CM2-KID2: the pill sits in the sign details, below the whole sign and its snow.
		for _, size in ipairs(MATRIX) do
			local m = UiTheme.metrics(size.w, size.h)
			local details = UiTheme.signDetailsLayout(m)
			local lot = absolute(details.frame, details.lot)
			expect.falsy(UiTheme.overlaps(lot, UiTheme.hudLayout(m, 6).sign))
			expect.truthy(lot.h >= 24)
		end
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
		expect.equal(
			table.concat(pages, ","),
			"ComputerBackButton=Settings,ComputerCloseButton=Main,ComputerSettingsButton=Main,"
				.. "FinderButton=Settings,LotManagerButton=Main,MusicButton=Settings,"
				.. "SavesButton=Settings,TeamButton=Settings"
		)
		local none = UiTheme.computerTrayLayout(UiTheme.metrics(667, 317), { x = 8, y = 8, w = 124, h = 140 }, 0)
		expect.equal(none.tray.w, 0)
		expect.equal(none.tray.h, 0)
		expect.equal(#none.buttons, 0)
		for _, size in ipairs(traySizes()) do
			local m = UiTheme.metrics(size[1], size[2])
			local layout = UiTheme.hudLayout(m, 4)
			for count = 1, 5 do
				local tray = UiTheme.computerTrayLayout(m, layout.rail, count)
				local label = string.format("%dx%d count %d", size[1], size[2], count)
				local function check(ok: boolean, what: string)
					if not ok then
						error(label .. " " .. what)
					end
				end
				check(#tray.buttons == count, "button count")
				check(UiTheme.inside(tray.tray, m.width, m.height), "tray on screen")
				check(not UiTheme.overlaps(tray.tray, layout.sign), "tray over sign")
				check(not UiTheme.overlaps(tray.tray, layout.rail), "tray over rail")
				for index, b in ipairs(tray.buttons) do
					check(b.h >= 44 and b.w >= 72, "touch size " .. index)
					check(UiTheme.inside(b, tray.tray.w, tray.tray.h), "button in tray " .. index)
					for other = index + 1, #tray.buttons do
						check(not UiTheme.overlaps(b, tray.buttons[other]), "buttons apart " .. index)
					end
				end
			end
		end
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
			local rail = UiTheme.hudLayout(m, 4).rail
			for _, count in { 3, 5 } do
				table.insert(panels, UiTheme.computerTrayLayout(m, rail, count).tray)
			end
			for index, panel in ipairs(panels) do
				local label = string.format("%dx%d panel %d", size[1], size[2], index)
				local garland = UiTheme.panelGarlandBox(panel, m.compact)
				if not garland then
					error(label .. " has no garland")
				end
				local function check(ok: boolean, what: string)
					if not ok then
						error(label .. " " .. what)
					end
				end
				check(garland.x >= 0 and garland.y >= 0, "on screen at the top left")
				check(garland.x + garland.w <= m.width, "on screen at the right")
				check(garland.h == (if m.compact then 10 else 20), "height " .. garland.h)
			end
		end
		expect.equal(UiTheme.panelGarlandBox({ x = 8, y = 8, w = 59, h = 100 }, false), nil)
	end)

	t.test("places the sign details under the sign", function()
		for _, size in ipairs(traySizes()) do
			local m = UiTheme.metrics(size[1], size[2])
			local layout = UiTheme.hudLayout(m, 3)
			local details = UiTheme.signDetailsLayout(m)
			expect.truthy(UiTheme.inside(details.frame, m.width, m.height))
			expect.falsy(UiTheme.overlaps(details.frame, layout.sign))
			expect.falsy(UiTheme.overlaps(details.frame, layout.rail))
			expect.truthy(details.frame.y >= layout.sign.y + layout.sign.h)
			local children = { details.reputation, details.lot, details.status }
			for index, child in ipairs(children) do
				expect.truthy(UiTheme.inside(child, details.frame.w, details.frame.h))
				for other = index + 1, #children do
					expect.falsy(UiTheme.overlaps(child, children[other]))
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
end
