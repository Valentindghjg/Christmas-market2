--!strict
-- Shared UI kit (CM2-40): locale, element factories, ScreenGui settings, the request envelope,
-- the left button rail, the modal coordinator and the layout binding for dialogs. Every client
-- script requires this module, so its state (rail, modals) is shared by all of them.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Localization = require(Shared:WaitForChild("Localization"))
local ModalCoordinator = require(Shared:WaitForChild("ModalCoordinator"))
local UiAssets = require(Shared:WaitForChild("UiAssets"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiSkins = require(script.Parent:WaitForChild("UiSkins"))

local UiKit = {}

UiSkins.start()

export type DialogParts = {
	frame: Frame,
	list: GuiObject?,
	footer: Frame?,
	leftItems: { GuiObject }?,
	rightHeader: GuiObject?,
}

-- Locale rule (CM2-43): English-only launch; the language comes from Localization.LaunchLanguage,
-- never from the Roblox locale, so a German client still reads English (auto-translation does the rest).
local locale = Localization.LaunchLanguage

function UiKit.localized(key: string): string
	return Localization.get(locale, key)
end

function UiKit.localizedFormat(key: string, ...: any): string
	return Localization.format(locale, key, ...)
end

local colors: { [string]: Color3 } = {}
for name, rgb in pairs(UiTheme.Colors) do
	colors[name] = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end
UiKit.Colors = colors

-- Factories ---------------------------------------------------------------------------------

-- Safe-area aware ScreenGui: AbsoluteSize is the usable area on every device.
function UiKit.screenGui(name: string, displayOrder: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.DisplayOrder = displayOrder
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
	gui.ClipToDeviceSafeArea = true
	gui.Parent = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")
	return gui
end

function UiKit.corner(parent: Instance, radius: number): UICorner
	local value = Instance.new("UICorner")
	value.CornerRadius = UDim.new(0, radius)
	value.Parent = parent
	return value
end

function UiKit.padding(parent: Instance, px: number): UIPadding
	local value = Instance.new("UIPadding")
	value.PaddingTop = UDim.new(0, px)
	value.PaddingBottom = UDim.new(0, px)
	value.PaddingLeft = UDim.new(0, px)
	value.PaddingRight = UDim.new(0, px)
	value.Parent = parent
	return value
end

-- CM2-UICLIP: ClipInset UIPadding on a clipping container (the right side also holds the scroll bar).
function UiKit.clipInset(container: GuiObject): UIPadding
	local existing = container:FindFirstChild("ClipInset")
	local value: UIPadding
	if existing and existing:IsA("UIPadding") then
		value = existing
	else
		value = Instance.new("UIPadding")
		value.Name = "ClipInset"
		value.Parent = container
	end
	local thickness = if container:IsA("ScrollingFrame") then container.ScrollBarThickness else 0
	local sides = UiTheme.clipPadding(thickness)
	value.PaddingLeft = UDim.new(0, sides.left)
	value.PaddingRight = UDim.new(0, sides.right)
	value.PaddingTop = UDim.new(0, sides.top)
	value.PaddingBottom = UDim.new(0, sides.bottom)
	return value
end

-- Grows the container by ClipInset on every side, then pads it back: the content box stays put.
-- Call right after every Position/Size assignment, never twice without one.
function UiKit.clipOutward(container: GuiObject): UIPadding
	local inset = UiTheme.ClipInset
	local position, size = container.Position, container.Size
	container.Position =
		UDim2.new(position.X.Scale, position.X.Offset - inset, position.Y.Scale, position.Y.Offset - inset)
	container.Size = UDim2.new(size.X.Scale, size.X.Offset + 2 * inset, size.Y.Scale, size.Y.Offset + 2 * inset)
	return UiKit.clipInset(container)
end

local function clipSides(frame: GuiObject): (number, number, number, number)
	local padding = frame:FindFirstChild("ClipInset")
	if padding and padding:IsA("UIPadding") then
		return padding.PaddingLeft.Offset,
			padding.PaddingRight.Offset,
			padding.PaddingTop.Offset,
			padding.PaddingBottom.Offset
	end
	return 0, 0, 0, 0
end

-- CanvasSize for a list whose content is contentHeight px tall, plus the ClipInset top and bottom.
function UiKit.setCanvasHeight(frame: ScrollingFrame, contentHeight: number)
	local _, _, top, bottom = clipSides(frame)
	frame.CanvasSize = UDim2.fromOffset(0, contentHeight + top + bottom)
end

-- Width of the content box: AbsoluteSize.X without the ClipInset left and right padding.
function UiKit.contentWidth(frame: GuiObject): number
	local left, right = clipSides(frame)
	return frame.AbsoluteSize.X - left - right
end

-- Style kit (CM2-UI1) -------------------------------------------------------------------------

-- One running tween per instance and key: a new tween replaces the old one.
local running: { [Instance]: { [string]: Tween } } = setmetatable({}, { __mode = "k" }) :: any

local function play(instance: Instance, key: string, info: TweenInfo, goal: { [string]: any }): Tween
	local perInstance = running[instance]
	if not perInstance then
		perInstance = {}
		running[instance] = perInstance
	end
	local previous = perInstance[key]
	if previous then
		previous:Cancel()
	end
	local tween = TweenService:Create(instance, info, goal)
	perInstance[key] = tween
	tween:Play()
	return tween
end

local function tweenInfo(time: number, style: string, direction: string): TweenInfo
	return TweenInfo.new(time, Enum.EasingStyle[style], Enum.EasingDirection[direction])
end

local function applyProps(instance: Instance, props: { [string]: any })
	local loose = instance :: any
	for key, value in pairs(props) do
		if key == "CornerRadius" then
			loose.CornerRadius = UDim.new(0, value)
		elseif key == "ApplyStrokeMode" then
			loose.ApplyStrokeMode = Enum.ApplyStrokeMode[value]
		elseif key == "Color" then
			loose.Color = colors[value]
		elseif key == "Top" then
			-- UIGradient tints text: a grey multiplier, white at the top.
			local top = value
			local bottom = props.Bottom or 1
			loose.Color = ColorSequence.new(Color3.new(top, top, top), Color3.new(bottom, bottom, bottom))
		elseif key ~= "Bottom" then
			loose[key] = value
		end
	end
end

-- Adds the kit decorations to target; reuses a child of the same class and name, and destroys an
-- unnamed UICorner first.
function UiKit.decorate(target: GuiObject, kind: UiStyle.Kind)
	for _, child in ipairs(target:GetChildren()) do
		if child:IsA("UICorner") and child.Name == "UICorner" then
			child:Destroy()
		end
	end
	for _, spec in ipairs(UiStyle.decorations(kind)) do
		local existing = target:FindFirstChild(spec.name)
		local instance: Instance
		if existing and existing.ClassName == spec.className then
			instance = existing
		else
			instance = Instance.new(spec.className)
			instance.Name = spec.name
		end
		applyProps(instance, spec.props)
		instance.Parent = target
	end
end

-- Buttons whose Activated handlers the Studio hook can call (weak keys).
local handlers: { [GuiButton]: { (...any) -> () } } = setmetatable({}, { __mode = "k" }) :: any
-- Hover state per button, so a release returns to hover or idle.
local hovering: { [GuiButton]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function ensureClickSound(): Sound
	local existing = SoundService:FindFirstChild("UiClick")
	if existing and existing:IsA("Sound") then
		return existing
	end
	local sound = Instance.new("Sound")
	sound.Name = "UiClick"
	sound.SoundId = UiTheme.ClickSound.id
	sound.Volume = UiTheme.ClickSound.volume
	sound.Parent = SoundService
	return sound
end
local clickSound = ensureClickSound()

-- CM2-VIBE4a: the fill a hovered or pressed button swaps from (weak keys); restored on idle and release.
local hoverBase: { [GuiButton]: Color3 } = setmetatable({}, { __mode = "k" }) :: any
-- CM2-VIBE4c: also Header, Valid, SandHover and Cream, so the skin rules know those fills.
local HOVER_FILLS = {
	"Primary",
	"Sand",
	"Selected",
	"Red",
	"Disabled",
	"Panel",
	"Row",
	"Gold",
	"Header",
	"Valid",
	"SandHover",
	"Cream",
}

local function fillName(color: Color3): string?
	for _, name in ipairs(HOVER_FILLS) do
		if colors[name] == color then
			return name
		end
	end
	return nil
end

-- The hover colour of a base fill, or nil when the fill has none.
local function hoverColor(base: Color3): Color3?
	local name = fillName(base)
	local hoverName = if name then UiStyle.hoverFill(name) else nil
	return if hoverName then colors[hoverName] else nil
end

-- CM2-VIBE4c skin kit -------------------------------------------------------------------------
-- A skin is a 9-slice ImageLabel "Skin" inside the control plus, for text controls, a text proxy
-- "KitText" that draws the text above it. Both exist only while the piece is ready (UiSkins);
-- otherwise the control keeps its flat code look.
local skinTheme = UiTheme.Skin
local TEXT_PROPS = {
	"Text",
	"TextColor3",
	"FontFace",
	"TextSize",
	"TextScaled",
	"TextWrapped",
	"TextXAlignment",
	"TextYAlignment",
	"TextTruncate",
	"RichText",
}

type SkinRecord = {
	piece: string?,
	tint: Color3?,
	outline: boolean?,
	waiting: boolean,
	applied: boolean,
	skinConnections: { RBXScriptConnection },
	proxyConnections: { RBXScriptConnection },
	updateProxy: (() -> ())?,
	updateSlice: (() -> ())?,
}

local skins: { [GuiObject]: SkinRecord } = setmetatable({}, { __mode = "k" }) :: any
-- Pressed state per button and the px its text sits lower while pressed (weak keys).
local pressed: { [GuiButton]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local textShift: { [GuiObject]: number } = setmetatable({}, { __mode = "k" }) :: any
-- The TextTransparency a caller asked for on a target whose own text is held at 1 behind its KitText proxy.
local wantedText: { [GuiObject]: number } = setmetatable({}, { __mode = "k" }) :: any

local function disconnectAll(list: { RBXScriptConnection })
	for _, connection in ipairs(list) do
		connection:Disconnect()
	end
	table.clear(list)
end

-- Sizes child to cover target's whole box including its first UIPadding (children sit inside the padding),
-- grown by outset px on every side; extra() gives the px to trim at the bottom and to shift down.
-- Re-runs when a padding changes. Returns the update function.
local function cover(
	target: GuiObject,
	child: GuiObject,
	outset: number,
	connections: { RBXScriptConnection },
	extra: (() -> (number, number))?
): () -> ()
	local watched: { [Instance]: boolean } = {}
	local function update()
		local padL, padR, padT, padB = 0, 0, 0, 0
		local padding = target:FindFirstChildWhichIsA("UIPadding")
		if padding then
			padL, padR = padding.PaddingLeft.Offset, padding.PaddingRight.Offset
			padT, padB = padding.PaddingTop.Offset, padding.PaddingBottom.Offset
		end
		local trim, shift = 0, 0
		if extra then
			trim, shift = extra()
		end
		child.Position = UDim2.fromOffset(-padL - outset, -padT - outset + shift)
		child.Size = UDim2.new(1, padL + padR + 2 * outset, 1, padT + padB + 2 * outset - trim)
	end
	local function watch(padding: UIPadding)
		if watched[padding] then
			return
		end
		watched[padding] = true
		for _, property in ipairs({ "PaddingLeft", "PaddingRight", "PaddingTop", "PaddingBottom" }) do
			table.insert(connections, padding:GetPropertyChangedSignal(property):Connect(update))
		end
	end
	for _, existing in ipairs(target:GetChildren()) do
		if existing:IsA("UIPadding") then
			watch(existing)
		end
	end
	table.insert(
		connections,
		target.ChildAdded:Connect(function(added: Instance)
			if added:IsA("UIPadding") then
				watch(added)
				update()
			end
		end)
	)
	update()
	return update
end

-- The Colors name of a target's fill (its un-hovered base while hovered), or nil for an unknown fill.
local function skinFillName(target: GuiObject): string?
	return fillName((hoverBase :: any)[target] or target.BackgroundColor3)
end

local function sliceScale(target: GuiObject, info: UiAssets.Piece): number
	local scale = skinTheme.sliceScale
	if target:GetAttribute("KitCompact") == true then
		scale *= skinTheme.compactDecor
	end
	local slice = info.slice
	if slice then
		-- Small targets never squash the fixed corners: the scale shrinks until they fit.
		local fixedW = slice[1] + info.size[1] * UiAssets.Scale - slice[3]
		local fixedH = slice[2] + info.size[2] * UiAssets.Scale - slice[4]
		local width, height = target.AbsoluteSize.X, target.AbsoluteSize.Y
		if fixedW > 0 and width > 0 then
			scale = math.min(scale, width / fixedW)
		end
		if fixedH > 0 and height > 0 then
			scale = math.min(scale, height / fixedH)
		end
	end
	return scale
end

local function removeProxy(target: GuiObject, record: SkinRecord)
	disconnectAll(record.proxyConnections)
	record.updateProxy = nil
	local proxy = target:FindFirstChild("KitText")
	if proxy then
		proxy:Destroy()
	end
end

-- A disabled skin shows Muted text at full strength (the disabled image carries the state, not a dimmed fill).
local function proxyTextColor(target: TextLabel | TextButton, record: SkinRecord): Color3
	return if record.piece == "btn_disabled" then colors.Muted else target.TextColor3
end

local function proxyTransparency(target: GuiObject, record: SkinRecord): number
	local wanted = wantedText[target] or 0
	if record.piece == "btn_disabled" and wanted < 1 then
		return 0
	end
	return wanted
end

local function ensureProxy(target: TextLabel | TextButton, record: SkinRecord, outlined: boolean)
	local found = target:FindFirstChild("KitText")
	local proxy: TextLabel
	if found and found:IsA("TextLabel") and record.updateProxy then
		proxy = found
	else
		removeProxy(target, record)
		proxy = Instance.new("TextLabel")
		proxy.Name = "KitText"
		proxy.BackgroundTransparency = 1
		proxy.BorderSizePixel = 0
		proxy.Active = false
		proxy.Interactable = false
		proxy.ZIndex = skinTheme.z.text
		proxy.AutoLocalize = target.AutoLocalize
		local loose = proxy :: any
		local source = target :: any
		for _, property in ipairs(TEXT_PROPS) do
			loose[property] = if property == "TextColor3" then proxyTextColor(target, record) else source[property]
			table.insert(
				record.proxyConnections,
				target:GetPropertyChangedSignal(property):Connect(function()
					loose[property] = if property == "TextColor3"
						then proxyTextColor(target, record)
						else source[property]
				end)
			)
		end
		-- A caller that sets the target's TextTransparency (a dimmed disabled button) must not bring the target's
		-- own text back over the proxy: the value moves to the proxy and the target stays at 1.
		if target.TextTransparency < 1 or wantedText[target] == nil then
			wantedText[target] = target.TextTransparency
		end
		proxy.TextTransparency = proxyTransparency(target, record)
		table.insert(
			record.proxyConnections,
			target:GetPropertyChangedSignal("TextTransparency"):Connect(function()
				if target.TextTransparency >= 1 then
					return
				end
				wantedText[target] = target.TextTransparency
				proxy.TextTransparency = proxyTransparency(target, record)
				target.TextTransparency = 1
			end)
		)
		table.insert(
			record.proxyConnections,
			target:GetPropertyChangedSignal("AutoLocalize"):Connect(function()
				proxy.AutoLocalize = target.AutoLocalize
			end)
		)
		local function cloneConstraint(child: Instance)
			if child:IsA("UITextSizeConstraint") then
				local old = proxy:FindFirstChildWhichIsA("UITextSizeConstraint")
				if old then
					old:Destroy()
				end
				child:Clone().Parent = proxy
			end
		end
		for _, child in ipairs(target:GetChildren()) do
			cloneConstraint(child)
		end
		table.insert(record.proxyConnections, target.ChildAdded:Connect(cloneConstraint))
		record.updateProxy = cover(target, proxy, 0, record.proxyConnections, function()
			return UiStyle.pieceLip(record.piece or ""), textShift[target] or 0
		end)
		proxy.Parent = target
	end
	target.TextTransparency = 1
	proxy.TextColor3 = proxyTextColor(target, record)
	if target:IsA("TextButton") then
		proxy.TextTransparency = proxyTransparency(target, record)
	end
	local stroke = proxy:FindFirstChild("TextOutline")
	if outlined then
		if not (stroke and stroke:IsA("UIStroke")) then
			stroke = Instance.new("UIStroke")
			stroke.Name = "TextOutline"
			stroke.Parent = proxy
		end
		local value = stroke :: UIStroke
		value.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		value.Color = colors.TextStroke
		value.Thickness = skinTheme.textOutline
		value:SetAttribute("KitTextOutline", true)
	elseif stroke then
		stroke:Destroy()
	end
	if record.updateProxy then
		record.updateProxy()
	end
end

-- flat true: the code look (outline and shade on); false: the skin shows instead.
local function setFlatLook(target: GuiObject, flat: boolean)
	local stroke = target:FindFirstChild("Outline")
	if stroke and stroke:IsA("UIStroke") then
		stroke.Transparency = if flat then UiTheme.Style.StrokeTransparency else 1
	end
	local shade = target:FindFirstChild("Shade")
	if shade and shade:IsA("UIGradient") then
		shade.Enabled = flat
	end
end

local function removeSkin(target: GuiObject, record: SkinRecord)
	if not record.applied then
		return
	end
	record.applied = false
	disconnectAll(record.skinConnections)
	record.updateSlice = nil
	removeProxy(target, record)
	local skin = target:FindFirstChild("Skin")
	if skin then
		skin:Destroy()
	end
	local original = target:GetAttribute("KitBgT")
	if type(original) == "number" then
		target.BackgroundTransparency = original
		target:SetAttribute("KitBgT", nil)
	end
	setFlatLook(target, true)
	if target:IsA("TextLabel") or target:IsA("TextButton") then
		target.TextTransparency = wantedText[target] or 0
		wantedText[target] = nil
	end
end

local function applySkin(target: GuiObject, record: SkinRecord)
	local piece = record.piece
	local content = if piece then UiSkins.content(piece) else nil
	local info = if piece then UiAssets.Pieces[piece] else nil
	if not (piece and content and info) then
		removeSkin(target, record)
		return
	end
	local found = target:FindFirstChild("Skin")
	local skin: ImageLabel
	if found and found:IsA("ImageLabel") and record.updateSlice then
		skin = found
	else
		disconnectAll(record.skinConnections)
		if found then
			found:Destroy()
		end
		skin = Instance.new("ImageLabel")
		skin.Name = "Skin"
		skin.BackgroundTransparency = 1
		skin.BorderSizePixel = 0
		skin.Active = false
		skin.Interactable = false
		skin.ZIndex = skinTheme.z.skin
		skin.Parent = target
		cover(target, skin, 0, record.skinConnections, nil)
		local function updateSlice()
			local current = if record.piece then UiAssets.Pieces[record.piece] else nil
			if current then
				skin.SliceScale = sliceScale(target, current)
			end
		end
		record.updateSlice = updateSlice
		table.insert(record.skinConnections, target:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateSlice))
		table.insert(record.skinConnections, target:GetAttributeChangedSignal("KitCompact"):Connect(updateSlice))
	end
	skin.Image = content
	local slice = info.slice
	if slice then
		skin.ScaleType = Enum.ScaleType.Slice
		skin.SliceCenter = Rect.new(slice[1], slice[2], slice[3], slice[4])
	else
		skin.ScaleType = Enum.ScaleType.Stretch
	end
	local hoverTint = skinTheme.hoverTint
	local hoverColor3 = Color3.fromRGB(hoverTint[1], hoverTint[2], hoverTint[3])
	local hovered = (hovering :: any)[target] == true and (pressed :: any)[target] ~= true
	skin.ImageColor3 = record.tint or (if hovered then hoverColor3 else colors.Snow)
	if record.updateSlice then
		record.updateSlice()
	end

	record.applied = true
	if target:GetAttribute("KitBgT") == nil then
		target:SetAttribute("KitBgT", target.BackgroundTransparency)
	end
	target.BackgroundTransparency = 1
	setFlatLook(target, false)
	if target:IsA("TextLabel") or target:IsA("TextButton") then
		local outlined = record.outline
		if outlined == nil then
			local name = skinFillName(target)
			outlined = name ~= nil and UiStyle.outlined(name) and piece ~= "btn_disabled"
		end
		ensureProxy(target, record, outlined == true)
	end
end

local function skinWith(target: GuiObject, piece: string?, tint: Color3?, outline: boolean?)
	local record = skins[target]
	if not record then
		if piece == nil then
			return
		end
		record = {
			piece = nil,
			tint = nil,
			outline = nil,
			waiting = false,
			applied = false,
			skinConnections = {},
			proxyConnections = {},
		}
		skins[target] = record
	end
	local value = record :: SkinRecord
	value.piece = piece
	value.tint = tint
	value.outline = outline
	applySkin(target, value)
	if piece and not UiSkins.ready(piece) and not value.waiting then
		value.waiting = true
		UiSkins.onReady(function()
			value.waiting = false
			if target.Parent ~= nil then
				applySkin(target, value)
			end
		end)
	end
end

-- Puts the UiAssets piece on target (nil: flat code look). tint colours white pieces. The skin shows once
-- its image is preloaded; until then, or if it fails, the target keeps its flat look.
function UiKit.skin(target: GuiObject, piece: string?, tint: Color3?)
	skinWith(target, piece, tint, nil)
end

-- The skin of a button follows its fill and state (UiStyle.buttonSkin).
local function refreshButtonSkin(button: GuiButton)
	local isPressed = pressed[button] == true
	local piece = UiStyle.buttonSkin(skinFillName(button), {
		selected = button:GetAttribute("KitSelected") == true,
		disabled = button:GetAttribute("KitDisabled") == true,
		pressed = isPressed,
		kind = button:GetAttribute("KitKind") :: string?,
	})
	textShift[button] = if isPressed then skinTheme.pressShift else 0
	skinWith(button, piece, if piece == "badge_white" then colors.Valid else nil, nil)
end

-- kind "close" or "card" overrides the skin a button takes from its fill (nil: by fill).
function UiKit.setButtonKind(button: GuiButton, kind: string?)
	button:SetAttribute("KitKind", kind)
	refreshButtonSkin(button)
end

local function applyHoverFill(button: GuiButton, state: string)
	if state == "hover" or state == "press" or state == "touchPress" then
		if hoverBase[button] == nil then
			local base = button.BackgroundColor3
			local target = hoverColor(base)
			if target then
				hoverBase[button] = base
				button.BackgroundColor3 = target
			end
		end
	elseif state == "idle" or (state == "release" and hovering[button] ~= true) then
		local base = hoverBase[button]
		if base then
			hoverBase[button] = nil
			if button.BackgroundColor3 == hoverColor(base) then
				button.BackgroundColor3 = base
			end
		end
	end
end

local function applyInteraction(button: GuiButton, state: string)
	local press = button:FindFirstChild("Press")
	if not (press and press:IsA("UIScale")) then
		return
	end
	applyHoverFill(button, state)
	if skins[button] ~= nil then
		-- CM2-VIBE4c: a skinned button shows its pressed image and drops its text while pressed.
		pressed[button] = state == "press" or state == "touchPress"
		refreshButtonSkin(button)
	end
	local spec = UiStyle.interaction(state, hovering[button])
	-- CM2-UICLIP: the unscaled size caps the growing scales so the total growth stays within hoverGrowMax px.
	local current = press.Scale
	local divisor = if current <= 0 then 1 else current
	local width, height = button.AbsoluteSize.X / divisor, button.AbsoluteSize.Y / divisor
	play(
		press,
		"Scale",
		tweenInfo(spec.time, spec.style, spec.direction),
		{ Scale = UiStyle.cappedScale(spec.scale, width, height) }
	)
end

local function isInteractive(button: GuiButton): boolean
	return UiStyle.interactive(button.Active, button:GetAttribute("KitDisabled") == true)
end

local function bindInteraction(button: GuiButton)
	button.InputBegan:Connect(function(input: InputObject)
		if not isInteractive(button) then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			hovering[button] = true
			applyInteraction(button, "hover")
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			applyInteraction(button, "press")
		elseif input.UserInputType == Enum.UserInputType.Touch then
			applyInteraction(button, "touchPress")
		end
	end)
	button.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			hovering[button] = false
			if isInteractive(button) then
				applyInteraction(button, "idle")
			end
		elseif
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			if isInteractive(button) then
				applyInteraction(button, "release")
			end
		end
	end)
end

-- Connects handler to Activated (click sound first) and registers it for the Studio hook.
function UiKit.onActivated(button: GuiButton, handler: (...any) -> ()): RBXScriptConnection
	local list = handlers[button]
	if not list then
		list = {}
		handlers[button] = list
	end
	table.insert(list, handler)
	return button.Activated:Connect(function(...)
		clickSound:Play()
		handler(...)
	end)
end

-- Text colour for a fill: the Colors entry whose value equals color decides (UiStyle.textOn);
-- an unknown colour gets DarkText.
function UiKit.textOn(color: Color3): Color3
	for name, value in pairs(colors) do
		if value == color then
			return colors[UiStyle.textOn(name)]
		end
	end
	return colors.DarkText
end

-- Sets a button's fill and, for text buttons, the matching text colour.
function UiKit.setFill(button: GuiButton, color: Color3)
	hoverBase[button] = nil
	button.BackgroundColor3 = color
	if button:IsA("TextButton") then
		button.TextColor3 = UiKit.textOn(color)
	end
	refreshButtonSkin(button)
end

-- Marks a button disabled (no hover or press motion); with fill, also swaps the fill between fill
-- and Disabled.
function UiKit.setEnabled(button: GuiButton, enabled: boolean, fill: Color3?)
	hoverBase[button] = nil
	pressed[button] = nil
	button:SetAttribute("KitDisabled", if enabled then nil else true)
	if fill then
		UiKit.setFill(button, if enabled then fill else colors.Disabled)
		if not enabled and button:IsA("TextButton") then
			button.TextColor3 = colors.Muted
		end
	end
	if not enabled then
		hovering[button] = false
		local press = button:FindFirstChild("Press")
		if press and press:IsA("UIScale") then
			play(press, "Scale", tweenInfo(0, "Quad", "Out"), { Scale = 1 })
		end
	end
	refreshButtonSkin(button)
end

-- Title band for a window's Title label: flat, DarkText on the window fill with a 1 px Outline rule below.
function UiKit.headerBand(title: TextLabel)
	UiKit.decorate(title, "header")
	title.BackgroundTransparency = 1
	title.TextColor3 = colors.DarkText
	title.FontFace = UiTheme.fontFace("Title")
	if not title:FindFirstChild("HeaderRule") then
		local rule = Instance.new("Frame")
		rule.Name = "HeaderRule"
		rule.AnchorPoint = Vector2.new(0, 1)
		rule.Position = UDim2.fromScale(0, 1)
		rule.Size = UDim2.new(1, 0, 0, 1)
		rule.BackgroundColor3 = colors.Outline
		rule.BorderSizePixel = 0
		rule.Active = false
		rule.Parent = title
	end
	local inset = title:FindFirstChild("HeaderInset")
	if not (inset and inset:IsA("UIPadding")) then
		inset = Instance.new("UIPadding")
		inset.Name = "HeaderInset"
		inset.Parent = title
	end
	local pad = inset :: UIPadding
	pad.PaddingLeft = UDim.new(0, UiTheme.Style.HeaderInset)
	pad.PaddingRight = UDim.new(0, UiTheme.Style.HeaderInset)
end

-- Selected tabs and mode buttons: a thicker Header-green outline.
function UiKit.setSelected(button: GuiButton, selected: boolean)
	button:SetAttribute("KitSelected", if selected then true else nil)
	local stroke = button:FindFirstChild("Outline")
	if stroke and stroke:IsA("UIStroke") then
		stroke.Thickness = if selected then UiTheme.Style.StrokeSelected else UiTheme.Style.StrokeControl
		stroke.Color = if selected then colors.Header else colors.Outline
	end
	refreshButtonSkin(button)
end

function UiKit.setOutlineColor(button: GuiButton, color: Color3)
	local stroke = button:FindFirstChild("Outline")
	if stroke and stroke:IsA("UIStroke") then
		stroke.Color = color
	end
end

function UiKit.card(frame: GuiObject)
	UiKit.decorate(frame, "card")
	UiKit.skin(frame, "card_lip")
end

local CARD_PIECES: { [string]: string } = {
	card = "card_lip",
	cardActive = "card_lip_active",
	cardSand = "card_sand_lip",
	well = "well_sand",
	pill = "pill_lip",
	tint = "badge_white",
}

-- CM2-VIBE4c: the skin of a card or plate. kind "tint" tints the white badge with colors[tint]; a text target
-- then gets Cream outlined text and the tint as its flat fallback fill. kind "none" removes the skin.
function UiKit.setCardKind(frame: GuiObject, kind: string, tint: string?)
	local piece = CARD_PIECES[kind]
	if kind ~= "tint" then
		skinWith(frame, piece, nil, nil)
		return
	end
	local color = if tint then colors[tint] else nil
	if color then
		frame.BackgroundColor3 = color
	end
	if frame:IsA("TextLabel") or frame:IsA("TextButton") then
		frame.TextColor3 = colors.Cream
	end
	skinWith(frame, piece, color, true)
end

-- A drop shadow or dim layer behind a window.
local function backdrop(parent: Instance, name: string, zIndex: number, transparency: number): Frame
	local value = Instance.new("Frame")
	value.Name = name
	value.BackgroundColor3 = colors.Shadow
	value.BackgroundTransparency = transparency
	value.BorderSizePixel = 0
	value.Active = false
	value.ZIndex = zIndex
	value.Visible = false
	value.Parent = parent
	return value
end

-- Window chrome: kit decorations, a shadow (and optionally a dim layer) that follows the frame's
-- Visible, and the open motion. The frame itself hides at once.
function UiKit.window(frame: Frame, options: { dim: boolean? }?)
	UiKit.decorate(frame, "window")
	local open = frame:FindFirstChild("Open") :: UIScale
	local parent = frame.Parent :: Instance
	local style = UiTheme.Style
	local motion = UiTheme.Motion

	local dimmed = options ~= nil and options.dim == true
	if dimmed then
		frame.ZIndex = math.max(frame.ZIndex, 3)
	end
	local shadow = backdrop(parent, frame.Name .. "Shadow", frame.ZIndex - 1, style.ShadowTransparency)
	UiKit.corner(shadow, UiTheme.CornerRadius.Panel)
	local dim: Frame? = nil
	if dimmed then
		local layer = backdrop(parent, frame.Name .. "Dim", frame.ZIndex - 2, style.DimTransparency)
		layer.Size = UDim2.fromScale(1, 1)
		dim = layer
	end

	local function mirror()
		local position = frame.Position
		shadow.AnchorPoint = frame.AnchorPoint
		shadow.Size = frame.Size
		shadow.Position = UDim2.new(
			position.X.Scale,
			position.X.Offset + style.ShadowOffset,
			position.Y.Scale,
			position.Y.Offset + style.ShadowOffset
		)
	end
	mirror()
	frame:GetPropertyChangedSignal("AnchorPoint"):Connect(mirror)
	frame:GetPropertyChangedSignal("Size"):Connect(mirror)
	frame:GetPropertyChangedSignal("Position"):Connect(mirror)

	local layers: { { layer: Frame, shown: number } } = { { layer = shadow, shown = style.ShadowTransparency } }
	if dim then
		table.insert(layers, { layer = dim, shown = style.DimTransparency })
	end

	local function show(animate: boolean)
		for _, item in ipairs(layers) do
			item.layer.Visible = true
			if animate then
				item.layer.BackgroundTransparency = 1
				play(
					item.layer,
					"Fade",
					tweenInfo(motion.openTime, "Quad", "Out"),
					{ BackgroundTransparency = item.shown }
				)
			else
				item.layer.BackgroundTransparency = item.shown
			end
		end
		if animate then
			open.Scale = motion.openScale
			play(open, "Scale", tweenInfo(motion.openTime, "Quad", "Out"), { Scale = 1 })
		else
			open.Scale = 1
		end
	end

	local function hide()
		for _, item in ipairs(layers) do
			local layer = item.layer
			local tween =
				play(layer, "Fade", tweenInfo(motion.closeTime, "Quad", "Out"), { BackgroundTransparency = 1 })
			tween.Completed:Connect(function(status: Enum.PlaybackState)
				if status == Enum.PlaybackState.Completed and not frame.Visible then
					layer.Visible = false
				end
			end)
		end
	end

	if frame.Visible then
		show(false)
	end
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then
			show(true)
		else
			hide()
		end
	end)
	frame.Destroying:Connect(function()
		shadow:Destroy()
		if dim then
			dim:Destroy()
		end
	end)
end

-- Toast: slides in 12 px and fades; the caller owns Visible.
function UiKit.animateToast(toast: TextLabel, box: UiTheme.Box, shown: boolean)
	local motion = UiTheme.Motion
	local info = tweenInfo(motion.toastTime, "Quad", "Out")
	-- CM2-VIBE4c: a skinned toast fades its text proxy and skin image; its own fill and text stay hidden.
	local proxy = toast:FindFirstChild("KitText")
	local skinImage = toast:FindFirstChild("Skin")
	if proxy and proxy:IsA("TextLabel") then
		if shown then
			toast.Position = UDim2.fromOffset(box.x, box.y - motion.toastSlide)
			proxy.TextTransparency = 1
			play(toast, "Toast", info, { Position = UDim2.fromOffset(box.x, box.y) })
		end
		play(proxy, "ToastText", info, { TextTransparency = if shown then 0 else 1 })
		if skinImage and skinImage:IsA("ImageLabel") then
			if shown then
				skinImage.ImageTransparency = 1
			end
			play(skinImage, "ToastSkin", info, { ImageTransparency = if shown then 0 else 1 })
		end
		return
	end
	if shown then
		toast.Position = UDim2.fromOffset(box.x, box.y - motion.toastSlide)
		toast.BackgroundTransparency = 1
		toast.TextTransparency = 1
		play(toast, "Toast", info, {
			Position = UDim2.fromOffset(box.x, box.y),
			BackgroundTransparency = 0,
			TextTransparency = 0,
		})
	else
		play(toast, "Toast", info, { BackgroundTransparency = 1, TextTransparency = 1 })
	end
end

-- Dark outline for text that sits over the world (no current caller; headings have none, CM2-UIFIX).
function UiKit.outlineText(label: TextLabel)
	local stroke = label:FindFirstChild("TitleOutline")
	if not (stroke and stroke:IsA("UIStroke")) then
		stroke = Instance.new("UIStroke")
		stroke.Name = "TitleOutline"
		stroke.Parent = label
	end
	local value = stroke :: UIStroke
	value.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	value.Color = colors.Outline
	value.Thickness = UiTheme.Style.StrokeTitle
end

-- playerText marks save names, usernames, codes and typed text: never auto-translated.
function UiKit.label(parent: Instance, name: string, text: string, textSize: number, playerText: boolean?): TextLabel
	local value = Instance.new("TextLabel")
	value.Name = name
	value.BackgroundTransparency = 1
	value.Text = text
	value.TextColor3 = colors.DarkText
	value.TextSize = textSize
	value.TextXAlignment = Enum.TextXAlignment.Left
	value.TextTruncate = Enum.TextTruncate.AtEnd
	if textSize >= UiTheme.Heading.textSize then
		-- CM2-UIFIX: headings have no stroke (it fills the letters on cream).
		value.FontFace = UiTheme.fontFace(UiTheme.Heading.role)
	else
		value.FontFace = UiTheme.fontFace("Body")
	end
	if playerText == true then
		value.AutoLocalize = false
	end
	value.Parent = parent
	return value
end

function UiKit.button(parent: Instance, name: string, text: string, color: Color3, textSize: number?): TextButton
	local value = Instance.new("TextButton")
	value.Name = name
	value.BackgroundColor3 = color
	value.TextColor3 = UiKit.textOn(color)
	value.FontFace = UiTheme.fontFace("Body")
	value.TextSize = textSize or UiTheme.TextSize.Body
	value.TextWrapped = true
	value.AutoButtonColor = false
	value.Text = text
	value.Parent = parent
	UiKit.decorate(value, "button")
	refreshButtonSkin(value)
	bindInteraction(value)
	return value
end

function UiKit.textBox(parent: Instance, name: string, placeholder: string): TextBox
	local value = Instance.new("TextBox")
	value.Name = name
	value.BackgroundColor3 = colors.Cream
	value.TextColor3 = colors.DarkText
	value.PlaceholderText = placeholder
	value.PlaceholderColor3 = colors.Placeholder
	value.FontFace = UiTheme.fontFace("Light")
	value.TextSize = UiTheme.TextSize.Input
	value.Text = ""
	value.ClearTextOnFocus = false
	value.TextXAlignment = Enum.TextXAlignment.Left
	-- Typed names and codes are player text, never auto-translated.
	value.AutoLocalize = false
	value.Parent = parent
	UiKit.decorate(value, "card")
	local inset = Instance.new("UIPadding")
	inset.PaddingLeft = UDim.new(0, 8)
	inset.PaddingRight = UDim.new(0, 8)
	inset.Parent = value
	return value
end

-- Studio hook (CM2-UI1): the playtester presses buttons and sets interaction states without a
-- mouse. Only in Studio; "press" runs the registered Activated handlers.
local function resolve(path: string): Instance?
	local current: Instance? = (Players.LocalPlayer :: Player):FindFirstChild("PlayerGui")
	for segment in string.gmatch(path, "[^/]+") do
		if not current then
			return nil
		end
		current = current:FindFirstChild(segment)
	end
	return current
end

local function isHidden(instance: Instance): boolean
	local current: Instance? = instance
	while current do
		if current:IsA("GuiObject") and not current.Visible then
			return true
		end
		if current:IsA("ScreenGui") and not current.Enabled then
			return true
		end
		current = current.Parent
	end
	return false
end

-- CM2-UIFIX probe: measures every visible text of the matching ScreenGuis in gui-local px and
-- lists what is cut off, clipped, off screen or outlined. path is a ScreenGui name or "" for all.
local PROBE_MAX_PROBLEMS = 30

local function localBox(item: GuiObject, gui: ScreenGui): UiTheme.Box
	local position = item.AbsolutePosition - gui.AbsolutePosition
	return { x = position.X, y = position.Y, w = item.AbsoluteSize.X, h = item.AbsoluteSize.Y }
end

local function probeName(item: Instance): string
	local names: { string } = {}
	local current: Instance? = item
	while current and current.Parent and not current:IsA("PlayerGui") do
		table.insert(names, 1, current.Name)
		current = current.Parent
	end
	return table.concat(names, "/")
end

local function textFits(item: TextLabel | TextButton): boolean
	if item.TextFits then
		return true
	end
	local width, height = item.AbsoluteSize.X, item.AbsoluteSize.Y
	for _, child in ipairs(item:GetChildren()) do
		if child:IsA("UIPadding") then
			width -= child.PaddingLeft.Offset + child.PaddingRight.Offset
			height -= child.PaddingTop.Offset + child.PaddingBottom.Offset
		end
	end
	return item.TextBounds.X <= width + 1 and item.TextBounds.Y <= height + 1
end

local function probeNumbers(b: UiTheme.Box): string
	return string.format("%d,%d %dx%d", math.round(b.x), math.round(b.y), math.round(b.w), math.round(b.h))
end

-- A grown box fits a scrolling frame when it lies inside the canvas and clear of the bar while it shows.
local function fitsScroll(clipper: ScrollingFrame, outer: UiTheme.Box, grown: UiTheme.Box): boolean
	local bar = if clipper.AbsoluteCanvasSize.Y > clipper.AbsoluteWindowSize.Y then clipper.ScrollBarThickness else 0
	local canvasHeight = math.max(clipper.AbsoluteCanvasSize.Y, clipper.AbsoluteWindowSize.Y)
	return UiTheme.fitsScroll(outer, grown, bar, clipper.CanvasPosition.Y, canvasHeight)
end

local function probeGui(gui: ScreenGui, problems: { string }): (number, number)
	local checked = 0
	local strokeChecked = 0
	local function report(text: string)
		if #problems < PROBE_MAX_PROBLEMS then
			table.insert(problems, text)
		end
	end
	local guiBox: UiTheme.Box = { x = 0, y = 0, w = gui.AbsoluteSize.X, h = gui.AbsoluteSize.Y }
	for _, item in ipairs(gui:GetDescendants()) do
		if
			(item:IsA("TextLabel") or item:IsA("TextButton"))
			and item.Text ~= ""
			and item.TextTransparency < 1
			and item.AbsoluteSize.X > 0
			and item.AbsoluteSize.Y > 0
			and not isHidden(item)
		then
			checked += 1
			local box = localBox(item, gui)
			local name = probeName(item)
			if not textFits(item) then
				report(
					string.format(
						"%s fit text %dx%d box %s",
						name,
						math.round(item.TextBounds.X),
						math.round(item.TextBounds.Y),
						probeNumbers(box)
					)
				)
			end
			local clipper: GuiObject? = nil
			local scrolls = false
			local current = item.Parent
			while current and current ~= gui do
				if current:IsA("ScrollingFrame") then
					scrolls = true
				end
				if
					clipper == nil
					and current:IsA("GuiObject")
					and (current.ClipsDescendants or current:IsA("ScrollingFrame"))
				then
					clipper = current
				end
				current = current.Parent
			end
			if clipper then
				local outer = localBox(clipper, gui)
				if clipper:IsA("ScrollingFrame") then
					-- Only the x extent counts inside a scrolling frame: its content may scroll away vertically.
					outer = { x = outer.x, y = box.y, w = outer.w, h = box.h }
				end
				if not UiTheme.contains(outer, box, 1) then
					report(string.format("%s clip %s in %s", name, probeNumbers(box), probeNumbers(outer)))
				end
			end
			if not scrolls and not UiTheme.contains(guiBox, box, 1) then
				report(string.format("%s screen %s in %s", name, probeNumbers(box), probeNumbers(guiBox)))
			end
			local stroke = item:FindFirstChildWhichIsA("UIStroke")
			if
				stroke
				and stroke.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual
				and stroke.Thickness > 0
				and stroke:GetAttribute("KitTextOutline") ~= true
			then
				report(string.format("%s outline %s thickness %s", name, stroke.Name, tostring(stroke.Thickness)))
			end
		end
	end
	-- CM2-UICLIP kind "stroke": a control grown by its Border stroke and hover growth must lie inside
	-- the nearest clipping ancestor (a scrolling frame keeps its scroll bar free on the right).
	for _, item in ipairs(gui:GetDescendants()) do
		if not (item:IsA("GuiObject") and item.AbsoluteSize.X > 0 and item.AbsoluteSize.Y > 0) or isHidden(item) then
			continue
		end
		local thickness = 0
		for _, child in ipairs(item:GetChildren()) do
			if
				child:IsA("UIStroke")
				and child.Enabled
				and child.ApplyStrokeMode == Enum.ApplyStrokeMode.Border
				and child.Thickness > 0
				and child.Transparency < 1
			then
				thickness = math.max(thickness, child.Thickness)
			end
		end
		local press = item:FindFirstChild("Press")
		local scale = if press and press:IsA("UIScale") then press else nil
		if thickness <= 0 and not scale then
			continue
		end
		local clipper: GuiObject? = nil
		local current = item.Parent
		while current and current ~= gui do
			if current:IsA("GuiObject") and (current.ClipsDescendants or current:IsA("ScrollingFrame")) then
				clipper = current
				break
			end
			current = current.Parent
		end
		if not clipper then
			continue
		end
		strokeChecked += 1
		local divisor = if scale and scale.Scale > 0 then scale.Scale else 1
		local width, height = item.AbsoluteSize.X / divisor, item.AbsoluteSize.Y / divisor
		local grow = thickness
		if item:IsA("GuiButton") and isInteractive(item) then
			grow += UiStyle.hoverGrowth(width, height)
		end
		local origin = item.AbsolutePosition - gui.AbsolutePosition
		local grown: UiTheme.Box =
			{ x = origin.X - grow, y = origin.Y - grow, w = width + 2 * grow, h = height + 2 * grow }
		local outer = localBox(clipper, gui)
		local fits: boolean
		if clipper:IsA("ScrollingFrame") then
			fits = fitsScroll(clipper, outer, grown)
		else
			fits = UiTheme.contains(outer, grown, 0)
		end
		if not fits then
			report(string.format("%s stroke %s in %s", probeName(item), probeNumbers(grown), probeNumbers(outer)))
		end
	end
	return checked, strokeChecked
end

-- A visible rail button grown by its Outline stroke must stay inside the rail frame.
local function probeRail(railGui: ScreenGui, problems: { string }): number?
	local rail = railGui:FindFirstChild("Rail")
	if not (rail and rail:IsA("GuiObject")) then
		return nil
	end
	local railBox = localBox(rail, railGui)
	local left: number? = nil
	for _, railButton in ipairs(rail:GetChildren()) do
		if railButton:IsA("GuiButton") and not isHidden(railButton) then
			local stroke = railButton:FindFirstChild("Outline")
			local thickness = if stroke and stroke:IsA("UIStroke") then stroke.Thickness else 0
			local b = localBox(railButton, railGui)
			left = math.min(left or b.x, b.x)
			local grown = { x = b.x - thickness, y = b.y - thickness, w = b.w + 2 * thickness, h = b.h + 2 * thickness }
			local inside = if rail:IsA("ScrollingFrame")
				then fitsScroll(rail, railBox, grown)
				else UiTheme.contains(railBox, grown, 0)
			if not inside and #problems < PROBE_MAX_PROBLEMS then
				table.insert(
					problems,
					string.format(
						"HudRailUI/Rail/%s railstroke %s in %s",
						railButton.Name,
						probeNumbers(grown),
						probeNumbers(railBox)
					)
				)
			end
		end
	end
	return left
end

local function probe(path: string): { [string]: any }
	local playerGui = (Players.LocalPlayer :: Player):FindFirstChild("PlayerGui")
	if not playerGui then
		return { ok = false, error = "NotFound" }
	end
	local problems: { string } = {}
	local checked = 0
	local strokeChecked = 0
	local railLeft: number? = nil
	for _, gui in ipairs(playerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled and (path == "" or gui.Name == path) then
			local guiChecked, guiStrokes = probeGui(gui, problems)
			checked += guiChecked
			strokeChecked += guiStrokes
			if gui.Name == "HudRailUI" then
				railLeft = probeRail(gui, problems)
			end
		end
	end
	-- Readings for the HUD pair (status line below the chips); independent of the path filter.
	local statusTop: number? = nil
	local chipsBottom: number? = nil
	local market = playerGui:FindFirstChild("ChristmasMarketUI")
	local hud = market and market:FindFirstChild("Hud")
	if market and market:IsA("ScreenGui") and hud then
		local status = hud:FindFirstChild("SaveStatus")
		if status and status:IsA("GuiObject") then
			statusTop = localBox(status, market).y
		end
		for _, name in ipairs({ "CashLabel", "ReputationLabel", "DayLabel", "LotStatusLabel" }) do
			local chip = hud:FindFirstChild(name)
			if chip and chip:IsA("GuiObject") and not isHidden(chip) then
				local b = localBox(chip, market)
				chipsBottom = math.max(chipsBottom or (b.y + b.h), b.y + b.h)
			end
		end
	end
	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.zero
	return {
		ok = true,
		checked = checked,
		strokeChecked = strokeChecked,
		problems = problems,
		railLeft = railLeft,
		statusTop = statusTop,
		chipsBottom = chipsBottom,
		viewport = { math.round(size.X), math.round(size.Y) },
	}
end

local function studioHook(action: string, path: string, state: string?): { [string]: any }
	if action == "probe" then
		return probe(path)
	elseif action == "skins" then
		return UiSkins.report()
	end
	local target = resolve(path)
	if not (target and target:IsA("GuiObject")) then
		return { ok = false, error = "NotFound" }
	end
	if action == "press" then
		if isHidden(target) then
			return { ok = false, error = "Hidden" }
		end
		local list = if target:IsA("GuiButton") then handlers[target] else nil
		if not list or #list == 0 then
			return { ok = false, error = "NoHandler" }
		end
		for _, handler in ipairs(list) do
			pcall(handler)
		end
		return { ok = true, handlers = #list }
	elseif action == "interact" and target:IsA("GuiButton") and type(state) == "string" then
		if not isInteractive(target) then
			return { ok = false, error = "Disabled" }
		end
		if state == "hover" then
			hovering[target] = true
		elseif state == "idle" then
			hovering[target] = false
		end
		applyInteraction(target, state)
		return { ok = true }
	end
	return { ok = false, error = "NotFound" }
end

if RunService:IsStudio() and Players.LocalPlayer then
	local hook = Instance.new("BindableFunction")
	hook.Name = "StudioUiHook"
	hook.OnInvoke = studioHook
	hook.Parent = Players.LocalPlayer
end

-- CM2-UVF4: a dialog's status line is the first, wrapped, auto-sized entry of its list (hidden
-- while empty) so long server messages fit; a new message scrolls the list to the top.
function UiKit.listStatus(list: ScrollingFrame, name: string): TextLabel
	local value = UiKit.label(list, name, "", UiTheme.TextSize.Small)
	value.LayoutOrder = -1
	value.Size = UDim2.new(1, -8, 0, 0)
	value.AutomaticSize = Enum.AutomaticSize.Y
	value.TextWrapped = true
	value.TextTruncate = Enum.TextTruncate.None
	value.TextYAlignment = Enum.TextYAlignment.Top
	value.Visible = false
	value:GetPropertyChangedSignal("Text"):Connect(function()
		value.Visible = value.Text ~= ""
		if value.Visible then
			list.CanvasPosition = Vector2.zero
		end
	end)
	return value
end

-- Requests ----------------------------------------------------------------------------------

-- InvokeServer can throw (server error, disconnect); the UI must stay usable.
function UiKit.request(remote: RemoteFunction, action: string, payload: { [string]: any }): any
	local called, response = pcall(remote.InvokeServer, remote, {
		version = 1,
		requestId = HttpService:GenerateGUID(false),
		action = action,
		payload = payload,
	})
	if not called or type(response) ~= "table" then
		return { ok = false, errorCode = "ConnectionError" }
	end
	return response
end

-- Layout ------------------------------------------------------------------------------------

-- Calls the callback now and on every size change of the safe area.
function UiKit.onLayout(gui: ScreenGui, callback: (UiTheme.Metrics) -> ()): RBXScriptConnection
	local function apply()
		local size = gui.AbsoluteSize
		callback(UiTheme.metrics(size.X, size.Y))
	end
	apply()
	return gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(apply)
end

type Original = { anchor: Vector2, position: UDim2, size: UDim2 }

local function remember(originals: { [GuiObject]: Original }, item: GuiObject)
	originals[item] = { anchor = item.AnchorPoint, position = item.Position, size = item.Size }
end

local function place(item: GuiObject, placed: UiTheme.Box)
	item.AnchorPoint = Vector2.new(0, 0)
	item.Position = UDim2.fromOffset(placed.x, placed.y)
	item.Size = UDim2.fromOffset(placed.w, placed.h)
end

local function restore(originals: { [GuiObject]: Original }, item: GuiObject)
	local original = originals[item]
	if original then
		item.AnchorPoint = original.anchor
		item.Position = original.position
		item.Size = original.size
	end
end

-- Positions a dialog from UiTheme.dialogLayout. Compact screens use two columns: the list and
-- the left items on the left, the footer (and the right header) on the right. Regular screens
-- keep the original sizes and positions of the left items and the right header.
function UiKit.bindDialog(gui: ScreenGui, parts: DialogParts, spec: UiTheme.DialogSpec)
	local originals: { [GuiObject]: Original } = {}
	local leftItems = parts.leftItems or {}
	for _, item in ipairs(leftItems) do
		remember(originals, item)
	end
	if parts.rightHeader then
		remember(originals, parts.rightHeader)
	end

	UiKit.onLayout(gui, function(m)
		local layout = UiTheme.dialogLayout(m, spec)
		place(parts.frame, layout.frame)
		if parts.list and layout.list then
			place(parts.list, layout.list)
		end
		if parts.footer and layout.footer then
			place(parts.footer, layout.footer)
		end
		for _, item in ipairs(leftItems) do
			restore(originals, item)
			if layout.compact then
				local original = originals[item]
				local height = if original then original.size.Y.Offset else item.Size.Y.Offset
				item.Size = UDim2.fromOffset(layout.leftWidth, height)
			end
		end
		local header = parts.rightHeader
		if header then
			if layout.compact and layout.rightHeader then
				place(header, layout.rightHeader)
			else
				restore(originals, header)
			end
		end
	end)
end

-- Compact-only reflow (22a3b): boxes(m) returns a box per item key, or nil on regular screens; every
-- layout first restores each item's original UDim2s, so regular screens keep them exactly.
function UiKit.bindCompact(
	gui: ScreenGui,
	items: { [string]: GuiObject },
	boxes: (m: UiTheme.Metrics) -> { [string]: UiTheme.Box }?
): RBXScriptConnection
	local originals: { [GuiObject]: Original } = {}
	for _, item in pairs(items) do
		remember(originals, item)
	end
	return UiKit.onLayout(gui, function(m)
		for _, item in pairs(items) do
			restore(originals, item)
		end
		local placed = boxes(m)
		if placed then
			for key, item in pairs(items) do
				local box = placed[key]
				if box then
					place(item, box)
				end
			end
		end
	end)
end

-- Modals ------------------------------------------------------------------------------------

-- Lot Manager, Team panel, stocking bar and teammate finder: one of them at a time. The save
-- picker is the base layer (`setBaseLayer`): any claim closes it, except the finder, which opens
-- over it (ModalCoordinator.OverBase).
local modals = ModalCoordinator.new()

function UiKit.claimModal(id: string, close: () -> ())
	modals.claim(id, close)
end

function UiKit.releaseModal(id: string)
	modals.release(id)
end

function UiKit.closeModals()
	modals.closeAll()
end

function UiKit.setBaseLayer(close: (() -> ())?)
	modals.setBase(close)
end

-- CM2-49: the tutorial hint bar hides behind the base layer and most modals.
function UiKit.heldModal(): string?
	return modals.held()
end

function UiKit.baseLayerOpen(): boolean
	return modals.hasBase()
end

-- CM2-G11: called after every claim, release, closeAll or base change; returns its remover.
function UiKit.onModalsChanged(listener: () -> ()): () -> ()
	return modals.onChange(listener)
end

-- Rail --------------------------------------------------------------------------------------

local railFrame: ScrollingFrame? = nil
local railMetrics: UiTheme.Metrics? = nil
local railButtons: { TextButton } = {}
local railHidden = false
local hudHidden = false
local HIDE_HUD_BUTTON = "HideHudButton"
-- Non-rendering parent for the rail buttons that wait while the HUD is hidden (their own
-- Visible stays as the owner set it).
local railStash = Instance.new("Folder")
railStash.Name = "RailStash"

local function applyRail()
	local frame, m = railFrame, railMetrics
	if not (frame and m) then
		return
	end
	local visible: { TextButton } = {}
	for _, railButton in ipairs(railButtons) do
		local shown = railButton.Visible and (not hudHidden or railButton.Name == HIDE_HUD_BUTTON)
		railButton.Parent = if hudHidden and railButton.Name ~= HIDE_HUD_BUTTON then railStash else frame
		if shown then
			table.insert(visible, railButton)
		end
	end
	table.sort(visible, function(a, b)
		if a.LayoutOrder ~= b.LayoutOrder then
			return a.LayoutOrder < b.LayoutOrder
		end
		return a.Name < b.Name
	end)
	local layout = UiTheme.hudLayout(m, #visible)
	frame.Position = UDim2.fromOffset(layout.rail.x, layout.rail.y)
	frame.Size = UDim2.fromOffset(layout.rail.w, layout.rail.h)
	frame.ScrollingEnabled = layout.railScrolls
	frame.CanvasSize = UDim2.fromOffset(0, layout.railCanvas)
	if not layout.railScrolls then
		frame.CanvasPosition = Vector2.zero
	end
	frame.Visible = not railHidden
	for index, railButton in ipairs(visible) do
		local b = layout.railButtons[index]
		railButton.Position = UDim2.fromOffset(b.x, b.y)
		railButton.Size = UDim2.fromOffset(b.w, b.h)
		railButton.TextSize = if b.w < 100 then UiTheme.TextSize.Small else UiTheme.TextSize.Body
	end
end

local function ensureRail(): ScrollingFrame
	if railFrame then
		return railFrame
	end
	local gui = UiKit.screenGui("HudRailUI", 5)
	local frame = Instance.new("ScrollingFrame")
	frame.Name = "Rail"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.ScrollBarThickness = UiTheme.RailScrollBar
	frame.CanvasSize = UDim2.new()
	frame.AutomaticCanvasSize = Enum.AutomaticSize.None
	frame.ScrollingDirection = Enum.ScrollingDirection.Y
	frame.Parent = gui
	railFrame = frame
	UiKit.onLayout(gui, function(m)
		railMetrics = m
		applyRail()
	end)
	return frame
end

-- Rail slots: 10 LotManagerButton, 20 Shop, 30 Quests, 40 Advent, 50 SavesButton, 60 TeamButton,
-- 70 FinderButton, 80 MusicButton, 90 HideHudButton. Buttons start hidden; the owner of a button shows it.
-- Phones: buttons that do not fit above the thumbstick go right of row 1 (CM2-UVF13).
function UiKit.addRailButton(name: string, textKey: string, order: number): TextButton
	local frame = ensureRail()
	local railButton = UiKit.button(frame, name, UiKit.localized(textKey), colors.Sand)
	railButton.LayoutOrder = order
	railButton.Visible = false
	table.insert(railButtons, railButton)
	railButton:GetPropertyChangedSignal("Visible"):Connect(applyRail)
	applyRail()
	return railButton
end

-- Hides the whole rail without touching the buttons' own Visible state.
function UiKit.setRailHidden(hidden: boolean)
	railHidden = hidden
	applyRail()
end

-- CM2-V2-HIDE: hides every HUD window (UiTheme.HudHideGuis) and all rail buttons but
-- HideHudButton; session-only, never saved. A listed gui added while hidden is hidden too.
local hudGuiNames: { [string]: boolean } = {}
for _, guiName in ipairs(UiTheme.HudHideGuis) do
	hudGuiNames[guiName] = true
end

local hudWatching = false

local function applyHudGuis()
	local playerGui = (Players.LocalPlayer :: Player):FindFirstChild("PlayerGui")
	if not playerGui then
		return
	end
	for _, child in ipairs(playerGui:GetChildren()) do
		if hudGuiNames[child.Name] and child:IsA("ScreenGui") then
			child.Enabled = not hudHidden
		end
	end
end

function UiKit.setHudHidden(hidden: boolean)
	hudHidden = hidden
	if not hudWatching then
		hudWatching = true
		local playerGui = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")
		playerGui.ChildAdded:Connect(function(child)
			if hudHidden and hudGuiNames[child.Name] and child:IsA("ScreenGui") then
				child.Enabled = false
			end
		end)
	end
	applyHudGuis()
	applyRail()
end

function UiKit.isHudHidden(): boolean
	return hudHidden
end

return UiKit
