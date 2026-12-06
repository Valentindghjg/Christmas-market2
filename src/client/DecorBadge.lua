--!strict
-- The "+X% customers" badge on a decor card (CM2-DECORECON-a, docs/plans/CM2-DECORECON-a.md).
-- Display only: the share comes from the shared config (DecorAppeal.customerPercent); the server
-- keeps prices and the real appeal. Sits at the bottom of the picture, below the Limited pill
-- (Amendment 1), inside the cell, so the layout never shifts; on shop cards it sits in the perk row
-- (SHOPAPPEAL-b A4).
-- CM2-DECORBADGE (docs/plans/CM2-DECORBADGE.md): a glowing, gently pulsing gold pill with bold
-- outlined text; the plate shows the owner's picture once `art_decor_badge` is ready.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DecorAppeal = require(Shared:WaitForChild("DecorAppeal"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiSkins = require(script.Parent:WaitForChild("UiSkins") :: ModuleScript)

local DecorBadge = {}

local BADGE_NAME = "CustomersBadge"

local function reducedMotion(): boolean
	local ok, value = pcall(function()
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

local function addCorner(target: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = target
end

-- opts (CM2-SHOPAPPEAL-b): bottomPx puts the badge's bottom at that Y offset of the cell (no scale), height
-- replaces the badge height; no opts = the decor shop grid's place and height.
function DecorBadge.attach(cell: Frame, id: string, opts: { bottomPx: number?, height: number? }?): Frame?
	local pct = DecorAppeal.customerPercent(id)
	if pct <= 0 then
		return nil
	end
	local text = UiKit.localizedFormat("decorCustomersBadge", pct)
	local existing = cell:FindFirstChild(BADGE_NAME)
	if existing ~= nil and existing:IsA("Frame") then
		local label = existing:FindFirstChild("Text")
		if label ~= nil and label:IsA("TextLabel") then
			label.Text = text
		end
		return existing
	end

	local B = UiTheme.DecorBadge
	local z = cell.ZIndex

	local badge = Instance.new("Frame")
	badge.Name = BADGE_NAME
	badge.BackgroundTransparency = 1
	badge.AnchorPoint = Vector2.new(0, 1)
	local bottomPx = if opts ~= nil then opts.bottomPx else nil
	local height = if opts ~= nil and opts.height ~= nil then opts.height else B.height
	badge.Position = if bottomPx ~= nil
		then UDim2.fromOffset(B.inset, bottomPx)
		else UDim2.new(0, B.inset, UiTheme.DecorShopGrid.pictureShare, -B.bottomGap)
	badge.Size = UDim2.new(1, -2 * B.inset, 0, height)
	badge.ZIndex = z + 3
	local pulse = Instance.new("UIScale")
	pulse.Name = "Pulse"
	pulse.Parent = badge

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.new(1, 2 * B.glowPad, 1, 2 * B.glowPad)
	glow.BackgroundColor3 = UiKit.Colors.TabGold
	glow.BackgroundTransparency = B.glowTransparency
	glow.BorderSizePixel = 0
	glow.ZIndex = z + 3
	addCorner(glow)
	glow.Parent = badge

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundColor3 = UiKit.Colors.TabGold
	plate.BorderSizePixel = 0
	plate.ZIndex = z + 4
	addCorner(plate)
	local outline = Instance.new("UIStroke")
	outline.Name = "Outline"
	outline.Color = UiKit.Colors.PlaqueStroke
	outline.Thickness = B.outline
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outline.Parent = plate
	local shade = Instance.new("UIGradient")
	shade.Name = "Shade"
	shade.Rotation = 90
	shade.Color = ColorSequence.new(UiKit.Colors.TabGold, UiKit.Colors.Primary)
	shade.Parent = plate
	plate.Parent = badge
	local function applySkin()
		UiKit.skin(plate, UiTheme.decorBadgeSkin(UiSkins.content(B.artKey) ~= nil))
	end
	applySkin()
	UiSkins.onReady(applySkin, plate)

	local label = UiKit.label(badge, "Text", text, UiTheme.TextSize.Chip)
	label.Size = UDim2.fromScale(1, 1)
	label.TextColor3 = UiKit.Colors.Snow
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextScaled = true
	label.ZIndex = z + 5
	local sizeLimit = Instance.new("UITextSizeConstraint")
	sizeLimit.MaxTextSize = B.maxText
	sizeLimit.MinTextSize = B.minText
	sizeLimit.Parent = label
	local textStroke = Instance.new("UIStroke")
	textStroke.Name = "TextStroke"
	textStroke.Color = UiKit.Colors.PlaqueStroke
	textStroke.Thickness = B.textStroke
	-- CM2-POLISH A2 (F5): a text outline, so the kit's outline check treats it as one.
	textStroke:SetAttribute("KitTextOutline", true)
	textStroke.Parent = label
	UiKit.setIcon(label, "team", "left")

	badge.Parent = cell

	if not reducedMotion() then
		local tween = TweenService:Create(
			pulse,
			TweenInfo.new(B.pulseTime, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = B.pulseScale }
		)
		tween:Play()
		badge.Destroying:Once(function()
			tween:Cancel()
		end)
	end
	return badge
end

return DecorBadge
