--!strict
-- VIP Night (CM2-EVENTVIP, docs/plans/CM2-EVENTVIP.md): a fixed UTC window in which every customer
-- is a VIP and pays PriceMultiplier. Pure: no services; the server clock (EventVipClock) feeds `now`.
-- StartsAt is inclusive, EndsAt exclusive; the banner announces from AnnounceAt.
local GameConfig = require(script.Parent.GameConfig)

local EventVip = {}

export type Phase = { phase: "None" | "Announce" | "Active", secondsLeft: number }

local function isFiniteNumber(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function nonePhase(): Phase
	return { phase = "None", secondsLeft = 0 }
end

-- An integer 2..10.
function EventVip.validMultiplier(value: unknown): boolean
	if type(value) ~= "number" or not isFiniteNumber(value) then
		return false
	end
	local n = value :: number
	return math.floor(n) == n and n >= 2 and n <= 10
end

function EventVip.configValid(config): boolean
	if type(config) ~= "table" or config.Enabled ~= true then
		return false
	end
	if
		not isFiniteNumber(config.AnnounceAt)
		or not isFiniteNumber(config.StartsAt)
		or not isFiniteNumber(config.EndsAt)
	then
		return false
	end
	return config.AnnounceAt <= config.StartsAt and config.StartsAt < config.EndsAt
end

function EventVip.phaseAt(now: number, config: any?): Phase
	local cfg = if config ~= nil then config else GameConfig.EventVip
	if not EventVip.configValid(cfg) or not isFiniteNumber(now) then
		return nonePhase()
	end
	if now >= cfg.AnnounceAt and now < cfg.StartsAt then
		return { phase = "Announce", secondsLeft = cfg.StartsAt - now }
	end
	if now >= cfg.StartsAt and now < cfg.EndsAt then
		return { phase = "Active", secondsLeft = cfg.EndsAt - now }
	end
	return nonePhase()
end

-- PriceMultiplier inside the window when it is valid, else 1.
function EventVip.multiplierAt(now: number, config: any?): number
	local cfg = if config ~= nil then config else GameConfig.EventVip
	if EventVip.phaseAt(now, cfg).phase == "Active" and EventVip.validMultiplier(cfg.PriceMultiplier) then
		return cfg.PriceMultiplier
	end
	return 1
end

-- "H:MM:SS", rounded up to whole seconds; negative counts as 0.
function EventVip.formatDuration(seconds: number): string
	local whole = math.ceil(math.max(0, seconds))
	return string.format("%d:%02d:%02d", whole // 3600, (whole // 60) % 60, whole % 60)
end

return EventVip
