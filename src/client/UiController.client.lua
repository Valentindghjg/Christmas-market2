--!strict
-- HUD shell (CM2-40): the pills (cash, reputation, lot status, day), their details (full save line) and
-- the one goal slot (CM2-KID2), the lot computer's Lot Manager button, and the summary
-- poll. It only sends validated requests and renders responses; the Supplier tab lives in
-- LotManagerTabs/SupplierTab.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AvatarEditorService = game:GetService("AvatarEditorService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BusinessAction") :: RemoteFunction
local Shared = ReplicatedStorage:WaitForChild("Shared")
local FavoritePrompt = require(Shared:WaitForChild("FavoritePrompt"))
local GoalLadder = require(Shared:WaitForChild("GoalLadder"))
local GoalPop = require(Shared:WaitForChild("GoalPop"))
local GoalRoute = require(Shared:WaitForChild("GoalRoute")) -- CM2-AUDITFIX1c
local BoostHud = require(Shared:WaitForChild("BoostHud")) -- CM2-BOOSTHUD
local Localization = require(Shared:WaitForChild("Localization"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiSkins = require(script.Parent:WaitForChild("UiSkins") :: ModuleScript) -- CM2-SHOPAPPEAL-b
local Effects = require(script.Parent:WaitForChild("Effects") :: ModuleScript)
local FirstSaleBurst = require(script.Parent:WaitForChild("FirstSaleBurst") :: ModuleScript)
local LotManager = require(script.Parent:WaitForChild("LotManager") :: ModuleScript)
local QuestPanel = require(script.Parent:WaitForChild("QuestPanel") :: ModuleScript)
local AdventPanel = require(script.Parent:WaitForChild("AdventPanel") :: ModuleScript)
local BoostChips = require(script.Parent:WaitForChild("BoostChips") :: ModuleScript) -- CM2-BOOSTHUD
local DecorShopPanel = require(script.Parent:WaitForChild("DecorShopPanel") :: ModuleScript) -- CM2-DECO1
-- CM2-DECO3
local DecorCratePanel = require(script.Parent:WaitForChild("DecorCratePanel") :: ModuleScript)
local DecorPlaceMode = require(script.Parent:WaitForChild("DecorPlaceMode") :: ModuleScript)
local LayoutMode = require(script.Parent:WaitForChild("LayoutMode") :: ModuleScript) -- CM2-32/33a
local EventShopPanel = require(script.Parent:WaitForChild("EventShopPanel") :: ModuleScript)
local GamepadNav = require(script.Parent:WaitForChild("GamepadNav") :: ModuleScript) -- CM2-GAMEPAD

local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat

local gui = UiKit.screenGui("ChristmasMarketUI", 10)

-- CM2-UIREF-HUD (mockup #s3 / #p3): the HUD is a stack of four pills top-right (cash, reputation, lot, day), a
-- transparent frame. A tap on the stack opens the details with the full save line.
local hud = Instance.new("Frame")
hud.Name = "Hud"
hud.BackgroundTransparency = 1
hud.BorderSizePixel = 0
hud.Parent = gui

local PILL_MIN_TEXT = UiTheme.HudTextMin
local PILL_ICONS: { [string]: string } = { Cash = "cash", Reputation = "reputation", Lot = "store", Day = "clock" }

type Pill = { frame: Frame, badge: Frame, title: TextLabel? }
local pills: { [string]: Pill } = {}

local function newPill(id: string): Pill
	local frame = Instance.new("Frame")
	frame.Name = id .. "Pill"
	frame.BackgroundColor3 = UiKit.Colors.Row
	frame.BorderSizePixel = 0
	frame.Parent = hud
	UiKit.card(frame)
	local badge = UiKit.iconBadge(
		frame,
		PILL_ICONS[id],
		UiTheme.HudPills.regular.rowBadge,
		if id == "Lot" then "Pine" else "Gold"
	)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	local pill: Pill = { frame = frame, badge = badge, title = nil }
	pills[id] = pill
	return pill
end

-- A pill text is the player's own numbers or a status word: plain scaled text, never auto-translated for numbers.
local function pillLabel(parent: Instance, name: string, text: string, playerText: boolean): TextLabel
	local value = UiKit.label(parent, name, text, UiTheme.TextSize.Chip, playerText)
	value.BackgroundTransparency = 1
	value.TextScaled = true
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.Name = "PillSize"
	constraint.MaxTextSize = UiTheme.TextSize.Chip
	constraint.MinTextSize = PILL_MIN_TEXT
	constraint.Parent = value
	return value
end

local function pillTitle(pill: Pill, name: string, key: string)
	local title = pillLabel(pill.frame, name, localized(key), false)
	title.TextColor3 = UiKit.Colors.Muted
	pill.title = title
end

local cashPill = newPill("Cash")
local reputationPill = newPill("Reputation")
local lotPill = newPill("Lot")
local dayPill = newPill("Day")

-- CashLabel is named so playtests can compare the HUD cash with the server cash (CM2-S2).
local cashLabel = pillLabel(cashPill.frame, "CashLabel", localized("loading"), true)
pillTitle(reputationPill, "ReputationTitle", "hudReputationTitle")
local reputationLabel = pillLabel(reputationPill.frame, "ReputationLabel", localized("loading"), true)
pillTitle(lotPill, "LotTitle", "hudYourLot")
local lotStatusLabel = pillLabel(lotPill.frame, "LotStatusLabel", localized("hudLotClosed"), false)
local dayLabel = pillLabel(dayPill.frame, "DayLabel", localized("hudDayUnknown"), false)
for _, value in { cashLabel, reputationLabel, dayLabel } do
	value.TextXAlignment = Enum.TextXAlignment.Right
	value.TextColor3 = UiKit.Colors.GoldText
end
lotStatusLabel.TextXAlignment = Enum.TextXAlignment.Center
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

-- CM2-KID2: the full status line waits under the pills until they are tapped.
local details = Instance.new("Frame")
details.Name = "SignDetails"
details.BackgroundColor3 = UiKit.Colors.Panel
details.BorderSizePixel = 0
details.Active = true
details.Visible = false
UiKit.corner(details, UiTheme.CornerRadius.Panel)
details.Parent = gui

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
local detailStatus = statusLine(details, "DetailStatus", "")

-- A tap anywhere on the pills opens the details.
local signTap = UiKit.hitArea(hud, "SignTap")
signTap.ZIndex = UiTheme.Skin.z.icon + 1

-- CM2-SHOPAPPEAL-b: the "+" left of the cash pill opens the Robux shop on the Cash tab. A transparent tap area
-- (at least HitMin) with a round Face; the owner's art_btn_cash_plus replaces the Face look once ready.
local cashPlus = UiKit.hitArea(hud, "CashPlus")
cashPlus.ZIndex = UiTheme.Skin.z.icon + 2
local cashPlusFace = UiKit.label(cashPlus, "Face", localized("hudCashPlus"), UiTheme.TextSize.Chip)
cashPlusFace.AnchorPoint = Vector2.zero
cashPlusFace.BackgroundTransparency = 0
cashPlusFace.BackgroundColor3 = UiKit.Colors.Valid
cashPlusFace.BorderSizePixel = 0
cashPlusFace.TextColor3 = UiKit.Colors.Cream
cashPlusFace.TextScaled = true
cashPlusFace.TextXAlignment = Enum.TextXAlignment.Center
cashPlusFace.Active = false
cashPlusFace.Interactable = false
cashPlusFace.ZIndex = cashPlus.ZIndex + 1
local cashPlusCorner = Instance.new("UICorner")
cashPlusCorner.CornerRadius = UDim.new(0.5, 0)
cashPlusCorner.Parent = cashPlusFace
local function paintCashPlus()
	local content = UiSkins.content("art_btn_cash_plus")
	if content == nil then
		return
	end
	local found = cashPlusFace:FindFirstChild("Art")
	local image: ImageLabel
	if found ~= nil and found:IsA("ImageLabel") then
		image = found
	else
		image = Instance.new("ImageLabel")
		image.Name = "Art"
		image.BackgroundTransparency = 1
		image.BorderSizePixel = 0
		image.Active = false
		image.Interactable = false
		image.ScaleType = Enum.ScaleType.Fit
		image.Size = UDim2.fromScale(1, 1)
		image.ZIndex = cashPlusFace.ZIndex
		image.Parent = cashPlusFace
	end
	image.Image = content
	image.ImageColor3 = UiKit.Colors.ArtTint
	cashPlusFace.BackgroundTransparency = 1
	cashPlusFace.TextTransparency = 1
end
paintCashPlus()
UiSkins.onReady(paintCashPlus, cashPlusFace)
UiKit.onActivated(cashPlus, function()
	UiKit.requestShop("Cash")
end)
UiKit.setCashPlus(cashPlus)

-- The one goal (CM2-KID2) sits in the toast row; the toast covers it while shown.
local GOAL_BADGE = 28
local GOAL_BADGE_INSET = 8
local goalSlot = UiKit.button(gui, "GoalSlot", "", UiKit.Colors.Row)
UiKit.setButtonKind(goalSlot, "card")
goalSlot.AutoLocalize = false
goalSlot.TextScaled = true
goalSlot.Visible = false
local goalSize = Instance.new("UITextSizeConstraint")
goalSize.Name = "GoalSize"
goalSize.MaxTextSize = UiTheme.TextSize.Body
goalSize.MinTextSize = UiTheme.TextSize.GoalMin
goalSize.Parent = goalSlot
local goalInset = Instance.new("UIPadding")
goalInset.Name = "GoalInset"
goalInset.PaddingLeft = UDim.new(0, UiTheme.GoalBar.textLeft)
goalInset.Parent = goalSlot
-- Children sit inside the padding, so the badge steps back out of it.
local goalBadge = UiKit.iconBadge(goalSlot, "quests", GOAL_BADGE, "Red")
goalBadge.Position = UDim2.fromOffset(GOAL_BADGE_INSET - UiTheme.GoalBar.textLeft, GOAL_BADGE_INSET)
-- CM2-ONB4: progress bar of the ladder goal along the card's bottom edge, under the text.
local goalBar = Instance.new("Frame")
goalBar.Name = "GoalBar"
goalBar.BackgroundColor3 = UiKit.Colors.Sand -- CM2-HOTFIX1-A: a sand track with a thin dark stroke
goalBar.BorderSizePixel = 0
goalBar.Visible = false
goalBar.Parent = goalSlot
local goalBarCorner = Instance.new("UICorner")
goalBarCorner.CornerRadius = UDim.new(0, 3)
goalBarCorner.Parent = goalBar
local goalBarStroke = Instance.new("UIStroke")
goalBarStroke.Name = "GoalBarStroke"
goalBarStroke.Thickness = 1
goalBarStroke.Color = UiKit.Colors.DarkText
goalBarStroke.Transparency = 0.6
goalBarStroke.Parent = goalBar
local goalFill = Instance.new("Frame")
goalFill.Name = "GoalFill"
goalFill.BackgroundColor3 = UiKit.Colors.Valid
goalFill.BorderSizePixel = 0
goalFill.Size = UDim2.fromScale(0, 1)
goalFill.Parent = goalBar
local goalFillCorner = Instance.new("UICorner")
goalFillCorner.CornerRadius = UDim.new(0, 3)
goalFillCorner.Parent = goalFill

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
local decorPanel = DecorShopPanel.new(context) -- CM2-DECO1
-- CM2-DECO3: the Decorate tile renders summary.decorCrate; the own plot's pick-up prompts.
local decorCratePanel = DecorCratePanel.new(context)
DecorPlaceMode.bindPickUp(context.request, context.refresh)
LayoutMode.bind(context.request, context.refresh) -- CM2-32/33a
GamepadNav.start() -- CM2-GAMEPAD

local goalLine: string? = nil
local hintBar: GuiObject? = nil
local detailsOpen = false
local detailsToken = 0

-- CM2-GOALPOP: the card pops for UiTheme.GoalBannerSeconds per new goal, then slides out; `questKey` is the
-- quest panel's goal identity, `toastLabel` the centre toast (a visible toast hides the card).
local banner = GoalPop.newBanner()
local questKey: string? = nil
local toastLabel: GuiObject? = nil
local goalBox: UiTheme.Box? = nil
local goalShown = false
local slideToken = 0

local function tutorialActive(): boolean
	local step = player:GetAttribute("TutorialStep")
	return step ~= "Done" and step ~= "Skipped"
end

-- CM2-TUT5: the card waits for the tutorial to end, not only for the hint bar to hide.
local function canPop(): boolean
	return player:GetAttribute("CompanyReady") == true
		and goalLine ~= nil
		and not (hintBar ~= nil and hintBar.Visible)
		and UiKit.heldModal() == nil
		and not detailsOpen
		and not UiKit.isComputerOpen()
		and hud.Visible
		and not (toastLabel ~= nil and toastLabel.Visible)
		and not tutorialActive()
end

local slideTween: Tween? = nil

local function finishSlide(token: number, want: boolean, box: UiTheme.Box)
	if token ~= slideToken then
		return
	end
	if slideTween ~= nil then
		slideTween:Cancel()
		slideTween = nil
	end
	goalSlot.Position = UDim2.fromOffset(box.x, box.y)
	goalSlot.Visible = want
end

local function setGoalShown(want: boolean, slide: boolean)
	if want == goalShown then
		return
	end
	goalShown = want
	if want then
		UiKit.markPopup("goal") -- CM2-AUDITFIX1a: Studio hook "popuplog"
	end
	slideToken += 1
	local token = slideToken
	if slideTween ~= nil then
		slideTween:Cancel()
		slideTween = nil
	end
	local box = goalBox
	if box == nil then
		goalSlot.Visible = want
		return
	end
	local motion = UiTheme.Motion
	if want then
		goalSlot.Position = UDim2.fromOffset(box.x, box.y - motion.toastSlide)
		goalSlot.Visible = true
		local tween = TweenService:Create(
			goalSlot,
			TweenInfo.new(motion.toastTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = UDim2.fromOffset(box.x, box.y) }
		)
		slideTween = tween
		tween:Play()
		task.delay(motion.toastTime, finishSlide, token, true, box)
	elseif slide then
		local tween = TweenService:Create(
			goalSlot,
			TweenInfo.new(motion.toastTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.fromOffset(box.x, box.y - motion.toastSlide) }
		)
		slideTween = tween
		tween:Play()
		task.delay(motion.toastTime, finishSlide, token, false, box)
	else
		goalSlot.Visible = false
		goalSlot.Position = UDim2.fromOffset(box.x, box.y)
	end
end

local function updateGoal()
	local text = goalLine
	if text ~= nil then
		goalSlot.Text = text
	end
	local showing = GoalPop.showing(banner)
	setGoalShown(canPop() and showing, not showing)
end

-- CM2-ONB4: the ladder goal from the summary (nil after the last goal or before a summary) wins
-- over today's quest line from the quest panel.
local questLine: string? = nil
local ladderGoal: any = nil
-- CM2-ONB3B: the cash gained by the save's first sale (or, CM2-ONB4, a collected goal) until the next
-- summary rolls it into the figure.
local pendingFirstSale: number? = nil
local goalClaiming = false

-- CM2-FAVPROMPT: after goal 2 is collected, ask once per session to favorite the experience (no reward).
-- It waits while the tutorial is active and fires when that ends; the flag is set before the call.
local favoritePrompted = false
local favoritePending = false
local function tryFavoritePrompt()
	if not favoritePending or favoritePrompted or tutorialActive() then
		return
	end
	favoritePending = false
	favoritePrompted = true
	pcall(AvatarEditorService.PromptSetFavorite, AvatarEditorService, game.PlaceId, Enum.AvatarItemType.Asset, true)
end
player:GetAttributeChangedSignal("TutorialStep"):Connect(function()
	task.delay(3, tryFavoritePrompt)
	updateGoal() -- CM2-TUT5: the goal card may pop once the tutorial ends
end)

local function computeGoal()
	if type(ladderGoal) == "table" then
		if ladderGoal.complete == true then
			goalLine = localizedFormat("hudGoalCollect", UiTheme.formatMoney(ladderGoal.rewardCash))
		elseif ladderGoal.kind == "SellTrees" then
			goalLine = localizedFormat(
				"hudGoalLine",
				localizedFormat("hudGoalSellTrees", ladderGoal.target),
				localizedFormat("questProgress", tostring(ladderGoal.have), tostring(ladderGoal.target))
			)
		else
			goalLine = localized(ladderGoal.textKey)
		end
		-- CM2-HOTFIX1-A: no bar for a complete or a one-step goal.
		local showBar = GoalLadder.showsBar(ladderGoal)
		goalBar.Visible = showBar
		goalInset.PaddingBottom = UDim.new(0, if showBar then UiTheme.goalTextBottom() else 0)
		goalFill.Size = UDim2.fromScale(GoalLadder.fraction(ladderGoal), 1)
		goalFill.BackgroundColor3 = if ladderGoal.complete == true then UiKit.Colors.Gold else UiKit.Colors.Valid
	else
		goalLine = questLine
		goalBar.Visible = false
		goalInset.PaddingBottom = UDim.new(0, 0)
	end
	local key: string? = nil
	if type(ladderGoal) == "table" then
		key = GoalPop.ladderKey(ladderGoal)
	else
		key = questKey
	end
	-- CM2-AUDITFIX1c (C-02): every ladder and quest goal stays on the card.
	local sticky = key ~= nil
	GoalPop.setKey(banner, key, UiTheme.GoalBannerSeconds, sticky)
	updateGoal()
end

-- Details open with the pills shown and no modal (also before CompanyReady); they close after a while.
local function setDetailsOpen(open: boolean)
	if open and (UiKit.heldModal() ~= nil or not hud.Visible) then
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

-- The open Lot Manager, the save picker and the dialog panels (shop, quests, advent, event, finder, team, music)
-- are shown without the HUD, so the pills, the rail and the action tiles step aside on every screen
-- (CM2-UIREF-HUD D4, A5).
local function updateChrome()
	local hide = UiTheme.hudHiddenBy(managerOpen, UiKit.baseLayerOpen(), UiKit.heldModal())
	hud.Visible = not hide and not UiKit.isComputerOpen()
	UiKit.setRailHidden(hide, UiKit.baseLayerOpen())
	if hide then
		setDetailsOpen(false)
	end
	updateGoal()
	updateMiniCards()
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
	BoostChips.refresh()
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
	local boxes = UiTheme.miniCardBoxes(currentMetrics, #wanted, BoostChips.count())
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
for _, attribute in { "AdventClaimable", "DailyClaimable", "TutorialStep" } do
	player:GetAttributeChangedSignal(attribute):Connect(updateMiniCards)
end
if adventRailButton then
	adventRailButton:GetPropertyChangedSignal("Visible"):Connect(updateMiniCards)
end
UiKit.onModalsChanged(updateMiniCards)

-- CM2-BOOSTHUD: the timed-boost chips under the pills; they step aside for the sign details and the docked
-- phone tutorial bar, and push the reminder cards down.
BoostChips.mount(gui, function(): boolean
	return BoostHud.visible({
		hudVisible = hud.Visible,
		detailsOpen = detailsOpen,
		compact = currentMetrics.compact,
		heldModal = UiKit.heldModal(),
		tutorialStep = player:GetAttribute("TutorialStep"),
	})
end, updateMiniCards)

UiKit.onActivated(signTap, function()
	setDetailsOpen(not detailsOpen)
end)
UiKit.onModalsChanged(function()
	if UiKit.heldModal() ~= nil then
		setDetailsOpen(false)
	end
	updateChrome()
end)
UiKit.onComputerToggled(function(open: boolean)
	if open then
		setDetailsOpen(false)
	end
	updateChrome()
	updateMiniCards()
end)
questPanel.onGoal(function(text: string?, key: string?)
	questLine = text
	questKey = key
	computeGoal()
end)
-- CM2-GOALPOP: the one timer; it runs only while the card could show, and slides the card out at its end.
RunService.Heartbeat:Connect(function(dt: number)
	if banner.remaining > 0 and not banner.sticky then
		local was = GoalPop.showing(banner)
		GoalPop.tick(banner, dt, canPop())
		if was and not GoalPop.showing(banner) then
			updateGoal()
		end
	end
end)
task.spawn(function()
	local tutorialGui = player:WaitForChild("PlayerGui"):WaitForChild("TutorialUI")
	local bar = tutorialGui:WaitForChild("HintBar") :: GuiObject
	hintBar = bar
	bar:GetPropertyChangedSignal("Visible"):Connect(updateGoal)
	updateGoal()
end)
task.spawn(function()
	local toast =
		player:WaitForChild("PlayerGui"):WaitForChild("ChristmasMarketNotifications"):WaitForChild("Toast") :: GuiObject
	toastLabel = toast
	toast:GetPropertyChangedSignal("Visible"):Connect(updateGoal)
	updateGoal()
end)

local manager = LotManager.new(gui, context, function(open: boolean)
	managerOpen = open
	updateChrome()
end)

-- CM2-AUDITFIX1c (C-07): the one-time Settings hint after goal SettingsHintStep, once per session.
local settingsHintShown = false

-- CM2-AUDITFIX1c (C-01): a met goal is collected; a Parking, Hire, Lot or HQ goal opens the Lot Manager on its
-- tab with the buy button highlighted; without a ladder goal the Quests window opens.
UiKit.onActivated(goalSlot, function()
	local action = GoalRoute.tapAction(ladderGoal)
	if action == "Claim" then
		-- CM2-ONB4: one tap collects a met ladder goal on the server.
		if goalClaiming then
			return
		end
		goalClaiming = true
		local collectedStep = ladderGoal.step
		local response = UiKit.request(remote, "Goal.Claim", { step = ladderGoal.step })
		if response.ok and type(response.data) == "table" then
			if FavoritePrompt.shouldPrompt(collectedStep, favoritePrompted or favoritePending) then
				favoritePending = true
				task.delay(3, tryFavoritePrompt)
			end
			if GoalRoute.settingsHintDue(collectedStep) and not settingsHintShown then
				settingsHintShown = true
				task.delay(4, UiKit.showLocalToast, "settingsHintToast")
			end
			-- The next summary rolls the cash figure up, as at the first sale.
			pendingFirstSale = response.data.cash
			FirstSaleBurst.burst(gui, cashPill.frame)
		end
		goalClaiming = false
		task.spawn(refreshSummary)
	elseif action == "Route" then
		local route = GoalRoute.forGoal(ladderGoal)
		if route ~= nil then
			UiKit.closeModals()
			setDetailsOpen(false)
			manager.focus(route)
		end
	elseif action == "Quests" then
		UiKit.pressRail("QuestsButton")
	end
end)

-- Positions the parts of one pill; `placed` is its box relative to the Hud.
local function layoutPill(id: string, placed: UiTheme.Box, m: UiTheme.Metrics)
	local p = if m.compact then UiTheme.HudPills.compact else UiTheme.HudPills.regular
	local pill = pills[id]
	local size = if id == "Cash" then p.badge else p.rowBadge
	local pad = math.floor((placed.h - size) / 2)
	pill.frame.Position = UDim2.fromOffset(placed.x, placed.y)
	pill.frame.Size = UDim2.fromOffset(placed.w, placed.h)
	pill.badge.Size = UDim2.fromOffset(size, size)
	pill.badge.Position = UDim2.new(0, pad, 0.5, 0)
	local titleLabel = pill.title :: TextLabel?
	local t = UiTheme.pillTextLayout(m, id, placed, if titleLabel then titleLabel.Text else nil)
	local function put(label: TextLabel, b: UiTheme.Box, maxText: number)
		label.Position = UDim2.fromOffset(b.x, b.y)
		label.Size = UDim2.fromOffset(b.w, b.h)
		local constraint = label:FindFirstChild("PillSize")
		if constraint and constraint:IsA("UITextSizeConstraint") then
			constraint.MaxTextSize = maxText
		end
	end
	if id == "Cash" then
		put(cashLabel, t.value, t.valueMax)
	elseif id == "Day" then
		put(dayLabel, t.value, t.valueMax)
	elseif id == "Reputation" then
		put(reputationLabel, t.value, t.valueMax)
	else
		lotStatusLabel.AnchorPoint = Vector2.new(0, 0)
		put(lotStatusLabel, t.value, t.valueMax)
		local dot = if m.compact then 6 else 8
		openDot.Size = UDim2.fromOffset(dot, dot)
		openDot.Position = UDim2.new(0, if m.compact then 5 else 10, 0.5, 0)
	end
	if titleLabel then
		titleLabel.Visible = t.title ~= nil
		if t.title then
			put(titleLabel, t.title, p.labelText)
		end
	end
end

UiKit.onLayout(gui, function(m)
	currentMetrics = m
	local layout = UiTheme.hudLayout(m, 0)
	hud.Position = UDim2.fromOffset(layout.hud.x, layout.hud.y)
	hud.Size = UDim2.fromOffset(layout.hud.w, layout.hud.h)
	for _, placed in ipairs(layout.pills) do
		layoutPill(placed.id, placed.box, m)
	end
	-- CM2-SHOPAPPEAL-b: the "+" tap area and its cash-pill-high Face.
	-- The tap area stays on screen; the Face stays level with the cash pill (Amendment 2).
	local plusHit = layout.cashPlusHit
	cashPlus.Position = UDim2.fromOffset(plusHit.x, plusHit.y)
	cashPlus.Size = UDim2.fromOffset(plusHit.w, plusHit.h)
	cashPlusFace.Position = UDim2.fromOffset(layout.cashPlus.x - plusHit.x, layout.cashPlus.y - plusHit.y)
	cashPlusFace.Size = UDim2.fromOffset(layout.cashPlus.w, layout.cashPlus.h)
	local detailsLayout = UiTheme.signDetailsLayout(m)
	BoostChips.layout(m)
	local placements: { [GuiObject]: UiTheme.Box } = {
		[details] = detailsLayout.frame,
		[detailStatus] = detailsLayout.status,
		[goalSlot] = layout.toast,
	}
	for item, placed in pairs(placements) do
		item.Position = UDim2.fromOffset(placed.x, placed.y)
		item.Size = UDim2.fromOffset(placed.w, placed.h)
	end
	goalBox = layout.toast
	local barBox = UiTheme.goalBar(layout.toast.w, layout.toast.h)
	goalBar.Position = UDim2.fromOffset(barBox.x, barBox.y)
	goalBar.Size = UDim2.fromOffset(barBox.w, barBox.h)
	manager.applyLayout(m, layout.manager)
	updateChrome()
	updateMiniCards()
end)

-- CM2-R3: the HUD says which save runs, why it stopped, or that one must be chosen.
local function updateReady()
	local ready = player:GetAttribute("CompanyReady") == true
	local errorCode = player:GetAttribute("CompanyError")
	-- The ready lines carry a save name or a username and must not be auto-translated.
	detailStatus.AutoLocalize = not ready
	-- The company name goes to the Lot Manager; the details carry the full line (CM2-KID2).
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

-- CM2-G18: the last shown cash, so a rise plays the Cash effect (nil after a reset).
local lastCash: number? = nil

local function renderChips(summary: any)
	if type(summary) ~= "table" then
		FirstSaleBurst.cancel()
		pendingFirstSale = nil
		lastCash = nil
		cashLabel.Text = localized("loading")
		reputationLabel.Text = localized("loading")
		currentDay = nil
		updateDayChip()
		return
	end
	if type(summary.cash) == "number" then
		if lastCash ~= nil and summary.cash > lastCash and pendingFirstSale == nil then
			Effects.play("Cash")
		end
		lastCash = summary.cash
		if pendingFirstSale ~= nil then
			FirstSaleBurst.roll(cashLabel, math.max(0, summary.cash - pendingFirstSale), summary.cash, function()
				return lastCash
			end)
			pendingFirstSale = nil
		end
	end
	if not FirstSaleBurst.isRolling() then
		cashLabel.Text = localizedFormat("hudCash", UiTheme.formatMoney(summary.cash))
	end
	reputationLabel.Text = UiTheme.shortCount(summary.reputation)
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
	-- The ladder goal is set before the quest panel renders, so the quest card's key is not burned on a
	-- goal the ladder is about to replace.
	ladderGoal = response.data.goal
	questPanel.render(response.data)
	eventPanel.render(response.data)
	decorPanel.render(response.data) -- CM2-DECO1
	decorCratePanel.render(response.data) -- CM2-DECO3
	computeGoal()
end
-- CM2-AUDITFIX1c Amendment 1 (B-24): the goal card forgets the previous save's goal and hides until the new
-- summary arrives.
local function clearGoal()
	ladderGoal = nil
	goalLine = nil
	questLine = nil
	questKey = nil
	computeGoal()
end
player:GetAttributeChangedSignal("CompanyReady"):Connect(function()
	if player:GetAttribute("CompanyReady") ~= true then
		clearGoal()
	end
end)
player:GetAttributeChangedSignal("CompanyReady"):Connect(refreshSummary)
-- A switched save starts from its own summary, never the previous save's figures.
player:GetAttributeChangedSignal("ActiveSaveId"):Connect(function()
	lastSummary = nil
	banner = GoalPop.newBanner()
	clearGoal()
	renderChips(nil)
	manager.render(nil)
	questPanel.render(nil)
	eventPanel.render(nil)
	decorPanel.render(nil) -- CM2-DECO1
	decorCratePanel.render(nil) -- CM2-DECO3
	refreshSummary()
end)

UiKit.onActivated(lotManagerButton, manager.toggle)

-- CM2-ONB3B: the server sets FirstSaleAmount, then FirstSaleAt, at the save's first sale: coins, one
-- Cash sound and confetti now; the next summary rolls the cash figure up by the amount.
player:GetAttributeChangedSignal("FirstSaleAt"):Connect(function()
	local amount = player:GetAttribute("FirstSaleAmount")
	pendingFirstSale = if type(amount) == "number" and amount >= 0 then amount else 0
	FirstSaleBurst.burst(gui, cashPill.frame)
	task.spawn(refreshSummary)
end)

-- CM2-ONB3B: Studio hook "firstsale <amount>": the same burst and roll on the shown cash.
UiKit.setStudioAction("firstsale", function(arg: string)
	local cash = lastCash
	if player:GetAttribute("CompanyReady") ~= true or cash == nil then
		return { ok = false, errorCode = "NoSave" }
	end
	local amount = tonumber(arg) or 25
	FirstSaleBurst.burst(gui, cashPill.frame)
	FirstSaleBurst.roll(cashLabel, math.max(0, cash - amount), cash, function()
		return lastCash
	end)
	return { ok = true, rolling = FirstSaleBurst.isRolling(), pieces = FirstSaleBurst.pieceCount() }
end)

-- CM2-ONB4: Studio hook "goalcard": what the goal card shows and what gates it (for playtest
-- step 90). Arg "settle" first closes open windows, the computer and the details (Amendment 2).
UiKit.setStudioAction("goalcard", function(arg: string)
	if arg == "settle" then
		UiKit.closeModals()
		UiKit.setComputerOpen(false)
		setDetailsOpen(false)
		GoalPop.replay(banner, UiTheme.GoalBannerSeconds)
		updateGoal()
	end
	local bar = hintBar
	return {
		ok = true,
		visible = goalSlot.Visible,
		shown = goalShown,
		y = goalSlot.Position.Y.Offset,
		restY = goalBox and goalBox.y or false,
		text = goalSlot.Text,
		bar = goalBar.Visible,
		fill = goalFill.Size.X.Scale,
		blockers = {
			ready = player:GetAttribute("CompanyReady") == true,
			text = goalLine ~= nil,
			hint = bar ~= nil and bar.Visible,
			modal = UiKit.heldModal() or false,
			details = detailsOpen,
			computer = UiKit.isComputerOpen(),
			hud = hud.Visible,
			toast = toastLabel ~= nil and toastLabel.Visible,
		},
		pop = { key = banner.key, remaining = banner.remaining, sticky = banner.sticky },
	}
end)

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

-- CM2-AUDITFIX1c: Studio hook "goalroute <kind>": the goal tap's route for a ladder goal kind; reports the tab,
-- the focused card and whether its button glows.
local function routeButtonHighlighted(card: string?, buttonName: string?): boolean
	if card == nil or buttonName == nil then
		return false
	end
	local frame = gui:FindFirstChild("LotManager")
	local cardObject = frame and frame:FindFirstChild(card, true)
	if cardObject == nil then
		return false
	end
	for _, descendant in ipairs(cardObject:GetDescendants()) do
		if
			descendant.Name == buttonName
			and descendant:IsA("GuiButton")
			and descendant:GetAttribute("KitHighlight") == true
		then
			return true
		end
	end
	return false
end

UiKit.setStudioAction("goalroute", function(kind: string)
	local route = GoalRoute.Routes[kind]
	if route == nil then
		return { ok = false, errorCode = "UnknownKind" }
	end
	UiKit.closeModals()
	manager.focus(route)
	task.wait(1.5)
	local report = manager.focusReport()
	return {
		ok = true,
		open = manager.isOpen(),
		tab = manager.selected(),
		card = report.card,
		highlighted = routeButtonHighlighted(report.card, report.button),
	}
end)

-- CM2-SHOPAPPEAL-c: "Order it now" on the purchase celebration opens the Tree Supplier, only while the
-- computer tray is open (the celebration checks that itself before asking).
UiKit.onSupplierRequested(function()
	if not UiKit.isComputerOpen() then
		return
	end
	UiKit.closeModals()
	manager.select(UiTheme.lotManagerTabId(nil) :: string)
	manager.open()
end)

task.spawn(function()
	while gui.Parent do
		refreshSummary()
		task.wait(5)
	end
end)
