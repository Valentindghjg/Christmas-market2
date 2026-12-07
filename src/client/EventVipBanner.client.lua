--!strict
-- VIP Night banner (CM2-EVENTVIP, docs/plans/CM2-EVENTVIP.md): top-centre in the storm banner's slot,
-- shown from the announcement through the event. It reads the server-published ReplicatedStorage
-- attributes EventVipPhase ("Announce" / "Active") and EventVipTarget (server time) and counts down
-- to it. Priority in the shared slot: snowstorm > social toast > VIP Night (it hides while either
-- shows). Plays the Notice sound once when the event starts. Display only: money never reads it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventVip = require(Shared:WaitForChild("EventVip"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local Effects = require(script.Parent:WaitForChild("Effects") :: ModuleScript)

local Config = GameConfig.EventVip
local BannerConfig = UiTheme.EventVipBanner

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local gui = UiKit.screenGui("EventVipUI", BannerConfig.displayOrder)

local banner = Instance.new("Frame")
banner.Name = "Banner"
banner.BorderSizePixel = 0
banner.Visible = false
banner.Active = false
banner.Interactable = false
banner.Parent = gui
UiKit.card(banner)

local text = UiKit.label(banner, "Text", "", BannerConfig.textSize)
text.TextXAlignment = Enum.TextXAlignment.Center
text.TextYAlignment = Enum.TextYAlignment.Center
text.TextWrapped = true
text.TextScaled = true
local sizeLimit = Instance.new("UITextSizeConstraint")
sizeLimit.MaxTextSize = BannerConfig.textSize
sizeLimit.MinTextSize = BannerConfig.minTextSize
sizeLimit.Parent = text

local function setBox(item: GuiObject, placed: UiTheme.Box)
	item.AnchorPoint = Vector2.new(0, 0)
	item.Position = UDim2.fromOffset(placed.x, placed.y)
	item.Size = UDim2.fromOffset(placed.w, placed.h)
end

UiKit.onLayout(gui, function(m: UiTheme.Metrics)
	local layout = UiTheme.eventVipBannerLayout(m)
	setBox(banner, layout.frame)
	setBox(text, layout.text)
	sizeLimit.MaxTextSize = if m.compact then BannerConfig.compactTextSize else BannerConfig.textSize
end)

-- True while the named ScreenGui's child frame is shown (the storm banner or the social toast).
local function slotTaken(guiName: string, frameName: string): boolean
	local other = playerGui:FindFirstChild(guiName)
	local frame = if other ~= nil then other:FindFirstChild(frameName) else nil
	return frame ~= nil and frame:IsA("GuiObject") and frame.Visible
end

local wasActive = false
while true do
	local phase = ReplicatedStorage:GetAttribute("EventVipPhase")
	local target = ReplicatedStorage:GetAttribute("EventVipTarget")
	local known = (phase == "Announce" or phase == "Active") and type(target) == "number"
	local active = known and phase == "Active"
	banner.Visible = known and not slotTaken("StormUI", "Banner") and not slotTaken("SocialToastUI", "Toast")
	if known then
		local wanted = UiKit.localizedFormat(
			if active then "eventVipActive" else "eventVipAnnounce",
			EventVip.formatDuration((target :: number) - workspace:GetServerTimeNow())
		)
		if text.Text ~= wanted then
			text.Text = wanted
		end
	end
	if active and not wasActive then
		Effects.play("Notice")
	end
	wasActive = active
	task.wait(Config.ClientUpdateSeconds)
end
