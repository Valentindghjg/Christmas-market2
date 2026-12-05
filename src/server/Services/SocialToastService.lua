--!strict
-- Server-wide purchase toast (CM2-SHOPAPPEAL-c, docs/plans/CM2-SHOPAPPEAL-c.md): MonetizationService calls
-- announce once per real grant; the buyer gets a celebration at once, every player a toast
-- "<DisplayName> got <item>!" at most once per gapSeconds per server (queued, capped, aged out). The
-- payload carries only the DisplayName (capped) and the product key: no UserId, price or spend. Nothing
-- here grants, saves or spends. Headless: every engine call comes in through injected deps (main.server.lua).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
local SocialToast = require(Shared:WaitForChild("SocialToast"))

local SocialToastService = {}
SocialToastService.__index = SocialToastService

type Entry = { name: string, productKey: string, at: number }

local function isFiniteNumber(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- deps: clock(): number, displayName(userId): string?, broadcast(payload), celebrate(userId, payload),
-- config? (default ShopConfig.SocialToast). Every dep call runs in pcall.
function SocialToastService.new(deps)
	local self = setmetatable({}, SocialToastService)
	self._deps = deps
	self._config = deps.config or ShopConfig.SocialToast
	self._queue = {} :: { Entry }
	self._lastSentAt = nil :: number?
	self._announced = 0
	self._celebrated = 0
	return self
end

-- Calls an injected dep in pcall. Returns (true, results...) or (false, error).
function SocialToastService:_dep(name: string, ...): (boolean, any)
	local fn = self._deps[name]
	if type(fn) ~= "function" then
		return false, "MissingDep:" .. name
	end
	return pcall(fn, ...)
end

function SocialToastService:_now(): number
	local ok, value = self:_dep("clock")
	if ok and isFiniteNumber(value) then
		return value
	end
	return 0
end

-- One real grant: celebrates the buyer and queues the server toast. Returns "Queued", "NotToasted",
-- "NoName" or "QueueFull".
function SocialToastService:announce(userId: number, product): string
	if not SocialToast.toastable(product) then
		return "NotToasted"
	end
	local ok, name = self:_dep("displayName", userId)
	if not ok or type(name) ~= "string" or name == "" then
		return "NoName"
	end
	name = string.sub(name, 1, self._config.nameMaxBytes)
	local celebrated, err = self:_dep("celebrate", userId, { kind = "Celebrate", productKey = product.key })
	if not celebrated then
		warn(string.format("[ChristmasMarket2] purchase celebration failed: %s", tostring(err)))
	end
	self._celebrated += 1
	if #self._queue >= self._config.queueMax then
		return "QueueFull"
	end
	table.insert(self._queue, { name = name, productKey = product.key, at = self:_now() })
	self:tick()
	return "Queued"
end

-- Drops aged entries and sends the next toast once the gap since the last one has passed (at most one).
function SocialToastService:tick()
	local config = self._config
	local now = self:_now()
	while #self._queue > 0 and now - self._queue[1].at > config.maxAgeSeconds do
		table.remove(self._queue, 1)
	end
	if #self._queue == 0 then
		return
	end
	if self._lastSentAt ~= nil and now - self._lastSentAt < config.gapSeconds then
		return
	end
	local entry = table.remove(self._queue, 1) :: Entry
	local ok, err = self:_dep("broadcast", { kind = "Toast", name = entry.name, productKey = entry.productKey })
	if not ok then
		warn(string.format("[ChristmasMarket2] purchase toast failed: %s", tostring(err)))
	end
	self._lastSentAt = now
	self._announced += 1
end

-- Studio test instruments only (StudioTestService); never called by gameplay code.

function SocialToastService:stateForTest(): { queued: number, announced: number, celebrated: number, lastSentAt: number? }
	return {
		queued = #self._queue,
		announced = self._announced,
		celebrated = self._celebrated,
		lastSentAt = self._lastSentAt,
	}
end

function SocialToastService:resetForTest()
	self._queue = {}
	self._lastSentAt = nil
	self._announced = 0
	self._celebrated = 0
end

return SocialToastService
