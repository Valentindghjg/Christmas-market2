--!strict
-- CM2-LMTABS: the Catalog tile of the Lot Manager (picture, server price and storage count per species).
-- Read-only; the grid comes from LotStatsView.catalog through StatGrid.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LotStatsView = require(Shared:WaitForChild("LotStatsView"))
local StatGrid = require(script.Parent:WaitForChild("StatGrid") :: ModuleScript)

local CatalogTab = {}

function CatalogTab.create(page: ScrollingFrame, _context: any)
	return StatGrid.create(page, LotStatsView.catalog)
end

return CatalogTab
