--!strict
-- Pure math of the tree sliding through the netting machine (CM2-NETANIM, docs/plans/CM2-NETANIM.md);
-- used by the client's NettingFx. The constants are PROVISIONAL.
local NetSlide = {}

NetSlide.NET_AT = 0.5 -- the slide alpha from which the tree shows its net
NetSlide.CANCEL_GRACE = 0.15 -- seconds a released hold waits before the local copy is dropped
NetSlide.RESULT_TIMEOUT = 2 -- seconds after the trigger the copy waits for the server's netted tree

-- Share of the hold that has passed (1 when the hold has no length).
function NetSlide.holdAlpha(elapsed: number, holdSeconds: number): number
	if holdSeconds <= 0 then
		return 1
	end
	return math.clamp(elapsed / holdSeconds, 0, 1)
end

-- Share of the electric cycle that has passed; nil unless the server sent a start and a positive length.
function NetSlide.cycleAlpha(now: number, start: any, seconds: any): number?
	if type(now) ~= "number" or type(start) ~= "number" or type(seconds) ~= "number" or seconds <= 0 then
		return nil
	end
	return math.clamp((now - start) / seconds, 0, 1)
end

-- The server's business time (queue and CycleStart) from the server time and the business clock offset
-- the server publishes (a number, or anything else when absent).
function NetSlide.businessNow(serverNow: number, offset: any): number
	if type(offset) == "number" then
		return serverNow + offset
	end
	return serverNow
end

function NetSlide.isNetted(alpha: number): boolean
	return alpha >= NetSlide.NET_AT
end

-- The tree centre's distance from the mouth along the flow: the tree starts entirely before the mouth
-- and ends entirely past the exit.
function NetSlide.travel(alpha: number, treeLength: number, gap: number): number
	return -treeLength / 2 + alpha * (treeLength + gap)
end

return NetSlide
