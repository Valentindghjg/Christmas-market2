--!strict
-- Guided tutorial hints (CM2-49, docs/plans/CM2-49.md): a one-line hint bar with Skip, a GUI
-- arrow and highlight, and a world arrow above the bay or counter. The server owns the progress
-- and mirrors it into the `TutorialStep` attribute; this script only reads it and asks for
-- Tutorial.Skip. It never blocks or changes a gameplay action. PROVISIONAL design.
-- CM2-TUT5: the whole loop Order -> Stock -> Checkout -> Net -> Load; one short line and one big
-- pointer at a time, chosen by the pure TutorialHint table from what the player sees.
-- CM2-NOLAYOUT: Stock points at the bay and its Stock prompt (no HUD tile).
-- CM2-TUTDROP: Stock first, Order last; the GUI arrow sits right, left or below its target inside
-- the screen, pulses (not under reduced motion) and a scrolled-out target scrolls into view once.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local TutorialHint = require(Shared:WaitForChild("TutorialHint"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local TutorialTrail = require(script.Parent:WaitForChild("TutorialTrail") :: ModuleScript)

local player = Players.LocalPlayer :: Player
local playerGui = player:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BusinessAction") :: RemoteFunction

local BAR = UiTheme.TutorialBar
local localized = UiKit.localized
local colors = UiKit.Colors
local ACTIVE_STEPS = { Order = true, Stock = true, Checkout = true, Net = true, Load = true }
local FAILED_SECONDS = 3

-- Objects -----------------------------------------------------------------------------------

local gui = UiKit.screenGui("TutorialUI", BAR.displayOrder)

local bar = Instance.new("Frame")
bar.Name = "HintBar"
bar.BackgroundColor3 = colors.Panel
bar.BorderSizePixel = 0
bar.Active = false
bar.Visible = false
bar.Parent = gui
UiKit.festive(bar, { garland = false })

local hintText = UiKit.label(bar, "HintText", "", BAR.textSize)
hintText.TextWrapped = true
hintText.TextXAlignment = Enum.TextXAlignment.Left

local skipButton = UiKit.button(bar, "SkipTutorial", localized("tutorialSkip"), colors.Sand)

local arrow = Instance.new("TextLabel")
arrow.Name = "TutorialArrow"
arrow.Text = localized("tutorialArrow")
arrow.TextColor3 = colors.Gold
arrow.FontFace = UiTheme.fontFace("Title")
arrow.TextSize = UiTheme.TextSize.Arrow
arrow.Size = UDim2.fromOffset(BAR.arrowSize, BAR.arrowSize)
arrow.BackgroundTransparency = 1
arrow.Active = false
arrow.Interactable = false
arrow.Visible = false
arrow.Parent = gui

local highlight = Instance.new("Frame")
highlight.Name = "TutorialHighlight"
highlight.BackgroundTransparency = 1
highlight.BorderSizePixel = 0
highlight.Active = false
highlight.Interactable = false
highlight.Visible = false
highlight.Parent = gui
local stroke = Instance.new("UIStroke")
stroke.Color = colors.Gold
stroke.Thickness = 3
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Parent = highlight

local currentMetrics: UiTheme.Metrics? = nil
local docked = false
local low = false -- CM2-POLISH A2 (F4): the computer menu is open, so the phone bar sits at the bottom
local textShown = true

local function applyLayout()
	if currentMetrics == nil then
		return
	end
	local layout = UiTheme.tutorialBarLayout(currentMetrics, docked, low)
	bar.Position = UDim2.fromOffset(layout.frame.x, layout.frame.y)
	bar.Size = UDim2.fromOffset(layout.frame.w, layout.frame.h)
	hintText.Position = UDim2.fromOffset(layout.text.x, layout.text.y)
	hintText.Size = UDim2.fromOffset(layout.text.w, layout.text.h)
	skipButton.Position = UDim2.fromOffset(layout.skip.x, layout.skip.y)
	skipButton.Size = UDim2.fromOffset(layout.skip.w, layout.skip.h)
	textShown = layout.showText
	hintText.Visible = layout.showText
	if layout.showText then
		UiKit.setIcon(hintText, "info", "left")
	end
end

local function setDocked(value: boolean)
	if docked ~= value then
		docked = value
		applyLayout()
	end
end

local function setLow(value: boolean)
	if low ~= value then
		low = value
		applyLayout()
	end
end

UiKit.onLayout(gui, function(m)
	currentMetrics = m
	applyLayout()
end)

local worldArrow = Instance.new("BillboardGui")
worldArrow.Name = "TutorialWorldArrow"
worldArrow.Size = UDim2.fromOffset(BAR.worldArrowSize, BAR.worldArrowSize) -- CM2-TUT5: the big pointer
worldArrow.StudsOffset = Vector3.new(0, BAR.worldArrowStuds, 0)
worldArrow.AlwaysOnTop = true
worldArrow.MaxDistance = 250
worldArrow.ResetOnSpawn = false
worldArrow.Enabled = false
local worldArrowText = Instance.new("TextLabel")
worldArrowText.Name = "Arrow"
worldArrowText.Size = UDim2.fromScale(1, 1)
worldArrowText.BackgroundTransparency = 1
worldArrowText.Text = "▼"
worldArrowText.FontFace = UiTheme.fontFace("Title")
worldArrowText.TextSize = UiTheme.TextSize.WorldArrow
worldArrowText.TextScaled = true -- CM2-TUT5
worldArrowText.TextColor3 = colors.Gold
worldArrowText.TextStrokeTransparency = 0
worldArrowText.Parent = worldArrow
worldArrow.Parent = playerGui

-- Targets -----------------------------------------------------------------------------------

-- The object and every GuiObject ancestor up to its ScreenGui are visible.
local function shown(object: Instance?): boolean
	if object == nil then
		return false
	end
	local current: Instance? = object
	while current ~= nil and not current:IsA("LayerCollector") do
		if current:IsA("GuiObject") and not current.Visible then
			return false
		end
		current = current.Parent
	end
	return current ~= nil
end

local function guiObject(instance: Instance?): GuiObject?
	if instance ~= nil and instance:IsA("GuiObject") then
		return instance
	end
	return nil
end

-- The Lot Manager button waits in the lot computer's tray (CM2-KID2).
local function lotManagerButton(): GuiObject?
	if not UiKit.isComputerOpen() then
		return nil
	end
	return guiObject(UiTheme.findByPath(playerGui, UiTheme.ComputerMenu.tutorialPath))
end

-- The Supplier tab button and the Order button inside the Lot Manager's Supplier page.
local function supplierTargets(): (GuiObject?, GuiObject?)
	local main = playerGui:FindFirstChild("ChristmasMarketUI")
	local manager = main and main:FindFirstChild("LotManager")
	if manager == nil then
		return nil, nil
	end
	local tab = guiObject(manager:FindFirstChild("Tab_Supplier", true))
	local page = manager:FindFirstChild("Page_Supplier", true)
	-- CM2-SUP: point at "Place order" once the cart has trees, else at the recommended order.
	local cartCount = page and page:GetAttribute("CartCount")
	local targetName = if type(cartCount) == "number" and cartCount > 0 then "OrderTrees" else "AddRecommended"
	local order = guiObject(page and page:FindFirstChild(targetName, true))
	return tab, order
end

local function plotModel(): Instance?
	local plotId = player:GetAttribute("PlotId")
	if type(plotId) ~= "string" then
		return nil
	end
	local world = workspace:FindFirstChild("ChristmasMarketWorld")
	local plots = world and world:FindFirstChild("Plots")
	return plots and plots:FindFirstChild(plotId)
end

local function computerSpot(plot: Instance?): BasePart?
	local spot = plot and plot:FindFirstChild("ComputerSpot", true)
	if spot and spot:IsA("BasePart") then
		return spot
	end
	return nil
end

local function promptEnabled(parent: Instance?, name: string): boolean
	local prompt = parent and parent:FindFirstChild(name)
	return prompt ~= nil and prompt:IsA("ProximityPrompt") and prompt.Enabled
end

-- CM2-NOLAYOUT: the character stands within reach of the bay's Stock prompt.
local function nearStockPrompt(bay: BasePart): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local prompt = bay:FindFirstChild("StockBay")
	if not (root and root:IsA("BasePart") and prompt and prompt:IsA("ProximityPrompt")) then
		return false
	end
	return (root.Position - bay.Position).Magnitude <= prompt.MaxActivationDistance
end

-- The lowest bay with trees and the lowest bay with a delivery on the way.
local function bayTargets(plot: Instance?): (BasePart?, BasePart?)
	local receiving = plot and plot:FindFirstChild("Receiving")
	if receiving == nil then
		return nil, nil
	end
	local withTrees: BasePart? = nil
	local arriving: BasePart? = nil
	for index = 1, GameConfig.Receiving.BayCount do
		local bay = receiving:FindFirstChild("Bay_" .. index)
		if bay and bay:IsA("BasePart") then
			if withTrees == nil and promptEnabled(bay, "StockBay") then
				withTrees = bay
			end
			local label = bay:FindFirstChild("Label")
			local text = label and label:FindFirstChild("Text")
			if arriving == nil and text and text:GetAttribute("LabelKind") == "BayArriving" then
				arriving = bay
			end
		end
	end
	return withTrees, arriving
end

local function counterBase(plot: Instance?): BasePart?
	local counter = plot and plot:FindFirstChild("CheckoutCounter")
	local base = counter and counter:FindFirstChild("CounterBase")
	if base and base:IsA("BasePart") then
		return base
	end
	return nil
end

-- CM2-TUT5: the character stands within the prompt's MaxActivationDistance of its parent part.
local function nearPrompt(prompt: Instance?): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart") and prompt and prompt:IsA("ProximityPrompt")) then
		return false
	end
	local parent = prompt.Parent
	if not (parent and parent:IsA("BasePart")) then
		return false
	end
	return (root.Position - parent.Position).Magnitude <= prompt.MaxActivationDistance
end

local function computerPrompt(plot: Instance?): Instance?
	return plot and plot:FindFirstChild("ComputerPrompt", true)
end

-- The first NetTree prompt under the plot's netting machine.
local function netTreePrompt(plot: Instance?): Instance?
	local machine = plot and plot:FindFirstChild("NettingMachine")
	return machine and machine:FindFirstChild("NetTree", true)
end

-- The NetTree prompt's part, else the machine's PrimaryPart.
local function netMachinePart(plot: Instance?): BasePart?
	local prompt = netTreePrompt(plot)
	local parent = prompt and prompt.Parent
	if parent and parent:IsA("BasePart") then
		return parent
	end
	local machine = plot and plot:FindFirstChild("NettingMachine")
	if machine and machine:IsA("Model") then
		return machine.PrimaryPart
	end
	return nil
end

local function carriedTree(): Instance?
	local character = player.Character
	return character and character:FindFirstChild("CarriedTree")
end

-- The lowest-numbered Model `<prefix><n>` with a PrimaryPart in plot.CustomerOrders.
local function lowestOrderPart(plot: Instance?, prefix: string): BasePart?
	local folder = plot and plot:FindFirstChild("CustomerOrders")
	if folder == nil then
		return nil
	end
	local best: number? = nil
	local bestPart: BasePart? = nil
	for _, child in folder:GetChildren() do
		if child:IsA("Model") and child.PrimaryPart ~= nil and string.sub(child.Name, 1, #prefix) == prefix then
			local number = tonumber(string.sub(child.Name, #prefix + 1))
			if number ~= nil and (best == nil or number < best) then
				best = number
				bestPart = child.PrimaryPart
			end
		end
	end
	return bestPart
end

-- The car of the carried tree's order, else the lowest customer car.
local function carPart(plot: Instance?, carried: Instance?): BasePart?
	local orderNumber = carried and carried:GetAttribute("OrderNumber")
	local folder = plot and plot:FindFirstChild("CustomerOrders")
	if folder ~= nil and type(orderNumber) == "number" then
		local car = folder:FindFirstChild("CustomerCar_" .. orderNumber)
		if car and car:IsA("Model") and car.PrimaryPart ~= nil then
			return car.PrimaryPart
		end
	end
	return lowestOrderPart(plot, "CustomerCar_")
end

-- CM2-AUDITFIX1b: the plot's displayed tree models no customer has reserved.
local function displayTrees(plot: Instance?): number
	local display = plot and plot:FindFirstChild("DisplayedTrees")
	if display == nil then
		return 0
	end
	local count = 0
	for _, child in display:GetChildren() do
		if child:IsA("Model") and child:GetAttribute("Reserved") ~= true then
			count += 1
		end
	end
	return count
end

local function closeLotManagerButton(): GuiObject?
	local main = playerGui:FindFirstChild("ChristmasMarketUI")
	local manager = main and main:FindFirstChild("LotManager")
	return guiObject(manager and manager:FindFirstChild("CloseLotManager", true))
end

-- State -------------------------------------------------------------------------------------

local lastStep: any = player:GetAttribute("TutorialStep")
local doneUntil: number? = nil
local armedUntil: number? = nil
local failedUntil: number? = nil
local sending = false
local dismissed = false
local guiTarget: GuiObject? = nil
local arrowOnTarget = false
local arrowGlyphSide = "right" -- CM2-TUTDROP: the side the arrow's glyph shows (◀ = right of the target)
local arrowSide: string? = nil -- CM2-TUTDROP: the placed side while the arrow is visible
local arrowBox: { x: number, y: number, w: number, h: number }? = nil
local renderConnection: RBXScriptConnection? = nil
local bobConnection: RBXScriptConnection? = nil
-- CM2-TUT5: the last hint for the Studio hook "tutorialHint".
local lastHint: { key: string?, world: string?, gui: string? } = { key = nil, world = nil, gui = nil }
-- CM2-AUDITFIX1b: the post-tutorial stock coach's throttle.
local coachState: TutorialHint.CoachState = { shownSince = nil, cooldownUntil = 0 }

local ARROW_GLYPH = { right = "tutorialArrow", left = "tutorialArrowRight", below = "tutorialArrowUp" }

local function reducedMotion(): boolean
	local ok, value = pcall(function()
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

local function placeOverlays()
	local target = guiTarget
	if target == nil then
		arrowSide = nil
		arrowBox = nil
		return
	end
	if not shown(target) then
		highlight.Visible = false
		arrow.Visible = false
		arrowSide = nil
		arrowBox = nil
		return
	end
	-- Positions are relative to this ScreenGui; both guis share one coordinate space.
	local origin = gui.AbsolutePosition
	local position = target.AbsolutePosition - origin
	local size = target.AbsoluteSize
	local pad = BAR.highlightPad
	highlight.Position = UDim2.fromOffset(position.X - pad, position.Y - pad)
	highlight.Size = UDim2.fromOffset(size.X + 2 * pad, size.Y + 2 * pad)
	highlight.Visible = true
	-- CM2-TUTDROP: side-aware, kept inside the ScreenGui; pulses toward the target.
	local placement = TutorialHint.arrowPlacement(
		{ x = position.X, y = position.Y, w = size.X, h = size.Y },
		gui.AbsoluteSize.X,
		gui.AbsoluteSize.Y,
		BAR.arrowSize,
		BAR.arrowGap,
		BAR.edgeMargin
	)
	if placement.side ~= arrowGlyphSide then
		arrowGlyphSide = placement.side
		arrow.Text = localized(ARROW_GLYPH[placement.side])
	end
	local dx, dy = 0, 0
	if reducedMotion() then
		stroke.Thickness = BAR.pulseStrokeStill
	else
		local p = 0.5 + 0.5 * math.sin(2 * math.pi * os.clock() / BAR.pulseSeconds)
		local nudge = BAR.pulseNudge * p
		if placement.side == "right" then
			dx = -nudge
		elseif placement.side == "left" then
			dx = nudge
		else
			dy = -nudge
		end
		stroke.Thickness = BAR.pulseStrokeMin + (BAR.pulseStrokeMax - BAR.pulseStrokeMin) * p
	end
	arrow.Position = UDim2.fromOffset(placement.x + dx, placement.y + dy)
	arrow.Visible = arrowOnTarget
	if arrowOnTarget then
		arrowSide = placement.side
		arrowBox = { x = placement.x + dx, y = placement.y + dy, w = BAR.arrowSize, h = BAR.arrowSize }
	else
		arrowSide = nil
		arrowBox = nil
	end
end

-- CM2-TUTDROP: the nearest ScrollingFrame between the target and its LayerCollector moves so the
-- target lies inside its window (clamped to the canvas). Called once per target change.
local function scrollIntoView(target: GuiObject)
	local current = target.Parent
	local frame: ScrollingFrame? = nil
	while current ~= nil and not current:IsA("LayerCollector") do
		if current:IsA("ScrollingFrame") then
			frame = current
			break
		end
		current = current.Parent
	end
	if frame == nil then
		return
	end
	local itemPos, itemSize = target.AbsolutePosition, target.AbsoluteSize
	local viewPos, viewSize = frame.AbsolutePosition, frame.AbsoluteWindowSize
	local dy =
		TutorialHint.scrollDelta(itemPos.Y, itemPos.Y + itemSize.Y, viewPos.Y, viewPos.Y + viewSize.Y, BAR.scrollPad)
	local dx =
		TutorialHint.scrollDelta(itemPos.X, itemPos.X + itemSize.X, viewPos.X, viewPos.X + viewSize.X, BAR.scrollPad)
	if dx == 0 and dy == 0 then
		return
	end
	local maxX = math.max(0, frame.AbsoluteCanvasSize.X - viewSize.X)
	local maxY = math.max(0, frame.AbsoluteCanvasSize.Y - viewSize.Y)
	local canvas = frame.CanvasPosition
	frame.CanvasPosition = Vector2.new(math.clamp(canvas.X + dx, 0, maxX), math.clamp(canvas.Y + dy, 0, maxY))
end

local function setGuiTarget(target: GuiObject?, withArrow: boolean)
	local previous = guiTarget
	guiTarget = target
	arrowOnTarget = withArrow and target ~= nil
	if target == nil then
		highlight.Visible = false
		arrow.Visible = false
		arrowSide = nil
		arrowBox = nil
		if renderConnection then
			renderConnection:Disconnect()
			renderConnection = nil
		end
		return
	end
	if target ~= previous then
		scrollIntoView(target)
	end
	if renderConnection == nil then
		renderConnection = RunService.RenderStepped:Connect(placeOverlays)
	end
	placeOverlays()
end

-- CM2-TUT5: the world arrow bobs while enabled, not under reduced motion (as DecorBadge).
local function updateBob()
	if worldArrow.Enabled and not reducedMotion() then
		if bobConnection == nil then
			bobConnection = RunService.RenderStepped:Connect(function()
				local phase = 2 * math.pi * os.clock() / BAR.worldArrowBobSeconds
				worldArrow.StudsOffset =
					Vector3.new(0, BAR.worldArrowStuds + BAR.worldArrowBobStuds * math.sin(phase), 0)
			end)
		end
		return
	end
	if bobConnection ~= nil then
		bobConnection:Disconnect()
		bobConnection = nil
	end
	worldArrow.StudsOffset = Vector3.new(0, BAR.worldArrowStuds, 0)
end

local function setWorldTarget(part: BasePart?)
	worldArrow.Adornee = part
	worldArrow.Enabled = part ~= nil
	TutorialTrail.setTarget(part)
	updateBob()
end

-- CM2-ONB3B: Studio hook "trail": the trail's state beside the world arrow's.
UiKit.setStudioAction("trail", function()
	local report = TutorialTrail.report()
	return { ok = true, enabled = report.enabled, target = report.target, worldArrow = worldArrow.Enabled }
end)

local function showBar(text: string?, withSkip: boolean)
	if text == nil then
		bar.Visible = false
		return
	end
	if not textShown and not withSkip then
		bar.Visible = false
		return
	end
	local now = os.clock()
	if failedUntil ~= nil and now < failedUntil then
		hintText.Text = localized("tutorialSkipFailed")
	else
		hintText.Text = text
	end
	local armed = armedUntil ~= nil and now < armedUntil
	skipButton.Text = localized(if armed then "tutorialSkipConfirm" else "tutorialSkip")
	skipButton.Visible = withSkip
	bar.Visible = true
end

local function hideAll()
	showBar(nil, false)
	setGuiTarget(nil, false)
	setWorldTarget(nil)
	lastHint = { key = nil, world = nil, gui = nil }
end

-- CM2-TUT5: what the player sees, as TutorialHint input, plus the parts the world symbols name.
-- Only the step's own inputs are read (the table reads no others).
local function hintInput(step: string, held: string?, plot: Instance?): (TutorialHint.Input, { [string]: BasePart? })
	local input: TutorialHint.Input = { step = step, held = held }
	local parts: { [string]: BasePart? } = {}
	if step == "Order" then
		input.computerOpen = UiKit.isComputerOpen()
		input.nearComputer = nearPrompt(computerPrompt(plot))
		parts.Computer = computerSpot(plot)
	elseif step == "Stock" then
		local withTrees, arriving = bayTargets(plot)
		input.hasBayTrees = withTrees ~= nil
		input.nearBay = withTrees ~= nil and nearStockPrompt(withTrees)
		input.hasArriving = arriving ~= nil
		parts.Bay = withTrees
		parts.ArrivingBay = arriving
		-- CM2-AUDITFIX1b (A-02): with empty bays and nothing coming, Stock leads to the computer.
		input.computerOpen = UiKit.isComputerOpen()
		input.nearComputer = nearPrompt(computerPrompt(plot))
		parts.Computer = computerSpot(plot)
	elseif step == "Checkout" then
		local base = counterBase(plot)
		input.customerAtCounter = promptEnabled(base, "CheckoutPrompt")
		input.nearCounter = nearPrompt(base and base:FindFirstChild("CheckoutPrompt")) -- Amendment 1 (B-06c)
		parts.Counter = base
		-- CM2-AUDITFIX1b (A-01): no free tree on the lot leads back to the bay.
		local withTrees = bayTargets(plot)
		input.hasBayTrees = withTrees ~= nil
		input.nearBay = withTrees ~= nil and nearStockPrompt(withTrees)
		input.hasLotTree = displayTrees(plot) > 0
		parts.Bay = withTrees
	else
		local carried = carriedTree()
		local pickup = lowestOrderPart(plot, "PickupTree_")
		input.carrying = carried ~= nil
		input.carriedNetted = carried ~= nil and carried:GetAttribute("Netted") == true
		input.nearMachine = nearPrompt(netTreePrompt(plot))
		input.hasPickupTree = pickup ~= nil
		parts.NetMachine = netMachinePart(plot)
		parts.PickupTree = pickup
		parts.Car = carPart(plot, carried)
	end
	return input, parts
end

local function guiFor(symbol: string?): GuiObject?
	if symbol == "LotManagerButton" then
		return lotManagerButton()
	elseif symbol == "Supplier" then
		local tab, order = supplierTargets()
		return if shown(order) then order else tab
	elseif symbol == "CloseLotManager" then
		return closeLotManagerButton()
	end
	return nil
end

-- Refresh -----------------------------------------------------------------------------------

-- CM2-AUDITFIX1b (C-03): after the tutorial, "Stock your new trees!" over the bay (no Skip).
local function refreshCoach()
	local plot = plotModel()
	local withTrees = bayTargets(plot)
	local input: TutorialHint.CoachInput = {
		phase = UiKit.postTutorialPhase(),
		blocked = UiKit.heldModal() ~= nil or UiKit.isComputerOpen(),
		hasBayTrees = withTrees ~= nil,
		nearBay = withTrees ~= nil and nearStockPrompt(withTrees),
		displayTrees = displayTrees(plot),
	}
	local hint = TutorialHint.coach(input, coachState, os.clock(), UiTheme.TutorialCoach)
	if hint.bar and hint.key ~= nil then
		showBar(localized(hint.key), false)
		setGuiTarget(nil, false)
		setWorldTarget(withTrees)
		lastHint = { key = hint.key, world = hint.world, gui = nil }
	else
		hideAll()
	end
end

local function refresh()
	if player:GetAttribute("CompanyReady") ~= true or UiKit.baseLayerOpen() then
		hideAll()
		return
	end
	setDocked(UiKit.heldModal() == "Stocking")
	setLow(UiKit.isComputerOpen())
	local now = os.clock()
	if doneUntil ~= nil then
		if now < doneUntil then
			showBar(localized("tutorialDone"), false)
			setGuiTarget(nil, false)
			setWorldTarget(nil)
			lastHint = { key = "tutorialDone", world = nil, gui = nil }
			return
		end
		doneUntil = nil
	end
	local step = player:GetAttribute("TutorialStep")
	if step == "Done" or step == "Skipped" then
		refreshCoach()
		return
	end
	if dismissed or type(step) ~= "string" or not ACTIVE_STEPS[step] then
		hideAll()
		return
	end
	local held = UiKit.heldModal()
	local input, parts = hintInput(step, held, plotModel())
	local hint = TutorialHint.pick(input)
	lastHint = { key = hint.key, world = hint.world, gui = hint.gui }
	if hint.bar and hint.key ~= nil then
		showBar(localized(hint.key), true)
	else
		showBar(nil, false)
	end
	-- Every GUI target gets the arrow; a missing part hides only its pointer, the text stays.
	setGuiTarget(guiFor(hint.gui), true)
	setWorldTarget(if hint.world ~= nil then parts[hint.world] else nil)
end

-- CM2-AUDITFIX1b: the hint bar's and the GUI target's absolute boxes overlap (false when either is hidden).
local function barOverlapsTarget(): boolean
	local target = guiTarget
	if not bar.Visible or target == nil or not shown(target) then
		return false
	end
	local a, aSize = bar.AbsolutePosition, bar.AbsoluteSize
	local b, bSize = target.AbsolutePosition, target.AbsoluteSize
	return a.X < b.X + bSize.X and b.X < a.X + aSize.X and a.Y < b.Y + bSize.Y and b.Y < a.Y + aSize.Y
end

-- CM2-TUT5: Studio hook "tutorialHint": the current hint after a fresh refresh.
UiKit.setStudioAction("tutorialHint", function()
	refresh()
	local part = worldArrow.Adornee
	return {
		ok = true,
		step = player:GetAttribute("TutorialStep"),
		key = lastHint.key,
		world = lastHint.world,
		worldPart = if worldArrow.Enabled and part ~= nil then part.Name else nil,
		gui = lastHint.gui,
		guiTarget = if guiTarget ~= nil then guiTarget.Name else nil,
		arrowSide = if arrow.Visible then arrowSide else nil, -- CM2-TUTDROP
		arrowInside = if arrow.Visible and arrowBox ~= nil
			then arrowBox.x >= 0
				and arrowBox.y >= 0
				and arrowBox.x + arrowBox.w <= gui.AbsoluteSize.X
				and arrowBox.y + arrowBox.h <= gui.AbsoluteSize.Y
			else nil,
		barVisible = bar.Visible,
		text = if bar.Visible then hintText.Text else nil,
		skip = skipButton.Visible, -- CM2-AUDITFIX1b
		barOverlapsTarget = barOverlapsTarget(), -- CM2-AUDITFIX1b
	}
end)

-- Skip --------------------------------------------------------------------------------------

UiKit.onActivated(skipButton, function()
	if sending then
		return
	end
	local now = os.clock()
	if armedUntil == nil or now >= armedUntil then
		armedUntil = now + BAR.confirmSeconds
		refresh()
		task.delay(BAR.confirmSeconds, refresh)
		return
	end
	armedUntil = nil
	sending = true
	local response = UiKit.request(remote, "Tutorial.Skip", {})
	sending = false
	if response.ok or response.errorCode == "TutorialDone" then
		-- Hidden until the server's next TutorialStep value; the client never sets the step.
		dismissed = true
		hideAll()
		return
	end
	failedUntil = os.clock() + FAILED_SECONDS
	refresh()
	task.delay(FAILED_SECONDS, refresh)
end)

player:GetAttributeChangedSignal("TutorialStep"):Connect(function()
	local step = player:GetAttribute("TutorialStep")
	-- CM2-AUDITFIX1a: Done or Skipped starts the post-tutorial order (PostTutorial).
	if type(lastStep) == "string" and ACTIVE_STEPS[lastStep] and (step == "Done" or step == "Skipped") then
		UiKit.setTutorialDoneAt(os.clock())
		UiKit.markPopup("done")
	end
	if type(lastStep) == "string" and ACTIVE_STEPS[lastStep] and step == "Done" then
		doneUntil = os.clock() + BAR.doneSeconds
	else
		doneUntil = nil
	end
	lastStep = step
	dismissed = false
	armedUntil = nil
	failedUntil = nil
	refresh()
end)

player:GetAttributeChangedSignal("CompanyReady"):Connect(function()
	coachState = { shownSince = nil, cooldownUntil = 0 } -- CM2-AUDITFIX1b
	refresh()
end)
UiKit.onComputerToggled(function()
	refresh()
end)

task.spawn(function()
	while true do
		refresh()
		task.wait(BAR.refreshSeconds)
	end
end)
