--!strict
-- Save panel of the join from the air (CM2-SPAWN): the saves for the held lot, one tab per save
-- size, with Start, Rename and Delete; a first visit shows one big Start. Without a hold a Start
-- that needs a lot sends the player to the lot picker; Back always returns to it (CM2-SPAWNc).
-- The panel only sends Save.* requests; the server validates and owns every result. Mobile first.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local JoinRoute = require(Shared:WaitForChild("JoinRoute"))
local Localization = require(Shared:WaitForChild("Localization"))
local SaveSummary = require(Shared:WaitForChild("SaveSummary"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)

local SavePanel = {}

-- Last Save.Start outcome, read by the Studio playtest hook (CM2-SPAWNc A1).
local lastStart: { code: string?, route: string? } = {}

export type Callbacks = {
	request: (action: string, payload: { [string]: any }) -> any, -- nil while another is in flight
	onBack: () -> (),
	onJoinFriend: () -> (),
	onLost: () -> (),
	onNeedLot: (saveId: string?) -> (),
	teleportTo: (payload: { [string]: any }) -> (),
}
export type Options = { live: boolean?, preferSaveId: string? }

type CardSizes = {
	pad: number,
	gap: number,
	textGap: number, -- between the emblem and the name
	emblem: number,
	nameText: number,
	statText: number,
	renameWidth: number,
	renameHeight: number,
	renameText: number,
	startY: number,
	startHeight: number,
	startText: number,
	trashWidth: number,
	height: number,
}
type Parts = {
	panel: Frame,
	title: TextLabel,
	subtitle: TextLabel,
	tabs: Frame,
	tabButtons: { [string]: TextButton },
	cards: ScrollingFrame,
	empty: TextLabel,
	newSave: TextButton,
	first: Frame,
	firstStart: TextButton,
	bottom: Frame,
	joinFriend: TextButton,
	back: TextButton,
	errorLabel: TextLabel,
	confirm: Frame,
	ask: TextLabel,
	confirmDelete: TextButton,
	confirmKeep: TextButton,
}
type Session = {
	data: any,
	callbacks: Callbacks,
	live: boolean,
	preferSaveId: string?,
	tab: string,
	busy: boolean,
	renaming: string?,
	nameBox: TextBox?,
	deleting: any,
	starts: { TextButton },
	ui: Parts,
	scrollToEnd: boolean?, -- CM2-POLISH-2: a new save was created; the next render scrolls to its card
}

local CONFIG = UiTheme.SavePanel
local COMPACT = CONFIG.compact
local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat
local Colors = UiKit.Colors
local PINE = Colors.Pine
local CREAM = Colors.Cream
local GOLD = Colors.Gold
local RED = Colors.Red

local SIZES = { "Solo", "Duo", "Trio", "Quad" }

-- Mockup px at 1920x1080 that UiTheme.SavePanel does not name.
local SIDE_PAD = 48
local TOP_PAD = 56
local BOTTOM_PAD = 24
local GAP = 24
local SMALL_GAP = 6
local TAB_GAP = 14
local CARD_PAD = 22
local CARD_BOTTOM = 26
local CARD_GAP = 16
local ROW_GAP = 20
local RENAME_TEXT = 24
local FIRST_EMBLEM_TOP = 80
local FIRST_START_TOP = 90
local SNOW_HEIGHT = 44
local CONFIRM_HEIGHT = 76
local MIN_TEXT = 14
-- Phones: emblem to name, the smallest first-visit emblem, and NewSave behind the cards.
local COMPACT_TEXT_GAP = 8
local COMPACT_RENAME_WIDTH = 96 -- CM2-POLISH-2: "Rename" fits on one line on phones
local MIN_FIRST_EMBLEM = 40
local NEW_SAVE_ORDER = 1000000

local gui = UiKit.screenGui("SavePanelUI", CONFIG.displayOrder)
gui:SetAttribute("Open", false)

local session: Session? = nil
local metrics: UiTheme.Metrics? = nil

-- Scale -------------------------------------------------------------------------------------

local function scale(): number
	local m = metrics
	if not m then
		return 1
	end
	return math.clamp(math.min(m.width / 1920, m.height / 1080), 0.5, 1)
end

local function px(value: number): number
	return math.floor(value * scale() + 0.5)
end

local function textPx(value: number): number
	return math.max(MIN_TEXT, px(value))
end

local function buttonPx(value: number): number
	return math.max(UiTheme.MinTouch, px(value))
end

local function box(item: GuiObject, x: number, y: number, w: number, h: number)
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(w, h)
end

-- Layout ------------------------------------------------------------------------------------

local function isCompact(): boolean
	local m = metrics
	return m ~= nil and m.compact
end

-- The first visit's tree badge; replaced on every layout.
local function clearFirstEmblem(ui: Parts)
	local emblem = ui.first:FindFirstChild("Emblem")
	if emblem then
		emblem:Destroy()
	end
end

local function addFirstEmblem(ui: Parts, size: number, anchorY: number, y: number)
	local badge = UiKit.iconBadge(ui.first, "emblem", size, "Red", "Gold")
	badge.Name = "Emblem"
	badge.AnchorPoint = Vector2.new(0.5, anchorY)
	badge.Position = UDim2.new(0.5, 0, 0, y)
end

local function arrangeDesktop(current: Session, width: number, height: number)
	local ui = current.ui
	ui.title.Visible = true
	ui.subtitle.Visible = true
	ui.newSave.Parent = ui.panel

	local side = px(SIDE_PAD)
	local inner = width - 2 * side
	local gap = px(GAP)
	local smallGap = px(SMALL_GAP)
	local titleHeight = textPx(CONFIG.titleText) + 4
	local subHeight = textPx(CONFIG.subText) + 4
	local y = px(TOP_PAD)
	ui.title.TextSize = textPx(CONFIG.titleText)
	box(ui.title, side, y, inner, titleHeight)
	y += titleHeight + smallGap
	ui.subtitle.TextSize = textPx(CONFIG.subText)
	box(ui.subtitle, side, y, inner, subHeight)
	y += subHeight + gap

	local bottomHeight = buttonPx(CONFIG.bottomHeight)
	local errorHeight = if ui.errorLabel.Text ~= "" then 2 * textPx(CONFIG.statText) + 4 else 0
	local errorY = height - px(BOTTOM_PAD) - errorHeight
	local bottomY = errorY - bottomHeight - (if errorHeight > 0 then smallGap else 0)
	ui.errorLabel.TextSize = textPx(CONFIG.statText)
	box(ui.errorLabel, side, errorY, inner, errorHeight)
	box(ui.bottom, side, bottomY, inner, bottomHeight)
	local half = (inner - smallGap * 2) // 2
	ui.joinFriend.TextSize = textPx(CONFIG.tabText)
	box(ui.joinFriend, 0, 0, half, bottomHeight)
	ui.back.TextSize = textPx(CONFIG.tabText)
	box(ui.back, inner - half, 0, half, bottomHeight)

	-- First visit: emblem and Start between the subtitle and the bottom row.
	local available = math.max(0, bottomY - gap - y)
	local startHeight = buttonPx(CONFIG.firstStartHeight)
	local emblemSize = math.max(0, math.min(px(CONFIG.firstEmblem), available - startHeight - smallGap))
	local spare = math.max(0, available - emblemSize - startHeight)
	local emblemY = math.min(px(FIRST_EMBLEM_TOP), spare // 2)
	local startY = emblemY + emblemSize + math.min(px(FIRST_START_TOP), spare - emblemY)
	box(ui.first, side, y, inner, available)
	ui.firstStart.TextSize = textPx(CONFIG.firstStartText)
	box(ui.firstStart, 0, startY, inner, startHeight)
	clearFirstEmblem(ui)
	if ui.first.Visible and emblemSize > 0 then
		addFirstEmblem(ui, emblemSize, 0, emblemY)
	end

	local tabHeight = buttonPx(CONFIG.tabHeight)
	local tabGap = px(TAB_GAP)
	local tabWidth = (inner - 3 * tabGap) // 4
	box(ui.tabs, side, y, inner, tabHeight)
	for index, size in ipairs(SIZES) do
		local tab = ui.tabButtons[size]
		tab.TextSize = textPx(CONFIG.tabText)
		box(tab, (index - 1) * (tabWidth + tabGap), 0, tabWidth, tabHeight)
	end
	local cardsY = y + tabHeight + gap
	local newHeight = buttonPx(CONFIG.newHeight)
	local newY = bottomY - gap - newHeight
	ui.newSave.TextSize = textPx(CONFIG.newText)
	box(ui.newSave, side, newY, inner, newHeight)
	box(ui.cards, side, cardsY, inner, math.max(0, newY - gap - cardsY))
	UiKit.clipOutward(ui.cards)

	ui.empty.TextSize = textPx(CONFIG.subText)
	ui.empty.Size = UDim2.new(1, 0, 0, textPx(CONFIG.subText) * 2)

	local confirmButton = buttonPx(CONFIRM_HEIGHT)
	local askHeight = textPx(CONFIG.nameText) + 4
	local middle = height // 2
	ui.ask.TextSize = textPx(CONFIG.nameText)
	box(ui.ask, side, middle - askHeight - smallGap, inner, askHeight)
	ui.confirmDelete.TextSize = textPx(CONFIG.tabText)
	box(ui.confirmDelete, side, middle + smallGap, half, confirmButton)
	ui.confirmKeep.TextSize = textPx(CONFIG.tabText)
	box(ui.confirmKeep, side + inner - half, middle + smallGap, half, confirmButton)
end

-- Phones (A2): fixed px, no title, and NewSave scrolls with the cards.
local function arrangeCompact(current: Session, width: number, height: number)
	local ui = current.ui
	local firstVisit = current.data.firstVisit == true
	local side, gap, button = COMPACT.side, COMPACT.gap, COMPACT.button
	local inner = width - 2 * side
	local errorLines = if ui.errorLabel.Text ~= "" then 2 else 0
	local rows = UiTheme.savePanelCompactRows(height, errorLines)
	local subHeight = COMPACT.hintText + 4

	ui.title.Visible = false
	ui.subtitle.Visible = firstVisit
	ui.subtitle.TextSize = COMPACT.hintText
	box(ui.subtitle, side, COMPACT.top, inner, subHeight)

	ui.errorLabel.TextSize = COMPACT.statText
	box(ui.errorLabel, side, rows.errorY, inner, if errorLines > 0 then rows.bottomY - gap - rows.errorY else 0)
	box(ui.bottom, side, rows.bottomY, inner, button)
	local half = (inner - gap) // 2
	ui.joinFriend.TextSize = COMPACT.buttonText
	box(ui.joinFriend, 0, 0, half, button)
	ui.back.TextSize = COMPACT.buttonText
	box(ui.back, inner - half, 0, half, button)

	-- First visit: Start above the bottom row, the emblem in the room under the subtitle.
	local firstY = COMPACT.top + subHeight + gap
	local startY = rows.bottomY - gap - COMPACT.firstStart
	local room = math.max(0, startY - gap - firstY)
	local emblemSize = math.min(px(CONFIG.firstEmblem), room)
	box(ui.first, side, firstY, inner, math.max(0, rows.bottomY - gap - firstY))
	ui.firstStart.TextSize = COMPACT.startText
	box(ui.firstStart, 0, startY - firstY, inner, COMPACT.firstStart)
	clearFirstEmblem(ui)
	if ui.first.Visible and emblemSize >= MIN_FIRST_EMBLEM then
		addFirstEmblem(ui, emblemSize, 0.5, room // 2)
	end

	local tabWidth = (inner - 3 * gap) // 4
	box(ui.tabs, side, rows.tabsY, inner, button)
	for index, size in ipairs(SIZES) do
		local tab = ui.tabButtons[size]
		tab.TextSize = COMPACT.buttonText
		box(tab, (index - 1) * (tabWidth + gap), 0, tabWidth, button)
	end
	ui.newSave.Parent = ui.cards
	ui.newSave.LayoutOrder = NEW_SAVE_ORDER
	ui.newSave.TextSize = COMPACT.buttonText
	ui.newSave.Size = UDim2.new(1, 0, 0, button)
	box(ui.cards, side, rows.cardsY, inner, rows.cardsHeight)
	UiKit.clipOutward(ui.cards)

	ui.empty.TextSize = COMPACT.hintText
	ui.empty.Size = UDim2.new(1, 0, 0, COMPACT.hintText * 2)

	local middle = height // 2
	local askHeight = COMPACT.nameText + 4
	ui.ask.TextSize = COMPACT.nameText
	box(ui.ask, side, middle - askHeight - gap, inner, askHeight)
	ui.confirmDelete.TextSize = COMPACT.buttonText
	box(ui.confirmDelete, side, middle + gap, half, button)
	ui.confirmKeep.TextSize = COMPACT.buttonText
	box(ui.confirmKeep, side + inner - half, middle + gap, half, button)
end

-- Places the fixed parts; the cards size themselves in render().
local function arrange()
	local current, m = session, metrics
	if not (current and m) then
		return
	end
	local ui = current.ui
	local width = math.min(px(CONFIG.size[1]), math.floor((if m.compact then 0.7 else 0.42) * m.width))
	local height = math.min(px(CONFIG.size[2]), math.floor((if m.compact then 0.8 else 0.96) * m.height))
	ui.panel.AnchorPoint = Vector2.new(1, 0.5)
	ui.panel.Position = UDim2.new(1, -px(CONFIG.inset), 0.5, 0)
	ui.panel.Size = UDim2.fromOffset(width, height)
	UiKit.snowCap(ui.panel, px(SNOW_HEIGHT))
	if m.compact then
		arrangeCompact(current, width, height)
	else
		arrangeDesktop(current, width, height)
	end
end

-- Colours and state ---------------------------------------------------------------------------

local function setStartEnabled(button: TextButton, enabled: boolean)
	button.Active = enabled
	UiKit.setEnabled(button, enabled, PINE)
	if enabled then
		button.TextColor3 = CREAM
	end
end

local function setBusy(current: Session, busy: boolean)
	current.busy = busy
	for _, start in ipairs(current.starts) do
		setStartEnabled(start, not busy)
	end
end

-- The session while it takes taps: no Start in flight and no delete question open.
local function idle(): Session?
	local current = session
	if current and not current.busy and current.deleting == nil then
		return current
	end
	return nil
end

local function errorText(code: unknown): string
	return localized(Localization.saveErrorKey(code))
end

-- The card's day, cash and rating line (CM2-SAVESTAT); nil without a valid server summary.
local function summaryText(summary: any): string?
	if not SaveSummary.isValid(summary) then
		return nil
	end
	local cash = UiTheme.formatMoney(summary.cash)
	if summary.ratingTenths ~= nil then
		return localizedFormat("saveRowStats", summary.day, cash, string.format("%.1f", summary.ratingTenths / 10))
	end
	return localizedFormat("saveRowStatsNew", summary.day, cash)
end

local render: () -> ()
local startSave: (saveId: string?) -> ()

-- Rows ----------------------------------------------------------------------------------------

local function submitRename(current: Session, saveId: string, name: string)
	local response = current.callbacks.request("Save.Rename", { saveId = saveId, name = name })
	if session ~= current then
		return
	end
	if response == nil then
		render()
		return
	end
	if not response.ok then
		SavePanel.showError(errorText(response.errorCode))
	end
	SavePanel.refresh()
end

local function openDelete(current: Session, row: any)
	current.deleting = row
	current.ui.confirm.Visible = true
end

local function closeDelete(current: Session)
	current.deleting = nil
	current.ui.confirm.Visible = false
end

local function cardSizes(): CardSizes
	if isCompact() then
		local pad, button = COMPACT.cardPad, COMPACT.button
		local startY = 2 * pad + button
		return {
			pad = pad,
			gap = COMPACT.gap,
			textGap = COMPACT_TEXT_GAP,
			emblem = COMPACT.emblem,
			nameText = COMPACT.nameText,
			statText = COMPACT.statText,
			renameWidth = COMPACT_RENAME_WIDTH,
			renameHeight = button,
			renameText = MIN_TEXT,
			startY = startY,
			startHeight = COMPACT.start,
			startText = COMPACT.startText,
			trashWidth = button,
			height = startY + COMPACT.start + pad,
		}
	end
	local pad = px(CARD_PAD)
	local gap = px(ROW_GAP)
	local emblem = px(CONFIG.emblem)
	local nameText = textPx(CONFIG.nameText)
	local statText = textPx(CONFIG.statText)
	local renameHeight = buttonPx(CONFIG.renameSize[2])
	local startHeight = buttonPx(CONFIG.startHeight)
	local startY = pad + math.max(emblem, nameText + statText + 8, renameHeight) + gap
	return {
		pad = pad,
		gap = gap,
		textGap = gap,
		emblem = emblem,
		nameText = nameText,
		statText = statText,
		renameWidth = buttonPx(CONFIG.renameSize[1]),
		renameHeight = renameHeight,
		renameText = textPx(RENAME_TEXT),
		startY = startY,
		startHeight = startHeight,
		startText = textPx(CONFIG.startText),
		trashWidth = buttonPx(CONFIG.trashWidth),
		height = startY + startHeight + px(CARD_BOTTOM),
	}
end

local function buildCard(current: Session, row: any, order: number, selected: boolean)
	local owner = row.role ~= "Member"
	local sizes = cardSizes()
	local pad, gap = sizes.pad, sizes.gap
	local nameHeight = sizes.nameText + 4
	local statHeight = sizes.statText + 4
	local renameWidth, trashWidth = sizes.renameWidth, sizes.trashWidth
	local startY, startHeight = sizes.startY, sizes.startHeight

	local card = Instance.new("Frame")
	card.Name = "Card_" .. row.saveId
	card.LayoutOrder = order
	card.BackgroundColor3 = Colors.Row
	card.BorderSizePixel = 0
	card.Size = UDim2.new(1, 0, 0, sizes.height)
	card.Parent = current.ui.cards
	UiKit.card(card)

	local emblem = UiKit.iconBadge(card, "emblem", sizes.emblem, "Red", "Gold")
	emblem.Name = "Emblem"
	emblem.Position = UDim2.fromOffset(pad, pad)

	local textX = pad + sizes.emblem + sizes.textGap
	local nameWidth = UDim2.new(1, -(textX + pad + (if owner then renameWidth + gap else 0)), 0, nameHeight)
	if owner and current.renaming == row.saveId then
		local nameBox = UiKit.textBox(card, "Name", localized("saveNamePlaceholder"))
		nameBox.Text = row.name
		nameBox.Position = UDim2.fromOffset(textX, pad)
		nameBox.Size = nameWidth
		current.nameBox = nameBox
		nameBox.FocusLost:Connect(function(enterPressed: boolean)
			if session ~= current or current.nameBox ~= nameBox then
				return
			end
			current.nameBox = nil
			current.renaming = nil
			if enterPressed then
				submitRename(current, row.saveId, nameBox.Text)
			else
				render()
			end
		end)
		task.defer(function()
			if session == current and current.nameBox == nameBox then
				nameBox:CaptureFocus()
			end
		end)
	else
		-- A member never receives the save name; the owner's username stands in for it.
		local shownName = if owner
			then row.name
			elseif type(row.ownerName) == "string" then localizedFormat("savePanelTeamOf", row.ownerName)
			else localized("sharedSaveNameUnknown")
		-- Save names and usernames are player text.
		local name = UiKit.label(card, "Name", shownName, sizes.nameText, true)
		name.Position = UDim2.fromOffset(textX, pad)
		name.Size = nameWidth
	end

	local stats = UiKit.label(card, "Stats", "", sizes.statText)
	stats.TextColor3 = Colors.Muted
	stats.Position = UDim2.fromOffset(textX, pad + nameHeight)
	stats.Size = UDim2.new(1, -(textX + pad), 0, statHeight)
	local text = summaryText(row.summary)
	stats.Visible = row.elsewhere == true or text ~= nil
	if row.elsewhere == true then
		if type(row.hostName) == "string" then
			stats.Text = localizedFormat("saveRowElsewhere", row.hostName)
			-- Contains a username.
			stats.AutoLocalize = false
		else
			stats.Text = localized("saveRowElsewhereUnknown")
		end
	elseif text ~= nil then
		stats.Text = text
	end

	local startButton = UiKit.button(card, "Start", localized("savePanelStart"), PINE, sizes.startText)
	startButton.Position = UDim2.fromOffset(pad, startY)
	startButton.Size = UDim2.new(1, -(2 * pad + (if owner then trashWidth + gap else 0)), 0, startHeight)
	if selected then
		-- The card shows the selection; its Start stays pine.
		UiKit.setSelected(card :: any, true)
	end
	table.insert(current.starts, startButton)
	setStartEnabled(startButton, not current.busy)
	UiKit.onActivated(startButton, function()
		if idle() == current then
			startSave(row.saveId)
		end
	end)

	if not owner then
		return
	end
	local rename = UiKit.button(card, "Rename", localized("savePanelRename"), CREAM, sizes.renameText)
	rename.AnchorPoint = Vector2.new(1, 0)
	rename.Position = UDim2.new(1, -pad, 0, pad)
	rename.Size = UDim2.fromOffset(renameWidth, sizes.renameHeight)
	rename.TextWrapped = false -- CM2-POLISH-2
	UiKit.setIcon(rename, "rename", "left", true)
	UiKit.onActivated(rename, function()
		if idle() == current then
			SavePanel.showError("")
			current.renaming = row.saveId
			render()
		end
	end)

	local trash = UiKit.button(card, "Trash", localized("closeGlyph"), RED, sizes.startText)
	trash.AnchorPoint = Vector2.new(1, 0)
	trash.Position = UDim2.new(1, -pad, 0, startY)
	trash.Size = UDim2.fromOffset(trashWidth, startHeight)
	UiKit.setArtImage(trash, "trash")
	UiKit.onActivated(trash, function()
		if idle() == current then
			SavePanel.showError("")
			openDelete(current, row)
		end
	end)
end

-- The preferred save when listed, else the first (the list comes last played first).
local function selectedRow(current: Session): any
	local saves = current.data.saves
	if current.preferSaveId ~= nil then
		for _, row in ipairs(saves) do
			if row.saveId == current.preferSaveId then
				return row
			end
		end
	end
	return saves[1]
end

local function setFill(button: TextButton, color: Color3, textColor: Color3?)
	UiKit.setFill(button, color)
	if textColor then
		button.TextColor3 = textColor
	end
end

render = function()
	local current = session
	if not current then
		return
	end
	local ui = current.ui
	local data = current.data
	local firstVisit = data.firstVisit == true
	ui.title.Text = localized(if firstVisit then "savePanelTitleFirst" else "savePanelTitle")
	ui.subtitle.Text = localized(if firstVisit then "savePanelFirstHint" else "savePanelHint")
	ui.first.Visible = firstVisit
	ui.tabs.Visible = not firstVisit
	ui.cards.Visible = not firstVisit
	ui.newSave.Visible = not firstVisit
	ui.back.Visible = true

	for size, tab in pairs(ui.tabButtons) do
		local active = size == current.tab
		setFill(tab, if active then PINE else CREAM, if active then CREAM else nil)
	end

	local maxSaves = if type(data.maxSaves) == "number" then data.maxSaves else math.huge
	local canCreate = #data.saves < maxSaves
	ui.newSave.Active = canCreate
	UiKit.setEnabled(ui.newSave, canCreate, GOLD)
	if canCreate then
		ui.newSave.TextColor3 = CREAM
	end

	current.nameBox = nil
	current.starts = {}
	for _, child in ipairs(ui.cards:GetChildren()) do
		if string.sub(child.Name, 1, 5) == "Card_" then
			child:Destroy()
		end
	end
	arrange()
	local shown = 0
	if firstVisit then
		table.insert(current.starts, ui.firstStart)
		setStartEnabled(ui.firstStart, not current.busy)
	else
		local selected = selectedRow(current)
		for _, row in ipairs(data.saves) do
			if row.size == current.tab then
				shown += 1
				buildCard(current, row, shown, row == selected)
			end
		end
	end
	ui.empty.Visible = shown == 0
	if current.scrollToEnd then
		-- CM2-POLISH-2: the new save's card (the last one) scrolls into view once the list has laid out.
		current.scrollToEnd = nil
		local cards = ui.cards
		task.defer(function()
			RunService.Heartbeat:Wait()
			cards.CanvasPosition = Vector2.new(0, math.max(0, cards.AbsoluteCanvasSize.Y - cards.AbsoluteWindowSize.Y))
		end)
	end
end

-- Start ---------------------------------------------------------------------------------------

local function lost(current: Session)
	SavePanel.close()
	current.callbacks.onLost()
end

-- Save.Start (nil: the first visit's start save). A failed Start drops the server's hold, so
-- the panel holds the lot again before it answers (CM2-SPAWN A1.1).
startSave = function(saveId: string?)
	local current = session
	if not current or current.busy then
		return
	end
	closeDelete(current)
	SavePanel.showError("")
	setBusy(current, true)
	local payload: { [string]: any } = if saveId then { saveId = saveId } else {}
	local response = current.callbacks.request("Save.Start", payload)
	local reheld = false
	while session == current do
		if response == nil then
			lastStart = { route = "NoResponse" }
			setBusy(current, false)
			return
		end
		if response.ok then
			lastStart = { route = "Ok" }
			SavePanel.close()
			return
		end
		local code = response.errorCode
		local route = JoinRoute.afterStartFailure(code, SavePanel.holding(), reheld)
		lastStart = { code = if type(code) == "string" then code else tostring(code), route = route }
		if route == "Teleport" then
			local first = current.data.saves[1]
			local target = saveId or (first and first.saveId)
			if target == nil then
				-- A first visit knows no save to follow.
				SavePanel.showError(errorText(code))
			else
				current.callbacks.teleportTo({ saveId = target })
			end
			if session == current then
				setBusy(current, false)
			end
			return
		end
		if route == "Lost" then
			lost(current)
			return
		end
		if route == "NeedLot" then
			SavePanel.close()
			current.callbacks.onNeedLot(saveId)
			return
		end
		if route == "Error" then
			break
		end
		reheld = true
		local held = current.callbacks.request("Save.Hold", { plotId = current.data.plotId })
		if session ~= current then
			return
		end
		if held == nil then
			setBusy(current, false)
			return
		end
		if not held.ok then
			lost(current)
			return
		end
		current.data = table.clone(held.data)
		render()
		if code ~= "NoHold" then
			break
		end
		response = current.callbacks.request("Save.Start", payload)
	end
	if session ~= current then
		return
	end
	SavePanel.showError(errorText(response.errorCode))
	setBusy(current, false)
end

-- Build ---------------------------------------------------------------------------------------

local function plain(parent: Instance, name: string): Frame
	local value = Instance.new("Frame")
	value.Name = name
	value.BackgroundTransparency = 1
	value.BorderSizePixel = 0
	value.Parent = parent
	return value
end

local function centered(parent: Instance, name: string, text: string, textSize: number, color: Color3): TextLabel
	local value = UiKit.label(parent, name, text, textSize)
	value.TextXAlignment = Enum.TextXAlignment.Center
	value.TextColor3 = color
	return value
end

local function build(): Parts
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.BackgroundColor3 = Colors.Panel
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Parent = gui
	UiKit.window(panel, { garland = true })

	local title = centered(panel, "Title", "", textPx(CONFIG.titleText), PINE)
	local subtitle = centered(panel, "Subtitle", "", textPx(CONFIG.subText), Colors.Header)
	subtitle.TextWrapped = true

	local tabs = plain(panel, "Tabs")
	local tabButtons: { [string]: TextButton } = {}
	for _, size in ipairs(SIZES) do
		tabButtons[size] =
			UiKit.button(tabs, "Tab_" .. size, localized("savePanelTab" .. size), CREAM, textPx(CONFIG.tabText))
	end

	local cards = Instance.new("ScrollingFrame")
	cards.Name = "Cards"
	cards.BackgroundTransparency = 1
	cards.BorderSizePixel = 0
	cards.ClipsDescendants = true
	cards.ScrollBarImageColor3 = Colors.Sand
	cards.ScrollBarThickness = 6
	cards.CanvasSize = UDim2.new()
	cards.AutomaticCanvasSize = Enum.AutomaticSize.Y
	cards.ScrollingDirection = Enum.ScrollingDirection.Y
	cards.Parent = panel
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, px(CARD_GAP))
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = cards
	local empty = centered(cards, "Empty", localized("savePanelEmpty"), textPx(CONFIG.subText), Colors.Muted)
	empty.TextWrapped = true
	empty.Visible = false

	local newSave = UiKit.button(panel, "NewSave", localized("savePanelNew"), GOLD, textPx(CONFIG.newText))

	local first = plain(panel, "First")
	local firstStart = UiKit.button(first, "Start", localized("savePanelStart"), PINE, textPx(CONFIG.firstStartText))

	local bottom = plain(panel, "Bottom")
	local joinFriend = UiKit.button(bottom, "JoinFriend", localized("joinFriendButton"), CREAM, textPx(CONFIG.tabText))
	local back = UiKit.button(bottom, "Back", localized("savePanelBack"), CREAM, textPx(CONFIG.tabText))

	local errorLabel = centered(panel, "Error", "", textPx(CONFIG.statText), RED)
	errorLabel.TextWrapped = true

	-- Covers the panel while it asks; the taps below are ignored meanwhile (idle).
	local confirm = Instance.new("Frame")
	confirm.Name = "Confirm"
	confirm.BackgroundColor3 = Colors.Panel
	confirm.BorderSizePixel = 0
	confirm.Active = true
	confirm.Size = UDim2.fromScale(1, 1)
	confirm.ZIndex = 10
	confirm.Visible = false
	confirm.Parent = panel
	UiKit.corner(confirm, UiTheme.CornerRadius.Panel)
	local ask = centered(confirm, "Ask", localized("savePanelDeleteAsk"), textPx(CONFIG.nameText), Colors.DarkText)
	local confirmDelete = UiKit.button(confirm, "Delete", localized("savePanelDelete"), RED, textPx(CONFIG.tabText))
	local confirmKeep = UiKit.button(confirm, "Keep", localized("savePanelKeep"), CREAM, textPx(CONFIG.tabText))

	return {
		panel = panel,
		title = title,
		subtitle = subtitle,
		tabs = tabs,
		tabButtons = tabButtons,
		cards = cards,
		empty = empty,
		newSave = newSave,
		first = first,
		firstStart = firstStart,
		bottom = bottom,
		joinFriend = joinFriend,
		back = back,
		errorLabel = errorLabel,
		confirm = confirm,
		ask = ask,
		confirmDelete = confirmDelete,
		confirmKeep = confirmKeep,
	}
end

local function connect(current: Session)
	local ui = current.ui
	for size, tab in pairs(ui.tabButtons) do
		UiKit.onActivated(tab, function()
			if idle() == current then
				SavePanel.showError("")
				current.tab = size
				current.renaming = nil
				render()
			end
		end)
	end
	UiKit.onActivated(ui.newSave, function()
		if idle() ~= current or not ui.newSave.Active then
			return
		end
		SavePanel.showError("")
		local response = current.callbacks.request("Save.Create", { size = current.tab })
		if session ~= current or response == nil then
			return
		end
		if not response.ok then
			SavePanel.showError(errorText(response.errorCode))
			return
		end
		current.scrollToEnd = true
		SavePanel.refresh()
	end)
	UiKit.onActivated(ui.firstStart, function()
		if idle() == current then
			startSave(nil)
		end
	end)
	UiKit.onActivated(ui.joinFriend, function()
		if idle() == current then
			current.callbacks.onJoinFriend()
		end
	end)
	UiKit.onActivated(ui.back, function()
		if idle() ~= current then
			return
		end
		current.busy = true
		if SavePanel.holding() then
			current.callbacks.request("Save.Release", {})
			if session ~= current then
				return
			end
		end
		SavePanel.close()
		current.callbacks.onBack()
	end)
	UiKit.onActivated(ui.confirmDelete, function()
		local row = current.deleting
		if session ~= current or row == nil then
			return
		end
		closeDelete(current)
		local response = current.callbacks.request("Save.Delete", { saveId = row.saveId, confirmName = row.name })
		if session ~= current or response == nil then
			return
		end
		if not response.ok then
			SavePanel.showError(errorText(response.errorCode))
		end
		SavePanel.refresh()
	end)
	UiKit.onActivated(ui.confirmKeep, function()
		if session == current then
			closeDelete(current)
		end
	end)
end

UiKit.onLayout(gui, function(m)
	metrics = m
	render()
end)

-- API ---------------------------------------------------------------------------------------

-- data is the Save.Hold data (saves, firstVisit, maxSaves, plotId), or the Save.List data when
-- options.live (with elsewhere = true when every lot is taken).
function SavePanel.open(data: any, callbacks: Callbacks, options: Options?)
	SavePanel.close()
	local chosen: Options = options or {}
	local copy = table.clone(data)
	if type(copy.saves) ~= "table" then
		copy.saves = {}
	end
	local current: Session = {
		data = copy,
		callbacks = callbacks,
		live = chosen.live == true,
		preferSaveId = chosen.preferSaveId,
		tab = "Solo",
		busy = false,
		renaming = nil,
		nameBox = nil,
		deleting = nil,
		starts = {},
		ui = build(),
	}
	local selected = selectedRow(current)
	if selected and table.find(SIZES, selected.size) then
		current.tab = selected.size
	end
	session = current
	connect(current)
	gui:SetAttribute("Open", true)
	render()
end

function SavePanel.close()
	local current = session
	if not current then
		return
	end
	session = nil
	current.ui.panel:Destroy()
	gui:SetAttribute("Open", false)
end

function SavePanel.isOpen(): boolean
	return session ~= nil
end

function SavePanel.showError(text: string)
	local current = session
	if not current or current.ui.errorLabel.Text == text then
		return
	end
	current.ui.errorLabel.Text = text
	arrange()
end

-- Reads the save list again and rebuilds the panel.
function SavePanel.refresh()
	local current = session
	if not current then
		return
	end
	local response = current.callbacks.request("Save.List", {})
	if session ~= current or response == nil then
		return
	end
	if not response.ok or type(response.data) ~= "table" or type(response.data.saves) ~= "table" then
		SavePanel.showError(errorText(response.errorCode))
		return
	end
	current.data.saves = response.data.saves
	current.data.maxSaves = response.data.maxSaves
	render()
end

-- Starts a save from outside the panel (Join friend while a lot is held).
function SavePanel.startSave(saveId: string)
	startSave(saveId)
end

-- True while the open panel has a held lot.
function SavePanel.holding(): boolean
	local current = session
	return current ~= nil and not current.live and current.data.elsewhere ~= true
end

-- The last Save.Start outcome (code and route), for the Studio playtest hook.
function SavePanel.lastStart(): { code: string?, route: string? }
	return table.clone(lastStart)
end

return SavePanel
