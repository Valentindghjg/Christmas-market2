--!strict
-- Starter boost (CM2-STARTERBOOST, docs/plans/CM2-STARTERBOOST.md): Cash Rush
-- (GameConfig.StarterBoost.BoostSeconds) once per player, on an activation of a save they own.
-- Server-only: each save activation calls onActivated; there is no remote. Headless: every engine
-- call comes in through injected deps (main.server.lua wires Players, the Notify remote and
-- task.delay).
--
-- Grant order: kill switch -> cached profile guard (no DataStore call once granted) -> active,
-- available save -> owner role (a friend's save never uses up the guard) -> Cash Rush room under
-- BoostCapSeconds (before the guard, so the one-time boost is not wasted) -> the profile
-- UpdateAsync sets starterBoostAt (atomic once-per-player guard across saves and servers) -> the
-- save is still active -> the grant in the company critical section. A refused grant clears
-- exactly this guard; a failed revert only warns, so the boost is lost at most once and never
-- paid twice. The toast waits ToastGapSeconds when the welcome-gift toast went out just before.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))

local Config = GameConfig.StarterBoost

local StarterBoostService = {}
StarterBoostService.__index = StarterBoostService

-- deps: saveSlots, companies, clock() (os.time), notify(userId, key),
-- delay(seconds, fn) (task.delay).
function StarterBoostService.new(deps)
	local self = setmetatable({}, StarterBoostService)
	self._saveSlots = deps.saveSlots
	self._companies = deps.companies
	self._clock = deps.clock
	self._notify = deps.notify
	self._delay = deps.delay
	-- Users whose grant is in flight on this server.
	self._busy = {}
	return self
end

function StarterBoostService:_grant(userId: number, afterToast: boolean?): (boolean, string?)
	if not Config.Enabled then
		return false, "Disabled"
	end
	local open, grantedAt = self._saveSlots:starterBoostOf(userId)
	if not open then
		return false, "ProfileUnavailable"
	end
	if grantedAt ~= nil then
		return false, "AlreadyGranted"
	end
	local companyId = self._saveSlots:activeCompanyId(userId)
	if companyId == nil or not self._companies:isAvailable(companyId) then
		return false, "NoActiveSave"
	end
	if self._companies:memberRole(companyId, userId) ~= "Owner" then
		return false, "NotOwner"
	end
	local current = self._companies:boostSeconds(companyId)
	if current == nil then
		return false, "NoActiveSave"
	end
	if current + Config.BoostSeconds > ShopConfig.BoostCapSeconds then
		return false, "BoostFull"
	end
	local at, markError = self._saveSlots:markStarterBoost(userId, self._clock())
	if at == nil then
		return false, markError or "ProfileUnavailable"
	end
	local granted, result = false, "NoActiveSave"
	if self._saveSlots:activeCompanyId(userId) == companyId then
		granted, result =
			self._companies:grantReward(companyId, userId, "StarterBoost", 0, 0, { boostSeconds = Config.BoostSeconds })
	end
	if not granted then
		if not self._saveSlots:revertStarterBoost(userId, at) then
			warn(string.format("[ChristmasMarket2] starter boost lost for %d: %s", userId, tostring(result)))
		end
		return false, result
	end
	if afterToast then
		self._delay(Config.ToastGapSeconds, function()
			self._notify(userId, Config.NoticeKey)
		end)
	else
		self._notify(userId, Config.NoticeKey)
	end
	return true, nil
end

-- Grants the boost once. afterToast = the welcome-gift toast was just sent, so this toast waits.
-- Returns (true, nil) or (false, errorCode).
function StarterBoostService:tryGrant(userId: number, afterToast: boolean?): (boolean, string?)
	if self._busy[userId] then
		return false, "GrantBusy"
	end
	self._busy[userId] = true
	local called, granted, code = pcall(self._grant, self, userId, afterToast)
	self._busy[userId] = nil
	if not called then
		warn(string.format("[ChristmasMarket2] starter boost failed for %d: %s", userId, tostring(granted)))
		return false, "InternalError"
	end
	return granted, code
end

-- Save activation hook (main.server.lua): the result is ignored.
function StarterBoostService:onActivated(userId: number, afterToast: boolean?)
	self:tryGrant(userId, afterToast)
end

return StarterBoostService
