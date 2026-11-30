--!strict
-- Lot tap at the first start (CM2-KID1): every free lot glows and carries a round "Here!" button;
-- one tap claims that lot through Save.Play {saveId, plotId}. Without a tap the nearest free lot
-- is chosen after GameConfig.Start.AutoClaimSeconds, which also covers gamepad and keyboard
-- players. The server validates every claim (session lock, PlotTaken); a tap is no authority.
-- Mobile first: the Join friend button sits bottom-centre, clear of thumbstick and jump.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local LotChoice = require(Shared:WaitForChild("LotChoice"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)

local LotTap = {}

export type Request = (action: string, payload: { [string]: any }) -> any -- nil while another request is in flight
export type Callbacks = { onFailed: (code: string) -> (), onJoinFriend: () -> () }

type Plot = { plotId: string, number: number, free: boolean }
type State = {
	saveId: string,
	plots: { Plot },
	request: Request,
	callbacks: Callbacks,
	inFlight: boolean,
	paused: boolean,
	expired: boolean,
	remaining: number,
	token: number,
	glows: { Instance },
}

local AUTO_CLAIM_SECONDS = GameConfig.Start.AutoClaimSeconds
local TICK_SECONDS = 0.1
local TOAST_SECONDS = 2
local BANNER_WIDTH = 340
local BANNER_HEIGHT = 56
local TOAST_WIDTH = 300
local TOAST_HEIGHT = 40
local JOIN_WIDTH = 260
local JOIN_HEIGHT = math.ceil(UiTheme.MinTouch * 1.5)
local EDGE = 8

local localized = UiKit.localized
local Colors = UiKit.Colors
local PRIMARY = Colors.Primary

-- Layout ------------------------------------------------------------------------------------

local gui = UiKit.screenGui("LotTapUI", 19)
gui:SetAttribute("Open", false)

local banner = Instance.new("Frame")
banner.Name = "Banner"
banner.BackgroundColor3 = Colors.Panel
banner.BorderSizePixel = 0
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, EDGE)
banner.Size = UDim2.fromOffset(BANNER_WIDTH, BANNER_HEIGHT)
banner.Visible = false
banner.Parent = gui
UiKit.card(banner)
UiKit.padding(banner, 8)

local hint = UiKit.label(banner, "Hint", localized("lotTapHint"), UiTheme.TextSize.Chip)
hint.Size = UDim2.new(1, -48, 1, 0)
UiKit.setIcon(hint, "place", "left")

local countdown = UiKit.label(banner, "Countdown", "", UiTheme.TextSize.Title, true)
countdown.AnchorPoint = Vector2.new(1, 0)
countdown.Position = UDim2.fromScale(1, 0)
countdown.Size = UDim2.new(0, 40, 1, 0)
countdown.TextXAlignment = Enum.TextXAlignment.Center

local toast = UiKit.label(gui, "Toast", "", UiTheme.TextSize.Body)
toast.BackgroundColor3 = Colors.Toast
toast.TextXAlignment = Enum.TextXAlignment.Center
toast.TextWrapped = true
toast.Visible = false
UiKit.card(toast)

local joinFriend = UiKit.button(gui, "JoinFriend", localized("joinFriendButton"), PRIMARY, UiTheme.TextSize.Chip)
joinFriend.AnchorPoint = Vector2.new(0.5, 1)
joinFriend.Position = UDim2.new(0.5, 0, 1, -EDGE)
joinFriend.Size = UDim2.fromOffset(JOIN_WIDTH, JOIN_HEIGHT)
joinFriend.Visible = false
UiKit.setIcon(joinFriend, "team", "left")

-- CM2-KID1 amendment 2: on a phone the banner moves under the status sign (UiTheme.lotTapBannerBox).
local bannerBox: UiTheme.Box = { x = 0, y = EDGE, w = BANNER_WIDTH, h = BANNER_HEIGHT }
UiKit.onLayout(gui, function(m: UiTheme.Metrics)
	bannerBox = UiTheme.lotTapBannerBox(m, BANNER_WIDTH, BANNER_HEIGHT, EDGE)
	banner.AnchorPoint = Vector2.new(0, 0)
	banner.Position = UDim2.fromOffset(bannerBox.x, bannerBox.y)
	banner.Size = UDim2.fromOffset(bannerBox.w, bannerBox.h)
end)

local function toastBox(): UiTheme.Box
	return {
		x = bannerBox.x + math.floor((bannerBox.w - TOAST_WIDTH) / 2),
		y = bannerBox.y + bannerBox.h + EDGE,
		w = TOAST_WIDTH,
		h = TOAST_HEIGHT,
	}
end

local toastToken = 0
local function showToast(text: string)
	local box = toastBox()
	toast.Size = UDim2.fromOffset(box.w, box.h)
	toast.Text = text
	toast.Visible = true
	UiKit.animateToast(toast, box, true)
	toastToken += 1
	local token = toastToken
	task.delay(TOAST_SECONDS, function()
		if toastToken == token then
			UiKit.animateToast(toast, box, false)
		end
	end)
	task.delay(TOAST_SECONDS + UiTheme.Motion.toastTime, function()
		if toastToken == token then
			toast.Visible = false
		end
	end)
end

-- State -------------------------------------------------------------------------------------

local state: State? = nil

local function lotGround(plotId: string): BasePart?
	local world = workspace:FindFirstChild("ChristmasMarketWorld")
	local plots = world and world:FindFirstChild("Plots")
	local plot = plots and plots:FindFirstChild(plotId)
	local ground = plot and plot:FindFirstChild("LotGround")
	if ground and ground:IsA("BasePart") then
		return ground
	end
	return nil
end

local function origin(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	local camera = workspace.CurrentCamera
	return if camera then camera.CFrame.Position else nil
end

local function distanceOf(plotId: string): number?
	local from = origin()
	local ground = lotGround(plotId)
	if from == nil or ground == nil then
		return nil
	end
	return (ground.Position - from).Magnitude
end

local function clearGlows(current: State)
	for _, instance in ipairs(current.glows) do
		instance:Destroy()
	end
	current.glows = {}
end

local choose: (plotId: string?) -> ()

local function buildGlows(current: State)
	clearGlows(current)
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	for _, plot in ipairs(current.plots) do
		local ground = if plot.free then lotGround(plot.plotId) else nil
		if ground and playerGui then
			local glow = Instance.new("Highlight")
			glow.Name = "LotTapGlow"
			glow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			glow.FillColor = Colors.Primary
			glow.FillTransparency = 0.45
			glow.OutlineColor = Colors.Cream
			glow.OutlineTransparency = 0
			glow.Adornee = ground
			glow.Parent = ground
			table.insert(current.glows, glow)

			local billboard = Instance.new("BillboardGui")
			billboard.Name = "LotTap_" .. plot.plotId
			billboard.Adornee = ground
			billboard.AlwaysOnTop = true
			billboard.Active = true
			billboard.ResetOnSpawn = false
			billboard.Size = UDim2.fromOffset(120, 120)
			billboard.StudsOffsetWorldSpace = Vector3.new(0, 14, 0)
			local here = UiKit.button(billboard, "Here", localized("lotTapButton"), PRIMARY, UiTheme.TextSize.Title)
			here.Size = UDim2.fromScale(1, 1)
			UiKit.setIcon(here, "place", "top")
			for _, child in ipairs(here:GetChildren()) do
				if child:IsA("UICorner") then
					child.CornerRadius = UDim.new(0.5, 0)
				end
			end
			local plotId = plot.plotId
			UiKit.onActivated(here, function()
				choose(plotId)
			end)
			billboard.Parent = playerGui
			table.insert(current.glows, billboard)
		end
	end
end

local function startCountdown(current: State)
	current.token += 1
	current.remaining = AUTO_CLAIM_SECONDS
	current.expired = false
	local token = current.token
	countdown.Text = tostring(math.ceil(current.remaining))
	task.spawn(function()
		while true do
			local elapsed = task.wait(TICK_SECONDS)
			if state ~= current or current.token ~= token then
				return
			end
			-- A paused pad or a claim in flight holds the countdown.
			if not current.paused and not current.inFlight then
				current.remaining -= elapsed
				if current.remaining <= 0 then
					current.remaining = 0
					current.expired = true
					countdown.Text = "0"
					choose(LotChoice.nearest(current.plots, distanceOf))
					return
				end
				countdown.Text = tostring(math.ceil(current.remaining))
			end
		end
	end)
end

-- A request was refused as busy: taps work again, and an expired countdown runs again so a
-- player without touch still gets a lot.
local function allowAgain(current: State)
	current.inFlight = false
	if current.expired then
		startCountdown(current)
	end
end

local function failed(current: State, errorCode: unknown)
	LotTap.close()
	current.callbacks.onFailed(if type(errorCode) == "string" then errorCode else "InternalError")
end

-- Someone else took the lot first: glow the lots that are still free, or play without a lot
-- when the save no longer needs a pick.
local function plotTaken(current: State)
	showToast(localized("lotTapTaken"))
	local response = current.request("Save.Plots", { saveId = current.saveId })
	if state ~= current then
		return
	end
	if response == nil then
		allowAgain(current)
		return
	end
	if not response.ok then
		failed(current, response.errorCode)
		return
	end
	local data = response.data
	if type(data) == "table" and data.pick == true and type(data.plots) == "table" then
		current.plots = data.plots
		buildGlows(current)
		current.inFlight = false
		startCountdown(current)
		return
	end
	local played = current.request("Save.Play", { saveId = current.saveId })
	if state ~= current then
		return
	end
	if played == nil then
		allowAgain(current)
		return
	end
	if played.ok then
		LotTap.close()
	else
		failed(current, played.errorCode)
	end
end

choose = function(plotId: string?)
	local current = state
	if not current or current.inFlight then
		return
	end
	current.inFlight = true
	local payload: { [string]: any } = { saveId = current.saveId }
	if plotId ~= nil then
		payload.plotId = plotId
	end
	local response = current.request("Save.Play", payload)
	if state ~= current then
		return
	end
	if response == nil then
		allowAgain(current)
		return
	end
	if response.ok then
		LotTap.close()
	elseif response.errorCode == "PlotTaken" then
		plotTaken(current)
	else
		failed(current, response.errorCode)
	end
end

UiKit.onActivated(joinFriend, function()
	local current = state
	if current then
		current.callbacks.onJoinFriend()
	end
end)

-- API ---------------------------------------------------------------------------------------

function LotTap.close()
	local current = state
	if current == nil then
		return
	end
	state = nil
	current.token += 1
	clearGlows(current)
	banner.Visible = false
	joinFriend.Visible = false
	toastToken += 1
	toast.Visible = false
	gui:SetAttribute("Open", false)
end

-- choices is the Save.Plots data with pick == true.
function LotTap.open(saveId: string, choices: any, request: Request, callbacks: Callbacks)
	LotTap.close()
	local plots: { Plot } = if type(choices) == "table" and type(choices.plots) == "table" then choices.plots else {}
	local current: State = {
		saveId = saveId,
		plots = plots,
		request = request,
		callbacks = callbacks,
		inFlight = false,
		paused = false,
		expired = false,
		remaining = AUTO_CLAIM_SECONDS,
		token = 0,
		glows = {},
	}
	state = current
	buildGlows(current)
	banner.Visible = true
	joinFriend.Visible = true
	gui:SetAttribute("Open", true)
	startCountdown(current)
end

function LotTap.isOpen(): boolean
	return state ~= nil
end

-- Holds the countdown (Join friend pad open); unpausing restarts it at AutoClaimSeconds.
function LotTap.pause(paused: boolean)
	local current = state
	if current == nil then
		return
	end
	current.paused = paused
	if not paused then
		startCountdown(current)
	end
end

-- The save is running: nothing to tap any more.
player:GetAttributeChangedSignal("ActiveSaveId"):Connect(function()
	if player:GetAttribute("ActiveSaveId") ~= nil then
		LotTap.close()
	end
end)

return LotTap
