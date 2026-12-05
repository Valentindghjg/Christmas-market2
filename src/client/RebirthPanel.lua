--!strict
-- Rebirth confirm window (CM2-REBIRTH, docs/plans/CM2-REBIRTH.md step 9): a kid window with one
-- picture, one line and two buttons, opened from the Land tab's rebirth card. Yes sends
-- Rebirth.Confirm with the count the card showed; the server checks everything and resets the
-- save, the button is no authority. Built on first open; boxes from UiTheme.communityPopupLayout
-- (join = Yes, claim = No). ScreenGui attribute RebirthState: Closed | Open | Busy | Done | Error.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rebirth = require(Shared:WaitForChild("Rebirth"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)

export type Options = {
	request: (string, { [string]: any }) -> any,
	rebirths: number,
	nextMultiplier: number,
	onDone: () -> (),
}

local RebirthPanel = {}

local MODAL_ID = "Rebirth"
local DONE_SECONDS = 2
local RELOAD_FAILED_SECONDS = 3

local ERROR_KEYS: { [string]: string } = {
	OwnerOnly = "rebirthErrorOwner",
	TeamOnline = "rebirthErrorTeam",
	DecorFull = "rebirthErrorDecor",
	NotEligible = "rebirthLocked",
	MaxRebirths = "rebirthMax",
}

type Parts = {
	gui: ScreenGui,
	panel: Frame,
	title: TextLabel,
	picture: TextLabel,
	body: TextLabel,
	yes: TextButton,
	no: TextButton,
}

local parts: Parts? = nil
local current: Options? = nil
local busy = false
-- Each open gets a new token, so a late timer never hides a newer window.
local openToken = 0

local function setBox(item: GuiObject, placed: UiTheme.Box)
	item.AnchorPoint = Vector2.new(0, 0)
	item.Position = UDim2.fromOffset(placed.x, placed.y)
	item.Size = UDim2.fromOffset(placed.w, placed.h)
end

local function setState(value: string)
	local built = parts
	if built ~= nil then
		built.gui:SetAttribute("RebirthState", value)
	end
end

local function setButtons(enabled: boolean)
	local built = parts
	if built == nil then
		return
	end
	built.yes.Active = enabled
	built.no.Active = enabled
	UiKit.setEnabled(built.yes, enabled, UiKit.Colors.Primary)
	UiKit.setEnabled(built.no, enabled, UiKit.Colors.Sand)
end

local function hide()
	local built = parts
	if built == nil or not built.panel.Visible then
		return
	end
	built.panel.Visible = false
	current = nil
	setState("Closed")
	UiKit.releaseModal(MODAL_ID)
end

local function build(): Parts
	local gui = UiKit.screenGui("RebirthUI", 25)
	local panel = Instance.new("Frame")
	panel.Name = "RebirthPanel"
	panel.BackgroundColor3 = UiKit.Colors.Panel
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Visible = false
	panel.Parent = gui
	UiKit.window(panel, { dim = true })
	UiKit.padding(panel, UiTheme.CommunityPopup.pad)

	local title = UiKit.label(panel, "Title", UiKit.localized("rebirthTitle"), 18)
	local picture = UiKit.label(panel, "Picture", "", 18)
	UiKit.setIcon(picture, "cash", "top")
	local body = UiKit.label(panel, "Body", "", UiTheme.TextSize.Small)
	body.TextWrapped = true
	body.TextYAlignment = Enum.TextYAlignment.Top
	local yes = UiKit.button(panel, "Yes", UiKit.localized("rebirthYes"), UiKit.Colors.Primary)
	local no = UiKit.button(panel, "No", UiKit.localized("rebirthNo"), UiKit.Colors.Sand)

	local built: Parts = { gui = gui, panel = panel, title = title, picture = picture, body = body, yes = yes, no = no }
	gui:SetAttribute("RebirthState", "Closed")

	UiKit.onLayout(gui, function(m: UiTheme.Metrics)
		local placed = UiTheme.communityPopupLayout(m, true)
		if placed == nil then
			hide()
			return
		end
		setBox(panel, placed.frame)
		setBox(title, placed.title)
		setBox(body, placed.body)
		setBox(yes, placed.join)
		setBox(no, placed.claim)
		local pictureBox = placed.picture
		if pictureBox ~= nil then
			setBox(picture, pictureBox)
		end
		picture.Visible = pictureBox ~= nil
	end)

	UiKit.onActivated(no, function()
		if not busy then
			hide()
		end
	end)
	UiKit.onActivated(yes, function()
		local options = current
		if busy or options == nil then
			return
		end
		busy = true
		local token = openToken
		setButtons(false)
		setState("Busy")
		local response = options.request("Rebirth.Confirm", { rebirths = options.rebirths })
		busy = false
		if token ~= openToken then
			return
		end
		local ok = type(response) == "table" and response.ok == true
		local code = if type(response) == "table" then response.errorCode else nil
		if ok or (code == "DuplicateRequest" and response.previousResult == "Success") then
			local data = if ok then response.data else nil
			local multiplier = if type(data) == "table" and type(data.multiplier) == "number"
				then data.multiplier
				else options.nextMultiplier
			local key = Rebirth.doneKey(data)
			body.Text = UiKit.localizedFormat(key, Rebirth.format(multiplier))
			setState("Done")
			local seconds = if key == "rebirthReloadFailed" then RELOAD_FAILED_SECONDS else DONE_SECONDS
			task.delay(seconds, function()
				if token == openToken then
					hide()
				end
			end)
			options.onDone()
		elseif code == "StaleRebirth" then
			hide()
			options.onDone()
		else
			local errorKey = if type(code) == "string" and ERROR_KEYS[code] ~= nil
				then ERROR_KEYS[code]
				else "rebirthErrorFailed"
			body.Text = UiKit.localized(errorKey)
			setButtons(true)
			setState("Error")
		end
	end)
	return built
end

-- Opens the confirm window for the count and next bonus the Land tab showed.
function RebirthPanel.open(options: Options)
	local built = parts
	if built == nil then
		built = build()
		parts = built
	end
	local p = built :: Parts
	openToken += 1
	current = options
	busy = false
	p.body.Text = UiKit.localizedFormat("rebirthAsk", Rebirth.format(options.nextMultiplier))
	setButtons(true)
	UiKit.claimModal(MODAL_ID, hide)
	p.panel.Visible = true
	setState("Open")
end

return RebirthPanel
