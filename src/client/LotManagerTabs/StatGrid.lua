--!strict
-- CM2-LMTABS: a title and a grid of read-only stat cards on a Lot Manager page (Catalog, Analytics). The tab
-- passes a build function (LotStatsView.catalog or .analytics); the texts come from the server summary only and
-- nothing is sent. Cells are pooled by id and one layout function (UiTheme.statGridLayout) places them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LotStatsView = require(Shared:WaitForChild("LotStatsView"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent.Parent:WaitForChild("UiKit") :: ModuleScript)
local TabLayout = require(script.Parent:WaitForChild("TabLayout") :: ModuleScript)

type TabHandle = {
	render: (summary: any?) -> (),
	shown: ((visible: boolean) -> ())?,
}
type Build = (summary: any?, format: LotStatsView.Format) -> LotStatsView.Grid
-- CM2-35b: more instances under the grid (the Analytics charts); apply returns the new page height.
export type Extra = {
	render: (summary: any?) -> (),
	apply: (m: UiTheme.Metrics, W: number, top: number) -> number,
	bind: (relayout: () -> ()) -> (),
}
type CellParts = {
	frame: Frame,
	icon: string,
	px: number,
	badge: Frame?,
	label: TextLabel,
	value: TextLabel,
	note: TextLabel,
	labelLimit: UITextSizeConstraint,
	valueLimit: UITextSizeConstraint,
	noteLimit: UITextSizeConstraint,
}

local StatGrid = {}

local TEXT_MIN = 10

-- A TextScaled label whose size is capped by a UITextSizeConstraint (Min 10).
local function scaledLabel(
	parent: Instance,
	name: string,
	textSize: number,
	title: boolean
): (TextLabel, UITextSizeConstraint)
	local label = UiKit.label(parent, name, "", textSize)
	if title then
		label.FontFace = UiTheme.fontFace("Title")
	end
	label.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = TEXT_MIN
	limit.MaxTextSize = textSize
	limit.Parent = label
	return label, limit
end

function StatGrid.create(page: ScrollingFrame, build: Build, extra: Extra?): TabHandle
	local colors = UiKit.Colors

	local title = UiKit.label(page, "Title", "", UiTheme.TextSize.Title)
	title.FontFace = UiTheme.fontFace("Title")
	local empty = UiKit.label(page, "Empty", "", UiTheme.TextSize.Body)
	empty.TextColor3 = colors.Muted
	empty.TextXAlignment = Enum.TextXAlignment.Center
	empty.Visible = false

	local pool: { [string]: CellParts } = {}
	local grid: LotStatsView.Grid? = nil
	local metrics: UiTheme.Metrics = UiTheme.metrics(1920, 1080)

	local function newCell(id: string): CellParts
		local frame = Instance.new("Frame")
		frame.Name = "Cell_" .. id
		frame.BackgroundColor3 = colors.Cream
		frame.BorderSizePixel = 0
		frame.Parent = page
		UiKit.corner(frame, UiTheme.CornerRadius.Panel)
		UiKit.setCardKind(frame, "card")
		local label, labelLimit = scaledLabel(frame, "Label", UiTheme.TextSize.Body, false)
		local value, valueLimit = scaledLabel(frame, "Value", UiTheme.TextSize.Body, true)
		local note, noteLimit = scaledLabel(frame, "Note", UiTheme.TextSize.Body, false)
		note.TextColor3 = colors.Muted
		return {
			frame = frame,
			icon = "",
			px = 0,
			badge = nil,
			label = label,
			value = value,
			note = note,
			labelLimit = labelLimit,
			valueLimit = valueLimit,
			noteLimit = noteLimit,
		}
	end

	local function apply()
		local g: LotStatsView.Grid = grid or { title = "", cells = {}, empty = nil }
		local W = math.floor(UiKit.contentWidth(page))
		local layout = UiTheme.statGridLayout(metrics, W, #g.cells)

		TabLayout.place(title, layout.title)
		title.TextSize = layout.titleSize
		title.Text = g.title
		local emptyText = g.empty
		empty.Visible = emptyText ~= nil
		empty.Text = emptyText or ""
		TabLayout.place(empty, layout.empty)
		empty.TextSize = layout.textSize

		local present: { [string]: boolean } = {}
		for index, cell in ipairs(g.cells) do
			present[cell.id] = true
			local parts = pool[cell.id]
			if parts == nil then
				parts = newCell(cell.id)
				pool[cell.id] = parts
			end
			TabLayout.place(parts.frame, layout.cells[index])
			if parts.badge == nil or parts.icon ~= cell.icon or parts.px ~= layout.icon.w then
				if parts.badge ~= nil then
					parts.badge:Destroy()
				end
				local badge = UiKit.iconBadge(parts.frame, cell.icon, layout.icon.w, "PineTint", "Pine")
				badge.Name = "Icon"
				parts.badge = badge
				parts.icon = cell.icon
				parts.px = layout.icon.w
			end
			if parts.badge ~= nil then
				TabLayout.place(parts.badge, layout.icon)
			end
			TabLayout.place(parts.label, layout.label)
			TabLayout.place(parts.value, layout.value)
			TabLayout.place(parts.note, layout.note)
			parts.label.Text = cell.label
			parts.value.Text = cell.value
			parts.note.Text = cell.note
			parts.note.Visible = cell.note ~= ""
			parts.labelLimit.MaxTextSize = layout.textSize
			parts.valueLimit.MaxTextSize = layout.valueSize
			parts.noteLimit.MaxTextSize = layout.textSize
			parts.frame.Visible = true
		end
		for id, parts in pairs(pool) do
			if not present[id] then
				parts.frame:Destroy()
				pool[id] = nil
			end
		end
		local height = layout.height
		if extra ~= nil then
			height = extra.apply(metrics, W, layout.height)
		end
		page.CanvasSize = UDim2.fromOffset(0, height)
	end

	if extra ~= nil then
		extra.bind(apply)
	end
	TabLayout.onLayout(page, function(m: UiTheme.Metrics)
		metrics = m
		apply()
	end)

	return {
		render = function(summary: any?)
			grid = build(summary, UiKit.localizedFormat)
			if extra ~= nil then
				extra.render(summary)
			end
			apply()
		end,
	}
end

return StatGrid
