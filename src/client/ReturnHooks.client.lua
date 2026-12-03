--!strict
-- Return hooks (CM2-ONB5, docs/plans/CM2-ONB5.md): opens "Welcome back!" once per server session for a
-- returning save, offers "Come back tomorrow!" when the Roblox menu opens, and asks for the notification
-- opt-in after a save's first sale. Read-only: the only request is Company.GetSummary; no save field,
-- cash or remote is added (sending notifications is a PC entry, plan rule R5).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ReturnHooks = require(Shared:WaitForChild("ReturnHooks"))
local SpawnPopups = require(Shared:WaitForChild("SpawnPopups"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local ReturnPanel = require(script.Parent:WaitForChild("ReturnPanel") :: ModuleScript)

local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BusinessAction") :: RemoteFunction
local config = GameConfig.ReturnHooks
local POLL_SECONDS = 0.5

-- Welcome ------------------------------------------------------------------------------------

-- A save switch or a lost save cancels a waiting welcome.
local welcomeToken = 0

local function ids(lines: { ReturnHooks.Line }): string
	local parts: { string } = {}
	for _, line in ipairs(lines) do
		table.insert(parts, line.id)
	end
	return table.concat(parts, ",")
end

local function fetchSummary(): (boolean, any)
	local response = UiKit.request(remote, "Company.GetSummary", {})
	if response.ok == true and type(response.data) == "table" then
		return true, response.data
	end
	return false, response.errorCode
end

local function tryWelcome()
	if
		ReturnPanel.state.welcomeShown
		or player:GetAttribute("CompanyReady") ~= true
		or not ReturnHooks.isReturning(player:GetAttribute("TutorialStep"))
	then
		return
	end
	welcomeToken += 1
	local mine = welcomeToken
	task.spawn(function()
		task.wait(SpawnPopups.delay(config.WelcomeDelaySeconds))
		local waited = 0
		while mine == welcomeToken and not ReturnPanel.screenFree() do
			if waited >= config.WelcomeWaitSeconds then
				return
			end
			task.wait(POLL_SECONDS)
			waited += POLL_SECONDS
		end
		if mine ~= welcomeToken then
			return
		end
		local ok, data = fetchSummary()
		if not ok or mine ~= welcomeToken or ReturnPanel.state.welcomeShown then
			return
		end
		ReturnPanel.state.welcomeShown = true
		ReturnPanel.show("Welcome", ReturnHooks.welcomeLines(ReturnPanel.input(data)), nil)
	end)
end

player:GetAttributeChangedSignal("CompanyReady"):Connect(function()
	if player:GetAttribute("CompanyReady") == true then
		tryWelcome()
	else
		welcomeToken += 1
	end
end)
player:GetAttributeChangedSignal("ActiveSaveId"):Connect(function()
	welcomeToken += 1
	if player:GetAttribute("CompanyReady") == true then
		tryWelcome()
	end
end)
tryWelcome()

-- Session card -------------------------------------------------------------------------------

GuiService.MenuOpened:Connect(function()
	ReturnPanel.offerSession(nil)
end)

-- Notification opt-in (plan rule R4) ---------------------------------------------------------

local optInAsked = false

local function setNotifyState(state: string)
	ReturnPanel.gui:SetAttribute("NotifyState", state)
end

player:GetAttributeChangedSignal("FirstSaleAt"):Connect(function()
	if optInAsked then
		return
	end
	optInAsked = true
	task.spawn(function()
		task.wait(config.NotifyDelaySeconds)
		local gotService, service: any = pcall(function()
			return game:GetService("ExperienceNotificationService")
		end)
		if not gotService or service == nil then
			setNotifyState("Failed")
			return
		end
		local asked, eligible = pcall(function()
			return service:CanPromptOptInAsync()
		end)
		if not asked then
			setNotifyState("Failed")
			return
		end
		if eligible ~= true then
			setNotifyState("NotEligible")
			return
		end
		pcall(function()
			service.OptInPromptClosed:Connect(function()
				setNotifyState("Closed")
			end)
		end)
		local prompted = pcall(function()
			service:PromptOptIn()
		end)
		setNotifyState(if prompted then "Prompted" else "Failed")
	end)
end)

-- Studio hook "returnhooks <welcome|session|state|close>" (playtest steps 3-5) ------------------

UiKit.setStudioAction("returnhooks", function(arg: string)
	if arg == "welcome" then
		local ok, data = fetchSummary()
		if not ok then
			return { ok = false, errorCode = data }
		end
		local lines = ReturnHooks.welcomeLines(ReturnPanel.input(data))
		ReturnPanel.show("Welcome", lines, nil)
		return {
			ok = true,
			visible = ReturnPanel.openKind() ~= nil,
			kind = ReturnPanel.openKind() or "",
			lines = ids(lines),
		}
	elseif arg == "session" then
		local lines = ReturnHooks.sessionLines(ReturnPanel.input(nil))
		ReturnPanel.show("Session", lines, nil)
		return {
			ok = true,
			visible = ReturnPanel.openKind() ~= nil,
			kind = ReturnPanel.openKind() or "",
			lines = ids(lines),
		}
	elseif arg == "state" then
		local notify = ReturnPanel.gui:GetAttribute("NotifyState")
		return {
			ok = true,
			welcomeShown = ReturnPanel.state.welcomeShown,
			sessionShown = ReturnPanel.state.sessionShown,
			notifyState = if type(notify) == "string" then notify else "",
			open = ReturnPanel.openKind() or "",
		}
	elseif arg == "close" then
		ReturnPanel.hide()
		return { ok = true }
	end
	return { ok = false, errorCode = "UnknownArg" }
end)
