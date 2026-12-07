--!strict
-- Daily rewards and quests panel (CM2-G11, docs/archive/plans/CM2-G11.md): the 7-day streak with its
-- claim button and the group line from the Daily* player attributes, and the save's quest
-- board from the company summary (`summary.quests`). It only sends Daily.Claim and
-- Quest.Claim through the validated BusinessAction remote; the server owns every reward.
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GoalPop = require(Shared:WaitForChild("GoalPop"))
local PostTutorial = require(Shared:WaitForChild("PostTutorial")) -- CM2-AUDITFIX1a
local SpawnPopups = require(Shared:WaitForChild("SpawnPopups"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiSkins = require(script.Parent:WaitForChild("UiSkins") :: ModuleScript)
local LotManager = require(script.Parent:WaitForChild("LotManager") :: ModuleScript)

local QuestPanel = {}

export type Panel = {
	render: (summary: any?) -> (),
	-- CM2-KID2: the HUD's one goal line; called once on registration and on every change.
	-- CM2-GOALPOP: `key` names the goal itself (not its progress) so the HUD pops it once.
	onGoal: (listener: (text: string?, key: string?) -> ()) -> (),
}

local MODAL_ID = "Quests"
local BUTTON_HEIGHT = UiTheme.MinTouch
local ROW_HEIGHT = 72
local CLAIM_WIDTH = 120
local SLOT_COUNT = 4
local DAY_COUNT = #GameConfig.DailyRewards.Days

local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat
local textLabel = UiKit.label
local textButton = UiKit.button
local corner = UiKit.corner

local PANEL = UiKit.Colors.Panel
local ROW = UiKit.Colors.Row
local GOLD_TEXT = UiKit.Colors.GoldText
local PRIMARY = UiKit.Colors.Primary
local SAND = UiKit.Colors.Sand

local ERROR_KEYS: { [string]: string } = {
	AlreadyClaimed = "rewardErrorClaimed",
	Incomplete = "questErrorIncomplete",
	BonusLocked = "questErrorLocked",
	QuestsRotated = "questErrorRotated",
	RateLimited = "shopErrorBusy",
	ClaimBusy = "shopErrorBusy",
}

local function errorText(code: unknown): string
	local key = if type(code) == "string" then ERROR_KEYS[code] else nil
	return localized(key or "rewardErrorFailed")
end

local function formatTime(seconds: number): string
	local whole = math.max(0, math.floor(seconds))
	return localizedFormat("questsTime", whole // 3600, (whole % 3600) // 60)
end

local function setButton(button: TextButton, text: string, active: boolean)
	button.Text = text
	-- CM2-AUDITFIX1g (B-10): a disabled button looks disabled (grey fill, muted text).
	UiKit.setEnabled(button, active, if active then PRIMARY else SAND)
end

local function questText(row: any): string
	if row.kind == "SalesCash" then
		return localizedFormat(row.textKey, UiTheme.formatMoney(row.target))
	end
	return localizedFormat(row.textKey, row.target)
end

local function progressText(row: any): string
	if row.kind == "SalesCash" then
		return localizedFormat("questProgress", UiTheme.formatMoney(row.progress), UiTheme.formatMoney(row.target))
	end
	return localizedFormat("questProgress", tostring(row.progress), tostring(row.target))
end

local function rewardText(row: any): string
	if type(row.rewardReputation) == "number" and row.rewardReputation > 0 then
		return localizedFormat("questRewardBoth", UiTheme.formatMoney(row.rewardCash), row.rewardReputation)
	end
	return localizedFormat("questRewardCash", UiTheme.formatMoney(row.rewardCash))
end

local function listFrame(parent: Instance, name: string, order: number, height: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.LayoutOrder = order
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Size = UDim2.new(1, -8, 0, height)
	frame.Parent = parent
	return frame
end

function QuestPanel.new(context: LotManager.TabContext): Panel
	-- Layout --------------------------------------------------------------------------------

	local gui = UiKit.screenGui("QuestUI", 15)
	local railButton = UiKit.addRailButton("QuestsButton", "questsButton", 30, "quests")

	local panel = Instance.new("Frame")
	panel.Name = "QuestPanel"
	panel.BackgroundColor3 = PANEL
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Visible = false
	panel.Parent = gui
	UiKit.window(panel)
	UiKit.padding(panel, 12)

	local title = textLabel(panel, "Title", localized("questsTitle"), 22)
	UiKit.headerBand(title, "quests", "center")
	title.Size = UDim2.new(1, 0, 0, 30)

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 6
	UiKit.clipInset(list)
	list.Parent = panel
	local listLayout = Instance.new("UIListLayout")
	listLayout.FillDirection = Enum.FillDirection.Vertical
	listLayout.Padding = UDim.new(0, 8)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = list

	local footer = Instance.new("Frame")
	footer.Name = "Footer"
	footer.BackgroundTransparency = 1
	footer.BorderSizePixel = 0
	footer.Parent = panel

	local status = textLabel(footer, "Status", "", UiTheme.TextSize.Small)
	status.Size = UDim2.new(1, -(CLAIM_WIDTH + 8), 1, 0)
	status.TextWrapped = true

	local closeButton = textButton(footer, "CloseButton", localized("questsClose"), SAND)
	closeButton.AnchorPoint = Vector2.new(1, 1)
	closeButton.Position = UDim2.fromScale(1, 1)
	closeButton.Size = UDim2.fromOffset(CLAIM_WIDTH, BUTTON_HEIGHT)
	UiKit.setButtonKind(closeButton, "close")
	UiKit.setIcon(closeButton, "close", "left")
	UiKit.cornerClose(closeButton)

	UiKit.bindDialog(gui, { frame = panel, list = list, footer = footer, rightHeader = title }, UiTheme.Dialogs.Quests)
	-- Desktop: the Close sits on the window corner, so the status line takes the whole footer.
	UiKit.onLayout(gui, function(m)
		status.Size = if m.compact then UDim2.new(1, -(CLAIM_WIDTH + 8), 1, 0) else UDim2.fromScale(1, 1)
	end)

	-- Daily reward section.
	local dailyHeader = textLabel(list, "DailyHeader", localized("dailyHeader"), UiTheme.TextSize.Body)
	dailyHeader.LayoutOrder = 1
	dailyHeader.Size = UDim2.new(1, -8, 0, 22)

	local strip = listFrame(list, "DailyStrip", 2, 56)
	local stripLayout = Instance.new("UIListLayout")
	stripLayout.FillDirection = Enum.FillDirection.Horizontal
	stripLayout.Padding = UDim.new(0, 4)
	stripLayout.SortOrder = Enum.SortOrder.LayoutOrder
	stripLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center -- CM2-ART22: square tiles, centred
	stripLayout.Parent = strip
	local dayLabels: { TextLabel } = {}
	for index = 1, DAY_COUNT do
		local day = GameConfig.DailyRewards.Days[index]
		local dayText = if day.cash > 0
			then localizedFormat("dailyCardCash", index, UiTheme.formatMoney(day.cash))
			else localizedFormat("dailyCardReputation", index, day.reputation)
		local label = textLabel(strip, "Day_" .. index, dayText, UiTheme.TextSize.Small)
		label.LayoutOrder = index
		label.Size = UDim2.new(1 / DAY_COUNT, -4, 1, 0)
		label.BackgroundTransparency = 0
		label.BackgroundColor3 = ROW
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextWrapped = true
		label.TextTruncate = Enum.TextTruncate.None
		corner(label, UiTheme.CornerRadius.Button)
		-- CM2-ART22: square tiles, so the Batch 22 tile art (bow, gift) draws undistorted (UiTheme.SkinFit).
		local square = Instance.new("UIAspectRatioConstraint")
		square.AspectRatio = 1
		square.Parent = label
		dayLabels[index] = label
	end

	local dailyButton = textButton(list, "DailyClaimButton", "", SAND)
	dailyButton.LayoutOrder = 3
	dailyButton.Size = UDim2.new(1, -8, 0, BUTTON_HEIGHT)
	UiKit.setIcon(dailyButton, "gift", "left")

	local groupLine = listFrame(list, "GroupLine", 4, BUTTON_HEIGHT)
	groupLine.Visible = false
	local groupText = textLabel(groupLine, "Text", "", UiTheme.TextSize.Small)
	groupText.TextWrapped = true
	groupText.TextTruncate = Enum.TextTruncate.None
	local groupJoinButton = textButton(groupLine, "GroupJoinButton", localized("dailyGroupJoinButton"), PRIMARY)
	groupJoinButton.AnchorPoint = Vector2.new(1, 0.5)
	groupJoinButton.Position = UDim2.fromScale(1, 0.5)
	groupJoinButton.Size = UDim2.fromOffset(CLAIM_WIDTH, BUTTON_HEIGHT)

	-- Quest board section.
	local questsHeader = listFrame(list, "QuestsHeader", 5, 22)
	local questsLabel = textLabel(questsHeader, "Title", localized("questsButton"), UiTheme.TextSize.Body)
	questsLabel.Size = UDim2.fromScale(0.5, 1)
	local questsTimer = textLabel(questsHeader, "QuestsTimer", "", UiTheme.TextSize.Small)
	questsTimer.Position = UDim2.fromScale(0.5, 0)
	questsTimer.Size = UDim2.fromScale(0.5, 1)
	questsTimer.TextXAlignment = Enum.TextXAlignment.Right

	type QuestRow = {
		frame: Frame,
		text: TextLabel,
		progress: TextLabel,
		reward: TextLabel,
		bonus: TextLabel?,
		claim: TextButton,
	}
	local questRows: { QuestRow } = {}
	for slot = 1, SLOT_COUNT do
		local frame = Instance.new("Frame")
		frame.Name = "Quest_" .. slot
		frame.LayoutOrder = 5 + slot
		frame.BackgroundColor3 = ROW
		frame.BorderSizePixel = 0
		frame.Size = UDim2.new(1, -8, 0, ROW_HEIGHT)
		frame.Parent = list
		UiKit.card(frame)
		local rowPadding = Instance.new("UIPadding")
		rowPadding.PaddingTop = UDim.new(0, 6)
		rowPadding.PaddingBottom = UDim.new(0, 6)
		rowPadding.PaddingLeft = UDim.new(0, 8)
		rowPadding.PaddingRight = UDim.new(0, 8)
		rowPadding.Parent = frame

		local text = textLabel(frame, "Text", localized("loading"), UiTheme.TextSize.Body)
		text.Size = UDim2.new(1, -(CLAIM_WIDTH + 8), 0, 20)
		local progress = textLabel(frame, "Progress", "", UiTheme.TextSize.Small)
		progress.Position = UDim2.fromOffset(0, 22)
		progress.Size = UDim2.new(0.4, 0, 0, 18)
		local reward = textLabel(frame, "Reward", "", UiTheme.TextSize.Small)
		reward.Position = UDim2.fromOffset(0, 42)
		reward.Size = UDim2.new(1, -(CLAIM_WIDTH + 8), 0, 18)
		local bonus: TextLabel? = nil
		if slot == SLOT_COUNT then
			local label = textLabel(frame, "Bonus", localized("questErrorLocked"), UiTheme.TextSize.Small)
			label.Position = UDim2.new(0.4, 0, 0, 22)
			label.Size = UDim2.new(0.6, -(CLAIM_WIDTH + 8), 0, 18)
			label.TextColor3 = GOLD_TEXT
			label.Visible = false
			bonus = label
		end
		local claim = textButton(frame, "ClaimButton", localized("questClaim"), SAND)
		claim.AnchorPoint = Vector2.new(1, 0.5)
		claim.Position = UDim2.fromScale(1, 0.5)
		claim.Size = UDim2.fromOffset(CLAIM_WIDTH, BUTTON_HEIGHT)
		UiKit.setIcon(claim, "place", "left")
		setButton(claim, localized("questClaim"), false)
		questRows[slot] = {
			frame = frame,
			text = text,
			progress = progress,
			reward = reward,
			bonus = bonus,
			claim = claim,
		}
	end

	-- State ---------------------------------------------------------------------------------

	local board: any = nil
	local boardAt = os.clock()
	local dailyAt = os.clock()
	local inFlight = false
	local openToken = 0
	local autoOpened = false
	-- CM2-GOALPOP: quest-board rows seen this session; an unseen active row puts a "!" on the tile.
	local seen = GoalPop.newSeen()

	local function dailyClaimable(): boolean
		return player:GetAttribute("DailyClaimable") == true
	end

	local function dailyNext(): number
		local value = player:GetAttribute("DailyNext")
		return if type(value) == "number" and value >= 1 and value <= DAY_COUNT then math.floor(value) else 1
	end

	local function dailySecondsLeft(): number
		local value = player:GetAttribute("DailySecondsLeft")
		local seconds = if type(value) == "number" then value else 0
		return seconds - (os.clock() - dailyAt)
	end

	local function updateTimers()
		if board ~= nil and type(board.endsIn) == "number" then
			questsTimer.Text = localizedFormat("questsNewIn", formatTime(board.endsIn - (os.clock() - boardAt)))
		else
			questsTimer.Text = ""
		end
		if not dailyClaimable() then
			dailyButton.Text = localizedFormat("dailyComeBack", formatTime(dailySecondsLeft()))
		end
	end

	local function claimCount(): number
		local count = if board ~= nil and type(board.claimable) == "number" then board.claimable else 0
		if dailyClaimable() then
			count += 1
		end
		return count
	end

	-- CM2-AUDITFIX1c (C-06): the tile's label and red circle; on a compact rail the count goes into the circle
	-- (it wins over the unseen "!").
	local function applyRail()
		local railGui = railButton:FindFirstAncestorWhichIsA("ScreenGui")
		local compact = railGui ~= nil and railGui:GetAttribute("KitCompact") == true
		local count = claimCount()
		local withCount, badge = UiTheme.railCount(compact, count)
		railButton.Text = if withCount then localizedFormat("questsButtonCount", count) else localized("questsButton")
		UiKit.railAlert(railButton, badge ~= nil or GoalPop.unseenCount(seen, board) > 0, badge)
	end

	local function updateAlert()
		applyRail()
	end

	-- Re-applies the tile when its ScreenGui's compact state changes (also after a re-parent).
	local compactConnection: RBXScriptConnection? = nil
	local function watchCompact()
		if compactConnection then
			compactConnection:Disconnect()
			compactConnection = nil
		end
		local railGui = railButton:FindFirstAncestorWhichIsA("ScreenGui")
		if railGui then
			compactConnection = railGui:GetAttributeChangedSignal("KitCompact"):Connect(applyRail)
		end
	end
	railButton.AncestryChanged:Connect(function()
		watchCompact()
		applyRail()
	end)
	watchCompact()

	local goalListeners: { (text: string?, key: string?) -> () } = {}
	local lastGoal: string? = nil
	local lastKey: string? = nil
	-- CM2-AUDITFIX1c Amendment 2 (B-24): the next updateBadge reports the goal even when it did not change.
	local forceReport = false

	-- A waiting reward first, else the first open quest.
	local function goalText(): string?
		if claimCount() > 0 then
			return localized("hudGoalClaim")
		end
		local rows = if board ~= nil and type(board.quests) == "table" then board.quests else nil
		if rows ~= nil then
			for _, row in ipairs(rows) do
				if row.complete ~= true and row.claimed ~= true and row.locked ~= true then
					return localizedFormat("hudGoalLine", questText(row), progressText(row))
				end
			end
		end
		return nil
	end

	-- CM2-GOALPOP: the identity of the goal goalText() shows (claims by period and slots, else the first open
	-- quest); progress is not part of it.
	local function goalKey(): string?
		if claimCount() > 0 then
			local slots: { string } = {}
			local rows = if board ~= nil and type(board.quests) == "table" then board.quests else nil
			if rows ~= nil then
				for _, row in ipairs(rows) do
					if type(row) == "table" and row.complete == true and row.claimed ~= true and row.locked ~= true then
						table.insert(slots, tostring(row.slot))
					end
				end
			end
			local key = "claim:" .. tostring(board and board.period) .. ":" .. table.concat(slots, ",")
			if dailyClaimable() then
				key ..= ":d" .. tostring(dailyNext())
			end
			return key
		end
		local rows = if board ~= nil and type(board.quests) == "table" then board.quests else nil
		if rows ~= nil then
			for _, row in ipairs(rows) do
				if row.complete ~= true and row.claimed ~= true and row.locked ~= true then
					return "quest:" .. GoalPop.questId(board.period, row.slot)
				end
			end
		end
		return nil
	end

	local function updateBadge()
		applyRail()
		local goal = goalText()
		local key = goalKey()
		if forceReport or goal ~= lastGoal or key ~= lastKey then
			forceReport = false
			lastGoal = goal
			lastKey = key
			for _, listener in ipairs(goalListeners) do
				listener(goal, key)
			end
		end
	end

	local function updateDaily()
		local claimable = dailyClaimable()
		local nextDay = dailyNext()
		for index, label in ipairs(dayLabels) do
			local color = if index == nextDay and claimable then PRIMARY elseif index < nextDay then SAND else ROW
			label.BackgroundColor3 = color
			-- CM2-ART22: the tile art by state (flat fill until it is ready); dark text on the cream art.
			local piece = UiTheme.dailyTilePiece(index, nextDay, claimable, DAY_COUNT)
			UiKit.skin(label, piece)
			label.TextColor3 = if UiSkins.ready(piece) then UiKit.Colors.DarkText else UiKit.textOn(color)
		end
		if claimable then
			setButton(dailyButton, localizedFormat("dailyClaim", nextDay), not inFlight)
		else
			setButton(dailyButton, localizedFormat("dailyComeBack", formatTime(dailySecondsLeft())), false)
		end
		local groupState = player:GetAttribute("DailyGroup")
		groupLine.Visible = groupState == "Join" or groupState == "Active"
		groupJoinButton.Visible = groupState == "Join"
		groupText.Size = if groupState == "Join" then UDim2.new(1, -(CLAIM_WIDTH + 8), 1, 0) else UDim2.fromScale(1, 1)
		groupText.Text = if groupState == "Join"
			then localized("dailyGroupJoin")
			elseif groupState == "Active" then localized("dailyGroupActive")
			else ""
		updateBadge()
	end

	local function rowClaimable(row: any): boolean
		return row.complete == true and row.claimed ~= true and row.locked ~= true
	end

	local function renderBoard()
		local rows = if board ~= nil and type(board.quests) == "table" then board.quests else nil
		for slot, view in ipairs(questRows) do
			local row = if rows ~= nil then rows[slot] else nil
			if type(row) ~= "table" then
				view.text.Text = localized("loading")
				view.progress.Text = ""
				view.reward.Text = ""
				if view.bonus then
					view.bonus.Visible = false
				end
				setButton(view.claim, localized("questClaim"), false)
				UiKit.setIcon(view.claim, "place", "left")
			else
				view.text.Text = questText(row)
				view.progress.Text = progressText(row)
				view.reward.Text = rewardText(row)
				if view.bonus then
					view.bonus.Visible = row.locked == true
				end
				if row.claimed == true then
					setButton(view.claim, localized("questDone"), false)
				elseif row.locked == true then
					setButton(view.claim, localized("questLocked"), false)
				elseif row.complete == true then
					setButton(view.claim, localized("questClaim"), rowClaimable(row) and not inFlight)
				else
					setButton(view.claim, localized("questNotYet"), false) -- CM2-AUDITFIX1g (B-10)
				end
				UiKit.setIcon(
					view.claim,
					UiTheme.questStatusIcon(row.claimed == true, row.locked == true, row.complete == true),
					"left"
				)
			end
		end
		updateTimers()
		-- CM2-GOALPOP: rows rendered while the panel is open count as seen.
		if panel.Visible then
			GoalPop.markSeen(seen, board)
		end
		updateAlert()
		updateBadge()
	end

	-- Claims --------------------------------------------------------------------------------

	local function finishClaim(text: string, isError: boolean)
		inFlight = false
		status.Text = text
		UiKit.setStatusError(status, isError)
		renderBoard()
		updateDaily()
		context.refresh()
	end

	local function claimQuest(slot: number)
		local rows = if board ~= nil and type(board.quests) == "table" then board.quests else nil
		local row = if rows ~= nil then rows[slot] else nil
		if inFlight or type(row) ~= "table" or not rowClaimable(row) then
			return
		end
		inFlight = true
		renderBoard()
		updateDaily()
		local response = context.request("Quest.Claim", { slot = slot, period = board.period })
		if response.ok and type(response.data) == "table" then
			finishClaim(localizedFormat("questComplete", UiTheme.formatMoney(response.data.cash)), false)
		else
			finishClaim(errorText(response.errorCode), true)
		end
	end

	local function claimDaily()
		if inFlight or not dailyClaimable() then
			return
		end
		inFlight = true
		renderBoard()
		updateDaily()
		local response = context.request("Daily.Claim", {})
		if response.ok and type(response.data) == "table" then
			local data = response.data
			if type(data.cash) == "number" and data.cash > 0 then
				finishClaim(localizedFormat("dailyClaimedCash", UiTheme.formatMoney(data.cash)), false)
			else
				finishClaim(localizedFormat("dailyClaimedReputation", data.reputation), false)
			end
		else
			finishClaim(errorText(response.errorCode), true)
		end
	end

	for slot, view in ipairs(questRows) do
		UiKit.onActivated(view.claim, function()
			claimQuest(slot)
		end)
	end
	UiKit.onActivated(dailyButton, claimDaily)

	UiKit.onActivated(groupJoinButton, function()
		local ok, result = pcall(GroupService.PromptJoinAsync, GroupService, GameConfig.DailyRewards.GroupId)
		if ok and result == Enum.GroupMembershipStatus.Joined then
			status.Text = localized("dailyGroupJoined")
			UiKit.setStatusError(status, false)
		end
	end)

	-- Open and close ------------------------------------------------------------------------

	local close: () -> ()

	local function startCountdown(token: number)
		task.spawn(function()
			while panel.Visible and openToken == token do
				task.wait(1)
				if panel.Visible and openToken == token then
					updateTimers()
				end
			end
		end)
	end

	local function open()
		UiKit.claimModal(MODAL_ID, close)
		openToken += 1
		panel.Visible = true
		status.Text = ""
		UiKit.setStatusError(status, false)
		renderBoard()
		updateDaily()
		startCountdown(openToken)
		task.spawn(context.refresh)
	end

	close = function()
		UiKit.releaseModal(MODAL_ID)
		openToken += 1
		panel.Visible = false
	end

	UiKit.onActivated(closeButton, close)
	UiKit.onActivated(railButton, function()
		if panel.Visible then
			close()
		else
			open()
		end
	end)

	-- CM2-SPAWNPOP: the auto-open waits until this moment after CompanyReady turns true.
	local autoOpenAt = os.clock() + SpawnPopups.delay(0)

	-- CM2-AUDITFIX1a Amendment 1: one re-check at the Free phase after Done; the open is logged by cause.
	local afterTutorialPending = false
	local afterTutorialCheck = false

	-- Opens once per session in the own hub when the daily reward is claimable and no tutorial or window is open.
	local function checkAutoOpen()
		if autoOpened or panel.Visible then
			return
		end
		local step = player:GetAttribute("TutorialStep")
		local autoOpenState = "Opened"
		if player:GetAttribute("CompanyReady") ~= true then
			autoOpenState = "NotReady"
		elseif type(player:GetAttribute("PlotId")) ~= "string" then
			autoOpenState = "NoLot"
		elseif step ~= "Done" and step ~= "Skipped" then
			autoOpenState = "Tutorial"
		elseif not PostTutorial.popupAllowed(UiKit.postTutorialPhase()) then
			autoOpenState = "AfterTutorial" -- CM2-AUDITFIX1a
			local doneAt = UiKit.tutorialDoneAt()
			if doneAt ~= nil and not afterTutorialPending then
				afterTutorialPending = true
				task.delay(math.max(0, doneAt + PostTutorial.Timing.freeAt - os.clock()) + 0.1, function()
					afterTutorialPending = false
					afterTutorialCheck = true
					checkAutoOpen()
					afterTutorialCheck = false
				end)
			end
		elseif not dailyClaimable() then
			autoOpenState = "NothingToClaim" -- CM2-AUDITFIX1g (B-17)
		elseif os.clock() < autoOpenAt then
			autoOpenState = "Waiting"
		elseif UiKit.heldModal() ~= nil then
			autoOpenState = "Modal"
		elseif UiKit.baseLayerOpen() then
			autoOpenState = "BaseLayer"
		end
		gui:SetAttribute("AutoOpenState", autoOpenState)
		if autoOpenState == "Opened" then
			autoOpened = true
			open()
			-- CM2-AUDITFIX1a: Studio hook "popuplog"
			UiKit.markPopup(if afterTutorialCheck then "daily:afterTutorial" else "daily:load")
		end
	end

	local function updateReady()
		local ready = player:GetAttribute("CompanyReady") == true
		railButton.Visible = ready
		if not ready and panel.Visible then
			close()
		end
	end

	local function scheduleAutoOpen()
		autoOpenAt = os.clock() + SpawnPopups.delay(0)
		task.delay(SpawnPopups.delay(0) + 0.1, checkAutoOpen)
	end

	player:GetAttributeChangedSignal("CompanyReady"):Connect(function()
		-- CM2-AUDITFIX1g (B-17): the auto-open happens at most once per session (no reset on a save switch).
		if player:GetAttribute("CompanyReady") == true then
			scheduleAutoOpen()
			-- CM2-AUDITFIX1c Amendment 2 (B-24): the HUD cleared its quest line; report it again.
			forceReport = true
			updateBadge()
		end
		updateReady()
		task.defer(checkAutoOpen)
	end)
	player:GetAttributeChangedSignal("DailyClaimable"):Connect(function()
		updateDaily()
		task.defer(checkAutoOpen)
	end)
	player:GetAttributeChangedSignal("TutorialStep"):Connect(function()
		task.defer(checkAutoOpen)
	end)
	-- A modal or base layer held at an attribute change is re-checked once it closes.
	UiKit.onModalsChanged(function()
		task.defer(checkAutoOpen)
	end)
	player:GetAttributeChangedSignal("DailySecondsLeft"):Connect(function()
		dailyAt = os.clock()
		updateDaily()
	end)
	for _, attribute in { "DailyNext", "DailyGroup" } do
		player:GetAttributeChangedSignal(attribute):Connect(updateDaily)
	end
	updateReady()
	updateDaily()
	UiSkins.onReady(updateDaily, panel) -- CM2-ART22: the day tile text turns dark once the tile art is ready
	renderBoard()
	if player:GetAttribute("CompanyReady") == true then
		scheduleAutoOpen()
	end
	task.defer(checkAutoOpen)

	local function render(summary: any?)
		if type(summary) == "table" and type(summary.quests) == "table" then
			board = summary.quests
			boardAt = os.clock()
		else
			board = nil
		end
		if type(summary) ~= "table" then
			-- A save switch: the new save's quests are unseen again.
			seen = GoalPop.newSeen()
		end
		renderBoard()
	end

	local function onGoal(listener: (text: string?, key: string?) -> ())
		table.insert(goalListeners, listener)
		listener(goalText(), goalKey())
	end

	-- CM2-GOALPOP: Studio hook "questbadge" (arg "forget" clears the seen set): the "!" badge state.
	UiKit.setStudioAction("questbadge", function(arg: string)
		if arg == "forget" then
			seen = GoalPop.newSeen()
			updateAlert()
		end
		local alert = railButton:FindFirstChild("AlertBadge")
		local isBadge = alert ~= nil and alert:IsA("GuiObject")
		return {
			ok = true,
			shown = isBadge and (alert :: GuiObject).Visible or false,
			unseen = GoalPop.unseenCount(seen, board),
			size = if isBadge then (alert :: GuiObject).AbsoluteSize.X else 0,
		}
	end)

	return { render = render, onGoal = onGoal }
end

return QuestPanel
