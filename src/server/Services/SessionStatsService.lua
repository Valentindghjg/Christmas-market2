--!strict
-- This session's sales numbers per live save (CM2-SHOPAPPEAL-b, docs/plans/CM2-SHOPAPPEAL-b.md): the sale
-- cash since the server first saw the save, the sale cash of the last ShopValue.Config.windowSeconds and
-- the supplier wait of the orders placed since then. Read only: it polls a probe of the company service
-- and never writes a save, money or inventory. Runtime only, never saved. The shop cards show it
-- (ShopValue). Headless: clock, liveCompanyIds and probe are injected (main.server.lua).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ShopValue = require(Shared:WaitForChild("ShopValue"))

local SessionStatsService = {}
SessionStatsService.__index = SessionStatsService

type Sample = { at: number, amount: number }
type Record = {
	startedAt: number,
	lastRevenue: number,
	samples: { Sample },
	sessionCash: number,
	waitSeconds: number,
	seen: { [string]: boolean },
}

local function isCount(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value >= 0
end

-- deps: clock(), liveCompanyIds() -> { string }, probe(companyId) -> { revenue, waits }?
-- (CompanyStateService:valueProbe). Every dep call runs in pcall.
function SessionStatsService.new(deps)
	local self = setmetatable({}, SessionStatsService)
	self._deps = deps
	self._records = {} :: { [string]: Record }
	return self
end

function SessionStatsService:_now(): number
	local fn = self._deps.clock
	if type(fn) == "function" then
		local ok, value = pcall(fn)
		if ok and type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge then
			return value
		end
	end
	return 0
end

-- The probe of one save, or nil when it failed, returned nothing or holds an invalid revenue.
function SessionStatsService:_probe(companyId: string): { revenue: number, waits: { [string]: unknown } }?
	local fn = self._deps.probe
	if type(fn) ~= "function" then
		return nil
	end
	local ok, result = pcall(fn, companyId)
	if not ok or type(result) ~= "table" or not isCount(result.revenue) then
		return nil
	end
	local waits = if type(result.waits) == "table" then result.waits else {}
	return { revenue = result.revenue, waits = waits }
end

-- One poll over the live saves: new sale cash, new supplier orders, the window and the gone saves.
function SessionStatsService:poll()
	local listFn = self._deps.liveCompanyIds
	if type(listFn) ~= "function" then
		return
	end
	local ok, ids = pcall(listFn)
	if not ok or type(ids) ~= "table" then
		return
	end
	local now = self:_now()
	local live: { [string]: boolean } = {}
	for _, companyId in ipairs(ids) do
		if type(companyId) == "string" then
			live[companyId] = true
			local probe = self:_probe(companyId)
			if probe ~= nil then
				self:_update(companyId, probe, now)
			end
		end
	end
	for companyId in pairs(self._records) do
		if not live[companyId] then
			self._records[companyId] = nil
		end
	end
end

function SessionStatsService:_update(
	companyId: string,
	probe: { revenue: number, waits: { [string]: unknown } },
	now: number
)
	local record = self._records[companyId]
	if record == nil then
		-- First sight: the baseline; the orders already pending are not counted.
		local seen: { [string]: boolean } = {}
		for requestId in pairs(probe.waits) do
			if type(requestId) == "string" then
				seen[requestId] = true
			end
		end
		self._records[companyId] = {
			startedAt = now,
			lastRevenue = probe.revenue,
			samples = {},
			sessionCash = 0,
			waitSeconds = 0,
			seen = seen,
		}
		return
	end
	local delta = probe.revenue - record.lastRevenue
	if delta > 0 then
		record.sessionCash += delta
		table.insert(record.samples, { at = now, amount = delta })
	end
	-- A drop only rebases.
	record.lastRevenue = probe.revenue
	for requestId, wait in pairs(probe.waits) do
		if type(requestId) == "string" and not record.seen[requestId] then
			record.seen[requestId] = true
			if isCount(wait) then
				record.waitSeconds += wait :: number
			end
		end
	end
	for requestId in pairs(record.seen) do
		if probe.waits[requestId] == nil then
			record.seen[requestId] = nil
		end
	end
	local cutoff = now - ShopValue.Config.windowSeconds
	local kept: { Sample } = {}
	for _, sample in ipairs(record.samples) do
		if sample.at > cutoff then
			table.insert(kept, sample)
		end
	end
	record.samples = kept
end

-- The stats of a live save for ShopValue, or nil before its first poll.
function SessionStatsService:statsOf(companyId: string?): ShopValue.Stats?
	if type(companyId) ~= "string" then
		return nil
	end
	local record = self._records[companyId]
	if record == nil then
		return nil
	end
	local sessionSeconds = math.max(0, self:_now() - record.startedAt)
	local windowCash = 0
	for _, sample in ipairs(record.samples) do
		windowCash += sample.amount
	end
	return {
		sessionSeconds = sessionSeconds,
		windowSeconds = math.min(ShopValue.Config.windowSeconds, sessionSeconds),
		windowCash = windowCash,
		sessionCash = record.sessionCash,
		waitSeconds = record.waitSeconds,
	}
end

return SessionStatsService
