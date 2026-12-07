--!strict
-- VIP Night server clock (CM2-EVENTVIP, docs/plans/CM2-EVENTVIP.md): calendar time from os.time()
-- plus a Studio test offset. Money reads multiplierNow (CompanyStateService); publish mirrors the
-- phase to ReplicatedStorage attributes for the banner. EventVipTarget is real server time
-- (comparable to workspace:GetServerTimeNow()), so the test offset is taken out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventVip = require(Shared:WaitForChild("EventVip"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local EventVipClock = {}

local offset = 0

function EventVipClock.now(): number
	return os.time() + offset
end

function EventVipClock.phaseNow(): EventVip.Phase
	return EventVip.phaseAt(EventVipClock.now())
end

function EventVipClock.multiplierNow(): number
	return EventVip.multiplierAt(EventVipClock.now())
end

function EventVipClock.activeNow(): boolean
	return EventVipClock.multiplierNow() > 1
end

-- Studio test instrument only: nil or a non-finite value resets the offset to 0.
function EventVipClock.setOffsetForTest(seconds: number?)
	if type(seconds) ~= "number" or seconds ~= seconds or seconds == math.huge or seconds == -math.huge then
		offset = 0
	else
		offset = seconds
	end
end

function EventVipClock.publish(target: Instance)
	local phase = EventVipClock.phaseNow()
	local config = GameConfig.EventVip
	local phaseValue: string? = nil
	local targetValue: number? = nil
	if phase.phase == "Announce" then
		phaseValue = "Announce"
		targetValue = config.StartsAt - offset
	elseif phase.phase == "Active" then
		phaseValue = "Active"
		targetValue = config.EndsAt - offset
	end
	if target:GetAttribute("EventVipPhase") ~= phaseValue then
		target:SetAttribute("EventVipPhase", phaseValue)
	end
	if target:GetAttribute("EventVipTarget") ~= targetValue then
		target:SetAttribute("EventVipTarget", targetValue)
	end
end

return EventVipClock
