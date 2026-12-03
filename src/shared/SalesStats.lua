--!strict
-- Saved sales stats (CM2-35a, docs/plans/CM2-35a.md): per game day (at most MaxDays entries), per
-- species (at most MaxSpecies keys) and supplier buying. Only server code writes them; the
-- summary feeds the Analytics tab (CM2-35b) through Company.GetSummary. Requires only GameConfig.
local GameConfig = require(script.Parent.GameConfig)

local SalesStats = {}

-- CM2-35c R6: sightseers, decorVisits, tips and tipsTotal are optional (missing = 0, no schema bump).
export type DayEntry = {
	day: number,
	sold: number,
	saleValue: number,
	revenue: number,
	sightseers: number?,
	decorVisits: number?,
	tips: number?,
}
export type Stats = {
	days: { DayEntry },
	soldBySpecies: { [string]: number },
	treesBought: number,
	supplierSpent: number,
	tipsTotal: number?,
}

local function isCount(value: unknown): boolean
	return type(value) == "number"
		and value == value
		and value ~= math.huge
		and value == math.floor(value)
		and value >= 0
end

local function config()
	return GameConfig.SalesStats
end

-- CM2-35c R6: an optional count is missing or a count.
local function optionalCount(value: unknown): boolean
	return value == nil or isCount(value)
end

function SalesStats.new(): Stats
	return { days = {}, soldBySpecies = {}, treesBought = 0, supplierSpent = 0 }
end

local function isPlainArray(value: { [any]: any }): boolean
	local count = 0
	for _ in pairs(value) do
		count += 1
	end
	return count == #value
end

function SalesStats.isValid(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local stats = value :: any
	if not isCount(stats.treesBought) or not isCount(stats.supplierSpent) or not optionalCount(stats.tipsTotal) then
		return false
	end
	local days = stats.days
	if type(days) ~= "table" or not isPlainArray(days) or #days > config().MaxDays then
		return false
	end
	local lastDay = 0
	for _, entry in ipairs(days) do
		if
			type(entry) ~= "table"
			or not isCount(entry.day)
			or entry.day < 1
			or entry.day <= lastDay
			or not isCount(entry.sold)
			or not isCount(entry.saleValue)
			or not isCount(entry.revenue)
			or not optionalCount(entry.sightseers)
			or not optionalCount(entry.decorVisits)
			or not optionalCount(entry.tips)
		then
			return false
		end
		lastDay = entry.day
	end
	local species = stats.soldBySpecies
	if type(species) ~= "table" then
		return false
	end
	local keys = 0
	for key, sold in pairs(species) do
		if type(key) ~= "string" or not isCount(sold) then
			return false
		end
		keys += 1
	end
	return keys <= config().MaxSpecies
end

local function today(state): number
	local cycle = state.dayCycle
	if type(cycle) == "table" and isCount(cycle.day) and cycle.day >= 1 then
		return cycle.day
	end
	return 1
end

-- The entry for `day`: the last one when it has that day (or when the clock was set back), else
-- a new one appended, dropping the oldest beyond MaxDays.
local function entryFor(stats: Stats, day: number): DayEntry
	local days = stats.days
	local last = days[#days]
	if last ~= nil and day <= last.day then
		return last
	end
	local entry = { day = day, sold = 0, saleValue = 0, revenue = 0 }
	table.insert(days, entry)
	while #days > config().MaxDays do
		table.remove(days, 1)
	end
	return entry
end

function SalesStats.noteSale(state, speciesId: string, salePrice: number)
	local stats = state.salesStats
	if not SalesStats.isValid(stats) or not isCount(salePrice) then
		return
	end
	local entry = entryFor(stats, today(state))
	entry.sold += 1
	entry.saleValue += salePrice
	entry.revenue += salePrice
	if type(speciesId) ~= "string" then
		return
	end
	local species = stats.soldBySpecies
	if species[speciesId] ~= nil then
		species[speciesId] += 1
		return
	end
	local keys = 0
	for _ in pairs(species) do
		keys += 1
	end
	if keys < config().MaxSpecies then
		species[speciesId] = 1
	end
end

function SalesStats.noteRevenue(state, amount: number)
	local stats = state.salesStats
	if not SalesStats.isValid(stats) or not isCount(amount) or amount <= 0 then
		return
	end
	local entry = entryFor(stats, today(state))
	entry.revenue += amount
end

-- CM2-35c: one sightseer arrived today.
function SalesStats.noteSightseer(state)
	local stats = state.salesStats
	if not SalesStats.isValid(stats) then
		return
	end
	local entry = entryFor(stats, today(state))
	entry.sightseers = (entry.sightseers or 0) + 1
end

-- CM2-35c: one counted decor look today.
function SalesStats.noteDecorVisit(state)
	local stats = state.salesStats
	if not SalesStats.isValid(stats) then
		return
	end
	local entry = entryFor(stats, today(state))
	entry.decorVisits = (entry.decorVisits or 0) + 1
end

-- CM2-35c: a tip is today's tips, the all-time total and revenue of the day (never a sale).
function SalesStats.noteTip(state, amount: number)
	local stats = state.salesStats
	if not SalesStats.isValid(stats) or not isCount(amount) or amount <= 0 then
		return
	end
	local entry = entryFor(stats, today(state))
	entry.tips = (entry.tips or 0) + amount
	stats.tipsTotal = (stats.tipsTotal or 0) + amount
	SalesStats.noteRevenue(state, amount)
end

-- CM2-35c: today's decor counters and the all-time tips; 0 for missing fields.
function SalesStats.decorToday(state)
	local stats = if type(state) == "table" and SalesStats.isValid(state.salesStats) then state.salesStats else nil
	if stats == nil then
		return { sightseersToday = 0, visitsToday = 0, tipsToday = 0, tipsTotal = 0 }
	end
	local day = today(state)
	local current: DayEntry? = nil
	for _, entry in ipairs(stats.days) do
		if entry.day == day then
			current = entry
		end
	end
	return {
		sightseersToday = if current ~= nil then current.sightseers or 0 else 0,
		visitsToday = if current ~= nil then current.decorVisits or 0 else 0,
		tipsToday = if current ~= nil then current.tips or 0 else 0,
		tipsTotal = stats.tipsTotal or 0,
	}
end

function SalesStats.noteSupplierOrder(state, trees: number, cost: number)
	local stats = state.salesStats
	if not SalesStats.isValid(stats) or not isCount(trees) or not isCount(cost) then
		return
	end
	stats.treesBought += trees
	stats.supplierSpent += cost
end

local function treesOnLot(state): number
	local layout = state.layout
	local placements = if type(layout) == "table" then layout.placements else nil
	if type(placements) ~= "table" then
		return 0
	end
	local count = 0
	for _, placement in pairs(placements) do
		if type(placement) == "table" and type(placement.speciesId) == "string" then
			count += 1
		end
	end
	return count
end

function SalesStats.summary(state)
	local stats: Stats = if SalesStats.isValid(state.salesStats) then state.salesStats else SalesStats.new()
	local day = today(state)
	local byDay = {}
	for _, entry in ipairs(stats.days) do
		byDay[entry.day] = entry
	end
	local current = byDay[day]
	local soldToday = if current ~= nil then current.sold else 0
	local revenueToday = if current ~= nil then current.revenue else 0
	local saleValueToday = if current ~= nil then current.saleValue else 0
	local last7 = {}
	for d = day - (config().ChartDays - 1), day do
		local entry = byDay[d]
		table.insert(last7, if entry ~= nil then entry.sold else 0)
	end
	local days = {}
	for _, entry in ipairs(stats.days) do
		table.insert(days, { day = entry.day, sold = entry.sold })
	end
	local bestSellers = {}
	for speciesId, sold in pairs(stats.soldBySpecies) do
		table.insert(bestSellers, { speciesId = speciesId, sold = sold })
	end
	table.sort(bestSellers, function(a, b)
		if a.sold ~= b.sold then
			return a.sold > b.sold
		end
		return a.speciesId < b.speciesId
	end)
	while #bestSellers > config().BestSellers do
		table.remove(bestSellers)
	end
	local sales = if isCount(state.sales) then state.sales else 0
	return {
		day = day,
		soldToday = soldToday,
		revenueToday = revenueToday,
		avgPriceToday = if soldToday > 0 then (saleValueToday + soldToday // 2) // soldToday else 0,
		last7 = last7,
		days = days,
		bestSellers = bestSellers,
		treesBought = stats.treesBought,
		supplierSpent = stats.supplierSpent,
		avgSoldPerDay = math.floor(sales * 10 / day + 0.5) / 10,
		totalSold = sales,
		totalRevenue = state.revenue,
		customersServed = sales,
		walkedOut = state.walkedOutCustomers,
		treesOnLot = treesOnLot(state),
	}
end

return SalesStats
