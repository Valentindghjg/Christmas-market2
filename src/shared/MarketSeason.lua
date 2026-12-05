--!strict
-- The market season (CM2-SEASON2-a, docs/plans/CM2-SEASON2.md S1, S2): which season the server
-- time falls in and which one is active. Pure; the server publishes the active season as the
-- ReplicatedStorage attribute `MarketSeason`, which `current` reads on the client. The season is
-- never saved.
local GameConfig = require(script.Parent.GameConfig)

local MarketSeason = {}

MarketSeason.SEASONS = { "Christmas", "Winter" }

local override: string? = nil
local cached: string? = nil
local connected = false

local function isSeason(value: unknown): boolean
	for _, season in MarketSeason.SEASONS do
		if value == season then
			return true
		end
	end
	return false
end

-- A valid season, else the configured default.
function MarketSeason.normalize(value: unknown): string
	if isSeason(value) then
		return value :: string
	end
	return GameConfig.MarketSeason.Default
end

-- The season of the last window starting at or before `now`; bad times give the default.
function MarketSeason.scheduled(now: unknown): string
	if type(now) ~= "number" or now ~= now or math.abs(now) == math.huge then
		return GameConfig.MarketSeason.Default
	end
	local season: string? = nil
	for _, window in GameConfig.MarketSeason.Windows do
		if window.startsAt <= now then
			season = window.id
		end
	end
	return season or GameConfig.MarketSeason.Default
end

-- A valid `force` wins; Winter waits until its goods are ready.
function MarketSeason.active(now: unknown, ready: boolean, force: unknown): string
	if isSeason(force) then
		return force :: string
	end
	local season = MarketSeason.scheduled(now)
	if season == "Winter" and not ready then
		return "Christmas"
	end
	return season
end

-- CM2-SEASON2-c: the Advent tile shows in every season but Winter.
function MarketSeason.showsAdvent(season: unknown): boolean
	return MarketSeason.normalize(season) ~= "Winter"
end

-- CM2-SEASON2-c: the one-time Winter toast, once the company is ready and not yet shown.
function MarketSeason.shouldToast(season: unknown, shown: boolean, ready: boolean): boolean
	return ready and not shown and MarketSeason.normalize(season) == "Winter"
end

-- Sets the local season (the server's published value, tests); an invalid value clears it.
function MarketSeason.setCurrent(season: unknown)
	override = if isSeason(season) then season :: string else nil
end

-- The local season: the set value, else the replicated attribute, else the default.
function MarketSeason.current(): string
	if override ~= nil then
		return override
	end
	if cached ~= nil then
		return cached
	end
	local storage: any = game:GetService("ReplicatedStorage")
	if type(storage.GetAttribute) ~= "function" then
		return GameConfig.MarketSeason.Default
	end
	if not connected then
		connected = true
		storage:GetAttributeChangedSignal("MarketSeason"):Connect(function()
			cached = MarketSeason.normalize(storage:GetAttribute("MarketSeason"))
		end)
	end
	local season = MarketSeason.normalize(storage:GetAttribute("MarketSeason"))
	cached = season
	return season
end

return MarketSeason
