--!strict
-- CM2-DECORPLACE (docs/plans/CM2-DECORPLACE.md): pure pointer maths for the place modes (trees
-- and decor) and the confirm guard that keeps one click from both opening and confirming a mode.
-- Client preview only; the server checks every spot again.
local GameConfig = require(script.Parent.GameConfig)

local PlacePointer = {}

local POINTER = GameConfig.Placement.Pointer

export type Source = "button" | "click" | "key" | "hook"

-- The value on the nearest grid step.
function PlacePointer.snap(value: number, grid: number): number
	return math.floor(value / grid + 0.5) * grid
end

-- The snapped lot frame spot (x, z) of a world point on the lot whose centre is `center`.
function PlacePointer.lotSpot(center: Vector3, facing: number, hit: Vector3, grid: number): (number, number)
	return PlacePointer.snap(hit.X - center.X, grid), PlacePointer.snap((hit.Z - center.Z) * facing, grid)
end

-- Where the ray meets the horizontal plane at height y; nil when it does not point down.
function PlacePointer.planeHit(origin: Vector3, direction: Vector3, y: number): Vector3?
	if direction.Y > -1e-3 then
		return nil
	end
	return origin + direction * ((y - origin.Y) / direction.Y)
end

-- True when a touch was short and still enough to count as a tap.
function PlacePointer.isTap(heldSeconds: number, movedPixels: number): boolean
	return heldSeconds < POINTER.TapSeconds and movedPixels < POINTER.TapPixels
end

-- Amendment 1: true once the mouse has moved HoldPixels from where a spot was set.
function PlacePointer.mouseMoved(heldAt: Vector2, now: Vector2): boolean
	return (now - heldAt).Magnitude >= POINTER.HoldPixels
end

-- Amendment 2: true when `point` lies in the rect at `position` with `size`; the left and top
-- edges count as inside, the right and bottom edges as outside.
function PlacePointer.insideRect(point: Vector2, position: Vector2, size: Vector2): boolean
	return point.X >= position.X
		and point.X < position.X + size.X
		and point.Y >= position.Y
		and point.Y < position.Y + size.Y
end

-- CM2-DECORPLACE-BARPATH: whether a mouse hover moves the ghost from its spot (`heldValid`) to
-- the hovered spot (`spotValid`): a red hover never replaces a held green spot (the path to the
-- Place! button crosses the red keep-clear strip); a click or tap still moves to any spot.
function PlacePointer.hoverMoves(heldValid: boolean, spotValid: boolean): boolean
	return spotValid or not heldValid
end

-- True once the mode has been open for ArmSeconds.
function PlacePointer.armed(startedAt: number, now: number): boolean
	return now - startedAt >= POINTER.ArmSeconds
end

-- Whether a confirm from `source` may place. Every source needs the arm window; an on-screen
-- button also needs its own press, begun after the mode opened.
function PlacePointer.confirmAllowed(source: Source, startedAt: number, now: number, pressBeganAt: number?): boolean
	if not PlacePointer.armed(startedAt, now) then
		return false
	end
	if source == "button" then
		return pressBeganAt ~= nil and pressBeganAt >= startedAt
	end
	return true
end

-- CM2-HOTFIX1-A: whether a mouse click places in a move mode. Both buttons need the arm window;
-- the right button also has to be a tap (a right-drag turns the camera and never places).
function PlacePointer.mouseConfirm(
	button: "left" | "right",
	startedAt: number,
	now: number,
	heldSeconds: number,
	movedPixels: number
): boolean
	return PlacePointer.armed(startedAt, now) and (button == "left" or PlacePointer.isTap(heldSeconds, movedPixels))
end

return PlacePointer
