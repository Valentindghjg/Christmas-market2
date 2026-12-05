--!strict
-- The "+X% customers" badge on a decor card (CM2-DECORECON-a, docs/plans/CM2-DECORECON-a.md).
-- Display only: the share comes from the shared config (DecorAppeal.customerPercent); the server
-- keeps prices and the real appeal. Sits at the bottom of the picture, below the Limited pill
-- (Amendment 1), inside the cell, so the layout never shifts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DecorAppeal = require(Shared:WaitForChild("DecorAppeal"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)

local DecorBadge = {}

local BADGE_NAME = "CustomersBadge"

function DecorBadge.attach(cell: Frame, id: string): TextLabel?
	local pct = DecorAppeal.customerPercent(id)
	if pct <= 0 then
		return nil
	end
	local text = UiKit.localizedFormat("decorCustomersBadge", pct)
	local existing = cell:FindFirstChild(BADGE_NAME)
	if existing ~= nil and existing:IsA("TextLabel") then
		existing.Text = text
		return existing
	end

	local label = UiKit.label(cell, BADGE_NAME, text, UiTheme.TextSize.Chip)
	label.AnchorPoint = Vector2.new(0, 1)
	label.Position = UDim2.new(0, 6, UiTheme.DecorShopGrid.pictureShare, -4)
	label.Size = UDim2.new(1, -12, 0, 26)
	label.BackgroundTransparency = 0
	label.BackgroundColor3 = UiKit.Colors.Valid
	label.TextColor3 = UiKit.Colors.Snow
	label.TextScaled = true
	label.ZIndex = cell.ZIndex + 3
	local sizeLimit = Instance.new("UITextSizeConstraint")
	sizeLimit.MaxTextSize = 16
	sizeLimit.MinTextSize = 10
	sizeLimit.Parent = label
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
	UiKit.setIcon(label, "team", "left")
	return label
end

return DecorBadge
