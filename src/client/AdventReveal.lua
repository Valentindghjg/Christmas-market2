--!strict
-- Centre-screen reveal when an Advent door opens (CM2-ADVREVEAL, docs/plans/CM2-ADVREVEAL.md): a small
-- card pops in, the main amount counts up from 0, further parts of the reward appear as chips, the red
-- "Limited" tag marks calendar-only decor, and the card closes by itself or on tap. Display only: the
-- amounts come from the server's Advent.Open response. Every tween has a task.delay that writes the end
-- state, so a frozen window still ends right. PROVISIONAL design. With `UiTheme.AdventReveal.kidStyle` on
-- (the default) `show` runs the kid reveal instead (`showKid`: one big picture, one big word, sparkles and
-- confetti, an "x2" badge for Cash Rush); off restores the card above.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventCalendar = require(Shared:WaitForChild("AdventCalendar"))
local DecorShop = require(Shared:WaitForChild("DecorShop")) -- CM2-POLISH-2
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiSkins = require(script.Parent:WaitForChild("UiSkins") :: ModuleScript)
local Effects = require(script.Parent:WaitForChild("Effects") :: ModuleScript)
local DecorPicture = require(script.Parent:WaitForChild("DecorPicture") :: ModuleScript)
local GameConfig = require(Shared:WaitForChild("GameConfig"))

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
	badge: TextLabel, -- CM2-ADVREVEAL (kid): the "x2" badge on the symbol
	wordPop: UIScale, -- the word's thump
	fx: Frame, -- sparkles and confetti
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
local currentKind = ""
local activeTweens: { Tween } = {}
local rng = Random.new()

-- CM2-ADVREVEAL (kid): the icon of the last fallback, per kind of view.
local KID_FALLBACK_ICON: { [string]: string } =
	{ cash = "cash", reputation = "reputation", boost = "cash", decor = "decor", special = "decor" }
-- CM2-ADVREVEAL (kid): the plain icon art tried when the picture itself is missing.
local KID_FALLBACK_ART: { [string]: string } = {
	cash = "art_icon_cash",
	boost = "art_icon_cash",
	reputation = "art_icon_reputation",
	decor = "art_icon_decor_shop",
	special = "art_icon_decor_shop",
}
local KID_COIN_SOUND: { [string]: boolean } = { cash = true, special = true, boost = true }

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

local function addImage(parent: GuiObject, content: string)
	local image = Instance.new("ImageLabel")
	image.Name = "Art"
	image.BackgroundTransparency = 1
	image.BorderSizePixel = 0
	image.Size = UDim2.fromScale(1, 1)
	image.Image = content
	image.ScaleType = Enum.ScaleType.Fit
	image.Parent = parent
end

-- CM2-ADVREVEAL (kid): the picture of a kid view inside `parent` (the reveal card and the calendar footer
-- row). Returns what was used: the art key, "decor" (the decor picture) or "icon" (the tinted icon).
function AdventReveal.fillPicture(parent: GuiObject, view: UiTheme.AdventKidView): string
	if view.picture == "decor" then
		if view.decorId ~= nil and DecorPicture.fill(parent, view.decorId) then
			return "decor"
		end
	else
		local content = UiSkins.content(view.picture)
		if content ~= nil then
			addImage(parent, content)
			return view.picture
		end
	end
	local fallbackArt = KID_FALLBACK_ART[view.kind] or "art_icon_cash"
	local content = UiSkins.content(fallbackArt)
	if content ~= nil then
		addImage(parent, content)
		return fallbackArt
	end
	local fallback = UiKit.label(parent, "Art", "", UiTheme.TextSize.Small)
	fallback.Size = UDim2.fromScale(1, 1)
	UiKit.setIcon(fallback, KID_FALLBACK_ICON[view.kind] or "cash", "top")
	return "icon"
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
	if CONFIG.kidStyle then
		local width = if compact then CONFIG.kidCompactWidth else CONFIG.kidWidth
		local height = if compact then CONFIG.kidCompactHeight else CONFIG.kidHeight
		local symbolSize = if compact then CONFIG.kidCompactSymbolSize else CONFIG.kidSymbolSize
		local shineSize = if compact then CONFIG.kidCompactShineSize else CONFIG.kidShineSize
		local wordSize = if compact then CONFIG.kidCompactWordTextSize else CONFIG.kidWordTextSize
		local badgeSize = if compact then CONFIG.kidCompactBadgeTextSize else CONFIG.kidBadgeTextSize
		p.card.Size =
			UDim2.fromOffset(math.min(width, m.width - 2 * m.margin), math.min(height, m.height - 2 * m.margin))
		p.symbol.Size = UDim2.fromOffset(symbolSize, symbolSize)
		p.symbol.Position = UDim2.new(0.5, 0, 0, PAD)
		p.shine.Size = UDim2.fromOffset(shineSize, shineSize)
		p.shine.Position = UDim2.new(0.5, 0, 0, PAD + symbolSize / 2)
		local wordTop = PAD + symbolSize + 4
		p.amount.AnchorPoint = Vector2.new(0.5, 0) -- the thump scales around the word's centre
		p.amount.Position = UDim2.new(0.5, 0, 0, wordTop)
		p.amount.Size = UDim2.new(1, -2 * PAD, 0, wordSize + 6)
		p.tag.Position = UDim2.new(0.5, 0, 0, wordTop + wordSize + 8)
		p.extras.Size = UDim2.new(1, -2 * PAD, 0, CONFIG.kidChipSize + TAG_HEIGHT)
		p.badge.TextSize = badgeSize
		p.badge.Position = UDim2.new(0.5, symbolSize / 2, 0, PAD + symbolSize)
		return
	end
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

	-- CM2-ADVREVEAL (kid): the "x2" badge, the word's thump scale and the sparkle/confetti layer.
	local wordPop = Instance.new("UIScale")
	wordPop.Name = "WordPop"
	wordPop.Parent = amount

	local badge = UiKit.label(card, "Badge", localized("adventKidX2"), CONFIG.kidBadgeTextSize)
	badge.FontFace = UiTheme.fontFace(UiTheme.Heading.role)
	badge.TextColor3 = UiKit.Colors.Cream
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = UiKit.Colors.Red
	badge.TextXAlignment = Enum.TextXAlignment.Center
	badge.TextTruncate = Enum.TextTruncate.None
	badge.AnchorPoint = Vector2.new(1, 1)
	badge.Size = UDim2.fromOffset(0, 0)
	badge.AutomaticSize = Enum.AutomaticSize.XY
	badge.ZIndex = 5
	badge.Active = false
	badge.Visible = false
	local badgeCorner = Instance.new("UICorner")
	badgeCorner.CornerRadius = UDim.new(0, 10)
	badgeCorner.Parent = badge
	local badgePadding = Instance.new("UIPadding")
	badgePadding.PaddingTop = UDim.new(0, 6)
	badgePadding.PaddingBottom = UDim.new(0, 6)
	badgePadding.PaddingLeft = UDim.new(0, 6)
	badgePadding.PaddingRight = UDim.new(0, 6)
	badgePadding.Parent = badge

	local fx = Instance.new("Frame")
	fx.Name = "Fx"
	fx.BackgroundTransparency = 1
	fx.BorderSizePixel = 0
	fx.Size = UDim2.fromScale(1, 1)
	fx.ClipsDescendants = false
	fx.ZIndex = 4
	fx.Active = false
	fx.Interactable = false
	fx.Parent = card

	local made: Parts = {
		card = card,
		pop = pop,
		shine = shine,
		gradient = gradient,
		symbol = symbol,
		amount = amount,
		tag = tag,
		extras = extras,
		badge = badge,
		wordPop = wordPop,
		fx = fx,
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
	for _, running in ipairs(activeTweens) do
		running:Cancel()
	end
	table.clear(activeTweens)
	currentKind = ""
	local p = parts
	if p == nil then
		return
	end
	p.card.Visible = false
	clearChildren(p.symbol)
	clearChildren(p.extras)
	clearChildren(p.fx)
	p.gradient.Rotation = 0
	p.tag.Visible = false
	p.extras.Visible = false
	p.badge.Visible = false
	p.pop.Scale = 1
	p.wordPop.Scale = 1
end

-- One chip of an extra: its picture and, for numbers, the same text key with the final amount; decor
-- shows its picture with the "Limited" pill below. `pictureSize` and `textSize` differ in the kid reveal.
local function addChip(p: Parts, item: Item, pictureSize: number, textSize: number)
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
	picture.Size = UDim2.fromOffset(pictureSize, pictureSize)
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
	local label = UiKit.label(chip, "Text", amountText(item, item.amount or 0), textSize)
	label.Size = UDim2.fromOffset(0, pictureSize)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.ZIndex = 3
	label.LayoutOrder = 2
end

local function track(tween: Tween): Tween
	table.insert(activeTweens, tween)
	return tween
end

local function kidWordText(view: UiTheme.AdventKidView, value: number): string
	-- CM2-POLISH-2: a decor door names its decor.
	if view.kind == "decor" and view.decorId ~= nil then
		return localizedFormat("adventKidDecorNamed", localized(DecorShop.nameKey(view.decorId)))
	end
	local key, args = UiTheme.adventKidWord(view, value)
	return localizedFormat(key, table.unpack(args))
end

-- A sparkle or confetti piece in the Fx layer (never takes a tap).
local function fxPiece(p: Parts, name: string, size: Vector2): Frame
	local names = UiTheme.FirstSaleBurst.confettiColorNames
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(size.X, size.Y)
	frame.BackgroundColor3 = UiKit.Colors[names[rng:NextInteger(1, #names)]]
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.Interactable = false
	frame.ZIndex = 4
	frame.Parent = p.fx
	return frame
end

local function spawnSparkle(p: Parts, centreY: number)
	local sizeRange = CONFIG.kidSparkleSize
	local side = rng:NextInteger(sizeRange[1], sizeRange[2])
	local sparkle = fxPiece(p, "Sparkle", Vector2.new(side, side))
	sparkle.Rotation = 45
	sparkle.Position = UDim2.new(0.5, 0, 0, centreY)
	local angle = rng:NextNumber(0, 2 * math.pi)
	local spread = CONFIG.kidSparkleSpread
	local distance = rng:NextNumber(spread[1], spread[2])
	local fly = track(
		TweenService:Create(
			sparkle,
			TweenInfo.new(CONFIG.kidSparkleSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				Position = UDim2.new(0.5, math.cos(angle) * distance, 0, centreY + math.sin(angle) * distance),
				BackgroundTransparency = 1,
			}
		)
	)
	fly.Completed:Once(function()
		sparkle:Destroy()
	end)
	fly:Play()
end

local function spawnConfetti(p: Parts)
	local sizeRange = CONFIG.kidConfettiSize
	local confetti = fxPiece(
		p,
		"Confetti",
		Vector2.new(rng:NextInteger(sizeRange[1], sizeRange[2]), rng:NextInteger(sizeRange[1], sizeRange[2]))
	)
	local x = rng:NextNumber()
	confetti.Position = UDim2.fromScale(x, 0)
	local spin = if rng:NextInteger(0, 1) == 0 then -360 else 360
	local fall = track(
		TweenService:Create(
			confetti,
			TweenInfo.new(CONFIG.kidConfettiSeconds, Enum.EasingStyle.Linear),
			{ Position = UDim2.fromScale(x, 1), Rotation = spin }
		)
	)
	fall.Completed:Once(function()
		confetti:Destroy()
	end)
	fall:Play()
end

-- CM2-ADVREVEAL (kid reveal): one big picture, one big word, a light burst; the legacy card is `show` below.
local function showKid(items: { Item })
	local view = UiTheme.adventKidView(items)
	if view == nil then
		return
	end
	local p = ensure()
	AdventReveal.close()
	token += 1
	local my = token
	currentKind = view.kind

	AdventReveal.fillPicture(p.symbol, view)
	local wordSize = if compact then CONFIG.kidCompactWordTextSize else CONFIG.kidWordTextSize
	p.amount.TextSize = wordSize
	-- CM2-POLISH-2: a named decor scales down to fit (WordFit caps it at the word size); other kinds keep their size.
	local named = view.kind == "decor" and view.decorId ~= nil
	p.amount.TextScaled = named
	local fit = p.amount:FindFirstChild("WordFit") :: UITextSizeConstraint?
	if named then
		if fit == nil then
			local created = Instance.new("UITextSizeConstraint")
			created.Name = "WordFit"
			created.Parent = p.amount
			fit = created
		end
		local constraint = fit :: UITextSizeConstraint
		constraint.MaxTextSize = wordSize
		constraint.MinTextSize = 14
	elseif fit ~= nil then
		fit:Destroy()
	end
	local amount = view.amount or 0
	local rolls = view.kind == "cash" or view.kind == "reputation"
	local rollTime = if rolls then CONFIG.kidRollSeconds else 0
	p.amount.Text = kidWordText(view, if rolls then 0 else amount)
	p.badge.Visible = view.kind == "boost"
	if view.kind == "decor" or view.kind == "special" then
		p.tag.Visible = AdventCalendar.isLimitedDecor(view.decorId)
	end

	-- Pop-in (the bounce) and the soft rotating shine.
	p.card.Visible = true
	p.pop.Scale = CONFIG.kidPopFrom
	track(
		TweenService:Create(
			p.pop,
			TweenInfo.new(CONFIG.kidPopSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		)
	):Play()
	task.delay(CONFIG.kidPopSeconds + GUARD_SECONDS, function()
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

	-- Light burst: sparkles from the symbol, confetti from the card top.
	local symbolSize = if compact then CONFIG.kidCompactSymbolSize else CONFIG.kidSymbolSize
	for _ = 1, CONFIG.kidSparkles do
		spawnSparkle(p, PAD + symbolSize / 2)
	end
	for _ = 1, CONFIG.kidConfetti do
		spawnConfetti(p)
	end
	task.delay(math.max(CONFIG.kidSparkleSeconds, CONFIG.kidConfettiSeconds) + GUARD_SECONDS, function()
		if token == my then
			clearChildren(p.fx)
		end
	end)

	-- The thump of the word and the sound, once the word is final.
	local function thump()
		p.wordPop.Scale = CONFIG.kidThumpScale
		track(
			TweenService:Create(
				p.wordPop,
				TweenInfo.new(CONFIG.kidThumpSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			)
		):Play()
		task.delay(CONFIG.kidThumpSeconds + GUARD_SECONDS, function()
			if token == my then
				p.wordPop.Scale = 1
			end
		end)
		Effects.play(if KID_COIN_SOUND[view.kind] then "Cash" else "Notice")
	end

	task.delay(CONFIG.kidPopSeconds, function()
		if token ~= my then
			return
		end
		if not rolls then
			thump()
			return
		end
		-- Count-up of the amount.
		local started = os.clock()
		local function finish()
			local connection = rollConnection
			if connection ~= nil then
				connection:Disconnect()
				rollConnection = nil
			end
			p.amount.Text = kidWordText(view, amount)
			thump()
		end
		rollConnection = RunService.RenderStepped:Connect(function()
			if token ~= my then
				return
			end
			local elapsed = os.clock() - started
			if elapsed >= CONFIG.kidRollSeconds then
				finish()
				return
			end
			p.amount.Text = kidWordText(view, UiTheme.rolledValue(0, amount, elapsed / CONFIG.kidRollSeconds))
		end)
		task.delay(CONFIG.kidRollSeconds + GUARD_SECONDS, function()
			if token == my and rollConnection ~= nil then
				finish()
			end
		end)
	end)

	-- The other parts of the reward.
	if #view.chips > 0 then
		task.delay(CONFIG.kidPopSeconds + rollTime, function()
			if token ~= my then
				return
			end
			for _, item in ipairs(view.chips) do
				addChip(p, item, CONFIG.kidChipSize, CONFIG.kidChipTextSize)
			end
			p.extras.Visible = true
		end)
	end

	-- Closes by itself.
	task.delay(CONFIG.kidPopSeconds + rollTime + CONFIG.extrasSeconds + CONFIG.holdSeconds, function()
		if token == my then
			AdventReveal.close()
		end
	end)
end

function AdventReveal.show(data: any)
	local items = UiTheme.adventRevealItems(data)
	if #items == 0 then
		return
	end
	if CONFIG.kidStyle then
		showKid(items)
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
				addChip(p, items[index], CONFIG.chipSize, UiTheme.TextSize.Body)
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
		return {
			visible = false,
			text = "",
			tag = false,
			extras = 0,
			scale = 1,
			rolling = false,
			kind = "",
			badge = false,
			fx = 0,
			kidStyle = CONFIG.kidStyle,
		}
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
		kind = currentKind,
		badge = p.badge.Visible,
		fx = #p.fx:GetChildren(),
		kidStyle = CONFIG.kidStyle,
	}
end

-- Studio hook "advreveal <state|demo|democash|close|1..24>" (for the playtest); a door number shows that
-- door's reward as the reveal.
UiKit.setStudioAction("advreveal", function(arg: string)
	local door = tonumber(arg)
	if door ~= nil and door >= 1 and door <= GameConfig.Advent.LastDay and door == math.floor(door) then
		AdventReveal.show(AdventCalendar.rewardFor(door))
	elseif arg == "demo" then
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
