--!strict
-- The value lines of the Robux shop cards (CM2-SHOPAPPEAL-b, docs/plans/CM2-SHOPAPPEAL-b.md; design
-- docs/design/2026-12-05_SHOPAPPEAL.md §3B): what a product is worth from this session's sales numbers
-- (SessionStatsService, read only) or from config. Pure; a line is nil without enough data, never negative.
local Economy = require(script.Parent.Economy)

local ShopValue = {}

-- pollSeconds, minSeconds and hoursFrom PROVISIONAL; windowSeconds from the design (the last 10 minutes).
-- Runtime only, never saved.
ShopValue.Config = {
	pollSeconds = 10,
	windowSeconds = 600,
	minSeconds = 180,
	hoursFrom = 120,
}

export type Stats = {
	sessionSeconds: number,
	windowSeconds: number,
	windowCash: number,
	sessionCash: number,
	waitSeconds: number,
}

export type Line = { key: string, chip: string, money: number?, count: number? }

local FIELDS = { "sessionSeconds", "windowSeconds", "windowCash", "sessionCash", "waitSeconds" }

local function isCount(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value >= 0
end

-- A copy of the five stats fields when all are finite numbers of at least 0, else nil.
function ShopValue.clean(raw: unknown): Stats?
	if type(raw) ~= "table" then
		return nil
	end
	local source = raw :: { [string]: unknown }
	for _, field in ipairs(FIELDS) do
		if not isCount(source[field]) then
			return nil
		end
	end
	return {
		sessionSeconds = source.sessionSeconds :: number,
		windowSeconds = source.windowSeconds :: number,
		windowCash = source.windowCash :: number,
		sessionCash = source.sessionCash :: number,
		waitSeconds = source.waitSeconds :: number,
	}
end

-- Minutes of sales (at the window's rate) that `cash` is worth, at least 1; nil without enough data.
function ShopValue.salesMinutes(stats: Stats?, cash: number): number?
	if stats == nil then
		return nil
	end
	if
		stats.sessionSeconds < ShopValue.Config.minSeconds
		or not (stats.windowSeconds > 0)
		or not (stats.windowCash > 0)
		or not (type(cash) == "number" and cash > 0 and cash ~= math.huge)
	then
		return nil
	end
	local rate = stats.windowCash / (stats.windowSeconds / 60)
	return math.max(1, math.floor(cash / rate + 0.5))
end

-- This session's sale cash in whole dollars; nil below 1.
function ShopValue.sessionCash(stats: Stats?): number?
	if stats == nil then
		return nil
	end
	local cash = math.floor(stats.sessionCash)
	return if cash >= 1 then cash else nil
end

-- This session's supplier wait in whole minutes; nil below 1.
function ShopValue.waitMinutes(stats: Stats?): number?
	if stats == nil then
		return nil
	end
	local minutes = math.floor(stats.waitSeconds / 60)
	return if minutes >= 1 then minutes else nil
end

-- The typical Medium price of a species and how many Douglas Firs (Medium) that is, rounded; nil
-- for an unknown species.
function ShopValue.treeValue(species: string?): (number?, number?)
	local x = Economy.typicalPrice(species, "Medium")
	local base = Economy.typicalPrice("DouglasFir", "Medium")
	if x == nil or base == nil or base <= 0 then
		return nil, nil
	end
	return x, math.floor(x / base + 0.5)
end

-- The value line of a product card: only on a `Buy` card and only with data, else nil.
function ShopValue.line(product: any, entry: any, stats: Stats?): Line?
	if type(product) ~= "table" or type(entry) ~= "table" or entry.state ~= "Buy" then
		return nil
	end
	local grant = product.grant
	if product.category == "Cash" then
		local cash = if type(grant) == "table" then grant.cash else nil
		if type(cash) ~= "number" then
			return nil
		end
		local n = ShopValue.salesMinutes(stats, cash)
		if n == nil then
			return nil
		end
		if n < ShopValue.Config.hoursFrom then
			return { key = "shopValueMinutes", chip = "clock", count = n }
		end
		return { key = "shopValueHours", chip = "clock", count = math.floor(n / 60 + 0.5) }
	end
	if product.key == "PassCashX2" then
		local money = ShopValue.sessionCash(stats)
		if money == nil then
			return nil
		end
		return { key = "shopValueCashX2", chip = "trend", money = money }
	end
	if product.key == "PassInstantDelivery" then
		local minutes = ShopValue.waitMinutes(stats)
		if minutes == nil then
			return nil
		end
		return { key = "shopValueWait", chip = "clock", count = minutes }
	end
	if type(grant) == "table" and type(grant.species) == "string" then
		local x, y = ShopValue.treeValue(grant.species)
		if x == nil or y == nil then
			return nil
		end
		return { key = "shopValueTree", chip = "multiplier", money = x, count = y }
	end
	return nil
end

return ShopValue
