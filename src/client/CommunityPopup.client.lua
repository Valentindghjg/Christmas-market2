--!strict
-- Community pop-up (CM2-COMMBOOST, docs/plans/CM2-COMMBOOST.md): after PopupAfterSeconds of play
-- (4 min, base-chat ruling 2026-12-07, CM2-AUDIT1 C-10; only while a save is loaded, summed across
-- save switches in this session), a festive window invites the player to join the owner's Roblox
-- group and claim x2 cash once. Shown at most once per session and never over the tutorial, the
-- post-tutorial order (CM2-AUDITFIX1a), another window, the centre toast or the computer. Join only opens the
-- Roblox join prompt (its result is ignored); Claim asks the server (Community.Claim), which
-- checks membership and owns the once-per-player guard and the Cash Rush grant.
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CommunityBoost = require(Shared:WaitForChild("CommunityBoost"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local PostTutorial = require(Shared:WaitForChild("PostTutorial")) -- CM2-AUDITFIX1a
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiSkins = require(script.Parent:WaitForChild("UiSkins") :: ModuleScript)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local businessAction = remotes:WaitForChild("BusinessAction") :: RemoteFunction

local localized = UiKit.localized

local PANEL = UiKit.Colors.Panel
local PRIMARY = UiKit.Colors.Primary
local SAND = UiKit.Colors.Sand

local RETRY_SECONDS = 5

local ERROR_KEYS: { [string]: string } = {
	NotInGroup = "communityErrorNotInGroup",
	AlreadyClaimed = "communityErrorAlreadyClaimed",
	BoostFull = "shopErrorBoostFull",
	GroupCheckFailed = "communityErrorCheckFailed",
	RateLimited = "shopErrorBusy",
	ClaimBusy = "shopErrorBusy",
}

-- Layout ------------------------------------------------------------------------------------

local gui = UiKit.screenGui("CommunityUI", 14)

local panel = Instance.new("Frame")
panel.Name = "CommunityPopup"
panel.BackgroundColor3 = PANEL
panel.BorderSizePixel = 0
panel.Active = true
panel.Visible = false
panel.Parent = gui
UiKit.window(panel)
UiKit.padding(panel, UiTheme.CommunityPopup.pad)

local titleLabel = UiKit.label(panel, "Title", localized("communityTitle"), 18)

local bodyLabel = UiKit.label(panel, "Body", localized("communityBody"), UiTheme.TextSize.Small)
bodyLabel.TextWrapped = true
bodyLabel.TextYAlignment = Enum.TextYAlignment.Top

local joinButton = UiKit.button(panel, "Join", localized("communityJoin"), PRIMARY)
local claimButton = UiKit.button(panel, "Claim", localized("communityClaim"), SAND)

-- CM2-EVENTART: the community picture left of the body, shown only once its art is ready.
local picture = Instance.new("ImageLabel")
picture.Name = "Picture"
picture.BackgroundTransparency = 1
picture.ScaleType = Enum.ScaleType.Fit
picture.Visible = false
picture.Parent = panel

local closeButton = UiKit.button(panel, "Close", localized("closeGlyph"), SAND)
UiKit.setButtonKind(closeButton, "close")
UiKit.setIcon(closeButton, "close", "left")
UiKit.cornerClose(closeButton)

local layout: UiTheme.CommunityPopupLayout? = nil
local lastMetrics: UiTheme.Metrics? = nil
local pictureContent: string? = nil

local function setBox(item: GuiObject, placed: UiTheme.Box)
	item.AnchorPoint = Vector2.new(0, 0)
	item.Position = UDim2.fromOffset(placed.x, placed.y)
	item.Size = UDim2.fromOffset(placed.w, placed.h)
end

-- State -------------------------------------------------------------------------------------

local shown = false
local claimInFlight = false
local playSeconds = 0

local function setState(value: string)
	gui:SetAttribute("CommunityState", value)
end
setState("Waiting")

local function hide()
	if not panel.Visible then
		return
	end
	panel.Visible = false
	UiKit.releaseModal("Community")
end

local function applyLayout(placed: UiTheme.CommunityPopupLayout)
	setBox(panel, placed.frame)
	setBox(titleLabel, placed.title)
	setBox(bodyLabel, placed.body)
	setBox(joinButton, placed.join)
	setBox(claimButton, placed.claim)
	setBox(closeButton, placed.close)
	local pictureBox = placed.picture
	if pictureBox ~= nil then
		setBox(picture, pictureBox)
	end
	picture.Image = pictureContent or ""
	picture.Visible = pictureBox ~= nil
end

local function relayout()
	local m = lastMetrics
	if m == nil then
		return
	end
	pictureContent = UiSkins.content(UiTheme.CommunityArt)
	layout = UiTheme.communityPopupLayout(m, pictureContent ~= nil)
	local placed = layout
	if placed == nil then
		hide()
	else
		applyLayout(placed)
	end
end

UiKit.onLayout(gui, function(m)
	lastMetrics = m
	relayout()
end)
UiSkins.onReady(relayout, panel)

-- Gate ---------------------------------------------------------------------------------------

-- Studio only: the playtest shortens the wait with this ScreenGui attribute (a number >= 1).
local function configured(attribute: string, default: number): number
	if RunService:IsStudio() then
		local override = gui:GetAttribute(attribute)
		if type(override) == "number" and override >= 1 then
			return override
		end
	end
	return default
end

local function threshold(): number
	return configured("StudioCommunityPopupSeconds", GameConfig.CommunityBoost.PopupAfterSeconds)
end

-- Same rule as OfferPopup: a mode bar (layout, decor place, stocking, break area) shows, i.e. a
-- visible GuiObject with GamepadBar in an enabled ScreenGui.
local function modeBarShown(): boolean
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return false
	end
	for _, screen in ipairs(playerGui:GetChildren()) do
		if screen:IsA("ScreenGui") and screen.Enabled then
			for _, item in ipairs(screen:GetDescendants()) do
				if item:IsA("GuiObject") and item.Visible and item:GetAttribute("GamepadBar") == true then
					return true
				end
			end
		end
	end
	return false
end

local function currentGate(): string
	return CommunityBoost.popupGate({
		groupId = player:GetAttribute("CommunityGroupId"),
		claimed = player:GetAttribute("CommunityBoostClaimed") == true,
		shown = shown,
		playSeconds = playSeconds,
		threshold = threshold(),
		companyReady = player:GetAttribute("CompanyReady") == true,
		hasPlot = type(player:GetAttribute("PlotId")) == "string",
		tutorialStep = player:GetAttribute("TutorialStep"),
		modal = UiKit.heldModal(),
		baseLayer = UiKit.baseLayerOpen(),
		computerOpen = UiKit.isComputerOpen(),
		modeBar = modeBarShown(),
		afterTutorial = not PostTutorial.popupAllowed(UiKit.postTutorialPhase()), -- CM2-AUDITFIX1a
		toastOpen = UiKit.centreToastShown(),
	})
end

-- Same rule as the gate: any step but Done or Skipped (nil included) is an active tutorial.
local function tutorialActive(): boolean
	local step = player:GetAttribute("TutorialStep")
	return step ~= "Done" and step ~= "Skipped"
end

local function show()
	shown = true
	bodyLabel.Text = localized("communityBody")
	joinButton.Visible = true
	claimButton.Visible = true
	UiKit.claimModal("Community", hide)
	panel.Visible = true
	UiKit.markPopup("community") -- CM2-AUDITFIX1a: Studio hook "popuplog"
end

local function runGate()
	if panel.Visible then
		return
	end
	local reason = currentGate()
	if reason ~= "Show" then
		setState(reason)
		return
	end
	if layout == nil then
		setState("NoRoom")
		return
	end
	setState("Show")
	show()
end

-- Buttons ------------------------------------------------------------------------------------

UiKit.onActivated(closeButton, hide)
UiKit.onActivated(joinButton, function()
	local groupId = player:GetAttribute("CommunityGroupId")
	if type(groupId) ~= "number" or groupId <= 0 then
		return
	end
	-- The result is never trusted: the server checks membership on Claim.
	pcall(GroupService.PromptJoinAsync, GroupService, groupId)
end)
UiKit.onActivated(claimButton, function()
	if claimInFlight then
		return
	end
	claimInFlight = true
	local response = UiKit.request(businessAction, "Community.Claim", {})
	claimInFlight = false
	if response.ok then
		bodyLabel.Text = localized("communityClaimed")
		joinButton.Visible = false
		claimButton.Visible = false
		task.delay(3, hide)
	else
		local code = response.errorCode
		local errorKey = if type(code) == "string" and ERROR_KEYS[code] ~= nil
			then ERROR_KEYS[code]
			else "communityErrorUnavailable"
		bodyLabel.Text = localized(errorKey)
	end
end)

-- While the popup shows, an opened computer tray or an active tutorial closes it. Other windows close it through
-- the modal coordinator.
UiKit.onComputerToggled(function(open: boolean)
	if open then
		hide()
	end
end)
player:GetAttributeChangedSignal("TutorialStep"):Connect(function()
	if panel.Visible and tutorialActive() then
		hide()
	end
end)
player:GetAttributeChangedSignal("CompanyReady"):Connect(function()
	if player:GetAttribute("CompanyReady") ~= true then
		hide()
	end
end)

-- Timer --------------------------------------------------------------------------------------

-- Play time counts only while a save is loaded (menu time not counted), across save switches.
task.spawn(function()
	local last = os.clock()
	local nextGateAt: number? = nil
	while true do
		task.wait(1)
		local now = os.clock()
		if player:GetAttribute("CompanyReady") == true then
			playSeconds += now - last
		end
		last = now
		if playSeconds >= threshold() then
			if nextGateAt == nil or now >= nextGateAt then
				nextGateAt = now + RETRY_SECONDS
				runGate()
			end
		end
	end
end)
