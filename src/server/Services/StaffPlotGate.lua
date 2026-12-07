--!strict
-- CM2-HOTFIX4: staff appear only on a plot that already shows the current session of their save
-- (syncPlotWorld ran for this session token).
local StaffPlotGate = {}
StaffPlotGate.__index = StaffPlotGate

type Entry = { plotId: string, token: number }

export type StaffPlotGate = typeof(setmetatable({} :: { _synced: { [string]: Entry } }, StaffPlotGate))

function StaffPlotGate.new(): StaffPlotGate
	return setmetatable({ _synced = {} :: { [string]: Entry } }, StaffPlotGate)
end

-- Records that `plotId` shows the session `token` of `companyId`; a nil token removes the entry.
function StaffPlotGate.mark(self: StaffPlotGate, companyId: string, plotId: string, token: number?)
	if token == nil then
		self._synced[companyId] = nil
		return
	end
	self._synced[companyId] = { plotId = plotId, token = token }
end

-- Removes every entry on `plotId`.
function StaffPlotGate.clearPlot(self: StaffPlotGate, plotId: string)
	for companyId, entry in pairs(self._synced) do
		if entry.plotId == plotId then
			self._synced[companyId] = nil
		end
	end
end

-- `plotId` when it shows the session `token` of `companyId`, else nil.
function StaffPlotGate.plotFor(self: StaffPlotGate, companyId: string, plotId: string?, token: number?): string?
	if plotId == nil or token == nil then
		return nil
	end
	local entry = self._synced[companyId]
	if entry == nil or entry.plotId ~= plotId or entry.token ~= token then
		return nil
	end
	return plotId
end

return StaffPlotGate
