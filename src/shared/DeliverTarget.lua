--!strict
-- CM2-HOTFIX1-A (docs/plans/CM2-HOTFIX1-A.md): pure helpers of the target-car marker that shows
-- while the player carries a customer's tree. Display only; the server checks every load.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))

local DeliverTarget = {}

-- The order number of a carried tree's attribute: a positive integer, else nil.
function DeliverTarget.orderOf(value: unknown): number?
	if type(value) ~= "number" or value ~= value or value == math.huge or value <= 0 then
		return nil
	end
	if value ~= math.floor(value) then
		return nil
	end
	return value
end

-- The glow's FillTransparency at time t (seconds).
function DeliverTarget.pulse(t: number): number
	return 0.55 + 0.25 * math.sin(2 * math.pi * UiTheme.Deliver.pulseHz * t)
end

-- The arrow's extra lift in studs at time t (seconds).
function DeliverTarget.bounce(t: number): number
	return UiTheme.Deliver.bounceStuds * math.sin(2 * math.pi * UiTheme.Deliver.pulseHz * t)
end

-- Amendment 1: px width of the target label for `text` at `textSize`; at least the scaled base
-- width `baseW`, at most labelMaxW (the text then shrinks).
function DeliverTarget.labelWidth(text: string, textSize: number, baseW: number): number
	local c = UiTheme.Deliver
	local chars = utf8.len(text) or #text
	return math.clamp(
		math.ceil(chars * textSize * c.charW) + 2 * c.labelPad,
		math.floor(baseW * c.labelScale + 0.5),
		c.labelMaxW
	)
end

return DeliverTarget
