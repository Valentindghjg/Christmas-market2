--!strict
-- CM2-LMTABS: the Analytics tile of the Lot Manager (six number cards from the server summary).
-- Read-only; the grid comes from LotStatsView.analytics through StatGrid.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LotStatsView = require(Shared:WaitForChild("LotStatsView"))
local StatGrid = require(script.Parent:WaitForChild("StatGrid") :: ModuleScript)

local AnalyticsTab = {}

function AnalyticsTab.create(page: ScrollingFrame, _context: any)
	return StatGrid.create(page, LotStatsView.analytics)
end

return AnalyticsTab
