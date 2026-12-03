--!strict
-- Shared layout pieces of the Lot Manager tabs (CM2-LMSTYLE-0, docs/plans/CM2-LMSTYLE-0.md), taken from the
-- Tree Supplier (CM2-UIREF-LMb): action row with pill, "i" button and status, a banner, cards with stepper
-- rows, a summary column (a bottom bar on narrow pages) and the details card. The builders create the
-- instances; the apply functions place them from the boxes of UiTheme.tabFrameLayout, tabListLayout,
-- tabRowLayout and tabSummaryLayout. Texts and names come from the tab; nothing here talks to the server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiKit = require(script.Parent.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiTheme = require(Shared:WaitForChild("UiTheme"))

export type Header = {
	actions: { TextButton },
	pill: TextLabel,
	info: TextButton,
	status: TextLabel,
	list: ScrollingFrame,
}
export type Banner = { frame: Frame, text: TextLabel, button: TextButton, limit: UITextSizeConstraint }
export type CardParts = { frame: Frame, name: TextLabel, tag: TextLabel }
export type StepperRow = {
	frame: Frame,
	well: Frame,
	qty: TextLabel,
	name: TextLabel,
	info: TextLabel,
	minus: TextButton,
	plus: TextButton,
	max: TextButton,
	extra: TextButton,
}
export type SummarySpec = {
	frameName: string,
	titleName: string,
	titleText: string,
	titleIcon: string,
	linesName: string,
	countName: string,
	totalName: string,
	secondaryName: string,
	secondaryText: string,
	primaryName: string,
	primaryText: string,
	recentTitleName: string,
	recentTitleText: string,
	recentPrefix: string,
	recentCount: number,
}
export type Summary = {
	frame: Frame,
	title: TextLabel,
	lines: TextLabel,
	count: TextLabel,
	total: TextLabel,
	secondary: TextButton,
	primary: TextButton,
	recentTitle: TextLabel,
	recent: { TextLabel },
}
export type InfoCard = { frame: Frame, text: TextLabel, limit: UITextSizeConstraint }

local TabLayout = {}

local INFO_TEXT_MIN = 10
local INFO_CARD_Z = 5

function TabLayout.place(item: GuiObject, placed: UiTheme.Box)
	item.Position = UDim2.fromOffset(placed.x, placed.y)
	item.Size = UDim2.fromOffset(placed.w, placed.h)
end
local place = TabLayout.place

-- The action row, the pill, the "i" button, the status line and the list that scrolls on its own.
function TabLayout.header(
	page: ScrollingFrame,
	actions: { { name: string, text: string } },
	pillName: string,
	infoName: string,
	statusName: string,
	listName: string
): Header
	local colors = UiKit.Colors
	-- The outline marks the active view (UiKit.setSelected), so it is not shown by colour alone.
	local actionButtons: { TextButton } = {}
	for _, action in ipairs(actions) do
		table.insert(actionButtons, UiKit.button(page, action.name, action.text, colors.Sand, 13))
	end

	-- The refresh countdown as a pill, and the "i" button that opens the details card.
	local pill = UiKit.label(page, pillName, "", 14)
	pill.TextXAlignment = Enum.TextXAlignment.Center
	UiKit.corner(pill, UiTheme.CornerRadius.Button)
	UiKit.setCardKind(pill, "tint", "Pine")
	local info = UiKit.button(page, infoName, "", colors.Sand, 14)
	info:SetAttribute("IconCenter", true)
	local status = UiKit.label(page, statusName, "", 14)
	status.Visible = false

	-- The list scrolls on its own; it is set up like the Page_* frames of the Lot Manager.
	local list = Instance.new("ScrollingFrame")
	list.Name = listName
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	UiKit.clipInset(list)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.CanvasSize = UDim2.new()
	list.Parent = page
	return { actions = actionButtons, pill = pill, info = info, status = status, list = list }
end

-- A band at the top of the list (the suggested order).
function TabLayout.banner(
	list: ScrollingFrame,
	name: string,
	textName: string,
	buttonName: string,
	buttonText: string
): Banner
	local colors = UiKit.Colors
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = colors.Pine
	frame.BorderSizePixel = 0
	frame.Parent = list
	UiKit.corner(frame, UiTheme.CornerRadius.Panel)
	local text = UiKit.label(frame, textName, "", 15)
	text.TextColor3 = colors.Cream
	text.FontFace = UiTheme.fontFace("Title")
	text.TextWrapped = true
	text.TextTruncate = Enum.TextTruncate.None
	text.TextYAlignment = Enum.TextYAlignment.Center
	local button = UiKit.button(frame, buttonName, buttonText, colors.Primary, 15)
	button.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = INFO_TEXT_MIN
	limit.MaxTextSize = UiTheme.TextSize.Title
	limit.Parent = button
	return { frame = frame, text = text, button = button, limit = limit }
end

-- One card with a title and a tag at the right; its rows are built by stepperRow.
function TabLayout.card(list: ScrollingFrame, name: string, title: string, tagText: string): CardParts
	local colors = UiKit.Colors
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = colors.Cream
	frame.BorderSizePixel = 0
	frame.Parent = list
	UiKit.corner(frame, UiTheme.CornerRadius.Panel)
	UiKit.setCardKind(frame, "card")
	local cardName = UiKit.label(frame, "Name", title, 20)
	cardName.FontFace = UiTheme.fontFace("Title")
	local tag = UiKit.label(frame, "Rarity", tagText, 14)
	tag.TextColor3 = colors.Muted
	tag.TextXAlignment = Enum.TextXAlignment.Right
	return { frame = frame, name = cardName, tag = tag }
end

-- One row of a card: name and info lines, a stepper (minus, quantity, plus), MAX and an extra button.
function TabLayout.stepperRow(card: Frame, name: string, title: string, maxText: string, extraName: string): StepperRow
	local colors = UiKit.Colors
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Parent = card
	-- The sand well sits behind the stepper.
	local well = Instance.new("Frame")
	well.Name = "StepWell"
	well.BackgroundColor3 = colors.Sand
	well.BorderSizePixel = 0
	well.ZIndex = 0
	well.Active = false
	well.Interactable = false
	well.Parent = frame
	UiKit.corner(well, UiTheme.CornerRadius.Button)
	UiKit.setCardKind(well, "well")
	local qty = UiKit.label(frame, "Qty", "0", 15)
	qty.TextXAlignment = Enum.TextXAlignment.Center
	local nameLabel = UiKit.label(frame, "Name", title, 15)
	nameLabel.FontFace = UiTheme.fontFace("Title")
	local info = UiKit.label(frame, "Info", "", 14)
	local minus = UiKit.button(frame, "Minus", "−", colors.Sand, 17)
	local plus = UiKit.button(frame, "Plus", "+", colors.Sand, 17)
	local max = UiKit.button(frame, "Max", maxText, colors.Sand, 13)
	local extra = UiKit.button(frame, extraName, "", colors.Primary, 12)
	return {
		frame = frame,
		well = well,
		qty = qty,
		name = nameLabel,
		info = info,
		minus = minus,
		plus = plus,
		max = max,
		extra = extra,
	}
end

-- The summary column (a bottom bar on narrow pages): title, lines, count, total, two buttons and recent entries.
function TabLayout.summary(page: ScrollingFrame, spec: SummarySpec): Summary
	local colors = UiKit.Colors
	local frame = Instance.new("Frame")
	frame.Name = spec.frameName
	frame.BackgroundColor3 = colors.Sand
	frame.BorderSizePixel = 0
	frame.ZIndex = 0
	frame.Active = false
	frame.Interactable = false
	frame.Parent = page
	UiKit.corner(frame, UiTheme.CornerRadius.Panel)
	UiKit.setCardKind(frame, "cardSand")
	local title = UiKit.label(page, spec.titleName, spec.titleText, 22)
	title.FontFace = UiTheme.fontFace("Title")
	UiKit.setIcon(title, spec.titleIcon, "left")
	local lines = UiKit.label(page, spec.linesName, "", 15)
	lines.TextWrapped = true
	lines.TextTruncate = Enum.TextTruncate.None
	lines.TextYAlignment = Enum.TextYAlignment.Top
	local count = UiKit.label(page, spec.countName, "", 15)
	local total = UiKit.label(page, spec.totalName, "", 32)
	total.FontFace = UiTheme.fontFace("Title")
	local secondary = UiKit.button(page, spec.secondaryName, spec.secondaryText, colors.Sand, 15)
	local primary = UiKit.button(page, spec.primaryName, spec.primaryText, colors.Primary, 22)

	local recentTitle = UiKit.label(page, spec.recentTitleName, spec.recentTitleText, 15)
	local recent: { TextLabel } = {}
	for index = 1, spec.recentCount do
		local label = UiKit.label(page, spec.recentPrefix .. index, "", 14)
		label.TextWrapped = true
		label.TextTruncate = Enum.TextTruncate.None
		recent[index] = label
	end
	return {
		frame = frame,
		title = title,
		lines = lines,
		count = count,
		total = total,
		secondary = secondary,
		primary = primary,
		recentTitle = recentTitle,
		recent = recent,
	}
end

-- The details card behind the "i" button.
function TabLayout.infoCard(page: ScrollingFrame, name: string, textName: string): InfoCard
	local colors = UiKit.Colors
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = colors.Sand
	frame.BorderSizePixel = 0
	frame.ZIndex = INFO_CARD_Z
	frame.Active = true
	frame.Visible = false
	frame.Parent = page
	UiKit.corner(frame, UiTheme.CornerRadius.Panel)
	UiKit.setCardKind(frame, "cardSand")
	local text = UiKit.label(frame, textName, "", 15)
	text.ZIndex = INFO_CARD_Z + 1
	text.Position = UDim2.fromOffset(12, 8)
	text.Size = UDim2.new(1, -24, 1, -16)
	text.TextWrapped = true
	text.TextScaled = true
	text.TextTruncate = Enum.TextTruncate.None
	text.TextYAlignment = Enum.TextYAlignment.Top
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = INFO_TEXT_MIN
	limit.MaxTextSize = UiTheme.TextSize.Body
	limit.Parent = text
	return { frame = frame, text = text, limit = limit }
end

function TabLayout.applyHeader(h: Header, f: UiTheme.TabFrameLayout, info: InfoCard)
	for index, button in ipairs(h.actions) do
		local box = f.actions[index]
		if box ~= nil then
			place(button, box)
		end
	end
	place(h.pill, f.pill)
	place(h.info, f.info)
	place(h.status, f.status)
	place(h.list, f.list)
	place(info.frame, f.infoCard)
	for _, button in ipairs(h.actions) do
		button.TextSize = f.textSize
	end
	h.pill.TextSize = f.textSize
	h.status.TextSize = f.textSize
	info.limit.MaxTextSize = f.textSize
end

-- The summary column (wide) or the bottom bar (narrow); `showButtons` shows the total and both buttons.
-- Returns whether the recent entries are listed in the column.
function TabLayout.applySummary(
	s: Summary,
	f: UiTheme.TabFrameLayout,
	m: UiTheme.Metrics,
	showButtons: boolean
): boolean
	local column = f.summary
	local bar = f.bar
	local recentInColumn = false
	s.frame.Visible = column ~= nil
	for _, item in ipairs({ s.title, s.lines, s.count }) do
		item.Visible = column ~= nil
	end
	s.total.Visible = showButtons
	s.secondary.Visible = showButtons
	s.primary.Visible = showButtons
	if column ~= nil then
		local layout = UiTheme.tabSummaryLayout(m, math.floor(column.w), math.floor(column.h))
		local function inColumn(placed: UiTheme.Box): UiTheme.Box
			return { x = column.x + placed.x, y = column.y + placed.y, w = placed.w, h = placed.h }
		end
		place(s.frame, column)
		place(s.title, inColumn(layout.title))
		place(s.lines, inColumn(layout.lines))
		place(s.count, inColumn(layout.count))
		place(s.total, inColumn(layout.total))
		place(s.secondary, inColumn(layout.secondary))
		place(s.primary, inColumn(layout.primary))
		s.title.TextSize = layout.titleSize
		s.lines.TextSize = f.textSize
		s.count.TextSize = f.textSize
		s.total.TextSize = layout.totalSize
		s.secondary.TextSize = f.textSize
		s.primary.TextSize = layout.buttonSize
		local recentTitle = layout.recentTitle
		if recentTitle ~= nil then
			recentInColumn = true
			place(s.recentTitle, inColumn(recentTitle))
			s.recentTitle.TextSize = f.textSize
			for index, label in ipairs(s.recent) do
				local box = layout.recent[index]
				if box ~= nil then
					place(label, inColumn(box))
					label.TextSize = f.textSize
				end
			end
		end
	elseif bar ~= nil and f.barTotal ~= nil and f.barSecondary ~= nil and f.barPrimary ~= nil then
		place(s.total, f.barTotal)
		place(s.secondary, f.barSecondary)
		place(s.primary, f.barPrimary)
		s.total.TextSize = f.barTotalSize
		s.secondary.TextSize = f.textSize
		s.primary.TextSize = f.textSize
	end
	return recentInColumn
end

-- The list width inside its clip padding and scroll bar.
function TabLayout.listWidth(h: Header, f: UiTheme.TabFrameLayout): number
	local sides = UiTheme.clipPadding(h.list.ScrollBarThickness)
	return math.max(0, math.floor(f.list.w) - sides.left - sides.right)
end

function TabLayout.applyBanner(b: Banner, l: UiTheme.TabListLayout, textSize: number)
	b.frame.Visible = l.banner ~= nil
	local frameBox, buttonBox, textBox = l.banner, l.bannerButton, l.bannerText
	if frameBox ~= nil and buttonBox ~= nil and textBox ~= nil then
		place(b.frame, frameBox)
		place(b.button, buttonBox)
		place(b.text, textBox)
		b.text.TextSize = textSize
		b.limit.MaxTextSize = l.bannerTextMax
	end
end

function TabLayout.applyCard(c: CardParts, l: UiTheme.TabListLayout, index: number, listWidth: number, textSize: number)
	c.frame.Position = UDim2.fromOffset(0, l.cardsTop + (index - 1) * l.cardPitch)
	c.frame.Size = UDim2.fromOffset(listWidth, l.cardHeight)
	place(c.name, l.name)
	place(c.tag, l.tag)
	c.name.TextSize = l.nameSize
	c.tag.TextSize = textSize
end

-- The row frame and its controls from `rl` (UiTheme.tabRowLayout); the picture and demand badge stay with the tab.
function TabLayout.applyRow(
	r: StepperRow,
	rl: UiTheme.TabRowLayout,
	l: UiTheme.TabListLayout,
	rowIndex: number,
	rowWidth: number,
	textSize: number
)
	r.frame.Position = UDim2.fromOffset(l.pad, l.header + (rowIndex - 1) * l.rowPitch)
	r.frame.Size = UDim2.fromOffset(rowWidth, l.rowHeight)
	place(r.name, rl.nameLine)
	place(r.info, rl.infoLine)
	place(r.minus, rl.minus)
	place(r.qty, rl.qty)
	place(r.plus, rl.plus)
	place(r.max, rl.max)
	place(r.well, {
		x = rl.minus.x - 2,
		y = rl.minus.y - 2,
		w = rl.plus.x + rl.plus.w - rl.minus.x + 4,
		h = rl.minus.h + 4,
	})
	if rl.extra then
		place(r.extra, rl.extra)
	end
	r.name.TextSize = rl.textSize
	r.info.TextSize = rl.textSize
	r.minus.TextSize = l.stepSize
	r.plus.TextSize = l.stepSize
	r.qty.TextSize = l.qtySize
	r.max.TextSize = textSize
	r.extra.TextSize = textSize
end

-- Connects the layout hook once per tab: the ScreenGui metrics and the page size; without a ScreenGui (headless
-- or detached pages) the layout runs once with the 1920x1080 metrics.
function TabLayout.onLayout(page: ScrollingFrame, apply: (UiTheme.Metrics) -> ())
	local gui = page:FindFirstAncestorOfClass("ScreenGui")
	if gui then
		UiKit.onLayout(gui, apply)
		page:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			apply(UiTheme.metrics(gui.AbsoluteSize.X, gui.AbsoluteSize.Y))
		end)
	else
		apply(UiTheme.metrics(1920, 1080))
	end
end

return TabLayout
