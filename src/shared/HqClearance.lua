--!strict
-- CM2-HOTFIX2 Amendment 1 (docs/plans/CM2-HOTFIX2.md): when the HQ is rebuilt or moved, a solid
-- part must not appear around a player (depenetration flings him out of the world). `blocks`
-- tells whether a player box (HALF_WIDTH wide each side, HEIGHT tall, stepping up MAX_STEP) at
-- feet `l` (in the part's object space) overlaps a part of size `s`. Pure; no requires.
local HqClearance = {}

HqClearance.HALF_WIDTH = 1.0 -- half the player box width (studs)
HqClearance.HEIGHT = 5.0 -- player box height above the feet (studs)
HqClearance.MAX_STEP = 1.0 -- a part top at most this far above the feet is a step, not a block
HqClearance.EXIT_OUT = 4.0 -- studs out of the HQ front from the entrance to the exit point
HqClearance.EXIT_RISE = 3.0 -- exit point height above the lot top (studs)
HqClearance.RESTORE_SECONDS = 0.5 -- the new HQ's solids stay non-colliding this long

function HqClearance.blocks(lx: number, ly: number, lz: number, sx: number, sy: number, sz: number): boolean
	return math.abs(lx) < sx / 2 + HqClearance.HALF_WIDTH
		and math.abs(lz) < sz / 2 + HqClearance.HALF_WIDTH
		and sy / 2 - ly > HqClearance.MAX_STEP
		and -sy / 2 - ly < HqClearance.HEIGHT
end

return HqClearance
