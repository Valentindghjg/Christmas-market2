--!strict
-- Onboarding funnel analytics (CM2-ONB1, docs/plans/CM2-ONB1.md): the Creator Hub funnels show
-- where new players drop off. One "Onboarding" funnel (milestones plus every tutorial step) and
-- two first-session funnels ("FirstSession", "FirstSessionTime"). Server only, built-in
-- AnalyticsService, every call in pcall: a failure never breaks gameplay. Each step is logged
-- once per player per session and only ascending; a lower step after a higher one is dropped.
-- Step names are fixed English strings (no PII, no player text).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tutorial = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Tutorial"))

type StepEntry = { key: string, name: string }
type Step = { number: number, key: string, name: string }
type LogEntry = { funnel: string, step: number, name: string, ok: boolean }
type Record = {
	eligible: boolean,
	logged: { [string]: boolean },
	highest: number,
	atLot: boolean,
	pendingTutorial: string?,
	stopped: boolean,
	funnels: { [string]: number },
	log: { LogEntry },
}

local ONBOARDING = "Onboarding"
local FIRST_SESSION = "FirstSession"
local FIRST_SESSION_TIME = "FirstSessionTime"
local LOG_CAP = 64

local OnboardingFunnel = {}
OnboardingFunnel.__index = OnboardingFunnel

-- PROVISIONAL (owner decision 2026-11-29, idea 13). Append-only for the first-session funnel.
OnboardingFunnel.Config = {
	Prefix = {
		{ key = "Joined", name = "Joined" },
		{ key = "SaveChosen", name = "Save chosen" },
		{ key = "PlotChosen", name = "Plot chosen" },
		{ key = "AtLot", name = "At own lot" },
	},
	-- The first sale follows the tutorial step in which it happens.
	FirstSaleAfter = "Checkout",
	FirstSale = { key = "FirstSale", name = "First sale" },
	Suffix = {
		{ key = "TutorialDone", name = "Tutorial done" },
	},
	Funnels = {
		FirstSession = {
			{ key = "Ordered", name = "First order" },
			{ key = "Unlocked", name = "First progression purchase" },
		},
	},
	-- Minutes after joining; step i of the "FirstSessionTime" funnel is "Played <m> min".
	PlayMinutes = { 1, 3, 5, 10, 15, 30 },
}

-- Prefix, one step per tutorial step except "Done", the first sale right after `firstSaleAfter`,
-- then the suffix; numbered 1..n.
function OnboardingFunnel.buildSteps(tutorialSteps: { string }, firstSaleAfter: string): { Step }
	local config = OnboardingFunnel.Config
	if firstSaleAfter == "Done" or table.find(tutorialSteps, firstSaleAfter) == nil then
		error("OnboardingFunnel: firstSaleAfter is not a tutorial step: " .. tostring(firstSaleAfter))
	end
	local steps: { Step } = {}
	local function add(key: string, name: string)
		table.insert(steps, { number = #steps + 1, key = key, name = name })
	end
	for _, entry in config.Prefix do
		add(entry.key, entry.name)
	end
	for _, step in tutorialSteps do
		if step ~= "Done" then
			add("Tutorial:" .. step, "Tutorial: " .. step)
			if step == firstSaleAfter then
				add(config.FirstSale.key, config.FirstSale.name)
			end
		end
	end
	for _, entry in config.Suffix do
		add(entry.key, entry.name)
	end
	return steps
end

OnboardingFunnel.Steps = OnboardingFunnel.buildSteps(Tutorial.Steps, OnboardingFunnel.Config.FirstSaleAfter)

local stepByKey: { [string]: Step } = {}
for _, step in OnboardingFunnel.Steps do
	stepByKey[step.key] = step
end

-- deps: analytics (the AnalyticsService), trace (print every call), delay (default task.delay).
function OnboardingFunnel.new(deps: { analytics: any, trace: boolean?, delay: ((number, () -> ()) -> ())? })
	local self = setmetatable({}, OnboardingFunnel)
	self._analytics = deps.analytics
	self._trace = deps.trace == true
	self._delay = deps.delay or function(seconds: number, fn: () -> ())
		task.delay(seconds, fn)
	end
	self._players = {} :: { [number]: Record }
	self._warned = false
	return self
end

-- The player's record, nil for an unknown, ineligible or stopped player.
function OnboardingFunnel:_active(player: Player): Record?
	local record = self._players[player.UserId]
	if record == nil or not record.eligible or record.stopped then
		return nil
	end
	return record
end

-- One AnalyticsService call in pcall, with the trace line, the one-time warning and the test log.
function OnboardingFunnel:_send(
	player: Player,
	record: Record,
	funnel: string,
	step: number,
	name: string,
	call: (analytics: any) -> ()
)
	local ok, err = pcall(call, self._analytics)
	if not ok and not self._warned then
		self._warned = true
		warn("[ChristmasMarket2] analytics call failed: " .. tostring(err))
	end
	if self._trace then
		print(string.format("[ChristmasMarket2] funnel %d %s %d %s", player.UserId, funnel, step, name))
	end
	if #record.log < LOG_CAP then
		table.insert(record.log, { funnel = funnel, step = step, name = name, ok = ok })
	end
end

-- Steps of the two first-session funnels: once per funnel, ascending.
function OnboardingFunnel:_funnelStep(player: Player, record: Record, funnel: string, step: number, name: string)
	if step <= (record.funnels[funnel] or 0) then
		return
	end
	record.funnels[funnel] = step
	self:_send(player, record, funnel, step, name, function(analytics)
		analytics:LogFunnelStepEvent(player, funnel, nil, step, name)
	end)
end

function OnboardingFunnel:_begin(player: Player, eligible: boolean, withTime: boolean)
	local userId = player.UserId
	local record: Record = {
		eligible = eligible,
		logged = {},
		highest = 0,
		atLot = false,
		pendingTutorial = nil,
		stopped = false,
		funnels = {},
		log = {},
	}
	self._players[userId] = record
	if not eligible then
		return
	end
	self:mark(player, "Joined")
	if not withTime then
		return
	end
	for index, minutes in OnboardingFunnel.Config.PlayMinutes do
		self._delay(minutes * 60, function()
			if self._players[userId] == record then
				self:_funnelStep(player, record, FIRST_SESSION_TIME, index, string.format("Played %d min", minutes))
			end
		end)
	end
end

-- A new record per join; eligible = the profile was never offered a tutorial.
function OnboardingFunnel:begin(player: Player, eligible: boolean)
	self:_begin(player, eligible, true)
end

-- Logs onboarding step `key` once, only above the highest step logged so far.
function OnboardingFunnel:mark(player: Player, key: string)
	local record = self:_active(player)
	local step = stepByKey[key]
	if record == nil or step == nil or record.logged[key] or step.number <= record.highest then
		return
	end
	record.logged[key] = true
	record.highest = step.number
	self:_send(player, record, ONBOARDING, step.number, step.name, function(analytics)
		analytics:LogOnboardingFunnelStepEvent(player, step.number, step.name)
	end)
	if key == "AtLot" then
		record.atLot = true
		local pending = record.pendingTutorial
		record.pendingTutorial = nil
		if pending ~= nil then
			self:tutorial(player, pending, false)
		end
	end
end

-- A save went live on a plot: a save was chosen, then the plot (a Start join activates before
-- handleSaveAction marks the save).
function OnboardingFunnel:activated(player: Player)
	self:mark(player, "SaveChosen")
	self:mark(player, "PlotChosen")
end

-- The save's tutorial value (the `TutorialStep` attribute). A step logs when reached, after
-- the player stands at the own lot; `changed` is false for the value at activation.
function OnboardingFunnel:tutorial(player: Player, value: string?, changed: boolean)
	local record = self:_active(player)
	if record == nil or value == nil then
		return
	end
	if value == "Skipped" then
		if changed then
			self:_send(player, record, "Custom", 1, "TutorialSkipped", function(analytics)
				analytics:LogCustomEvent(player, "TutorialSkipped", 1)
			end)
			record.stopped = true
		end
	elseif value == "Done" then
		if changed then
			self:mark(player, "TutorialDone")
		end
	elseif not record.atLot then
		record.pendingTutorial = value
	else
		self:mark(player, "Tutorial:" .. value)
	end
end

-- A save milestone: "Sold" (onboarding), "Ordered" and "Unlocked" (first-session funnel).
function OnboardingFunnel:milestone(player: Player, key: string)
	if key == "Sold" then
		self:mark(player, "FirstSale")
		return
	end
	local record = self:_active(player)
	if record == nil then
		return
	end
	for index, entry in OnboardingFunnel.Config.Funnels.FirstSession do
		if entry.key == key then
			self:_funnelStep(player, record, FIRST_SESSION, index, entry.name)
			return
		end
	end
end

function OnboardingFunnel:forget(userId: number)
	self._players[userId] = nil
end

-- Studio test instrument: a fresh eligible record without the time steps.
function OnboardingFunnel:resetForTest(player: Player)
	self:_begin(player, true, false)
end

-- Studio test instrument: a copy of the player's call log.
function OnboardingFunnel:logForTest(userId: number): { LogEntry }
	local record = self._players[userId]
	local copy: { LogEntry } = {}
	if record then
		for _, entry in record.log do
			table.insert(copy, table.clone(entry))
		end
	end
	return copy
end

return OnboardingFunnel
