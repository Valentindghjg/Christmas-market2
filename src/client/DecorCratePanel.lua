--!strict
-- Decor crate panel (CM2-DECO3, docs/plans/CM2-DECO3.md): the Decorate tile [B] opens the placeable
-- crate items from the company summary (`summary.decorCrate`) in a grid like DECO1's shop. Place
-- closes the panel and starts DecorPlaceMode; the server checks Decor.Place again (crate, limit,
-- spot). The greyed Place button is not an authority boundary.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventCalendar = require(Shared:WaitForChild("AdventCalendar"))
local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
local DecorShop = require(Shared:WaitForChild("DecorShop")) -- CM2-DECORECON-b A3: nameKey
local SocialToast = require(Shared:WaitForChild("SocialToast")) -- CM2-SHOPAPPEAL-c Amendment 1
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local LotManager = require(script.Parent:WaitForChild("LotManager") :: ModuleScript)
local DecorPicture = require(script.Parent:WaitForChild("DecorPicture") :: ModuleScript)
local DecorBadge = require(script.Parent:WaitForChild("DecorBadge") :: ModuleScript) -- CM2-DECORECON-a
local DecorPlaceMode = require(script.Parent:WaitForChild("DecorPlaceMode") :: ModuleScript)

local DecorCratePanel = {}

export type Panel = { render: (summary: any?) -> () }

local MODAL_ID = "DecorCrate"
local BUTTON_HEIGHT = UiTheme.MinTouch
local CLOSE_WIDTH = 120
local SCROLL_BAR = 6
local CELL_PAD = 6
local LINE_HEIGHT = 18

local localized = UiKit.localized
local localizedFormat = UiKit.localizedFormat
local textLabel = UiKit.label
local textButton = UiKit.button

local PANEL = UiKit.Colors.Panel
local ROW = UiKit.Colors.Row
local PRIMARY = UiKit.Colors.Primary
local SAND = UiKit.Colors.Sand

local function isCount(value: unknown): boolean
	return type(value) == "number" and value == value and value >= 0 and value < math.huge
end

-- The crate rows of a summary ({ id, count } for known ids) plus placed and max; nil without a crate.
local function crateOf(summary: any?): { items: { any }, placed: number, max: number }?
	local crate = if type(summary) == "table" then summary.decorCrate else nil
	if type(crate) ~= "table" then
		return nil
	end
	local rows = {}
	local items = if type(crate.items) == "table" then crate.items else {}
	for _, item in ipairs(items) do
		if type(item) == "table" and DecorFootprint.size(item.id) ~= nil and isCount(item.count) then
			table.insert(rows, item)
		end
	end
	return {
		items = rows,
		placed = if isCount(crate.placed) then crate.placed else 0,
		max = if isCount(crate.max) then crate.max else 0,
	}
end

function DecorCratePanel.new(context: LotManager.TabContext): Panel
	-- Layout --------------------------------------------------------------------------------

	local gui = UiKit.screenGui("DecorCrateUI", 15)
	local tile = UiKit.addActionTile("DecorateTile", "decorateTile", 20, "decorate", Enum.KeyCode.B)

	local panel = Instance.new("Frame")
	panel.Name = "DecorCratePanel"
	panel.BackgroundColor3 = PANEL
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Visible = false
	panel.Parent = gui
	UiKit.window(panel)
	UiKit.padding(panel, 12)

	local title = textLabel(panel, "Title", localized("decorCrateTitle"), UiTheme.TextSize.Title)
	UiKit.headerBand(title, "decor", "center")
	title.Size = UDim2.new(1, 0, 0, 30)

	local grid = Instance.new("ScrollingFrame")
	grid.Name = "Grid"
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.CanvasSize = UDim2.new()
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.ScrollingDirection = Enum.ScrollingDirection.Y
	grid.ScrollBarThickness = SCROLL_BAR
	UiKit.clipInset(grid)
	grid.Parent = panel
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.FillDirection = Enum.FillDirection.Horizontal
	gridLayout.CellPadding = UDim2.fromOffset(UiTheme.DecorShopGrid.gap, UiTheme.DecorShopGrid.gap)
	gridLayout.Parent = grid

	local empty = textLabel(grid, "Empty", localized("decorCrateEmpty"), UiTheme.TextSize.Body)
	empty.LayoutOrder = 0
	empty.TextWrapped = true
	empty.Visible = false
	-- CM2-AUDITFIX1c (C-06): the empty crate leads to the decor shop.
	local emptyShop = UiKit.button(grid, "EmptyShop", localized("decorCrateShopButton"), UiKit.Colors.Primary)
	emptyShop.LayoutOrder = 1
	emptyShop.Visible = false

	local footer = Instance.new("Frame")
	footer.Name = "Footer"
	footer.BackgroundTransparency = 1
	footer.BorderSizePixel = 0
	footer.Parent = panel

	local placedLabel = textLabel(footer, "Placed", "", UiTheme.TextSize.Small)
	placedLabel.Size = UDim2.new(1, -(CLOSE_WIDTH + 8), 1, 0)
	placedLabel.TextWrapped = true

	local closeButton = textButton(footer, "CloseButton", localized("closeGlyph"), SAND)
	closeButton.AnchorPoint = Vector2.new(1, 1)
	closeButton.Position = UDim2.fromScale(1, 1)
	closeButton.Size = UDim2.fromOffset(CLOSE_WIDTH, BUTTON_HEIGHT)
	UiKit.setButtonKind(closeButton, "close")
	UiKit.setIcon(closeButton, "close", "left")
	UiKit.cornerClose(closeButton)

	local spec = UiTheme.Dialogs.Decor
	UiKit.bindDialog(gui, { frame = panel, list = grid, footer = footer, rightHeader = title }, spec)
	UiKit.onLayout(gui, function(m)
		placedLabel.Size = if m.compact then UDim2.new(1, -(CLOSE_WIDTH + 8), 1, 0) else UDim2.fromScale(1, 1)
		local box = UiTheme.dialogLayout(m, spec).list
		local width = if box then box.w else grid.AbsoluteSize.X
		-- CM2-LIVEFIX1: the cells share the width inside the clip padding (no empty strip).
		local pad = UiTheme.clipPadding(SCROLL_BAR)
		local cols, cellW, cellH = UiTheme.decorShopCell(width - pad.left - pad.right, m.compact)
		gridLayout.CellSize = UDim2.fromOffset(cellW, cellH)
		gridLayout.FillDirectionMaxCells = cols
	end)

	-- State ---------------------------------------------------------------------------------

	local crate: { items: { any }, placed: number, max: number }? = nil
	local cells: { [string]: Frame } = {}

	local function isReady(): boolean
		return player:GetAttribute("CompanyReady") == true
	end

	-- Cells ---------------------------------------------------------------------------------

	local place: (id: string) -> ()

	local function buildCell(id: string): Frame
		local cell = Instance.new("Frame")
		cell.Name = "Crate_" .. id
		cell.BackgroundColor3 = ROW
		cell.BorderSizePixel = 0
		UiKit.card(cell)

		local share = UiTheme.DecorShopGrid.pictureShare
		if DecorPicture.fill(cell, id) then
			local picture = cell:FindFirstChild("Picture") :: GuiObject
			picture.Size = UDim2.fromScale(1, share)
		else
			-- Studio override only: placeable without a landed model.
			local picture = textLabel(cell, "Picture", "", UiTheme.TextSize.Small)
			picture.Size = UDim2.fromScale(1, share)
			UiKit.setIcon(picture, "decor", "top")
		end

		-- CM2-ADVRULES: the calendar-only Advent decor carries a "Limited" pill on its picture.
		if AdventCalendar.isLimitedDecor(id) then
			local picture = cell:FindFirstChild("Picture") :: GuiObject
			local tag = textLabel(cell, "LimitedTag", localized("decorLimited"), UiTheme.TextSize.Small)
			tag.BackgroundTransparency = 0
			tag.BackgroundColor3 = UiKit.Colors.Red
			tag.TextColor3 = UiKit.Colors.Cream
			tag.Position = UDim2.fromOffset(4, 4)
			tag.Size = UDim2.fromOffset(0, 20)
			tag.AutomaticSize = Enum.AutomaticSize.X
			tag.ZIndex = picture.ZIndex + 1
			local tagCorner = Instance.new("UICorner")
			tagCorner.CornerRadius = UDim.new(0, 6)
			tagCorner.Parent = tag
			local tagPadding = Instance.new("UIPadding")
			tagPadding.PaddingLeft = UDim.new(0, 6)
			tagPadding.PaddingRight = UDim.new(0, 6)
			tagPadding.Parent = tag
		end

		local body = Instance.new("Frame")
		body.Name = "Body"
		body.BackgroundTransparency = 1
		body.BorderSizePixel = 0
		body.Position = UDim2.fromScale(0, share)
		body.Size = UDim2.fromScale(1, 1 - share)
		body.Parent = cell
		local bodyPadding = Instance.new("UIPadding")
		bodyPadding.PaddingLeft = UDim.new(0, CELL_PAD)
		bodyPadding.PaddingRight = UDim.new(0, CELL_PAD)
		bodyPadding.PaddingBottom = UDim.new(0, CELL_PAD)
		bodyPadding.Parent = body

		local name = textLabel(body, "Name", localized(DecorShop.nameKey(id)), UiTheme.TextSize.Body)
		name.Size = UDim2.new(1, 0, 0, LINE_HEIGHT)

		local count = textLabel(body, "Count", "", UiTheme.TextSize.Small)
		count.Position = UDim2.fromOffset(0, LINE_HEIGHT)
		count.Size = UDim2.new(1, 0, 0, LINE_HEIGHT)

		local button = textButton(body, "PlaceButton", localized("decorPlace"), PRIMARY)
		button.AnchorPoint = Vector2.new(0, 1)
		button.Position = UDim2.fromScale(0, 1)
		button.Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT)
		UiKit.onActivated(button, function()
			if button.Active then
				place(id)
			end
		end)

		DecorBadge.attach(cell, id) -- CM2-DECORECON-a: "+X% customers"
		cell.Parent = grid
		return cell
	end

	local function renderCells()
		local current = crate
		local items = if current then current.items else {}
		local full = current == nil or current.placed >= current.max
		local seen: { [string]: boolean } = {}
		for index, item in ipairs(items) do
			local id = item.id :: string
			seen[id] = true
			local cell = cells[id]
			if cell == nil then
				cell = buildCell(id)
				cells[id] = cell
			end
			cell.LayoutOrder = index
			local body = cell:FindFirstChild("Body") :: Frame
			local count = body:FindFirstChild("Count") :: TextLabel
			local button = body:FindFirstChild("PlaceButton") :: TextButton
			count.Text = localizedFormat("decorCount", item.count)
			UiKit.setEnabled(button, not full, PRIMARY)
			button.Active = not full
		end
		for id, cell in pairs(cells) do
			if not seen[id] then
				cell:Destroy()
				cells[id] = nil
			end
		end
		empty.Visible = #items == 0
		emptyShop.Visible = empty.Visible
		placedLabel.Text = if current then localizedFormat("decorPlacedCount", current.placed, current.max) else ""
	end

	-- Open and close ------------------------------------------------------------------------

	local close: () -> ()

	local function open()
		UiKit.claimModal(MODAL_ID, close)
		panel.Visible = true
		renderCells()
		task.spawn(context.refresh)
	end

	close = function()
		UiKit.releaseModal(MODAL_ID)
		panel.Visible = false
	end

	place = function(id: string)
		close()
		DecorPlaceMode.start(id, context.request, context.refresh)
	end

	local function toggle()
		if panel.Visible then
			close()
		elseif tile.Visible then
			open()
		end
	end

	UiKit.onActivated(closeButton, close)
	UiKit.onActivated(tile, toggle)
	UiKit.onActivated(emptyShop, function()
		close()
		UiKit.requestDecorShop()
	end)

	-- CM2-SHOPAPPEAL-c: "Place it now" on the purchase celebration places the decor when the crate can
	-- take it, else opens the crate. The server checks Decor.Place again.
	-- Amendment 1: a missing item refreshes the summary once (stale crate) and decides again.
	UiKit.onDecorPlaceRequested(function(itemId: string?)
		local choice = SocialToast.placeChoice(crate, itemId, false)
		if choice == "Refresh" then
			context.refresh()
			choice = SocialToast.placeChoice(crate, itemId, true)
		end
		if RunService:IsStudio() then
			print("[DECOR] celebrate place " .. choice .. " " .. tostring(itemId))
		end
		if not tile.Visible then
			return
		end
		if choice == "Place" then
			place(itemId :: string)
		elseif not panel.Visible then
			open()
		end
	end)

	-- B toggles the crate; never while typing, inside a game-processed input or over another modal.
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed or input.KeyCode ~= Enum.KeyCode.B or UserInputService:GetFocusedTextBox() ~= nil then
			return
		end
		local held = UiKit.heldModal()
		if held ~= nil and held ~= MODAL_ID then
			return
		end
		toggle()
	end)

	local function update()
		local shown = isReady() and crate ~= nil
		tile.Visible = shown
		if panel.Visible and not shown then
			close()
		end
	end

	player:GetAttributeChangedSignal("CompanyReady"):Connect(update)
	update()

	local function render(summary: any?)
		crate = crateOf(summary)
		update()
		if panel.Visible then
			renderCells()
		end
	end

	return { render = render }
end

return DecorCratePanel
