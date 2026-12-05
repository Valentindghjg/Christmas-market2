--!strict
-- Decor appeal (CM2-35c, docs/plans/CM2-35c.md): computed live from the save's decorPlacements (R1,
-- no saved field), so moves and pick-ups apply at once. Bigger decor gives more points (R2); the
-- percent brings sightseers (R3) and sets the tip size (R5). CM2-DECORECON-a: only the CountedItems
-- strongest placed items count; 1 point = CustomerPercentPerPoint % more customers, capped at Cap;
-- customerPercent is the share a decor card shows. Pure; requires only GameConfig, DecorFootprint,
-- CocoaMachine and SalesStats (never BusinessState).
local CocoaMachine = require(script.Parent.CocoaMachine)
local DecorFootprint = require(script.Parent.DecorFootprint)
local GameConfig = require(script.Parent.GameConfig)
local SalesStats = require(script.Parent.SalesStats)

local DecorAppeal = {}

export type Point = { x: number, z: number }
export type Stop = { placementId: string, stand: Point, face: Point }

local function config()
	return GameConfig.DecorAppeal
end

local function finite(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- R2: Overrides[id], else the footprint volume / PointsDivisor rounded and clamped; 0 for the
-- CocoaMachine and for ids without a footprint.
function DecorAppeal.itemPoints(id: unknown): number
	if CocoaMachine.isMachine(id) then
		return 0
	end
	local cfg = config()
	if type(id) == "string" then
		local override = cfg.Overrides[id]
		if override ~= nil then
			return override
		end
	end
	local size = DecorFootprint.size(id)
	if size == nil then
		return 0
	end
	local raw = math.floor(size.sizeX * size.sizeZ * size.height / cfg.PointsDivisor + 0.5)
	return math.clamp(raw, cfg.MinPoints, cfg.MaxPoints)
end

local function isEntry(entry: any): boolean
	return type(entry) == "table" and type(entry.id) == "string" and finite(entry.x) and finite(entry.z)
end

function DecorAppeal.points(state): number
	local list = if type(state) == "table" then state.decorPlacements else nil
	if type(list) ~= "table" then
		return 0
	end
	local values: { number } = {}
	for _, entry in ipairs(list) do
		if isEntry(entry) then
			table.insert(values, DecorAppeal.itemPoints(entry.itemId))
		end
	end
	table.sort(values, function(a: number, b: number): boolean
		return a > b
	end)
	local total = 0
	for index = 1, math.min(config().CountedItems, #values) do
		total += values[index]
	end
	return total
end

function DecorAppeal.percent(state): number
	return math.min(100, math.floor(DecorAppeal.points(state) * 100 / config().Cap))
end

function DecorAppeal.extraStopping(state): number
	local cfg = config()
	return math.min(DecorAppeal.points(state), cfg.Cap) * cfg.CustomerPercentPerPoint / 100
end

-- The "+X% customers" share of one card: the CocoaMachine shows its arrival boost, decor its points.
function DecorAppeal.customerPercent(id: unknown): number
	if CocoaMachine.isMachine(id) then
		return math.floor(GameConfig.CocoaMachine.ArrivalBoost * 100 + 0.5)
	end
	return DecorAppeal.itemPoints(id) * config().CustomerPercentPerPoint
end

-- R7: 0 while the kill switch is off.
function DecorAppeal.sightseerRate(state): number
	if not config().SightseersEnabled then
		return 0
	end
	return config().MaxSightseerRate * DecorAppeal.percent(state) / 100
end

-- R5: never multiplied.
function DecorAppeal.tipFor(percent: number): number
	local cfg = config()
	return cfg.TipMin + math.floor((cfg.TipMax - cfg.TipMin) * percent / 100)
end

-- The look stops of a sightseer: entries with points in list order, min(Stops, n) of them from
-- index (offset % n) + 1, wrapping. stand = centre + front * (max(sizeX, sizeZ) / 2 + StandGap),
-- front = (facing * sin y, cos y), y = rad(yaw); face = centre.
function DecorAppeal.stops(list: any, facing: number, offset: number): { Stop }
	local candidates = {}
	if type(list) == "table" then
		for _, entry in ipairs(list) do
			if isEntry(entry) and finite(entry.yaw) and DecorAppeal.itemPoints(entry.itemId) > 0 then
				table.insert(candidates, entry)
			end
		end
	end
	local n = #candidates
	local result: { Stop } = {}
	if n == 0 then
		return result
	end
	local start = (math.floor(offset) % n) + 1
	for k = 0, math.min(config().Stops, n) - 1 do
		local entry = candidates[((start - 1 + k) % n) + 1]
		local size = DecorFootprint.size(entry.itemId)
		local reach = (if size ~= nil then math.max(size.sizeX, size.sizeZ) / 2 else 0) + config().StandGap
		local y = math.rad(entry.yaw)
		local fx, fz = facing * math.sin(y), math.cos(y)
		table.insert(result, {
			placementId = entry.id,
			stand = { x = entry.x + fx * reach, z = entry.z + fz * reach },
			face = { x = entry.x, z = entry.z },
		})
	end
	return result
end

function DecorAppeal.view(state)
	local counters = SalesStats.decorToday(state)
	local extra = DecorAppeal.extraStopping(state)
	return {
		percent = DecorAppeal.percent(state),
		points = DecorAppeal.points(state),
		cap = config().Cap,
		extraStoppingPercent = math.floor(extra * 100 + 0.5),
		sightseersToday = counters.sightseersToday,
		visitsToday = counters.visitsToday,
		tipsToday = counters.tipsToday,
		tipsTotal = counters.tipsTotal,
	}
end

return DecorAppeal
