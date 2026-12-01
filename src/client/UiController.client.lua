--!strict
-- HUD shell (CM2-40): the status sign (cash, day, company), its details (reputation, lot status, full
-- save line) and the one goal slot (CM2-KID2), the lot computer's Lot Manager button, and the summary
-- poll. It only sends validated requests and renders responses; the Supplier tab lives in
-- LotManagerTabs/SupplierTab.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BusinessAction") :: RemoteFunction
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Localization = require(Shared:WaitForChild("Localization"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local LotManager = require(script.Parent:WaitForChild("LotManager") :: ModuleScript)
local QuestPanel = require(script.Parent:WaitForChild("QuestPanel") :: ModuleScript)
local AdventPanel = require(script.Parent:WaitForChild("AdventPanel") :: ModuleScript)
local EventShopPanel = require(script.Parent:WaitForChild("EventShopPanel") :: ModuleScript)

local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat

local gui = UiKit.screenGui("ChristmasMarketUI", 10)

local hud = Instance.new("Frame")
hud.Name = "Hud"
hud.BackgroundColor3 = UiKit.Colors.Panel
hud.BackgroundTransparency = 0
hud.BorderSizePixel = 0
hud.Parent = gui

-- CM2-VIBE4e: the HUD is a wooden status sign with a snow cap; the wood ring sits outside the box except 4 px
-- at the bottom (clear of the toast row). The outset follows the compact state (UiKit.festive reads this table
-- on every re-layout of the frame).
local CHIP_MIN_TEXT = 12
local festiveOptions = {
	garland = false,
	outset = UiTheme.Festive.ring,
	outsetBottom = UiTheme.Festive.signOutsetBottom,
}
local function updateSignOutset(compact: boolean)
	festiveOptions.outset = UiTheme.signOutset(compact)
end
do
	local size = gui.AbsoluteSize
	updateSignOutset(UiTheme.metrics(size.X, size.Y).compact)
end
UiKit.festive(hud, festiveOptions)

-- Chip text is the player's own numbers or a status word; cash and reputation are never
-- auto-translated. A chip is plain scaled text on the sign.
local function chip(name: string, text: string, playerText: boolean): TextLabel
	local value = UiKit.label(hud, name, text, UiTheme.TextSize.Chip, playerText)
	value.BackgroundTransparency = 1
	value.TextXAlignment = Enum.TextXAlignment.Center
	value.TextScaled = true
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.Name = "ChipSize"
	constraint.MaxTextSize = UiTheme.TextSize.Chip
	constraint.MinTextSize = CHIP_MIN_TEXT
	constraint.Parent = value
	return value
end
-- CashLabel is named so playtests can compare the HUD cash with the server cash (CM2-S2).
local cashLabel = chip("CashLabel", localized("loading"), true)
local reputationLabel = chip("ReputationLabel", localized("loading"), true)
local dayLabel = chip("DayLabel", localized("hudDayUnknown"), false)
local lotStatusLabel = chip("LotStatusLabel", localized("hudLotClosed"), false)
UiKit.setIcon(cashLabel, "cash", "left", true, "Primary")
UiKit.setIcon(reputationLabel, "reputation", "left", true, "Primary")
UiKit.setIcon(dayLabel, "clock", "left", true, "Primary")
-- The Open pill is read-only: it mirrors CompanyReady and CompanyError (Valid open, Gold paused, Muted closed).
lotStatusLabel.BackgroundTransparency = 0
UiKit.corner(lotStatusLabel, UiTheme.CornerRadius.Button)
UiKit.setCardKind(lotStatusLabel, "tint", "Muted")
-- CM2-UIPOLISH: a sage dot marks Open (the pill keeps Sand and dark text, so state is not hue alone).
local openDot = Instance.new("Frame")
openDot.Name = "OpenDot"
openDot.Size = UDim2.fromOffset(8, 8)
openDot.AnchorPoint = Vector2.new(0, 0.5)
openDot.Position = UDim2.new(0, 10, 0.5, 0)
openDot.BackgroundColor3 = UiKit.Colors.Valid
openDot.BorderSizePixel = 0
openDot.ZIndex = UiTheme.Skin.z.icon
openDot.Active = false
openDot.Interactable = false
openDot.Visible = false
local openDotCorner = Instance.new("UICorner")
openDotCorner.CornerRadius = UDim.new(0.5, 0)
openDotCorner.Parent = openDot
openDot.Parent = lotStatusLabel
local chipLabels: { [string]: TextLabel } = {
	Cash = cashLabel,
	Day = dayLabel,
}

-- CM2-KID2: reputation, the lot pill and the full status line wait under the sign until it is tapped.
local details = Instance.new("Frame")
details.Name = "SignDetails"
details.BackgroundColor3 = UiKit.Colors.Panel
details.BorderSizePixel = 0
details.Active = true
details.Visible = false
UiKit.corner(details, UiTheme.CornerRadius.Panel)
details.Parent = gui
reputationLabel.Parent = details
lotStatusLabel.Parent = details

local STATUS_MAX_TEXT = UiTheme.TextSize.Small
local STATUS_MIN_TEXT = 10
local function statusLine(parent: Instance, name: string, text: string): TextLabel
	local label = UiKit.label(parent, name, text, UiTheme.TextSize.Small)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextWrapped = true
	label.TextScaled = true
	label.TextColor3 = UiKit.Colors.Muted
	label.BackgroundTransparency = 1
	local statusSize = Instance.new("UITextSizeConstraint")
	statusSize.Name = "StatusSize"
	statusSize.MaxTextSize = STATUS_MAX_TEXT
	statusSize.MinTextSize = STATUS_MIN_TEXT
	statusSize.Parent = label
	local statusInset = Instance.new("UIPadding")
	statusInset.Name = "StatusInset"
	statusInset.PaddingLeft = UDim.new(0, 8)
	statusInset.PaddingRight = UDim.new(0, 8)
	statusInset.PaddingTop = UDim.new(0, 2)
	statusInset.PaddingBottom = UDim.new(0, 2)
	statusInset.Parent = label
	return label
end
local status = statusLine(hud, "SaveStatus", "Christmas Market 2")
local detailStatus = statusLine(details, "DetailStatus", "")

-- A tap anywhere on the sign opens the details.
local signTap = Instance.new("TextButton")
signTap.Name = "SignTap"
signTap.Text = ""
signTap.BackgroundTransparency = 1
signTap.BorderSizePixel = 0
signTap.AutoButtonColor = false
signTap.Size = UDim2.fromScale(1, 1)
signTap.ZIndex = UiTheme.Skin.z.icon + 1
signTap.Parent = hud

-- The one goal (CM2-KID2) sits in the toast row; the toast covers it while shown.
local GOAL_BADGE = 28
local GOAL_BADGE_INSET = 8
local GOAL_TEXT_LEFT = 44
local goalSlot = UiKit.button(gui, "GoalSlot", "", UiKit.Colors.Row)
UiKit.setButtonKind(goalSlot, "card")
goalSlot.AutoLocalize = false
goalSlot.TextScaled = true
goalSlot.Visible = false
local goalSize = Instance.new("UITextSizeConstraint")
goalSize.Name = "GoalSize"
goalSize.MaxTextSize = UiTheme.TextSize.Body
goalSize.MinTextSize = 10
goalSize.Parent = goalSlot
local goalInset = Instance.new("UIPadding")
goalInset.Name = "GoalInset"
goalInset.PaddingLeft = UDim.new(0, GOAL_TEXT_LEFT)
goalInset.Parent = goalSlot
-- Children sit inside the padding, so the badge steps back out of it.
local goalBadge = UiKit.iconBadge(goalSlot, "quests", GOAL_BADGE, "Red")
goalBadge.Position = UDim2.fromOffset(GOAL_BADGE_INSET - GOAL_TEXT_LEFT, GOAL_BADGE_INSET)

local lotManagerButton = UiKit.addRailButton("LotManagerButton", "lotManagerButton", 10, "lotmanager")

local lastSummary: any = nil
local managerOpen = false
local currentMetrics = UiTheme.metrics(gui.AbsoluteSize.X, gui.AbsoluteSize.Y)
local refreshSummary: () -> ()
local updateMiniCards: () -> ()

local context: LotManager.TabContext = {
	request = function(action: string, payload: { [string]: any }): any
		return UiKit.request(remote, action, payload)
	end,
	refresh = function()
		refreshSummary()
	end,
	summary = function(): any?
		return lastSummary
	end,
}

-- Daily rewards and quests (CM2-G11) render from the same summary poll.
local questPanel = QuestPanel.new(context)
-- Advent calendar (CM2-A1) renders from the Advent* player attributes.
AdventPanel.new(context)
-- Event shop (CM2-45) renders summary.event from the same summary poll.
local eventPanel = EventShopPanel.new(context)

local goalLine: string? = nil
local hintBar: GuiObject? = nil
local detailsOpen = false
local detailsToken = 0

local function updateGoal()
	local text = goalLine
	if text ~= nil then
		goalSlot.Text = text
	end
	goalSlot.Visible = player:GetAttribute("CompanyReady") == true
		and text ~= nil
		and not (hintBar ~= nil and hintBar.Visible)
		and UiKit.heldModal() == nil
		and not detailsOpen
		and not UiKit.isComputerOpen()
		and hud.Visible
end

-- Details open only on a ready save with the sign shown and no modal; they close after a while.
local function setDetailsOpen(open: boolean)
	if open and (player:GetAttribute("CompanyReady") ~= true or UiKit.heldModal() ~= nil or not hud.Visible) then
		return
	end
	if detailsOpen == open then
		return
	end
	detailsOpen = open
	detailsToken += 1
	details.Visible = open
	if open then
		UiKit.setComputerOpen(false)
		local token = detailsToken
		task.delay(UiTheme.SignDetailsSeconds, function()
			if token == detailsToken then
				setDetailsOpen(false)
			end
		end)
	end
	updateGoal()
	updateMiniCards()
end

-- On a phone the open Lot Manager covers the middle of the safe area (70 % x 80 %), so the HUD and the rail step aside.
local function updateChrome()
	local hide = managerOpen and currentMetrics.compact
	hud.Visible = not hide
	UiKit.setRailHidden(hide)
	if hide then
		setDetailsOpen(false)
	end
	updateGoal()
end

-- Reminder cards under the sign (CM2-VIBE4e): Advent doors and the daily reward, while something can be claimed.
local MINI_CARD_TEXT_LEFT = 56
local function miniCard(name: string, icon: string, titleKey: string): TextButton
	local card = UiKit.button(gui, name, "", UiKit.Colors.Row)
	UiKit.setButtonKind(card, "card")
	UiKit.snowCap(card, 10)
	card.Visible = false
	local badge = UiKit.iconBadge(card, icon, 36, "Red")
	badge.Position = UDim2.fromOffset(10, 12)
	local title = UiKit.label(card, "Title", localized(titleKey), UiTheme.TextSize.Body)
	title.TextColor3 = UiKit.Colors.DarkText
	title.Position = UDim2.fromOffset(MINI_CARD_TEXT_LEFT, 8)
	title.Size = UDim2.new(1, -64, 0, 22)
	local sub = UiKit.label(card, "Sub", "", UiTheme.TextSize.Small)
	sub.TextColor3 = UiKit.Colors.Muted
	sub.Position = UDim2.fromOffset(MINI_CARD_TEXT_LEFT, 32)
	sub.Size = UDim2.new(1, -64, 0, 18)
	return card
end
local miniAdvent = miniCard("MiniAdvent", "calendar", "miniAdventTitle")
local miniDaily = miniCard("MiniDaily", "gift", "miniDailyTitle")
UiKit.onActivated(miniAdvent, function()
	UiKit.pressRail("AdventButton")
end)
UiKit.onActivated(miniDaily, function()
	UiKit.pressRail("QuestsButton")
end)

-- The AdventPanel above created its rail button; the card shows only while that button does.
local adventRailButton: GuiObject? = nil
do
	local railGui = (player:WaitForChild("PlayerGui")):FindFirstChild("HudRailUI")
	local found = if railGui then railGui:FindFirstChild("AdventButton", true) else nil
	if found and found:IsA("GuiObject") then
		adventRailButton = found
	end
end

updateMiniCards = function()
	local free = UiKit.heldModal() == nil and not detailsOpen and not UiKit.isComputerOpen()
	local doors = player:GetAttribute("AdventClaimable")
	local doorCount = if type(doors) == "number" then math.floor(doors) else 0
	local advent = adventRailButton
	local showAdvent = free and advent ~= nil and advent.Visible and doorCount > 0
	local showDaily = free and player:GetAttribute("DailyClaimable") == true
	local wanted: { TextButton } = {}
	if showAdvent then
		table.insert(wanted, miniAdvent)
		local sub = miniAdvent:FindFirstChild("Sub") :: TextLabel
		sub.Text = localizedFormat("miniAdventSub", doorCount)
	end
	if showDaily then
		table.insert(wanted, miniDaily)
		local sub = miniDaily:FindFirstChild("Sub") :: TextLabel
		sub.Text = localized("miniDailySub")
	end
	local boxes = UiTheme.miniCardBoxes(currentMetrics, #wanted)
	miniAdvent.Visible = false
	miniDaily.Visible = false
	for index, card in ipairs(wanted) do
		local placed = boxes[index]
		if placed then
			card.Position = UDim2.fromOffset(placed.x, placed.y)
			card.Size = UDim2.fromOffset(placed.w, placed.h)
			card.Visible = true
		end
	end
end
for _, attribute in { "AdventClaimable", "DailyClaimable" } do
	player:GetAttributeChangedSignal(attribute):Connect(updateMiniCards)
end
if adventRailButton then
	adventRailButton:GetPropertyChangedSignal("Visible"):Connect(updateMiniCards)
end
UiKit.onModalsChanged(updateMiniCards)

UiKit.onActivated(signTap, function()
	setDetailsOpen(not detailsOpen)
end)
UiKit.onActivated(goalSlot, function()
	UiKit.pressRail("QuestsButton")
end)
UiKit.onModalsChanged(function()
	if UiKit.heldModal() ~= nil then
		setDetailsOpen(false)
	end
	updateGoal()
end)
UiKit.onComputerToggled(function(open: boolean)
	if open then
		setDetailsOpen(false)
	end
	updateGoal()
	updateMiniCards()
end)
questPanel.onGoal(function(text: string?)
	goalLine = text
	updateGoal()
end)
task.spawn(function()
	local tutorialGui = player:WaitForChild("PlayerGui"):WaitForChild("TutorialUI")
	local bar = tutorialGui:WaitForChild("HintBar") :: GuiObject
	hintBar = bar
	bar:GetPropertyChangedSignal("Visible"):Connect(updateGoal)
	updateGoal()
end)

local manager = LotManager.new(gui, context, function(open: boolean)
	managerOpen = open
	updateChrome()
end)

UiKit.onLayout(gui, function(m)
	currentMetrics = m
	updateSignOutset(m.compact)
	local layout = UiTheme.hudLayout(m, 0)
	hud.Position = UDim2.fromOffset(layout.hud.x, layout.hud.y)
	hud.Size = UDim2.fromOffset(layout.hud.w, layout.hud.h)
	local shown: { [string]: boolean } = {}
	for _, placed in ipairs(layout.chips) do
		local label = chipLabels[placed.id]
		shown[placed.id] = true
		label.Visible = true
		label.Position = UDim2.fromOffset(placed.box.x, placed.box.y)
		label.Size = UDim2.fromOffset(placed.box.w, placed.box.h)
	end
	for id, label in pairs(chipLabels) do
		if not shown[id] then
			label.Visible = false
		end
	end
	status.Position = UDim2.fromOffset(layout.status.x, layout.status.y)
	status.Size = UDim2.fromOffset(layout.status.w, layout.status.h)
	local detailsLayout = UiTheme.signDetailsLayout(m)
	local placements: { [GuiObject]: UiTheme.Box } = {
		[details] = detailsLayout.frame,
		[reputationLabel] = detailsLayout.reputation,
		[lotStatusLabel] = detailsLayout.lot,
		[detailStatus] = detailsLayout.status,
		[goalSlot] = layout.toast,
	}
	for item, placed in pairs(placements) do
		item.Position = UDim2.fromOffset(placed.x, placed.y)
		item.Size = UDim2.fromOffset(placed.w, placed.h)
	end
	manager.applyLayout(m, layout.manager)
	updateChrome()
	updateMiniCards()
end)

-- CM2-R3: the HUD says which save runs, why it stopped, or that one must be chosen.
local function updateReady()
	local ready = player:GetAttribute("CompanyReady") == true
	local errorCode = player:GetAttribute("CompanyError")
	-- The ready lines carry a save name or a username and must not be auto-translated.
	status.AutoLocalize = not ready
	detailStatus.AutoLocalize = not ready
	-- The sign names the company only; the details carry the full line (CM2-KID2).
	local company: string
	local line: string
	if ready and player:GetAttribute("ActiveSaveRole") == "Member" then
		-- Members never receive the save name; the owner's username stands in for it.
		local ownerName = player:GetAttribute("ActiveSaveOwnerName")
		local plotId = UiTheme.plotNumber(player:GetAttribute("PlotId"))
		company = if type(ownerName) == "string"
			then localizedFormat("hudSharedCompany", ownerName)
			else localized("hudSharedCompanyUnknown")
		line = if type(ownerName) == "string"
			then localizedFormat("hudSharedSaveStatus", ownerName, plotId)
			else localizedFormat("hudSharedSaveStatusUnknown", plotId)
	elseif ready then
		company = tostring(player:GetAttribute("ActiveSaveName") or "")
		line = localizedFormat("hudSaveStatus", company, UiTheme.plotNumber(player:GetAttribute("PlotId")))
	else
		if errorCode ~= nil then
			line = localized(Localization.saveErrorKey(errorCode))
		elseif player:GetAttribute("ActiveSaveId") == nil then
			line = localized("hudChooseSave")
		else
			line = localized("saveLoading")
		end
		company = line
	end
	status.Text = company
	manager.setCompany(if ready then company else "")
	detailStatus.Text = line
	lotStatusLabel.Text = if ready
		then localized("hudLotOpen")
		elseif errorCode ~= nil then localized("hudLotPaused")
		else localized("hudLotClosed")
	if ready then
		UiKit.setCardKind(lotStatusLabel, "tint", "Sand", "DarkText")
	else
		UiKit.setCardKind(lotStatusLabel, "tint", if errorCode ~= nil then "Gold" else "Muted")
	end
	openDot.Visible = ready
	-- The Lot Manager only works on a running save.
	lotManagerButton.Visible = ready
	if not ready then
		setDetailsOpen(false)
		manager.close()
	end
	updateGoal()
end
for _, attribute in
	{
		"CompanyReady",
		"CompanyError",
		"ActiveSaveId",
		"ActiveSaveName",
		"ActiveSaveRole",
		"ActiveSaveOwnerName",
		"PlotId",
	}
do
	player:GetAttributeChangedSignal(attribute):Connect(updateReady)
end
updateReady()

-- The day chip shows "Day n · h:mm" with the world clock (Lighting.ClockTime, set by DayNight); it only writes
-- the label when the text changes.
local currentDay: number? = nil
local function updateDayChip()
	local day = currentDay
	local text = if day ~= nil
		then localizedFormat("hudDayClock", day, UiTheme.clockText(Lighting.ClockTime))
		else localized("hudDayUnknown")
	if dayLabel.Text ~= text then
		-- The clock text is built from numbers; only the unknown-day word may be auto-translated.
		dayLabel.AutoLocalize = day == nil
		dayLabel.Text = text
	end
end
Lighting:GetPropertyChangedSignal("ClockTime"):Connect(updateDayChip)

local function renderChips(summary: any)
	if type(summary) ~= "table" then
		cashLabel.Text = localized("loading")
		reputationLabel.Text = localized("loading")
		currentDay = nil
		updateDayChip()
		return
	end
	cashLabel.Text = localizedFormat("hudCash", UiTheme.formatMoney(summary.cash))
	reputationLabel.Text = tostring(math.floor(summary.reputation))
	currentDay = if type(summary.day) == "number" then math.floor(summary.day) else nil
	updateDayChip()
end

refreshSummary = function()
	if player:GetAttribute("CompanyReady") ~= true then
		return
	end
	local response = UiKit.request(remote, "Company.GetSummary", {})
	if not (response.ok and response.data) then
		return
	end
	lastSummary = response.data
	renderChips(response.data)
	manager.render(response.data)
	questPanel.render(response.data)
	eventPanel.render(response.data)
end
player:GetAttributeChangedSignal("CompanyReady"):Connect(refreshSummary)
-- A switched save starts from its own summary, never the previous save's figures.
player:GetAttributeChangedSignal("ActiveSaveId"):Connect(function()
	lastSummary = nil
	renderChips(nil)
	manager.render(nil)
	questPanel.render(nil)
	eventPanel.render(nil)
	refreshSummary()
end)

UiKit.onActivated(lotManagerButton, manager.toggle)

-- CM2-UIOPEN: Studio hook "openmanager <tab>": the tray opens as the computer prompt opens it, then the
-- manager opens as its rail button does, on the named tab (default Tree Supplier).
UiKit.setStudioAction("openmanager", function(tabName: string)
	if player:GetAttribute("CompanyReady") ~= true then
		return { ok = false, errorCode = "NoSave" }
	end
	if player:GetAttribute("PlotId") == nil then
		return { ok = false, errorCode = "NoLot" }
	end
	local tabId = UiTheme.lotManagerTabId(tabName)
	if not tabId then
		return { ok = false, errorCode = "UnknownTab" }
	end
	UiKit.closeModals()
	UiKit.setComputerOpen(true)
	manager.select(tabId)
	manager.open()
	return { ok = manager.isOpen(), tab = tabId, errorCode = if manager.isOpen() then nil else "NotOpened" }
end)

task.spawn(function()
	while gui.Parent do
		refreshSummary()
		task.wait(5)
	end
end)
