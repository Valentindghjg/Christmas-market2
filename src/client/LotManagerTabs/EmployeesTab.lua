--!strict
-- Employees tab of the Lot Manager (CM2-25/26 part b, docs/archive/plans/CM2-25-26b.md; CM2-LMSTYLE-b): the
-- Tree Supplier layout (TabLayout) with a "X / N hired" pill, a banner with the no-wages line, one card per
-- role (picture, role line, one-time cost or energy and status, a two-tap Hire button), the break-area card
-- that moves the staff break area and a summary column. Every figure comes from the server summary's `staff`
-- table; hiring is decided by the server (StaffView.requestHire).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig")) -- CM2-G9d-b
local StaffView = require(Shared:WaitForChild("StaffView"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent.Parent:WaitForChild("UiKit") :: ModuleScript)
local BreakAreaMode = require(script.Parent.Parent:WaitForChild("BreakAreaMode") :: ModuleScript)
local TabLayout = require(script.Parent:WaitForChild("TabLayout") :: ModuleScript)

type TabContext = {
	request: (action: string, payload: { [string]: any }) -> any,
	refresh: () -> (),
	summary: () -> any?,
}
type TabHandle = {
	render: (summary: any?) -> (),
	shown: ((visible: boolean) -> ())?,
}

local EmployeesTab = {}

-- card order; Netter: CM2-NET3; LotWorker2: CM2-STAFF2; Cashier2/3: CM2-G9d-b
local ROLES = { "Cashier", "Cashier2", "Cashier3", "LotWorker", "LotWorker2", "Netter", "LotManager" }
local CONFIRM_SECONDS = 4

local STATUS_KEYS: { [string]: string } = {
	Working = "staffWorking",
	OnTheWay = "staffOnTheWay",
	Resting = "staffResting",
	Arriving = "staffArriving",
	Standby = "staffStandby",
}

-- The picture badge of a card's row 1; it is rebuilt only when the size changes.
type Picture = {
	row: Frame,
	icon: string,
	picture: Frame?,
	pictureSize: number,
}
type Card = {
	role: string,
	parts: TabLayout.CardParts,
	row1: Frame,
	roleLine: TextLabel,
	info: TextLabel,
	bar: Frame,
	fill: Frame,
	button: TextButton,
	hired: boolean,
	art: Picture,
}
type BreakCard = {
	parts: TabLayout.CardParts,
	row1: Frame,
	hint: TextLabel,
	move: TextButton,
	art: Picture,
}

local function transparentRow(card: Frame, name: string): Frame
	local row = Instance.new("Frame")
	row.Name = name
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.Parent = card
	return row
end

local function ensurePicture(art: Picture, px: number)
	if art.picture ~= nil and art.pictureSize == px then
		return
	end
	if art.picture ~= nil then
		art.picture:Destroy()
	end
	local picture = UiKit.iconBadge(art.row, art.icon, px, "PineTint", "Pine")
	picture.Name = "Picture"
	art.picture = picture
	art.pictureSize = px
end

function EmployeesTab.create(page: ScrollingFrame, context: TabContext): TabHandle
	local colors = UiKit.Colors
	local localized = UiKit.localized
	local fmt = UiKit.localizedFormat
	local place = TabLayout.place

	-- The page content box holds the controls itself; it never scrolls (the list does).
	page.CanvasSize = UDim2.new()

	-- No action row; the pill shows "X / N hired". The "i" button and its card are never used here.
	local header = TabLayout.header(page, {}, "HiredCount", "StaffInfo", "StaffStatus", "StaffList")
	header.info.Visible = false
	local infoCard = TabLayout.infoCard(page, "StaffInfoCard", "InfoText")
	infoCard.frame.Visible = false
	local status, list = header.status, header.list

	local banner = TabLayout.banner(list, "StaffBanner", "BannerText", "BannerButton", "")
	banner.button.Visible = false

	local metrics: UiTheme.Metrics = UiTheme.metrics(1920, 1080)
	local renderView: () -> () = function() end

	-- One card per role: row 1 holds the picture, the role line, the cost/status line, the energy bar and Hire.
	local cards: { [string]: Card } = {}
	local cardOrder: { Card } = {}
	for _, role in ipairs(ROLES) do
		local parts = TabLayout.card(list, "Staff_" .. role, localized("staff" .. role), "")
		parts.tag.Visible = false
		parts.frame.Visible = false
		local row1 = transparentRow(parts.frame, "Row1")
		local roleLine = UiKit.label(row1, "RoleLine", localized("staff" .. role .. "Role"), 15)
		roleLine.TextYAlignment = Enum.TextYAlignment.Center
		local info = UiKit.label(row1, "Info", "", 15)
		info.TextYAlignment = Enum.TextYAlignment.Center
		local bar = Instance.new("Frame")
		bar.Name = "EnergyBar"
		bar.BackgroundColor3 = colors.ListWell
		bar.BorderSizePixel = 0
		bar.Parent = row1
		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.BackgroundColor3 = colors.Gold
		fill.BorderSizePixel = 0
		fill.Size = UDim2.fromScale(0, 1)
		fill.Parent = bar
		local button = UiKit.button(row1, "Hire", localized("staffHire"), colors.Primary, 15)
		local card: Card = {
			role = role,
			parts = parts,
			row1 = row1,
			roleLine = roleLine,
			info = info,
			bar = bar,
			fill = fill,
			button = button,
			hired = false,
			art = { row = row1, icon = UiTheme.StaffIcons[role] or "employees", picture = nil, pictureSize = 0 },
		}
		cards[role] = card
		table.insert(cardOrder, card)
	end

	-- The break-area card: a hint and the button that moves the area.
	local breakParts = TabLayout.card(list, "BreakArea", localized("breakAreaTitle"), "")
	breakParts.tag.Visible = false
	breakParts.frame.Visible = false
	local breakRow = transparentRow(breakParts.frame, "Row1")
	local breakHint = UiKit.label(breakRow, "Hint", localized("breakAreaCardHint"), 15)
	breakHint.TextWrapped = true
	breakHint.TextTruncate = Enum.TextTruncate.None
	breakHint.TextYAlignment = Enum.TextYAlignment.Center
	local moveButton = UiKit.button(breakRow, "MoveBreakArea", localized("breakAreaMove"), colors.Sand, 15)
	local breakCard: BreakCard = {
		parts = breakParts,
		row1 = breakRow,
		hint = breakHint,
		move = moveButton,
		art = { row = breakRow, icon = "employees", picture = nil, pictureSize = 0 },
	}

	-- The summary column (wide pages): the staff by role with their state or cost.
	local summaryParts = TabLayout.summary(page, {
		frameName = "StaffColumn",
		titleName = "StaffSummaryTitle",
		titleText = localized("employees"),
		titleIcon = "employees",
		linesName = "StaffLines",
		countName = "StaffCount",
		totalName = "StaffTotal",
		secondaryName = "StaffSecondary",
		secondaryText = "",
		primaryName = "StaffPrimary",
		primaryText = "",
		recentTitleName = "StaffRecentTitle",
		recentTitleText = "",
		recentPrefix = "StaffRecent",
		recentCount = 0,
	})

	local entries: { [string]: any } = {}
	local cash: number? = nil
	local confirmUntil: { [string]: number } = {}
	local busy = false

	local function setButton(button: TextButton, text: string, enabled: boolean)
		button.Text = text
		button.Active = enabled
		UiKit.setEnabled(button, enabled, colors.Primary)
	end

	local function showStatus(text: string)
		status.Text = text
		status.Visible = text ~= ""
	end

	-- Texts only: the card's info line and button state.
	local function renderCard(role: string)
		local card = cards[role]
		local entry = entries[role]
		if type(entry) ~= "table" then
			card.parts.frame.Visible = false
			return
		end
		card.parts.frame.Visible = true
		local hired = entry.hired == true
		card.hired = hired
		if entry.locked == true then
			local definition = GameConfig.Employees[role]
			-- CM2-G9d-b: the HQ 2 roles name their own requirement.
			card.info.Text = localized(
				if definition ~= nil and definition.requiredHqTier == 2 then "staffLockedHq2" else "staffLocked"
			)
			card.info.TextColor3 = colors.Muted
		elseif hired then
			local energy = math.floor(math.clamp(if type(entry.energy) == "number" then entry.energy else 0, 0, 100))
			local statusKey = STATUS_KEYS[entry.status]
			card.info.Text = fmt("staffStatus", energy, localized(statusKey or "staffArriving"))
			card.info.TextColor3 = colors.DarkText
			card.fill.Size = UDim2.fromScale(energy / 100, 1)
		else
			card.info.Text = fmt("staffCost", UiTheme.formatMoney(entry.hireCost))
			card.info.TextColor3 = colors.DarkText
		end
		local confirming = confirmUntil[role] ~= nil and os.clock() < confirmUntil[role]
		local state, enabled = StaffView.buttonState(entry, cash, confirming, busy)
		if state == "Locked" then
			setButton(card.button, localized("staffLockedShort"), enabled)
		elseif state == "Hired" then
			setButton(card.button, localized("staffHired"), enabled)
		elseif state == "NoFunds" then
			setButton(card.button, localized("insufficientFunds"), enabled)
			-- CM2-POLISH A2 (F3d): the tap reaches `hire`, which shows the Get cash button.
			card.button.Active = true
		elseif state == "Confirm" then
			setButton(card.button, fmt("staffHireConfirm", UiTheme.formatMoney(entry.hireCost)), enabled)
		else
			setButton(card.button, localized("staffHire"), enabled)
		end
	end

	local function renderAll()
		for _, role in ipairs(ROLES) do
			renderCard(role)
		end
		breakParts.frame.Visible = next(entries) ~= nil
		local cashier = entries.Cashier
		local bannerText = localized("staffNoWages")
		if type(cashier) == "table" and cashier.hired ~= true then
			bannerText ..= "\n" .. localized("staffNoCashier")
		end
		banner.text.Text = bannerText
		local lines: { string } = {}
		for _, role in ipairs(ROLES) do
			local card = cards[role]
			local entry = entries[role]
			if card.parts.frame.Visible and type(entry) == "table" then
				local name = localized("staff" .. role)
				if entry.locked == true then
					table.insert(lines, fmt("staffSummaryLine", name, localized("staffLockedShort")))
				elseif entry.hired == true then
					table.insert(lines, fmt("staffSummaryLine", name, localized("staffHired")))
				else
					table.insert(lines, fmt("staffSummaryCost", name, UiTheme.formatMoney(entry.hireCost)))
				end
			end
		end
		summaryParts.lines.Text = table.concat(lines, "\n")
		summaryParts.count.Text = ""
		renderView()
	end

	-- Boxes come from UiTheme.tabFrameLayout, tabListLayout and staffRowLayout and follow the page size.
	renderView = function()
		local width = math.max(0, math.floor(UiKit.contentWidth(page)))
		local height = math.max(0, math.floor(page.AbsoluteSize.Y - 2 * UiTheme.ClipInset))
		local frame = UiTheme.tabFrameLayout(metrics, width, height, true, 1)
		if frame.summary == nil then
			-- Narrow pages: no column and no empty bar.
			frame = UiTheme.tabFrameLayout(metrics, width, height, false, 1)
		end
		TabLayout.applyHeader(header, frame, infoCard)
		TabLayout.applySummary(summaryParts, frame, metrics, false)

		local listWidth = TabLayout.listWidth(header, frame)
		local shown: { TabLayout.CardParts } = {}
		local shownCards: { Card } = {}
		for _, card in ipairs(cardOrder) do
			if card.parts.frame.Visible then
				table.insert(shown, card.parts)
				table.insert(shownCards, card)
			end
		end
		local breakShown = breakParts.frame.Visible
		if breakShown then
			table.insert(shown, breakParts)
		end
		local l = UiTheme.tabListLayout(metrics, listWidth, true, 1, #shown)
		TabLayout.applyBanner(banner, l, frame.textSize)
		if l.banner ~= nil then
			place(banner.text, { x = 12, y = 0, w = l.banner.w - 24, h = l.banner.h })
		end
		local rowWidth = listWidth - 2 * l.pad
		local rl = UiTheme.staffRowLayout(rowWidth, l.wide)
		local function placeRow(row: Frame)
			row.Position = UDim2.fromOffset(l.pad, l.header)
			row.Size = UDim2.fromOffset(rowWidth, l.rowHeight)
		end
		for index, card in ipairs(shownCards) do
			TabLayout.applyCard(card.parts, l, index, listWidth, frame.textSize)
			placeRow(card.row1)
			ensurePicture(card.art, rl.picture.w)
			if card.art.picture ~= nil then
				place(card.art.picture, rl.picture)
			end
			place(card.roleLine, rl.roleLine)
			place(card.info, rl.infoLine)
			place(card.button, rl.hire)
			local bar = rl.bar
			card.bar.Visible = card.hired and bar ~= nil
			if bar ~= nil then
				place(card.bar, bar)
			end
			card.roleLine.TextSize = frame.textSize
			card.info.TextSize = frame.textSize
			card.button.TextSize = frame.textSize
		end
		if breakShown then
			TabLayout.applyCard(breakParts, l, #shownCards + 1, listWidth, frame.textSize)
			placeRow(breakCard.row1)
			ensurePicture(breakCard.art, rl.picture.w)
			if breakCard.art.picture ~= nil then
				place(breakCard.art.picture, rl.picture)
			end
			place(breakCard.hint, rl.text)
			place(breakCard.move, rl.hire)
			breakCard.hint.TextSize = frame.textSize
			breakCard.move.TextSize = frame.textSize
		end
		UiKit.setCanvasHeight(list, l.contentHeight)
	end
	TabLayout.onLayout(page, function(m: UiTheme.Metrics)
		metrics = m
		renderView()
	end)

	local function showError(code: unknown)
		local key = StaffView.errorKey(code)
		showStatus(fmt("errorStatus", if key then localized(key) else tostring(code)))
	end

	local function hire(role: string)
		local entry = entries[role]
		-- CM2-POLISH A2 (F3d): a hire locked only by cash shows the Get cash button.
		if not busy and type(entry) == "table" and StaffView.buttonState(entry, cash, false, false) == "NoFunds" then
			UiKit.noteShortfall()
			return
		end
		if busy or type(entry) ~= "table" or not StaffView.hireable(entry, cash) then
			return
		end
		local now = os.clock()
		if confirmUntil[role] == nil or now >= confirmUntil[role] then
			-- First tap: the button asks to confirm for CONFIRM_SECONDS.
			confirmUntil[role] = now + CONFIRM_SECONDS
			renderCard(role)
			task.delay(CONFIRM_SECONDS, function()
				if confirmUntil[role] ~= nil and os.clock() >= confirmUntil[role] then
					confirmUntil[role] = nil
					renderCard(role)
				end
			end)
			return
		end
		confirmUntil[role] = nil
		busy = true
		renderAll()
		local response = StaffView.requestHire(context.request, role)
		busy = false
		if type(response) == "table" and response.ok == true then
			showStatus("")
		else
			showError(if type(response) == "table" then response.errorCode else nil)
		end
		renderAll()
		context.refresh()
	end

	for _, role in ipairs(ROLES) do
		UiKit.onActivated(cards[role].button, function()
			hire(role)
		end)
	end
	UiKit.onActivated(moveButton, function()
		local plotId = (Players.LocalPlayer :: Player):GetAttribute("PlotId")
		if type(plotId) == "string" then
			BreakAreaMode.start(plotId, context.request, context.refresh)
		end
	end)

	local function render(summary: any?)
		local staff = if type(summary) == "table" then summary.staff else nil
		table.clear(entries)
		if type(staff) ~= "table" or type(staff.roles) ~= "table" then
			cash = nil
			header.pill.Text = localized("loading")
			renderAll()
			return
		end
		cash = if type((summary :: any).cash) == "number" then (summary :: any).cash else nil
		for _, entry in ipairs(staff.roles) do
			if type(entry) == "table" and type(entry.id) == "string" and cards[entry.id] ~= nil then
				entries[entry.id] = entry
			end
		end
		local count = if type(staff.hiredCount) == "number" then math.floor(staff.hiredCount) else 0
		local capacity = if type(staff.capacity) == "number" then math.floor(staff.capacity) else 0
		header.pill.Text = fmt("staffHiredCount", count, capacity)
		renderAll()
	end

	return {
		render = render,
		shown = function(visible: boolean)
			if not visible then
				table.clear(confirmUntil)
				showStatus("")
				renderAll()
			end
		end,
	}
end

return EmployeesTab
