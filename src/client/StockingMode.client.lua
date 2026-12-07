--!strict
-- Stocking mode (CM2-G14, docs/archive/plans/CM2-G14.md): the touch-first bar that opens at a receiving
-- bay. Size, rotate, single place, row fill with gap control and store mode, which puts a tree
-- back into receiving. The ghost is a client-only preview under the camera; the server checks
-- every spot again (Stock.Place / Stock.Store), so the preview is presentation only.
-- CM2-PLACEGHOST (docs/plans/CM2-PLACEGHOST.md): each ghost is a translucent, tinted clone of the
-- tree being placed (pooled per size and slot) over the footprint ring; the cylinder stays the
-- fallback when the art is missing or too detailed.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArtLibrary = require(Shared:WaitForChild("ArtLibrary")) -- CM2-PLACEGHOST
local DecorFootprint = require(Shared:WaitForChild("DecorFootprint")) -- CM2-DECO3
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MarketGoods = require(Shared:WaitForChild("MarketGoods")) -- CM2-SEASON2-a
local MarketSeason = require(Shared:WaitForChild("MarketSeason")) -- CM2-SEASON2-a
local GamepadFocus = require(Shared:WaitForChild("GamepadFocus")) -- CM2-GAMEPAD
local HqFrame = require(Shared:WaitForChild("HqFrame")) -- CM2-32/33b
local PlacePointer = require(Shared:WaitForChild("PlacePointer")) -- CM2-DECORPLACE
local Stocking = require(Shared:WaitForChild("Stocking"))
local TreeArt = require(Shared:WaitForChild("TreeArt")) -- CM2-PLACEGHOST
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local PlaceGhost = require(script.Parent:WaitForChild("PlaceGhost") :: ModuleScript) -- CM2-DECORPLACE
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local GamepadNav = require(script.Parent:WaitForChild("GamepadNav") :: ModuleScript) -- CM2-GAMEPAD

local player = Players.LocalPlayer :: Player
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BusinessAction") :: RemoteFunction

local MODAL_ID = "Stocking"
local PLACEMENT = GameConfig.Placement
local GHOST_POOL = 10
local VALID_COLOR = UiKit.Colors.Valid
local INVALID_COLOR = UiKit.Colors.Red
local TREE_HEIGHT = 7 -- studs of needles at display scale 1.0
local SIZE_SCALES = { Small = 0.6, Medium = 0.8, Large = 1.0 }
local PREVIEW_SECONDS = 0.25
local STORE_PICK_DISTANCE = 4
local RESULT_SECONDS = 2
local BAY_CHANGED_SECONDS = 1.5
local AUTO_CLOSE_SECONDS = 0.8 -- CM2-PLACEBAR-CLOSE: keeps "N trees placed." readable
local GAP_MIN_TEXT = 10 -- smallest size the spacing label scales down to

type Session = {
	token: number,
	plot: Model,
	bay: BasePart,
	bayIndex: number,
	speciesId: string,
	sizeId: string,
	rotation: number,
	rowOn: boolean,
	gap: number,
	storeOn: boolean,
	pointer: { x: number, z: number },
	trees: { Stocking.Tree },
	level: number,
	breakArea: Stocking.Position?,
	decor: { Stocking.Box }, -- CM2-DECO3
	lastPreviewAt: number,
	inFlight: boolean,
	closing: boolean,
	closeArmed: boolean, -- CM2-PLACEBAR-CLOSE: set by this player's successful Stock.Place
	result: string?,
	resultError: boolean,
	resultAt: number,
	placeCount: number,
	placeValid: boolean,
	compact: boolean,
	keyCapFits: boolean,
	storeTarget: Model?,
	connections: { RBXScriptConnection },
	gui: ScreenGui,
	ghostFolder: Folder,
	ghosts: { Model },
	templates: { [string]: any }, -- CM2-PLACEGHOST: poolKey -> template or false (cylinder)
	treePool: { [string]: { [number]: PlaceGhost.Ghost } }, -- CM2-PLACEGHOST: poolKey -> slot -> ghost
	holdMouse: Vector2?, -- CM2-PLACEGHOST: the hook's spot holds until the mouse moves
	highlight: Highlight,
	header: TextLabel,
	reason: TextLabel,
	waiting: TextLabel,
	gapLabel: TextLabel,
	keyCap: TextLabel,
	sizeWell: Frame,
	gapWell: Frame,
	buttons: { [string]: TextButton },
}

local session: Session? = nil
local unbindPad: (() -> ())? = nil -- CM2-GAMEPAD

local function padKey(name: string): Enum.KeyCode
	return (Enum.KeyCode :: any)[name]
end
local sessionCounter = 0

local function plotModel(plotId: unknown): Model?
	if type(plotId) ~= "string" then
		return nil
	end
	local world = workspace:FindFirstChild("ChristmasMarketWorld")
	local plots = world and world:FindFirstChild("Plots")
	local plot = plots and plots:FindFirstChild(plotId)
	if plot and plot:IsA("Model") and plot.PrimaryPart then
		return plot
	end
	return nil
end

local function plotCenter(plot: Model): Vector3
	return (plot.PrimaryPart :: BasePart).Position
end

local function plotFacing(plot: Model): number
	return Stocking.facing(plotCenter(plot).Z)
end

local function count(bay: BasePart, sizeId: string): number
	local value = bay:GetAttribute("Count" .. sizeId)
	return if type(value) == "number" then value else 0
end

local function speciesName(speciesId: unknown): string
	return MarketGoods.shortName(speciesId) -- CM2-G9d D10, CM2-SEASON2-a
end

local function errorText(code: unknown): string
	local key = type(code) == "string" and Stocking.ErrorKeys[code]
	if key then
		return UiKit.localized(key)
	end
	return UiKit.localizedFormat("errorStatus", tostring(code))
end

local function firstAvailableSize(bay: BasePart): string?
	for _, sizeId in ipairs(GameConfig.SizeIds) do
		if count(bay, sizeId) > 0 then
			return sizeId
		end
	end
	return nil
end

local function groundY(plot: Model): number
	local ground = plot.PrimaryPart :: BasePart
	return ground.Position.Y + ground.Size.Y / 2
end

local function worldPoint(plot: Model, x: number, z: number): Vector3
	local center = plotCenter(plot)
	return Vector3.new(center.X + x, groundY(plot), center.Z + plotFacing(plot) * z)
end

local function toLotFrame(plot: Model, hit: Vector3): { x: number, z: number }
	local x, z = PlacePointer.lotSpot(plotCenter(plot), plotFacing(plot), hit, 0.5)
	return { x = x, z = z }
end

-- Ghost ----------------------------------------------------------------------------------------

local function ghostPart(parent: Instance, name: string): Part
	local value = Instance.new("Part")
	value.Name = name
	value.Shape = Enum.PartType.Cylinder
	value.Anchored = true
	value.CanCollide = false
	value.CanQuery = false
	value.CanTouch = false
	value.CastShadow = false
	value.Transparency = 0.5
	value.Material = Enum.Material.SmoothPlastic
	value.Parent = parent
	return value
end

local function newGhost(folder: Folder, index: number): Model
	local model = Instance.new("Model")
	model.Name = "StockGhost_" .. index
	ghostPart(model, "Footprint")
	ghostPart(model, "Body")
	model.Parent = folder
	return model
end

-- CM2-SEASON2-a: templates and ghost pools are keyed by season and size, so a season flip
-- builds the new season's ghost on the next pointer move.
local function poolKey(sizeId: string): string
	return MarketSeason.current() .. "/" .. sizeId
end

-- CM2-PLACEGHOST: the pooled tree ghost of `index` for the current size, created on first use;
-- nil when the size has no usable art (the cylinder shows instead).
local function treeGhost(current: Session, index: number): PlaceGhost.Ghost?
	local sizeId = current.sizeId
	local key = poolKey(sizeId)
	local template = current.templates[key]
	if template == nil then
		template = MarketGoods.ghostTemplate( -- CM2-SEASON2-a
			ArtLibrary.root(ReplicatedStorage),
			ArtLibrary.find,
			current.speciesId,
			sizeId,
			PlaceGhost.partCount
		) or false
		current.templates[key] = template
	end
	if template == false then
		return nil
	end
	local pool = current.treePool[key]
	if pool == nil then
		pool = {}
		current.treePool[key] = pool
	end
	local ghost = pool[index]
	if ghost == nil then
		local model = PlaceGhost.modelGhost(template, current.ghostFolder, "StockTreeGhost_" .. index)
		PlaceGhost.stripEffects(model)
		local _, extents = model:GetBoundingBox()
		local scale = MarketGoods.ghostScale(current.speciesId, sizeId, extents.Y) -- CM2-SEASON2-a: as placed
		if scale ~= 1 then
			model:ScaleTo(scale)
		end
		ghost = PlaceGhost.record(model)
		pool[index] = ghost
	end
	return ghost
end

-- Places slot `index`: the footprint disc of diameter 2r, and the tree ghost (or, without art,
-- the body cylinder), tinted green when valid and red when not.
local function showSlot(current: Session, index: number, position: Vector3, valid: boolean)
	local ghost = current.ghosts[index]
	local sizeId = current.sizeId
	local key = poolKey(sizeId)
	local r = Stocking.radius(sizeId)
	local upright = CFrame.Angles(0, 0, math.pi / 2)
	local color = if valid then VALID_COLOR else INVALID_COLOR
	local footprint = ghost:FindFirstChild("Footprint") :: Part
	footprint.Size = Vector3.new(0.2, 2 * r, 2 * r)
	footprint.CFrame = CFrame.new(position + Vector3.new(0, 0.1, 0)) * upright
	footprint.Color = color
	footprint.Transparency = 0.5
	for poolKeyOf, pool in current.treePool do
		local other = pool[index]
		if poolKeyOf ~= key and other then
			PlaceGhost.show(other, nil)
		end
	end
	local body = ghost:FindFirstChild("Body") :: Part
	local art = treeGhost(current, index)
	if art then
		body.Transparency = 1
		PlaceGhost.show(art, current.ghostFolder)
		PlaceGhost.pose(art, position, current.rotation)
		PlaceGhost.tint(art, TreeArt.ghostColorName(valid), color, TreeArt.GHOST_TINT)
	else
		local height = TREE_HEIGHT * (SIZE_SCALES[sizeId] or 0.8)
		body.Size = Vector3.new(height, r, r)
		body.CFrame = CFrame.new(position + Vector3.new(0, 0.2 + height / 2, 0)) * upright
		body.Color = color
		body.Transparency = 0.5
	end
end

-- Hides slot `index`: footprint, body and every size's tree ghost.
local function hideSlot(current: Session, index: number)
	local ghost = current.ghosts[index]
	local footprint = ghost:FindFirstChild("Footprint") :: Part
	local body = ghost:FindFirstChild("Body") :: Part
	footprint.Transparency = 1
	body.Transparency = 1
	for _, pool in current.treePool do
		local art = pool[index]
		if art then
			PlaceGhost.show(art, nil)
		end
	end
end

-- Exit -----------------------------------------------------------------------------------------

local function exit()
	local current = session
	if current == nil then
		return
	end
	session = nil
	for _, connection in current.connections do
		connection:Disconnect()
	end
	if unbindPad then
		unbindPad()
		unbindPad = nil
	end
	UiKit.releaseModal(MODAL_ID)
	for _, pool in current.treePool do -- CM2-PLACEGHOST: hidden ghosts sit outside the folder
		for _, art in pool do
			art.model:Destroy()
		end
	end
	current.ghostFolder:Destroy()
	current.gui:Destroy()
end

-- CM2-PLACEBAR-CLOSE: once this player's place emptied the bay (every size at 0), leave the
-- session after a short pause, the same path as Done. Done or another exit first wins.
local function maybeAutoClose(current: Session)
	if session ~= current or current.closing then
		return
	end
	local bay = current.bay
	local remaining = count(bay, "Small") + count(bay, "Medium") + count(bay, "Large")
	if not Stocking.shouldAutoClose(remaining, current.closeArmed, current.storeOn) then
		return
	end
	current.closing = true
	task.delay(AUTO_CLOSE_SECONDS, function()
		if session == current then
			exit()
		end
	end)
end

-- CM2-DECO3: the footprint boxes of the placed decor in the plot's Decor folder.
local function decorBoxes(plot: Model): { Stocking.Box }
	local boxes: { Stocking.Box } = {}
	local folder = plot:FindFirstChild("Decor")
	if folder then
		for _, model in folder:GetChildren() do
			local x, z, yaw = model:GetAttribute("LotX"), model:GetAttribute("LotZ"), model:GetAttribute("Yaw")
			if type(x) == "number" and type(z) == "number" and type(yaw) == "number" then
				local box = DecorFootprint.box(model:GetAttribute("ItemId"), x, z, yaw)
				if box then
					table.insert(boxes, box)
				end
			end
		end
	end
	return boxes
end

-- Preview --------------------------------------------------------------------------------------

local function refreshTrees(current: Session)
	local trees: { Stocking.Tree } = {}
	local display = current.plot:FindFirstChild("DisplayedTrees")
	if display then
		for _, model in display:GetChildren() do
			local x, z, sizeId = model:GetAttribute("LotX"), model:GetAttribute("LotZ"), model:GetAttribute("SizeId")
			if type(x) == "number" and type(z) == "number" and type(sizeId) == "string" then
				table.insert(trees, { x = x, z = z, sizeId = sizeId })
			end
		end
	end
	current.trees = trees
	local level = current.plot:GetAttribute("LotExpansionLevel")
	current.level = if type(level) == "number" then level else 0
	-- CM2-25/26: trees may not stand in the staff break area.
	local areaX, areaZ = current.plot:GetAttribute("BreakAreaX"), current.plot:GetAttribute("BreakAreaZ")
	current.breakArea = if type(areaX) == "number" and type(areaZ) == "number" then { x = areaX, z = areaZ } else nil
	current.decor = decorBoxes(current.plot) -- CM2-DECO3
end

local function nearestTree(current: Session): Model?
	local display = current.plot:FindFirstChild("DisplayedTrees")
	if not display then
		return nil
	end
	local best: Model? = nil
	local bestDistance = STORE_PICK_DISTANCE
	for _, model in display:GetChildren() do
		local x, z = model:GetAttribute("LotX"), model:GetAttribute("LotZ")
		if
			model:IsA("Model")
			and string.sub(model.Name, 1, 14) == "DisplayedTree_"
			and type(x) == "number"
			and type(z) == "number"
		then
			local dx, dz = x - current.pointer.x, z - current.pointer.z
			local distance = math.sqrt(dx * dx + dz * dz)
			if distance <= bestDistance then
				best = model
				bestDistance = distance
			end
		end
	end
	return best
end

local function hint(current: Session): string
	if current.storeOn then
		return UiKit.localized("stockingStoreHint")
	end
	if current.rowOn then
		return UiKit.localizedFormat("stockingRowHint", math.min(count(current.bay, current.sizeId), PLACEMENT.RowMax))
	end
	if GamepadNav.isGamepad() then
		return UiKit.localizedFormat("stockingHintGamepad", GamepadNav.keyText(Enum.KeyCode.ButtonR2))
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		return UiKit.localized("stockingHintTouch")
	end
	return UiKit.localized("stockingHintMouse")
end

local function setButton(button: TextButton, text: string, enabled: boolean?)
	button.Text = text
	if enabled ~= nil then
		UiKit.setEnabled(button, enabled, UiKit.Colors.Primary)
	end
end

-- "" once the button's icon image is loaded, else the fallback glyph (a control is never blank).
local function stepperText(button: TextButton, glyph: string): string
	local icon = button:FindFirstChild("Icon")
	if icon ~= nil and icon:IsA("ImageLabel") and icon.IsLoaded then
		return ""
	end
	return glyph
end

-- Restyles a button only when its state signature changes (render runs every frame).
local function restyle(button: TextButton, signature: string, apply: () -> ())
	if button:GetAttribute("BarState") ~= signature then
		button:SetAttribute("BarState", signature)
		apply()
	end
end

-- The layout the preview checks spots against (also the start-spot search, CM2-AUDITFIX1g).
local function layoutInputOf(current: Session): Stocking.LayoutInput
	return {
		lotExpansion = current.level,
		trees = current.trees,
		breakArea = current.breakArea,
		decor = current.decor, -- CM2-DECO3
		-- CM2-32/33b: the HQ frame the server replicated on the plot.
		hq = HqFrame.fromAttributes(
			current.plot:GetAttribute("HqX"),
			current.plot:GetAttribute("HqZ"),
			current.plot:GetAttribute("HqYaw")
		),
	}
end

local function render(current: Session)
	local bay = current.bay
	local available = count(bay, current.sizeId)
	if available < 1 then
		local other = firstAvailableSize(bay)
		if other then
			current.sizeId = other
			available = count(bay, other)
		end
	end
	current.header.Text = UiKit.localizedFormat("stockingPlacing", speciesName(current.speciesId))
	current.waiting.Text =
		UiKit.localizedFormat("stockingWaiting", count(bay, "Small") + count(bay, "Medium") + count(bay, "Large"))

	local carrying = player.Character ~= nil and (player.Character :: Model):FindFirstChild("CarriedTree") ~= nil
	local reasonText: string? = nil
	local errorShown = false
	local valid = false
	current.placeCount = 0
	current.storeTarget = nil
	current.highlight.Adornee = nil

	if current.storeOn then
		for index = 1, #current.ghosts do
			hideSlot(current, index)
		end
		local target = nearestTree(current)
		if target then
			local reserved = target:GetAttribute("Reserved") == true
			current.highlight.Adornee = target
			current.highlight.FillColor = if reserved then INVALID_COLOR else VALID_COLOR
			current.highlight.OutlineColor = if reserved then INVALID_COLOR else VALID_COLOR
			if reserved then
				reasonText = errorText("Reserved")
				errorShown = true
			else
				current.storeTarget = target
				valid = true
			end
		end
	elseif available > 0 then
		local input = layoutInputOf(current)
		local wanted = if current.rowOn then math.min(available, PLACEMENT.RowMax) else 1
		local positions = Stocking.rowPositions(
			current.pointer.x,
			current.pointer.z,
			current.rotation,
			current.sizeId,
			wanted,
			current.gap
		)
		local fits, code, failedAt = Stocking.checkRow(input, positions, current.sizeId)
		local validCount = if fits then #positions else (failedAt or 1) - 1
		for index = 1, #current.ghosts do
			local position = positions[index]
			if position and index <= validCount then
				showSlot(current, index, worldPoint(current.plot, position.x, position.z), true)
			elseif position and index == validCount + 1 and not fits then
				showSlot(current, index, worldPoint(current.plot, position.x, position.z), false)
			else
				hideSlot(current, index)
			end
		end
		if not fits then
			reasonText = errorText(code)
			errorShown = true
		end
		current.placeCount = validCount
		valid = validCount > 0
	else
		for index = 1, #current.ghosts do
			hideSlot(current, index)
		end
	end

	if reasonText == nil then
		if carrying then
			reasonText = UiKit.localized("handsFull")
			errorShown = true
		elseif available < 1 and not current.storeOn then
			reasonText = UiKit.localized("stockingBayEmpty")
		else
			reasonText = hint(current)
		end
	end
	if carrying then
		valid = false
	end
	if current.result and os.clock() - current.resultAt < RESULT_SECONDS then
		reasonText = current.result
		errorShown = current.resultError
	end
	current.reason.Text = reasonText :: string
	UiKit.setStatusError(current.reason, errorShown)
	current.placeValid = valid

	local buttons = current.buttons
	for _, sizeId in ipairs(GameConfig.SizeIds) do
		local button = buttons["Size" .. sizeId]
		local trees = count(bay, sizeId)
		local selected = sizeId == current.sizeId
		setButton(button, UiKit.localizedFormat("stockingSizeSegment", UiKit.localized("sizeShort" .. sizeId), trees))
		restyle(button, `{trees > 0}:{selected}`, function()
			UiKit.setEnabled(button, trees > 0, if selected then UiKit.Colors.Primary else UiKit.Colors.Sand)
			UiKit.setSelected(button, selected)
		end)
	end
	setButton(buttons.Rotate, UiKit.localized("stockingRotate"))
	current.keyCap.Visible = current.keyCapFits
		and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	local rowOn = current.rowOn
	setButton(buttons.Row, UiKit.localized(if rowOn then "stockingRowOn" else "stockingRowOff"))
	restyle(buttons.Row, tostring(rowOn), function()
		UiKit.setFill(buttons.Row, if rowOn then UiKit.Colors.Valid else UiKit.Colors.Sand)
		UiKit.setSelected(buttons.Row, rowOn)
		UiKit.setIconAccent(buttons.Row, rowOn)
	end)
	-- Icon-only stepper (centred minus / plus icons); a plain glyph stands in until the icon image is loaded.
	setButton(buttons.GapDown, stepperText(buttons.GapDown, "-"))
	setButton(buttons.GapUp, stepperText(buttons.GapUp, "+"))
	current.gapLabel.Text = UiKit.localizedFormat("stockingGap", string.format("%.1f", current.gap))
	buttons.GapDown.Visible = rowOn
	buttons.GapUp.Visible = rowOn
	current.gapLabel.Visible = rowOn
	current.gapWell.Visible = rowOn
	local storeOn = current.storeOn
	setButton(buttons.Store, UiKit.localized(if storeOn then "stockingStoreOn" else "stockingStoreOff"))
	restyle(buttons.Store, tostring(storeOn), function()
		UiKit.setFill(buttons.Store, if storeOn then UiKit.Colors.Selected else UiKit.Colors.Sand)
		UiKit.setSelected(buttons.Store, storeOn)
		UiKit.setIconAccent(buttons.Store, storeOn)
	end)
	local placeText = if current.storeOn
		then UiKit.localized("stockingStoreAction")
		elseif current.rowOn and current.placeCount > 1 then UiKit.localizedFormat(
			"stockingPlaceRow",
			current.placeCount
		)
		else UiKit.localized("stockingPlace")
	setButton(buttons.Place, placeText, valid and not current.inFlight)
	setButton(buttons.Done, UiKit.localized("stockingDone"))
end

-- Actions --------------------------------------------------------------------------------------

local function showResult(current: Session, text: string, isError: boolean?)
	current.result = text
	current.resultError = isError == true
	current.resultAt = os.clock()
	render(current)
end

local function place()
	local current = session
	if current == nil or current.inFlight or current.closing then
		return
	end
	render(current)
	if not current.placeValid then
		return
	end
	current.inFlight = true
	render(current)
	local response
	if current.storeOn then
		local target = current.storeTarget :: Model
		response = UiKit.request(remote, "Stock.Store", { placementId = target:GetAttribute("PlacementId") })
	else
		response = UiKit.request(remote, "Stock.Place", {
			bay = current.bayIndex,
			speciesId = current.speciesId,
			sizeId = current.sizeId,
			x = current.pointer.x,
			z = current.pointer.z,
			rotation = current.rotation,
			count = current.placeCount,
			gap = current.gap,
		})
	end
	if session ~= current then
		return
	end
	current.inFlight = false
	if not response.ok then
		current.closeArmed = false -- CM2-PLACEBAR-CLOSE
		showResult(current, errorText(response.errorCode), true)
	elseif current.storeOn then
		showResult(current, UiKit.localized("stockingStored"))
	else
		local placed = if type(response.data) == "table" and type(response.data.placementIds) == "table"
			then #response.data.placementIds
			else current.placeCount
		showResult(
			current,
			if placed == 1
				then UiKit.localized("stockingPlacedOne")
				else UiKit.localizedFormat("stockingPlacedMany", placed)
		)
		current.closeArmed = true -- CM2-PLACEBAR-CLOSE
		maybeAutoClose(current)
	end
end

local function chooseSize(current: Session, sizeId: string)
	current.closeArmed = false -- CM2-PLACEBAR-CLOSE: a size change disarms
	if count(current.bay, sizeId) > 0 then
		current.sizeId = sizeId
	end
	render(current)
end

-- The F key: the next size (wrapping around) that has trees; nothing changes when none has.
local function nextSize(current: Session)
	local sizes = GameConfig.SizeIds
	local start = table.find(sizes, current.sizeId) or 0
	for offset = 1, #sizes do
		local candidate = sizes[(start - 1 + offset) % #sizes + 1]
		if count(current.bay, candidate) > 0 then
			chooseSize(current, candidate)
			return
		end
	end
end

local function rotate(current: Session)
	current.rotation = (current.rotation + PLACEMENT.RotationStep) % 360
	render(current)
end

local function toggleRow(current: Session)
	current.rowOn = not current.rowOn
	current.closeArmed = false -- CM2-PLACEBAR-CLOSE: a mode change disarms
	render(current)
end

local function toggleStore(current: Session)
	current.storeOn = not current.storeOn
	current.closeArmed = false -- CM2-PLACEBAR-CLOSE: Store mode disarms
	render(current)
end

local function changeGap(current: Session, direction: number)
	local gap = PLACEMENT.Gap
	current.gap = math.clamp(current.gap + direction * gap.Step, gap.Min, gap.Max)
	render(current)
end

-- Bar ------------------------------------------------------------------------------------------

local function buildBar(current: Session)
	local gui = current.gui
	local frame = Instance.new("Frame")
	frame.Name = "StockingBar"
	frame:SetAttribute("GamepadFocus", false) -- CM2-GAMEPAD: the bar is reached with the D-pad up shortcut
	frame:SetAttribute("GamepadBar", true)
	frame.BackgroundColor3 = UiKit.Colors.Panel
	frame.BackgroundTransparency = 0.05
	frame.Parent = gui
	UiKit.window(frame)
	local header = UiKit.label(frame, "Header", "", UiTheme.TextSize.Body)
	UiKit.headerBand(header, MarketGoods.icon(current.speciesId), "left")
	local reason = UiKit.label(frame, "Reason", "", UiTheme.TextSize.Small)
	reason.TextColor3 = UiKit.Colors.Muted
	reason.TextWrapped = true
	reason.TextTruncate = Enum.TextTruncate.None
	local waiting = UiKit.label(frame, "Waiting", "", UiTheme.TextSize.Small)
	waiting.TextColor3 = UiKit.Colors.GoldText
	waiting.TextXAlignment = Enum.TextXAlignment.Right
	waiting.TextWrapped = false
	local gapLabel = UiKit.label(frame, "Gap", "", UiTheme.TextSize.Small)
	gapLabel.TextXAlignment = Enum.TextXAlignment.Center
	gapLabel.TextWrapped = true
	gapLabel.TextScaled = true
	local gapLimit = Instance.new("UITextSizeConstraint")
	gapLimit.MaxTextSize = UiTheme.TextSize.Small
	gapLimit.MinTextSize = GAP_MIN_TEXT
	gapLimit.Parent = gapLabel
	local function newWell(name: string): Frame
		local well = Instance.new("Frame")
		well.Name = name
		well.BackgroundColor3 = UiKit.Colors.ListWell
		well.BorderSizePixel = 0
		well.ZIndex = 0
		well.Active = false
		well.Interactable = false
		well.Parent = frame
		UiKit.corner(well, UiTheme.CornerRadius.Button)
		UiKit.setCardKind(well, "well")
		return well
	end
	current.header = header
	current.reason = reason
	current.waiting = waiting
	current.gapLabel = gapLabel
	current.sizeWell = newWell("SizeWell")
	current.gapWell = newWell("GapWell")
	local actions: { [string]: () -> () } = {
		SizeSmall = function()
			chooseSize(current, "Small")
		end,
		SizeMedium = function()
			chooseSize(current, "Medium")
		end,
		SizeLarge = function()
			chooseSize(current, "Large")
		end,
		Rotate = function()
			rotate(current)
		end,
		Row = function()
			toggleRow(current)
		end,
		GapDown = function()
			changeGap(current, -1)
		end,
		GapUp = function()
			changeGap(current, 1)
		end,
		Store = function()
			toggleStore(current)
		end,
		Place = place,
		Done = exit,
	}
	for id, action in pairs(actions) do
		local color = if id == "Place" then UiKit.Colors.Primary else UiKit.Colors.Sand
		local button = UiKit.button(frame, id, "", color, UiTheme.TextSize.Small)
		UiKit.onActivated(button, action)
		current.buttons[id] = button
	end
	local icons = {
		Rotate = UiTheme.StockingIcons.Rotate,
		Row = UiTheme.StockingIcons.Row,
		Store = UiTheme.StockingIcons.Store,
		Done = UiTheme.StockingIcons.Done,
	}
	for id, icon in pairs(icons) do
		UiKit.setIcon(current.buttons[id], icon, "top")
	end
	-- The spacing stepper is icon-only: the icon is centred on the button.
	for _, id in ipairs({ "GapDown", "GapUp" }) do
		current.buttons[id]:SetAttribute("IconCenter", true)
		UiKit.setIcon(current.buttons[id], UiTheme.StockingIcons[id], "left")
	end
	UiKit.setIcon(current.buttons.Place, UiTheme.StockingIcons.Place, "left")
	-- The key cap sits over Rotate's corner as a sibling: the icon padding on Rotate would shift a child.
	local keyCap = UiKit.label(
		frame,
		"KeyCap",
		UserInputService:GetStringForKeyCode(Enum.KeyCode.R),
		UiTheme.StockingKeyCap.textSize
	)
	keyCap.AutoLocalize = false
	keyCap.ZIndex = 3
	keyCap.BackgroundColor3 = UiKit.Colors.ListWell
	keyCap.BackgroundTransparency = 0
	UiKit.corner(keyCap, 4)
	keyCap.FontFace = UiTheme.fontFace("Title")
	keyCap.TextXAlignment = Enum.TextXAlignment.Center
	keyCap.TextTruncate = Enum.TextTruncate.None
	keyCap.Active = false
	keyCap.Interactable = false
	UiKit.setCardKind(keyCap, "well")
	current.keyCap = keyCap
	local function placeBox(item: GuiObject, box: UiTheme.Box)
		item.Position = UDim2.fromOffset(box.x, box.y)
		item.Size = UDim2.fromOffset(box.w, box.h)
	end
	-- A well behind the controls from first to last, grown by 2 px.
	local function placeWell(well: Frame, first: UiTheme.Box, last: UiTheme.Box)
		placeBox(well, {
			x = first.x - 2,
			y = first.y - 2,
			w = last.x + last.w - first.x + 4,
			h = first.h + 4,
		})
	end
	table.insert(
		current.connections,
		UiKit.onLayout(gui, function(m)
			current.compact = m.compact
			local layout = UiTheme.stockingBarLayout(m)
			local controls = layout.controls
			placeBox(frame, layout.frame)
			placeBox(header, layout.header)
			placeBox(reason, layout.reason)
			if layout.waiting then
				placeBox(waiting, layout.waiting)
				waiting.Visible = true
				UiKit.setIcon(reason, "info", "left")
			else
				waiting.Visible = false
				UiKit.clearIcon(reason)
			end
			for id, button in pairs(current.buttons) do
				local box = controls[id]
				if box then
					placeBox(button, box)
				end
			end
			placeBox(gapLabel, controls.Gap)
			placeWell(current.sizeWell, controls.SizeSmall, controls.SizeLarge)
			placeWell(current.gapWell, controls.GapDown, controls.GapUp)
			local cap = current.keyCap
			current.keyCapFits = layout.keyCap ~= nil
			if layout.keyCap then
				placeBox(cap, layout.keyCap)
			end
			cap.Visible = current.keyCapFits and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		end)
	)
end

-- Entry ----------------------------------------------------------------------------------------

local function start(prompt: ProximityPrompt)
	if session ~= nil or player:GetAttribute("CompanyReady") ~= true then
		return
	end
	local bay = prompt.Parent
	local folder = bay and bay.Parent
	local plot = folder and folder.Parent
	if not (bay and bay:IsA("BasePart") and plot and plot:IsA("Model")) then
		return
	end
	local ownPlot = plotModel(player:GetAttribute("PlotId"))
	if ownPlot == nil or ownPlot ~= plot or plot:GetAttribute("PlotId") ~= player:GetAttribute("PlotId") then
		return
	end
	local bayIndex = prompt:GetAttribute("BayIndex")
	local speciesId = bay:GetAttribute("SpeciesId")
	if type(bayIndex) ~= "number" or type(speciesId) ~= "string" or not GameConfig.Trees[speciesId] then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	sessionCounter += 1
	local gui = UiKit.screenGui("StockingUI", 20)
	local ghostFolder = Instance.new("Folder")
	ghostFolder.Name = "StockingGhost"
	ghostFolder.Parent = workspace.CurrentCamera
	local highlight = Instance.new("Highlight")
	highlight.Name = "StoreTarget"
	highlight.FillTransparency = 0.6
	highlight.Parent = ghostFolder
	local pointer = { x = 0, z = 0 }
	if root and root:IsA("BasePart") then
		pointer = toLotFrame(plot, root.Position + root.CFrame.LookVector * 8)
	end
	local current: Session = {
		token = sessionCounter,
		plot = plot,
		bay = bay,
		bayIndex = bayIndex,
		speciesId = speciesId,
		sizeId = firstAvailableSize(bay) or GameConfig.SizeIds[1],
		rotation = 0,
		rowOn = false,
		gap = PLACEMENT.Gap.Default,
		storeOn = false,
		pointer = pointer,
		trees = {},
		level = 0,
		decor = {}, -- CM2-DECO3
		breakArea = nil,
		lastPreviewAt = 0,
		inFlight = false,
		closing = false,
		closeArmed = false,
		result = nil,
		resultError = false,
		resultAt = 0,
		placeCount = 0,
		placeValid = false,
		compact = false,
		keyCapFits = false,
		storeTarget = nil,
		connections = {},
		gui = gui,
		ghostFolder = ghostFolder,
		ghosts = {},
		templates = {}, -- CM2-PLACEGHOST
		treePool = {},
		holdMouse = nil,
		highlight = highlight,
		header = nil :: any,
		reason = nil :: any,
		waiting = nil :: any,
		gapLabel = nil :: any,
		keyCap = nil :: any,
		sizeWell = nil :: any,
		gapWell = nil :: any,
		buttons = {},
	}
	for index = 1, GHOST_POOL do
		table.insert(current.ghosts, newGhost(ghostFolder, index))
		hideSlot(current, index)
	end
	session = current
	UiKit.claimModal(MODAL_ID, exit)
	buildBar(current)
	refreshTrees(current)
	-- CM2-AUDITFIX1g (B-07): the first ghost starts on the nearest valid spot; later moves are unchanged.
	local search = PLACEMENT.StartSearch
	current.pointer = Stocking.nearestValid(
		layoutInputOf(current),
		current.pointer.x,
		current.pointer.z,
		current.sizeId,
		search.step,
		search.maxRadius
	) or current.pointer
	local keys = GamepadFocus.ModeKeys.Stocking
	unbindPad = GamepadNav.bindMode("Stocking", {
		[padKey(keys.Place)] = place,
		[padKey(keys.Rotate)] = function()
			rotate(current)
		end,
		[padKey(keys.NextSize)] = function()
			nextSize(current)
		end,
		[padKey(keys.Row)] = function()
			toggleRow(current)
		end,
		[padKey(keys.Store)] = function()
			toggleStore(current)
		end,
		[padKey(keys.GapDown)] = function()
			changeGap(current, -1)
		end,
		[padKey(keys.GapUp)] = function()
			changeGap(current, 1)
		end,
	}, true)

	local function track(connection: RBXScriptConnection)
		table.insert(current.connections, connection)
	end
	track(player:GetAttributeChangedSignal("CompanyReady"):Connect(function()
		if player:GetAttribute("CompanyReady") ~= true then
			exit()
		end
	end))
	track(player:GetAttributeChangedSignal("ActiveSaveId"):Connect(exit))
	if humanoid then
		track(humanoid.Died:Connect(exit))
	end
	track(player.CharacterRemoving:Connect(exit))
	track(bay.AttributeChanged:Connect(function()
		if session ~= current or current.closing then
			return
		end
		local now = bay:GetAttribute("SpeciesId")
		if type(now) == "string" and now ~= "" and now ~= current.speciesId then
			-- Another species took this bay: say why, then leave stocking mode.
			current.closing = true
			showResult(current, UiKit.localized("stockBayChanged"), true)
			task.delay(BAY_CHANGED_SECONDS, function()
				if session == current then
					exit()
				end
			end)
			return
		end
		maybeAutoClose(current) -- CM2-PLACEBAR-CLOSE
		render(current)
	end))

	local touchStarts: { [InputObject]: { at: number, position: Vector3 } } = {}
	track(UserInputService.InputBegan:Connect(function(input, processed)
		if processed or session ~= current then
			return
		end
		if input.UserInputType == Enum.UserInputType.Touch then
			touchStarts[input] = { at = os.clock(), position = input.Position }
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			place()
		elseif input.UserInputType == Enum.UserInputType.Keyboard then
			local key = input.KeyCode
			if key == Enum.KeyCode.F then
				nextSize(current)
			elseif key == Enum.KeyCode.R then
				rotate(current)
			elseif key == Enum.KeyCode.L then
				toggleRow(current)
			elseif key == Enum.KeyCode.G then
				toggleStore(current)
			elseif key == Enum.KeyCode.Q then
				exit()
			elseif key == Enum.KeyCode.Minus then
				changeGap(current, -1)
			elseif key == Enum.KeyCode.Equals then
				changeGap(current, 1)
			end
		end
	end))
	track(UserInputService.InputEnded:Connect(function(input, processed)
		if input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local began = touchStarts[input]
		touchStarts[input] = nil
		if processed or began == nil or session ~= current then
			return
		end
		local moved = (input.Position - began.position).Magnitude
		if not PlacePointer.isTap(os.clock() - began.at, moved) then
			return
		end
		local camera = workspace.CurrentCamera
		local hit = PlaceGhost.lotHit(plot, camera:ScreenPointToRay(input.Position.X, input.Position.Y), false)
		if hit then
			current.pointer = toLotFrame(plot, hit)
			render(current)
		end
	end))
	track(RunService.RenderStepped:Connect(function()
		if session ~= current then
			return
		end
		if os.clock() - current.lastPreviewAt >= PREVIEW_SECONDS then
			current.lastPreviewAt = os.clock()
			refreshTrees(current)
		end
		if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then
			local camera = workspace.CurrentCamera
			if GamepadNav.isGamepad() then
				-- CM2-GAMEPAD: the centre reticle
				local hit = PlaceGhost.lotHit(plot, GamepadNav.aimRay(), false)
				if hit then
					current.pointer = toLotFrame(plot, hit)
				end
			else
				local mouse = UserInputService:GetMouseLocation()
				local held = current.holdMouse
				-- CM2-PLACEGHOST: a hook spot holds the pointer until the mouse moves.
				if held == nil or PlacePointer.mouseMoved(held, mouse) then
					current.holdMouse = nil
					local hit = PlaceGhost.lotHit(plot, camera:ViewportPointToRay(mouse.X, mouse.Y), false)
					if hit then
						current.pointer = toLotFrame(plot, hit)
					end
				end
			end
		end
		render(current)
	end))
	render(current)
end

-- CM2-PLACEGHOST, Studio only: `open <bayIndex>` (the own plot's stock bay prompt); `state`;
-- `spot <x> <z>` (the lot spot, held until the mouse moves); `size <Small|Medium|Large>`; `row`;
-- `turn`; `close`. Every success returns the mode state.
local function round2(value: number): number
	return math.round(value * 100) / 100
end

local function studioState(): { [string]: any }
	local current = session
	if current == nil then
		local leftovers = 0
		for _, descendant in workspace:GetDescendants() do
			if string.sub(descendant.Name, 1, 15) == "StockTreeGhost_" then
				leftovers += 1
			end
		end
		return { ok = true, open = false, leftovers = leftovers }
	end
	local pooled = 0
	for _, pool in current.treePool do
		for _ in pool do
			pooled += 1
		end
	end
	local ghosts = {}
	local sizePool = current.treePool[poolKey(current.sizeId)]
	for index, ghost in current.ghosts do
		local footprint = ghost:FindFirstChild("Footprint") :: Part
		if footprint.Transparency < 1 then
			local art = sizePool and sizePool[index]
			if art and art.model.Parent == nil then
				art = nil
			end
			local canQuery = false
			local at = footprint.Position
			if art then
				for _, part in art.model:GetDescendants() do
					if part:IsA("BasePart") and part.CanQuery then
						canQuery = true
					end
				end
				at = art.model:GetPivot().Position
			end
			table.insert(ghosts, {
				index = index,
				kind = if art then "art" else "cylinder",
				path = MarketGoods.artPath(current.speciesId, current.sizeId), -- CM2-SEASON2-a
				tint = if art then art.tint else "",
				parts = if art then PlaceGhost.partCount(art.model) else 0,
				canQuery = canQuery,
				px = round2(at.X),
				pz = round2(at.Z),
			})
		end
	end
	return {
		ok = true,
		open = true,
		speciesId = current.speciesId,
		sizeId = current.sizeId,
		rowOn = current.rowOn,
		rotation = current.rotation,
		x = current.pointer.x,
		z = current.pointer.z,
		placeCount = current.placeCount,
		pooled = pooled,
		ghosts = ghosts,
	}
end

local function findBayPrompt(bayIndex: number): ProximityPrompt?
	local plot = plotModel(player:GetAttribute("PlotId"))
	if plot == nil then
		return nil
	end
	for _, descendant in plot:GetDescendants() do
		if
			descendant:IsA("ProximityPrompt")
			and descendant:GetAttribute("PromptKind") == "StockBay"
			and descendant:GetAttribute("BayIndex") == bayIndex
		then
			return descendant
		end
	end
	return nil
end

UiKit.setStudioAction("stockghost", function(arg: string)
	if arg == "state" then
		return studioState()
	end
	local bayText = string.match(arg, "^open (%d+)$")
	local sx, sz = string.match(arg, "^spot (%-?[%d%.]+) (%-?[%d%.]+)$")
	local sizeName = string.match(arg, "^size (%a+)$")
	local validSize = sizeName == "Small" or sizeName == "Medium" or sizeName == "Large"
	local known = bayText ~= nil
		or (tonumber(sx) ~= nil and tonumber(sz) ~= nil)
		or validSize
		or arg == "row"
		or arg == "turn"
		or arg == "close"
	if not known then
		return { ok = false, errorCode = "BadArgument" }
	end
	if bayText ~= nil then
		local prompt = findBayPrompt(tonumber(bayText) :: number)
		if prompt == nil then
			return { ok = false, errorCode = "NoBay" }
		end
		start(prompt)
		return studioState()
	end
	local current = session
	if current == nil then
		return { ok = false, errorCode = "NotOpen" }
	end
	if sx ~= nil then
		current.pointer = { x = tonumber(sx) :: number, z = tonumber(sz) :: number }
		current.holdMouse = UserInputService:GetMouseLocation()
		render(current)
	elseif validSize then
		chooseSize(current, sizeName :: string)
	elseif arg == "row" then
		toggleRow(current)
	elseif arg == "turn" then
		rotate(current)
	else
		exit()
	end
	return studioState()
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, triggeredBy: Player)
	if triggeredBy ~= player or prompt:GetAttribute("PromptKind") ~= "StockBay" then
		return
	end
	start(prompt)
end)
