--!strict
-- CM2-LMTABS: the pure texts of the Lot Manager's Catalog and Analytics tiles. Every figure comes from the
-- server's Company.GetSummary; nothing here sends a request, and a missing or partial summary never errors.
local GameConfig = require(script.Parent.GameConfig)
local Inventory = require(script.Parent.Inventory)
local UiTheme = require(script.Parent.UiTheme)

local LotStatsView = {}

export type Format = (key: string, ...any) -> string
export type Cell = { id: string, icon: string, label: string, value: string, note: string }
export type Grid = { title: string, cells: { Cell }, empty: string? }

-- A finite number (not NaN, not infinite).
local function num(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function money(value: any, format: Format): string
	if not num(value) then
		return format("lmStatsNone")
	end
	return format("hudCash", UiTheme.formatMoney(value))
end

local function count(value: any, format: Format): string
	if not num(value) then
		return format("lmStatsNone")
	end
	return UiTheme.formatMoney(value)
end

-- The medium price of one species in summary.pricing.species, or nil.
local function mediumPriceOf(summary: { [any]: any }, speciesId: string): any
	local pricing = summary.pricing
	if type(pricing) ~= "table" or type(pricing.species) ~= "table" then
		return nil
	end
	for _, entry in ipairs(pricing.species) do
		if type(entry) == "table" and entry.speciesId == speciesId then
			return entry.mediumPrice
		end
	end
	return nil
end

-- Trees of one species in storage: the floored sum of its size keys (non-numbers and negatives count 0).
local function storedOf(summary: { [any]: any }, speciesId: string): number
	local stock = summary.stock
	if type(stock) ~= "table" then
		return 0
	end
	local sum = 0
	for _, sizeId in ipairs(GameConfig.SizeIds) do
		local n = stock[Inventory.key(speciesId, sizeId)]
		if num(n) and n > 0 then
			sum += math.floor(n)
		end
	end
	return sum
end

function LotStatsView.catalog(summary: any, format: Format): Grid
	local grid: Grid = { title = format("lmCatalogTitle"), cells = {}, empty = nil }
	if type(summary) ~= "table" then
		grid.empty = format("lmStatsLoading")
		return grid
	end
	for _, speciesId in ipairs(GameConfig.SpeciesOrder) do
		local tree = GameConfig.Trees[speciesId]
		if tree ~= nil then
			table.insert(grid.cells, {
				id = speciesId,
				icon = UiTheme.SpeciesIcons[speciesId] or "tree",
				label = tree.displayName,
				value = money(mediumPriceOf(summary, speciesId), format),
				note = format("lmCatalogStock", storedOf(summary, speciesId)),
			})
		end
	end
	return grid
end

function LotStatsView.analytics(summary: any, format: Format): Grid
	local isTable = type(summary) == "table"
	local title = if isTable and num(summary.day) then format("lmStatsDay", summary.day) else format("analytics")
	local grid: Grid = { title = title, cells = {}, empty = nil }
	local a: any = if isTable then summary.analytics else nil
	if not isTable or type(a) ~= "table" then
		grid.empty = format("lmStatsLoading")
		return grid
	end
	local function add(id: string, icon: string, labelKey: string, value: string)
		table.insert(grid.cells, { id = id, icon = icon, label = format(labelKey), value = value, note = "" })
	end
	add("onLot", "tree", "lmStatsOnLot", count(summary.placementCount, format))
	add("sold", "analytics", "lmStatsSold", count(a.sales, format))
	add("avgPrice", "pricing", "lmStatsAvgPrice", money(a.averageSale, format))
	add("revenue", "cash", "lmStatsRevenue", money(a.revenue, format))
	add("spent", "supplier", "lmStatsSpent", money(a.spent, format))
	add("walkedOut", "team", "lmStatsWalkedOut", count(a.walkedOutCustomers, format))
	return grid
end

return LotStatsView
