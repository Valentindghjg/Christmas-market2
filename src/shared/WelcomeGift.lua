--!strict
-- Welcome gift (CM2-ONB6, docs/plans/CM2-ONB6.md): pure window, guard and eligibility checks.
-- A player whose profile was first created inside the ad window gets one cosmetic decor once;
-- the profile field `welcomeGiftAt` (Unix seconds of the grant, nil = not granted) is the guard.
-- Times are integer server UTC Unix seconds, never os.date/os.time(table).
local GameConfig = require(script.Parent.GameConfig)

local Config = GameConfig.WelcomeGift

local WelcomeGift = {}

local function isFiniteInteger(value: unknown): boolean
	return type(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and value == math.floor(value)
end

-- True for a whole number in [StartUtc, EndUtc): start inclusive, end exclusive.
function WelcomeGift.inWindow(at: unknown): boolean
	if not isFiniteInteger(at) then
		return false
	end
	local value = at :: number
	return value >= Config.StartUtc and value < Config.EndUtc
end

-- True for nil (not granted) or a whole finite number >= 0.
function WelcomeGift.isGuard(value: unknown): boolean
	if value == nil then
		return true
	end
	return isFiniteInteger(value) and (value :: number) >= 0
end

-- `facts` holds createdAt, legacyState and welcomeGiftAt (a profile works). Returns (true, nil)
-- when eligible, else (false, "AlreadyGranted" | "NotEligible"). An override replaces createdAt
-- and skips the legacy rule (Studio test instrument only).
function WelcomeGift.isEligible(facts: any, firstJoinOverride: number?): (boolean, string?)
	if type(facts) ~= "table" then
		return false, "NotEligible"
	end
	if facts.welcomeGiftAt ~= nil then
		return false, "AlreadyGranted"
	end
	if firstJoinOverride ~= nil then
		if WelcomeGift.inWindow(firstJoinOverride) then
			return true, nil
		end
		return false, "NotEligible"
	end
	if facts.legacyState == "Done" then
		return false, "NotEligible"
	end
	if WelcomeGift.inWindow(facts.createdAt) then
		return true, nil
	end
	return false, "NotEligible"
end

return WelcomeGift
