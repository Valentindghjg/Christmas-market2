--!strict
-- Snowstorm schedule (CM2-STORM, docs/plans/CM2-STORM.md). Every IntervalSeconds of server time a
-- storm runs for DurationSeconds; tree sales settled during it pay SaleMultiplier (decided on the
-- server, CompanyStateService). The `*At(now)` functions are pure; only the `*Now` readers and
-- testOverride touch game services. Studio test overrides (ReplicatedStorage attributes
-- StormTestOffset, StormTestCalm) are read only inside Studio.
local GameConfig = require(script.Parent.GameConfig)

local Config = GameConfig.Storm

local Storm = {}

export type Phase = { active: boolean, warning: boolean, secondsLeft: number }

for _, key in { "IntervalSeconds", "DurationSeconds", "SaleMultiplier", "WarningSeconds", "RampSeconds" } do
	local value = (Config :: any)[key]
	assert(
		type(value) == "number" and value > 0 and math.floor(value) == value,
		"GameConfig.Storm." .. key .. " must be a positive integer"
	)
end
assert(
	Config.IntervalSeconds > Config.DurationSeconds + Config.WarningSeconds,
	"GameConfig.Storm.IntervalSeconds must exceed DurationSeconds + WarningSeconds"
)
assert(Config.SaleMultiplier >= 1, "GameConfig.Storm.SaleMultiplier must be at least 1")

local function isFiniteNumber(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Seconds into the current cycle, or nil for bad input.
local function cycleTime(now: unknown): number?
	if not isFiniteNumber(now) then
		return nil
	end
	local n = now :: number
	local interval = Config.IntervalSeconds
	return n - math.floor(n / interval) * interval
end

local function calmPhase(): Phase
	return { active = false, warning = false, secondsLeft = 0 }
end

function Storm.phaseAt(now: number): Phase
	local t = cycleTime(now)
	if t == nil then
		return calmPhase()
	end
	local interval = Config.IntervalSeconds
	local active = t < Config.DurationSeconds
	return {
		active = active,
		warning = not active and interval - t <= Config.WarningSeconds,
		secondsLeft = if active then Config.DurationSeconds - t else interval - t,
	}
end

function Storm.multiplierAt(now: number): number
	return if Storm.phaseAt(now).active then Config.SaleMultiplier else 1
end

-- 0 outside the storm; ramps 0 -> 1 over RampSeconds at its start and back to 0 at its end.
function Storm.visualBlendAt(now: number): number
	local t = cycleTime(now)
	if t == nil or t >= Config.DurationSeconds then
		return 0
	end
	return math.clamp(math.min(t, Config.DurationSeconds - t) / Config.RampSeconds, 0, 1)
end

-- "m:ss", rounded up to whole seconds.
function Storm.formatClock(seconds: number): string
	local whole = math.ceil(math.max(0, seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

-- Studio only: (offset seconds, calm).
function Storm.testOverride(): (number, boolean)
	if not game:GetService("RunService"):IsStudio() then
		return 0, false
	end
	local replicatedStorage = game:GetService("ReplicatedStorage")
	local offset = replicatedStorage:GetAttribute("StormTestOffset")
	local calm = replicatedStorage:GetAttribute("StormTestCalm")
	return if type(offset) == "number" then offset else 0, calm == true
end

-- Storm clock now, or nil when a Studio test holds the storm calm.
function Storm.now(): number?
	local offset, calm = Storm.testOverride()
	if calm then
		return nil
	end
	return workspace:GetServerTimeNow() + offset
end

function Storm.phaseNow(): Phase
	local now = Storm.now()
	return if now == nil then calmPhase() else Storm.phaseAt(now)
end

function Storm.multiplierNow(): number
	local now = Storm.now()
	return if now == nil then 1 else Storm.multiplierAt(now)
end

function Storm.visualBlendNow(): number
	local now = Storm.now()
	return if now == nil then 0 else Storm.visualBlendAt(now)
end

return Storm
