--!strict
-- Advent calendar panel (CM2-A1, docs/plans/CM2-A1.md): 24 doors from the Advent* player
-- attributes. It only sends Advent.Open {door} through the validated BusinessAction remote; the
-- server owns the date, the opened doors and every reward.
-- CM2-SEASON2-c: hidden in Winter (MarketSeason.showsAdvent), following the MarketSeason attribute.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventCalendar = require(Shared:WaitForChild("AdventCalendar"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MarketSeason = require(Shared:WaitForChild("MarketSeason"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiSkins = require(script.Parent:WaitForChild("UiSkins") :: ModuleScript)
local LotManager = require(script.Parent:WaitForChild("LotManager") :: ModuleScript)
local AdventReveal = require(script.Parent:WaitForChild("AdventReveal") :: ModuleScript)

local AdventPanel = {}

export type Panel = {}

local MODAL_ID = "Advent"
local BUTTON_HEIGHT = UiTheme.MinTouch
local CLOSE_WIDTH = 120
local DOOR_COUNT = GameConfig.Advent.LastDay
-- CM2-ADVRULES: the Advent Sunday doors plus Christmas Eve, from config.
local SPECIAL_DOORS: { [number]: boolean } = {}
for _, door in ipairs(GameConfig.Advent.SpecialDoors) do
	SPECIAL_DOORS[door] = true
end

local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat
local textLabel = UiKit.label
local textButton = UiKit.button

local PANEL = UiKit.Colors.Panel
local ROW = UiKit.Colors.Row
local GOLD = UiKit.Colors.Gold
local SAND = UiKit.Colors.Sand
local PRIMARY = UiKit.Colors.Primary
local CREAM = UiKit.Colors.Cream
local DARK_TEXT = UiKit.Colors.DarkText
-- CM2-ADVART: the fill of a door that shows its own art (not a hover fill, so no skin takes it).
local ART_FILL_RGB = { 250, 232, 192 }
local ART_FILL = Color3.fromRGB(ART_FILL_RGB[1], ART_FILL_RGB[2], ART_FILL_RGB[3])
local BOARD = UiTheme.AdventBoard
local MISSED_TINT = Color3.fromRGB(BOARD.missedTint[1], BOARD.missedTint[2], BOARD.missedTint[3])
local NO_TINT = UiKit.Colors.ArtTint -- white (255, 255, 255): the art untinted

local ERROR_KEYS: { [string]: string } = {
	CalendarClosed = "adventErrorClosed",
	AlreadyClaimed = "rewardErrorClaimed",
	RateLimited = "shopErrorBusy",
	ClaimBusy = "shopErrorBusy",
	DoorMissed = "adventErrorMissed", -- CM2-ADVRULES
}

local function numberAttribute(name: string): number
	local value = player:GetAttribute(name)
	if type(value) == "number" and value == value and value >= 0 then
		return math.floor(value)
	end
	return 0
end

local function decorName(id: unknown): string
	return localized("decorName" .. tostring(id))
end

-- The status line for a successful open; amounts come from the server's response.
local function successText(door: number, data: any): string
	local cash = if type(data.cash) == "number" then data.cash else 0
	local reputation = if type(data.reputation) == "number" then data.reputation else 0
	if type(data.decor) == "string" and cash > 0 then
		return localizedFormat("adventGotSpecial", door, UiTheme.formatMoney(cash), reputation, decorName(data.decor))
	end
	if type(data.decor) == "string" then
		return localizedFormat("adventGotDecor", door, decorName(data.decor))
	end
	if AdventCalendar.rewardFor(door).boostSeconds > 0 then
		local applied = if type(data.boostSeconds) == "number" then data.boostSeconds else 0
		if applied <= 0 then
			return localizedFormat("adventGotBoostFull", door)
		end
		return localizedFormat("adventGotBoost", door, math.ceil(applied / 60))
	end
	if cash > 0 then
		return localizedFormat("adventGotCash", door, UiTheme.formatMoney(cash))
	end
	return localizedFormat("adventGotReputation", door, reputation)
end

local function errorText(code: unknown, door: number): string
	if code == "DoorLocked" then
		return localizedFormat("adventErrorLocked", door)
	end
	local key = if type(code) == "string" then ERROR_KEYS[code] else nil
	return localized(key or "rewardErrorFailed")
end

function AdventPanel.new(context: LotManager.TabContext): Panel
	-- Layout --------------------------------------------------------------------------------

	local gui = UiKit.screenGui("AdventUI", 15)
	local railButton = UiKit.addRailButton("AdventButton", "adventButton", 34, "tileadvent")

	local panel = Instance.new("Frame")
	panel.Name = "AdventPanel"
	panel.BackgroundColor3 = PANEL
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Visible = false
	panel.Parent = gui
	UiKit.window(panel)
	UiKit.padding(panel, 12)

	local title = textLabel(panel, "Title", localized("adventTitle"), 22)
	UiKit.headerBand(title, "adventwreath", "center")
	title.Size = UDim2.new(1, 0, 0, 30)

	local hint = textLabel(panel, "Hint", localized("adventHint"), UiTheme.TextSize.Small)
	hint.Position = UDim2.fromOffset(0, 30)
	hint.Size = UDim2.new(1, 0, 0, 30)
	hint.TextWrapped = true
	hint.TextTruncate = Enum.TextTruncate.None

	-- CM2-ADVART: the board area holds the backdrop (when its art is ready) and the door list inside its cream panel.
	local boardArea = Instance.new("Frame")
	boardArea.Name = "BoardArea"
	boardArea.BackgroundTransparency = 1
	boardArea.BorderSizePixel = 0
	boardArea.Parent = panel

	local boardImage = Instance.new("ImageLabel")
	boardImage.Name = "Board"
	boardImage.BackgroundTransparency = 1
	boardImage.BorderSizePixel = 0
	boardImage.ScaleType = Enum.ScaleType.Stretch
	boardImage.ZIndex = 1
	boardImage.Active = false
	boardImage.Interactable = false
	boardImage.Visible = false
	boardImage.Parent = boardArea

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.ZIndex = 2
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 6
	UiKit.clipInset(list)
	list.Parent = boardArea
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(1 / 6, -6, 0, 56)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list

	local footer = Instance.new("Frame")
	footer.Name = "Footer"
	footer.BackgroundTransparency = 1
	footer.BorderSizePixel = 0
	footer.Parent = panel

	local status = textLabel(footer, "Status", "", UiTheme.TextSize.Small)
	status.Size = UDim2.new(1, -(CLOSE_WIDTH + 8), 1, 0)
	status.TextWrapped = true

	local closeButton = textButton(footer, "CloseButton", localized("adventClose"), SAND)
	closeButton.AnchorPoint = Vector2.new(1, 1)
	closeButton.Position = UDim2.fromScale(1, 1)
	closeButton.Size = UDim2.fromOffset(CLOSE_WIDTH, BUTTON_HEIGHT)
	UiKit.setButtonKind(closeButton, "close")
	UiKit.setIcon(closeButton, "close", "left")
	UiKit.cornerClose(closeButton)

	UiKit.bindDialog(
		gui,
		{ frame = panel, list = boardArea, footer = footer, rightHeader = title, leftItems = { hint } },
		UiTheme.Dialogs.Advent
	)
	-- Desktop: the Close sits on the window corner, so the status line takes the whole footer.
	-- CM2-ADVREVEAL (kid): the picture-and-word row that replaces the status text after a successful open.
	local rewardRow = Instance.new("Frame")
	rewardRow.Name = "RewardRow"
	rewardRow.BackgroundTransparency = 1
	rewardRow.BorderSizePixel = 0
	rewardRow.Size = UDim2.new(1, -(CLOSE_WIDTH + 8), 1, 0)
	rewardRow.Visible = false
	rewardRow.Parent = footer
	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Padding = UDim.new(0, 8)
	rowLayout.Parent = rewardRow
	local rowPicture = Instance.new("Frame")
	rowPicture.Name = "Picture"
	rowPicture.BackgroundTransparency = 1
	rowPicture.BorderSizePixel = 0
	rowPicture.Size = UDim2.fromOffset(UiTheme.AdventReveal.kidRowIconSize, UiTheme.AdventReveal.kidRowIconSize)
	rowPicture.LayoutOrder = 1
	rowPicture.Parent = rewardRow
	local rowWord = textLabel(rewardRow, "Word", "", UiTheme.AdventReveal.kidRowTextSize)
	rowWord.FontFace = UiTheme.fontFace(UiTheme.Heading.role)
	rowWord.Size = UDim2.fromOffset(0, UiTheme.AdventReveal.kidRowIconSize)
	rowWord.AutomaticSize = Enum.AutomaticSize.X
	rowWord.TextTruncate = Enum.TextTruncate.None
	rowWord.LayoutOrder = 2

	UiKit.onLayout(gui, function(m)
		status.Size = if m.compact then UDim2.new(1, -(CLOSE_WIDTH + 8), 1, 0) else UDim2.fromScale(1, 1)
		rewardRow.Size = if m.compact then UDim2.new(1, -(CLOSE_WIDTH + 8), 1, 0) else UDim2.fromScale(1, 1)
	end)

	local function hiddenImage(parent: Instance, name: string, zIndex: number): ImageLabel
		local image = Instance.new("ImageLabel")
		image.Name = name
		image.BackgroundTransparency = 1
		image.BorderSizePixel = 0
		image.ZIndex = zIndex
		image.Active = false
		image.Interactable = false
		image.Visible = false
		image.Parent = parent
		return image
	end

	local doors: { TextButton } = {}
	local doorArt: { [number]: ImageLabel } = {}
	local doorPulse: { [number]: UIScale } = {}
	local doorPlate: { [number]: Frame } = {}
	local doorBadge: { [number]: ImageLabel } = {}
	for door = 1, DOOR_COUNT do
		local button = textButton(list, "Door_" .. door, "", ROW, UiTheme.TextSize.Small)
		button.LayoutOrder = door
		if SPECIAL_DOORS[door] then
			UiKit.setOutlineColor(button, GOLD)
		end
		UiKit.setCornerArt(
			button,
			if SPECIAL_DOORS[door] then UiTheme.AdventIcons.special else UiTheme.AdventIcons.door
		)
		doors[door] = button

		local art = hiddenImage(button, "DoorArt", 2)
		art.ScaleType = Enum.ScaleType.Fit
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.Position = UDim2.fromScale(0.5, 0.5)
		art.Size = UDim2.new(1, -BOARD.artInset, 1, -BOARD.artInset)
		local pulse = Instance.new("UIScale")
		pulse.Name = "Pulse"
		pulse.Parent = art
		doorArt[door] = art
		doorPulse[door] = pulse

		local plate = Instance.new("Frame")
		plate.Name = "NumberPlate"
		plate.BackgroundColor3 = CREAM
		plate.BorderSizePixel = 0
		plate.AnchorPoint = Vector2.new(0.5, 1)
		plate.Position = UDim2.new(0.5, 0, 1, -2)
		plate.Size = UDim2.fromOffset(BOARD.plate[1], BOARD.plate[2])
		plate.ZIndex = 3
		plate.Active = false
		plate.Visible = false
		plate.Parent = button
		local plateCorner = Instance.new("UICorner")
		plateCorner.CornerRadius = UDim.new(0, 6)
		plateCorner.Parent = plate
		local number = textLabel(plate, "Number", tostring(door), BOARD.plate[3])
		number.Size = UDim2.fromScale(1, 1)
		number.TextColor3 = DARK_TEXT
		number.FontFace = UiTheme.fontFace("Title")
		number.TextXAlignment = Enum.TextXAlignment.Center
		number.TextTruncate = Enum.TextTruncate.None
		number.ZIndex = 3
		doorPlate[door] = plate

		if SPECIAL_DOORS[door] then
			local badge = hiddenImage(button, "SpecialBadge", 4)
			badge.ScaleType = Enum.ScaleType.Fit
			badge.AnchorPoint = Vector2.new(1, 0)
			badge.Position = UDim2.new(1, -2, 0, 2)
			badge.Size = UDim2.fromOffset(BOARD.badge, BOARD.badge)
			doorBadge[door] = badge
		end
	end

	-- Board layout: the backdrop and the door grid inside its cream panel (nothing but today's list without art).
	local boardMetrics: UiTheme.Metrics? = nil
	local function applyBoard()
		local m = boardMetrics
		if m == nil then
			return
		end
		local area = UiTheme.dialogLayout(m, UiTheme.Dialogs.Advent).list
		if area == nil then
			return
		end
		local content = UiSkins.content(BOARD.piece)
		local layout = UiTheme.adventBoardLayout(area, content ~= nil)
		boardImage.Visible = layout.art
		if content ~= nil then
			boardImage.Image = content
		end
		boardImage.Position = UDim2.fromOffset(layout.board.x, layout.board.y)
		boardImage.Size = UDim2.fromOffset(layout.board.w, layout.board.h)
		list.Position = UDim2.fromOffset(layout.grid.x, layout.grid.y)
		list.Size = UDim2.fromOffset(layout.grid.w, layout.grid.h)
		grid.CellSize = if layout.art then UDim2.fromOffset(layout.cellW, layout.cellH) else UDim2.new(1 / 6, -6, 0, 56)
		local plateSize = if m.compact then BOARD.plateCompact else BOARD.plate
		for door = 1, DOOR_COUNT do
			local plate = doorPlate[door]
			plate.Size = UDim2.fromOffset(plateSize[1], plateSize[2])
			local number = plate:FindFirstChild("Number")
			if number and number:IsA("TextLabel") then
				number.TextSize = plateSize[3]
			end
		end
	end

	-- State ---------------------------------------------------------------------------------

	local inFlight = false
	local pulses: { [number]: Tween } = {}

	local function isOpenPhase(): boolean
		return player:GetAttribute("AdventPhase") == "Open" and MarketSeason.showsAdvent(MarketSeason.current())
	end

	local function isReady(): boolean
		return player:GetAttribute("CompanyReady") == true
	end

	local function renderDoors()
		local today = if isOpenPhase() then numberAttribute("AdventToday") else 0
		local opened = numberAttribute("AdventOpened")
		local firstDay = numberAttribute("AdventFirstDay") -- CM2-ADVNEW
		local badgeContent = UiSkins.content(UiTheme.AdventDoorArt.special)
		for door, button in ipairs(doors) do
			local state = UiTheme.adventDoorState(door, today, opened, firstDay)
			local stateKey, color, active
			if state == "opened" then
				stateKey, color, active = "adventDoorOpened", SAND, false
			elseif state == "ready" then
				stateKey, color, active = "adventDoorOpen", PRIMARY, not inFlight
			elseif state == "before" then
				stateKey, color, active = "adventDoorBefore", ROW, false -- CM2-ADVNEW
			elseif state == "missed" then
				stateKey, color, active = "adventDoorMissed", ROW, false -- CM2-ADVRULES
			else
				stateKey, color, active = "adventDoorLocked", ROW, false
			end
			button.Text = localizedFormat(stateKey, door)
			button.Active = active

			local content = UiSkins.content(UiTheme.AdventDoorArt[state])
			local missedArt = state == "missed" and UiSkins.content("art_advent_door_missed") or nil -- CM2-DECOPICS
			if missedArt ~= nil then
				content = missedArt
			end
			local art, plate, badge = doorArt[door], doorPlate[door], doorBadge[door]
			local stroke = button:FindFirstChild("Outline")
			if content ~= nil then
				UiKit.clearCornerArt(button)
				UiKit.setFill(button, ART_FILL)
				button.BackgroundTransparency = 1
				button.TextTransparency = 1
				if stroke and stroke:IsA("UIStroke") then
					stroke.Enabled = false
				end
				art.Image = content
				art.ImageColor3 = if state == "missed" and missedArt == nil then MISSED_TINT else NO_TINT
				art.Visible = true
				plate.Visible = true
				if badge then
					badge.Visible = badgeContent ~= nil
					if badgeContent ~= nil then
						badge.Image = badgeContent
					end
				end
			else
				button.BackgroundTransparency = 0
				button.TextTransparency = 0
				if stroke and stroke:IsA("UIStroke") then
					stroke.Enabled = true
				end
				UiKit.setFill(button, color)
				UiKit.setCornerArt(
					button,
					if SPECIAL_DOORS[door] then UiTheme.AdventIcons.special else UiTheme.AdventIcons.door
				)
				art.Visible = false
				plate.Visible = false
				if badge then
					badge.Visible = false
				end
			end

			-- The ready doors breathe (the project has no reduced-motion setting).
			local pulse = doorPulse[door]
			if state == "ready" and content ~= nil then
				if pulses[door] == nil then
					pulse.Scale = BOARD.readyScale
					local tween = TweenService:Create(
						pulse,
						TweenInfo.new(BOARD.pulseTime, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
						{ Scale = BOARD.readyScale + BOARD.pulseScale }
					)
					pulses[door] = tween
					tween:Play()
				end
			else
				local running = pulses[door]
				if running ~= nil then
					running:Cancel()
					pulses[door] = nil
				end
				pulse.Scale = 1
			end
		end
	end

	UiKit.onLayout(gui, function(m)
		boardMetrics = m
		applyBoard()
	end)
	UiSkins.onReady(function()
		applyBoard()
		renderDoors()
	end, panel)

	local function updateRail()
		railButton.Visible = isReady() and isOpenPhase()
		local claimable = numberAttribute("AdventClaimable")
		-- CM2-AUDITFIX1c (C-06): on a compact rail the count goes into the red circle.
		local railGui = railButton:FindFirstAncestorWhichIsA("ScreenGui")
		local compact = railGui ~= nil and railGui:GetAttribute("KitCompact") == true
		local withCount, badge = UiTheme.railCount(compact, claimable)
		railButton.Text = if withCount
			then localizedFormat("adventButtonCount", claimable)
			else localized("adventButton")
		UiKit.railAlert(railButton, badge ~= nil, badge)
	end

	-- CM2-AUDITFIX1c: re-runs the tile when its ScreenGui's compact state changes (also after a re-parent).
	local compactConnection: RBXScriptConnection? = nil
	local function watchCompact()
		if compactConnection then
			compactConnection:Disconnect()
			compactConnection = nil
		end
		local railGui = railButton:FindFirstAncestorWhichIsA("ScreenGui")
		if railGui then
			compactConnection = railGui:GetAttributeChangedSignal("KitCompact"):Connect(updateRail)
		end
	end
	railButton.AncestryChanged:Connect(function()
		watchCompact()
		updateRail()
	end)
	watchCompact()

	-- Open a door ---------------------------------------------------------------------------

	local function hideRow()
		rewardRow.Visible = false
		for _, child in ipairs(rowPicture:GetChildren()) do
			child:Destroy()
		end
	end

	-- CM2-ADVREVEAL (kid): the big picture and the short word of what the door gave. Cash Rush maxed (the
	-- server applied no seconds) still reads "x2 CASH!". Returns the word and the picture used.
	local function showRow(door: number, data: any): (string, string)
		hideRow()
		local view = UiTheme.adventKidView(UiTheme.adventRevealItems(data))
		if view == nil and AdventCalendar.rewardFor(door).boostSeconds > 0 then
			view = UiTheme.adventKidView({ { kind = "boost" } })
		end
		if view == nil then
			return "", ""
		end
		local picture = AdventReveal.fillPicture(rowPicture, view)
		local key, args = UiTheme.adventKidWord(view, view.amount or 0)
		rowWord.Text = localizedFormat(key, table.unpack(args))
		rewardRow.Visible = true
		return rowWord.Text, picture
	end

	local function openDoor(door: number)
		if inFlight then
			return
		end
		inFlight = true
		renderDoors()
		local response = context.request("Advent.Open", { door = door })
		inFlight = false
		if response.ok and type(response.data) == "table" then
			if UiTheme.AdventReveal.kidStyle then
				status.Text = ""
				showRow(door, response.data)
			else
				status.Text = successText(door, response.data)
			end
			UiKit.setStatusError(status, false)
			AdventReveal.show(response.data) -- CM2-ADVREVEAL
		else
			hideRow()
			status.Text = errorText(response.errorCode, door)
			UiKit.setStatusError(status, true)
		end
		renderDoors()
		context.refresh()
	end

	for door, button in ipairs(doors) do
		UiKit.onActivated(button, function()
			openDoor(door)
		end)
	end

	-- Open and close ------------------------------------------------------------------------

	local close: () -> ()

	local function open()
		UiKit.claimModal(MODAL_ID, close)
		panel.Visible = true
		status.Text = ""
		hideRow()
		UiKit.setStatusError(status, false)
		renderDoors()
	end

	close = function()
		UiKit.releaseModal(MODAL_ID)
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

	local function update()
		updateRail()
		renderDoors()
		if panel.Visible and (not isReady() or not isOpenPhase()) then
			close()
		end
	end

	-- Studio hook "adventrow <1..24>" (for the playtest): opens the panel and shows that door's footer row.
	UiKit.setStudioAction("adventrow", function(arg: string)
		local door = tonumber(arg)
		if door == nil or door < 1 or door > DOOR_COUNT or door ~= math.floor(door) then
			return { ok = false, visible = rewardRow.Visible, word = rowWord.Text, picture = "" }
		end
		if not panel.Visible then
			open()
		end
		local word, picture = showRow(door, AdventCalendar.rewardFor(door))
		return { ok = true, visible = rewardRow.Visible, word = word, picture = picture }
	end)

	for _, attribute in
		{ "CompanyReady", "AdventPhase", "AdventToday", "AdventOpened", "AdventFirstDay", "AdventClaimable" }
	do
		player:GetAttributeChangedSignal(attribute):Connect(update)
	end
	ReplicatedStorage:GetAttributeChangedSignal("MarketSeason"):Connect(update)
	update()

	return {}
end

return AdventPanel
