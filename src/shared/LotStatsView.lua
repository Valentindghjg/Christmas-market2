--!strict
-- CM2-LMTABS: the pure texts of the Lot Manager's Catalog and Analytics tiles. Every figure comes from the
-- server's Company.GetSummary; nothing here sends a request, and a missing or partial summary never errors.
local GameConfig = require(script.Parent.GameConfig)
local Inventory = require(script.Parent.Inventory)
local UiTheme = require(script.Parent.UiTheme)

local LotStatsView = {}

export type Format = (key: string, ...any) -> string
export type Cell = { id: string, icon: string, label: string, value: string, note: string }
export type Grid = { title: string, cells: { Cell }, empty: string? }
-- CM2-35b: the Analytics tab's chart, best sellers, more stats and lot appeal (client only, no request).
export type Range = { id: string, label: string }
export type Bar = { label: string, text: string, value: number }
export type Seller = { id: string, label: string, text: string, value: number }
export type Row = { id: string, label: string, value: string }
export type Charts = {
	chartTitle: string,
	ranges: { Range },
	range: string,
	bars: { Bar },
	chartEmpty: string?,
	sellersTitle: string,
	sellers: { Seller },
	sellersEmpty: string?,
	moreTitle: string,
	more: { Row },
	appealTitle: string,
	appealValue: string,
	appealFill: number,
	appeal: { Row },
	appealHint: string,
	-- CM2-35c: the Decorations block
	decorTitle: string,
	decorValue: string,
	decorFill: number,
	decor: { Row },
	decorHint: string,
}
export type Box = UiTheme.Box
export type ChartsLayout = {
	chartTitle: Box,
	ranges: { Box },
	chart: Box,
	chartEmpty: Box,
	baseline: Box,
	bars: { Box },
	barValues: { Box },
	barLabels: { Box },
	sellersTitle: Box,
	sellerNames: { Box },
	sellerCounts: { Box },
	sellerBars: { Box },
	sellersEmpty: Box?,
	moreTitle: Box,
	moreLabels: { Box },
	moreValues: { Box },
	appealTitle: Box,
	appealValue: Box,
	appealTrack: Box,
	appealFill: Box,
	appealLabels: { Box },
	appealValues: { Box },
	appealHint: Box,
	-- CM2-35c
	decorTitle: Box,
	decorValue: Box,
	decorTrack: Box,
	decorFill: Box,
	decorLabels: { Box },
	decorValues: { Box },
	decorHint: Box,
	height: number,
	textSize: number,
	titleSize: number,
}

-- A finite number (not NaN, not infinite).
local function num(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function money(value: any, format: Format): string
	if not num(value) then
		return format("lmStatsNone")
	end
	return format("hudCash", UiTheme.formatMoney(value))
end

local function count(value: any, format: Format): string
	if not num(value) then
		return format("lmStatsNone")
	end
	return UiTheme.formatMoney(value)
end

-- The medium price of one species in summary.pricing.species, or nil.
local function mediumPriceOf(summary: { [any]: any }, speciesId: string): any
	local pricing = summary.pricing
	if type(pricing) ~= "table" or type(pricing.species) ~= "table" then
		return nil
	end
	for _, entry in ipairs(pricing.species) do
		if type(entry) == "table" and entry.speciesId == speciesId then
			return entry.mediumPrice
		end
	end
	return nil
end

-- Trees of one species in storage: the floored sum of its size keys (non-numbers and negatives count 0).
local function storedOf(summary: { [any]: any }, speciesId: string): number
	local stock = summary.stock
	if type(stock) ~= "table" then
		return 0
	end
	local sum = 0
	for _, sizeId in ipairs(GameConfig.SizeIds) do
		local n = stock[Inventory.key(speciesId, sizeId)]
		if num(n) and n > 0 then
			sum += math.floor(n)
		end
	end
	return sum
end

function LotStatsView.catalog(summary: any, format: Format): Grid
	local grid: Grid = { title = format("lmCatalogTitle"), cells = {}, empty = nil }
	if type(summary) ~= "table" then
		grid.empty = format("lmStatsLoading")
		return grid
	end
	-- CM2-G9d: only the species unlocked at the summary's HQ level.
	local progression = summary.progression
	local hq = if type(progression) == "table" then progression.hq else nil
	local level = if type(hq) == "table" and type(hq.level) == "number" then hq.level else 1
	-- CM2-V2-SPT: plus the special trees the save holds the unlock for.
	for _, speciesId in ipairs(GameConfig.unlockedSpecies(level, GameConfig.specialSet(summary.specials))) do
		local tree = GameConfig.Trees[speciesId]
		if tree ~= nil then
			table.insert(grid.cells, {
				id = speciesId,
				icon = UiTheme.SpeciesIcons[speciesId] or "tree",
				label = tree.displayName,
				value = money(mediumPriceOf(summary, speciesId), format),
				note = format("lmCatalogStock", storedOf(summary, speciesId)),
			})
		end
	end
	return grid
end

function LotStatsView.analytics(summary: any, format: Format): Grid
	local isTable = type(summary) == "table"
	local title = if isTable and num(summary.day) then format("lmStatsDay", summary.day) else format("analytics")
	local grid: Grid = { title = title, cells = {}, empty = nil }
	local a: any = if isTable then summary.analytics else nil
	if not isTable or type(a) ~= "table" or type(a.stats) ~= "table" then
		grid.empty = format("lmStatsLoading")
		return grid
	end
	local s = a.stats
	local function add(id: string, icon: string, labelKey: string, value: string)
		table.insert(grid.cells, { id = id, icon = icon, label = format(labelKey), value = value, note = "" })
	end
	add("onLot", "tree", "lmStatsOnLot", count(s.treesOnLot, format))
	add("totalSold", "analytics", "lmStatsSold", count(s.totalSold, format))
	add("soldToday", "analytics", "lmStatsToday", count(s.soldToday, format))
	local avg = if num(s.soldToday) and s.soldToday > 0 then money(s.avgPriceToday, format) else format("lmStatsNone")
	add("avgToday", "pricing", "lmStatsAvgPrice", avg)
	add("dailyRevenue", "cash", "lmStatsDaily", money(s.revenueToday, format))
	add("totalRevenue", "cash", "lmStatsRevenue", money(s.totalRevenue, format))
	return grid
end

-- The floor of a finite number above 0, else 0.
local function whole(value: any): number
	if num(value) and value > 0 then
		return math.floor(value)
	end
	return 0
end

local RANGE_IDS = { "today", "week", "all" }
local RANGE_KEYS = { today = "lmChartToday", week = "lmChartWeek", all = "lmChartAll" }
local LONG_CHART = 7

-- The bars of one range; a long chart (more than 7 bars) keeps only the first and last label and no value texts.
local function chartBars(s: any, range: string, day: number, format: Format): { Bar }
	local bars: { Bar } = {}
	local function push(label: string, value: number)
		table.insert(bars, { label = label, text = tostring(value), value = value })
	end
	if range == "today" then
		push(format("lmChartToday"), whole(s.soldToday))
	elseif range == "week" then
		local chartDays = GameConfig.SalesStats.ChartDays
		local last7: any = if type(s.last7) == "table" then s.last7 else {}
		for d = math.max(1, day - chartDays + 1), day do
			push(format("lmChartDay", d), whole(last7[d - day + chartDays]))
		end
	else
		local byDay: { [number]: number } = {}
		local first = day
		if type(s.days) == "table" then
			for _, entry in ipairs(s.days) do
				if type(entry) == "table" and num(entry.day) then
					byDay[math.floor(entry.day)] = whole(entry.sold)
				end
			end
			local head: any = s.days[1]
			if type(head) == "table" and num(head.day) then
				first = math.floor(head.day)
			end
		end
		for d = math.max(1, day - GameConfig.SalesStats.MaxDays + 1, first), day do
			push(format("lmChartDay", d), byDay[d] or 0)
		end
	end
	if #bars > LONG_CHART then
		for index, bar in ipairs(bars) do
			bar.text = ""
			if index ~= 1 and index ~= #bars then
				bar.label = ""
			end
		end
	end
	return bars
end

function LotStatsView.charts(summary: any, range: string, format: Format): Charts?
	if type(summary) ~= "table" or type(summary.analytics) ~= "table" then
		return nil
	end
	local a: any = summary.analytics
	local s: any = a.stats
	if type(s) ~= "table" then
		return nil
	end
	local current = if RANGE_KEYS[range] ~= nil then range else "week"
	local day = if num(s.day) and s.day >= 1 then math.floor(s.day) else 1

	local ranges: { Range } = {}
	for _, id in ipairs(RANGE_IDS) do
		table.insert(ranges, { id = id, label = format(RANGE_KEYS[id]) })
	end
	local bars = chartBars(s, current, day, format)
	local anySold = false
	for _, bar in ipairs(bars) do
		if bar.value > 0 then
			anySold = true
		end
	end

	local sellers: { Seller } = {}
	if type(s.bestSellers) == "table" then
		for _, entry in ipairs(s.bestSellers) do
			if #sellers >= GameConfig.SalesStats.BestSellers then
				break
			end
			if type(entry) == "table" and type(entry.speciesId) == "string" then
				local tree = GameConfig.Trees[entry.speciesId]
				local sold = whole(entry.sold)
				table.insert(sellers, {
					id = entry.speciesId,
					label = if tree ~= nil then tree.displayName else entry.speciesId,
					text = tostring(sold),
					value = sold,
				})
			end
		end
	end

	local perDay = if num(s.avgSoldPerDay) then string.format("%.1f", s.avgSoldPerDay) else format("lmStatsNone")
	local more: { Row } = {
		{ id = "bought", label = format("lmStatsBought"), value = count(s.treesBought, format) },
		{ id = "supplierSpent", label = format("lmStatsSpent"), value = money(s.supplierSpent, format) },
		{ id = "perDay", label = format("lmStatsPerDay"), value = perDay },
		{ id = "served", label = format("lmStatsServed"), value = count(s.customersServed, format) },
		{ id = "walkedOut", label = format("lmStatsWalkedOut"), value = count(s.walkedOut, format) },
	}

	local view: any = if type(a.appeal) == "table" then a.appeal else {}
	local percent = whole(view.percent)
	local bonus = if num(view.maxBonusPercent) then whole(view.maxBonusPercent) else 2
	local appeal: { Row } = {
		{
			id = "trees",
			label = format("lmAppealTrees"),
			value = format("lmAppealCount", whole(view.displayed), whole(view.displayCap)),
		},
		{
			id = "kinds",
			label = format("lmAppealKinds"),
			value = format("lmAppealCount", whole(view.kinds), whole(view.kindsCap)),
		},
	}

	-- CM2-35c: the Decorations block from summary.analytics.decor.
	local decorView: any = if type(a.decor) == "table" then a.decor else {}
	local decorPercent = whole(decorView.percent)
	local decor: { Row } = {
		{
			id = "extra",
			label = format("lmDecorExtra"),
			value = format("lmDecorExtraValue", whole(decorView.extraStoppingPercent)),
		},
		{
			id = "sightseers",
			label = format("lmDecorSightseers"),
			value = count(whole(decorView.sightseersToday), format),
		},
		{ id = "visits", label = format("lmDecorVisits"), value = count(whole(decorView.visitsToday), format) },
		{ id = "tipsToday", label = format("lmDecorTipsToday"), value = money(whole(decorView.tipsToday), format) },
		{ id = "tipsTotal", label = format("lmDecorTipsTotal"), value = money(whole(decorView.tipsTotal), format) },
	}

	return {
		chartTitle = format("lmChartTitle"),
		ranges = ranges,
		range = current,
		bars = bars,
		chartEmpty = if anySold then nil else format("lmChartEmpty"),
		sellersTitle = format("lmSellersTitle"),
		sellers = sellers,
		sellersEmpty = if #sellers == 0 then format("lmChartEmpty") else nil,
		moreTitle = format("lmMoreTitle"),
		more = more,
		appealTitle = format("lmAppealTitle"),
		appealValue = format("lmAppealPercent", percent),
		appealFill = math.clamp(percent / 100, 0, 1),
		appeal = appeal,
		appealHint = format("lmAppealHint", bonus),
		decorTitle = format("lmDecorTitle"),
		decorValue = format("lmDecorPercent", decorPercent),
		decorFill = math.clamp(decorPercent / 100, 0, 1),
		decor = decor,
		decorHint = format("lmDecorHint"),
	}
end

local function box(x: number, y: number, w: number, h: number): Box
	return { x = x, y = y, w = math.max(0, w), h = math.max(0, h) }
end

-- CM2-ANALYTICSBARS: one chart slot, pure. Every bar owns a fixed slot of W / count; the bar is centred in it
-- (0.6 of the slot, at most maxBarW wide) and its height is relative to the largest value. A zero day keeps a
-- small stub of stubH so the slot never looks empty. `room` is the chart height above the baseline.
function LotStatsView.barSlot(
	index: number,
	total: number,
	W: number,
	room: number,
	valueH: number,
	value: number,
	maxValue: number,
	stubH: number,
	maxBarW: number
): { x: number, w: number, h: number, slotX: number, slotW: number }
	local slot = W / math.max(1, total)
	local barW = math.min(maxBarW, math.max(2, math.floor(0.6 * slot)))
	local full = math.max(stubH, room - valueH - 4)
	local h = stubH
	if maxValue > 0 and value > 0 then
		h = math.max(stubH, math.floor(full * value / maxValue))
	end
	local slotX = math.floor((index - 1) * slot)
	local slotW = math.floor(index * slot) - slotX
	local x = slotX + math.floor((slotW - math.min(barW, slotW)) / 2)
	return { x = x, w = math.min(barW, slotW), h = h, slotX = slotX, slotW = slotW }
end

-- CM2-35b: the boxes of the Analytics tab's charts under the stat grid, in page coordinates. `top` is the bottom
-- of the grid; `height` is the bottom of the decor hint (CM2-35c). Desktop and compact (m.compact) sizes.
function LotStatsView.chartsLayout(m: UiTheme.Metrics, W: number, top: number, c: Charts): ChartsLayout
	local compact = m.compact
	local g = if compact then 8 else 12
	local titleH = if compact then 24 else 32
	local rowH = if compact then 28 else 36
	local chartH = if compact then 120 else 200
	local valueH = if compact then 14 else 18
	local labelH = if compact then 16 else 20
	local rangeW = if compact then 88 else 120
	local countW = if compact then 48 else 64
	local trackH = if compact then 12 else 16

	local y = top + 2 * g
	local chartTitle = box(0, y, W, titleH)
	y += titleH + g

	local rw = math.min(rangeW, math.floor((W - 2 * g) / 3))
	local ranges: { Box } = {}
	for k = 1, 3 do
		table.insert(ranges, box((k - 1) * (rw + g), y, rw, UiTheme.MinTouch))
	end
	y += UiTheme.MinTouch + g

	local chart = box(0, y, W, chartH)
	local chartBottom = y + chartH
	local maxValue = 0
	for _, bar in ipairs(c.bars) do
		maxValue = math.max(maxValue, bar.value)
	end
	local baseH = 2
	local stubH = if compact then 3 else 4
	local maxBarW = if compact then 36 else 56
	local baseline = box(0, chartBottom - baseH, W, baseH)
	local bars: { Box } = {}
	local barValues: { Box } = {}
	local barLabels: { Box } = {}
	for i, bar in ipairs(c.bars) do
		local slots = LotStatsView.barSlot(i, #c.bars, W, chartH - baseH, valueH, bar.value, maxValue, stubH, maxBarW)
		table.insert(bars, box(slots.x, chartBottom - baseH - slots.h, slots.w, slots.h))
		table.insert(barValues, box(slots.slotX, chartBottom - baseH - slots.h - valueH, slots.slotW, valueH))
		table.insert(barLabels, box(slots.slotX, chartBottom + 4, slots.slotW, labelH))
	end
	y = chartBottom + 4 + labelH + 2 * g

	local sellersTitle = box(0, y, W, titleH)
	y += titleH + g
	local nameW = math.floor(0.35 * W)
	local barLeft = nameW + g
	local free = math.max(0, W - countW - g - barLeft)
	local maxSold = 0
	for _, seller in ipairs(c.sellers) do
		maxSold = math.max(maxSold, seller.value)
	end
	local sellerNames: { Box } = {}
	local sellerCounts: { Box } = {}
	local sellerBars: { Box } = {}
	local sellersEmpty: Box? = nil
	if #c.sellers == 0 then
		sellersEmpty = box(0, y, W, rowH)
		y += rowH
	else
		local barH = math.floor(rowH / 2)
		for i, seller in ipairs(c.sellers) do
			local barW = if maxSold > 0 then math.floor(free * seller.value / maxSold) else 0
			if seller.value > 0 then
				barW = math.max(2, barW)
			end
			table.insert(sellerNames, box(0, y, nameW, rowH))
			table.insert(sellerCounts, box(W - countW, y, countW, rowH))
			table.insert(sellerBars, box(barLeft, y + math.floor((rowH - barH) / 2), barW, barH))
			y += rowH
			if i < #c.sellers then
				y += g
			end
		end
	end
	y += 2 * g

	local labelW = math.floor(0.6 * W)
	local moreTitle = box(0, y, W, titleH)
	y += titleH + g
	local moreLabels: { Box } = {}
	local moreValues: { Box } = {}
	for i = 1, #c.more do
		table.insert(moreLabels, box(0, y, labelW, rowH))
		table.insert(moreValues, box(labelW, y, W - labelW, rowH))
		y += rowH
		if i < #c.more then
			y += g
		end
	end
	y += 2 * g

	local appealTitle = box(0, y, labelW, titleH)
	local appealValue = box(labelW, y, W - labelW, titleH)
	y += titleH + g
	local appealTrack = box(0, y, W, trackH)
	local appealFill = box(0, y, math.floor(W * c.appealFill), trackH)
	y += trackH + g
	local appealLabels: { Box } = {}
	local appealValues: { Box } = {}
	for _ = 1, #c.appeal do
		table.insert(appealLabels, box(0, y, labelW, rowH))
		table.insert(appealValues, box(labelW, y, W - labelW, rowH))
		y += rowH + g
	end
	local appealHint = box(0, y, W, rowH)
	y += rowH + 2 * g

	-- CM2-35c: the Decorations block, laid out like the appeal block.
	local decorTitle = box(0, y, labelW, titleH)
	local decorValue = box(labelW, y, W - labelW, titleH)
	y += titleH + g
	local decorTrack = box(0, y, W, trackH)
	local decorFill = box(0, y, math.floor(W * c.decorFill), trackH)
	y += trackH + g
	local decorLabels: { Box } = {}
	local decorValues: { Box } = {}
	for _ = 1, #c.decor do
		table.insert(decorLabels, box(0, y, labelW, rowH))
		table.insert(decorValues, box(labelW, y, W - labelW, rowH))
		y += rowH + g
	end
	local decorHint = box(0, y, W, rowH)

	return {
		chartTitle = chartTitle,
		ranges = ranges,
		chart = chart,
		chartEmpty = chart,
		baseline = baseline,
		bars = bars,
		barValues = barValues,
		barLabels = barLabels,
		sellersTitle = sellersTitle,
		sellerNames = sellerNames,
		sellerCounts = sellerCounts,
		sellerBars = sellerBars,
		sellersEmpty = sellersEmpty,
		moreTitle = moreTitle,
		moreLabels = moreLabels,
		moreValues = moreValues,
		appealTitle = appealTitle,
		appealValue = appealValue,
		appealTrack = appealTrack,
		appealFill = appealFill,
		appealLabels = appealLabels,
		appealValues = appealValues,
		appealHint = appealHint,
		decorTitle = decorTitle,
		decorValue = decorValue,
		decorTrack = decorTrack,
		decorFill = decorFill,
		decorLabels = decorLabels,
		decorValues = decorValues,
		decorHint = decorHint,
		height = decorHint.y + decorHint.h,
		textSize = if compact then 14 else 18,
		titleSize = if compact then 18 else 24,
	}
end

return LotStatsView
