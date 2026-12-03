--!strict
-- Community boost (CM2-COMMBOOST, docs/plans/CM2-COMMBOOST.md): the validated, rate-limited
-- Community.Claim action and the Community* player attributes. Once per player profile, a member
-- of the owner's group gets Cash Rush (GameConfig.CommunityBoost.BoostSeconds) in the active
-- save. Headless: every engine call comes in through injected deps (main.server.lua wires
-- Players and GroupService:GetGroupsAsync, which sees a join made in the same session).
--
-- Claim order: validate -> rate limit -> in-flight guard -> group configured -> cached profile
-- guard -> active, available save -> Cash Rush room under BoostCapSeconds (before the guard, so
-- the one-time claim is not wasted) -> group membership (may yield) -> the profile UpdateAsync
-- sets communityBoostAt (atomic once-per-player guard across saves and servers) -> the save is
-- still active -> the grant in the company critical section. A refused grant clears exactly
-- this guard; a failed revert only warns, so the boost is lost at most once and never paid twice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CommunityBoost = require(Shared:WaitForChild("CommunityBoost"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Protocol = require(Shared:WaitForChild("Protocol"))
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))

local Config = GameConfig.CommunityBoost

local CommunityBoostService = {}
CommunityBoostService.__index = CommunityBoostService

-- deps: saveSlots, companies, clock() (os.time), groupsOf(userId) (may yield or error),
-- setAttribute(userId, name, value).
function CommunityBoostService.new(deps)
	local self = setmetatable({}, CommunityBoostService)
	self._saveSlots = deps.saveSlots
	self._companies = deps.companies
	self._clock = deps.clock
	self._groupsOf = deps.groupsOf
	self._setAttribute = deps.setAttribute
	self._limiter = Protocol.newRateLimiter(Config.ClaimLimit.limit, Config.ClaimLimit.window)
	-- Users whose claim is in flight on this server.
	self._busy = {}
	-- Studio test override { groupId, member }; nil uses GameConfig and the group check.
	self._override = nil
	return self
end

local function failure(code: string)
	return { ok = false, errorCode = code }
end

-- The effective group ID: the Studio override's, else GameConfig.DailyRewards.GroupId.
function CommunityBoostService:_groupId(): number
	local override = self._override
	if override ~= nil then
		return override.groupId
	end
	return GameConfig.DailyRewards.GroupId
end

function CommunityBoostService:_claim(userId: number)
	local groupId = self:_groupId()
	if groupId == 0 then
		return failure("Unavailable")
	end
	local open, claimedAt = self._saveSlots:communityBoostOf(userId)
	if not open then
		return failure("ProfileUnavailable")
	end
	if claimedAt ~= nil then
		return failure("AlreadyClaimed")
	end
	local companyId = self._saveSlots:activeCompanyId(userId)
	if companyId == nil or not self._companies:isAvailable(companyId) then
		return failure("NoSave")
	end
	local current = self._companies:boostSeconds(companyId)
	if current == nil then
		return failure("NoSave")
	end
	if current + Config.BoostSeconds > ShopConfig.BoostCapSeconds then
		return failure("BoostFull")
	end
	local override = self._override
	if override ~= nil then
		if not override.member then
			return failure("NotInGroup")
		end
	else
		local called, groups = pcall(self._groupsOf, userId)
		if not called then
			return failure("GroupCheckFailed")
		end
		if not CommunityBoost.inGroups(groups, groupId) then
			return failure("NotInGroup")
		end
	end
	local at, markError = self._saveSlots:markCommunityBoost(userId, self._clock())
	if at == nil then
		return failure(markError or "ProfileUnavailable")
	end
	local granted, result = false, "NoSave"
	if self._saveSlots:activeCompanyId(userId) == companyId then
		granted, result = self._companies:grantReward(
			companyId,
			userId,
			"CommunityBoost",
			0,
			0,
			{ boostSeconds = Config.BoostSeconds }
		)
	end
	if not granted then
		if not self._saveSlots:revertCommunityBoost(userId, at) then
			warn(string.format("[ChristmasMarket2] community boost lost for %d: %s", userId, tostring(result)))
		end
		return failure(result)
	end
	return { ok = true, revision = result.revision, data = { boostSeconds = result.boostSeconds } }
end

function CommunityBoostService:handle(userId: number, request)
	local valid, validationError = Protocol.validateRequest(request)
	if not valid then
		return failure(validationError :: string)
	end
	if request.action ~= Protocol.Actions.CommunityClaim then
		return failure("UnknownAction")
	end
	if not Protocol.allowRequest(self._limiter, userId, request.action, self._clock()) then
		return failure("RateLimited")
	end
	if self._busy[userId] then
		return failure("ClaimBusy")
	end
	self._busy[userId] = true
	local called, response = pcall(self._claim, self, userId)
	self._busy[userId] = nil
	if not called then
		warn(string.format("[ChristmasMarket2] community claim failed for %d: %s", userId, tostring(response)))
		response = failure("InternalError")
	end
	self:refresh(userId)
	return response
end

-- Sets CommunityGroupId (the effective group ID, 0 = hidden) and CommunityBoostClaimed for a user
-- with an open profile; does nothing otherwise.
function CommunityBoostService:refresh(userId: number)
	local open, claimedAt = self._saveSlots:communityBoostOf(userId)
	if not open then
		return
	end
	self._setAttribute(userId, "CommunityGroupId", self:_groupId())
	self._setAttribute(userId, "CommunityBoostClaimed", claimedAt ~= nil)
end

function CommunityBoostService:refreshAll(userIds: { number })
	for _, userId in ipairs(userIds) do
		self:refresh(userId)
	end
end

function CommunityBoostService:onPlayerJoined(userId: number)
	self:refresh(userId)
end

function CommunityBoostService:forgetUser(userId: number)
	Protocol.forgetUser(self._limiter, userId)
end

-- Studio test instrument only (StudioTestService): overrides the group ID and membership;
-- both nil clears the override.
function CommunityBoostService:setGroupForTest(groupId: number?, member: boolean?)
	if groupId == nil and member == nil then
		self._override = nil
		return
	end
	self._override = { groupId = groupId or GameConfig.DailyRewards.GroupId, member = member == true }
end

return CommunityBoostService
