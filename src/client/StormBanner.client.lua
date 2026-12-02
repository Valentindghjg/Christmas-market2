--!strict
-- Snowstorm banner (CM2-STORM, docs/plans/CM2-STORM.md): top-centre, shown only during the warning
-- and the storm. It counts down to the storm, then shows the sale multiplier and the time left;
-- the storm clock is shared/Storm.lua (server time). Plays the Notice sound when the warning starts
-- and switches the looped wind (Effects "StormWind", only when GameConfig.Storm.WindSoundId is set).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Storm = require(Shared:WaitForChild("Storm"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local Effects = require(script.Parent:WaitForChild("Effects") :: ModuleScript)

local Config = GameConfig.Storm
local BannerConfig = UiTheme.StormBanner

local gui = UiKit.screenGui("StormUI", BannerConfig.displayOrder)

local banner = Instance.new("Frame")
banner.Name = "Banner"
banner.BorderSizePixel = 0
banner.Visible = false
banner.Parent = gui
UiKit.card(banner)

local text = UiKit.label(banner, "Text", "", BannerConfig.textSize)
text.TextXAlignment = Enum.TextXAlignment.Center

local function setBox(item: GuiObject, placed: UiTheme.Box)
	item.AnchorPoint = Vector2.new(0, 0)
	item.Position = UDim2.fromOffset(placed.x, placed.y)
	item.Size = UDim2.fromOffset(placed.w, placed.h)
end

UiKit.onLayout(gui, function(m: UiTheme.Metrics)
	local layout = UiTheme.stormBannerLayout(m)
	setBox(banner, layout.frame)
	setBox(text, layout.text)
	text.TextSize = if m.compact then BannerConfig.compactTextSize else BannerConfig.textSize
	UiKit.setIcon(text, "storm", "left", m.compact)
end)

local wasWarning = false
while true do
	local phase = Storm.phaseNow()
	banner.Visible = phase.active or phase.warning
	local wanted: string? = nil
	if phase.active then
		wanted = UiKit.localizedFormat("stormActive", Config.SaleMultiplier, Storm.formatClock(phase.secondsLeft))
	elseif phase.warning then
		wanted = UiKit.localizedFormat("stormWarning", math.ceil(phase.secondsLeft))
	end
	if wanted ~= nil and text.Text ~= wanted then
		text.Text = wanted
	end
	if phase.warning and not wasWarning then
		Effects.play("Notice")
	end
	wasWarning = phase.warning
	Effects.setLoop("StormWind", phase.active)
	task.wait(Config.ClientUpdateSeconds)
end
