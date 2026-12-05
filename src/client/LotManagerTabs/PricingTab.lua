--!strict
-- Pricing tab of the Lot Manager (CM2-G7; CM2-LMSTYLE-a): the Tree Supplier layout (TabLayout) with an
-- Automatic/Manual action row, a banner with the pricing rule, one full-width card per species (picture and
-- sentiment, the wholesale/typical price and margin, the Small/Medium/Large prices, a -5/-1/price/+1/+5
-- stepper) and a summary column with the current prices. Every number comes from the server summary's
-- `pricing` table; the tab only clamps a step target into the server bounds and sends it through the tab
-- context (PricingView.requestSetPrice / requestAuto).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MarketGoods = require(Shared:WaitForChild("MarketGoods")) -- CM2-SEASON2-a
local PricingView = require(Shared:WaitForChild("PricingView"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent.Parent:WaitForChild("UiKit") :: ModuleScript)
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

local PricingTab = {}

local SPECIES_ORDER = GameConfig.SpeciesOrder
local DEBOUNCE_SECONDS = 0.4
local STEP_BUTTONS = {
	{ name = "Minus5", delta = -5 },
	{ name = "Minus1", delta = -1 },
	{ name = "Plus1", delta = 1 },
	{ name = "Plus5", delta = 5 },
}

type Card = {
	speciesId: string,
	parts: TabLayout.CardParts,
	rows: { Frame },
	well: Frame,
	picture: Frame?,
	pictureSize: number,
	sentiment: TextLabel,
	price: TextLabel,
	minus5: TextButton,
	minus1: TextButton,
	plus1: TextButton,
	plus5: TextButton,
	wholesaleTypical: TextLabel,
	margin: TextLabel,
	sizes: TextLabel,
}

local function wrap(label: TextLabel)
	label.TextWrapped = true
	label.TextTruncate = Enum.TextTruncate.None
end

local function transparentRow(card: Frame, name: string): Frame
	local row = Instance.new("Frame")
	row.Name = name
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.Parent = card
	return row
end

function PricingTab.create(page: ScrollingFrame, context: TabContext): TabHandle
	local colors = UiKit.Colors
	local localized = UiKit.localized
	local fmt = UiKit.localizedFormat
	local place = TabLayout.place

	-- The page content box holds the controls itself; it never scrolls (the list does).
	page.CanvasSize = UDim2.new()

	-- Action row (Automatic / Manual) and the list; the refresh pill has no use here.
	local header = TabLayout.header(page, {
		{ name = "PricingAuto", text = localized("pricingModeAuto") },
		{ name = "PricingManual", text = localized("pricingModeManual") },
	}, "PricingPill", "PricingInfo", "PricingStatus", "PricingList")
	header.pill.Visible = false
	local autoButton, manualButton = header.actions[1], header.actions[2]
	local status, list = header.status, header.list

	local banner = TabLayout.banner(list, "PricingBanner", "BannerText", "BannerButton", "")
	banner.button.Visible = false

	-- Last result or error; "loading" shows only while there is no pricing data.
	local statusText = ""
	local lastPricing: any = nil
	local entries: { [string]: any } = {}
	local pending: { [string]: number } = {}
	local generation: { [string]: number } = {}
	local inFlight: { [string]: boolean } = {}
	local autoBusy = false
	local cards: { [string]: Card } = {}
	local cardOrder: { Card } = {}
	local metrics: UiTheme.Metrics = UiTheme.metrics(1920, 1080)
	local infoOpen = false
	local iconCompact: boolean? = nil
	local renderView: () -> () = function() end

	local function showStatus(text: string)
		statusText = text
		status.Text = text
		status.Visible = text ~= ""
	end

	local function showPrice(speciesId: string, fallback: string)
		local target = pending[speciesId]
		cards[speciesId].price.Text = if target ~= nil then fmt("pricingPrice", target) else fallback
	end

	local function send(speciesId: string)
		local displayName = MarketGoods.name(speciesId)
		while true do
			inFlight[speciesId] = true
			local sent = pending[speciesId]
			local response = PricingView.requestSetPrice(context.request, speciesId, sent)
			inFlight[speciesId] = false
			if response.ok then
				showStatus(fmt("pricingSaved", displayName, sent))
			else
				showStatus(PricingView.errorText(response.errorCode, fmt))
			end
			if pending[speciesId] == sent then
				pending[speciesId] = nil
				break
			end
			-- A newer target arrived while this request was in flight: send it at once.
		end
		context.refresh()
	end

	local function step(speciesId: string, delta: number)
		local entry = entries[speciesId]
		if entry == nil then
			return
		end
		local base = pending[speciesId] or entry.mediumPrice
		pending[speciesId] = PricingView.stepTarget(base, delta, entry.minPrice, entry.maxPrice)
		cards[speciesId].price.Text = fmt("pricingPrice", pending[speciesId])
		local current = (generation[speciesId] or 0) + 1
		generation[speciesId] = current
		-- Debounce: repeated taps send one request, so they stay under the rate limit.
		task.delay(DEBOUNCE_SECONDS, function()
			if generation[speciesId] == current and not inFlight[speciesId] and pending[speciesId] ~= nil then
				send(speciesId)
			end
		end)
	end

	-- One card per species: row 1 picture, sentiment and stepper; row 2 wholesale and margin; row 3 the sizes.
	for _, speciesId in ipairs(SPECIES_ORDER) do
		local parts = TabLayout.card(list, "Price_" .. speciesId, MarketGoods.name(speciesId), "")
		parts.frame.Visible = false
		local row1 = transparentRow(parts.frame, "Row1")
		local row2 = transparentRow(parts.frame, "Row2")
		local row3 = transparentRow(parts.frame, "Row3")

		-- The sand well sits behind the stepper (as TabLayout.stepperRow).
		local well = Instance.new("Frame")
		well.Name = "StepWell"
		well.BackgroundColor3 = colors.Sand
		well.BorderSizePixel = 0
		well.ZIndex = 0
		well.Active = false
		well.Interactable = false
		well.Parent = row1
		UiKit.corner(well, UiTheme.CornerRadius.Button)
		UiKit.setCardKind(well, "well")

		local sentiment = UiKit.label(row1, "Sentiment", "", 15)
		wrap(sentiment)
		sentiment.TextYAlignment = Enum.TextYAlignment.Center
		local price = UiKit.label(row1, "Price", "", 17, true)
		price.TextXAlignment = Enum.TextXAlignment.Center
		local buttons: { [string]: TextButton } = {}
		for _, spec in ipairs(STEP_BUTTONS) do
			local stepButton = UiKit.button(row1, spec.name, fmt("pricingStep", spec.delta), colors.Sand, 17)
			buttons[spec.name] = stepButton
			local delta = spec.delta
			UiKit.onActivated(stepButton, function()
				step(speciesId, delta)
			end)
		end

		local wholesaleTypical = UiKit.label(row2, "WholesaleTypical", "", 15)
		local margin = UiKit.label(row2, "Margin", "", 15)
		local sizes = UiKit.label(row3, "Sizes", "", 15)
		wrap(sizes)
		sizes.TextYAlignment = Enum.TextYAlignment.Center

		local card: Card = {
			speciesId = speciesId,
			parts = parts,
			rows = { row1, row2, row3 },
			well = well,
			picture = nil,
			pictureSize = 0,
			sentiment = sentiment,
			price = price,
			minus5 = buttons.Minus5,
			minus1 = buttons.Minus1,
			plus1 = buttons.Plus1,
			plus5 = buttons.Plus5,
			wholesaleTypical = wholesaleTypical,
			margin = margin,
			sizes = sizes,
		}
		cards[speciesId] = card
		table.insert(cardOrder, card)
	end

	-- The summary column (wide pages): the current price of each species shown.
	local summaryParts = TabLayout.summary(page, {
		frameName = "PricingColumn",
		titleName = "PricingSummaryTitle",
		titleText = localized("pricing"),
		titleIcon = "pricing",
		linesName = "PricingLines",
		countName = "PricingMode",
		totalName = "PricingTotal",
		secondaryName = "PricingSecondary",
		secondaryText = "",
		primaryName = "PricingPrimary",
		primaryText = "",
		recentTitleName = "PricingRecentTitle",
		recentTitleText = "",
		recentPrefix = "PricingRecent",
		recentCount = 0,
	})

	-- The details card behind the "i" button: the pricing rule and the automatic pricing hint.
	local infoCard = TabLayout.infoCard(page, "PricingInfoCard", "InfoText")
	infoCard.text.Text = PricingView.ruleText(fmt) .. "\n\n" .. localized("pricingAutoHint")

	local function setInfoOpen(open: boolean)
		infoOpen = open
		infoCard.frame.Visible = open
		UiKit.setSelected(header.info, open)
	end

	-- The tree picture is a badge sized by the layout; it is rebuilt only when the size changes.
	local function ensurePicture(card: Card, px: number)
		if card.picture ~= nil and card.pictureSize == px then
			return
		end
		if card.picture ~= nil then
			card.picture:Destroy()
		end
		local row1 = card.rows[1]
		local picture = UiKit.iconBadge(row1, MarketGoods.icon(card.speciesId), px, "PineTint", "Pine")
		picture.Name = "Picture"
		card.picture = picture
		card.pictureSize = px
	end

	-- Boxes come from UiTheme.tabFrameLayout, tabListLayout and pricingRowLayout and follow the page size.
	renderView = function()
		local width = math.max(0, math.floor(UiKit.contentWidth(page)))
		local height = math.max(0, math.floor(page.AbsoluteSize.Y - 2 * UiTheme.ClipInset))
		local frame = UiTheme.tabFrameLayout(metrics, width, height, true, 2)
		if frame.summary == nil then
			-- Narrow pages: no column and no empty bar.
			frame = UiTheme.tabFrameLayout(metrics, width, height, false, 2)
		end
		TabLayout.applyHeader(header, frame, infoCard)
		local compact = metrics.compact
		if iconCompact ~= compact then
			iconCompact = compact
			UiKit.setIcon(header.info, "info", "left", compact)
		end
		UiKit.setSelected(header.info, infoOpen)
		TabLayout.applySummary(summaryParts, frame, metrics, false)

		local listWidth = TabLayout.listWidth(header, frame)
		local shown: { Card } = {}
		for _, card in ipairs(cardOrder) do
			if card.parts.frame.Visible then
				table.insert(shown, card)
			end
		end
		local l = UiTheme.tabListLayout(metrics, listWidth, true, 3, #shown)
		TabLayout.applyBanner(banner, l, frame.textSize)
		if l.banner ~= nil then
			place(banner.text, { x = 12, y = 0, w = l.banner.w - 24, h = l.banner.h })
		end
		local rowWidth = listWidth - 2 * l.pad
		local rl = UiTheme.pricingRowLayout(rowWidth, l.wide)
		for index, card in ipairs(shown) do
			TabLayout.applyCard(card.parts, l, index, listWidth, frame.textSize)
			for r, row in ipairs(card.rows) do
				row.Position = UDim2.fromOffset(l.pad, l.header + (r - 1) * l.rowPitch)
				row.Size = UDim2.fromOffset(rowWidth, l.rowHeight)
			end
			place(card.well, rl.well)
			ensurePicture(card, rl.picture.w)
			if card.picture ~= nil then
				place(card.picture, rl.picture)
			end
			place(card.sentiment, rl.sentiment)
			place(card.price, rl.price)
			place(card.minus5, rl.minus5)
			place(card.minus1, rl.minus1)
			place(card.plus1, rl.plus1)
			place(card.plus5, rl.plus5)
			place(card.wholesaleTypical, rl.wholesale)
			place(card.margin, rl.margin)
			place(card.sizes, rl.sizes)
			card.sentiment.TextSize = frame.textSize
			card.wholesaleTypical.TextSize = frame.textSize
			card.margin.TextSize = frame.textSize
			card.sizes.TextSize = frame.textSize
			card.price.TextSize = l.qtySize
			for _, button in ipairs({ card.minus5, card.minus1, card.plus1, card.plus5 }) do
				button.TextSize = l.stepSize
			end
		end
		UiKit.setCanvasHeight(list, l.contentHeight)
	end
	TabLayout.onLayout(page, function(m: UiTheme.Metrics)
		metrics = m
		renderView()
	end)

	UiKit.onActivated(header.info, function()
		setInfoOpen(not infoOpen)
	end)

	local function setAuto(target: boolean)
		local pricing = lastPricing
		if autoBusy or type(pricing) ~= "table" or (pricing.automatic == true) == target then
			return
		end
		autoBusy = true
		local response = PricingView.requestAuto(context.request, pricing.automatic)
		if response.ok then
			showStatus("")
		else
			showStatus(PricingView.errorText(response.errorCode, fmt))
		end
		context.refresh()
		autoBusy = false
	end
	UiKit.onActivated(autoButton, function()
		setAuto(true)
	end)
	UiKit.onActivated(manualButton, function()
		setAuto(false)
	end)

	local function render(summary: any?)
		local pricing = summary and summary.pricing
		if type(pricing) ~= "table" then
			lastPricing = nil
			for speciesId, card in pairs(cards) do
				entries[speciesId] = nil
				card.parts.frame.Visible = false
			end
			status.Text = localized("loading")
			status.Visible = true
			autoButton.Active = false
			manualButton.Active = false
			summaryParts.lines.Text = ""
			summaryParts.count.Text = ""
			renderView()
			return
		end
		lastPricing = pricing
		status.Text = statusText
		status.Visible = statusText ~= ""
		autoButton.Active = true
		manualButton.Active = true
		local byId: { [string]: any } = {}
		if type(pricing.species) == "table" then
			for _, entry in ipairs(pricing.species) do
				if type(entry) == "table" and type(entry.speciesId) == "string" then
					byId[entry.speciesId] = entry
				end
			end
		end
		local summaryLines: { string } = {}
		for _, speciesId in ipairs(SPECIES_ORDER) do
			local card = cards[speciesId]
			local entry = byId[speciesId]
			local view = PricingView.card(entry, fmt)
			if view == nil then
				entries[speciesId] = nil
				card.parts.frame.Visible = false
			else
				entries[speciesId] = entry
				card.parts.frame.Visible = true
				card.parts.name.Text = view.name
				card.sentiment.Text = view.sentiment
				UiKit.setIcon(card.sentiment, UiTheme.SentimentIcons[entry.sentiment], "left", true)
				card.wholesaleTypical.Text = view.wholesaleTypical
				card.margin.Text = view.margin
				card.sizes.Text = view.sizes
				showPrice(speciesId, view.price)
				table.insert(summaryLines, fmt("pricingSummaryLine", view.name, entry.mediumPrice))
			end
		end
		local automatic = pricing.automatic == true
		UiKit.setFill(autoButton, if automatic then colors.Selected else colors.Sand)
		UiKit.setSelected(autoButton, automatic)
		UiKit.setFill(manualButton, if automatic then colors.Sand else colors.Selected)
		UiKit.setSelected(manualButton, not automatic)
		local autoText = PricingView.autoText(pricing.automatic, fmt)
		banner.text.Text = autoText .. "\n" .. PricingView.ruleText(fmt)
		summaryParts.lines.Text = table.concat(summaryLines, "\n")
		summaryParts.count.Text = autoText
		renderView()
	end

	return {
		render = render,
		shown = function(visible: boolean)
			if not visible then
				setInfoOpen(false)
			else
				list.CanvasPosition = Vector2.zero
			end
		end,
	}
end

return PricingTab
