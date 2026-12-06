--!strict
-- CM2-BOOSTHUD (docs/plans/CM2-BOOSTHUD.md): one chip per timed boost under the HUD pills (icon, name, live
-- countdown) while the server's attribute says seconds are left on the active save. Display only: the chips
-- read server state, are not buttons and send nothing. Passes never get a chip.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoostHud = require(Shared:WaitForChild("BoostHud"))
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
local UiAssets = require(Shared:WaitForChild("UiAssets"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiSkins = require(script.Parent:WaitForChild("UiSkins") :: ModuleScript)

local COUNTDOWN_STEP = 0.25

type Chip = {
	entry: BoostHud.Timed,
	frame: Frame,
	badge: Frame?,
	badgeSize: number,
	art: ImageLabel?,
	name: TextLabel,
	timer: TextLabel,
	nameSize: UITextSizeConstraint,
	timerSize: UITextSizeConstraint,
	left: any,
	at: number,
	text: string,
}

local BoostChips = {}

local player = Players.LocalPlayer
local chips: { Chip } = {}
local metrics: UiTheme.Metrics? = nil
local visibleFn: () -> boolean = function(): boolean
	return false
end
local countChanged: () -> () = function() end
local shownCount = 0
local mounted = false

local function textLabel(parent: Frame, name: string, text: string): (TextLabel, UITextSizeConstraint)
	local label = UiKit.label(parent, name, text, UiTheme.BoostChip.maxText)
	label.BackgroundTransparency = 1
	label.TextColor3 = UiKit.Colors.DarkText
	label.TextScaled = true
	label.Active = false
	label.Selectable = false
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.Name = "ChipSize"
	constraint.MaxTextSize = UiTheme.BoostChip.maxText
	constraint.MinTextSize = UiTheme.BoostChip.minText
	constraint.Parent = label
	return label, constraint
end

-- The owner's art over the icon badge once it is ready (as ShopPanel's product pictures).
local function paintArt(chip: Chip)
	local content = UiSkins.content(chip.entry.art)
	if content == nil or chip.frame.Parent == nil then
		return
	end
	local existing = chip.art
	local image: ImageLabel
	if existing ~= nil then
		image = existing
	else
		image = Instance.new("ImageLabel")
		image.Name = "Art"
		image.BackgroundTransparency = 1
		image.BorderSizePixel = 0
		image.ScaleType = Enum.ScaleType.Fit
		image.Active = false
		image.Selectable = false
		local badge = chip.badge
		if badge ~= nil then
			image.Position = badge.Position
			image.Size = badge.Size
			image.ZIndex = badge.ZIndex -- above the card skin, like the badge
		end
		image.Parent = chip.frame
		chip.art = image
	end
	image.Image = content
	image.ImageColor3 = UiKit.Colors.ArtTint
	local badge = chip.badge
	if badge ~= nil then
		badge.Visible = false
	end
end

-- The icon badge at `side` px; rebuilt when the size changes (the badge's icon is sized once).
local function ensureBadge(chip: Chip, side: number)
	if chip.badge ~= nil and chip.badgeSize == side then
		return
	end
	local old = chip.badge
	if old ~= nil then
		old:Destroy()
	end
	local badge = UiKit.iconBadge(chip.frame, chip.entry.icon, side, "Gold")
	badge.Visible = chip.art == nil
	chip.badge = badge
	chip.badgeSize = side
end

local function secondsOf(chip: Chip): number
	return BoostHud.shownSeconds(chip.left, os.clock() - chip.at, ShopConfig.BoostTickSeconds)
end

local function updateTimer(chip: Chip)
	local text = BoostHud.formatLeft(secondsOf(chip))
	if text ~= chip.text then
		chip.text = text
		chip.timer.Text = text
	end
end

local function place(item: GuiObject, placed: UiTheme.Box)
	item.Position = UDim2.fromOffset(placed.x, placed.y)
	item.Size = UDim2.fromOffset(placed.w, placed.h)
end

-- Shows the chips with seconds left while the HUD allows them, stacked in Timed order; returns whether the
-- number of shown chips changed.
local function apply(): boolean
	local wanted: { Chip } = {}
	local m = metrics
	if m ~= nil and visibleFn() then
		for _, chip in ipairs(chips) do
			if secondsOf(chip) > 0 then
				table.insert(wanted, chip)
			end
		end
	end
	local boxes = if m ~= nil and #wanted > 0 then UiTheme.boostChipLayout(m, #wanted) else {}
	local shown: { [Chip]: boolean } = {}
	local count = 0
	for index, chip in ipairs(wanted) do
		local placed = boxes[index]
		if placed ~= nil and m ~= nil then
			place(chip.frame, placed.frame)
			ensureBadge(chip, placed.icon.w)
			local badge = chip.badge
			if badge ~= nil then
				place(badge, placed.icon)
			end
			local art = chip.art
			if art ~= nil then
				place(art, placed.icon)
			end
			place(chip.name, placed.name)
			place(chip.timer, placed.timer)
			local c = UiTheme.BoostChip
			local maxText = if m.compact then c.compactMaxText else c.maxText
			chip.nameSize.MaxTextSize = maxText
			chip.timerSize.MaxTextSize = maxText
			updateTimer(chip)
			shown[chip] = true
			count += 1
		end
	end
	for _, chip in ipairs(chips) do
		chip.frame.Visible = shown[chip] == true
	end
	local changed = count ~= shownCount
	shownCount = count
	return changed
end

local function applyAndNotify()
	if apply() then
		countChanged()
	end
end

-- Builds the chips under `gui`. `isVisible` says whether the HUD allows them; `onCountChanged` runs when the
-- number of shown chips changes outside `refresh`.
function BoostChips.mount(gui: ScreenGui, isVisible: () -> boolean, onCountChanged: () -> ())
	if mounted then
		return
	end
	mounted = true
	visibleFn = isVisible
	countChanged = onCountChanged
	for _, entry in ipairs(BoostHud.Timed) do
		local frame = Instance.new("Frame")
		frame.Name = "BoostChip_" .. entry.key
		frame.BackgroundColor3 = UiKit.Colors.Row
		frame.BorderSizePixel = 0
		frame.Active = false
		frame.Selectable = false
		frame.Visible = false
		frame.Parent = gui
		UiKit.card(frame)
		local name, nameSize = textLabel(frame, "Name", UiKit.localized(entry.nameKey))
		name.TextXAlignment = Enum.TextXAlignment.Left
		local timer, timerSize = textLabel(frame, "Timer", BoostHud.formatLeft(0))
		timer.AutoLocalize = false
		timer.TextXAlignment = Enum.TextXAlignment.Right
		local chip: Chip = {
			entry = entry,
			frame = frame,
			badge = nil,
			badgeSize = 0,
			art = nil,
			name = name,
			timer = timer,
			nameSize = nameSize,
			timerSize = timerSize,
			left = player:GetAttribute(entry.attribute),
			at = os.clock(),
			text = BoostHud.formatLeft(0),
		}
		table.insert(chips, chip)
		ensureBadge(chip, UiTheme.BoostChip.height - 2 * UiTheme.BoostChip.pad)
		if UiAssets.Pieces[entry.art] ~= nil then
			paintArt(chip)
			UiSkins.onReady(function()
				paintArt(chip)
			end, frame)
		end
		player:GetAttributeChangedSignal(entry.attribute):Connect(function()
			chip.left = player:GetAttribute(entry.attribute)
			chip.at = os.clock()
			updateTimer(chip)
			applyAndNotify()
		end)
	end
	-- One countdown loop for the script's lifetime; the text changes only when the string does.
	task.spawn(function()
		while true do
			task.wait(COUNTDOWN_STEP)
			for _, chip in ipairs(chips) do
				updateTimer(chip)
			end
			applyAndNotify()
		end
	end)
end

-- Places the chips for the screen metrics `m` (the visibility follows in `refresh`).
function BoostChips.layout(m: UiTheme.Metrics)
	metrics = m
	apply()
end

-- Applies the visibility now; the caller reads `count` afterwards.
function BoostChips.refresh()
	apply()
end

-- The number of chips shown.
function BoostChips.count(): number
	return shownCount
end

return BoostChips
