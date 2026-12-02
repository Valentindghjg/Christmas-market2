--!strict
-- Welcome gift (CM2-ONB6, docs/plans/CM2-ONB6.md): one cosmetic decor (GameConfig.WelcomeGift)
-- for players whose profile was first created inside the ad window. Server-only: each save
-- activation calls onActivated; there is no remote. Headless: every engine call comes in through
-- injected deps (main.server.lua wires Players and the Notify remote).
--
-- Grant order: cached-profile eligibility (no DataStore call for ineligible players) -> active,
-- available save -> the profile UpdateAsync sets welcomeGiftAt (atomic once-per-player guard
-- across saves and servers) -> the save is still active -> the grant in the company critical
-- section. A refused grant clears exactly this guard; a failed revert only warns, so the gift is
-- lost at most once and never paid twice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local WelcomeGift = require(Shared:WaitForChild("WelcomeGift"))

local Config = GameConfig.WelcomeGift

local WelcomeGiftService = {}
WelcomeGiftService.__index = WelcomeGiftService

-- deps: saveSlots, companies, clock() (real time), notify(userId, key).
function WelcomeGiftService.new(deps)
	local self = setmetatable({}, WelcomeGiftService)
	self._saveSlots = deps.saveSlots
	self._companies = deps.companies
	self._clock = deps.clock
	self._notify = deps.notify
	-- Users whose grant is in flight on this server.
	self._busy = {}
	-- Studio test override of the first-join time only.
	self._firstJoinOverride = nil
	return self
end

function WelcomeGiftService:_grant(userId: number): (boolean, string?)
	local open, facts = self._saveSlots:welcomeGiftOf(userId)
	if not open then
		return false, "ProfileUnavailable"
	end
	local override = self._firstJoinOverride
	local eligible, eligibleError = WelcomeGift.isEligible(facts, override)
	if not eligible then
		return false, eligibleError
	end
	local companyId = self._saveSlots:activeCompanyId(userId)
	if companyId == nil or not self._companies:isAvailable(companyId) then
		return false, "NoActiveSave"
	end
	local at, markError = self._saveSlots:markWelcomeGift(userId, self._clock(), override)
	if at == nil then
		return false, markError or "ProfileUnavailable"
	end
	local granted, result = false, "CompanyUnavailable"
	if self._saveSlots:activeCompanyId(userId) == companyId then
		granted, result =
			self._companies:grantReward(companyId, userId, "WelcomeGift", 0, 0, { decorId = Config.DecorId })
	end
	if not granted then
		if not self._saveSlots:revertWelcomeGift(userId, at) then
			warn(string.format("[ChristmasMarket2] welcome gift lost for %d: %s", userId, tostring(result)))
		end
		return false, result
	end
	self._notify(userId, Config.NoticeKey)
	return true, nil
end

-- Grants the gift once when eligible. Returns (true, nil) or (false, errorCode).
function WelcomeGiftService:tryGrant(userId: number): (boolean, string?)
	if self._busy[userId] then
		return false, "GiftBusy"
	end
	self._busy[userId] = true
	local called, granted, code = pcall(self._grant, self, userId)
	self._busy[userId] = nil
	if not called then
		warn(string.format("[ChristmasMarket2] welcome gift failed for %d: %s", userId, tostring(granted)))
		return false, "InternalError"
	end
	return granted, code
end

-- Save activation hook (main.server.lua): the result is ignored.
function WelcomeGiftService:onActivated(userId: number)
	self:tryGrant(userId)
end

-- Studio test instrument only (StudioTestService): overrides the first-join time; nil clears it.
function WelcomeGiftService:setFirstJoinForTest(at: number?)
	self._firstJoinOverride = at
end

return WelcomeGiftService
