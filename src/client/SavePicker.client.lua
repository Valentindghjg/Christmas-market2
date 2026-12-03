--!strict
-- Save picker (CM2-S1): choose, create, rename and delete saves, and switch saves through
-- the "Saves" button. CM2-S2 adds the save size, joining by invite code and shared (Member)
-- rows, which show the owner's username instead of the save name and can only be left.
-- CM2-S3 adds "Being played by X" rows with Join (Save.Teleport), the teleport after a code
-- join of a save played elsewhere and the "Find teammates" button. Mobile first; every
-- button is at least 44 px tall. The UI only sends Save.* requests; the server validates,
-- filters names and owns every result. CM2-UVF1: the picker is the modal base layer
-- (UiKit.setBaseLayer). CM2-KID1: "Join friend" opens a number pad (JoinPad) instead of a code
-- box. CM2-SPAWN: this script runs the join from the air: the lot (PlotPicker), then the save
-- (SavePanel).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Localization = require(Shared:WaitForChild("Localization"))
local SaveProfile = require(Shared:WaitForChild("SaveProfile"))
local SaveListSync = require(Shared:WaitForChild("SaveListSync"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local PlotPicker = require(script.Parent:WaitForChild("PlotPicker") :: ModuleScript)
local SavePanel = require(script.Parent:WaitForChild("SavePanel") :: ModuleScript)
local JoinPad = require(script.Parent:WaitForChild("JoinPad") :: ModuleScript)
local ReturnPanel = require(script.Parent:WaitForChild("ReturnPanel") :: ModuleScript)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local saveAction = remotes:WaitForChild("SaveAction") :: RemoteFunction

local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat

local BUTTON_HEIGHT = UiTheme.MinTouch
local SAVE_ROW = UiTheme.SaveRow
local ROW_HEIGHT = SAVE_ROW.height
local PANEL = UiKit.Colors.Panel
local ROW = UiKit.Colors.Row
local LIST_WELL = UiKit.Colors.ListWell
local SELECTED = UiKit.Colors.Selected
local SAND = UiKit.Colors.Sand
local RED = UiKit.Colors.Red
local PRIMARY = UiKit.Colors.Primary

local textLabel = UiKit.label
local textBox = UiKit.textBox

-- The picker's buttons keep their 16 px text.
local function textButton(parent: Instance, name: string, text: string, color: Color3): TextButton
	return UiKit.button(parent, name, text, color, 16)
end

-- Layout ------------------------------------------------------------------------------------

local gui = UiKit.screenGui("SavePickerUI", 20)

-- The size and position of every dialog frame come from UiKit.bindDialog.
local function dialogFrame(name: string, dim: boolean?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = PANEL
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Visible = false
	frame.Parent = gui
	UiKit.window(frame, { dim = dim })
	UiKit.padding(frame, 12)
	return frame
end

local picker = dialogFrame("Picker")
picker.Visible = false

local title = textLabel(picker, "Title", localized("savePickerTitle"), 22)
UiKit.headerBand(title, "saves", "center")
title.Size = UDim2.new(0.6, -4, 0, 30)

local hint = textLabel(picker, "Hint", localized("savePickerHint"), UiTheme.TextSize.Small)
hint.Position = UDim2.fromOffset(0, 30)
hint.Size = UDim2.new(0.6, -4, 0, 28)
hint.TextWrapped = true
hint.TextTruncate = Enum.TextTruncate.AtEnd

-- CM2-S3: opens the teammate finder (TeammateFinder.client.lua) above the picker.
local findTeammates = textButton(picker, "FindTeammates", localized("finderOpen"), SAND)
findTeammates.AnchorPoint = Vector2.new(1, 0)
findTeammates.Position = UDim2.new(1, 0, 0, UiTheme.Festive.plaqueClear)
findTeammates.Size = UDim2.new(0.4, -4, 0, BUTTON_HEIGHT)

-- Four footer rows: size toggles, new save, join by code, back. The status line is the first
-- entry of the save list (UiKit.listStatus). The Footer frame (200 px high, see
-- UiTheme.Dialogs.Picker) and the list are placed by UiKit.bindDialog. On phones Find teammates
-- sits left of Back in row 4.
local FOOTER_ROW = BUTTON_HEIGHT + 8
local footer = Instance.new("Frame")
footer.Name = "Footer"
footer.BackgroundTransparency = 1
footer.BorderSizePixel = 0
footer.Parent = picker
-- The save list is a visible, clipping area so a cut last row shows there is more to scroll (CM2-UVF5).
local list = Instance.new("ScrollingFrame")
list.Name = "SaveList"
list.BackgroundColor3 = LIST_WELL
list.BackgroundTransparency = 0
list.ClipsDescendants = true
list.ScrollBarImageColor3 = SAND
list.BorderSizePixel = 0
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.ScrollBarThickness = 6
UiKit.clipInset(list)
list.Parent = picker
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, SAVE_ROW.listGap)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local status = UiKit.listStatus(list, "PickerStatus")

local empty = textLabel(list, "Empty", localized("savePickerEmpty"), 15)
empty.Size = UDim2.new(1, -8, 0, ROW_HEIGHT)
empty.TextWrapped = true
empty.Visible = false

-- Footer row 1: the size of the next new save (default Solo).
local SIZES = { "Solo", "Duo", "Trio", "Quad" }
local selectedSize = "Solo"
local sizeButtons: { [string]: TextButton } = {}
for index, size in ipairs(SIZES) do
	local button = textButton(footer, "Size_" .. size, localized("saveSize" .. size), SAND)
	button.AnchorPoint = Vector2.new(0, 1)
	button.Position = UDim2.new((index - 1) * 0.25, (index - 1) * 2, 1, -(FOOTER_ROW * 3))
	button.Size = UDim2.new(0.25, -6, 0, BUTTON_HEIGHT)
	UiKit.setIcon(button, UiTheme.TeamSizeIcons[size], "left", true)
	sizeButtons[size] = button
end

local function updateSizeButtons()
	for size, button in pairs(sizeButtons) do
		button.BackgroundColor3 = if size == selectedSize then SELECTED else SAND
		UiKit.setSelected(button, size == selectedSize)
	end
end
updateSizeButtons()
for size, button in pairs(sizeButtons) do
	UiKit.onActivated(button, function()
		selectedSize = size
		updateSizeButtons()
	end)
end

-- Footer row 2: new save.
local newName = textBox(footer, "NewSaveName", localized("saveNamePlaceholder"))
newName.AnchorPoint = Vector2.new(0, 1)
newName.Position = UDim2.new(0, 0, 1, -(FOOTER_ROW * 2))
newName.Size = UDim2.new(0.6, -4, 0, BUTTON_HEIGHT)

local createSave = textButton(footer, "CreateSave", localized("saveNew"), PRIMARY)
createSave.AnchorPoint = Vector2.new(1, 1)
createSave.Position = UDim2.new(1, 0, 1, -(FOOTER_ROW * 2))
createSave.Size = UDim2.new(0.4, -4, 0, BUTTON_HEIGHT)

-- Footer row 3: join a friend's save through the number pad (CM2-KID1).
local joinFriend = textButton(footer, "JoinFriend", localized("joinFriendButton"), PRIMARY)
joinFriend.AnchorPoint = Vector2.new(0, 1)
joinFriend.Position = UDim2.new(0, 0, 1, -FOOTER_ROW)
joinFriend.Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT)
UiKit.setIcon(joinFriend, "team", "left")

local backToGame = textButton(footer, "BackToGame", localized("saveBack"), SAND)
backToGame.AnchorPoint = Vector2.new(1, 1)
backToGame.Position = UDim2.fromScale(1, 1)
backToGame.Size = UDim2.new(0.4, -4, 0, BUTTON_HEIGHT)
UiKit.setIcon(backToGame, "chevronleft", "left")
backToGame.Visible = false

-- Delete confirmation, over the picker.
local confirm = dialogFrame("DeleteConfirm", true)
confirm.ZIndex = 2
confirm.Visible = false

local confirmTitle = textLabel(confirm, "Title", localized("saveDeleteTitle"), 22)
UiKit.headerBand(confirmTitle, "close")
confirmTitle.Size = UDim2.new(1, 0, 0, 30)

local warning = textLabel(confirm, "Warning", localized("saveDeleteWarning"), 15)
warning.Position = UDim2.fromOffset(0, 36)
warning.Size = UDim2.new(1, 0, 0, 60)
warning.TextWrapped = true
warning.TextYAlignment = Enum.TextYAlignment.Top

local instruction = textLabel(confirm, "Instruction", "", 15)
instruction.Position = UDim2.fromOffset(0, 100)
instruction.Size = UDim2.new(1, 0, 0, 44)
instruction.TextWrapped = true
-- Contains the player's save name.
instruction.AutoLocalize = false

local confirmName = textBox(confirm, "ConfirmName", "")
confirmName.Position = UDim2.fromOffset(0, 150)
confirmName.Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT)

local confirmDelete = textButton(confirm, "ConfirmDelete", localized("saveDeleteConfirm"), RED)
confirmDelete.Position = UDim2.fromOffset(0, 202)
confirmDelete.Size = UDim2.new(0.5, -4, 0, BUTTON_HEIGHT)
UiKit.setIcon(confirmDelete, "close", "left")

local confirmCancel = textButton(confirm, "Cancel", localized("saveCancel"), SAND)
confirmCancel.AnchorPoint = Vector2.new(1, 0)
confirmCancel.Position = UDim2.new(1, 0, 0, 202)
confirmCancel.Size = UDim2.new(0.5, -4, 0, BUTTON_HEIGHT)

-- Both dialogs are placed by UiKit.bindDialog. The picker is the base layer: opening the Lot
-- Manager, Team or the stocking bar closes it; the finder opens over it.
UiKit.bindDialog(gui, {
	frame = picker,
	list = list,
	footer = footer,
	leftItems = { title, hint },
	rightHeader = findTeammates,
}, UiTheme.Dialogs.Picker)
UiKit.bindDialog(gui, { frame = confirm }, UiTheme.Dialogs.DeleteConfirm)
-- On phones the delete confirm puts the name and both buttons in one row (22a3b).
UiKit.bindCompact(gui, { ConfirmName = confirmName, ConfirmDelete = confirmDelete, Cancel = confirmCancel }, function(m)
	return if m.compact
		then UiTheme.deleteConfirmRow(UiTheme.dialogLayout(m, UiTheme.Dialogs.DeleteConfirm).innerWidth)
		else nil
end)

-- "Saves" button in the left rail (slot 50), while the picker is closed.
local savesButton = UiKit.addRailButton("SavesButton", "savesButton", 50, "saves")
-- CM2-KID2: before a lot there is no computer yet, so Saves waits on the rail until CompanyReady.
savesButton:SetAttribute("RailUntilReady", true)

-- Requests ----------------------------------------------------------------------------------

-- Only one request is in flight at a time; a tap during one is ignored (SaveListSync, CM2-SP1).
local sync: SaveListSync.Sync
local function request(action: string, payload: { [string]: any }): any
	return sync.request(action, payload)
end

-- The save panel covers the picker's status line, so it shows the message while it is open.
local function setStatus(text: string)
	if SavePanel.isOpen() then
		SavePanel.showError(text)
	else
		status.Text = text
	end
end

local function showError(code: unknown)
	if code == SaveListSync.BusyCode and not SavePanel.isOpen() then
		sync.showTransient(code)
		return
	end
	setStatus(localized(Localization.saveErrorKey(code)))
end

-- Rows --------------------------------------------------------------------------------------

local renamingSaveId: string? = nil
local deleteTarget: any = nil
local refreshList: () -> ()
local redrawRows: () -> ()
local open: () -> ()
local close: () -> ()

local function updateConfirmButton()
	local matches = deleteTarget ~= nil and SaveProfile.confirmMatches(deleteTarget.name, confirmName.Text)
	confirmDelete.Active = matches
	UiKit.setEnabled(confirmDelete, matches, RED)
end
confirmName:GetPropertyChangedSignal("Text"):Connect(updateConfirmButton)

local function openDeleteConfirm(entry)
	deleteTarget = entry
	instruction.Text = localizedFormat("saveDeleteInstruction", entry.name)
	confirmName.Text = ""
	updateConfirmButton()
	confirm.Visible = true
end

local function closeDeleteConfirm()
	deleteTarget = nil
	confirm.Visible = false
end

-- CM2-S3: moves the player to the server that plays the save ({saveId} or {code}).
local function teleportTo(payload: { [string]: any })
	local response = request("Save.Teleport", payload)
	if response == nil then
		return
	end
	if not response.ok then
		showError(response.errorCode)
		return
	end
	setStatus(localized("teleportJoining"))
end

local function play(entry)
	if sync.inFlight() then
		return
	end
	status.Text = localized("saveLoading")
	-- CM2-PP: the first player of a save on this server picks its plot.
	local choices = request("Save.Plots", { saveId = entry.saveId })
	if choices == nil then
		return
	end
	if not choices.ok then
		showError(choices.errorCode)
		return
	end
	if type(choices.data) == "table" and choices.data.pick == true then
		SavePanel.close()
		close()
		PlotPicker.open(entry.saveId, choices.data, request, {
			onBack = open,
			onFailed = function(code: string)
				open()
				showError(code)
			end,
		})
		return
	end
	local response = request("Save.Play", { saveId = entry.saveId })
	if response == nil then
		return
	end
	if not response.ok then
		showError(response.errorCode)
		if response.errorCode == "SaveInUseElsewhere" then
			-- The row now offers Join.
			refreshList()
		end
		return
	end
	-- Choosing the save that is already running needs no reload.
	if player:GetAttribute("CompanyReady") == true then
		close()
	end
end

local function rename(entry, box: TextBox)
	local response = request("Save.Rename", { saveId = entry.saveId, name = box.Text })
	if response == nil then
		return
	end
	if not response.ok then
		showError(response.errorCode)
		return
	end
	renamingSaveId = nil
	status.Text = ""
	refreshList()
end

-- A shared save whose Leave button was tapped once.
local leaveArmedSaveId: string? = nil

local function leaveTeam(entry)
	local response = request("Save.LeaveTeam", { saveId = entry.saveId })
	if response == nil then
		return
	end
	if not response.ok then
		showError(response.errorCode)
	else
		status.Text = ""
	end
	refreshList()
end

local function buildRow(index: number, entry)
	local row = Instance.new("Frame")
	row.Name = "SaveRow_" .. index
	row.LayoutOrder = index
	row.BackgroundColor3 = ROW
	row.BorderSizePixel = 0
	row.Size = UDim2.new(1, -8, 0, ROW_HEIGHT)
	UiKit.card(row)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, SAVE_ROW.padding)
	padding.PaddingBottom = UDim.new(0, SAVE_ROW.padding)
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.Parent = row

	local member = entry.role == "Member"
	local renaming = not member and renamingSaveId == entry.saveId
	local nameBox: TextBox? = nil
	if renaming then
		local box = textBox(row, "NameBox", localized("saveNamePlaceholder"))
		box.Text = entry.name
		box.Size = UDim2.new(1, 0, 0, 34)
		nameBox = box
	else
		-- A member never receives the save name; the owner's username stands in for it.
		local shownName = if not member
			then entry.name
			elseif type(entry.ownerName) == "string" then localizedFormat("sharedSaveName", entry.ownerName)
			else localized("sharedSaveNameUnknown")
		local nameLabel = textLabel(row, "SaveName", shownName, SAVE_ROW.nameTextSize)
		nameLabel.Size = UDim2.new(1, 0, 0, SAVE_ROW.nameHeight)
		nameLabel.TextWrapped = true
		nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
		-- Player-chosen names are never auto-translated.
		nameLabel.AutoLocalize = false
		local subKey = if entry.active then "saveRowActive" elseif entry.lastPlayed then "saveRowLastPlayed" else nil
		local sub = textLabel(row, "SaveState", if subKey then localized(subKey) else "", SAVE_ROW.textSize)
		sub.Position = UDim2.fromOffset(0, SAVE_ROW.nameHeight + SAVE_ROW.kindHeight)
		sub.Size = UDim2.new(1, 0, 0, SAVE_ROW.stateHeight)
		sub.TextTruncate = Enum.TextTruncate.AtEnd
		-- CM2-S3: another server plays this save.
		if entry.elsewhere == true then
			if type(entry.hostName) == "string" then
				sub.Text = localizedFormat("saveRowElsewhere", entry.hostName)
				-- Contains a username.
				sub.AutoLocalize = false
			else
				sub.Text = localized("saveRowElsewhereUnknown")
			end
		end
	end

	-- Solo, or a co-op save with its seat count.
	local seats = if type(entry.seats) == "number" then entry.seats else 1
	local kindText = if entry.size == "Solo" or seats <= 1
		then localized("saveRowSolo")
		elseif member then localizedFormat("saveRowCoopMember", seats)
		else localizedFormat("saveRowCoopOwner", seats)
	local kind = textLabel(row, "SaveKind", kindText, SAVE_ROW.textSize)
	kind.Position = UDim2.fromOffset(0, SAVE_ROW.nameHeight)
	kind.Size = UDim2.new(1, 0, 0, SAVE_ROW.kindHeight)
	kind.TextWrapped = true
	kind.TextTruncate = Enum.TextTruncate.AtEnd

	local function rowButton(name: string, text: string, color: Color3, column: number): TextButton
		local value = textButton(row, name, text, color)
		value.AnchorPoint = Vector2.new(0, 1)
		value.Position = UDim2.fromScale(column * 0.35, 1)
		value.Size = UDim2.new(0.3, 0, 0, BUTTON_HEIGHT)
		return value
	end

	local elsewhere = entry.elsewhere == true
	local playButton = rowButton("Play", localized(if elsewhere then "saveJoinServer" else "savePlay"), PRIMARY, 0)
	UiKit.setIcon(playButton, "place", "left")
	UiKit.onActivated(playButton, function()
		if elsewhere then
			teleportTo({ saveId = entry.saveId })
		else
			play(entry)
		end
	end)

	if member then
		-- Members cannot rename; they leave instead of deleting (two taps).
		local armed = leaveArmedSaveId == entry.saveId
		local leaveButton = rowButton("Leave", localized(if armed then "teamLeaveConfirm" else "saveLeave"), RED, 2)
		UiKit.onActivated(leaveButton, function()
			if leaveArmedSaveId ~= entry.saveId then
				leaveArmedSaveId = entry.saveId
				redrawRows()
				return
			end
			leaveArmedSaveId = nil
			leaveTeam(entry)
		end)
		row.Parent = list
		return
	end

	local renameButton = rowButton("Rename", localized(if renaming then "saveRenameConfirm" else "saveRename"), SAND, 1)
	local deleteButton = rowButton(
		"Delete",
		localized(if renaming then "saveCancel" else "saveDelete"),
		if renaming then SAND else RED,
		2
	)

	UiKit.onActivated(renameButton, function()
		if renaming and nameBox then
			rename(entry, nameBox)
		else
			renamingSaveId = entry.saveId
			redrawRows()
		end
	end)
	UiKit.onActivated(deleteButton, function()
		if renaming then
			renamingSaveId = nil
			redrawRows()
		else
			openDeleteConfirm(entry)
		end
	end)
	row.Parent = list
end

local lastSaves: { any } = {}

local function renderRows(saves: { any })
	lastSaves = saves
	for _, child in list:GetChildren() do
		if child:IsA("Frame") and string.sub(child.Name, 1, 8) == "SaveRow_" then
			child:Destroy()
		end
	end
	empty.Visible = #saves == 0
	for index, entry in ipairs(saves) do
		buildRow(index, entry)
	end
end

-- Entering or leaving rename mode redraws the last list without asking the server.
redrawRows = function()
	renderRows(lastSaves)
end

sync = SaveListSync.new({
	invoke = function(action: string, payload: { [string]: any }): any
		return UiKit.request(saveAction, action, payload)
	end,
	defer = function(callback: () -> ())
		task.defer(callback)
	end,
	delay = function(seconds: number, callback: () -> ())
		task.delay(seconds, callback)
	end,
	isOpen = function(): boolean
		return picker.Visible
	end,
	render = function(saves: { any }?)
		renderRows(saves or lastSaves)
	end,
	getStatus = function(): string
		return status.Text
	end,
	setStatus = function(text: string)
		status.Text = text
	end,
	errorText = function(code: unknown): string
		return localized(Localization.saveErrorKey(code))
	end,
	onBusyAnswer = function(count: number)
		gui:SetAttribute("ListBusyAnswers", count)
	end,
})

refreshList = function()
	sync.refresh()
end

-- Open and close ----------------------------------------------------------------------------

local function updateBackButton()
	backToGame.Visible = player:GetAttribute("CompanyReady") == true
end

open = function()
	UiKit.closeModals()
	UiKit.setBaseLayer(close)
	picker.Visible = true
	savesButton.Visible = false
	updateBackButton()
	refreshList()
end

close = function()
	UiKit.setBaseLayer(nil)
	picker.Visible = false
	-- A closed picker keeps no message (CM2-UVF4 UVF4-D1).
	status.Text = ""
	closeDeleteConfirm()
	renamingSaveId = nil
	leaveArmedSaveId = nil
	savesButton.Visible = true
end

UiKit.onActivated(createSave, function()
	local response = request("Save.Create", { name = newName.Text, size = selectedSize })
	if response == nil then
		return
	end
	if not response.ok then
		showError(response.errorCode)
		return
	end
	newName.Text = ""
	status.Text = ""
	selectedSize = "Solo"
	updateSizeButtons()
	refreshList()
end)

-- Join from the air (CM2-SPAWN) -------------------------------------------------------------

local openJoinPad: () -> ()
local onHeld: (data: any) -> ()
local panelCallbacks: SavePanel.Callbacks
-- True while the lot picker browses for the join.
local joinPicking = false
-- the save the player tried to start without a lot; preselected after the next Pick
local needLotSaveId: string? = nil

local TOAST_SECONDS = 2
local TOAST_WIDTH = 300
local TOAST_HEIGHT = 36
local TOAST_HEIGHT_SCALE = 0.33

local toast = textLabel(gui, "Toast", "", UiTheme.TextSize.Chip)
toast.BackgroundColor3 = UiKit.Colors.Toast
toast.TextXAlignment = Enum.TextXAlignment.Center
toast.TextWrapped = true
toast.ZIndex = 5
toast.Visible = false
UiKit.card(toast)

local toastToken = 0
local function showToast(text: string)
	local width = math.min(TOAST_WIDTH, gui.AbsoluteSize.X)
	local box: UiTheme.Box = {
		x = (gui.AbsoluteSize.X - width) // 2,
		y = math.floor(gui.AbsoluteSize.Y * TOAST_HEIGHT_SCALE),
		w = width,
		h = TOAST_HEIGHT,
	}
	toast.Size = UDim2.fromOffset(box.w, box.h)
	toast.Text = text
	toast.Visible = true
	UiKit.animateToast(toast, box, true)
	toastToken += 1
	local token = toastToken
	task.delay(TOAST_SECONDS, function()
		if toastToken == token then
			UiKit.animateToast(toast, box, false)
		end
	end)
	task.delay(TOAST_SECONDS + UiTheme.Motion.toastTime, function()
		if toastToken == token then
			toast.Visible = false
		end
	end)
end

local function openJoinPicker()
	joinPicking = true
	PlotPicker.openJoin(request, { preferPlotId = nil, onHeld = onHeld })
end

-- A request another one blocks, or a busy server, is tried again a few times.
local LIST_RETRIES = 3
local LIST_RETRY_SECONDS = 1
local listing = false

-- The save panel without a hold, from Save.List; elsewhere: every lot here is taken.
local function openListPanel(elsewhere: boolean, preferSaveId: string?)
	listing = true
	local response = request("Save.List", {})
	local retries = 0
	while (response == nil or response.errorCode == SaveListSync.BusyCode) and retries < LIST_RETRIES do
		retries += 1
		task.wait(LIST_RETRY_SECONDS)
		response = request("Save.List", {})
	end
	listing = false
	if player:GetAttribute("ActiveSaveId") ~= nil or picker.Visible or SavePanel.isOpen() then
		return
	end
	if response == nil or not response.ok or type(response.data) ~= "table" then
		PlotPicker.close()
		open()
		if response ~= nil then
			showError(response.errorCode)
		end
		return
	end
	local panelData = table.clone(response.data)
	panelData.elsewhere = if elsewhere then true else nil
	SavePanel.open(panelData, panelCallbacks, { live = true, preferSaveId = preferSaveId })
end

onHeld = function(holdData: any)
	joinPicking = false
	-- A save the player tried to start without a lot, or one a player teleported here for a free
	-- lot (CM2-PP) wants, gets selected.
	local preferSaveId = needLotSaveId or player:GetAttribute("PlotPickSaveId")
	if holdData.elsewhere == true then
		PlotPicker.frame(nil)
		openListPanel(true, preferSaveId)
	else
		SavePanel.open(holdData, panelCallbacks, { preferSaveId = preferSaveId })
	end
end

-- Starts the join when the player has no save and nothing is open: a save of theirs that runs
-- here (JoinSaveId) goes straight to the panel, else the player picks a lot first.
local function joinFlow()
	local code = player:GetAttribute("CompanyError")
	if code ~= nil then
		if not picker.Visible then
			open()
		end
		showError(code)
		if code == SaveListSync.BusyCode then
			refreshList()
		end
		return
	end
	if
		player:GetAttribute("ProfileReady") ~= true
		or player:GetAttribute("ActiveSaveId") ~= nil
		or picker.Visible
		or listing
		or PlotPicker.isOpen()
		or SavePanel.isOpen()
	then
		return
	end
	local joinSaveId = player:GetAttribute("JoinSaveId")
	if type(joinSaveId) == "string" then
		PlotPicker.frame(nil)
		task.spawn(openListPanel, false, joinSaveId)
	else
		openJoinPicker()
	end
end

-- Joins by code from the number pad, then plays the joined save at once.
local function joinByCode(code: string)
	local response = request("Save.Join", { code = code })
	if response == nil then
		return
	end
	if not response.ok and response.errorCode == "SaveInUseElsewhere" then
		-- CM2-S3: the tap already says "join", so go to that server at once.
		JoinPad.close()
		if SavePanel.holding() then
			request("Save.Release", {})
		end
		teleportTo({ code = code })
		return
	end
	if not response.ok or type(response.data) ~= "table" then
		JoinPad.showError(localized(Localization.saveErrorKey(response.errorCode)))
		return
	end
	JoinPad.close()
	if SavePanel.holding() then
		-- The held lot takes the joined save (a live session attaches).
		SavePanel.startSave(response.data.saveId)
		return
	end
	status.Text = ""
	play({ saveId = response.data.saveId })
	refreshList()
end

openJoinPad = function()
	JoinPad.open(joinByCode)
end
UiKit.onActivated(joinFriend, openJoinPad)

panelCallbacks = {
	request = request,
	onBack = openJoinPicker,
	onJoinFriend = openJoinPad,
	onLost = function()
		openJoinPicker()
		showToast(localized("plotPickerTakenToast"))
	end,
	onNeedLot = function(saveId: string?)
		needLotSaveId = saveId
		openJoinPicker()
	end,
	teleportTo = teleportTo,
}

UiKit.onActivated(confirmDelete, function()
	local target = deleteTarget
	if target == nil or not SaveProfile.confirmMatches(target.name, confirmName.Text) then
		return
	end
	local response = request("Save.Delete", { saveId = target.saveId, confirmName = confirmName.Text })
	if response == nil then
		return
	end
	closeDeleteConfirm()
	if not response.ok then
		showError(response.errorCode)
	else
		status.Text = ""
	end
	refreshList()
end)

UiKit.onActivated(confirmCancel, closeDeleteConfirm)
UiKit.onActivated(backToGame, close)
UiKit.onActivated(savesButton, function()
	ReturnPanel.offerSession(open)
end)

-- Opens the teammate finder; nothing happens while it is not built yet.
UiKit.onActivated(findTeammates, function()
	local finderGui = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild("FinderUI")
	local openEvent = finderGui and finderGui:FindFirstChild("Open")
	if openEvent and openEvent:IsA("BindableEvent") then
		openEvent:Fire()
	end
end)

-- Closes a browsing lot picker of the join before the save picker takes over.
local function endJoinPicking()
	if joinPicking and PlotPicker.isOpen() then
		PlotPicker.close()
	end
	joinPicking = false
end

-- CM2-S3: a failed move to another server (ServerFull, SaveServerGone, TeleportFailed).
player:GetAttributeChangedSignal("SaveTeleportError"):Connect(function()
	local code = player:GetAttribute("SaveTeleportError")
	if code == nil then
		return
	end
	if not SavePanel.isOpen() and not picker.Visible then
		endJoinPicking()
		open()
	end
	showError(code)
end)

-- CM2-KID1: a resumed save shows the "Saves" rail button whatever order the attributes arrive in.
local function showSavesWhenPlaying()
	if
		player:GetAttribute("CompanyReady") == true
		and player:GetAttribute("ActiveSaveId") ~= nil
		and not picker.Visible
	then
		savesButton.Visible = true
	end
end

player:GetAttributeChangedSignal("CompanyReady"):Connect(function()
	updateBackButton()
	if player:GetAttribute("CompanyReady") == true and picker.Visible then
		close()
	end
	showSavesWhenPlaying()
end)

player:GetAttributeChangedSignal("ActiveSaveId"):Connect(function()
	showSavesWhenPlaying()
	if player:GetAttribute("ActiveSaveId") ~= nil then
		joinPicking = false
		needLotSaveId = nil
		SavePanel.close()
		PlotPicker.exitToCharacter()
		JoinPad.close()
		return
	end
	-- CM2-PP: a switch through the lot picker leaves the old save first.
	if PlotPicker.isOpen() or SavePanel.isOpen() then
		return
	end
	if not picker.Visible then
		open()
	end
end)

player:GetAttributeChangedSignal("CompanyError"):Connect(function()
	local code = player:GetAttribute("CompanyError")
	if code == nil then
		return
	end
	if SavePanel.isOpen() then
		showError(code)
		return
	end
	-- CM2-PP: the switch picker reports its own failures (onFailed); the join picker does not.
	if PlotPicker.isOpen() and not joinPicking then
		return
	end
	endJoinPicking()
	if not picker.Visible then
		open()
	end
	showError(code)
	if code == SaveListSync.BusyCode then
		refreshList()
	end
end)

-- The profile becomes readable a moment after joining: refresh an open picker, else start the
-- join (CM2-SPAWN).
player:GetAttributeChangedSignal("ProfileReady"):Connect(function()
	if player:GetAttribute("ProfileReady") ~= true then
		return
	end
	if picker.Visible then
		refreshList()
	end
	joinFlow()
end)

joinFlow()
showSavesWhenPlaying()

-- Studio only: lets the playtest open the panel without a hold and read the screen state
-- (CM2-SPAWNc).
if RunService:IsStudio() then
	local hook = Instance.new("BindableFunction")
	hook.Name = "StudioJoinHook"
	hook.OnInvoke = function(action: string, arg: any): any
		if action == "listPanel" then
			if player:GetAttribute("ActiveSaveId") ~= nil then
				return { ok = false, error = "Playing" }
			end
			if picker.Visible then
				close()
			end
			local options = if type(arg) == "table" then arg else {}
			if SavePanel.holding() then
				request("Save.Release", {})
			end
			endJoinPicking()
			SavePanel.close()
			JoinPad.close()
			PlotPicker.frame(nil)
			openListPanel(options.elsewhere == true, options.preferSaveId)
			local opened = SavePanel.isOpen()
			return { ok = opened, error = if opened then nil else "NotOpened" }
		elseif action == "state" then
			local lastStart = SavePanel.lastStart()
			return {
				ok = true,
				startCode = lastStart.code,
				startRoute = lastStart.route,
				panelOpen = SavePanel.isOpen(),
				holding = SavePanel.holding(),
				lotPicker = PlotPicker.isOpen(),
				savePicker = picker.Visible,
				pad = JoinPad.isOpen(),
			}
		end
		return { ok = false, error = "UnknownAction" }
	end
	hook.Parent = player
end
