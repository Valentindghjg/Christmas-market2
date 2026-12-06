--!strict
-- Lot Manager (CM2-40): the frame with its header, the reference tabs and one lazily built
-- page per tab. It is presentation only; tabs send validated requests through their context.
--
-- Tab contract (for G7 Pricing, CM2-25/26 Employees and Land, G9, CM2-32/33 and CM2-35 Analytics):
--   A tab is a ModuleScript in src/client/LotManagerTabs named as UiTheme.LotManagerTabs[i].module.
--   It returns { create: (page: ScrollingFrame, context: TabContext) -> TabHandle }.
--   TabContext = { request: (action, payload) -> any, refresh: () -> (), summary: () -> any? }.
--     request goes through the BusinessAction remote and never throws; refresh asks for a new
--     summary now; summary returns the last summary or nil.
--   TabHandle = { render: (summary: any?) -> (), shown: ((visible: boolean) -> ())? }.
--     render(nil) means no data (loading, or a switched save). A tab reads only its own summary
--     sub-table (pricing, staff, plot, analytics, ...) and must not error when it is missing.
--     The tab sets its page's CanvasSize.
--   Every render and shown call runs in pcall; an error warns once per tab and never stops
--   the HUD poll. A missing module shows the "opens in a later update" placeholder; a module
--   that fails to load or create shows the error text.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme") :: ModuleScript)

local LotManager = {}

export type TabHandle = {
	render: (summary: any?) -> (),
	shown: ((visible: boolean) -> ())?,
}

export type TabContext = {
	request: (action: string, payload: { [string]: any }) -> any,
	refresh: () -> (),
	summary: () -> any?,
}

export type TabModule = {
	create: (page: ScrollingFrame, context: TabContext) -> TabHandle,
}

export type Manager = {
	open: () -> (),
	close: () -> (),
	toggle: () -> (),
	isOpen: () -> boolean,
	select: (tabId: string) -> (),
	render: (summary: any?) -> (),
	applyLayout: (m: UiTheme.Metrics, box: UiTheme.Box) -> (),
	setCompany: (text: string) -> (),
}

local MODAL_ID = "LotManager"
local CASH_TEXT_MIN = 12 -- CM2-LMFIX: safety-net floor of the cash pill text

function LotManager.new(gui: ScreenGui, context: TabContext, onOpenChanged: (open: boolean) -> ()): Manager
	local colors = UiKit.Colors
	local frame = Instance.new("Frame")
	frame.Name = "LotManager"
	frame.BackgroundColor3 = colors.Panel
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Visible = false
	frame.Parent = gui
	UiKit.window(frame)
	local inset = UiKit.padding(frame, 12)

	local title = UiKit.label(frame, "Title", UiKit.localized("lotManagerTitle"), UiTheme.TextSize.Title)
	UiKit.headerBand(title, "barn")
	local closeButton =
		UiKit.button(frame, "CloseLotManager", UiKit.localized("lotManagerClose"), colors.Sand, UiTheme.TextSize.Body)
	UiKit.setButtonKind(closeButton, "close")
	UiKit.setIcon(closeButton, "close", "left")
	UiKit.cornerClose(closeButton)
	-- CM2-LMFIX: a compact cash pill (icon + value) that hugs its text; boxes come from UiTheme.managerCashLayout.
	local cashPill = Instance.new("Frame")
	cashPill.Name = "ManagerCash"
	cashPill.BackgroundColor3 = colors.Row
	cashPill.BorderSizePixel = 0
	cashPill.Parent = frame
	UiKit.card(cashPill)
	local cashBadge = UiKit.iconBadge(cashPill, "cash", UiTheme.ManagerCash.regular.badge, "Gold")
	cashBadge.AnchorPoint = Vector2.new(0, 0)
	local cashLabel = UiKit.label(cashPill, "ManagerCashValue", "", UiTheme.ManagerCash.regular.text, true)
	cashLabel.TextXAlignment = Enum.TextXAlignment.Left
	cashLabel.TextScaled = true
	local cashSizeLimit = Instance.new("UITextSizeConstraint")
	cashSizeLimit.Name = "CashSize"
	cashSizeLimit.MinTextSize = CASH_TEXT_MIN
	cashSizeLimit.MaxTextSize = UiTheme.ManagerCash.regular.text
	cashSizeLimit.Parent = cashLabel
	local cashSlot: UiTheme.Box? = nil
	local cashMetrics: UiTheme.Metrics? = nil

	local function layoutCash()
		if not (cashSlot and cashMetrics) then
			return
		end
		local cashLayout = UiTheme.managerCashLayout(cashMetrics, cashSlot, cashLabel.Text)
		cashPill.Position = UDim2.fromOffset(cashLayout.pill.x, cashLayout.pill.y)
		cashPill.Size = UDim2.fromOffset(cashLayout.pill.w, cashLayout.pill.h)
		cashBadge.Position = UDim2.fromOffset(cashLayout.badge.x, cashLayout.badge.y)
		cashBadge.Size = UDim2.fromOffset(cashLayout.badge.w, cashLayout.badge.h)
		cashLabel.Position = UDim2.fromOffset(cashLayout.value.x, cashLayout.value.y)
		cashLabel.Size = UDim2.fromOffset(cashLayout.value.w, cashLayout.value.h)
		cashLabel.TextSize = cashLayout.textSize
		cashSizeLimit.MaxTextSize = cashLayout.textSize
	end

	local companyLabel = UiKit.label(frame, "ManagerCompany", "", UiTheme.TextSize.Title, true)
	companyLabel.TextXAlignment = Enum.TextXAlignment.Left
	companyLabel.TextTruncate = Enum.TextTruncate.AtEnd
	companyLabel.TextColor3 = colors.DarkText
	local companyFits = false

	-- The company name shows only where the layout has room and a name is set.
	local function applyCompanyVisible()
		companyLabel.Visible = companyFits and companyLabel.Text ~= ""
	end
	applyCompanyVisible()

	local tabBar = Instance.new("ScrollingFrame")
	tabBar.Name = "TabBar"
	tabBar.BackgroundTransparency = 1
	tabBar.BorderSizePixel = 0
	tabBar.ScrollBarThickness = 0
	tabBar.CanvasSize = UDim2.new()
	tabBar.AutomaticCanvasSize = Enum.AutomaticSize.None
	tabBar.Parent = frame

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.Parent = frame

	local tabButtons: { [string]: TextButton } = {}
	local tabIndex: { [string]: number } = {}
	for index, tab in ipairs(UiTheme.LotManagerTabs) do
		local tabButton = UiKit.button(tabBar, "Tab_" .. tab.id, UiKit.localized(tab.labelKey), colors.Sand)
		tabButtons[tab.id] = tabButton
		tabIndex[tab.id] = index
	end

	local selectedId: string = UiTheme.LotManagerTabs[1].id
	local pages: { [string]: ScrollingFrame } = {}
	local handles: { [string]: TabHandle } = {}
	local warned: { [string]: boolean } = {}

	local function warnOnce(tabId: string, what: string, detail: unknown)
		if warned[tabId] then
			return
		end
		warned[tabId] = true
		warn(string.format("[LotManager] tab %s %s failed: %s", tabId, what, tostring(detail)))
	end

	local function callRender(tabId: string, summary: any?)
		local handle = handles[tabId]
		if not handle then
			return
		end
		local ok, err = pcall(handle.render, summary)
		if not ok then
			warnOnce(tabId, "render", err)
		end
	end

	local function callShown(tabId: string, visible: boolean)
		local handle = handles[tabId]
		if not handle or not handle.shown then
			return
		end
		local ok, err = pcall(handle.shown, visible)
		if not ok then
			warnOnce(tabId, "shown", err)
		end
	end

	-- Keeps the selected tab inside the scrolling phone tab column (22a3c).
	local function revealSelected()
		local tabButton = tabButtons[selectedId]
		local top = tabButton.Position.Y.Offset
		local bottom = top + tabButton.Size.Y.Offset
		local view = tabBar.AbsoluteWindowSize.Y
		local y = tabBar.CanvasPosition.Y
		local reserve = UiTheme.ClipInset
		if top < y then
			tabBar.CanvasPosition = Vector2.new(0, top)
		elseif view > 0 and bottom + 2 * reserve > y + view then
			tabBar.CanvasPosition = Vector2.new(0, bottom + 2 * reserve - view)
		end
	end

	local function updateTabs()
		for tabId, tabButton in pairs(tabButtons) do
			local selected = tabId == selectedId
			UiKit.setFill(tabButton, if selected then colors.TabGold else colors.Pine)
			UiKit.setSelected(tabButton, selected)
			tabButton.TextColor3 = if selected then colors.DarkText else colors.Cream
			if tabButton:GetAttribute("IconName") ~= nil then
				UiKit.setIconAccent(tabButton, selected)
			end
		end
		revealSelected()
	end

	local function message(page: ScrollingFrame, name: string, key: string)
		local text = UiKit.label(page, name, UiKit.localized(key), UiTheme.TextSize.Body)
		text.Size = UDim2.new(1, -16, 0, 80)
		text.TextWrapped = true
		text.TextYAlignment = Enum.TextYAlignment.Top
	end

	local function buildPage(tab: UiTheme.TabDef): ScrollingFrame
		local page = Instance.new("ScrollingFrame")
		page.Name = "Page_" .. tab.id
		page.BackgroundTransparency = 1
		page.BorderSizePixel = 0
		page.ScrollBarThickness = 6
		UiKit.clipInset(page)
		page.ScrollingDirection = Enum.ScrollingDirection.Y
		page.CanvasSize = UDim2.new()
		page.Size = UDim2.fromScale(1, 1)
		page.Visible = false
		page.Parent = body
		pages[tab.id] = page

		local folder = script.Parent:FindFirstChild("LotManagerTabs")
		local moduleScript = if folder then folder:FindFirstChild(tab.module) else nil
		if not (moduleScript and moduleScript:IsA("ModuleScript")) then
			message(page, "Placeholder", "lotManagerTabSoon")
			return page
		end
		local loaded, tabModule = pcall(require, moduleScript)
		if not loaded or type(tabModule) ~= "table" or type((tabModule :: any).create) ~= "function" then
			warnOnce(tab.id, "load", tabModule)
			message(page, "TabError", "lotManagerTabError")
			return page
		end
		local created, handle = pcall((tabModule :: TabModule).create, page, context)
		if not created or type(handle) ~= "table" or type((handle :: any).render) ~= "function" then
			warnOnce(tab.id, "create", handle)
			for _, child in ipairs(page:GetChildren()) do
				child:Destroy()
			end
			message(page, "TabError", "lotManagerTabError")
			return page
		end
		handles[tab.id] = handle :: TabHandle
		callRender(tab.id, context.summary())
		return page
	end

	local function selectTab(tabId: string)
		local index = tabIndex[tabId]
		if not index then
			return
		end
		local tab = UiTheme.LotManagerTabs[index]
		if tabId ~= selectedId and frame.Visible then
			callShown(selectedId, false)
		end
		selectedId = tabId
		updateTabs()
		if not pages[tabId] then
			buildPage(tab)
		end
		for pageId, page in pairs(pages) do
			page.Visible = pageId == selectedId
		end
		if frame.Visible then
			callShown(selectedId, true)
		end
	end

	local function close()
		if not frame.Visible then
			return
		end
		frame.Visible = false
		UiKit.releaseModal(MODAL_ID)
		callShown(selectedId, false)
		onOpenChanged(false)
	end

	local function open()
		if frame.Visible then
			return
		end
		frame.Visible = true
		UiKit.claimModal(MODAL_ID, close)
		selectTab(selectedId)
		onOpenChanged(true)
	end

	for tabId, tabButton in pairs(tabButtons) do
		UiKit.onActivated(tabButton, function()
			selectTab(tabId)
		end)
	end
	UiKit.onActivated(closeButton, close)

	local manager: Manager = {
		open = open,
		close = close,
		toggle = function()
			if frame.Visible then
				close()
			else
				open()
			end
		end,
		isOpen = function()
			return frame.Visible
		end,
		select = selectTab,
		render = function(summary: any?)
			local cash = if type(summary) == "table" and type(summary.cash) == "number" then summary.cash else nil
			local cashText = if cash
				then UiKit.localizedFormat("hudCash", UiTheme.formatMoney(cash))
				else UiKit.localized("loading")
			if cashLabel.Text ~= cashText then
				cashLabel.Text = cashText
				layoutCash()
			end
			for tabId in pairs(handles) do
				callRender(tabId, summary)
			end
		end,
		applyLayout = function(m: UiTheme.Metrics, box: UiTheme.Box)
			local layout = UiTheme.managerLayout(m, box)
			frame.AnchorPoint = Vector2.new(0, 0)
			frame.Position = UDim2.fromOffset(box.x, box.y)
			frame.Size = UDim2.fromOffset(box.w, box.h)
			inset.PaddingTop = UDim.new(0, layout.padding)
			inset.PaddingBottom = UDim.new(0, layout.padding)
			inset.PaddingLeft = UDim.new(0, layout.padding)
			inset.PaddingRight = UDim.new(0, layout.padding)
			title.Position = UDim2.fromOffset(layout.title.x, layout.title.y)
			title.Size = UDim2.fromOffset(layout.title.w, layout.title.h)
			closeButton.Position = UDim2.fromOffset(layout.close.x, layout.close.y)
			closeButton.Size = UDim2.fromOffset(layout.close.w, layout.close.h)
			cashSlot = layout.cash
			cashMetrics = m
			cashPill.Visible = true
			layoutCash()
			local companyBox = layout.company
			companyFits = companyBox ~= nil
			if companyBox then
				companyLabel.Position = UDim2.fromOffset(companyBox.x, companyBox.y)
				companyLabel.Size = UDim2.fromOffset(companyBox.w, companyBox.h)
			end
			applyCompanyVisible()
			tabBar.Position = UDim2.fromOffset(layout.tabBar.x, layout.tabBar.y)
			tabBar.Size = UDim2.fromOffset(layout.tabBar.w, layout.tabBar.h)
			tabBar.ScrollingDirection = Enum.ScrollingDirection.Y
			tabBar.ScrollBarThickness = if layout.tabScrolls then 4 else 0
			UiKit.clipOutward(tabBar)
			local canvasHeight = 0
			for index, tab in ipairs(UiTheme.LotManagerTabs) do
				local tabBox = layout.tabs[index]
				local tabButton = tabButtons[tab.id]
				local icon = tab.icon
				-- CM2-HOTFIX1-B: icon ~45 px and text up to 30 px on PC; phones keep icon-only tiles.
				tabButton:SetAttribute("IconSize", layout.tabIcon)
				local textMax = tabButton:FindFirstChild("TabTextMax")
				if m.compact then
					tabButton.Text = ""
					tabButton.TextScaled = false
					if textMax then
						textMax:Destroy()
					end
					if icon then
						UiKit.setIcon(tabButton, icon, "left", true)
					end
					tabButton:SetAttribute("IconCenter", true)
				else
					tabButton.Text = UiKit.localized(tab.labelKey)
					tabButton.TextScaled = true
					tabButton.TextWrapped = true
					-- Replaced (not edited) on a new size: the skin's text proxy clones it when it is added.
					if
						not (textMax and textMax:IsA("UITextSizeConstraint") and textMax.MaxTextSize == layout.tabText)
					then
						if textMax then
							textMax:Destroy()
						end
						local constraint = Instance.new("UITextSizeConstraint")
						constraint.Name = "TabTextMax"
						constraint.MaxTextSize = layout.tabText
						constraint.MinTextSize = 14
						constraint.Parent = tabButton
					end
					if icon then
						UiKit.setIcon(tabButton, icon, "left", false)
					end
					tabButton:SetAttribute("IconCenter", nil)
				end
				if tabBox then
					tabButton.Position = UDim2.fromOffset(tabBox.x, tabBox.y)
					tabButton.Size = UDim2.fromOffset(tabBox.w, tabBox.h)
					canvasHeight = math.max(canvasHeight, tabBox.y + tabBox.h)
				end
			end
			UiKit.setCanvasHeight(tabBar, canvasHeight)
			revealSelected()
			body.Position = UDim2.fromOffset(layout.body.x, layout.body.y)
			body.Size = UDim2.fromOffset(layout.body.w, layout.body.h)
			updateTabs()
		end,
		setCompany = function(text: string)
			companyLabel.Text = text
			applyCompanyVisible()
		end,
	}
	updateTabs()
	return manager
end

return LotManager
