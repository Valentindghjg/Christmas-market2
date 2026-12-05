--!strict
-- CM2-35b: the Analytics tab's chart (trees sold per day), best sellers, more stats and lot appeal, below the
-- stat grid; CM2-35c adds the Decorations block. Read-only: the texts come from LotStatsView.charts (the server summary), the boxes from
-- LotStatsView.chartsLayout. Instances are pooled (bars and sellers by index, rows by id), so reopening the
-- manager never grows the child count; the instance names are fixed for the Studio check "analyticsdiff".
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LotStatsView = require(Shared:WaitForChild("LotStatsView"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent.Parent:WaitForChild("UiKit") :: ModuleScript)
local StatGrid = require(script.Parent:WaitForChild("StatGrid") :: ModuleScript)
local TabLayout = require(script.Parent:WaitForChild("TabLayout") :: ModuleScript)

type Lbl = { label: TextLabel, limit: UITextSizeConstraint }
type BarParts = { bar: Frame, grad: UIGradient, value: Lbl, label: Lbl }
type SellerParts = { name: Lbl, count: Lbl, bar: Frame }
type RowParts = { label: Lbl, value: Lbl }
export type Handle = StatGrid.Extra & { setRange: (id: string) -> (), range: () -> string }

local AnalyticsCharts = {}

local TEXT_MIN = 10
local DEFAULT_RANGE = "week"
local BAR_Z = 2
local VALUE_Z = 3
local EMPTY_Z = 4
local BAR_RADIUS = 6

-- CM2-ANALYTICSBARS: a bar's top-to-bottom gradient, light at the top; today's bar is gold, the others pine.
local function barColors(today: boolean): ColorSequence
	local colors = UiKit.Colors
	local base = if today then colors.TabGold else colors.Pine
	local top = base:Lerp(colors.Snow, 0.28)
	return ColorSequence.new(top, base)
end

-- Module-local: the chosen range survives reopening the manager.
local currentRange = DEFAULT_RANGE

-- A TextScaled label whose size is capped by a UITextSizeConstraint (Min 10), like StatGrid's cells.
local function scaled(parent: Instance, name: string, align: Enum.TextXAlignment, title: boolean): Lbl
	local label = UiKit.label(parent, name, "", UiTheme.TextSize.Body)
	if title then
		label.FontFace = UiTheme.fontFace("Title")
	end
	label.TextXAlignment = align
	label.TextScaled = true
	label.Visible = false
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = TEXT_MIN
	limit.MaxTextSize = UiTheme.TextSize.Body
	limit.Parent = label
	return { label = label, limit = limit }
end

local function fill(parent: Instance, name: string, color: Color3, z: number, radius: number?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.ZIndex = z
	frame.Visible = false
	frame.Parent = parent
	if radius ~= nil then
		UiKit.corner(frame, radius)
	end
	return frame
end

local function put(lbl: Lbl, placed: UiTheme.Box, text: string, size: number, z: number?)
	TabLayout.place(lbl.label, placed)
	lbl.label.Text = text
	lbl.label.TextSize = size
	lbl.limit.MaxTextSize = size
	if z ~= nil then
		lbl.label.ZIndex = z
	end
	lbl.label.Visible = true
end

local function show(frame: Frame, placed: UiTheme.Box)
	TabLayout.place(frame, placed)
	frame.Visible = true
end

function AnalyticsCharts.create(page: ScrollingFrame): Handle
	local colors = UiKit.Colors
	local panel = UiTheme.CornerRadius.Panel
	local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

	local summary: any = nil
	local charts: LotStatsView.Charts? = nil
	local relayout: (() -> ())? = nil

	local chartTitle = scaled(page, "ChartTitle", LEFT, true)
	local chart = fill(page, "Chart", colors.Sand, 1, panel)
	local baseline = fill(page, "ChartBaseline", colors.Muted, 2, nil)
	local chartEmpty = scaled(page, "ChartEmpty", CENTER, false)
	chartEmpty.label.TextColor3 = colors.Muted
	local sellersTitle = scaled(page, "SellersTitle", LEFT, true)
	local sellersEmpty = scaled(page, "SellersEmpty", LEFT, false)
	sellersEmpty.label.TextColor3 = colors.Muted
	local moreTitle = scaled(page, "MoreTitle", LEFT, true)
	local appealTitle = scaled(page, "AppealTitle", LEFT, true)
	local appealValue = scaled(page, "AppealValue", RIGHT, true)
	local appealTrack = fill(page, "AppealTrack", colors.Sand, 1, panel)
	local appealFill = fill(page, "AppealFill", colors.Gold, 2, panel)
	local appealHint = scaled(page, "AppealHint", LEFT, false)
	appealHint.label.TextColor3 = colors.Muted
	-- CM2-35c: the Decorations block
	local decorTitle = scaled(page, "DecorTitle", LEFT, true)
	local decorValue = scaled(page, "DecorValue", RIGHT, true)
	local decorTrack = fill(page, "DecorTrack", colors.Sand, 1, panel)
	local decorFill = fill(page, "DecorFill", colors.Gold, 2, panel)
	local decorHint = scaled(page, "DecorHint", LEFT, false)
	decorHint.label.TextColor3 = colors.Muted

	local rangeButtons: { [string]: TextButton } = {}
	local rangeOrder: { string } = {}
	local function addRange(id: string)
		local button = UiKit.button(page, "Range_" .. id, "", colors.Cream, UiTheme.TextSize.Body)
		button.Visible = false
		rangeButtons[id] = button
		table.insert(rangeOrder, id)
	end
	for _, id in ipairs({ "today", "week", "all" }) do
		addRange(id)
	end

	local barPool: { BarParts } = {}
	local sellerPool: { SellerParts } = {}
	local morePool: { [string]: RowParts } = {}
	local appealPool: { [string]: RowParts } = {}
	local decorPool: { [string]: RowParts } = {} -- CM2-35c

	local function rowParts(pool: { [string]: RowParts }, id: string, labelName: string, valueName: string): RowParts
		local parts = pool[id]
		if parts == nil then
			parts = {
				label = scaled(page, labelName .. "_" .. id, LEFT, false),
				value = scaled(page, valueName .. "_" .. id, RIGHT, true),
			}
			pool[id] = parts
		end
		return parts
	end

	local function hideAll()
		for _, lbl in ipairs({ chartTitle, chartEmpty, sellersTitle, sellersEmpty, moreTitle }) do
			lbl.label.Visible = false
		end
		for _, lbl in ipairs({ appealTitle, appealValue, appealHint, decorTitle, decorValue, decorHint }) do
			lbl.label.Visible = false
		end
		chart.Visible = false
		baseline.Visible = false
		appealTrack.Visible = false
		appealFill.Visible = false
		decorTrack.Visible = false
		decorFill.Visible = false
		for _, button in pairs(rangeButtons) do
			button.Visible = false
		end
		for _, parts in ipairs(barPool) do
			parts.bar.Visible = false
			parts.value.label.Visible = false
			parts.label.label.Visible = false
		end
		for _, parts in ipairs(sellerPool) do
			parts.name.label.Visible = false
			parts.count.label.Visible = false
			parts.bar.Visible = false
		end
		for _, pool in ipairs({ morePool, appealPool, decorPool }) do
			for _, parts in pairs(pool) do
				parts.label.label.Visible = false
				parts.value.label.Visible = false
			end
		end
	end

	local function applyBars(c: LotStatsView.Charts, layout: LotStatsView.ChartsLayout)
		for index, bar in ipairs(c.bars) do
			local parts = barPool[index]
			if parts == nil then
				parts = {
					bar = fill(page, "Bar_" .. index, colors.Snow, BAR_Z, BAR_RADIUS),
					grad = Instance.new("UIGradient"),
					value = scaled(page, "BarValue_" .. index, CENTER, false),
					label = scaled(page, "BarLabel_" .. index, CENTER, false),
				}
				parts.grad.Rotation = 90
				parts.grad.Parent = parts.bar
				barPool[index] = parts
			end
			-- the last bar is today
			parts.grad.Color = barColors(index == #c.bars)
			show(parts.bar, layout.bars[index])
			put(parts.value, layout.barValues[index], bar.text, layout.textSize, VALUE_Z)
			put(parts.label, layout.barLabels[index], bar.label, layout.textSize)
		end
		for index = #c.bars + 1, #barPool do
			local parts = barPool[index]
			parts.bar.Visible = false
			parts.value.label.Visible = false
			parts.label.label.Visible = false
		end
	end

	local function applySellers(c: LotStatsView.Charts, layout: LotStatsView.ChartsLayout)
		for index, seller in ipairs(c.sellers) do
			local parts = sellerPool[index]
			if parts == nil then
				parts = {
					name = scaled(page, "SellerName_" .. index, LEFT, false),
					count = scaled(page, "SellerCount_" .. index, RIGHT, true),
					bar = fill(page, "SellerBar_" .. index, colors.Pine, BAR_Z, nil),
				}
				sellerPool[index] = parts
			end
			put(parts.name, layout.sellerNames[index], seller.label, layout.textSize)
			put(parts.count, layout.sellerCounts[index], seller.text, layout.textSize)
			show(parts.bar, layout.sellerBars[index])
		end
		for index = #c.sellers + 1, #sellerPool do
			local parts = sellerPool[index]
			parts.name.label.Visible = false
			parts.count.label.Visible = false
			parts.bar.Visible = false
		end
	end

	local function applyRows(
		pool: { [string]: RowParts },
		rows: { LotStatsView.Row },
		labels: { UiTheme.Box },
		values: { UiTheme.Box },
		names: { string },
		size: number
	)
		local present: { [string]: boolean } = {}
		for index, row in ipairs(rows) do
			present[row.id] = true
			local parts = rowParts(pool, row.id, names[1], names[2])
			put(parts.label, labels[index], row.label, size)
			put(parts.value, values[index], row.value, size)
		end
		for id, parts in pairs(pool) do
			if not present[id] then
				parts.label.label.Visible = false
				parts.value.label.Visible = false
			end
		end
	end

	local function apply(m: UiTheme.Metrics, W: number, top: number): number
		local c = charts
		if c == nil then
			hideAll()
			return top
		end
		local layout = LotStatsView.chartsLayout(m, W, top, c)
		put(chartTitle, layout.chartTitle, c.chartTitle, layout.titleSize)
		for index, id in ipairs(rangeOrder) do
			local button = rangeButtons[id]
			local range = c.ranges[index]
			if range ~= nil then
				button.Text = range.label
				button.TextSize = layout.textSize
				TabLayout.place(button, layout.ranges[index])
				UiKit.setSelected(button, range.id == c.range)
				button.Visible = true
			end
		end
		show(chart, layout.chart)
		show(baseline, layout.baseline)
		local emptyText = c.chartEmpty
		if emptyText ~= nil then
			put(chartEmpty, layout.chartEmpty, emptyText, layout.textSize, EMPTY_Z)
		else
			chartEmpty.label.Visible = false
		end
		applyBars(c, layout)

		put(sellersTitle, layout.sellersTitle, c.sellersTitle, layout.titleSize)
		local sellersEmptyText, sellersEmptyBox = c.sellersEmpty, layout.sellersEmpty
		if sellersEmptyText ~= nil and sellersEmptyBox ~= nil then
			put(sellersEmpty, sellersEmptyBox, sellersEmptyText, layout.textSize)
		else
			sellersEmpty.label.Visible = false
		end
		applySellers(c, layout)

		put(moreTitle, layout.moreTitle, c.moreTitle, layout.titleSize)
		applyRows(morePool, c.more, layout.moreLabels, layout.moreValues, { "MoreLabel", "MoreValue" }, layout.textSize)

		put(appealTitle, layout.appealTitle, c.appealTitle, layout.titleSize)
		put(appealValue, layout.appealValue, c.appealValue, layout.titleSize)
		show(appealTrack, layout.appealTrack)
		show(appealFill, layout.appealFill)
		applyRows(
			appealPool,
			c.appeal,
			layout.appealLabels,
			layout.appealValues,
			{ "AppealLabel", "AppealRow" },
			layout.textSize
		)
		put(appealHint, layout.appealHint, c.appealHint, layout.textSize)

		put(decorTitle, layout.decorTitle, c.decorTitle, layout.titleSize)
		put(decorValue, layout.decorValue, c.decorValue, layout.titleSize)
		show(decorTrack, layout.decorTrack)
		show(decorFill, layout.decorFill)
		applyRows(
			decorPool,
			c.decor,
			layout.decorLabels,
			layout.decorValues,
			{ "DecorLabel", "DecorRow" },
			layout.textSize
		)
		put(decorHint, layout.decorHint, c.decorHint, layout.textSize)
		return layout.height
	end

	local function recompute()
		charts = LotStatsView.charts(summary, currentRange, UiKit.localizedFormat)
	end

	local function setRange(id: string)
		currentRange = if rangeButtons[id] ~= nil then id else DEFAULT_RANGE
		recompute()
		local run = relayout
		if run ~= nil then
			run()
		end
	end
	for id, button in pairs(rangeButtons) do
		UiKit.onActivated(button, function()
			setRange(id)
		end)
	end

	return {
		render = function(newSummary: any?)
			summary = newSummary
			recompute()
		end,
		apply = apply,
		bind = function(run: () -> ())
			relayout = run
		end,
		setRange = setRange,
		range = function(): string
			return currentRange
		end,
	}
end

return AnalyticsCharts
