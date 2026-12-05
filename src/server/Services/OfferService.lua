--!strict
-- Robux offers at the right moment (CM2-SHOPAPPEAL-a, docs/plans/CM2-SHOPAPPEAL-a.md): the server notes the
-- moments (not enough cash, a busy checkout, tired staff, the tutorial done), keeps each player's offer
-- budget (OfferBudget) and answers the validated Shop.OfferAsk and Shop.OfferAnswer requests. The server
-- picks the product among the ones MonetizationService would prompt; the client never names one. Nothing
-- here spends, grants or saves. Headless: every engine call comes in through injected deps (main.server.lua).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local OfferBudget = require(Shared:WaitForChild("OfferBudget"))
local Protocol = require(Shared:WaitForChild("Protocol"))
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))

local OfferService = {}
OfferService.__index = OfferService

local OFFER_BUCKET = "Offer"

local function isFiniteNumber(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- deps: clock(), monetization (offerable(userId, key)), activeCompanyId(userId), hqLevelOf(companyId),
-- playersOn(companyId), liveCompanyIds(), queueLength(companyId), tiredCount(companyId),
-- push(userId, trigger), log(userId, eventName, trigger, productKey?). Every dep call runs in pcall.
function OfferService.new(deps)
	local self = setmetatable({}, OfferService)
	self._deps = deps
	self._config = ShopConfig.Offer
	self._sessions = {} :: { [number]: OfferBudget.Session }
	self._limiter = Protocol.newRateLimiter(6, 10)
	return self
end

-- Calls an injected dep in pcall. Returns (true, results...) or (false, error).
function OfferService:_dep(name: string, ...): (boolean, any)
	local fn = self._deps[name]
	if type(fn) ~= "function" then
		return false, "MissingDep:" .. name
	end
	return pcall(fn, ...)
end

function OfferService:_now(): number
	local ok, value = self:_dep("clock")
	if ok and isFiniteNumber(value) then
		return value
	end
	return 0
end

function OfferService:_session(userId: number): OfferBudget.Session
	local session = self._sessions[userId]
	if session == nil then
		session = OfferBudget.new()
		self._sessions[userId] = session
	end
	return session
end

function OfferService:_offerable(userId: number, key: string): boolean
	local monetization = self._deps.monetization
	if monetization == nil then
		return false
	end
	local ok, result = pcall(monetization.offerable, monetization, userId, key)
	return ok and result == true
end

function OfferService:_log(userId: number, eventName: string, trigger: string, productKey: string?)
	local ok, err = self:_dep("log", userId, eventName, trigger, productKey)
	if not ok then
		warn(string.format("[ChristmasMarket2] offer analytics %s failed: %s", eventName, tostring(err)))
	end
end

-- A moment for one player: pushed to the client when the budget notes it (debounced, never while muted).
function OfferService:moment(userId: number, trigger: string)
	local session = self:_session(userId)
	if OfferBudget.note(session, trigger, self:_now(), self._config) then
		self:_dep("push", userId, trigger)
	end
end

-- A moment for every player on the save.
function OfferService:momentForCompany(companyId: string, trigger: string)
	local ok, userIds = self:_dep("playersOn", companyId)
	if not ok or type(userIds) ~= "table" then
		return
	end
	for _, userId in ipairs(userIds) do
		if type(userId) == "number" then
			self:moment(userId, trigger)
		end
	end
end

-- The polled moments (every pollSeconds): a busy checkout and tired staff on each live save.
function OfferService:tick()
	local ok, companyIds = self:_dep("liveCompanyIds")
	if not ok or type(companyIds) ~= "table" then
		return
	end
	for _, companyId in ipairs(companyIds) do
		local queueOk, queue = self:_dep("queueLength", companyId)
		if queueOk and type(queue) == "number" and queue >= self._config.busyQueue then
			self:momentForCompany(companyId, "Busy")
		end
		local tiredOk, tired = self:_dep("tiredCount", companyId)
		if tiredOk and type(tired) == "number" and tired > 0 then
			self:momentForCompany(companyId, "Tired")
		end
	end
end

function OfferService:notePurchase(userId: number)
	OfferBudget.notePurchase(self:_session(userId), self:_now())
end

function OfferService:forgetUser(userId: number)
	self._sessions[userId] = nil
	Protocol.forgetUser(self._limiter, userId)
end

function OfferService:_ask(userId: number, trigger: string)
	local ok, companyId = self:_dep("activeCompanyId", userId)
	if not ok or type(companyId) ~= "string" then
		return { ok = false, errorCode = "NoActiveSave" }
	end
	local now = self:_now()
	local session = self:_session(userId)
	local reason = OfferBudget.allow(session, trigger, now, self._config)
	if reason ~= nil then
		return { ok = false, errorCode = reason }
	end
	local hqOk, hqLevel = self:_dep("hqLevelOf", companyId)
	local level = if hqOk and type(hqLevel) == "number" then hqLevel else 1
	local key = OfferBudget.pick(trigger, ShopConfig.Products, function(candidate: string): boolean
		return self:_offerable(userId, candidate)
	end, level, session.rotationKey)
	if key == nil then
		session.pending[trigger] = nil
		return { ok = false, errorCode = "OfferNone" }
	end
	OfferBudget.markShown(session, trigger, key, now)
	self:_log(userId, "OfferShown", trigger, key)
	return { ok = true, data = { trigger = trigger, productKey = key } }
end

function OfferService:_answer(userId: number, trigger: string, answer: string)
	if answer == "NotNow" then
		OfferBudget.mute(self:_session(userId), trigger)
		self:_log(userId, "OfferMuted", trigger, nil)
	else
		self:_log(userId, "OfferTapped", trigger, nil)
	end
	return { ok = true }
end

-- Untrusted Shop.OfferAsk and Shop.OfferAnswer requests: validated, rate-limited, then answered.
function OfferService:handle(userId: number, request)
	local valid, validationError = Protocol.validateShopRequest(request)
	if not valid then
		return { ok = false, errorCode = validationError }
	end
	if not Protocol.allowRequest(self._limiter, userId, OFFER_BUCKET, self:_now()) then
		return { ok = false, errorCode = "RateLimited" }
	end
	local payload = request.payload
	if request.action == Protocol.ShopActions.OfferAsk then
		return self:_ask(userId, payload.trigger)
	elseif request.action == Protocol.ShopActions.OfferAnswer then
		return self:_answer(userId, payload.trigger, payload.answer)
	end
	return { ok = false, errorCode = "UnknownAction" }
end

-- Studio test instruments only (StudioTestService); never called by gameplay code.

-- A copy of the user's offer session, or nil.
function OfferService:sessionForTest(userId: number): OfferBudget.Session?
	local session = self._sessions[userId]
	if session == nil then
		return nil
	end
	return {
		lastShownAt = session.lastShownAt,
		lastPurchaseAt = session.lastPurchaseAt,
		muted = table.clone(session.muted),
		pending = table.clone(session.pending),
		once = table.clone(session.once),
		rotationKey = session.rotationKey,
	}
end

-- Gives the user a fresh offer session.
function OfferService:resetForTest(userId: number)
	self._sessions[userId] = OfferBudget.new()
end

return OfferService
