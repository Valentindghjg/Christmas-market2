--!strict
-- Centre-screen reveal when an Advent door opens (CM2-ADVREVEAL, docs/plans/CM2-ADVREVEAL.md): a small
-- card pops in, the main amount counts up from 0, further parts of the reward appear as chips, the red
-- "Limited" tag marks calendar-only decor, and the card closes by itself or on tap. Display only: the
-- amounts come from the server's Advent.Open response. Every tween has a task.delay that writes the end
-- state, so a frozen window still ends right. PROVISIONAL design.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventCalendar = require(Shared:WaitForChild("AdventCalendar"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiSkins = require(script.Parent:WaitForChild("UiSkins") :: ModuleScript)
local Effects = require(script.Parent:WaitForChild("Effects") :: ModuleScript)
local DecorPicture = require(script.Parent:WaitForChild("DecorPicture") :: ModuleScript)

local CONFIG = UiTheme.AdventReveal
local PAD = 12
local GUARD_SECONDS = 0.05
local TAG_HEIGHT = 20
local DECOR_AMOUNT_SHARE = 0.55 -- decor names are longer than numbers

local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat

local AdventReveal = {}

type Item = { kind: string, amount: number?, id: string? }
type Parts = {
	card: TextButton,
	pop: UIScale,
	shine: GuiObject,
	gradient: UIGradient,
	symbol: Frame,
	amount: TextLabel,
	tag: TextLabel,
	extras: Frame,
}

local ART_PIECE: { [string]: string } = {
	cash = "art_icon_cash",
	reputation = "art_icon_reputation",
	boost = "art_boost_cash",
}
local REVEAL_PIECE: { [string]: string } = { -- CM2-DECOPICS: the owner's symbols, first choice
	cash = "art_reveal_cash",
	reputation = "art_reveal_reputation",
	boost = "art_reveal_boost",
}
local FALLBACK_ICON: { [string]: string } =
	{ cash = "cash", reputation = "reputation", boost = "clock", decor = "decor" }
local TEXT_KEY: { [string]: string } = {
	cash = "adventRevealCash",
	reputation = "adventRevealRep",
	boost = "adventRevealBoost",
}

local parts: Parts? = nil
local token = 0
local rollConnection: RBXScriptConnection? = nil
local shineTween: Tween? = nil
local compact = false

-- The text of a numeric item at `value` (the same key for the main amount and the chips).
local function amountText(item: Item, value: number): string
	if item.kind == "cash" then
		return localizedFormat(TEXT_KEY.cash, UiTheme.formatMoney(value))
	end
	return localizedFormat(TEXT_KEY[item.kind], value)
end

local function mainTextSize(item: Item?): number
	local size = if compact then CONFIG.compactAmountTextSize else CONFIG.amountTextSize
	if item ~= nil and item.kind == "decor" then
		return math.floor(size * DECOR_AMOUNT_SHARE)
	end
	return size
end

-- The picture of an item inside `parent`: the decor model, the skin art, or the tinted icon as fallback.
local function fillArt(parent: GuiObject, item: Item)
	local piece = ART_PIECE[item.kind]
	if item.kind == "decor" then
		if DecorPicture.fill(parent, item.id or "") then
			return
		end
		piece = "art_icon_decor_shop"
	end
	local content = UiSkins.content(REVEAL_PIECE[item.kind] or "")
	if content == nil then
		content = UiSkins.content(piece)
	end
	if content ~= nil then
		local image = Instance.new("ImageLabel")
		image.Name = "Art"
		image.BackgroundTransparency = 1
		image.BorderSizePixel = 0
		image.Size = UDim2.fromScale(1, 1)
		image.Image = content
		image.ScaleType = Enum.ScaleType.Fit
		image.Parent = parent
		return
	end
	local fallback = UiKit.label(parent, "Art", "", UiTheme.TextSize.Small)
	fallback.Size = UDim2.fromScale(1, 1)
	UiKit.setIcon(fallback, FALLBACK_ICON[item.kind], "top")
end

-- The red "Limited" pill (the look of the decor crate's tag).
local function limitedPill(parent: Instance, name: string): TextLabel
	local tag = UiKit.label(parent, name, localized("decorLimited"), UiTheme.TextSize.Small)
	tag.BackgroundTransparency = 0
	tag.BackgroundColor3 = UiKit.Colors.Red
	tag.TextColor3 = UiKit.Colors.Cream
	tag.TextXAlignment = Enum.TextXAlignment.Center
	tag.Size = UDim2.fromOffset(0, TAG_HEIGHT)
	tag.AutomaticSize = Enum.AutomaticSize.X
	local badge = UiSkins.content("art_badge_limited")
	if badge ~= nil then
		-- CM2-DECOPICS: the owner's pill is the background (the image replaces the flat red).
		tag.BackgroundTransparency = 1
		local image = Instance.new("ImageLabel")
		image.Name = "PillArt"
		image.BackgroundTransparency = 1
		image.BorderSizePixel = 0
		image.Size = UDim2.fromScale(1, 1)
		image.Image = badge
		image.ScaleType = Enum.ScaleType.Stretch
		image.ZIndex = tag.ZIndex
		image.Parent = tag
	else
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = tag
	end
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.Parent = tag
	return tag
end

local function applyLayout(p: Parts, m: UiTheme.Metrics)
	compact = m.compact
	local width = if compact then CONFIG.compactWidth else CONFIG.width
	local height = if compact then CONFIG.compactHeight else CONFIG.height
	local symbolSize = if compact then CONFIG.compactSymbolSize else CONFIG.symbolSize
	local shineSize = if compact then CONFIG.compactShineSize else CONFIG.shineSize
	local amountSize = if compact then CONFIG.compactAmountTextSize else CONFIG.amountTextSize
	p.card.Size = UDim2.fromOffset(math.min(width, m.width - 2 * m.margin), math.min(height, m.height - 2 * m.margin))
	p.symbol.Size = UDim2.fromOffset(symbolSize, symbolSize)
	p.symbol.Position = UDim2.new(0.5, 0, 0, PAD)
	p.shine.Size = UDim2.fromOffset(shineSize, shineSize)
	p.shine.Position = UDim2.new(0.5, 0, 0, PAD + symbolSize / 2)
	local amountTop = PAD + symbolSize + 4
	p.amount.Position = UDim2.fromOffset(PAD, amountTop)
	p.amount.Size = UDim2.new(1, -2 * PAD, 0, amountSize + 6)
	p.tag.Position = UDim2.new(0.5, 0, 0, amountTop + amountSize + 8)
	p.extras.Size = UDim2.new(1, -2 * PAD, 0, CONFIG.chipSize + TAG_HEIGHT)
end

local function build(): Parts
	local gui = UiKit.screenGui("AdventRevealUI", CONFIG.displayOrder)

	local card = UiKit.hitArea(gui, "RevealCard")
	card.BackgroundTransparency = 0
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(CONFIG.width, CONFIG.height)
	card.Visible = false
	card.BackgroundColor3 = UiKit.Colors.Cream
	UiKit.card(card)
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = card

	-- CM2-DECOPICS: the owner's soft light burst (an ImageLabel) when uploaded, else the gradient disc.
	local shineArt = UiSkins.content("art_reveal_shine")
	local shine: GuiObject
	local gradient = Instance.new("UIGradient")
	if shineArt ~= nil then
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Image = shineArt
		image.ScaleType = Enum.ScaleType.Fit
		shine = image
	else
		local disc = Instance.new("Frame")
		disc.BackgroundColor3 = Color3.fromRGB(CONFIG.shineRgb[1], CONFIG.shineRgb[2], CONFIG.shineRgb[3])
		shine = disc
		local shineCorner = Instance.new("UICorner")
		shineCorner.CornerRadius = UDim.new(1, 0)
		shineCorner.Parent = shine
		gradient.Transparency = NumberSequence.new(0.2, 1)
	end
	shine.Name = "Shine"
	shine.AnchorPoint = Vector2.new(0.5, 0.5)
	shine.BorderSizePixel = 0
	shine.ZIndex = 1
	shine.Active = false
	shine.Parent = card
	gradient.Parent = shine

	local symbol = Instance.new("Frame")
	symbol.Name = "Symbol"
	symbol.AnchorPoint = Vector2.new(0.5, 0)
	symbol.BackgroundTransparency = 1
	symbol.BorderSizePixel = 0
	symbol.ZIndex = 2
	symbol.Active = false
	symbol.Parent = card

	local amount = UiKit.label(card, "Amount", "", CONFIG.amountTextSize)
	amount.FontFace = UiTheme.fontFace(UiTheme.Heading.role)
	amount.TextXAlignment = Enum.TextXAlignment.Center
	amount.ZIndex = 3

	local tag = limitedPill(card, "Tag")
	tag.AnchorPoint = Vector2.new(0.5, 0)
	tag.ZIndex = 3
	tag.Visible = false

	local extras = Instance.new("Frame")
	extras.Name = "Extras"
	extras.AnchorPoint = Vector2.new(0.5, 1)
	extras.Position = UDim2.new(0.5, 0, 1, -PAD)
	extras.BackgroundTransparency = 1
	extras.BorderSizePixel = 0
	extras.ZIndex = 3
	extras.Visible = false
	extras.Parent = card
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	layout.Padding = UDim.new(0, 12)
	layout.Parent = extras

	local made: Parts = {
		card = card,
		pop = pop,
		shine = shine,
		gradient = gradient,
		symbol = symbol,
		amount = amount,
		tag = tag,
		extras = extras,
	}
	UiKit.onLayout(gui, function(m)
		applyLayout(made, m)
	end)
	UiKit.onActivated(card, function()
		AdventReveal.close()
	end)
	return made
end

local function ensure(): Parts
	local current = parts
	if current ~= nil then
		return current
	end
	local made = build()
	parts = made
	return made
end

local function clearChildren(container: Instance)
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

function AdventReveal.close()
	token += 1
	local connection = rollConnection
	if connection ~= nil then
		connection:Disconnect()
		rollConnection = nil
	end
	local tween = shineTween
	if tween ~= nil then
		tween:Cancel()
		shineTween = nil
	end
	local p = parts
	if p == nil then
		return
	end
	p.card.Visible = false
	clearChildren(p.symbol)
	clearChildren(p.extras)
	p.gradient.Rotation = 0
	p.tag.Visible = false
	p.extras.Visible = false
	p.pop.Scale = 1
end

-- One chip of an extra: its picture and, for numbers, the same text key with the final amount; decor
-- shows its picture with the "Limited" pill below.
local function addChip(p: Parts, item: Item)
	local chip = Instance.new("Frame")
	chip.Name = "Chip"
	chip.BackgroundTransparency = 1
	chip.BorderSizePixel = 0
	chip.AutomaticSize = Enum.AutomaticSize.XY
	chip.ZIndex = 3
	chip.Parent = p.extras
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = chip
	local picture = Instance.new("Frame")
	picture.Name = "Picture"
	picture.BackgroundTransparency = 1
	picture.BorderSizePixel = 0
	picture.Size = UDim2.fromOffset(CONFIG.chipSize, CONFIG.chipSize)
	picture.ZIndex = 3
	picture.LayoutOrder = 1
	picture.Parent = chip
	fillArt(picture, item)
	if item.kind == "decor" then
		layout.FillDirection = Enum.FillDirection.Vertical
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		if AdventCalendar.isLimitedDecor(item.id) then
			local pill = limitedPill(chip, "Tag")
			pill.ZIndex = 4
			pill.LayoutOrder = 2
		end
		return
	end
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	local label = UiKit.label(chip, "Text", amountText(item, item.amount or 0), UiTheme.TextSize.Body)
	label.Size = UDim2.fromOffset(0, CONFIG.chipSize)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.ZIndex = 3
	label.LayoutOrder = 2
end

function AdventReveal.show(data: any)
	local items = UiTheme.adventRevealItems(data)
	if #items == 0 then
		return
	end
	local p = ensure()
	AdventReveal.close()
	token += 1
	local my = token
	local main = items[1]

	-- Main symbol and amount.
	fillArt(p.symbol, main)
	p.amount.TextSize = mainTextSize(main)
	local rollTime = 0
	if main.kind == "decor" then
		p.amount.Text = localized("decorName" .. (main.id or ""))
		p.tag.Visible = AdventCalendar.isLimitedDecor(main.id)
	else
		rollTime = CONFIG.rollSeconds
		p.amount.Text = amountText(main, 0)
	end

	-- Pop-in and the soft rotating shine.
	p.card.Visible = true
	p.pop.Scale = CONFIG.popFrom
	TweenService
		:Create(p.pop, TweenInfo.new(CONFIG.popSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	task.delay(CONFIG.popSeconds + GUARD_SECONDS, function()
		if token == my then
			p.pop.Scale = 1
		end
	end)
	p.gradient.Rotation = 0
	local shine = TweenService:Create(
		p.gradient,
		TweenInfo.new(CONFIG.shineTurnSeconds, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
		{ Rotation = 360 }
	)
	shineTween = shine
	shine:Play()

	-- Count-up of a numeric main item.
	if rollTime > 0 then
		local amount = main.amount or 0
		local started = os.clock()
		local function finish()
			local connection = rollConnection
			if connection ~= nil then
				connection:Disconnect()
				rollConnection = nil
			end
			p.amount.Text = amountText(main, amount)
		end
		rollConnection = RunService.RenderStepped:Connect(function()
			if token ~= my then
				return
			end
			local elapsed = os.clock() - started
			if elapsed >= CONFIG.rollSeconds then
				finish()
				if main.kind == "cash" then
					Effects.play("Cash")
				end
				return
			end
			p.amount.Text = amountText(main, UiTheme.rolledValue(0, amount, elapsed / CONFIG.rollSeconds))
		end)
		task.delay(CONFIG.rollSeconds + GUARD_SECONDS, function()
			if token == my and rollConnection ~= nil then
				finish()
			end
		end)
	end

	-- The other parts of the reward.
	if #items > 1 then
		task.delay(CONFIG.popSeconds + rollTime, function()
			if token ~= my then
				return
			end
			for index = 2, #items do
				addChip(p, items[index])
			end
			p.extras.Visible = true
		end)
	end

	-- Closes by itself.
	task.delay(CONFIG.popSeconds + rollTime + CONFIG.extrasSeconds + CONFIG.holdSeconds, function()
		if token == my then
			AdventReveal.close()
		end
	end)
end

function AdventReveal.state(): { [string]: any }
	local p = parts
	if p == nil then
		return { visible = false, text = "", tag = false, extras = 0, scale = 1, rolling = false }
	end
	local chips = 0
	for _, child in ipairs(p.extras:GetChildren()) do
		if child.Name == "Chip" then
			chips += 1
		end
	end
	return {
		visible = p.card.Visible,
		text = p.amount.Text,
		tag = p.tag.Visible,
		extras = chips,
		scale = p.pop.Scale,
		rolling = rollConnection ~= nil,
	}
end

-- Studio hook "advreveal <state|demo|democash|close>" (for the playtest).
UiKit.setStudioAction("advreveal", function(arg: string)
	if arg == "demo" then
		AdventReveal.show({ cash = 3000, reputation = 250, decor = "AdventStarLantern" })
	elseif arg == "democash" then
		AdventReveal.show({ cash = 500 })
	elseif arg == "close" then
		AdventReveal.close()
	end
	local result = AdventReveal.state()
	result.ok = true
	return result
end)

return AdventReveal
