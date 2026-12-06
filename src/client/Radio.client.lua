--!strict
-- The HQ radio (CM2-RADIO1, docs/plans/CM2-RADIO1.md): enables the HQ's RadioPrompt for the owner and
-- the team of the lot only and opens a picker with Jolly, Calm, Dreamy, Merry and Off. A pick sends
-- Settings.SetMusicTrack {track}; the server validates and stores it in the player profile and sets
-- the attribute MusicTrack, which Music.client.lua plays and the picker lights. Only the picking
-- player hears it.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MusicSettings = require(Shared:WaitForChild("MusicSettings"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local businessAction = remotes:WaitForChild("BusinessAction") :: RemoteFunction

local player = Players.LocalPlayer :: Player

local MODAL_ID = "Radio"
local ACTION = "Settings.SetMusicTrack"
local BUTTON_HEIGHT = UiTheme.MinTouch
local CLOSE_WIDTH = 120
local WATCH_SECONDS = 0.5
-- Studs beyond InteractDistance before the picker closes.
local LEAVE_SLACK = 4

local localized = UiKit.localized
local SAND = UiKit.Colors.Sand
local PANEL = UiKit.Colors.Panel

local BUSY_CODES: { [string]: boolean } = {
	RateLimited = true,
	SettingBusy = true,
}

-- Prompt tracking ----------------------------------------------------------------------------

-- Strong keys; syncAll prunes the prompts that left workspace.
local prompts: { [ProximityPrompt]: boolean } = {}

local function isRadioPrompt(instance: Instance): boolean
	return instance:IsA("ProximityPrompt") and instance:GetAttribute("PromptKind") == "Radio"
end

local function sync(prompt: ProximityPrompt)
	prompt.Enabled = player:GetAttribute("CompanyReady") == true
		and prompt:GetAttribute("PlotId") == player:GetAttribute("PlotId")
end

local function track(instance: Instance)
	if isRadioPrompt(instance) then
		local prompt = instance :: ProximityPrompt
		prompts[prompt] = true
		sync(prompt)
	end
end

local function syncAll()
	for prompt in pairs(prompts) do
		if prompt:IsDescendantOf(workspace) then
			sync(prompt)
		else
			prompts[prompt] = nil
		end
	end
end

-- Streaming and HQ upgrades add world parts at any time.
workspace.DescendantAdded:Connect(track)
for _, descendant in workspace:GetDescendants() do
	track(descendant)
end
player:GetAttributeChangedSignal("PlotId"):Connect(syncAll)

-- Picker layout (built once) -----------------------------------------------------------------

local gui = UiKit.screenGui("RadioUI", 15)

local panel = Instance.new("Frame")
panel.Name = "RadioPanel"
panel.BackgroundColor3 = PANEL
panel.BorderSizePixel = 0
panel.Active = true
panel.Visible = false
panel.Parent = gui
UiKit.window(panel)
UiKit.padding(panel, 12)

local title = UiKit.label(panel, "Title", localized("radioTitle"), 22)
UiKit.headerBand(title, "radioheader", "center")
title.Size = UDim2.new(1, 0, 0, 30)

local controls = Instance.new("Frame")
controls.Name = "Controls"
controls.BackgroundTransparency = 1
controls.BorderSizePixel = 0
controls.Parent = panel

-- CM2-LIVEFIX1: the tiles fill the list box (cell size and icon size set on layout).
local TILES = UiTheme.RadioTiles
local layout = Instance.new("UIGridLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.CellPadding = UDim2.fromOffset(TILES.gap, TILES.gap)
layout.Parent = controls

local buttons: { [number]: TextButton } = {}
local icons: { [number]: string } = {}
for position, choice in ipairs(GameConfig.Music.RadioChoices) do
	local button = UiKit.button(controls, "Choice" .. choice.track, localized(choice.labelKey), SAND)
	button.LayoutOrder = position
	button.TextYAlignment = Enum.TextYAlignment.Bottom
	buttons[choice.track] = button
	icons[choice.track] = choice.icon
end

local footer = Instance.new("Frame")
footer.Name = "Footer"
footer.BackgroundTransparency = 1
footer.BorderSizePixel = 0
footer.Parent = panel

local status = UiKit.label(footer, "Status", "", UiTheme.TextSize.Small)
status.Size = UDim2.new(1, -(CLOSE_WIDTH + 8), 1, 0)
status.TextWrapped = true

local closeButton = UiKit.button(footer, "CloseButton", localized("radioClose"), SAND)
closeButton.AnchorPoint = Vector2.new(1, 1)
closeButton.Position = UDim2.fromScale(1, 1)
closeButton.Size = UDim2.fromOffset(CLOSE_WIDTH, BUTTON_HEIGHT)
UiKit.setButtonKind(closeButton, "close")
UiKit.setIcon(closeButton, "close", "left")
UiKit.cornerClose(closeButton)

UiKit.bindDialog(gui, { frame = panel, list = controls, footer = footer, rightHeader = title }, UiTheme.Dialogs.Radio)
-- Desktop: the Close sits on the window corner, so the status line takes the whole footer.
-- CM2-LIVEFIX1: tile and icon size from the list box; the old icon badge goes before the new one.
UiKit.onLayout(gui, function(m)
	status.Size = if m.compact then UDim2.new(1, -(CLOSE_WIDTH + 8), 1, 0) else UDim2.fromScale(1, 1)
	local box = UiTheme.dialogLayout(m, UiTheme.Dialogs.Radio).list
	local w = if box then box.w else controls.AbsoluteSize.X
	local h = if box then box.h else controls.AbsoluteSize.Y
	local cols, cellW, cellH, iconPx = UiTheme.radioTiles(#GameConfig.Music.RadioChoices, w, h, m.compact)
	layout.CellSize = UDim2.fromOffset(cellW, cellH)
	layout.FillDirectionMaxCells = cols
	for choiceTrack, button in pairs(buttons) do
		local old = button:FindFirstChild("Badge")
		if old then
			old:Destroy()
		end
		local badge = UiKit.iconBadge(button, icons[choiceTrack], iconPx, "Header", "Cream")
		badge.AnchorPoint = Vector2.new(0.5, 0)
		badge.Position = UDim2.new(0.5, 0, 0, TILES.iconPad)
	end
end)

-- State --------------------------------------------------------------------------------------

-- The server's choice (nil = rotation, no button lit).
local function currentTrack(): number?
	local value = player:GetAttribute("MusicTrack")
	if value ~= nil and MusicSettings.isValidTrack(value) then
		return value :: number
	end
	return nil
end

local function render()
	local current = currentTrack()
	for choiceTrack, button in pairs(buttons) do
		UiKit.setSelected(button, choiceTrack == current)
	end
end

player:GetAttributeChangedSignal("MusicTrack"):Connect(render)

local inFlight = false

local function pick(choiceTrack: number): any
	if inFlight then
		return nil
	end
	inFlight = true
	local response = UiKit.request(businessAction, ACTION, { track = choiceTrack })
	local data = response.data
	local stored = if type(data) == "table" then data.musicTrack else nil
	if response.ok == true and stored ~= nil and MusicSettings.isValidTrack(stored) then
		status.Text = ""
	else
		local code = response.errorCode
		status.Text =
			localized(if type(code) == "string" and BUSY_CODES[code] then "shopErrorBusy" else "rewardErrorFailed")
	end
	inFlight = false
	render()
	return response
end

for choiceTrack, button in pairs(buttons) do
	UiKit.onActivated(button, function()
		pick(choiceTrack)
	end)
end

-- Panel --------------------------------------------------------------------------------------

local watchToken = 0

local function tooFar(spot: Instance?): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart") and spot and spot:IsA("BasePart")) then
		return true
	end
	return (root.Position - spot.Position).Magnitude > GameConfig.Customers.InteractDistance + LEAVE_SLACK
end

local close: () -> ()

-- Closes the picker when the player leaves the radio; a newer open replaces the older watch.
local function watch(spot: Instance?)
	watchToken += 1
	local token = watchToken
	task.spawn(function()
		while token == watchToken and panel.Visible do
			if tooFar(spot) then
				close()
				return
			end
			task.wait(WATCH_SECONDS)
		end
	end)
end

local function open(spot: Instance?)
	UiKit.closeModals()
	UiKit.claimModal(MODAL_ID, close)
	panel.Visible = true
	status.Text = ""
	render()
	watch(spot)
end

close = function()
	watchToken += 1
	UiKit.releaseModal(MODAL_ID)
	panel.Visible = false
end

UiKit.onActivated(closeButton, close)

local function onPromptTriggered(prompt: ProximityPrompt, triggeredBy: Player)
	if triggeredBy ~= player or not isRadioPrompt(prompt) or not prompt.Enabled then
		return
	end
	open(prompt.Parent)
end

ProximityPromptService.PromptTriggered:Connect(onPromptTriggered)

player:GetAttributeChangedSignal("CompanyReady"):Connect(function()
	syncAll()
	if player:GetAttribute("CompanyReady") ~= true and panel.Visible then
		close()
	end
end)
render()

-- Studio hooks -------------------------------------------------------------------------------

-- "useradio": opens the picker at the nearest enabled radio prompt.
UiKit.setStudioAction("useradio", function(_: string)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return { ok = false, errorCode = "NoCharacter" }
	end
	local best: ProximityPrompt? = nil
	local bestDistance = math.huge
	for prompt in pairs(prompts) do
		local spot = prompt.Parent
		if prompt.Enabled and spot and spot:IsA("BasePart") and prompt:IsDescendantOf(workspace) then
			local distance = (root.Position - spot.Position).Magnitude
			if distance < bestDistance then
				best, bestDistance = prompt, distance
			end
		end
	end
	if not best then
		return { ok = false, errorCode = "NoPrompt" }
	end
	if bestDistance > best.MaxActivationDistance then
		return { ok = false, errorCode = "TooFar", distance = bestDistance }
	end
	onPromptTriggered(best, player)
	return { ok = panel.Visible, open = panel.Visible, distance = bestDistance }
end)

-- "radiopick": arg "0".."4" picks that choice; returns the server response.
UiKit.setStudioAction("radiopick", function(arg: string)
	if type(arg) ~= "string" or string.match(arg, "^[0-4]$") == nil then
		return { ok = false, errorCode = "BadArg" }
	end
	local response = pick(tonumber(arg) :: number)
	if response == nil then
		return { ok = false, errorCode = "SettingBusy" }
	end
	return response
end)
