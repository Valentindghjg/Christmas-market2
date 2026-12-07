--!strict
-- Localizes server-created world labels and prompts from their attributes, and shows
-- short server notifications (reviews, wrong car, out of reach). Presentation only: every
-- action stays a server-validated prompt or request.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local LabelDeclutter = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LabelDeclutter"))
local DeliverTarget = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DeliverTarget")) -- CM2-HOTFIX1-A
local TreeHeight = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TreeHeight"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local MarketGoods = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MarketGoods")) -- CM2-SEASON2-a
local MarketSeason = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MarketSeason")) -- CM2-SEASON2-a
local DecorShop = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DecorShop")) -- CM2-DECORECON-b A3
local Reviews = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Reviews"))
local PostTutorial = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PostTutorial")) -- CM2-AUDITFIX1a
local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiSkins = require(script.Parent:WaitForChild("UiSkins") :: ModuleScript)
local Effects = require(script.Parent:WaitForChild("Effects") :: ModuleScript)
local VipWindow = require(script.Parent:WaitForChild("VipWindow") :: ModuleScript) -- CM2-HOTFIX1-B

-- The locale rule lives in UiKit (one place for CM2-43).

local function number(instance: Instance, attribute: string): number
	local value = instance:GetAttribute(attribute)
	return if type(value) == "number" then value else 0
end

local function speciesName(speciesId: unknown): string
	return MarketGoods.name(speciesId)
end

local function countdownText(seconds: number): string
	local whole = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

local function localizeLabel(label: TextLabel)
	local kind = label:GetAttribute("LabelKind")
	if kind == "BayFree" then
		label.Text = UiKit.localized("bayFree")
	elseif kind == "BayArriving" then
		label.Text = UiKit.localizedFormat("bayArriving", countdownText(number(label, "ArrivesIn")))
	elseif kind == "BayContents" then
		local total = number(label, "CountSmall") + number(label, "CountMedium") + number(label, "CountLarge")
		local name = speciesName(label:GetAttribute("SpeciesId"))
		if total == 1 then
			label.Text = UiKit.localizedFormat("bayContentsOne", name)
		else
			label.Text = UiKit.localizedFormat("bayContents", name, total)
		end
	elseif kind == "DisplayTree" and label:GetAttribute("Reserved") == true then
		label.Text = UiKit.localized("treeReserved")
	elseif kind == "DisplayTree" and MarketSeason.current() == "Winter" then
		label.Text = UiKit.localizedFormat(
			"goodLabel",
			speciesName(label:GetAttribute("SpeciesId")),
			UiKit.localized("size" .. tostring(label:GetAttribute("SizeId"))),
			number(label, "Price")
		)
	elseif kind == "DisplayTree" then
		label.Text = UiKit.localizedFormat(
			"treeLabel",
			speciesName(label:GetAttribute("SpeciesId")),
			UiKit.localized("size" .. tostring(label:GetAttribute("SizeId"))),
			TreeHeight.feetText(number(label, "HeightTenths")),
			number(label, "Price")
		)
	elseif kind == "PickupOrder" then
		label.Text = UiKit.localizedFormat("pickupOrder", number(label, "OrderNumber"))
	elseif kind == "CarNumber" then
		label.Text = UiKit.localizedFormat("carNumber", number(label, "OrderNumber"))
	elseif kind == "NpcThanks" then
		label.Text = UiKit.localized("npcThanks")
	elseif kind == "LotSignName" then
		-- CM2-G15: a filtered save name stays as the server wrote it.
		local source = label:GetAttribute("NameSource")
		if source == "Free" then
			label.Text = UiKit.localized("lotSignFree")
		elseif source == "Default" then
			label.Text = UiKit.localized("lotSignDefault")
		elseif source == "Owner" then
			label.Text = UiKit.localizedFormat("lotSignOwnerLot", tostring(label:GetAttribute("OwnerName")))
		end
	elseif kind == "LotSignRating" then
		local tenths = label:GetAttribute("RatingTenths")
		if label:GetAttribute("Active") ~= true then
			label.Text = ""
		elseif number(label, "ReviewCount") == 0 or type(tenths) ~= "number" then
			label.Text = UiKit.localized("lotSignNoReviews")
		else
			label.Text = UiKit.localizedFormat("lotSignRating", string.format("%.1f", tenths / 10))
		end
	elseif kind == "LotSignLevel" then
		if label:GetAttribute("Active") ~= true then
			label.Text = ""
		else
			label.Text = UiKit.localizedFormat("lotSignHq", number(label, "HqLevel"))
		end
	elseif kind == "LotSignLikes" then
		if label:GetAttribute("Active") ~= true then
			label.Text = ""
		else
			label.Text = UiKit.localizedFormat("lotSignLikes", number(label, "Likes"))
		end
	end
end

local function localizePrompt(prompt: ProximityPrompt)
	local kind = prompt:GetAttribute("PromptKind")
	local orderNumber = number(prompt, "OrderNumber")
	if kind == "StockBay" then
		prompt.ActionText = UiKit.localizedFormat("promptStock", speciesName(prompt:GetAttribute("SpeciesId")))
		prompt.ObjectText = UiKit.localizedFormat(
			"promptStockObject",
			number(prompt, "CountSmall"),
			number(prompt, "CountMedium"),
			number(prompt, "CountLarge")
		)
		return
	elseif kind == "Checkout" then
		-- CM2-N2: the counter prompt shows the tree of the customer at the counter.
		prompt.ActionText = UiKit.localized("promptCheckout")
		local speciesId = prompt:GetAttribute("SpeciesId")
		if type(speciesId) == "string" and MarketSeason.current() == "Winter" then
			prompt.ObjectText = UiKit.localizedFormat(
				"goodLabel",
				speciesName(speciesId),
				UiKit.localized("size" .. tostring(prompt:GetAttribute("SizeId"))),
				number(prompt, "Price")
			)
		elseif type(speciesId) == "string" then
			prompt.ObjectText = UiKit.localizedFormat(
				"treeLabel",
				speciesName(speciesId),
				UiKit.localized("size" .. tostring(prompt:GetAttribute("SizeId"))),
				TreeHeight.feetText(number(prompt, "HeightTenths")),
				number(prompt, "Price")
			)
		else
			prompt.ObjectText = ""
		end
		return
	elseif kind == "CarryOrder" then
		-- CM2-NET4: a tree on the electric machine's output rack is taken from there.
		local tree = prompt:FindFirstAncestorWhichIsA("Model")
		local fromRack = tree ~= nil and tree:GetAttribute("Stage") == "output"
		prompt.ActionText = UiKit.localized(if fromRack then "promptTake" else "promptCarry")
	elseif kind == "LoadOrder" then
		prompt.ActionText = UiKit.localized("promptLoad")
	elseif kind == "LikeLot" then
		prompt.ActionText = UiKit.localized("promptLike")
		prompt.ObjectText = UiKit.localized("promptLikeObject")
		return
	elseif kind == "Computer" then
		prompt.ActionText = UiKit.localized("promptComputer")
		prompt.ObjectText = UiKit.localized("promptComputerObject")
		return
	elseif kind == "Radio" then
		-- CM2-RADIO1: the HQ radio.
		prompt.ActionText = UiKit.localized("promptRadio")
		prompt.ObjectText = ""
		return
	elseif kind == "NetTree" then
		-- CM2-NET1: the netting machine.
		prompt.ActionText = UiKit.localized("promptNet")
		prompt.ObjectText = ""
		return
	elseif kind == "DropTree" then
		-- CM2-NET4: the electric machine's input rack.
		prompt.ActionText = UiKit.localized("promptDrop")
		prompt.ObjectText = ""
		return
	elseif kind == "DecorPickUp" then
		-- CM2-DECO3: placed decor on a lot.
		prompt.ActionText = UiKit.localized("decorPickUp")
		local itemId = prompt:GetAttribute("ItemId")
		prompt.ObjectText = if type(itemId) == "string" then UiKit.localized(DecorShop.nameKey(itemId)) else ""
		return
	elseif kind == "VipGuest" then
		-- CM2-HOTFIX1-B: the VIP guest's one prompt opens the VIP window.
		prompt.ActionText = UiKit.localized("vipPromptTalk")
		prompt.ObjectText = UiKit.localized("vipWindowTitle")
		return
	else
		return
	end
	prompt.ObjectText = UiKit.localizedFormat("promptObject", orderNumber)
end

-- Bay labels, stocking prompts (CM2-G14), the checkout prompt (CM2-N2) and the lot sign
-- (CM2-G15) change in place, so they re-localize on every attribute change; the connection is
-- made once per instance.
local watched: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function isLiveLabel(label: TextLabel): boolean
	local kind = label:GetAttribute("LabelKind")
	return type(kind) == "string" and (string.sub(kind, 1, 3) == "Bay" or string.sub(kind, 1, 7) == "LotSign")
end

-- CM2-UVF2: every world billboard is registered here and shown or hidden by the declutter pass. Strong keys: a weak Instance key is dropped once no Luau reference remains (CM2-UVF2-D1); the pass prunes guis that left workspace.
local labelGuis: { [BillboardGui]: boolean } = {}

-- CM2-NET1: each netting machine prompt is enabled locally only while this player carries an
-- un-netted tree (own CarriedTree with Netted == false). CM2-NETSELF: prompt -> kind; with
-- Netting.SelfNetElectric the DropTree prompt stays hidden (the player nets at MachineBase himself).
-- Strong keys: a weak Instance key is dropped once no Luau reference remains (CM2-UVF2-D1, CM2-NETSELF-A1).
local netPrompts: { [ProximityPrompt]: string } = {}

-- CM2-NETSELF-A1 (Studio only): why the netting prompts are off, for the playtester's probe.
local function probeNetPrompts(character: Model?, carried: Instance?, enabled: boolean)
	local reason = "ok"
	if character == nil then
		reason = "noCharacter"
	elseif carried == nil then
		reason = "noCarriedTree"
	elseif carried:GetAttribute("Netted") ~= false then
		reason = "netted=" .. tostring(carried:GetAttribute("Netted"))
	end
	local tracked = 0
	for _ in pairs(netPrompts) do
		tracked += 1
	end
	local untracked = 0
	local root = workspace:FindFirstChild("Plots") or workspace
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("ProximityPrompt") and netPrompts[descendant] == nil then
			local kind = descendant:GetAttribute("PromptKind")
			if kind == "NetTree" or kind == "DropTree" then
				untracked += 1
			end
		end
	end
	script:SetAttribute("NetProbeReason", reason)
	script:SetAttribute("NetProbeEnabled", enabled)
	script:SetAttribute("NetProbeTracked", tracked)
	script:SetAttribute("NetProbeUntracked", untracked)
	script:SetAttribute("NetProbeAt", os.clock())
end

local function refreshNetPrompts()
	local character = Players.LocalPlayer.Character
	local carried = character and character:FindFirstChild("CarriedTree")
	local enabled = carried ~= nil and carried:GetAttribute("Netted") == false
	for prompt, kind in pairs(netPrompts) do
		if not prompt:IsDescendantOf(workspace) then
			netPrompts[prompt] = nil
			continue
		end
		prompt.Enabled = enabled and not (kind == "DropTree" and GameConfig.Netting.SelfNetElectric)
	end
	if RunService:IsStudio() then
		probeNetPrompts(character, carried, enabled)
	end
end

local function visit(instance: Instance)
	if instance:IsA("TextLabel") and instance:GetAttribute("LabelKind") ~= nil then
		local parent = instance.Parent
		if parent and parent:IsA("BillboardGui") then
			labelGuis[parent] = true
			-- CM2-UVF7: the client owns the draw distance; the engine's MaxDistance is not measured from the camera position.
			if type(parent:GetAttribute("LabelRange")) ~= "number" then
				parent:SetAttribute("LabelRange", parent.MaxDistance)
				parent.MaxDistance = math.huge
			end
			parent.Enabled = false
			-- CM2-VIBE4a: billboard cards get the kit look once (1 px Outline, radius 10, 6 px side padding).
			if instance:GetAttribute("KitStyled") ~= true then
				instance:SetAttribute("KitStyled", true)
				instance.BackgroundTransparency = 0.04
				UiKit.card(instance)
				local inset = Instance.new("UIPadding")
				inset.Name = "Inset"
				inset.PaddingLeft = UDim.new(0, 6)
				inset.PaddingRight = UDim.new(0, 6)
				inset.Parent = instance
			end
		end
		localizeLabel(instance)
		if isLiveLabel(instance) and not watched[instance] then
			watched[instance] = true
			instance.AttributeChanged:Connect(function()
				localizeLabel(instance)
			end)
		end
	elseif instance:IsA("TextLabel") and type(instance:GetAttribute("HintKey")) == "string" then
		-- CM2-NET1: hint billboards (not decluttered) carry only a string key.
		instance.Text = UiKit.localized(instance:GetAttribute("HintKey") :: string)
	elseif instance:IsA("ProximityPrompt") and instance:GetAttribute("PromptKind") ~= nil then
		localizePrompt(instance)
		local kind = instance:GetAttribute("PromptKind")
		if kind == "NetTree" or kind == "DropTree" then -- CM2-NET4: DropTree
			netPrompts[instance] = kind :: string
			refreshNetPrompts()
		end
		if (kind == "StockBay" or kind == "Checkout") and not watched[instance] then
			watched[instance] = true
			instance.AttributeChanged:Connect(function()
				localizePrompt(instance)
			end)
		end
	end
end

-- Streaming can add world parts at any time, so watch for new descendants.
for _, descendant in workspace:GetDescendants() do
	visit(descendant)
end
workspace.DescendantAdded:Connect(visit)

-- CM2-NET1: the machine prompts follow the own carried tree.
local function watchCharacter(character: Model)
	local function onChild(child: Instance)
		if child.Name == "CarriedTree" then
			child:GetAttributeChangedSignal("Netted"):Connect(refreshNetPrompts)
		end
		refreshNetPrompts()
	end
	character.ChildAdded:Connect(onChild)
	character.ChildRemoved:Connect(refreshNetPrompts)
	refreshNetPrompts()
end
Players.LocalPlayer.CharacterAdded:Connect(watchCharacter)
if Players.LocalPlayer.Character then
	watchCharacter(Players.LocalPlayer.Character)
end

-- CM2-HOTFIX1-A: while the player carries the tree of order #N, car #N on the own plot is marked (gold
-- label "#N · Deliver here!", a glow and a bouncing arrow), the other car labels dim and a HUD line names
-- the car. Display only; the server checks every load. The labels change in the 10 Hz declutter pass.
local DELIVER = UiTheme.Deliver
type LabelOriginal = {
	gui: BillboardGui,
	backgroundColor: Color3,
	backgroundTransparency: number,
	textTransparency: number,
	textSize: number,
	size: UDim2,
	alwaysOnTop: boolean,
}
local labelOriginals: { [TextLabel]: LabelOriginal } = DeliverTarget.newOriginals() -- Amendment 2: strong keys
local deliverLabel: TextLabel? = nil -- the label of the marked car
local deliverGlow: Highlight? = nil
local deliverArrow: BillboardGui? = nil
local deliverArrowBase = Vector3.zero
local deliverLine: TextLabel? = nil -- the HUD line, built with the notifications gui below

local function ownPlot(): Instance?
	local plotId = Players.LocalPlayer:GetAttribute("PlotId")
	if type(plotId) ~= "string" then
		return nil
	end
	local world = workspace:FindFirstChild("ChristmasMarketWorld")
	local plots = world and world:FindFirstChild("Plots")
	return plots and plots:FindFirstChild(plotId)
end

-- The order number of the own carried tree (staff carry NpcCarriedTree, which is ignored).
local function carriedOrder(): number?
	local character = Players.LocalPlayer.Character
	local carried = character and character:FindFirstChild("CarriedTree")
	return if carried then DeliverTarget.orderOf(carried:GetAttribute("OrderNumber")) else nil
end

local function tutorialActive(): boolean
	local step = Players.LocalPlayer:GetAttribute("TutorialStep")
	return step ~= "Done" and step ~= "Skipped"
end

local function rememberLabel(label: TextLabel, gui: BillboardGui): LabelOriginal
	local original = labelOriginals[label]
	if original == nil then
		original = {
			gui = gui,
			backgroundColor = label.BackgroundColor3,
			backgroundTransparency = label.BackgroundTransparency,
			textTransparency = DeliverTarget.textTransparency(label), -- Amendment 3: KitText when skinned
			textSize = label.TextSize,
			size = gui.Size,
			alwaysOnTop = gui.AlwaysOnTop,
		}
		labelOriginals[label] = original
	end
	return original :: LabelOriginal
end

-- Puts back every property the marker changed, the text included.
local function resetLabel(label: TextLabel, original: LabelOriginal)
	label.BackgroundColor3 = original.backgroundColor
	label.BackgroundTransparency = original.backgroundTransparency
	DeliverTarget.setTextTransparency(label, original.textTransparency) -- Amendment 3
	label.TextSize = original.textSize
	label.TextScaled = false -- Amendment 1
	local constraint = label:FindFirstChild("DeliverTextSize")
	if constraint then
		constraint:Destroy()
	end
	original.gui.Size = original.size
	original.gui.AlwaysOnTop = original.alwaysOnTop
	if label:GetAttribute("DeliverTarget") ~= nil then
		label:SetAttribute("DeliverTarget", nil)
	end
	localizeLabel(label)
end

local function restoreLabel(label: TextLabel)
	local original = labelOriginals[label]
	if original then
		labelOriginals[label] = nil
		resetLabel(label, original)
	end
end

local function emphasiseLabel(label: TextLabel, gui: BillboardGui)
	local original = rememberLabel(label, gui)
	local scale = DELIVER.labelScale
	label.Text = UiKit.localizedFormat("deliverHere", number(label, "OrderNumber"))
	label.BackgroundColor3 = UiKit.Colors.Gold
	label.BackgroundTransparency = original.backgroundTransparency
	DeliverTarget.setTextTransparency(label, original.textTransparency) -- Amendment 3
	local size = math.floor(original.textSize * scale + 0.5)
	label.TextSize = size
	-- Amendment 1: the width follows the text; past the max width the text shrinks instead of clipping.
	gui.Size = UDim2.fromOffset(
		DeliverTarget.labelWidth(label.Text, size, original.size.X.Offset),
		math.floor(original.size.Y.Offset * scale + 0.5)
	)
	label.TextScaled = true
	local constraint = label:FindFirstChild("DeliverTextSize") :: UITextSizeConstraint?
	if constraint == nil then
		local created = Instance.new("UITextSizeConstraint")
		created.Name = "DeliverTextSize"
		created.Parent = label
		constraint = created
	end
	local limits = constraint :: UITextSizeConstraint
	limits.MaxTextSize = size
	limits.MinTextSize = DELIVER.labelMinText
	gui.AlwaysOnTop = true
	label:SetAttribute("DeliverTarget", true)
end

local function dimLabel(label: TextLabel, gui: BillboardGui)
	local original = rememberLabel(label, gui)
	if label:GetAttribute("DeliverTarget") ~= nil then
		resetLabel(label, original) -- it was the target a moment ago
	end
	DeliverTarget.setTextTransparency(label, DELIVER.dim) -- Amendment 3
	label.BackgroundTransparency = DELIVER.dim
end

local function clearMarker()
	deliverLabel = nil
	if deliverGlow then
		deliverGlow:Destroy()
		deliverGlow = nil
	end
	if deliverArrow then
		deliverArrow:Destroy()
		deliverArrow = nil
	end
end

local function buildMarker(label: TextLabel, gui: BillboardGui, adornee: BasePart)
	clearMarker()
	deliverLabel = label
	local car = adornee:FindFirstAncestorWhichIsA("Model")
	if car then
		local glow = Instance.new("Highlight")
		glow.Name = "DeliverGlow"
		glow.FillColor = UiKit.Colors.Gold
		glow.OutlineColor = UiKit.Colors.Valid
		glow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		glow.FillTransparency = DeliverTarget.pulse(os.clock())
		glow.Adornee = car
		glow.Parent = car
		deliverGlow = glow
	end
	deliverArrowBase = gui.StudsOffsetWorldSpace + Vector3.new(0, DELIVER.arrowLift, 0)
	local arrow = Instance.new("BillboardGui")
	arrow.Name = "DeliverArrow"
	arrow.AlwaysOnTop = true
	arrow.Size = UDim2.fromOffset(DELIVER.arrowSize, DELIVER.arrowSize)
	arrow.StudsOffsetWorldSpace = deliverArrowBase
	arrow.Adornee = adornee
	local glyph = Instance.new("TextLabel")
	glyph.Name = "Glyph"
	glyph.Size = UDim2.fromScale(1, 1)
	glyph.BackgroundTransparency = 1
	glyph.FontFace = UiTheme.fontFace("Title")
	glyph.TextScaled = true
	glyph.TextColor3 = UiKit.Colors.Gold
	glyph.Text = UiKit.localized("deliverArrowGlyph")
	glyph.Parent = arrow
	arrow.Parent = adornee
	deliverArrow = arrow
end

local function showDeliverLine(target: number?)
	local line = deliverLine
	if line == nil then
		return
	end
	local visible = target ~= nil and not tutorialActive()
	if visible then
		line.Text = UiKit.localizedFormat("deliverLine", target, target)
	end
	line.Visible = visible
end

-- Drops the marker, the dimming and the HUD line at once (drop, delivery, cancel, character gone).
local function clearDeliver()
	clearMarker()
	DeliverTarget.restoreAll(labelOriginals, resetLabel)
	showDeliverLine(nil)
end

Players.LocalPlayer.CharacterRemoving:Connect(clearDeliver)
local function watchCarried(character: Model)
	character.ChildRemoved:Connect(function(child: Instance)
		if child.Name == "CarriedTree" then
			clearDeliver()
		end
	end)
end
Players.LocalPlayer.CharacterAdded:Connect(watchCarried)
if Players.LocalPlayer.Character then
	watchCarried(Players.LocalPlayer.Character)
end

-- Declutter pass at 10 Hz (CM2-UVF2, CM2-UVF7): hides labels beyond their LabelRange (camera distance) or behind the camera, then hides a label whose screen box overlaps a better one. No Instances are created.
local passClock = 0
RunService.RenderStepped:Connect(function(dt: number)
	-- CM2-HOTFIX1-A: the marker pulses and bounces every frame (no Instances are created here).
	if deliverGlow or deliverArrow then
		local now = os.clock()
		if deliverGlow then
			deliverGlow.FillTransparency = DeliverTarget.pulse(now)
		end
		if deliverArrow then
			deliverArrow.StudsOffsetWorldSpace = deliverArrowBase + Vector3.new(0, DeliverTarget.bounce(now), 0)
		end
	end
	passClock += dt
	if passClock < LabelDeclutter.IntervalSeconds then
		return
	end
	passClock = 0
	local camera = workspace.CurrentCamera
	if camera == nil then
		return
	end
	local guis: { BillboardGui } = {}
	local candidates: { LabelDeclutter.Candidate } = {}
	local tracked = 0
	local target = carriedOrder() -- CM2-HOTFIX1-A
	local plot = if target then ownPlot() else nil
	local touched: { [TextLabel]: boolean } = {}
	local targetSeen = false
	for gui in pairs(labelGuis) do
		if not gui:IsDescendantOf(workspace) then
			labelGuis[gui] = nil
			continue
		end
		tracked += 1
		local adornee = gui.Adornee
		local label = gui:FindFirstChild("Text")
		if adornee == nil or not adornee:IsA("BasePart") or label == nil or not label:IsA("TextLabel") then
			continue
		end
		if target and plot and label:GetAttribute("LabelKind") == "CarNumber" and gui:IsDescendantOf(plot) then
			touched[label] = true
			if number(label, "OrderNumber") == target and not targetSeen then
				targetSeen = true
				emphasiseLabel(label, gui)
				if deliverLabel ~= label then
					buildMarker(label, gui, adornee)
				end
			else
				dimLabel(label, gui)
			end
		end
		local point = adornee.Position + gui.StudsOffsetWorldSpace
		local viewport = camera:WorldToViewportPoint(point)
		local rangeAttribute = gui:GetAttribute("LabelRange")
		local width, height = gui.Size.X.Offset, gui.Size.Y.Offset
		table.insert(guis, gui)
		table.insert(candidates, {
			box = { x = viewport.X - width / 2, y = viewport.Y - height / 2, w = width, h = height },
			priority = LabelDeclutter.priorityFor(
				label:GetAttribute("LabelKind"),
				label:GetAttribute("Reserved") == true,
				label:GetAttribute("DeliverTarget") == true
			),
			depth = viewport.Z,
			shown = gui.Enabled,
			distance = (point - camera.CFrame.Position).Magnitude,
			range = if type(rangeAttribute) == "number" then rangeAttribute else gui.MaxDistance,
		})
	end
	-- CM2-HOTFIX1-A: the target changed or cleared, or its car label left: drop the marker; labels the
	-- marker no longer covers get their look back.
	if not targetSeen and deliverLabel ~= nil then
		clearMarker()
	end
	for label in pairs(labelOriginals) do
		if not touched[label] then
			restoreLabel(label)
		end
	end
	showDeliverLine(target)
	local result = LabelDeclutter.decide(candidates)
	local hidden, culled = 0, 0
	for index, gui in ipairs(guis) do
		local candidate = candidates[index]
		if not LabelDeclutter.inRange(candidate.distance, candidate.range, candidate.depth) then
			culled += 1
		elseif not result[index] then
			hidden += 1
		end
		if gui.Enabled ~= result[index] then
			gui.Enabled = result[index]
		end
	end
	script:SetAttribute("DeclutterTracked", tracked)
	script:SetAttribute("DeclutterHidden", hidden)
	script:SetAttribute("DeclutterCulled", culled)
end)

-- Toast for server notifications { key = string, args = { number } }.
-- A transient overlay above every other screen; the HUD layout keeps it clear of the HUD and the rail.
local gui = UiKit.screenGui("ChristmasMarketNotifications", 30)
local toast = Instance.new("TextLabel")
toast.Name = "Toast"
toast.BackgroundColor3 = UiKit.Colors.Toast
toast.TextColor3 = UiKit.Colors.DarkText
toast.FontFace = UiTheme.fontFace("Body")
toast.TextSize = UiTheme.TextSize.Body
toast.TextWrapped = true
toast.TextYAlignment = Enum.TextYAlignment.Center
toast.Visible = false
toast.Parent = gui
UiKit.card(toast)
-- CM2-VIBE4e: a pill with a sage badge; the text starts right of it.
UiKit.setCardKind(toast, "pill")
-- UIPadding also moves children, so the badges sit at a negative offset inside the padding.
local toastSlot = UiStyle.badgeSlot(8, UiStyle.ToastBadge.size, UiStyle.ToastBadge.gap)
local toastBadge = UiKit.iconBadge(toast, "place", UiStyle.ToastBadge.size, "Valid")
toastBadge.AnchorPoint = Vector2.new(0, 0.5)
toastBadge.Position = UDim2.new(0, toastSlot.x, 0.5, 0)
-- CM2-KID3: an error toast shows a red badge instead of the sage one.
local toastErrorBadge = UiKit.iconBadge(toast, "statusno", UiStyle.ToastBadge.size, "Red")
toastErrorBadge.Name = "ErrorBadge"
toastErrorBadge.AnchorPoint = Vector2.new(0, 0.5)
toastErrorBadge.Position = UDim2.new(0, toastSlot.x, 0.5, 0)
toastErrorBadge.Visible = false
-- CM2-EVENTART: the VIP guest picture replaces the sage badge on the vipArrived toast once its art is ready.
local vipBadge = Instance.new("ImageLabel")
vipBadge.Name = "VipBadge"
vipBadge.Size = UDim2.fromOffset(UiStyle.ToastBadge.size, UiStyle.ToastBadge.size)
vipBadge.AnchorPoint = Vector2.new(0, 0.5)
vipBadge.Position = UDim2.new(0, toastSlot.x, 0.5, 0)
vipBadge.BackgroundTransparency = 1
vipBadge.ScaleType = Enum.ScaleType.Fit
vipBadge.Visible = false
vipBadge.Parent = toast
local toastPadding = Instance.new("UIPadding")
toastPadding.PaddingLeft = UDim.new(0, toastSlot.padLeft)
toastPadding.Parent = toast
local toastBox: UiTheme.Box = { x = 0, y = 0, w = 0, h = 0 }
UiKit.onLayout(gui, function(m)
	local box = UiTheme.hudLayout(m, 0).toast
	toastBox = box
	toast.Position = UDim2.fromOffset(box.x, box.y)
	toast.Size = UDim2.fromOffset(box.w, math.min(box.h, toast.AbsoluteSize.Y > 0 and toast.AbsoluteSize.Y or box.h))
end)

-- CM2-HOTFIX1-A: the "Bring tree #N to car #N" line under the toast row, in the toast's card look.
do
	local line = Instance.new("TextLabel")
	line.Name = "DeliverLine"
	line.BackgroundColor3 = UiKit.Colors.Toast
	line.TextColor3 = UiKit.Colors.DarkText
	line.FontFace = UiTheme.fontFace("Body")
	line.TextSize = UiTheme.TextSize.Body
	line.TextWrapped = true
	line.TextYAlignment = Enum.TextYAlignment.Center
	line.Visible = false
	line.Parent = gui
	UiKit.card(line)
	UiKit.setCardKind(line, "pill")
	UiKit.onLayout(gui, function(m)
		local box = UiTheme.deliverLine(m)
		line.Position = UDim2.fromOffset(box.x, box.y)
		line.Size = UDim2.fromOffset(box.w, box.h)
	end)
	deliverLine = line
end

-- CM2-TOASTFIT: height follows the measured text (one line = TextSize), text centred.
local function fitToast()
	if toastBox.w <= 0 then
		return
	end
	local textWidth = math.max(1, toastBox.w - toastSlot.padLeft)
	local params = Instance.new("GetTextBoundsParams")
	params.Text = toast.Text
	params.Font = toast.FontFace
	params.Size = toast.TextSize
	params.Width = textWidth
	local ok, bounds = pcall(function()
		return TextService:GetTextBoundsAsync(params)
	end)
	local lineHeight = math.ceil(toast.TextSize * 1.2)
	local height = UiTheme.toastHeight(if ok then bounds.Y else lineHeight, lineHeight)
	toast.Size = UDim2.fromOffset(toastBox.w, height)
end

-- CM2-SEASON2-c: toast key -> its picture (shown once ready, else today's badge).
local TOAST_ART: { [string]: string } = {
	vipArrived = UiTheme.VipToastArt,
	seasonWinterOpened = UiTheme.SeasonToastArt,
}

local shownAt = 0
local function showToast(text: string, isError: boolean?, key: string?)
	Effects.play(if isError == true then "Error" else "Notice")
	toast.Text = text
	fitToast()
	local artKey = if isError ~= true and key ~= nil then TOAST_ART[key] else nil
	local vip = if artKey ~= nil then UiSkins.content(artKey) else nil
	toastErrorBadge.Visible = isError == true
	vipBadge.Image = vip or ""
	vipBadge.Visible = vip ~= nil
	toastBadge.Visible = not toastErrorBadge.Visible and vip == nil
	toast.Visible = true
	UiKit.animateToast(toast, toastBox, true)
	-- CM2-AUDITFIX1a (AU-41): the toast stays by its word count.
	local seconds = UiTheme.toastSeconds(text)
	local token = os.clock()
	shownAt = token
	UiKit.markPopup("toast:" .. (key or "?"))
	task.delay(seconds - 0.2, function()
		if shownAt == token then
			UiKit.animateToast(toast, toastBox, false)
		end
	end)
	task.delay(seconds, function()
		if shownAt == token then
			toast.Visible = false
		end
	end)
end

local ERROR_TOAST_KEYS = {
	handsFull = true,
	wrongCar = true,
	outOfReach = true,
	alreadyCarried = true,
	shopReceiptWaitBoost = true,
	shopReceiptWaitVip = true,
	shopDecorFullPending = true, -- CM2-DECORECON-b Amendment 2
} -- CM2-RECEIPTCAP: receipt waits for room
local function showNotify(key: string, args: { any })
	-- CM2-G15: a review's first argument is its star count, shown as stars.
	if Reviews.TextKeys[key] then
		args[1] = Reviews.starText(args[1])
	end
	showToast(UiKit.localizedFormat(key, table.unpack(args)), ERROR_TOAST_KEYS[key] == true, key)
end

-- CM2-AUDITFIX1a: a held toast (PostTutorial.HeldToasts) waits for its phase in one slot; a newer
-- held toast replaces it.
type HeldToast = { key: string, args: { any } }
local heldToast: HeldToast? = nil

local notify = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Notify") :: RemoteEvent
notify.OnClientEvent:Connect(function(message)
	if type(message) ~= "table" or type(message.key) ~= "string" then
		return
	end
	local args = if type(message.args) == "table" then message.args else {}
	if PostTutorial.holds(message.key, UiKit.postTutorialPhase()) then
		heldToast = { key = message.key, args = args }
		return
	end
	showNotify(message.key, args)
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		local held = heldToast
		if held ~= nil and PostTutorial.toastAllowed(UiKit.postTutorialPhase()) and not UiKit.centreToastShown() then
			heldToast = nil
			showNotify(held.key, held.args)
		end
	end
end)

-- CM2-AUDITFIX1c: a client-side toast by key waits until no centre toast shows (poll 0.5 s, up to 30 s).
UiKit.onLocalToast(function(key: string)
	local waited = 0
	while UiKit.centreToastShown() do
		if waited >= 30 then
			return
		end
		task.wait(0.5)
		waited += 0.5
	end
	showToast(UiKit.localized(key), false, key)
end)

-- CM2-AUDITFIX1a: Studio hook "popuplog": the post-tutorial phase, the held toast and the pop-up
-- log (at = seconds after Done, rounded to 0.1 s; os.clock() rounded while Done is not recorded).
UiKit.setStudioAction("popuplog", function(_arg: string)
	local doneAt = UiKit.tutorialDoneAt()
	local log = {}
	for i, entry in ipairs(UiKit.popupLog()) do
		log[i] = { name = entry.name, at = math.round((entry.at - (doneAt or 0)) * 10) / 10 }
	end
	return {
		ok = true,
		phase = UiKit.postTutorialPhase(),
		doneAt = doneAt,
		held = heldToast and heldToast.key,
		log = log,
	}
end)

-- CM2-AUDITFIX1g (B-03 check): Studio hook "clickblockers" with arg "x y": the gui objects at that
-- screen point, top first (at most 15), to find what eats a real click.
local CLICK_BLOCKERS_MAX = 15
UiKit.setStudioAction("clickblockers", function(arg: string)
	local sx, sy = string.match(arg, "^%s*(%-?[%d%.]+)%s+(%-?[%d%.]+)%s*$")
	local x, y = tonumber(sx), tonumber(sy)
	if x == nil or y == nil then
		return { ok = false, errorCode = "BadArgument" }
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return { ok = false, errorCode = "NotReady" }
	end
	local blockers = {}
	for _, object in ipairs(playerGui:GetGuiObjectsAtPosition(x, y)) do
		if #blockers >= CLICK_BLOCKERS_MAX then
			break
		end
		local screenGui = object:FindFirstAncestorOfClass("ScreenGui")
		table.insert(blockers, {
			path = object:GetFullName(),
			active = object.Active,
			zIndex = object.ZIndex,
			displayOrder = if screenGui then (screenGui :: ScreenGui).DisplayOrder else nil,
			modal = object:IsA("GuiButton") and (object :: GuiButton).Modal,
		})
	end
	return { ok = true, x = x, y = y, blockers = blockers }
end)

-- Lot sign likes (CM2-G15): the prompt sends Lot.Like; the server checks everything.
local businessAction = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BusinessAction") :: RemoteFunction
local LIKE_ERROR_KEYS = {
	AlreadyLikedToday = "likeAlreadyToday",
	OwnLot = "likeOwnLot",
	OutOfReach = "outOfReach",
}
local likeInFlight = false
ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, player: Player)
	if player ~= Players.LocalPlayer or prompt:GetAttribute("PromptKind") ~= "LikeLot" then
		return
	end
	local plotId = prompt:GetAttribute("PlotId")
	if type(plotId) ~= "string" or likeInFlight then
		return
	end
	likeInFlight = true
	local response = UiKit.request(businessAction, "Lot.Like", { plotId = plotId })
	likeInFlight = false
	if response.ok then
		showToast(UiKit.localized("likeSent"), false)
	else
		showToast(UiKit.localized(LIKE_ERROR_KEYS[response.errorCode] or "likeUnavailable"), true)
	end
end)

-- CM2-HOTFIX1-B: the VIP guest's "Talk" prompt opens the VIP window (Let him shop / Send away);
-- the window sends Shop.Prompt or Vip.Dismiss and the server checks everything.
ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, player: Player)
	if player ~= Players.LocalPlayer or prompt:GetAttribute("PromptKind") ~= "VipGuest" then
		return
	end
	VipWindow.open(prompt, showToast)
end)

-- CM2-SEASON2-a: a season flip re-renders the world labels and prompts in place. Deferred, so the
-- MarketSeason cache has taken the new value first.
ReplicatedStorage:GetAttributeChangedSignal("MarketSeason"):Connect(function()
	task.defer(function()
		for _, descendant in workspace:GetDescendants() do
			if descendant:IsA("TextLabel") and descendant:GetAttribute("LabelKind") ~= nil then
				localizeLabel(descendant)
			elseif descendant:IsA("ProximityPrompt") and descendant:GetAttribute("PromptKind") ~= nil then
				localizePrompt(descendant)
			end
		end
	end)
end)

-- CM2-SEASON2-c: the one-time Winter toast (once per session, after the company is ready).
local seasonToastShown = false
local function seasonToast()
	local ready = Players.LocalPlayer:GetAttribute("CompanyReady") == true
	if MarketSeason.shouldToast(MarketSeason.current(), seasonToastShown, ready) then
		seasonToastShown = true
		showToast(UiKit.localized("seasonWinterOpened"), false, "seasonWinterOpened")
	end
end
ReplicatedStorage:GetAttributeChangedSignal("MarketSeason"):Connect(function()
	task.defer(seasonToast)
end)
Players.LocalPlayer:GetAttributeChangedSignal("CompanyReady"):Connect(seasonToast)
seasonToast()
