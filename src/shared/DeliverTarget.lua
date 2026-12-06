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

-- Amendment 2: the store of the labels' original looks. A plain table: a weak key (a TextLabel proxy
-- nothing else holds) could be collected while the label lives, and the dimmed look became "original".
function DeliverTarget.newOriginals(): { [any]: any }
	return {}
end

-- Amendment 2: empties `store`, calling `restore(key, original)` for every entry; returns the count.
function DeliverTarget.restoreAll(store: { [any]: any }, restore: (any, any) -> ()): number
	local keys = {}
	for key in pairs(store) do
		table.insert(keys, key)
	end
	for _, key in ipairs(keys) do
		local original = store[key]
		store[key] = nil
		restore(key, original)
	end
	return #keys
end

-- Amendment 3: a UiKit-skinned label shows its text in the child KitText (the label's own text
-- transparency is held at 1), so the visible value is read from KitText when it exists.
local function kitText(label: any): any
	local kit = label:FindFirstChild("KitText")
	if kit ~= nil and kit:IsA("TextLabel") then
		return kit
	end
	return nil
end

-- Amendment 3: the visible text transparency of a world label.
function DeliverTarget.textTransparency(label: any): number
	local kit = kitText(label)
	if kit ~= nil then
		return kit.TextTransparency
	end
	return label.TextTransparency
end

-- Amendment 3: writes the label (UiKit's mirror syncs its wanted value), then KitText if present.
function DeliverTarget.setTextTransparency(label: any, value: number)
	label.TextTransparency = value
	local kit = kitText(label)
	if kit ~= nil then
		kit.TextTransparency = value
	end
end

return DeliverTarget
