--!strict
-- Shared UI kit (CM2-40): locale, element factories, ScreenGui settings, the request envelope,
-- the left button rail, the modal coordinator and the layout binding for dialogs. Every client
-- script requires this module, so its state (rail, modals) is shared by all of them.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Localization = require(Shared:WaitForChild("Localization"))
local ModalCoordinator = require(Shared:WaitForChild("ModalCoordinator"))
local UiAssets = require(Shared:WaitForChild("UiAssets"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local PostTutorial = require(Shared:WaitForChild("PostTutorial"))
local UiSkins = require(script.Parent:WaitForChild("UiSkins"))
-- CM2-G18: click and error effects play through the "Effects" sound group.
local Effects = require(script.Parent:WaitForChild("Effects"))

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

-- Buttons whose Activated handlers the Studio hook can call; an entry lasts until its button is destroyed. A weak
-- key would be collected once no Lua code references the button.
local handlers: { [GuiButton]: { (...any) -> () } } = {}
-- Hover state per button, so a release returns to hover or idle.
local hovering: { [GuiButton]: boolean } = setmetatable({}, { __mode = "k" }) :: any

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
	compactConnection: RBXScriptConnection?,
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

-- Calls update now and whenever a UIPadding of target (also one added later) changes a side.
local function watchPaddings(target: GuiObject, connections: { RBXScriptConnection }, update: () -> ())
	local watched: { [Instance]: boolean } = {}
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
end

-- The px of target's first UIPadding: left, right, top, bottom (all 0 without one).
local function paddingOf(target: GuiObject): (number, number, number, number)
	local padding = target:FindFirstChildWhichIsA("UIPadding")
	if padding then
		return padding.PaddingLeft.Offset,
			padding.PaddingRight.Offset,
			padding.PaddingTop.Offset,
			padding.PaddingBottom.Offset
	end
	return 0, 0, 0, 0
end

-- Sizes child to cover target's whole box including its first UIPadding (children sit inside the padding),
-- grown by outset px on every side; extra() gives the px to trim at the bottom and to shift down. outsets()
-- (CM2-VIBE4d) replaces outset with the px on the top and the sides and the px at the bottom.
-- Re-runs when a padding changes. Returns the update function.
local function cover(
	target: GuiObject,
	child: GuiObject,
	outset: number,
	connections: { RBXScriptConnection },
	extra: (() -> (number, number))?,
	outsets: (() -> (number, number))?
): () -> ()
	local function update()
		local padL, padR, padT, padB = paddingOf(target)
		local trim, shift = 0, 0
		if extra then
			trim, shift = extra()
		end
		local side, bottom = outset, outset
		if outsets then
			side, bottom = outsets()
		end
		child.Position = UDim2.fromOffset(-padL - side, -padT - side + shift)
		child.Size = UDim2.new(1, padL + padR + 2 * side, 1, padT + padB + side + bottom - trim)
	end
	watchPaddings(target, connections, update)
	update()
	return update
end

-- The Colors name of a target's fill (its un-hovered base while hovered), or nil for an unknown fill.
local function skinFillName(target: GuiObject): string?
	return fillName((hoverBase :: any)[target] or target.BackgroundColor3)
end

-- scale shrunk until the fixed corners of info's 9-slice fit a width x height box.
local function fitSlice(scale: number, width: number, height: number, info: UiAssets.Piece): number
	local slice = info.slice
	if slice then
		-- Small targets never squash the fixed corners: the scale shrinks until they fit.
		local fixedW = slice[1] + info.size[1] * UiAssets.Scale - slice[3]
		local fixedH = slice[2] + info.size[2] * UiAssets.Scale - slice[4]
		if fixedW > 0 and width > 0 then
			scale = math.min(scale, width / fixedW)
		end
		if fixedH > 0 and height > 0 then
			scale = math.min(scale, height / fixedH)
		end
	end
	return scale
end

-- True when the ScreenGui around item is a compact (phone) layout; UiKit.onLayout sets the attribute.
local function guiCompact(item: GuiObject): boolean
	local gui = item:FindFirstAncestorWhichIsA("ScreenGui")
	return gui ~= nil and gui:GetAttribute("KitCompact") == true
end

local function sliceScale(target: GuiObject, info: UiAssets.Piece, piece: string?): number
	-- CM2-ART22: some pieces draw at one uniform scale fitted to the target (UiTheme.SkinFit).
	if piece ~= nil and UiTheme.SkinFit[piece] == true then
		return UiTheme.fitSliceScale(
			target.AbsoluteSize.X,
			target.AbsoluteSize.Y,
			info.size[1] * UiAssets.Scale,
			info.size[2] * UiAssets.Scale
		)
	end
	local scale = skinTheme.sliceScale
	if guiCompact(target) then
		scale *= skinTheme.compactDecor
	end
	return fitSlice(scale, target.AbsoluteSize.X, target.AbsoluteSize.Y, info)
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
	local name = UiStyle.skinText(record.piece)
	return if name ~= nil then colors[name] else target.TextColor3
end

local function proxyTransparency(target: GuiObject, record: SkinRecord): number
	local wanted = wantedText[target] or 0
	if record.piece == "btn_disabled" and wanted < 1 then
		return 0
	end
	return wanted
end

-- The proxy covers the target's whole box, so it carries the target's text padding itself (CM2-VIBE4d: icon inset).
local function mirrorPadding(target: GuiObject, proxy: GuiObject)
	local source = target:FindFirstChildWhichIsA("UIPadding")
	local found = proxy:FindFirstChild("KitPad")
	if not source then
		if found then
			found:Destroy()
		end
		return
	end
	local mirror: UIPadding
	if found and found:IsA("UIPadding") then
		mirror = found
	else
		mirror = Instance.new("UIPadding")
		mirror.Name = "KitPad"
		mirror.Parent = proxy
	end
	mirror.PaddingLeft = source.PaddingLeft
	mirror.PaddingRight = source.PaddingRight
	mirror.PaddingTop = source.PaddingTop
	mirror.PaddingBottom = source.PaddingBottom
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
			mirrorPadding(target, proxy)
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
		-- The title plaque has its own dark brown outline (CM2-VIBE4d).
		local onPlaque = record.piece == "plaque"
		value.Color = if onPlaque then colors.PlaqueStroke else colors.TextStroke
		value.Thickness = if onPlaque then skinTheme.plaqueOutline else skinTheme.textOutline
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

local function disconnectCompact(record: SkinRecord)
	if record.compactConnection then
		record.compactConnection:Disconnect()
		record.compactConnection = nil
	end
end

local function removeSkin(target: GuiObject, record: SkinRecord)
	if not record.applied then
		return
	end
	record.applied = false
	disconnectAll(record.skinConnections)
	disconnectCompact(record)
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
	local info = if piece then UiSkins.piece(piece) else nil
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
		disconnectCompact(record)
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
		local sliceBusy = false
		local function updateSlice()
			-- RC10-FULLFIX A1: reading AbsoluteSize may re-fire AbsoluteSize at once; nested calls return.
			if sliceBusy then
				return
			end
			sliceBusy = true
			local current = if record.piece then UiSkins.piece(record.piece) else nil
			if current then
				skin.SliceScale = sliceScale(target, current, record.piece)
			end
			sliceBusy = false
		end
		record.updateSlice = updateSlice
		table.insert(record.skinConnections, target:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateSlice))
		-- The ScreenGui attribute is the single source of the compact state; follow it across re-parenting.
		local function bindCompact()
			disconnectCompact(record)
			local gui = target:FindFirstAncestorWhichIsA("ScreenGui")
			if gui then
				record.compactConnection = gui:GetAttributeChangedSignal("KitCompact"):Connect(updateSlice)
			end
		end
		bindCompact()
		table.insert(
			record.skinConnections,
			target.AncestryChanged:Connect(function()
				bindCompact()
				updateSlice()
			end)
		)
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
			outlined = UiStyle.skinOutlined(name, piece)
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
	if piece and not value.waiting then
		value.waiting = true
		UiSkins.onReady(function()
			if target.Parent ~= nil then
				applySkin(target, value)
			end
		end, target)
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
		corner = button:GetAttribute("KitCorner") == true,
		ownedArt = UiSkins.ready("btn_owned"),
		goArt = UiSkins.ready("btn_go"), -- CM2-HOTFIX1-B
		woodArt = UiSkins.ready("btn_wood"), -- CM2-ART22
	})
	textShift[button] = if isPressed then skinTheme.pressShift else 0
	skinWith(button, piece, if piece == "badge_white" then colors.Valid else nil, nil)
end

-- CM2-OWNEDART: owned (and CM2-HOTFIX1-B go) buttons re-skin when the green art loads late or a skins retry lands.
local ownedWatch: { [GuiButton]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- kind "close", "card", "owned", "go", "wood" or "gold" overrides the skin a button takes from its fill (nil: by fill).
-- CM2-HOTFIX1-B: "go" (green art) also re-skins when its art loads late; CM2-ART22: "wood" likewise.
function UiKit.setButtonKind(button: GuiButton, kind: string?)
	button:SetAttribute("KitKind", kind)
	refreshButtonSkin(button)
	if (kind == "owned" or kind == "go" or kind == "wood") and ownedWatch[button] == nil then
		ownedWatch[button] = true
		UiSkins.onReady(function()
			if button.Parent ~= nil then
				refreshButtonSkin(button)
			end
		end, button)
	end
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

-- source (CM2-UIHALF): the object whose input drives the states of button (a tap area over a small tile).
local function bindInteraction(button: GuiButton, source: GuiObject?)
	local target = source or button
	target.InputBegan:Connect(function(input: InputObject)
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
	target.InputEnded:Connect(function(input: InputObject)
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
		button.Destroying:Once(function()
			handlers[button] = nil
		end)
	end
	table.insert(list, handler)
	return button.Activated:Connect(function(...)
		Effects.play("Click")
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

-- CM2-VIBE4d festive windows and image icons -----------------------------------------------------------------
-- Window chrome (wood frame, snow cap, garland), the title plaque, tinted icons on buttons and labels, and the
-- close button on the window corner. Every piece exists only while its image is ready (UiSkins); without images
-- the flat look stays complete. All decoration is Active = false so taps reach the controls.
local festiveTheme = UiTheme.Festive
local iconTheme = UiTheme.Icon
local zLayer = skinTheme.z

-- Calls callback now, and whenever the compact state of item's ScreenGui changes (also after a re-parent).
local function watchCompact(item: GuiObject, callback: () -> ())
	local connection: RBXScriptConnection? = nil
	local function bind()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		local gui = item:FindFirstAncestorWhichIsA("ScreenGui")
		if gui then
			connection = gui:GetAttributeChangedSignal("KitCompact"):Connect(callback)
		end
		callback()
	end
	item.AncestryChanged:Connect(bind)
	bind()
end

-- The window frame around item: the nearest ancestor with the "Open" UIScale of UiKit.window.
local function findWindow(item: GuiObject): GuiObject?
	local current = item.Parent
	while current do
		if current:IsA("GuiObject") then
			local open = current:FindFirstChild("Open")
			if open and open:IsA("UIScale") then
				return current
			end
		end
		current = current.Parent
	end
	return nil
end

-- Width in px without the open animation's scale (a scale of 0 in Size means the width is the offset).
local function logicalWidth(item: GuiObject): number
	local size = item.Size
	if size.X.Scale == 0 then
		return size.X.Offset
	end
	local scale = 1
	local host = if item:FindFirstChild("Open") then item else findWindow(item)
	local open = if host then host:FindFirstChild("Open") else nil
	if open and open:IsA("UIScale") and open.Scale > 0 then
		scale = open.Scale
	end
	return item.AbsoluteSize.X / scale
end

-- Shows or hides a button's text. A skinned target keeps its own text at 1 behind the proxy, so the proxy
-- carries the value (see wantedText); an unskinned target takes it directly.
local function setTextShown(target: TextLabel | TextButton, shown: boolean)
	local record = skins[target]
	local proxy = target:FindFirstChild("KitText")
	if record and record.applied and proxy and proxy:IsA("TextLabel") then
		wantedText[target] = if shown then 0 else 1
		proxy.TextTransparency = proxyTransparency(target, record)
	else
		wantedText[target] = nil
		target.TextTransparency = if shown then 0 else 1
	end
end

-- Icons ---------------------------------------------------------------------------------------

local iconBound: { [GuiObject]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- The content of an icon and whether it is the owner's illustrated art (true; CM2-UIREF-ICONS) or the tinted v2
-- piece (false). Art wins once it is ready; nil while nothing is ready.
local function iconContent(name: string): (string?, boolean)
	local piece, isArt = UiTheme.iconShown(name, function(candidate: string): boolean
		return UiSkins.content(candidate) ~= nil
	end)
	if piece == nil then
		return nil, false
	end
	return UiSkins.content(piece), isArt
end

local function iconImage(parent: GuiObject, size: number, content: string, color: Color3): ImageLabel
	local found = parent:FindFirstChild("Icon")
	local icon: ImageLabel
	if found and found:IsA("ImageLabel") then
		icon = found
	else
		if found then
			found:Destroy()
		end
		icon = Instance.new("ImageLabel")
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.BorderSizePixel = 0
		icon.ScaleType = Enum.ScaleType.Fit
		icon.Active = false
		icon.Interactable = false
		icon.ZIndex = zLayer.icon
		icon.Parent = parent
	end
	icon.Image = content
	icon.ImageColor3 = color
	icon.Size = UDim2.fromOffset(size, size)
	return icon
end

-- A round badge fill behind an icon: the tinted white badge image, or a round Frame in the colour until it is ready.
local function badgeBack(badge: GuiObject, color: Color3): Frame
	local found = badge:FindFirstChild("Back")
	local back: Frame
	if found and found:IsA("Frame") then
		back = found
	else
		back = Instance.new("Frame")
		back.Name = "Back"
		back.BorderSizePixel = 0
		back.Active = false
		back.Interactable = false
		back.Size = UDim2.fromScale(1, 1)
		back.ZIndex = zLayer.skin
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = back
		back.Parent = badge
	end
	back.BackgroundColor3 = color
	skinWith(back, "badge_round_white", color, nil)
	return back
end

local function removeIconParts(target: GuiObject)
	for _, name in ipairs({ "Icon", "IconBadge" }) do
		local part = target:FindFirstChild(name)
		if part then
			part:Destroy()
		end
	end
end

local function layoutIcon(target: GuiObject)
	local name = target:GetAttribute("IconName")
	if type(name) ~= "string" then
		return
	end
	if target:GetAttribute("IconHidden") == true then
		-- The control's own art draws the icon (CM2-UIREF-ICONS2 corner close): no icon part, no padding change.
		removeIconParts(target)
		return
	end
	local content, isArt = iconContent(name)
	if not content then
		-- Not ready: no icon and no extra padding.
		removeIconParts(target)
		return
	end
	local placement = if target:GetAttribute("IconPlacement") == "top" then "top" else "left"
	local compact = target:GetAttribute("IconCompact") == true
	local centered = target:GetAttribute("IconCenter") == true and placement == "left"
	local badgeName = target:GetAttribute("IconBadge")
	local accent = target:GetAttribute("IconAccent")
	local padPx = if compact then iconTheme.padCompact else iconTheme.pad
	local gapPx = if compact then iconTheme.gapCompact else iconTheme.gap
	local size = if placement == "top" then iconTheme.top elseif compact then iconTheme.leftCompact else iconTheme.left
	-- CM2-HOTFIX1-B: a number attribute IconSize overrides the size (Lot Manager tabs).
	local sizeOverride = target:GetAttribute("IconSize")
	if type(sizeOverride) == "number" then
		size = sizeOverride
	end
	local hasBadge = type(badgeName) == "string"
	local occupied = if hasBadge then size + iconTheme.badgePad else size

	-- The padding that makes room: the target's first UIPadding, else an IconInset of our own.
	local pad = target:FindFirstChildWhichIsA("UIPadding")
	if not pad then
		pad = Instance.new("UIPadding")
		pad.Name = "IconInset"
		pad.Parent = target
		target:SetAttribute("IconOwnPad", true)
	end
	local own = target:GetAttribute("IconOwnPad") == true
	local baseLeft, baseTop = padPx, 0
	if not own then
		if target:GetAttribute("IconBaseLeft") == nil then
			target:SetAttribute("IconBaseLeft", pad.PaddingLeft.Offset)
			target:SetAttribute("IconBaseTop", pad.PaddingTop.Offset)
		end
		baseLeft = target:GetAttribute("IconBaseLeft") :: number
		baseTop = target:GetAttribute("IconBaseTop") :: number
	end
	if placement == "top" then
		pad.PaddingLeft = UDim.new(0, if own then 0 else baseLeft)
		pad.PaddingTop = UDim.new(0, baseTop + occupied + 6)
	else
		pad.PaddingTop = UDim.new(0, baseTop)
		if centered then
			pad.PaddingLeft = UDim.new(0, if own then 0 else baseLeft)
		else
			pad.PaddingLeft = UDim.new(0, baseLeft + occupied + gapPx)
		end
	end

	-- Colours: gold when accented, else the text colour; on a badge Cream (Gold while the accent is off).
	local badgeColor = colors.Sand
	local iconColor: Color3
	if hasBadge then
		badgeColor = if accent == true
			then colors.Header
			elseif accent == false then colors.Sand
			else (colors[badgeName :: string] or colors.Sand)
		iconColor = if accent == false then colors.Gold else colors.Cream
	elseif accent == true then
		iconColor = colors.Gold
	else
		iconColor = (target :: any).TextColor3
	end

	local holder: GuiObject
	if hasBadge then
		local stray = target:FindFirstChild("Icon")
		if stray then
			stray:Destroy()
		end
		local found = target:FindFirstChild("IconBadge")
		local badge: Frame
		if found and found:IsA("Frame") then
			badge = found
		else
			badge = Instance.new("Frame")
			badge.Name = "IconBadge"
			badge.BackgroundTransparency = 1
			badge.BorderSizePixel = 0
			badge.Active = false
			badge.Interactable = false
			badge.ZIndex = zLayer.icon
			badge.Parent = target
		end
		badge.BackgroundColor3 = badgeColor
		badge.Size = UDim2.fromOffset(occupied, occupied)
		local back = badgeBack(badge, badgeColor)
		back.Visible = not isArt
		local icon =
			iconImage(badge, if isArt then occupied else size - 4, content, if isArt then colors.ArtTint else iconColor)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		holder = badge
	else
		local strayBadge = target:FindFirstChild("IconBadge")
		if strayBadge then
			strayBadge:Destroy()
		end
		holder = iconImage(target, size, content, if isArt then colors.ArtTint else iconColor)
	end
	if centered then
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.5)
	elseif placement == "top" then
		holder.AnchorPoint = Vector2.new(0.5, 0)
		holder.Position = UDim2.new(0.5, 0, 0, -(occupied + 3))
	else
		holder.AnchorPoint = Vector2.new(0, 0.5)
		holder.Position = UDim2.new(0, -(occupied + gapPx), 0.5, 0)
	end
	if placement == "left" and not centered and (target:IsA("TextLabel") or target:IsA("TextButton")) then
		target.TextXAlignment = Enum.TextXAlignment.Left
	end
end

local function bindIcon(target: GuiObject)
	if iconBound[target] then
		return
	end
	iconBound[target] = true
	target:GetPropertyChangedSignal("TextColor3"):Connect(function()
		layoutIcon(target)
	end)
	target:GetAttributeChangedSignal("IconCenter"):Connect(function()
		layoutIcon(target)
	end)
	target:GetAttributeChangedSignal("IconSize"):Connect(function()
		layoutIcon(target)
	end)
	UiSkins.onReady(function()
		if target.Parent ~= nil then
			layoutIcon(target)
		end
	end, target)
end

-- Puts a tinted image icon on a text control without ever replacing its text. placement "left" puts it before the
-- text, "top" above it. compact uses the smaller phone sizes. badge (a Colors name) sits the icon on a round badge.
-- Idempotent; the icon appears once its image is ready and adds no padding before that.
function UiKit.setIcon(
	target: TextLabel | TextButton,
	name: string,
	placement: string,
	compact: boolean?,
	badge: string?
)
	target:SetAttribute("IconName", name)
	target:SetAttribute("IconPlacement", placement)
	target:SetAttribute("IconCompact", if compact == true then true else nil)
	target:SetAttribute("IconBadge", badge)
	bindIcon(target)
	layoutIcon(target)
end

-- Gold icon while on; on a badge the badge swaps between Header (on) and Sand (off) and the icon between Cream and Gold.
function UiKit.setIconAccent(target: TextLabel | TextButton, on: boolean)
	target:SetAttribute("IconAccent", on)
	layoutIcon(target)
end

local artBound: { [GuiObject]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function applyArtImage(target: TextButton)
	local name = target:GetAttribute("ArtImageName")
	local art = if type(name) == "string" then UiTheme.ArtIcons[name] else nil
	local content = if art ~= nil then UiSkins.content(art) else nil
	local found = target:FindFirstChild("ArtImage")
	if content == nil then
		if found then
			found:Destroy()
		end
		setTextShown(target, true)
		return
	end
	local image: ImageLabel
	if found and found:IsA("ImageLabel") then
		image = found
	else
		if found then
			found:Destroy()
		end
		image = Instance.new("ImageLabel")
		image.Name = "ArtImage"
		image.BackgroundTransparency = 1
		image.BorderSizePixel = 0
		image.ScaleType = Enum.ScaleType.Fit
		image.Size = UDim2.new(1, -8, 1, -8)
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.Position = UDim2.fromScale(0.5, 0.5)
		image.ZIndex = zLayer.icon
		image.Active = false
		image.Interactable = false
		image.Parent = target
	end
	image.Image = content
	image.ImageColor3 = colors.ArtTint
	setTextShown(target, false)
end

-- CM2-UIREF-ICONS: puts the owner's illustrated art (UiTheme.ArtIcons[name]) over a text button once it is ready and
-- hides the button's text (an arrow glyph); until then the button keeps its text. The button's size never changes.
-- Idempotent.
function UiKit.setArtImage(target: TextButton, name: string)
	target:SetAttribute("ArtImageName", name)
	if not artBound[target] then
		artBound[target] = true
		UiSkins.onReady(function()
			if target.Parent ~= nil then
				applyArtImage(target)
			end
		end, target)
	end
	applyArtImage(target)
end

local cornerBound: { [GuiObject]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function applyCornerArt(target: GuiObject)
	local name = target:GetAttribute("CornerArtName")
	local art = if type(name) == "string" then UiTheme.ArtIcons[name] else nil
	local content = if art ~= nil then UiSkins.content(art) else nil
	local found = target:FindFirstChild("CornerArt")
	if content == nil then
		if found then
			found:Destroy()
		end
		return
	end
	local image: ImageLabel
	if found and found:IsA("ImageLabel") then
		image = found
	else
		if found then
			found:Destroy()
		end
		image = Instance.new("ImageLabel")
		image.Name = "CornerArt"
		image.BackgroundTransparency = 1
		image.BorderSizePixel = 0
		image.ScaleType = Enum.ScaleType.Fit
		image.Size = UDim2.fromOffset(iconTheme.corner, iconTheme.corner)
		image.Position = UDim2.fromOffset(iconTheme.cornerInset, iconTheme.cornerInset)
		image.AnchorPoint = Vector2.new(0, 0)
		image.ZIndex = zLayer.icon
		image.Active = false
		image.Interactable = false
		image.Parent = target
	end
	image.ImageColor3 = colors.ArtTint
	image.Image = content
end

-- CM2-UIREF-ICONS3: puts the owner's illustrated art (UiTheme.ArtIcons[name]) in the top-left corner of a control once
-- it is ready; until then (or without art) nothing is added. Never touches the control's text, padding or size.
-- Idempotent.
function UiKit.setCornerArt(target: GuiObject, name: string)
	target:SetAttribute("CornerArtName", name)
	if not cornerBound[target] then
		cornerBound[target] = true
		UiSkins.onReady(function()
			if target.Parent ~= nil then
				applyCornerArt(target)
			end
		end, target)
	end
	applyCornerArt(target)
end

-- CM2-ADVART: removes the corner art again (a control whose own art replaces it). Idempotent.
function UiKit.clearCornerArt(target: GuiObject)
	target:SetAttribute("CornerArtName", nil)
	local found = target:FindFirstChild("CornerArt")
	if found then
		found:Destroy()
	end
end

-- Removes an icon and gives the padding back.
local function clearIcon(target: GuiObject)
	if target:GetAttribute("IconName") == nil then
		return
	end
	for _, attribute in ipairs({
		"IconName",
		"IconPlacement",
		"IconCompact",
		"IconBadge",
		"IconAccent",
		"IconCenter",
		"IconSize",
	}) do
		target:SetAttribute(attribute, nil)
	end
	removeIconParts(target)
	local pad = target:FindFirstChildWhichIsA("UIPadding")
	if pad then
		if target:GetAttribute("IconOwnPad") == true then
			pad.PaddingLeft = UDim.new(0, 0)
			pad.PaddingTop = UDim.new(0, 0)
		else
			local left, top = target:GetAttribute("IconBaseLeft"), target:GetAttribute("IconBaseTop")
			if type(left) == "number" and type(top) == "number" then
				pad.PaddingLeft = UDim.new(0, left)
				pad.PaddingTop = UDim.new(0, top)
			end
		end
	end
	target:SetAttribute("IconBaseLeft", nil)
	target:SetAttribute("IconBaseTop", nil)
end

function UiKit.clearIcon(target: GuiObject)
	clearIcon(target)
end

-- A px x px badge in parent: a round fill in colors[fill] with the icon (px - 10, colors[iconColor or "Cream"])
-- centred on it. The caller positions it.
-- tintedRotation turns the tinted v2 icon only (the owner's art is never rotated).
function UiKit.iconBadge(
	parent: GuiObject,
	name: string,
	px: number,
	fill: string,
	iconColor: string?,
	tintedRotation: number?
): Frame
	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.BackgroundTransparency = 1
	badge.BorderSizePixel = 0
	badge.Active = false
	badge.Interactable = false
	badge.Size = UDim2.fromOffset(px, px)
	badge.ZIndex = zLayer.icon
	badge.Parent = parent
	local back = badgeBack(badge, colors[fill] or colors.Sand)
	local function build()
		local content, isArt = iconContent(name)
		if content and badge.Parent ~= nil then
			back.Visible = not isArt
			local icon = iconImage(
				badge,
				if isArt then px else px - 10,
				content,
				if isArt then colors.ArtTint else colors[iconColor or "Cream"] or colors.Cream
			)
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.fromScale(0.5, 0.5)
			icon.Rotation = if isArt then 0 else (tintedRotation or 0)
		end
	end
	build()
	UiSkins.onReady(build, badge)
	return badge
end

-- CM2-KID3: a status line shows a red icon left of its text while it reports an error. The badge
-- ErrorBadge is created on the first error and sits inside the left padding (UIPadding also moves
-- children), so the padding grows by the badge slot on top of the label's own padding. Calling it
-- with false before any error does nothing.
function UiKit.setStatusError(label: TextLabel, isError: boolean)
	local badge = label:FindFirstChild("ErrorBadge") :: GuiObject?
	local wasShown = badge ~= nil and badge.Visible
	if badge == nil then
		if not isError then
			return
		end
		badge = UiKit.iconBadge(label, "statusno", UiStyle.StatusBadge.size, "Red")
		badge.Name = "ErrorBadge"
		badge.AnchorPoint = Vector2.new(0, 0.5)
	end
	local base = 0
	local padding = label:FindFirstChildOfClass("UIPadding")
	if padding == nil then
		padding = Instance.new("UIPadding")
		padding.Name = "ErrorPad"
		padding.Parent = label
	elseif padding.Name ~= "ErrorPad" then
		local stored = label:GetAttribute("ErrorPadBase")
		if type(stored) ~= "number" then
			stored = padding.PaddingLeft.Offset
			label:SetAttribute("ErrorPadBase", stored)
		end
		base = stored
	end
	local slot = UiStyle.badgeSlot(base, UiStyle.StatusBadge.size, UiStyle.StatusBadge.gap)
	if badge then
		badge.Visible = isError
		badge.Position = UDim2.new(0, slot.x, 0.5, 0)
	end
	padding.PaddingLeft = UDim.new(padding.PaddingLeft.Scale, if isError then slot.padLeft else base)
	if isError and not wasShown then
		Effects.play("Error")
	end
end

-- Snow ----------------------------------------------------------------------------------------

local function snowImage(cap: Frame, name: string, pieceName: string): ImageLabel?
	local found = cap:FindFirstChild(name)
	local content = UiSkins.content(pieceName)
	if not content then
		if found then
			found:Destroy()
		end
		return nil
	end
	local image: ImageLabel
	if found and found:IsA("ImageLabel") then
		image = found
	else
		image = Instance.new("ImageLabel")
		image.Name = name
		image.BackgroundTransparency = 1
		image.BorderSizePixel = 0
		image.Active = false
		image.Interactable = false
		image.Parent = cap
	end
	image.Image = content
	return image
end

-- The tile size (logical units) of the resolved skin piece, else the fallback.
local function tileOf(name: string, fallback: { number }): { number }
	local info = UiSkins.piece(name)
	local tile = if info then info.tile else nil
	return if tile then tile else fallback
end

-- Fills a SnowCap frame of the given height: round ends and a tiled middle. The illustrated strip spans the
-- whole cap, so it needs no ends. kind "cap" (HUD tiles, CM2-ADVTILE) shows the 9-slice snow_cap art once it is
-- ready; until then, and for every other cap, the strip as before.
local function layoutSnow(cap: Frame, height: number, kind: string?)
	local capArt = kind == "cap"
		and UiSkins.resolve("snow_cap") == "art_snow_cap"
		and UiSkins.content("snow_cap") ~= nil
	if capArt then
		for _, name in ipairs({ "SnowLeft", "SnowRight", "SnowMid" }) do
			local found = cap:FindFirstChild(name)
			if found then
				found:Destroy()
			end
		end
		local image = snowImage(cap, "SnowArt", "snow_cap")
		local info = UiSkins.piece("snow_cap")
		local slice = if info then info.slice else nil
		if image and info and slice then
			image.ScaleType = Enum.ScaleType.Slice
			image.SliceCenter = Rect.new(slice[1], slice[2], slice[3], slice[4])
			image.SliceScale = UiTheme.snowCapSliceScale(height, info.size[2] * UiAssets.Scale)
			image.Position = UDim2.fromOffset(0, 0)
			image.Size = UDim2.fromScale(1, 1)
		end
		return
	end
	local stale = cap:FindFirstChild("SnowArt")
	if stale then
		stale:Destroy()
	end
	local art = UiSkins.isArt("snow_tile")
	local left = if art then nil else snowImage(cap, "SnowLeft", "snow_end_left")
	local right = if art then nil else snowImage(cap, "SnowRight", "snow_end_right")
	if art then
		for _, name in ipairs({ "SnowLeft", "SnowRight" }) do
			local found = cap:FindFirstChild(name)
			if found then
				found:Destroy()
			end
		end
	end
	if left then
		left.Size = UDim2.fromOffset(height, height)
		left.Position = UDim2.fromOffset(0, 0)
	end
	if right then
		right.AnchorPoint = Vector2.new(1, 0)
		right.Size = UDim2.fromOffset(height, height)
		right.Position = UDim2.fromScale(1, 0)
	end
	local middle = snowImage(cap, "SnowMid", "snow_tile")
	if middle then
		local tile = tileOf("snow_tile", festiveTheme.tileSnow)
		middle.ScaleType = Enum.ScaleType.Tile
		middle.TileSize = UDim2.fromOffset(tile[1] * height / tile[2], height)
		if art then
			middle.Position = UDim2.fromOffset(0, 0)
			middle.Size = UDim2.fromScale(1, 1)
		else
			middle.Position = UDim2.fromOffset(height, 0)
			middle.Size = UDim2.new(1, -2 * height, 1, 0)
		end
	end
end

local function newSnowCap(parent: GuiObject, zIndex: number): Frame
	local found = parent:FindFirstChild("SnowCap")
	if found and found:IsA("Frame") then
		return found
	end
	local cap = Instance.new("Frame")
	cap.Name = "SnowCap"
	cap.BackgroundTransparency = 1
	cap.BorderSizePixel = 0
	cap.Active = false
	cap.Interactable = false
	cap.ZIndex = zIndex
	cap.Parent = parent
	return cap
end

local snowBound: { [GuiObject]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- A snow cap along the top edge of a single control (CM2-UIPOLISH): edge to edge over the padded box, overhang px
-- past each side (default Festive.snowOverhang; pass 0 inside a clipping rail with no inset). Re-lays out when
-- a UIPadding of the target changes and when the skins finish loading.
function UiKit.snowCap(target: GuiObject, height: number, overhang: number?, kind: string?)
	local cap = newSnowCap(target, zLayer.icon)
	target:SetAttribute("SnowHeight", height)
	target:SetAttribute("SnowKind", if kind == "cap" then "cap" else "strip")
	target:SetAttribute("SnowOverhang", if overhang ~= nil then overhang else festiveTheme.snowOverhang)
	local function relayout()
		local capHeight = target:GetAttribute("SnowHeight")
		local capOverhang = target:GetAttribute("SnowOverhang")
		if type(capHeight) ~= "number" or type(capOverhang) ~= "number" then
			return
		end
		local left, right, top = paddingOf(target)
		local box = UiTheme.snowCapBox(left, right, top, capOverhang)
		cap.Position = UDim2.fromOffset(box.x, box.y)
		cap.Size = UDim2.new(1, box.w, 0, capHeight)
		layoutSnow(cap, capHeight, if target:GetAttribute("SnowKind") == "cap" then "cap" else nil)
	end
	if not snowBound[target] then
		snowBound[target] = true
		watchPaddings(target, {}, relayout)
		UiSkins.onReady(function()
			if cap.Parent ~= nil then
				relayout()
			end
		end, target)
	end
	relayout()
end

-- Festive window --------------------------------------------------------------------------------

-- flat true: the code look (fill, outline and shade); false: the frame image shows instead.
local function festiveFlat(frame: GuiObject, flat: boolean)
	if flat then
		local original = frame:GetAttribute("KitBgT")
		if type(original) == "number" then
			frame.BackgroundTransparency = original
			frame:SetAttribute("KitBgT", nil)
		end
	else
		if frame:GetAttribute("KitBgT") == nil then
			frame:SetAttribute("KitBgT", frame.BackgroundTransparency)
		end
		frame.BackgroundTransparency = 1
	end
	setFlatLook(frame, flat)
end

type FestiveOptions = { garland: boolean?, snow: boolean?, outset: number?, outsetBottom: number? }

-- The Figma window chrome around frame: a wood frame image, a snow cap on the top edge and a garland under it.
-- Reaches at most the outset (festiveOutset) px outside the frame, never changes a layout box and is re-applied
-- when the padding, the size, the compact state or the images change.
function UiKit.festive(frame: GuiObject, opts: FestiveOptions?)
	local options = opts or {}
	local function layout()
		local compact = guiCompact(frame)
		local k = if compact then skinTheme.compactDecor else 1
		local side = options.outset or (if compact then festiveTheme.outsetCompact else festiveTheme.outset)
		local bottom = options.outsetBottom or side
		local padL, padR, padT, padB = paddingOf(frame)
		local growW = padL + padR + 2 * side
		local growH = padT + padB + side + bottom

		-- Wood frame.
		local frameInfo = UiSkins.piece("window_frame")
		local frameContent = UiSkins.content("window_frame")
		local skin = frame:FindFirstChild("FrameSkin")
		if frameContent and frameInfo then
			local image: ImageLabel
			if skin and skin:IsA("ImageLabel") then
				image = skin
			else
				image = Instance.new("ImageLabel")
				image.Name = "FrameSkin"
				image.BackgroundTransparency = 1
				image.BorderSizePixel = 0
				image.Active = false
				image.Interactable = false
				image.ZIndex = zLayer.frame
				image.Parent = frame
			end
			image.Image = frameContent
			local slice = frameInfo.slice
			if slice then
				image.ScaleType = Enum.ScaleType.Slice
				image.SliceCenter = Rect.new(slice[1], slice[2], slice[3], slice[4])
			end
			image.Position = UDim2.fromOffset(-padL - side, -padT - side)
			image.Size = UDim2.new(1, growW, 1, growH)
			image.SliceScale = fitSlice(
				skinTheme.sliceScale * k,
				frame.AbsoluteSize.X + 2 * side,
				frame.AbsoluteSize.Y + side + bottom,
				frameInfo
			)
			festiveFlat(frame, false)
		else
			if skin then
				skin:Destroy()
			end
			festiveFlat(frame, true)
		end

		-- Snow cap.
		local cap = frame:FindFirstChild("SnowCap")
		if options.snow ~= false then
			local height = festiveTheme.snowHeight * k
			local box = newSnowCap(frame, zLayer.decor)
			box.Position = UDim2.fromOffset(-padL - side, -padT - side)
			box.Size = UDim2.new(1, growW, 0, height)
			layoutSnow(box, height)
		elseif cap then
			cap:Destroy()
		end

		-- Garland: hidden when the window is narrower than garlandMinWidth.
		local garland = frame:FindFirstChild("Garland")
		local garlandContent = UiSkins.content("garland_tile")
		if options.garland ~= false and garlandContent and frame.AbsoluteSize.X >= festiveTheme.garlandMinWidth then
			local height = festiveTheme.garlandHeight * k
			local ring = festiveTheme.ring * k
			local image: ImageLabel
			if garland and garland:IsA("ImageLabel") then
				image = garland
			else
				image = Instance.new("ImageLabel")
				image.Name = "Garland"
				image.BackgroundTransparency = 1
				image.BorderSizePixel = 0
				image.Active = false
				image.Interactable = false
				image.ZIndex = zLayer.decor
				image.ScaleType = Enum.ScaleType.Tile
				image.Parent = frame
			end
			image.Image = garlandContent
			local tile = tileOf("garland_tile", festiveTheme.tileGarland)
			image.TileSize = UDim2.fromOffset(tile[1] * height / tile[2], height)
			image.Position = UDim2.fromOffset(ring - side - padL, ring - side - padT - 2)
			image.Size = UDim2.new(1, padL + padR + 2 * side - 2 * ring, 0, height)
		elseif garland then
			garland:Destroy()
		end
	end

	local connections: { RBXScriptConnection } = {}
	watchPaddings(frame, connections, layout)
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	watchCompact(frame, layout)
	UiSkins.onReady(function()
		if frame.Parent ~= nil then
			layout()
		end
	end, frame)
end

-- Title plaque -----------------------------------------------------------------------------------

local textWidths: { [string]: number } = {}

-- Width in px of the title's text, without truncation (cached; yields on the first lookup of a text).
local function measureText(label: TextLabel): number
	local font = label.FontFace
	local key = string.format("%s|%s|%s|%s", label.Text, tostring(label.TextSize), font.Family, tostring(font.Weight))
	local cached = textWidths[key]
	if cached then
		return cached
	end
	local params = Instance.new("GetTextBoundsParams")
	params.Text = label.Text
	params.Font = font
	params.Size = label.TextSize
	params.Width = 10000
	local ok, bounds = pcall(function()
		return TextService:GetTextBoundsAsync(params)
	end)
	local width = if ok then bounds.X else label.TextBounds.X
	if ok then
		textWidths[key] = width
	end
	return width
end

-- Title band for a window's Title label. Flat (until the plaque image is ready): DarkText on the window fill
-- with a 1 px Outline rule below. Ready: the Title becomes a dark wood plaque (UiKit.skin "plaque") that hugs its
-- text. With straddle ("center" or "left"), on a regular screen, the plaque instead is a Frame "TitlePlaque" in
-- the window that straddles the top edge; the Title keeps its box and text but is invisible. iconName
-- (UiAssets "icon_<name>") puts an icon before the text once its image is ready.
function UiKit.headerBand(title: TextLabel, iconName: string?, straddle: string?)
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

	local rule = title:FindFirstChild("HeaderRule") :: Frame
	local plaqueFrame: Frame? = nil
	local plaqueLabel: TextLabel? = nil
	local hugWidth: number? = nil
	local hugSkin: ImageLabel? = nil
	local hugConnection: RBXScriptConnection? = nil
	local token = 0

	-- CM2-EVENTART: a "HeaderIcon" attribute on the Title overrides iconName (the event window's picture).
	local function currentIcon(): string?
		local override = title:GetAttribute("HeaderIcon")
		if type(override) == "string" and override ~= "" then
			return override
		end
		return iconName
	end

	local function applyHug()
		local skin = title:FindFirstChild("Skin")
		local width = hugWidth
		if not (skin and skin:IsA("ImageLabel") and width) then
			return
		end
		if skin ~= hugSkin then
			if hugConnection then
				hugConnection:Disconnect()
			end
			hugSkin = skin
			hugConnection = skin:GetPropertyChangedSignal("Size"):Connect(applyHug)
		end
		local size = skin.Size
		if size.X.Scale ~= 0 or size.X.Offset ~= width then
			skin.Size = UDim2.new(0, width, size.Y.Scale, size.Y.Offset)
		end
	end

	local function ensurePlaque(host: GuiObject): (Frame, TextLabel)
		if plaqueFrame and plaqueLabel and plaqueFrame.Parent == host then
			return plaqueFrame, plaqueLabel
		end
		local old = host:FindFirstChild("TitlePlaque")
		if old then
			old:Destroy()
		end
		local container = Instance.new("Frame")
		container.Name = "TitlePlaque"
		container.BackgroundTransparency = 1
		container.BorderSizePixel = 0
		container.Active = false
		container.Interactable = false
		container.ZIndex = zLayer.icon
		container.Visible = false
		container.Parent = host
		local text = Instance.new("TextLabel")
		text.Name = "PlaqueText"
		text.BackgroundTransparency = 1
		text.BorderSizePixel = 0
		text.Active = false
		text.Interactable = false
		text.Size = UDim2.fromScale(1, 1)
		text.ZIndex = zLayer.text
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.TextTruncate = Enum.TextTruncate.AtEnd
		text.TextWrapped = false
		text.FontFace = title.FontFace
		text.TextSize = title.TextSize
		text.TextColor3 = colors.PlaqueText
		text.AutoLocalize = title.AutoLocalize
		text.Text = title.Text
		text.Parent = container
		local inner = Instance.new("UIPadding")
		inner.Name = "HeaderInset"
		inner.PaddingLeft = UDim.new(0, festiveTheme.plaquePad)
		inner.PaddingRight = UDim.new(0, festiveTheme.plaquePad)
		inner.Parent = text
		local stroke = Instance.new("UIStroke")
		stroke.Name = "TextOutline"
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		stroke.Color = colors.PlaqueStroke
		stroke.Thickness = skinTheme.plaqueOutline
		stroke:SetAttribute("KitTextOutline", true)
		stroke.Parent = text
		title:GetPropertyChangedSignal("Text"):Connect(function()
			text.Text = title.Text
		end)
		UiKit.skin(container, "plaque")
		plaqueFrame, plaqueLabel = container, text
		return container, text
	end

	local function applyBand(textWidth: number)
		local compact = guiCompact(title)
		local plaqueReady = UiSkins.content("plaque") ~= nil
		local parent = title.Parent
		local host = if parent and parent:IsA("GuiObject") then parent else nil
		local straddleOn = plaqueReady and straddle ~= nil and not compact and host ~= nil
		local icon = currentIcon()
		local iconReady = icon ~= nil and iconContent(icon) ~= nil
		if plaqueFrame then
			plaqueFrame.Visible = straddleOn
		end

		if straddleOn and host then
			UiKit.skin(title, nil)
			clearIcon(title)
			title.TextTransparency = 1
			rule.Visible = false
			if hugConnection then
				hugConnection:Disconnect()
				hugConnection = nil
				hugSkin = nil
			end
			local container, text = ensurePlaque(host)
			container.Visible = true
			-- CM2-PLAQUE: reset before setIcon re-reads its base, else every refresh adds the icon space again.
			local inner = text:FindFirstChild("HeaderInset")
			if inner and inner:IsA("UIPadding") then
				inner.PaddingLeft = UDim.new(0, festiveTheme.plaquePad)
				inner.PaddingRight = UDim.new(0, festiveTheme.plaquePad)
			end
			text.TextSize = title.TextSize
			text.FontFace = title.FontFace
			text:SetAttribute("IconBaseLeft", nil)
			if icon then
				UiKit.setIcon(text, icon, "left", false)
			end
			local iconSpace = if iconReady then iconTheme.left + iconTheme.gap else 0
			local hostWidth = logicalWidth(host)
			local width = UiTheme.plaqueWidth(textWidth, iconSpace, hostWidth)
			local padL, padR, padT = paddingOf(host)
			local y = -padT - festiveTheme.plaqueHeight / 2
			container.Size = UDim2.fromOffset(width, festiveTheme.plaqueHeight)
			if straddle == "left" then
				container.AnchorPoint = Vector2.new(0, 0)
				container.Position = UDim2.fromOffset(16 - padL, y)
			else
				container.AnchorPoint = Vector2.new(0.5, 0)
				container.Position = UDim2.new(0.5, (padR - padL) / 2, 0, y)
			end
			return
		end

		-- In the header row: flat band, or the plaque skin on the Title itself.
		title.TextTransparency = 0
		local side = if plaqueReady then festiveTheme.plaquePad else UiTheme.Style.HeaderInset
		pad.PaddingLeft = UDim.new(0, side)
		pad.PaddingRight = UDim.new(0, side)
		title:SetAttribute("IconBaseLeft", nil)
		if icon then
			UiKit.setIcon(title, icon, "left", compact)
		end
		if plaqueReady then
			title.TextColor3 = colors.PlaqueText
			rule.Visible = false
			skinWith(title, "plaque", nil, true)
			local iconSpace = if iconReady
				then (if compact then iconTheme.leftCompact + iconTheme.gapCompact else iconTheme.left + iconTheme.gap)
				else 0
			hugWidth = math.min(
				logicalWidth(title),
				math.ceil(textWidth) + 2 * festiveTheme.plaquePad + iconSpace + festiveTheme.plaqueSlack
			)
			title.TextXAlignment = Enum.TextXAlignment.Left
			applyHug()
		else
			title.TextColor3 = colors.DarkText
			rule.Visible = true
			UiKit.skin(title, nil)
			hugWidth = nil
		end
	end

	local function refresh()
		token += 1
		local mine = token
		task.spawn(function()
			local width = measureText(title)
			if mine == token and title.Parent ~= nil then
				applyBand(width)
			end
		end)
	end

	title:GetPropertyChangedSignal("Text"):Connect(refresh)
	title:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
	title:GetPropertyChangedSignal("TextSize"):Connect(refresh)
	title:GetPropertyChangedSignal("FontFace"):Connect(refresh)
	title:GetAttributeChangedSignal("HeaderIcon"):Connect(refresh)
	UiSkins.onReady(refresh, title)
	watchCompact(title, refresh)
	local host = title.Parent
	if host and host:IsA("GuiObject") then
		host:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
		host:GetPropertyChangedSignal("Visible"):Connect(refresh)
		watchPaddings(host, {}, refresh)
	end
end

-- CM2-SHOPAPPEAL-b Amendment 3: a glyph-only "X" with a ready close icon shows the icon alone, centred.
-- Shared by cornerClose (phones) and UiKit.glyphClose (CM2-SHOPAPPEAL-c Amendment 2).
local function applyGlyphOnly(button: TextButton, text: string)
	local glyphOnly = text == UiKit.localized("closeGlyph") and iconContent("close") ~= nil
	button:SetAttribute("IconCenter", if glyphOnly then true else nil)
	layoutIcon(button)
	setTextShown(button, not glyphOnly)
end

-- a close-kind button outside a window: the ready close icon alone, centred; the glyph until then (SHOPAPPEAL-b A4).
-- Call after UiKit.setButtonKind(button, "close") and UiKit.setIcon(button, "close", "left").
function UiKit.glyphClose(button: TextButton)
	local function apply()
		if button.Parent == nil then
			return
		end
		applyGlyphOnly(button, button.Text)
	end
	task.defer(apply)
	UiSkins.onReady(apply, button)
end

-- Close button on the window's top-right corner (desktop): a closeSize square closeOut px outside the frame,
-- showing the close icon (the glyph "X" until the icon is ready). Phones keep the button's own layout box and text,
-- unless onPhones is true (CM2-POLISH: the Shop), then phones take the corner path too.
-- Call after UiKit.setButtonKind(button, "close"), UiKit.setIcon(button, "close", "left") and the dialog layout.
function UiKit.cornerClose(button: TextButton, onPhones: boolean?)
	button:SetAttribute("CornerClose", true)
	local window = findWindow(button)
	if not window then
		return
	end
	local originalAnchor, originalPosition, originalSize, originalText =
		button.AnchorPoint, button.Position, button.Size, button.Text
	local cornerPosition: UDim2? = nil
	local cornerSize: UDim2? = nil
	local scheduled = false

	local function apply()
		scheduled = false
		if button.Parent == nil then
			return
		end
		if guiCompact(button) and not onPhones then
			if button:GetAttribute("KitCorner") ~= nil then
				button:SetAttribute("KitCorner", nil)
				refreshButtonSkin(button)
			end
			button:SetAttribute("IconHidden", nil)
			layoutIcon(button)
			if cornerPosition ~= nil and button.Position == cornerPosition and button.Size == cornerSize then
				button.AnchorPoint = originalAnchor
				button.Position = originalPosition
				button.Size = originalSize
			end
			cornerPosition, cornerSize = nil, nil
			button.Text = originalText
			applyGlyphOnly(button, originalText)
			return
		end
		local padL, _, padT = paddingOf(window)
		local corner = UiTheme.cornerCloseBox(logicalWidth(window), padL, padT)
		local x, y = corner.x, corner.y
		-- Position is relative to the button's parent: take the offsets of the ancestors up to the window away.
		local current = button.Parent
		while current and current ~= window do
			if current:IsA("GuiObject") then
				local left, _, top = paddingOf(current)
				x -= current.Position.X.Offset - current.AnchorPoint.X * current.Size.X.Offset + left
				y -= current.Position.Y.Offset - current.AnchorPoint.Y * current.Size.Y.Offset + top
			end
			current = current.Parent
		end
		cornerPosition = UDim2.fromOffset(math.round(x), math.round(y))
		cornerSize = UDim2.fromOffset(corner.w, corner.h)
		if button.AnchorPoint ~= Vector2.new(0, 0) then
			button.AnchorPoint = Vector2.new(0, 0)
		end
		if button.Position ~= cornerPosition then
			button.Position = cornerPosition
		end
		if button.Size ~= cornerSize then
			button.Size = cornerSize
		end
		button.Text = UiKit.localized("closeGlyph")
		button:SetAttribute("IconCenter", true)
		if button:GetAttribute("KitCorner") ~= true then
			button:SetAttribute("KitCorner", true)
			refreshButtonSkin(button)
		end
		-- The corner art (art_btn_x, then art_btn_close) draws the X itself: no Icon, no glyph.
		local drawn = UiTheme.CloseArt[UiSkins.resolve("btn_close_corner")] == true
		button:SetAttribute("IconHidden", if drawn then true else nil)
		layoutIcon(button)
		setTextShown(button, not drawn and iconContent("close") == nil)
	end
	local function schedule()
		if scheduled then
			return
		end
		scheduled = true
		task.defer(apply)
	end

	button:GetPropertyChangedSignal("Position"):Connect(schedule)
	button:GetPropertyChangedSignal("Size"):Connect(schedule)
	window:GetPropertyChangedSignal("Size"):Connect(schedule)
	window:GetPropertyChangedSignal("AbsoluteSize"):Connect(schedule)
	watchPaddings(window, {}, schedule)
	local current = button.Parent
	while current and current ~= window do
		if current:IsA("GuiObject") then
			for _, property in ipairs({ "Position", "Size", "AnchorPoint" }) do
				current:GetPropertyChangedSignal(property):Connect(schedule)
			end
			watchPaddings(current, {}, schedule)
		end
		current = current.Parent
	end
	UiSkins.onReady(schedule, button)
	watchCompact(button, schedule)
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

-- CM2-AUDITFIX1c: a gold outline on `button` for `seconds`, then its selected look again. A newer
-- highlight on the same button replaces the older one's end.
local highlightTokens: { [GuiButton]: number } = setmetatable({}, { __mode = "k" }) :: any
function UiKit.highlight(button: GuiButton, seconds: number)
	local token = (highlightTokens[button] or 0) + 1
	highlightTokens[button] = token
	button:SetAttribute("KitHighlight", true)
	local stroke = button:FindFirstChild("Outline")
	if stroke and stroke:IsA("UIStroke") then
		stroke.Color = colors.Gold
		stroke.Thickness = UiTheme.Style.StrokeSelected + 1
	end
	task.delay(seconds, function()
		if highlightTokens[button] ~= token then
			return
		end
		highlightTokens[button] = nil
		UiKit.setSelected(button, button:GetAttribute("KitSelected") == true)
		button:SetAttribute("KitHighlight", nil)
	end)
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
-- CM2-UIPOLISH: a textColor name with kind "tint" sets that text colour and drops the text outline (calm pill).
function UiKit.setCardKind(frame: GuiObject, kind: string, tint: string?, textColor: string?)
	local piece = CARD_PIECES[kind]
	if kind ~= "tint" then
		skinWith(frame, piece, nil, nil)
		return
	end
	local color = if tint then colors[tint] else nil
	if color then
		frame.BackgroundColor3 = color
	end
	local calm = if textColor ~= nil then colors[textColor] else nil
	if frame:IsA("TextLabel") or frame:IsA("TextButton") then
		frame.TextColor3 = calm or colors.Cream
	end
	skinWith(frame, piece, color, calm == nil)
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
-- CM2-GAMEPAD: every window frame, for the gamepad focus; listeners get the existing frames at once.
local windowFrames: { Frame } = {}
local windowListeners: { (Frame) -> () } = {}

function UiKit.onWindow(listener: (Frame) -> ())
	table.insert(windowListeners, listener)
	for _, existing in ipairs(table.clone(windowFrames)) do
		listener(existing)
	end
end

function UiKit.window(frame: Frame, options: { dim: boolean?, garland: boolean? }?)
	table.insert(windowFrames, frame)
	for _, listener in ipairs(table.clone(windowListeners)) do
		listener(frame)
	end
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

	-- CM2-VIBE4d: the blurred shadow image replaces the flat shadow fill once it is ready.
	local function applyShadowSkin()
		local info = UiAssets.Pieces.window_shadow
		local content = UiSkins.content("window_shadow")
		local found = shadow:FindFirstChild("ShadowSkin")
		if not (info and content) then
			if found then
				found:Destroy()
			end
			layers[1].shown = style.ShadowTransparency
			if shadow.Visible then
				shadow.BackgroundTransparency = style.ShadowTransparency
			end
			return
		end
		local k = if guiCompact(frame) then skinTheme.compactDecor else 1
		local spread = festiveTheme.shadowSpread * k
		local image: ImageLabel
		if found and found:IsA("ImageLabel") then
			image = found
		else
			image = Instance.new("ImageLabel")
			image.Name = "ShadowSkin"
			image.BackgroundTransparency = 1
			image.BorderSizePixel = 0
			image.Active = false
			image.Interactable = false
			image.ZIndex = zLayer.skin
			image.ScaleType = Enum.ScaleType.Slice
			image.Parent = shadow
		end
		image.Image = content
		local slice = info.slice
		if slice then
			image.SliceCenter = Rect.new(slice[1], slice[2], slice[3], slice[4])
		end
		image.Position = UDim2.fromOffset(-spread, -spread + festiveTheme.shadowDrop * k)
		image.Size = UDim2.new(1, 2 * spread, 1, 2 * spread)
		image.SliceScale = fitSlice(
			skinTheme.sliceScale * k,
			shadow.AbsoluteSize.X + 2 * spread,
			shadow.AbsoluteSize.Y + 2 * spread,
			info
		)
		layers[1].shown = 1
		if shadow.Visible then
			shadow.BackgroundTransparency = 1
		end
	end
	shadow:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyShadowSkin)
	watchCompact(frame, applyShadowSkin)
	UiSkins.onReady(function()
		if frame.Parent ~= nil then
			applyShadowSkin()
		end
	end, frame)
	UiKit.festive(frame, { garland = options == nil or options.garland ~= false })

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

function UiKit.hitArea(parent: Instance, name: string): TextButton
	local area = Instance.new("TextButton")
	area.Name = name
	area.Text = ""
	area.BackgroundTransparency = 1
	area.BorderSizePixel = 0
	area.AutoButtonColor = false
	area.Size = UDim2.fromScale(1, 1)
	area.Parent = parent
	return area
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

-- CM2-HUDSIGN: the free part of Roblox's top-bar row, in gui x.
local function topbarOf(gui: ScreenGui): UiTheme.Topbar
	local inset = GuiService.TopbarInset
	local x0 = gui.AbsolutePosition.X
	return {
		rise = inset.Max.Y,
		left = inset.Min.X - x0,
		right = inset.Max.X - x0,
	}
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
	local topbar = topbarOf(gui)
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
			if not scrolls and not UiTheme.onScreen(guiBox, topbar, box, 1) then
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

-- CM2-PLAQUE: every visible title plaque must hold its drawn text and icon and stay clear of the close X.
local function probePlaques(gui: ScreenGui, problems: { string }): number
	local image = UiSkins.content("plaque")
	if image == nil then
		return 0
	end
	local checked = 0
	for _, skin in ipairs(gui:GetDescendants()) do
		if
			not (
				skin:IsA("ImageLabel")
				and skin.Name == "Skin"
				and skin.Image == image
				and skin.AbsoluteSize.X > 0
				and skin.AbsoluteSize.Y > 0
				and not isHidden(skin)
			)
		then
			continue
		end
		local host = skin.Parent
		if not (host and host:IsA("GuiObject")) then
			continue
		end
		local drawer: Instance? = host:FindFirstChild("PlaqueText") or host:FindFirstChild("KitText")
		if drawer == nil and (host:IsA("TextLabel") or host:IsA("TextButton")) then
			drawer = host
		end
		if not (drawer and (drawer:IsA("TextLabel") or drawer:IsA("TextButton"))) then
			continue
		end
		local label = drawer :: TextLabel
		if label.Text == "" or label.TextTransparency >= 1 then
			continue
		end
		checked += 1
		local pad = { left = 0, right = 0, top = 0, bottom = 0 }
		for _, child in ipairs(label:GetChildren()) do
			if child:IsA("UIPadding") then
				pad.left += child.PaddingLeft.Offset
				pad.right += child.PaddingRight.Offset
				pad.top += child.PaddingTop.Offset
				pad.bottom += child.PaddingBottom.Offset
			end
		end
		local text = UiTheme.textExtent(
			localBox(label, gui),
			pad,
			label.TextBounds.X,
			label.TextBounds.Y,
			label.TextXAlignment.Name,
			label.TextYAlignment.Name
		)
		local icon: UiTheme.Box? = nil
		local iconItem = label:FindFirstChild("IconBadge") or label:FindFirstChild("Icon")
		if iconItem and iconItem:IsA("GuiObject") and not isHidden(iconItem) then
			icon = localBox(iconItem, gui)
		end
		local close: UiTheme.Box? = nil
		local window = if host:FindFirstChild("Open") then host else findWindow(host)
		if window then
			for _, item in ipairs(window:GetDescendants()) do
				if
					item:IsA("GuiButton")
					and item:GetAttribute("KitKind") == "close"
					and not isHidden(item)
					and item.AbsoluteSize.X > 0
					and item.AbsoluteSize.Y > 0
				then
					close = localBox(item, gui)
					break
				end
			end
		end
		local plaqueBox = localBox(skin, gui)
		local kind = UiTheme.plaqueProblem(plaqueBox, text, icon, not label.TextFits, close)
		if kind and #problems < PROBE_MAX_PROBLEMS then
			table.insert(
				problems,
				string.format(
					"%s plaque %s text %s in %s",
					probeName(label),
					kind,
					probeNumbers(text),
					probeNumbers(plaqueBox)
				)
			)
		end
	end
	return checked
end

local function probe(path: string): { [string]: any }
	local playerGui = (Players.LocalPlayer :: Player):FindFirstChild("PlayerGui")
	if not playerGui then
		return { ok = false, error = "NotFound" }
	end
	local problems: { string } = {}
	local checked = 0
	local strokeChecked = 0
	local plaqueChecked = 0
	local railLeft: number? = nil
	for _, gui in ipairs(playerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled and (path == "" or gui.Name == path) then
			local guiChecked, guiStrokes = probeGui(gui, problems)
			checked += guiChecked
			strokeChecked += guiStrokes
			plaqueChecked += probePlaques(gui, problems)
			if gui.Name == "HudRailUI" then
				railLeft = probeRail(gui, problems)
			end
		end
	end
	-- Reading for the HUD (bottom of the pill stack); independent of the path filter.
	local pillsBottom: number? = nil
	local market = playerGui:FindFirstChild("ChristmasMarketUI")
	local hud = market and market:FindFirstChild("Hud")
	if market and market:IsA("ScreenGui") and hud then
		for _, pill in ipairs(hud:GetChildren()) do
			if pill:IsA("GuiObject") and string.sub(pill.Name, -4) == "Pill" and not isHidden(pill) then
				local b = localBox(pill, market)
				pillsBottom = math.max(pillsBottom or (b.y + b.h), b.y + b.h)
			end
		end
	end
	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.zero
	return {
		ok = true,
		checked = checked,
		strokeChecked = strokeChecked,
		plaqueChecked = plaqueChecked,
		problems = problems,
		railLeft = railLeft,
		pillsBottom = pillsBottom,
		viewport = { math.round(size.X), math.round(size.Y) },
	}
end

-- CM2-UIOPEN: Studio-only actions that other client scripts own (the Lot Manager lives in
-- UiController); they register here and run through the StudioUiHook.
local studioActions: { [string]: (arg: string) -> { [string]: any } } = {}

function UiKit.setStudioAction(action: string, run: (arg: string) -> { [string]: any })
	if RunService:IsStudio() then
		studioActions[action] = run
	end
end

local function studioHook(action: string, path: string, state: string?): { [string]: any }
	if action == "probe" then
		return probe(path)
	elseif action == "skins" then
		return UiSkins.report()
	elseif action == "skinsretry" then
		return UiSkins.studioForceRetry()
	elseif
		studioActions[action] ~= nil
		or action == "openmanager"
		or action == "usecomputer"
		or action == "trail"
		or action == "firstsale"
		or action == "goalcard"
	then
		local run = studioActions[action]
		if not run then
			return { ok = false, errorCode = "NotReady" }
		end
		return run(path)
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
	value.TextColor3 = colors.Muted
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

-- CM2-SHOPAPPEAL-a: client signals of the offer popup. Each list holds its listeners; a listener runs in its
-- own thread, so an error in one never breaks the caller.
local shortfallListeners: { () -> () } = {}
local shopRequestListeners: { (category: string?) -> () } = {}
local offerMomentListeners: { (trigger: string) -> () } = {}
-- CM2-SHOPAPPEAL-c: the purchase celebration's "Place it now" and "Order it now".
local decorPlaceListeners: { (itemId: string?) -> () } = {}
local supplierListeners: { () -> () } = {}
-- CM2-AUDITFIX1c: client-side centre toasts by string key (WorldLabels shows them).
local localToastListeners: { (key: string) -> () } = {}
-- CM2-AUDITFIX1c Amendment 2: the empty crate's "Buy decor" opens the decor shop (also with the computer closed).
local decorShopListeners: { () -> () } = {}

local function addListener<T>(list: { T }, listener: T): () -> ()
	table.insert(list, listener)
	return function()
		local index = table.find(list, listener)
		if index then
			table.remove(list, index)
		end
	end
end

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
	-- CM2-SHOPAPPEAL-a: every "Not enough cash" tells the Get cash button.
	if response.errorCode == "InsufficientFunds" then
		UiKit.noteShortfall()
	end
	return response
end

-- CM2-POLISH A2 (F3a): a "Not enough cash" seen on the client (a cash-locked tap or an
-- InsufficientFunds answer) shows the Get cash button.
function UiKit.noteShortfall()
	for _, listener in ipairs(table.clone(shortfallListeners)) do
		task.spawn(listener)
	end
end

-- Called after any request answered InsufficientFunds; returns its remover.
function UiKit.onShortfall(fn: () -> ()): () -> ()
	return addListener(shortfallListeners, fn)
end

-- Asks the Robux shop to open (or, when open, to jump) on `category`.
function UiKit.requestShop(category: string?)
	for _, listener in ipairs(table.clone(shopRequestListeners)) do
		task.spawn(listener, category)
	end
end

function UiKit.onShopRequested(fn: (category: string?) -> ()): () -> ()
	return addListener(shopRequestListeners, fn)
end

-- A client-noted offer moment (for example OrderList) for the offer popup.
function UiKit.noteOfferMoment(trigger: string)
	for _, listener in ipairs(table.clone(offerMomentListeners)) do
		task.spawn(listener, trigger)
	end
end

function UiKit.onOfferMoment(fn: (trigger: string) -> ()): () -> ()
	return addListener(offerMomentListeners, fn)
end

-- CM2-SHOPAPPEAL-c: asks the decor crate to place `itemId` (nil: open the crate).
function UiKit.requestDecorPlace(itemId: string?)
	for _, listener in ipairs(table.clone(decorPlaceListeners)) do
		task.spawn(listener, itemId)
	end
end

function UiKit.onDecorPlaceRequested(fn: (string?) -> ()): () -> ()
	return addListener(decorPlaceListeners, fn)
end

-- CM2-SHOPAPPEAL-c: asks the lot manager to open the Tree Supplier (only while at the computer).
function UiKit.requestSupplier()
	for _, listener in ipairs(table.clone(supplierListeners)) do
		task.spawn(listener)
	end
end

function UiKit.onSupplierRequested(fn: () -> ()): () -> ()
	return addListener(supplierListeners, fn)
end

-- CM2-AUDITFIX1c Amendment 2: asks the decor shop to open.
function UiKit.requestDecorShop()
	for _, listener in ipairs(table.clone(decorShopListeners)) do
		task.spawn(listener)
	end
end

function UiKit.onDecorShopRequested(fn: () -> ()): () -> ()
	return addListener(decorShopListeners, fn)
end

-- CM2-AUDITFIX1c: asks the centre toast to show the localized text of `key` (no server round trip).
function UiKit.showLocalToast(key: string)
	for _, listener in ipairs(table.clone(localToastListeners)) do
		task.spawn(listener, key)
	end
end

function UiKit.onLocalToast(fn: (key: string) -> ()): () -> ()
	return addListener(localToastListeners, fn)
end

-- Layout ------------------------------------------------------------------------------------

-- Calls the callback now and on every size change of the safe area.
function UiKit.onLayout(gui: ScreenGui, callback: (UiTheme.Metrics) -> ()): RBXScriptConnection
	local function apply()
		local size = gui.AbsoluteSize
		local m = UiTheme.metrics(size.X, size.Y, topbarOf(gui))
		-- CM2-VIBE4d: festive chrome and icons read the compact state from the ScreenGui.
		gui:SetAttribute("KitCompact", m.compact)
		callback(m)
	end
	apply()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(apply)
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
-- CM2-LAYOUT5 A2: the action tiles hide only for the base layer, not for the HUD hide behind dialogs.
local tilesBaseHidden = false
-- CM2-UIHALF: the tap area (>= HitMin square, over the tile) of each rail and action tile, and the folders that hold them.
local tapAreas: { [GuiButton]: TextButton } = {}
local railTapFolder: Folder? = nil
local actionTapFolder: Folder? = nil
-- Non-rendering parent for the computer buttons of the page that is not shown (their own
-- Visible stays as the owner set it).
local railStash = Instance.new("Folder")
railStash.Name = "ComputerStash"

-- CM2-VIBE4e: the modal that is open marks the rail button of the same feature.
local MODAL_RAIL: { [string]: string } = {
	LotManager = "LotManagerButton",
	Shop = "ShopButton",
	Quests = "QuestsButton",
	Event = "EventButton",
	Advent = "AdventButton",
	Team = "TeamButton",
	Finder = "FinderButton",
	Music = "MusicButton",
	Decor = "DecorButton", -- CM2-DECO1
}
local railActiveState: { [TextButton]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Icon and snow cap of one rail button for the current compact state (idempotent).
local function styleRailButton(railButton: TextButton, compact: boolean)
	local icon = railButton:GetAttribute("RailIcon")
	if type(icon) ~= "string" then
		return
	end
	UiKit.setIcon(railButton, icon, "left", compact, "Sand")
	UiKit.snowCap(
		railButton,
		UiTheme.TileSnowHeight * (if compact then skinTheme.compactDecor else 1),
		if compact then 0 else festiveTheme.snowOverhang,
		"cap"
	)
end

-- CM2-UIREF-HUD: a rail button in the left tile column. A square tile stacks a round badge over its label, a
-- wide one puts the badge left of it (mockup #s3 / #p3). Idempotent per shape and compact state (TileStyle).
local function tileSpec(compact: boolean)
	return if compact then UiTheme.HudTiles.compact else UiTheme.HudTiles.regular
end

-- CM2-UIHALF: a tap area over `button`: it forwards the press to the button's handlers while the button is
-- visible and drives the button's hover and press states. Selectable = false keeps gamepad focus on the button.
local function addTapArea(folder: Folder, button: TextButton)
	local area = UiKit.hitArea(folder, button.Name .. "Tap")
	area.Size = UDim2.fromOffset(0, 0)
	area.Selectable = false
	area.ZIndex = zLayer.icon + 1
	area.Visible = false
	tapAreas[button] = area
	button.Destroying:Once(function()
		tapAreas[button] = nil
	end)
	UiKit.onActivated(area, function(...)
		if button.Visible then
			for _, handler in ipairs(table.clone(handlers[button] or {})) do
				handler(...)
			end
		end
	end)
	bindInteraction(button, area)
end

-- Places the tap area of `button` over `b` (a box in the area's parent), or hides it with nil.
local function placeTapArea(button: GuiButton, b: UiTheme.Box?)
	local area = tapAreas[button]
	if not area then
		return
	end
	if b then
		local hb = UiTheme.hitBox(b)
		area.Position = UDim2.fromOffset(hb.x, hb.y)
		area.Size = UDim2.fromOffset(hb.w, hb.h)
	end
	area.Visible = b ~= nil
end

-- CM2-GOALPOP: the "!" badge sits at the tile's top-right corner; UIPadding moves children too, so it steps back
-- out of the top padding.
local function placeAlert(railButton: TextButton)
	local alert = railButton:FindFirstChild("AlertBadge")
	if not (alert and alert:IsA("GuiObject")) then
		return
	end
	local pad = railButton:FindFirstChild("TileInset")
	local padTop = if pad and pad:IsA("UIPadding") then pad.PaddingTop.Offset else 0
	alert.Position = UDim2.new(1, -UiTheme.RailAlert.inset, 0, UiTheme.RailAlert.inset - padTop)
end

local function styleTile(railButton: TextButton, shape: string, compact: boolean)
	local styleKey = `{shape}:{compact}`
	if railButton:GetAttribute("TileStyle") == styleKey then
		return
	end
	railButton:SetAttribute("TileStyle", styleKey)
	UiKit.clearIcon(railButton)
	local ownPad = railButton:FindFirstChild("IconInset")
	if ownPad then
		ownPad:Destroy()
	end
	railButton:SetAttribute("IconOwnPad", nil)
	local old = railButton:FindFirstChild("Badge")
	if old then
		old:Destroy()
	end
	local menuArt = railButton:FindFirstChild("TileArt")
	if menuArt then
		menuArt:Destroy()
	end
	local c = tileSpec(compact)
	local wide = shape == "Wide"
	local pad = railButton:FindFirstChild("TileInset")
	if not (pad and pad:IsA("UIPadding")) then
		pad = Instance.new("UIPadding")
		pad.Name = "TileInset"
		pad.Parent = railButton
	end
	local padTop = if wide then 0 else c.badgeTop + c.badge + 2
	local padLeft = if wide then 2 * c.widePad + c.wideBadge else 0
	pad.PaddingTop = UDim.new(0, padTop)
	pad.PaddingLeft = UDim.new(0, padLeft)
	pad.PaddingBottom = UDim.new(0, 0)
	pad.PaddingRight = UDim.new(0, 0)
	local icon = railButton:GetAttribute("RailIcon")
	if type(icon) == "string" then
		local badge =
			UiKit.iconBadge(railButton, icon, if wide then c.wideBadge else c.badge, if wide then "Red" else "Gold")
		-- UIPadding moves children too, so the badge steps back out of it.
		if wide then
			badge.AnchorPoint = Vector2.new(0, 0.5)
			badge.Position = UDim2.new(0, c.widePad - padLeft, 0.5, 0)
		else
			badge.AnchorPoint = Vector2.new(0.5, 0)
			badge.Position = UDim2.new(0.5, 0, 0, c.badgeTop - padTop)
		end
	end
	local textSize = if wide then c.wideText else c.text
	railButton.TextSize = textSize
	railButton.TextColor3 = colors.DarkText
	railButton.TextXAlignment = if wide then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	railButton.TextYAlignment = Enum.TextYAlignment.Center
	local limit = railButton:FindFirstChild("RailTextLimit")
	if limit and limit:IsA("UITextSizeConstraint") then
		limit.MaxTextSize = textSize
		limit.MinTextSize = UiTheme.HudTextMin
	end
	UiKit.snowCap(
		railButton,
		UiTheme.TileSnowHeight * (if compact then skinTheme.compactDecor else 1),
		if compact then 0 else festiveTheme.snowOverhang,
		"cap"
	)
	placeAlert(railButton)
end

-- CM2-GOALPOP: shows or hides the red "!" badge on a rail tile (made on the first call).
-- CM2-AUDITFIX1c: `text` (a count) replaces the "!" when given.
function UiKit.railAlert(railButton: TextButton, shown: boolean, text: string?)
	local existing = railButton:FindFirstChild("AlertBadge")
	local alert: TextLabel
	if existing and existing:IsA("TextLabel") then
		alert = existing
	else
		local config = UiTheme.RailAlert
		alert = Instance.new("TextLabel")
		alert.Name = "AlertBadge"
		alert.AutoLocalize = false
		alert.AnchorPoint = Vector2.new(1, 0)
		alert.Size = UDim2.fromOffset(config.size, config.size)
		alert.BackgroundColor3 = colors.Red
		alert.BorderSizePixel = 0
		alert.TextColor3 = colors.Snow
		alert.FontFace = UiTheme.fontFace("Title")
		alert.TextSize = config.text
		alert.Active = false
		alert.Interactable = false
		alert.ZIndex = zLayer.icon + 2
		UiKit.corner(alert, config.size // 2)
		alert.Parent = railButton
		placeAlert(railButton)
	end
	alert.Text = text or UiKit.localized("questsNewBadge")
	alert.Visible = shown
end

-- CM2-KID2: the lot computer tray (UiTheme.ComputerPage). computerNav holds the kit's own Settings, Close
-- and Back buttons.
local computerTray: Frame? = nil
local computerNav: { TextButton } = {}
local computerOpen = false
local computerPage = "Main"
local computerNotified = false
local computerListeners: { (open: boolean) -> () } = {}

local function markRailButton(railButton: TextButton, active: boolean)
	if railActiveState[railButton] ~= active then
		railActiveState[railButton] = active
		UiKit.setFill(railButton, if active then colors.Selected else colors.Panel)
		UiKit.setSelected(railButton, active)
		if railButton:GetAttribute("IconName") ~= nil then
			UiKit.setIconAccent(railButton, active)
		end
	end
end

-- Active rail button (its modal is open): Selected fill, thick outline and the accent badge.
local function applyRailActive()
	local held = UiKit.heldModal()
	local activeName = if held then MODAL_RAIL[held] else nil
	for _, railButton in ipairs(railButtons) do
		markRailButton(railButton, activeName ~= nil and railButton.Name == activeName)
	end
end

local function sortRail(list: { TextButton })
	table.sort(list, function(a, b)
		if a.LayoutOrder ~= b.LayoutOrder then
			return a.LayoutOrder < b.LayoutOrder
		end
		return a.Name < b.Name
	end)
end

-- CM2-PCMENU: the buttons of the lot computer menu window (UiTheme.computerMenuLayout): a square tile with the
-- icon badge (or the tile art) over its label.
local tileArtBound: { [TextButton]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Shows the tile art of `button` where its piece is ready, else the icon badge.
local function applyTileArt(button: TextButton)
	local name = UiTheme.computerTileArt(button.Name, UiAssets.Pieces)
	local content = if name then UiSkins.content(name) else nil
	local art = button:FindFirstChild("TileArt")
	if art and art:IsA("ImageLabel") then
		art.Visible = content ~= nil
		art.Image = content or ""
		art.ImageColor3 = colors.ArtTint
	end
	local badge = button:FindFirstChild("Badge")
	if badge and badge:IsA("GuiObject") then
		badge.Visible = content == nil
	end
	if not tileArtBound[button] then
		tileArtBound[button] = true
		UiSkins.onReady(function()
			applyTileArt(button)
		end, button)
	end
end

-- Idempotent per tile size and compact state (TileStyle "Menu:<tile>:<compact>").
local function styleMenuTile(button: TextButton, menu: UiTheme.ComputerMenuLayout, compact: boolean)
	local styleKey = `Menu:{menu.tile}:{compact}`
	if button:GetAttribute("TileStyle") == styleKey then
		return
	end
	button:SetAttribute("TileStyle", styleKey)
	UiKit.clearIcon(button)
	for _, partName in ipairs({ "IconInset", "Badge", "TileArt" }) do
		local part = button:FindFirstChild(partName)
		if part then
			part:Destroy()
		end
	end
	button:SetAttribute("IconOwnPad", nil)
	local pad = button:FindFirstChild("TileInset")
	if not (pad and pad:IsA("UIPadding")) then
		pad = Instance.new("UIPadding")
		pad.Name = "TileInset"
		pad.Parent = button
	end
	pad.PaddingTop = UDim.new(0, menu.labelTop)
	pad.PaddingBottom = UDim.new(0, UiTheme.ComputerMenu.labelPad)
	pad.PaddingLeft = UDim.new(0, 4)
	pad.PaddingRight = UDim.new(0, 4)
	-- UIPadding moves children too, so the icon and the art step back out of it.
	local iconPosition = UDim2.new(0.5, 0, 0, menu.iconTop - menu.labelTop)
	local icon = button:GetAttribute("RailIcon")
	if type(icon) == "string" then
		local badge = UiKit.iconBadge(button, icon, menu.icon, "Gold")
		badge.AnchorPoint = Vector2.new(0.5, 0)
		badge.Position = iconPosition
	end
	local art = Instance.new("ImageLabel")
	art.Name = "TileArt"
	art.BackgroundTransparency = 1
	art.BorderSizePixel = 0
	art.ScaleType = Enum.ScaleType.Fit
	art.AnchorPoint = Vector2.new(0.5, 0)
	art.Position = iconPosition
	art.Size = UDim2.fromOffset(menu.icon, menu.icon)
	art.ZIndex = zLayer.icon
	art.Active = false
	art.Interactable = false
	art.Visible = false
	art.Parent = button
	button.TextSize = menu.text
	button.TextColor3 = colors.DarkText
	button.TextXAlignment = Enum.TextXAlignment.Center
	button.TextYAlignment = Enum.TextYAlignment.Center
	local limit = button:FindFirstChild("RailTextLimit")
	if limit and limit:IsA("UITextSizeConstraint") then
		limit.MaxTextSize = menu.text
		limit.MinTextSize = UiTheme.HudTextMin
	end
	UiKit.snowCap(
		button,
		UiTheme.TileSnowHeight * (if compact then skinTheme.compactDecor else 1),
		if compact then 0 else festiveTheme.snowOverhang,
		"cap"
	)
	applyTileArt(button)
end

local function placeMenuTiles(list: { TextButton }, menu: UiTheme.ComputerMenuLayout, compact: boolean)
	for index, button in ipairs(list) do
		local b = menu.tiles[index]
		button.Position = UDim2.fromOffset(b.x, b.y)
		button.Size = UDim2.fromOffset(b.w, b.h)
		button.TextScaled = true
		placeTapArea(button, nil)
		styleMenuTile(button, menu, compact)
	end
end

-- The buttons of the left tile column (CM2-UIREF-HUD).
local function placeRailButtons(list: { TextButton }, boxes: { UiTheme.Box }, compact: boolean)
	for index, railButton in ipairs(list) do
		local b = boxes[index]
		railButton.Position = UDim2.fromOffset(b.x, b.y)
		railButton.Size = UDim2.fromOffset(b.w, b.h)
		styleTile(railButton, if railButton:GetAttribute("TileShape") == "Wide" then "Wide" else "Square", compact)
		railButton.TextScaled = true
	end
end

-- CM2-UIREF-HUD: the action tiles in a centred row at the bottom (UiKit.addActionTile).
type ActionTile = { button: TextButton, keyCap: TextLabel, key: Enum.KeyCode?, iconName: string }
local actionTiles: { ActionTile } = {}
local actionFrame: Frame? = nil

-- CM2-LAYOUT5 R1: the row stays visible under light panels (ModalCoordinator.Light); a panel still draws over it.
local function actionTilesShown(): boolean
	return ModalCoordinator.actionTilesVisible(tilesBaseHidden, UiKit.heldModal(), computerOpen)
end

function UiKit.actionTilesShown(): boolean
	return actionTilesShown()
end

-- CM2-LAYOUT5 R2: outside taps that closed a light panel or the computer tray (Studio probe).
local outsideCloses = 0
type OutsidePress = { position: Vector3, held: string?, computer: boolean }
local outsidePresses: { [any]: OutsidePress } = {}

function UiKit.outsideCloseCount(): number
	return outsideCloses
end

-- CM2-LAYOUT5 A3 D1: modes that hold the world's ProximityPrompts off (prompt buttons near the lot took their
-- clicks). The service flag has no other writer; each holder sets its key on entry and clears it on exit.
local promptHolds: { [string]: boolean } = {}

function UiKit.holdPrompts(key: string, held: boolean)
	promptHolds[key] = if held then true else nil
	ProximityPromptService.Enabled = ModalCoordinator.promptsEnabled(promptHolds)
end

function UiKit.promptsEnabled(): boolean
	return ModalCoordinator.promptsEnabled(promptHolds)
end

local function updateKeyCaps(compact: boolean)
	local keyboard = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	for _, tile in ipairs(actionTiles) do
		tile.keyCap.Visible = tile.key ~= nil and tileSpec(compact).key > 0 and keyboard
	end
end

local function styleActionTile(tile: ActionTile, compact: boolean)
	local button = tile.button
	local styleKey = tostring(compact)
	if button:GetAttribute("TileStyle") == styleKey then
		return
	end
	button:SetAttribute("TileStyle", styleKey)
	local c = tileSpec(compact)
	local old = button:FindFirstChild("Badge")
	if old then
		old:Destroy()
	end
	local edge = math.floor(c.actionHeight * 0.08)
	local pad = button:FindFirstChild("TileInset")
	if not (pad and pad:IsA("UIPadding")) then
		pad = Instance.new("UIPadding")
		pad.Name = "TileInset"
		pad.Parent = button
	end
	pad.PaddingBottom = UDim.new(0, edge)
	local badge = UiKit.iconBadge(button, tile.iconName, c.actionBadge, "Sand", "Wood")
	badge.AnchorPoint = Vector2.new(0.5, 0)
	badge.Position = UDim2.new(0.5, 0, 0, edge)
	button.TextSize = c.text
	local cap = tile.keyCap
	cap.Size = UDim2.fromOffset(c.key, c.key)
	cap.Position = UDim2.new(1, c.keyOffset, 0, -c.keyOffset)
	cap.TextSize = math.floor(c.key * 0.55)
	updateKeyCaps(compact)
end

local function applyActionTiles(m: UiTheme.Metrics)
	local frame = actionFrame
	if not frame then
		return
	end
	local visible: { ActionTile } = {}
	for _, tile in ipairs(actionTiles) do
		if tile.button.Visible then
			table.insert(visible, tile)
		end
	end
	table.sort(visible, function(a, b)
		if a.button.LayoutOrder ~= b.button.LayoutOrder then
			return a.button.LayoutOrder < b.button.LayoutOrder
		end
		return a.button.Name < b.button.Name
	end)
	local boxes = UiTheme.actionTileLayout(m, #visible)
	for index, tile in ipairs(visible) do
		local b = boxes[index]
		tile.button.Position = UDim2.fromOffset(b.x, b.y)
		tile.button.Size = UDim2.fromOffset(b.w, b.h)
		placeTapArea(tile.button, b)
	end
	for _, tile in ipairs(actionTiles) do
		if not tile.button.Visible then
			placeTapArea(tile.button, nil)
		end
		styleActionTile(tile, m.compact)
	end
	updateKeyCaps(m.compact)
	frame.Visible = actionTilesShown()
end

local function applyRail()
	local frame, m = railFrame, railMetrics
	local tray = computerTray
	if not (frame and m and tray) then
		return
	end
	if railHidden and computerOpen then
		computerOpen = false
		computerPage = "Main"
	end
	local ready = (Players.LocalPlayer :: Player):GetAttribute("CompanyReady") == true
	local visible: { TextButton } = {}
	local visibleTray: { TextButton } = {}
	for _, list in { railButtons, computerNav } do
		for _, railButton in ipairs(list) do
			local page = UiTheme.ComputerPage[railButton.Name]
			local parent: Instance = frame
			if page and not (not ready and railButton:GetAttribute("RailUntilReady") == true) then
				parent = if page == computerPage then tray else railStash
			end
			railButton.Parent = parent
			if railButton.Visible then
				if parent == frame then
					table.insert(visible, railButton)
				elseif parent == tray then
					table.insert(visibleTray, railButton)
				end
			end
		end
	end
	sortRail(visible)
	sortRail(visibleTray)
	local shapes: { string } = {}
	for index, railButton in ipairs(visible) do
		shapes[index] = if railButton:GetAttribute("TileShape") == "Wide" then "Wide" else "Square"
	end
	local column = UiTheme.tileColumnLayout(m, shapes)
	-- The frame is the column grown by RailInset per side, so the tiles' strokes and snow caps stay inside it.
	local inset = UiTheme.RailInset
	local tiles: { UiTheme.Box } = {}
	for index, tile in ipairs(column.tiles) do
		tiles[index] = { x = tile.x + inset, y = tile.y + inset, w = tile.w, h = tile.h }
	end
	frame.Position = UDim2.fromOffset(column.column.x - inset, column.column.y - inset)
	frame.Size = UDim2.fromOffset(column.column.w + 2 * inset, column.column.h + 2 * inset)
	frame.ScrollingEnabled = false
	frame.CanvasSize = UDim2.fromOffset(column.column.w + 2 * inset, column.column.h + 2 * inset)
	frame.CanvasPosition = Vector2.zero
	frame.Visible = not railHidden and not computerOpen
	placeRailButtons(visible, tiles, m.compact)
	local placed: { [GuiButton]: boolean } = {}
	for index, railButton in ipairs(visible) do
		placed[railButton] = true
		placeTapArea(railButton, tiles[index])
	end
	for _, railButton in ipairs(railButtons) do
		if not placed[railButton] then
			placeTapArea(railButton, nil)
		end
	end
	for _, railButton in ipairs(computerNav) do
		placeTapArea(railButton, nil)
	end
	local menu = UiTheme.computerMenuLayout(m, #visibleTray)
	tray.Position = UDim2.fromOffset(menu.panel.x, menu.panel.y)
	tray.Size = UDim2.fromOffset(menu.panel.w, menu.panel.h)
	local title = tray:FindFirstChild("Title")
	if title and title:IsA("GuiObject") then
		title.Position = UDim2.fromOffset(menu.title.x, menu.title.y)
		title.Size = UDim2.fromOffset(menu.title.w, menu.title.h)
	end
	placeMenuTiles(visibleTray, menu, m.compact)
	tray.Visible = computerOpen and not railHidden
	applyRailActive()
	applyActionTiles(m)
	if computerNotified ~= computerOpen then
		computerNotified = computerOpen
		if computerOpen then
			ContextActionService:BindActionAtPriority("CM2ComputerClose", function(_, state)
				if state == Enum.UserInputState.Begin then
					UiKit.setComputerOpen(false)
					return Enum.ContextActionResult.Sink
				end
				return Enum.ContextActionResult.Pass
			end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
		else
			ContextActionService:UnbindAction("CM2ComputerClose")
		end
		for _, listener in ipairs(table.clone(computerListeners)) do
			listener(computerOpen)
		end
	end
end

function UiKit.setComputerOpen(open: boolean)
	if computerOpen == open then
		return
	end
	computerOpen = open
	computerPage = "Main"
	applyRail()
end

function UiKit.isComputerOpen(): boolean
	return computerOpen
end

-- CM2-KID2: called after the computer tray opens or closes; returns its remover.
function UiKit.onComputerToggled(listener: (open: boolean) -> ()): () -> ()
	table.insert(computerListeners, listener)
	return function()
		local index = table.find(computerListeners, listener)
		if index then
			table.remove(computerListeners, index)
		end
	end
end

local function makeRailButton(
	frame: GuiObject,
	name: string,
	textKey: string,
	order: number,
	iconName: string?
): TextButton
	local railButton = UiKit.button(frame, name, UiKit.localized(textKey), colors.Panel)
	railButton.LayoutOrder = order
	railButton.FontFace = UiTheme.fontFace("Title")
	railButton.TextSize = UiTheme.TextSize.Body
	local limit = Instance.new("UITextSizeConstraint")
	limit.Name = "RailTextLimit"
	limit.MaxTextSize = UiTheme.TextSize.Small
	limit.MinTextSize = UiTheme.RailTextMin
	limit.Parent = railButton
	railButton:SetAttribute("RailIcon", iconName)
	if iconName ~= nil then
		local m = railMetrics
		styleRailButton(railButton, m ~= nil and m.compact)
	end
	railButton.Visible = false
	local folder = railTapFolder
	if folder then
		addTapArea(folder, railButton)
	end
	return railButton
end

-- One of the kit's own computer tray buttons.
local function addComputerNav(
	tray: Frame,
	name: string,
	textKey: string,
	order: number,
	iconName: string?,
	onPress: () -> ()
)
	local navButton = makeRailButton(tray, name, textKey, order, iconName)
	navButton.Visible = true
	table.insert(computerNav, navButton)
	UiKit.onActivated(navButton, onPress)
end

local function showComputerPage(page: string)
	computerPage = page
	applyRail()
end

-- CM2-SHOPAPPEAL-b: the HUD "+" next to the cash pill (UiController creates it).
local cashPlusButton: GuiObject? = nil
function UiKit.setCashPlus(button: GuiObject?)
	cashPlusButton = button
end

-- CM2-GAMEPAD: the rail, the action tiles and the computer tray (nil until the rail is built);
-- CM2-SHOPAPPEAL-b: and the HUD "+" (nil until UiController sets it).
function UiKit.hudFrames(): { rail: GuiObject?, tiles: GuiObject?, tray: GuiObject?, cashPlus: GuiObject? }
	return { rail = railFrame, tiles = actionFrame, tray = computerTray, cashPlus = cashPlusButton }
end

-- CM2-GAMEPAD Amendment 2: the screen rect of the visible action tiles (min corner, max corner); nil when none.
function UiKit.actionTilesRect(): (Vector2?, Vector2?)
	local low: Vector2? = nil
	local high: Vector2? = nil
	for _, tile in ipairs(actionTiles) do
		local button = tile.button
		if button.Visible then
			local position = button.AbsolutePosition
			local corner = position + button.AbsoluteSize
			low = if low then low:Min(position) else position
			high = if high then high:Max(corner) else corner
		end
	end
	return low, high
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
	local railTaps = Instance.new("Folder")
	railTaps.Name = "TapAreas"
	railTaps.Parent = frame
	railTapFolder = railTaps
	local tray = Instance.new("Frame")
	tray.Name = "ComputerTray"
	tray.BackgroundColor3 = colors.Panel
	tray.BorderSizePixel = 0
	tray.Active = true
	tray.Visible = false
	tray.Parent = gui
	computerTray = tray
	UiKit.window(tray)
	UiKit.padding(tray, 12)
	local trayTitle = UiKit.label(tray, "Title", UiKit.localized("computerMenuTitle"), UiTheme.TextSize.Title)
	UiKit.headerBand(trayTitle, "lotmanager", "center")
	local trayClose = UiKit.button(tray, "ComputerCloseButton", UiKit.localized("closeGlyph"), colors.Sand)
	trayClose.AnchorPoint = Vector2.new(1, 0)
	trayClose.Position = UDim2.fromScale(1, 0)
	trayClose.Size = UDim2.fromOffset(UiTheme.ComputerMenu.close, UiTheme.ComputerMenu.close)
	UiKit.setButtonKind(trayClose, "close")
	UiKit.setIcon(trayClose, "close", "left")
	UiKit.cornerClose(trayClose)
	UiKit.onActivated(trayClose, function()
		UiKit.setComputerOpen(false)
	end)
	local actions = Instance.new("Frame")
	actions.Name = "ActionTiles"
	actions.BackgroundTransparency = 1
	actions.BorderSizePixel = 0
	-- Active false and no background: the full-screen frame does not sink world clicks. Never set
	-- Interactable false here: it would disable the action tiles inside (CM2-LAYOUTFIX F1).
	actions.Active = false
	actions.Size = UDim2.fromScale(1, 1)
	actions.Visible = false
	actions.Parent = gui
	actionFrame = actions
	local actionTaps = Instance.new("Folder")
	actionTaps.Name = "TapAreas"
	actionTaps.Parent = actions
	actionTapFolder = actionTaps
	addComputerNav(tray, "ComputerSettingsButton", "computerSettings", 20, "settings", function()
		showComputerPage("Settings")
	end)
	addComputerNav(tray, "ComputerBackButton", "computerBack", 99, "chevronleft", function()
		showComputerPage("Main")
	end)
	local localPlayer = Players.LocalPlayer :: Player
	localPlayer:GetAttributeChangedSignal("CompanyReady"):Connect(function()
		if localPlayer:GetAttribute("CompanyReady") ~= true then
			computerOpen = false
			computerPage = "Main"
		end
		applyRail()
	end)
	UiKit.onModalsChanged(function()
		if computerOpen and UiKit.heldModal() ~= nil then
			UiKit.setComputerOpen(false)
		else
			applyRailActive()
		end
		actions.Visible = actionTilesShown()
	end)
	-- CM2-LAYOUT5 R2: a tap that began on no Active GUI and ended within OutsideTapPixels closes a light
	-- panel or the computer tray. It only calls the close, never a button; the world tap is not consumed.
	local function pressKey(input: InputObject): any
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Touch then
			return input
		elseif kind == Enum.UserInputType.MouseButton1 then
			return Enum.UserInputType.MouseButton1
		end
		return nil
	end
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		local key = pressKey(input)
		if key == nil then
			return
		end
		if processed or UserInputService:GetFocusedTextBox() ~= nil or GuiService.MenuIsOpen then
			outsidePresses[key] = nil
			return
		end
		outsidePresses[key] = { position = input.Position, held = modals.held(), computer = computerOpen }
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		local key = pressKey(input)
		if key == nil then
			return
		end
		local press = outsidePresses[key]
		outsidePresses[key] = nil
		if press == nil or press.held ~= modals.held() or press.computer ~= computerOpen then
			return
		end
		local step = localPlayer:GetAttribute("TutorialStep")
		local action = ModalCoordinator.outsideAction(
			press.held,
			press.computer,
			false,
			(input.Position - press.position).Magnitude,
			step ~= "Done" and step ~= "Skipped"
		)
		if action == "closeComputer" then
			UiKit.setComputerOpen(false)
			outsideCloses += 1
		elseif action == "closeModal" then
			modals.closeAll()
			outsideCloses += 1
		end
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		local m = railMetrics
		if m then
			updateKeyCaps(m.compact)
		end
	end)
	UiKit.onLayout(gui, function(m)
		railMetrics = m
		applyRail()
	end)
	return frame
end

-- Rail slots: 10 LotManagerButton, 20 Shop, 30 Quests, 35 Event, 40 Advent, 50 SavesButton, 60 TeamButton,
-- 70 FinderButton, 80 MusicButton. Buttons start hidden; the owner of a button shows it. Those in
-- UiTheme.ComputerPage sit in the lot computer tray (CM2-KID2).
-- Phones: buttons that do not fit above the thumbstick go right of row 1 (CM2-UVF13).
-- iconName (a UiAssets icon without the "icon_" prefix) puts an icon on the tile; puts an icon badge and snow on the tile.
function UiKit.addRailButton(name: string, textKey: string, order: number, iconName: string?): TextButton
	local frame = ensureRail()
	local railButton = makeRailButton(frame, name, textKey, order, iconName)
	table.insert(railButtons, railButton)
	if UiTheme.ComputerPage[name] then
		UiKit.onActivated(railButton, function()
			UiKit.setComputerOpen(false)
		end)
	end
	railButton:GetPropertyChangedSignal("Visible"):Connect(applyRail)
	applyRail()
	return railButton
end

-- CM2-UIREF-HUD: a square action tile in the centred row at the bottom of the screen (order sorts the row).
-- It starts hidden; its owner shows it. A key cap sits on its corner while the preferred input is a keyboard.
function UiKit.addActionTile(
	name: string,
	textKey: string,
	order: number,
	iconName: string,
	key: Enum.KeyCode?
): TextButton
	ensureRail()
	local frame = actionFrame :: Frame
	local button = UiKit.button(frame, name, UiKit.localized(textKey), colors.Panel)
	UiKit.setButtonKind(button, "card")
	button.LayoutOrder = order
	button.FontFace = UiTheme.fontFace("Title")
	button.TextColor3 = colors.DarkText
	button.TextYAlignment = Enum.TextYAlignment.Bottom
	button.Visible = false
	local cap = Instance.new("TextLabel")
	cap.Name = "KeyCap"
	cap.AutoLocalize = false
	cap.AnchorPoint = Vector2.new(1, 0)
	cap.BackgroundColor3 = colors.Pine
	cap.BorderSizePixel = 0
	cap.TextColor3 = colors.Snow
	cap.FontFace = UiTheme.fontFace("Title")
	cap.ZIndex = zLayer.icon + 1
	cap.Active = false
	cap.Interactable = false
	cap.Visible = false
	if key ~= nil then
		local keyText = UserInputService:GetStringForKeyCode(key)
		cap.Text = if keyText ~= "" then keyText else key.Name
	end
	UiKit.corner(cap, 10)
	cap.Parent = button
	local folder = actionTapFolder
	if folder then
		addTapArea(folder, button)
	end
	table.insert(actionTiles, { button = button, keyCap = cap, key = key, iconName = iconName })
	button:GetPropertyChangedSignal("Visible"):Connect(applyRail)
	applyRail()
	return button
end

-- Runs the handlers of a rail button as a press would (the reminder cards use it); no-op when the button is
-- missing or hidden.
function UiKit.pressRail(name: string)
	for _, railButton in ipairs(railButtons) do
		if railButton.Name == name then
			if railButton.Parent == railFrame then
				if isHidden(railButton) then
					return
				end
			elseif computerTray ~= nil and railButton.Parent == computerTray then
				if not (computerOpen and railButton.Visible) then
					return
				end
			else
				return
			end
			local list = handlers[railButton]
			if list then
				for _, handler in ipairs(table.clone(list)) do
					handler()
				end
			end
			return
		end
	end
end

-- Hides the whole rail without touching the buttons' own Visible state. `tilesHidden` (CM2-LAYOUT5 A2): whether
-- the action tiles hide too; nil means the same as `hidden`.
function UiKit.setRailHidden(hidden: boolean, tilesHidden: boolean?)
	railHidden = hidden
	tilesBaseHidden = if tilesHidden == nil then hidden else tilesHidden
	applyRail()
end

-- CM2-AUDITFIX1a: one pop-up at a time after the tutorial ------------------------------------

-- os.clock() when the tutorial reached Done or Skipped in this session (nil before; set by Tutorial.client).
local tutorialDoneAtValue: number? = nil

function UiKit.setTutorialDoneAt(t: number)
	tutorialDoneAtValue = t
end

function UiKit.tutorialDoneAt(): number?
	return tutorialDoneAtValue
end

function UiKit.postTutorialPhase(): PostTutorial.Phase
	local player = Players.LocalPlayer :: Player
	return PostTutorial.phase(player:GetAttribute("TutorialStep"), tutorialDoneAtValue, os.clock())
end

-- True while the centre toast (WorldLabels) shows.
function UiKit.centreToastShown(): boolean
	local player = Players.LocalPlayer
	local playerGui = if player then player:FindFirstChild("PlayerGui") else nil
	local gui = if playerGui then playerGui:FindFirstChild("ChristmasMarketNotifications") else nil
	local toast = if gui then gui:FindFirstChild("Toast") else nil
	return toast ~= nil and toast:IsA("GuiObject") and toast.Visible
end

export type PopupEntry = { name: string, at: number }

local POPUP_LOG_MAX = 30
local popupLogEntries: { PopupEntry } = {}

-- Records a shown pop-up (goal card, toast, daily, offer, community) for the Studio hook "popuplog".
function UiKit.markPopup(name: string)
	table.insert(popupLogEntries, { name = name, at = os.clock() })
	while #popupLogEntries > POPUP_LOG_MAX do
		table.remove(popupLogEntries, 1)
	end
end

function UiKit.popupLog(): { PopupEntry }
	local copy: { PopupEntry } = {}
	for i, entry in ipairs(popupLogEntries) do
		copy[i] = { name = entry.name, at = entry.at }
	end
	return copy
end

return UiKit
