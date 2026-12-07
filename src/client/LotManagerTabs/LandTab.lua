--!strict
-- Land tab of the Lot Manager (CM2-G9b, docs/archive/plans/CM2-G9b.md; CM2-LMSTYLE-c): the Tree Supplier layout
-- (TabLayout) with the HQ name as the pill, one card each for the lot expansion, parking and HQ ladders and the
-- Elf Workshop (icon row: picture, state, next step with price, Buy; details row: "You need" and "You get") and a
-- summary column. Every requirement row, unlock line and the `ready` flag come from the summary's `progression`
-- table (Progression.summary); the tab computes nothing. Buying is a two-tap confirm that sends the next target
-- (LandView.requestBuy); the server decides. CM2-REBIRTH: a rebirth card after the workshop shows the
-- summary's `rebirth` view (Rebirth.view); its button opens RebirthPanel, the server decides.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local LandView = require(Shared:WaitForChild("LandView"))
local Rebirth = require(Shared:WaitForChild("Rebirth")) -- CM2-REBIRTH
local UiKit = require(script.Parent.Parent:WaitForChild("UiKit") :: ModuleScript)
local RebirthPanel = require(script.Parent.Parent:WaitForChild("RebirthPanel") :: ModuleScript) -- CM2-REBIRTH
local TabLayout = require(script.Parent:WaitForChild("TabLayout") :: ModuleScript)

type TabContext = {
	request: (action: string, payload: { [string]: any }) -> any,
	refresh: () -> (),
	summary: () -> any?,
}
type TabHandle = {
	render: (summary: any?) -> (),
	shown: ((visible: boolean) -> ())?,
}

local LandTab = {}

local CONFIRM_SECONDS = 4
local DETAILS_MIN_TEXT = 11
local DETAILS_MAX_TEXT = 15

-- Per card: kind, name, section key in `progression`, title key.
local SPECS = {
	{
		kind = "LotExpansion",
		name = "Land_LotExpansion",
		section = "lotExpansion",
		titleKey = "landLotTitle",
	},
	{
		kind = "Parking",
		name = "Land_Parking",
		section = "parking",
		titleKey = "landParkingTitle",
	},
	{
		kind = "HQ",
		name = "Land_HQ",
		section = "hq",
		titleKey = "landHqTitle",
	},
	-- CM2-NET4
	{
		kind = "ElectricNetter",
		name = "Land_ElectricNetter",
		section = "electricNetter",
		titleKey = "landNetTitle",
	},
}
local WORKSHOP_NAME = "Land_Workshop"
local REBIRTH_NAME = "Land_Rebirth" -- CM2-REBIRTH

-- The picture badge of a card's row 1; it is rebuilt only when the size changes.
type Picture = {
	row: Frame,
	icon: string,
	picture: Frame?,
	pictureSize: number,
}
type Card = {
	kind: string,
	titleKey: string,
	parts: TabLayout.CardParts,
	row1: Frame,
	row2: Frame,
	status: TextLabel,
	next: TextLabel,
	button: TextButton?,
	needs: TextLabel,
	gets: TextLabel,
	needsLimit: UITextSizeConstraint,
	getsLimit: UITextSizeConstraint,
	art: Picture,
}

local function transparentRow(card: Frame, name: string): Frame
	local row = Instance.new("Frame")
	row.Name = name
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.Parent = card
	return row
end

local function ensurePicture(art: Picture, px: number)
	if art.picture ~= nil and art.pictureSize == px then
		return
	end
	if art.picture ~= nil then
		art.picture:Destroy()
	end
	local picture = UiKit.iconBadge(art.row, art.icon, px, "PineTint", "Pine")
	picture.Name = "Picture"
	art.picture = picture
	art.pictureSize = px
end

function LandTab.create(page: ScrollingFrame, context: TabContext): TabHandle
	local colors = UiKit.Colors
	local localized = UiKit.localized
	local fmt = UiKit.localizedFormat
	local place = TabLayout.place

	-- The page content box holds the controls itself; it never scrolls (the list does).
	page.CanvasSize = UDim2.new()

	-- No action row; the pill shows the HQ name. The "i" button and its card are never used here.
	local header = TabLayout.header(page, {}, "LandPill", "LandInfo", "LandStatus", "LandList")
	header.info.Visible = false
	local infoCard = TabLayout.infoCard(page, "LandInfoCard", "InfoText")
	infoCard.frame.Visible = false
	local status, list = header.status, header.list

	local metrics: UiTheme.Metrics = UiTheme.metrics(1920, 1080)
	local renderView: () -> () = function() end

	-- A detail box: wrapped text that shrinks to fit (never below DETAILS_MIN_TEXT).
	local function detailLabel(row: Frame, name: string): (TextLabel, UITextSizeConstraint)
		local label = UiKit.label(row, name, "", 15)
		label.TextWrapped = true
		label.TextScaled = true
		label.TextTruncate = Enum.TextTruncate.None
		label.TextYAlignment = Enum.TextYAlignment.Top
		local limit = Instance.new("UITextSizeConstraint")
		limit.MinTextSize = DETAILS_MIN_TEXT
		limit.MaxTextSize = DETAILS_MAX_TEXT
		limit.Parent = label
		return label, limit
	end

	-- One card: row 1 holds the picture, the state line, the next-step line and Buy; row 2 the two detail boxes.
	local function makeCard(name: string, kind: string, titleKey: string, withButton: boolean): Card
		local parts = TabLayout.card(list, name, localized(titleKey), "")
		parts.tag.Visible = false
		parts.frame.Visible = false
		local row1 = transparentRow(parts.frame, "Row1")
		local statusLine = UiKit.label(row1, "StatusLine", "", 15)
		statusLine.TextYAlignment = Enum.TextYAlignment.Center
		local nextLine = UiKit.label(row1, "NextLine", "", 15)
		nextLine.TextYAlignment = Enum.TextYAlignment.Center
		local button: TextButton? = nil
		if withButton then
			button = UiKit.button(row1, "Buy", localized("landBuy"), colors.Primary, 15)
		end
		local row2 = transparentRow(parts.frame, "Row2")
		local needs, needsLimit = detailLabel(row2, "Needs")
		local gets, getsLimit = detailLabel(row2, "Gets")
		return {
			kind = kind,
			titleKey = titleKey,
			parts = parts,
			row1 = row1,
			row2 = row2,
			status = statusLine,
			next = nextLine,
			button = button,
			needs = needs,
			gets = gets,
			needsLimit = needsLimit,
			getsLimit = getsLimit,
			art = { row = row1, icon = UiTheme.LandIcons[kind] or "land", picture = nil, pictureSize = 0 },
		}
	end

	local cards: { [string]: Card } = {}
	local cardOrder: { Card } = {}
	for _, spec in ipairs(SPECS) do
		local card = makeCard(spec.name, spec.kind, spec.titleKey, true)
		cards[spec.kind] = card
		table.insert(cardOrder, card)
	end
	local workshop = makeCard(WORKSHOP_NAME, "Workshop", "landWorkshopTitle", false)
	-- CM2-REBIRTH: the rebirth card; its button opens the confirm window.
	local rebirthCard = makeCard(REBIRTH_NAME, "Rebirth", "rebirthTitle", true)
	local rebirthButton = rebirthCard.button :: TextButton
	rebirthButton.Text = localized("rebirthButton")

	-- The summary column (wide pages): each card with its state, price or "Coming soon".
	local summaryParts = TabLayout.summary(page, {
		frameName = "LandColumn",
		titleName = "LandSummaryTitle",
		titleText = localized("land"),
		titleIcon = "land",
		linesName = "LandLines",
		countName = "LandCount",
		totalName = "LandTotal",
		secondaryName = "LandSecondary",
		secondaryText = "",
		primaryName = "LandPrimary",
		primaryText = "",
		recentTitleName = "LandRecentTitle",
		recentTitleText = "",
		recentPrefix = "LandRecent",
		recentCount = 0,
	})

	local progression: any? = nil
	local rebirthView: any? = nil -- CM2-REBIRTH: the summary's `rebirth` table
	local confirmUntil: { [string]: number } = {}
	local busy = false

	local function showStatus(message: string)
		status.Text = message
		status.Visible = message ~= ""
	end

	-- Localizes `{nameKey = k}` args, then formats the line's sentence.
	local function text(line: LandView.Line): string
		local args: { any } = {}
		for index, value in ipairs(line.args) do
			if type(value) == "table" and type(value.nameKey) == "string" then
				args[index] = localized(value.nameKey)
			else
				args[index] = value
			end
		end
		return fmt(line.key, table.unpack(args, 1, #line.args))
	end

	-- "You need" with one line per requirement and its Done/Missing state.
	local function needsText(rows: any): string
		local out = localized("landNeedsTitle")
		if type(rows) ~= "table" then
			return out
		end
		for _, row in ipairs(rows) do
			local line = LandView.rowLine(row)
			out ..= "\n" .. fmt(
				"landLine",
				text(line),
				localized(if line.met == true then "landRowDone" else "landRowMissing")
			)
		end
		return out
	end

	-- "You get" with one line per unlock.
	local function getsText(unlocks: any): string
		local out = localized("landGetsTitle")
		if type(unlocks) ~= "table" then
			return out
		end
		for _, unlock in ipairs(unlocks) do
			if not LandView.hiddenUnlock(unlock) then -- CM2-AUDITFIX1e Amendment 1
				out ..= "\n" .. text(LandView.unlockLine(unlock))
			end
		end
		return out
	end

	local function setButton(button: TextButton, label: string, enabled: boolean)
		button.Text = label
		button.Active = enabled
		UiKit.setEnabled(button, enabled, colors.Primary)
	end

	local function renderButton(kind: string, offer: any?)
		local button = cards[kind].button
		if button == nil then
			return
		end
		local window = confirmUntil[kind]
		local state = LandView.buttonState(offer, window ~= nil and os.clock() < window, busy)
		if state == "Hidden" then
			button.Visible = false
			return
		end
		button.Visible = true
		if state == "Loading" then
			setButton(button, localized("loading"), false)
		elseif state == "NotReady" then
			setButton(button, localized("landNotReady"), false)
		elseif state == "Confirm" then
			setButton(button, fmt("landBuyConfirm", "$" .. UiTheme.formatMoney(offer.cashCost)), true)
		else
			setButton(button, localized("landBuy"), true)
		end
	end

	-- CM2-REBIRTH: count, the next line by eligibility or reason, what stays, and Start again when eligible.
	local function renderRebirth()
		local view = rebirthView
		if type(view) ~= "table" then
			rebirthCard.parts.frame.Visible = false
			return
		end
		rebirthCard.parts.frame.Visible = true
		rebirthCard.status.Text = fmt("rebirthCount", view.count, view.max)
		rebirthCard.status.TextColor3 = colors.DarkText
		if view.eligible == true then
			rebirthCard.next.Text =
				fmt("rebirthBonusLine", Rebirth.format(view.multiplier), Rebirth.format(view.nextMultiplier))
		elseif view.reason == "HqLocked" then
			rebirthCard.next.Text = localized("rebirthLocked")
		elseif view.reason == "Max" then
			rebirthCard.next.Text = localized("rebirthMax")
		elseif view.reason == "OwnerOnly" then
			rebirthCard.next.Text = localized("rebirthErrorOwner")
		else
			rebirthCard.next.Text = ""
		end
		rebirthCard.next.TextColor3 = colors.DarkText
		rebirthCard.row2.Visible = true
		rebirthCard.needs.Text = localized("rebirthKeepLine")
		rebirthCard.gets.Visible = false
		rebirthButton.Visible = view.eligible == true
	end

	local function renderAll()
		renderRebirth()
		local data = progression
		if type(data) ~= "table" then
			for _, card in ipairs(cardOrder) do
				card.parts.frame.Visible = false
			end
			workshop.parts.frame.Visible = false
			header.pill.Text = localized("loading")
			summaryParts.lines.Text = ""
			summaryParts.count.Text = ""
			renderView()
			return
		end
		local hqId = if type(data.hq) == "table" then data.hq.id else nil
		header.pill.Text = if type(hqId) == "string" then localized(LandView.hqNameKey(hqId)) else localized("land")
		local lines: { string } = {}
		for _, spec in ipairs(SPECS) do
			local card = cards[spec.kind]
			local section = data[spec.section]
			if type(section) ~= "table" then
				card.parts.frame.Visible = false
			else
				card.parts.frame.Visible = true
				local offer = section.next
				card.status.Text = text(LandView.statusLine(spec.kind, section))
				card.status.TextColor3 = colors.DarkText
				card.next.Text = text(LandView.nextLine(spec.kind, offer))
				card.next.TextColor3 = colors.DarkText
				if offer == nil then
					card.row2.Visible = false
				else
					card.row2.Visible = true
					card.needs.Text = needsText(offer.rows)
					card.gets.Text = getsText(offer.unlocks)
				end
				renderButton(spec.kind, offer)
				local title = localized(spec.titleKey)
				if offer == nil then
					table.insert(lines, fmt("landLine", title, localized("landMaxed")))
				elseif offer.ready == true then
					table.insert(lines, fmt("landCostLine", title, UiTheme.formatMoney(offer.cashCost)))
				else
					table.insert(lines, fmt("landLine", title, localized("landNotReady")))
				end
			end
		end
		local shop = data.workshop
		-- CM2-AUDITFIX1e Amendment 1: no workshop card or summary line while LandView.ShowWorkshop is false.
		if LandView.ShowWorkshop and type(shop) == "table" then
			workshop.parts.frame.Visible = true
			workshop.status.Text =
				localized(if shop.unlocked == true then "landWorkshopUnlocked" else "landWorkshopLocked")
			workshop.status.TextColor3 = colors.DarkText
			workshop.next.Text = localized("landComingSoon")
			workshop.next.TextColor3 = colors.Muted
			workshop.row2.Visible = true
			workshop.needs.Text = needsText(shop.rows)
			workshop.gets.Visible = false
			table.insert(lines, fmt("landLine", localized("landWorkshopTitle"), localized("landComingSoon")))
		else
			workshop.parts.frame.Visible = false
		end
		summaryParts.lines.Text = table.concat(lines, "\n")
		summaryParts.count.Text = ""
		renderView()
	end

	-- Boxes come from UiTheme.tabFrameLayout, landListLayout and landRowLayout and follow the page size.
	renderView = function()
		local width = math.max(0, math.floor(UiKit.contentWidth(page)))
		local height = math.max(0, math.floor(page.AbsoluteSize.Y - 2 * UiTheme.ClipInset))
		local frame = UiTheme.tabFrameLayout(metrics, width, height, true, 1)
		if frame.summary == nil then
			-- Narrow pages: no column and no empty bar.
			frame = UiTheme.tabFrameLayout(metrics, width, height, false, 1)
		end
		TabLayout.applyHeader(header, frame, infoCard)
		TabLayout.applySummary(summaryParts, frame, metrics, false)

		local listWidth = TabLayout.listWidth(header, frame)
		local shownCards: { Card } = {}
		for _, card in ipairs(cardOrder) do
			if card.parts.frame.Visible then
				table.insert(shownCards, card)
			end
		end
		if workshop.parts.frame.Visible then
			table.insert(shownCards, workshop)
		end
		if rebirthCard.parts.frame.Visible then -- CM2-REBIRTH
			table.insert(shownCards, rebirthCard)
		end
		local ll = UiTheme.landListLayout(metrics, listWidth, #shownCards)
		local l = ll.list
		local rowWidth = listWidth - 2 * l.pad
		local rl = UiTheme.landRowLayout(rowWidth, l.wide, ll.detailsHeight)
		for index, card in ipairs(shownCards) do
			TabLayout.applyCard(card.parts, l, index, listWidth, frame.textSize)
			card.row1.Position = UDim2.fromOffset(l.pad, l.header)
			card.row1.Size = UDim2.fromOffset(rowWidth, l.rowHeight)
			card.row2.Position = UDim2.fromOffset(l.pad, ll.detailsY)
			card.row2.Size = UDim2.fromOffset(rowWidth, ll.detailsHeight)
			ensurePicture(card.art, rl.picture.w)
			if card.art.picture ~= nil then
				place(card.art.picture, rl.picture)
			end
			place(card.status, rl.statusLine)
			place(card.next, rl.nextLine)
			place(card.needs, rl.needs)
			place(card.gets, rl.gets)
			card.status.TextSize = frame.textSize
			card.next.TextSize = frame.textSize
			card.needs.TextSize = frame.textSize
			card.gets.TextSize = frame.textSize
			card.needsLimit.MaxTextSize = frame.textSize
			card.getsLimit.MaxTextSize = frame.textSize
			local button = card.button
			if button ~= nil then
				place(button, rl.buy)
				button.TextSize = frame.textSize
			end
		end
		UiKit.setCanvasHeight(list, l.contentHeight)
	end
	TabLayout.onLayout(page, function(m: UiTheme.Metrics)
		metrics = m
		renderView()
	end)

	local function showError(code: unknown)
		local key = if type(code) == "string" then LandView.ERROR_KEYS[code] else nil
		showStatus(fmt("errorStatus", if key then localized(key) else tostring(code)))
	end

	local function buy(spec: any)
		local data = progression
		local section = if type(data) == "table" then data[spec.section] else nil
		local offer = if type(section) == "table" then section.next else nil
		if busy or type(offer) ~= "table" or offer.ready ~= true then
			return
		end
		local kind: string = spec.kind
		local now = os.clock()
		local window = confirmUntil[kind]
		if window == nil or now >= window then
			-- First tap: the button asks to confirm for CONFIRM_SECONDS.
			local newWindow = now + CONFIRM_SECONDS
			confirmUntil[kind] = newWindow
			renderButton(kind, offer)
			task.delay(CONFIRM_SECONDS, function()
				if confirmUntil[kind] == newWindow then
					confirmUntil[kind] = nil
					renderAll()
				end
			end)
			return
		end
		confirmUntil[kind] = nil
		busy = true
		renderAll()
		local response = LandView.requestBuy(context.request, spec.kind, offer.target)
		busy = false
		if type(response) == "table" and response.ok == true then
			showStatus("")
		else
			showError(if type(response) == "table" then response.errorCode else nil)
		end
		renderAll()
		context.refresh()
	end

	for _, spec in ipairs(SPECS) do
		local button = cards[spec.kind].button
		if button ~= nil then
			UiKit.onActivated(button, function()
				buy(spec)
			end)
		end
	end

	-- CM2-REBIRTH: the confirm window sends the count this card showed.
	UiKit.onActivated(rebirthButton, function()
		local view = rebirthView
		if type(view) ~= "table" or view.eligible ~= true or type(view.nextMultiplier) ~= "number" then
			return
		end
		RebirthPanel.open({
			request = context.request,
			rebirths = view.count,
			nextMultiplier = view.nextMultiplier,
			onDone = context.refresh,
		})
	end)

	local function render(summary: any?)
		local data = if type(summary) == "table" then summary.progression else nil
		progression = if type(data) == "table" then data else nil
		local rebirth = if type(summary) == "table" then summary.rebirth else nil
		rebirthView = if type(rebirth) == "table" then rebirth else nil
		renderAll()
	end

	return {
		render = render,
		shown = function(visible: boolean)
			if not visible then
				table.clear(confirmUntil)
				showStatus("")
				renderAll()
			end
		end,
	}
end

return LandTab
