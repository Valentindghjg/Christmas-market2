--!strict
-- Newcomer boost (CM2-STARTERBOOST Part B, docs/plans/CM2-STARTERBOOST.md Amendment 2): hidden
-- sale cash x2 (GameConfig.NewcomerBoost) while the player's profile has played less than
-- Seconds in loaded saves they own. Server only: no chip, toast, text, attribute or remote.
-- Headless: every engine call comes in through injected deps (main.server.lua wires Players and
-- task.spawn).
--
-- Only profiles created by this build carry `newcomerSeconds` (SaveSlotService sets 0 at
-- creation); every other profile is never a newcomer. Play time counts in server ticks while the
-- player is the owner of a healthy loaded active save (no offline time). The count goes to the
-- profile every FlushEverySeconds, at the end and on leave; the flush only ever raises it, so a
-- crash loses at most one interval (that many extra seconds of x2, never fewer). The x2 flag is
-- runtime on the company (CompanyStateService:setNewcomer) and multiplies every other multiplier.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local Config = GameConfig.NewcomerBoost

local NewcomerBoostService = {}
NewcomerBoostService.__index = NewcomerBoostService

-- deps: saveSlots, companies, userIds() (real players only), defer(fn) (task.spawn).
function NewcomerBoostService.new(deps)
	local self = setmetatable({}, NewcomerBoostService)
	self._saveSlots = deps.saveSlots
	self._companies = deps.companies
	self._userIds = deps.userIds
	self._defer = deps.defer
	-- Counted seconds per user, read lazily from the profile; false = not a newcomer.
	self._seconds = {} :: { [number]: number | false }
	-- The save each user's x2 is switched on for.
	self._company = {} :: { [number]: string }
	return self
end

-- The user's counted seconds; nil when not a newcomer or the profile is not open yet (then
-- nothing is cached, so a later call reads it again).
function NewcomerBoostService:_counted(userId: number): number?
	local value = self._seconds[userId]
	if value == nil then
		local open, seconds = self._saveSlots:newcomerOf(userId)
		if not open then
			return nil
		end
		value = if seconds ~= nil then seconds else false
		self._seconds[userId] = value
	end
	return if value == false then nil else value :: number
end

-- The save whose sales get the x2 for this user, or nil.
function NewcomerBoostService:_eligibleCompany(userId: number): string?
	if not Config.Enabled then
		return nil
	end
	local counted = self:_counted(userId)
	if counted == nil or counted >= Config.Seconds then
		return nil
	end
	local companyId = self._saveSlots:activeCompanyId(userId)
	if companyId == nil or not self._companies:isAvailable(companyId) then
		return nil
	end
	if self._companies:memberRole(companyId, userId) ~= "Owner" then
		return nil
	end
	return companyId
end

-- Switches the x2 to the eligible save (and off on the previous one).
function NewcomerBoostService:refresh(userId: number)
	local target = self:_eligibleCompany(userId)
	local old = self._company[userId]
	if old ~= nil and old ~= target then
		self._companies:setNewcomer(old, false)
	end
	if target ~= nil then
		self._companies:setNewcomer(target, true)
	end
	self._company[userId] = target
end

function NewcomerBoostService:_flush(userId: number, seconds: number)
	self._defer(function()
		self._saveSlots:flushNewcomer(userId, seconds)
	end)
end

-- Counts `seconds` of play for every eligible player, flushes on each FlushEverySeconds step and
-- at the end, then refreshes the flag (off on the tick that reaches Seconds). For `every`.
function NewcomerBoostService:tick(seconds: number): (boolean, number, number)
	local counted = 0
	for _, userId in ipairs(self._userIds()) do
		if self:_eligibleCompany(userId) ~= nil then
			local before = self._seconds[userId] :: number
			local after = math.min(Config.Seconds, before + seconds)
			self._seconds[userId] = after
			if after // Config.FlushEverySeconds > before // Config.FlushEverySeconds or after == Config.Seconds then
				self:_flush(userId, after)
			end
			counted += 1
		end
		self:refresh(userId)
	end
	return true, counted, 0
end

-- On leave (before SaveSlotService:leave drops the profile): the x2 off, the runtime cleared and
-- the count flushed (yields).
function NewcomerBoostService:forgetUser(userId: number)
	local value = self._seconds[userId]
	self:_reset(userId)
	if type(value) == "number" then
		self._saveSlots:flushNewcomer(userId, value)
	end
end

-- Flushes every counted user (BindToClose; yields).
function NewcomerBoostService:flushAll()
	local pending = {}
	for userId, value in pairs(self._seconds) do
		if type(value) == "number" then
			table.insert(pending, { userId = userId, seconds = value })
		end
	end
	for _, entry in ipairs(pending) do
		self._saveSlots:flushNewcomer(entry.userId, entry.seconds)
	end
end

-- Clears the user's runtime and x2 flag without a flush.
function NewcomerBoostService:_reset(userId: number)
	local company = self._company[userId]
	if company ~= nil then
		self._companies:setNewcomer(company, false)
	end
	self._seconds[userId] = nil
	self._company[userId] = nil
end

-- Studio test instrument only (StudioTestService newcomerSet): the runtime reset without a flush.
function NewcomerBoostService:resetForTest(userId: number)
	self:_reset(userId)
end

return NewcomerBoostService
