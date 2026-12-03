# CM2-LAYOUTCAM — Overhead camera in layout mode

`implementer-high`, lane 2: headless only; Studio in the lane-1-idle batch, else "Studio-Test ausstehend"; phone in RC10. All decided; on a gap the implementer stops.

## Goal
Layout mode swings the camera over the own lot (whole lot in view); a tap/click on a decoration or the Cocoa Machine starts its move ghost, which the player clicks or drags into place; leaving swings back.

## Source of truth
Backlog entry; `CM2-32-33a.md` + Amendments 1-2; DECISION_LOG "display trees are not movable"; R6.

## Implementer tier
Tier: M. Reason: client camera state machine and mouse/touch input; no save, money or remote.

## Skill checks
- input: tap = Touch < 0.3 s and < 12 px (existing); drags never pick; skip `processed` input and a focused TextBox.
- input: cancel is not release: every exit path restores camera and controls (C4 list, claim, failed move start).
- input: pointer points from `input.Position` + `camera:ScreenPointToRay` (inset-aware), mouse and touch alike.
- gui: corners between top inset and bar; bar layout unchanged.
- patterns: connections disconnected; a tween token drops stale `Completed`.
- luau/architecture: `--!strict`; pure `LayoutView` in `src/shared` without Roblox types; camera in `src/client`.
- localization: no new text.

## Rulings (record in DECISION_LOG)
- C1: tap/click on a Decor model selects it **and** starts the move ghost. Turn/Put away stay on the bar (after Place!/Cancel). Hook `select` stays select-only.
- C2: moves from layout mode use pointer mode: ghost starts on the entry's spot and follows the pointer only while the button/finger that began off-GUI is held. No hover follow. Crate placing keeps walk-follow.
- C3: camera straight down, screen up = lot back, FOV unchanged; tween 0.6 s Quad Out both ways.
- C4: instant restore for exit reasons `died`, `character`, `company`, `save`, `plot`; all others tween.

## Files
| File | Change |
|---|---|
| `src/shared/LayoutView.lua` | New: CONFIG, bounds, frame, project, step |
| `src/client/LayoutCamera.lua` | New: camera and controls owner |
| `src/client/LayoutMode.lua` | Change |
| `src/client/DecorPlaceMode.lua` | Change: pointer mode, Studio helpers |
| `tests/studio/Cases/LayoutView_Test.lua` | New |
| `tests/headless/run.luau` | New block after the CM2-32/33a block |
| `docs/DECISION_LOG.md`, `docs/TEST_PLAN.md` | C1-C4; one line after the 32/33a line |

Overlap: none with SHOPSCROLL, GOALPOP, SHOPART6/PCSETICONS files. `run.luau`, DECISION_LOG, TEST_PLAN: other hunks, keep both on rebase. No GameConfig, Localization or server change.

## Data and config
`LayoutView.CONFIG` (PROVISIONAL): `TweenSeconds = 0.6`, `TopInsetScale = 0.16`, `SideInsetScale = 0.10`, `MaxBottomScale = 0.5`, `Margin = 1.06`, `MinHeight = 30`, `MaxHeight = 400`. Lot size: `GameConfig.Placement` (`LotHalfWidth`, `LotHalfDepth`, `BackDepthPerLevel`), `Progression.LotExpansion.maxLevel`.

## Steps
1. **LayoutView.lua** (requires only GameConfig):
   - `bounds(level)`: non-finite → 0, floor, clamp `0..maxLevel`; `{minX=-LotHalfWidth, maxX=LotHalfWidth, minZ=-(LotHalfDepth+BackDepthPerLevel*level), maxZ=LotHalfDepth}`.
   - `type View = {width, height, fov, insetBottom}`; `top = TopInsetScale*H`, `side = SideInsetScale*W`, `bottom = clamp(insetBottom, 0, MaxBottomScale*H)`.
   - `frame(level, view) -> {centerX, centerZ, height}`: `tV = tan(rad(fov)/2)`, `tH = tV*W/H`, `F = H-top-bottom`, `G = W-2*side`, `hV = (maxZ-minZ)*H/(2*tV*F)`, `hH = (maxX-minX)*W/(2*tH*G)`, `height = clamp(max(hV,hH)*Margin, MinHeight, MaxHeight)`, `centerX = 0`, `centerZ = (minZ+maxZ)/2 + (H/2-(top+F/2))*height*tV/(H/2)`.
   - `project(frame, view, x, z) -> (px, py)`: `W/2 + (x-centerX)/(height*tH)*W/2`, `H/2 + (z-centerZ)/(height*tV)*H/2`.
   - `step(state, event) -> (state, {action})`; unlisted pairs return the same state and `{}`:

   | State | enter | exit | exitNow | tweenDone |
   |---|---|---|---|---|
   | Idle | Entering `save, lockControls, tweenIn` | | | |
   | Entering | | Leaving `cancelTween, tweenOut` | Idle `cancelTween, restore, unlockControls` | Overhead |
   | Overhead | | Leaving `tweenOut` | Idle `restore, unlockControls` | |
   | Leaving | Entering `cancelTween, tweenIn` | | Idle `cancelTween, restore, unlockControls` | Idle `restore, unlockControls` |
2. **LayoutCamera.lua**: `enter(plot)`, `exit(animate)` (`exit`/`exitNow`), `setBottomInset(px)` (store; when Overhead recompute goal and set `camera.CFrame`), `isActive()` (Entering or Overhead), `state()`, `controlsLocked()`, `cornersInView()` (four `bounds` corners at ground height through `WorldToViewportPoint`, all on screen and inside `ViewportSize`).
   - Goal: `f = frame(plot:GetAttribute("LotExpansionLevel") or 0, {ViewportSize, FieldOfView, bottomPx})`; `c = PrimaryPart.Position`, `gy = c.Y + PrimaryPart.Size.Y/2`, `facing = Stocking.facing(c.Z)`; `target = (c.X+f.centerX, gy, c.Z+facing*f.centerZ)`; `CFrame.lookAt(target + (0, f.height, 0), target, Vector3.new(0, 0, -facing))`.
   - Actions in order: `save` (CFrame, CameraType, CameraSubject); `lock/unlockControls` (PlayerModule `GetControls():Disable()/Enable()`, pcall as `PlotPicker.lua` `controls()`); `tweenIn/Out` (Scriptable, `token += 1`, TweenService to goal / saved CFrame; `Completed` with `PlaybackState.Completed` and same token → `tweenDone`); `cancelTween`; `restore` (CFrame, CameraType, subject if still under `workspace` else the character's Humanoid; clear saved).
3. **LayoutMode.lua**: `INSTANT = {died, character, company, save, plot}`.
   - `open`: `LayoutCamera.enter(plot)` after `buildBar`; in `onLayout` after placing the frame: `LayoutCamera.setBottomInset(m.height - (box.y + box.h - height))`.
   - `close(reason)`: after `releaseModal`, `if reason ~= "move" then LayoutCamera.exit(not INSTANT[reason]) end`.
   - `pick`: after `setSelection`, `if current.selected then move(current) end`.
   - `move`: `started = DecorPlaceMode.startMove(entry, request, refresh, onExit, true)`; `onExit` reopens for `moved|cancel|keyQ` as today, then `if mode == nil then LayoutCamera.exit(not INSTANT[reason]) end`. Not started: `open(placementId)`, then the same check (animate).
   - `toggle`: `mode` → `close("toggle")`; elseif `LayoutCamera.isActive()` → `UiKit.closeModals()`; elseif `tile.Visible` → `open(nil)`.
   - L guard: block only when `held ~= nil and held ~= MODAL_ID and not LayoutCamera.isActive()`.
   - Hook: `pick <id>` (tap path; `NotOpen` if closed), `ghost <x> <z>` (`setPointerSpot`; false → `{ok=false, errorCode="NoGhost"}`). Result adds `camera`, `cameraType` (Name), `zoom` (CFrame-to-Focus distance, 1 decimal), `moveOff`, `corners`, `ghost = DecorPlaceMode.ghostState()`.
4. **DecorPlaceMode.lua**: `Session` + `pointer`, `aim: Vector2?`, `dragInput: InputObject?`; `begin(..., pointer)` returns boolean (false on each early return); `startMove(entry, request, refresh, onExit, pointer: boolean?): boolean`.
   - Pointer: x/z start at `moving.x/z`; no `follow`; RenderStepped calls `followPointer`: no aim → return; `ScreenPointToRay(aim)`; `Direction.Y > -1e-3` → return; hit plane `y = groundY(plot)`; `x = snapGrid(hit.X-center.X)`, `z = snapGrid((hit.Z-center.Z)*plotFacing(plot))`.
   - Input (pointer only, same guards): Began `MouseButton1`/`Touch` → `dragInput`, `aim = input.Position` (XY); Changed: same object, or mouse drag with `MouseMovement` → `aim`; Ended same object → `dragInput = nil`.
   - `setPointerSpot(x, z): boolean` (pointer session not in flight: `aim = nil`, snapped x/z, `evaluate`, `render`); `ghostState()` → `{x, z, valid}` or `false`.

## Tests (headless)
| Case | Test | Asserts |
|---|---|---|
| LayoutView_Test | bounds per level | 0 → {-40,40,-27,27}; 2 → minZ -43; 99 → -75; -1, NaN → -27 |
| LayoutView_Test | corners at 1564x730 | fov 70, insetBottom 150, levels 0 and 6: corners in `[side,W-side] x [top,H-bottom]` |
| LayoutView_Test | corners at 666x374 | same, insetBottom 125 |
| LayoutView_Test | height clamps | insetBottom 1000 → finite ≤ 400; fov 170 → 30 |
| LayoutView_Test | enter | Idle row exact; Entering+enter → same, `{}` |
| LayoutView_Test | exit then restore | Overhead+exit, Leaving+tweenDone, Entering+tweenDone rows |
| LayoutView_Test | exitNow | Entering, Overhead, Leaving rows; Idle ignores exit, exitNow, tweenDone |
| LayoutView_Test | re-enter, balance | Leaving+enter row; enter,tweenDone,exit,tweenDone and enter,exitNow lock once, unlock once |
| run.luau | client > layout camera (CM2-LAYOUTCAM) | LayoutMode: `LayoutCamera.enter(`, `LayoutCamera.exit(`, `setBottomInset(`; LayoutCamera: `GetControls()`, `CameraType.Scriptable`, `LayoutView.step(`; DecorPlaceMode: `ScreenPointToRay(` |

## Playtest (Studio, via playtester)
Setup: 92c hold (32/33a Amendment 1); `layout settle`; note `zoom0`, Custom.
1. `layout toggle`, 0.8 s → `open`, Overhead, Scriptable, `moveOff`, `corners` true; at 1564x730 and 666x374 emulation.
2. `layout pick <A>` → `modal` DecorPlace, ghost on A's spot; `ghost` first of (-30,-20), (-30,0), (15,-20), (15,-5) with `valid` after 0.3 s; press `DecorPlaceUI/DecorPlaceBar/PlaceButton` → A's LotX/LotZ within 5 s, bar back, Overhead.
3. `layout pick <machine>`, CancelButton → bar, Overhead; `LayoutModeUI/LayoutBar/DoneButton`, 0.8 s → Idle, Custom, `|zoom-zoom0| ≤ 0.5`, `moveOff` false.
4. From Overhead each back to Idle/Custom/`moveOff` false: `layout toggle`; `layout settle`; `pick <A>` then `settle`; Humanoid Health 0 (after respawn).
5. Computer-use on the viewport (desktop, phone emulation): click/tap decor → ghost, drag follows, Place!; tree or netting machine starts nothing. Else BLOCKED → RC10.
6. `{ mode = "full", only = { "92c" } }` PASS.

## Acceptance
- `lune run tools/check.luau` PASS, `<baseline>+9`/`<baseline>+9` (baseline: `main` at start + other lanes on rebase).
- Backlog (a)-(f).

## Out of scope
HQ/tree/netting moving (32/33b); gamepad; overhead rotate/zoom/pan.
