# CM2-DECORPLACE — Decor placement works like tree placement

Written by `planner-high`; implemented by `implementer-opus`; pipeline `cm2-task`. Everything below is decided; if something is missing, the implementer stops and reports.

**Freeze:** RC10 code freeze Sun 2026-12-06 ~12:00 CET. Work on `wip/CM2-DECORPLACE`; merge to `main` only when green before the freeze, else it ships after the ad from the wip branch.

## Goal
Placing decor from the crate, and moving it in layout mode, works like placing a tree: the model ghost follows the mouse or a tap on the lot, snaps to the grid, turns with R/Turn, shows green or red with the reason; a click or Place! confirms, Q/Cancel cancels.

## Source of truth
Backlog entry CM2-DECORPLACE (owner 2026-12-05 ~01:35); Studio reproduction 2026-12-05 (@ 62ef4a8); tree flow CM2-G14; plans CM2-DECO3, CM2-32/33a, CM2-LAYOUTCAM (`docs/archive/plans/`).

## Root causes (reproduction items)
| # | Symptom | Cause |
|---|---|---|
| 1 | Ghost floats 4 studs ahead of the character; click on the lot does nothing | CM2-DECO3 design: crate sessions run `follow()` (look vector + `GhostDistance`) each frame; no `MouseButton1` handler; only layout moves aim, by held drag. |
| 2 | One crate Place click placed a bench within ~1 s | The bar's Place! confirms on any `Activated`, with no check that the press began on that button after the mode opened and no arm window. The crate button starts the mode inside its own `Activated`; a second click event under the same cursor (tool double click, or the new button activated by the same press) confirms. Unproven: the fix blocks both paths and adds a trace and a counter. |
| 3 | Place! looks disabled but `Active` stays true | `render` calls only `UiKit.setEnabled`, which sets `KitDisabled` and the fill, never `Active`. |

## Implementer tier
Tier: L. Reason: input race with an unproven cause (item 2) plus a shared refactor of the tree path that must not regress.

## Skill checks
- roblox-input: filter `gameProcessedEvent` on every world click/tap; a touch or click on an on-screen button fires only when the press began on that button (item 2 fix).
- roblox-input: choose hover vs tap from `UserInputService.PreferredInput` read at use time (as StockingMode does), never a cached `TouchEnabled`.
- roblox-input: ignore input while a TextBox is focused; Q/R/Enter on unprocessed keyboard input only.
- roblox-gui: a disabled button must not be interactable (`Active = false`) as well as look disabled; the bar frame stays `Active = true` so clicks on it never reach the world.
- roblox-gui: per-session cleanup: every new connection goes into `current.connections`; repeat open/cancel 3x without leaks (playtest 1).
- roblox-localization (policy 10): new player text only through the two new keys below, en and de.
- Security: the server stays the authority (`Decor.Place`, `Decor.Move`, `DecorPlacement.check`); client preview and input only.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/PlacePointer.lua` | New | Pure pointer maths and confirm guard (headless-testable). |
| `src/client/PlaceGhost.lua` | New | Shared client helper (rays, lot hit, model ghost); trees, decor, later PLACEGHOST. |
| `src/client/DecorPlaceMode.lua` | Change | Tree-like flow, confirm guard, `Active`, Studio action `decorplace`. |
| `src/client/StockingMode.client.lua` | Change | Uses `PlaceGhost.lotHit`, `PlacePointer.lotSpot`, `PlacePointer.isTap`; behaviour identical. |
| `src/shared/GameConfig.lua` | Change | `Placement.Pointer` block. |
| `src/shared/Localization.lua` | Change | 2 keys (en, de). |
| `tests/studio/Cases/PlacePointer_Test.lua` | New | 6 tests. |
| `tests/headless/run.luau` | Change | Needle move (LAYOUTCAM) and 1 new client test. |
| `docs/TEST_PLAN.md` | Change | One bullet in §3b for the `decorplace` hook. |

Not touched: `LayoutMode.lua`, `DecorCratePanel.lua`, `DecorBadge.lua`, server, runner steps.

## Data and config
- `GameConfig.Placement.Pointer = { TapSeconds = 0.3, TapPixels = 12, ArmSeconds = 0.3 }` (tap values = StockingMode's today; ArmSeconds PROVISIONAL).
- `DecorPlacement.GhostDistance` stays (first spot of a crate session only).
- Localization en: `decorGoodSpotClick = "Good spot! Click to place."`, `decorGoodSpotTap = "Good spot! Tap Place!"`; de: `decorGoodSpotClick = "Guter Platz! Klicken zum Hinstellen."`, `decorGoodSpotTap = "Guter Platz! Tippe auf Hinstellen!"`. `decorGoodSpot` stays (other users may read it).
- No save, schema or remote change.

## Steps
1. **`src/shared/PlacePointer.lua`** (`--!strict`, requires `GameConfig` only). `local POINTER = GameConfig.Placement.Pointer`.
   - `PlacePointer.snap(value: number, grid: number): number` = `math.floor(value / grid + 0.5) * grid`.
   - `PlacePointer.lotSpot(center: Vector3, facing: number, hit: Vector3, grid: number): (number, number)` → `snap(hit.X - center.X, grid), snap((hit.Z - center.Z) * facing, grid)`.
   - `PlacePointer.planeHit(origin: Vector3, direction: Vector3, y: number): Vector3?` → nil when `direction.Y > -1e-3`, else `origin + direction * ((y - origin.Y) / direction.Y)`.
   - `PlacePointer.isTap(heldSeconds: number, movedPixels: number): boolean` → `heldSeconds < POINTER.TapSeconds and movedPixels < POINTER.TapPixels`.
   - `PlacePointer.armed(startedAt: number, now: number): boolean` → `now - startedAt >= POINTER.ArmSeconds`.
   - `export type Source = "button" | "click" | "key" | "hook"`; `PlacePointer.confirmAllowed(source: Source, startedAt: number, now: number, pressBeganAt: number?): boolean` → false when not `armed`; for `"button"` additionally requires `pressBeganAt ~= nil and pressBeganAt >= startedAt`; else true.
2. **`src/client/PlaceGhost.lua`** (`--!strict`, ModuleScript in `src/client`).
   - `PlaceGhost.groundY(plot: Model): number` (PrimaryPart top).
   - `PlaceGhost.lotHit(plot: Model, ray: Ray, plane: boolean): Vector3?` — StockingMode's `raycastLot` body moved unchanged; when it misses and `plane` is true, returns `PlacePointer.planeHit(ray.Origin, ray.Direction.Unit, groundY(plot))`.
   - `PlaceGhost.mouseRay(): Ray?` — `ViewportPointToRay` of `GetMouseLocation()`; nil without a camera.
   - `PlaceGhost.screenRay(x: number, y: number): Ray?` — `camera:ScreenPointToRay(x, y)` (input positions).
   - `PlaceGhost.modelGhost(template: Model, parent: Instance, name: string, transparency: number?): Model` — `DecorPlaceMode.buildGhost`'s clone loop moved (default transparency 0.5); sets `Name`, parents, returns.
3. **StockingMode** (no behaviour change): require `PlaceGhost` (`script.Parent:WaitForChild("PlaceGhost")`) and `PlacePointer` (Shared); delete locals `raycastLot`, `snapHalf`, `TAP_SECONDS`, `TAP_PIXELS` (local `groundY` stays); the two calls become `PlaceGhost.lotHit(plot, ray, false)`; `toLotFrame` returns `{x, z}` from `PlacePointer.lotSpot(plotCenter(plot), plotFacing(plot), hit, 0.5)`; the tap test in InputEnded becomes `if not PlacePointer.isTap(os.clock() - began.at, moved) then return end`.
4. **DecorPlaceMode session** — new fields: `startedAt: number`, `placePressAt: number?`, `overBar: boolean`. Module locals: `lastConfirm: string = ""`, `ignoredConfirms = 0` (survive exit, read by the hook). `snapGrid` and `groundY` call `PlacePointer.snap(v, CONFIG.Grid)` and `PlaceGhost.groundY`. `buildGhost` keeps the footprint plate; its model part becomes `PlaceGhost.modelGhost(template, folder, "DecorGhost", GHOST_TRANSPARENCY)`.
5. **Start spot:** moving → `moving.x/z/yaw` for every move session (drop the `pointer and` condition); crate → one `follow(current)` call in `begin` (as now), never again per frame. `startedAt = os.clock()`.
6. **`aimAt(current, ray: Ray?)`** (local): nil ray → return; `hit = PlaceGhost.lotHit(current.plot, ray, true)`; nil → return; `x, z = PlacePointer.lotSpot(plotCenter, plotFacing, hit, CONFIG.Grid)`; when changed set `current.result = nil`.
7. **`confirm(source: PlacePointer.Source)`** (local, replaces direct `place()` calls): if no session or `inFlight` → return; if `not PlacePointer.confirmAllowed(source, current.startedAt, os.clock(), current.placePressAt)` → `ignoredConfirms += 1`, `trace("confirm ignored " .. source)`, return; `current.placePressAt = nil`; `lastConfirm = source`; `trace("confirm " .. source)`; `place()`.
8. **Inputs in `begin`** (all via `track`; each returns when `session ~= current`, `processed` or a TextBox is focused, except that InputEnded always clears `dragInput`):
   - Keyboard (existing): R → `turn`, Return/KeypadEnter → `confirm("key")`, Q → `exit("keyQ")`.
   - `MouseButton1` InputBegan: `aimAt(current, PlaceGhost.mouseRay())`, `evaluate`, `render`, then `confirm("click")`. An invalid spot places nothing; `place()` already re-checks and renders the red reason.
   - Touch InputBegan: `touchStarts[input] = {at = os.clock(), position = input.Position}`; if `current.pointer` and `dragInput == nil` → start the existing drag (`dragInput`, `aim`).
   - InputChanged: only `input == current.dragInput` (touch drag; the MouseMovement branch is removed).
   - InputEnded: for Touch take `touchStarts[input]`, if `not processed` and `PlacePointer.isTap(os.clock() - at, (input.Position - position).Magnitude)` → `aimAt(current, PlaceGhost.screenRay(input.Position.X, input.Position.Y))`, `evaluate`, `render`. A tap never confirms (as trees).
   - RenderStepped (keeps the `PreviewSeconds` refresh): if `dragInput` and `aim` → `followPointer` (now `aimAt(current, PlaceGhost.screenRay(aim.X, aim.Y))`); elseif `UserInputService.PreferredInput ~= Enum.PreferredInput.Touch and not current.overBar` → `aimAt(current, PlaceGhost.mouseRay())`. `follow` is no longer called here.
   - Bar frame `MouseEnter`/`MouseLeave` set `overBar` (tracked), so hovering the bar leaves the ghost.
9. **Bar Place!:** `PlaceButton.InputBegan` (tracked): MouseButton1 or Touch → `current.placePressAt = os.clock()`. Action: `PlaceButton = function(input: any?) confirm(if typeof(input) == "InputObject" then "button" else "hook") end`.
10. **render:** after `UiKit.setEnabled(...)` set `buttons.PlaceButton.Active = current.valid and not current.inFlight`; `UiKit.setStatusError(current.reason, (not current.valid) or current.result ~= nil)`. `reasonText` for a valid spot: `decorGoodSpotTap` when `PreferredInput == Touch`, else `decorGoodSpotClick`.
11. **`setPointerSpot`:** drop the `not current.pointer` guard (every session aims now). `ghostState` adds `yaw`.
12. **Studio action** at module load: `UiKit.setStudioAction("decorplace", function(arg) ... end)` with args: `"state"`; `"key R"`, `"key Return"`, `"key Q"` (same calls as the keyboard handler; Return goes through `confirm("key")`); `"aim <vx> <vy>"` (`aimAt` with `camera:ViewportPointToRay(vx, vy)`, then evaluate and render); `"spot <x> <z>"` (`setPointerSpot`); `"place"` (`confirm("hook")`). Returns `{ok = true, open, itemId, moving, x, z, yaw, valid, reason = reason.Text, placeActive, placeDisabled (KitDisabled), ghostModel = art ~= nil, lastConfirm, ignored}` (false when closed); unknown arg `BadArgument`, no session for key/aim/spot/place `NotOpen` (`ok = false`).
13. Update the module header comment to the new flow; `docs/TEST_PLAN.md` §3b: one bullet for the `decorplace` hook.

## CM2-PLACEGHOST split
- DECORPLACE builds `PlacePointer` and `PlaceGhost` (`groundY`, `lotHit`, `mouseRay`, `screenRay`, `modelGhost`) and switches StockingMode to `lotHit`/`lotSpot`/`isTap` only. Decor already shows its own model as the ghost (the ArtLibrary clone over a tinted footprint plate); that stays, via `modelGhost`.
- PLACEGHOST (depends on DECORPLACE) builds: tree template lookup per species and size, per-size scale, a pool of model ghosts for rows replacing the `newGhost`/`showGhost` cylinders, the tree's valid/invalid tint. It calls `PlaceGhost.modelGhost` and may add functions to `PlaceGhost.lua`, never change the five signatures above. If PLACEGHOST must run first, it creates `PlaceGhost.lua` with exactly the `modelGhost` signature above and DECORPLACE adds the rest.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `PlacePointer_Test.lua` | lot spot snaps and follows facing | center (100,0,50), hit (103.26,0,47.9), facing -1, grid 0.5 → 3.5, 2; facing 1 → 3.5, -2 |
| same | plane hit | origin (0,20,0) dir (0,-1,1) y 5 → (0,5,15); dir (1,0,0) → nil; dir Y +0.5 → nil |
| same | tap rule | (0.1, 5) true; (0.3, 0) false; (0.1, 12) false |
| same | arm window | armed(10, 10.29) false; armed(10, 10.31) true |
| same | button needs its own press | startedAt 10, now 11: pressBeganAt nil false, 9.9 false, 10.5 true; now 10.1 with 10.05 false |
| same | click, key and hook only need the arm | startedAt 10: now 10.1 false for all three; now 10.5 true with pressBeganAt nil |
| `tests/headless/run.luau` | client > decor placement like trees (CM2-DECORPLACE) | DecorPlaceMode has `PlaceGhost.lotHit(`, `PlacePointer.confirmAllowed(`, `Enum.UserInputType.MouseButton1`, `PlaceButton.Active =`, `setStudioAction("decorplace"`, `PlaceGhost.modelGhost(`; StockingMode has `PlaceGhost.lotHit(` and `PlacePointer.isTap(`, lacks `local function raycastLot` |

Change in the LAYOUTCAM test: the needle `ScreenPointToRay(` moves from `DecorPlaceMode.lua` to `src/client/PlaceGhost.lua`.

## Playtest (Studio, via playtester)
Clicks and mouse moves via `user_mouse_input`; keys via `Players.LocalPlayer.StudioUiHook:Invoke("decorplace", "key R")` etc.; server setup via StudioTestHook `decorGate {open = true}` and `decorCrate {itemId = "MarketSnowyBench", count = 3}` and `{itemId = "AdventReindeerSleigh", count = 1}`. Desktop 1564x730 unless noted; a screenshot per step.
1. Auto-place (item 2): open the crate (Decorate tile click), click Snowy Bench's Place, wait 3 s, `decorplace state` → `open` true, crate count 3, no new `Decor_*` model. Cancel; repeat 3x, the third time double-click the crate Place button. Expected: never a placement; record `ignored` and `lastConfirm` (`ignored > 0` = guard worked).
2. Pointer: move the mouse to 3 different lot points → `x`/`z` change each time, multiples of 0.5, `ghostModel` true, the half-transparent bench stands under the cursor.
3. `key R` twice → `yaw` 90; the Turn button once → 135.
4. Move to a green spot (`valid` true, reason "Good spot! Click to place."), left-click the ground → bar closes (`[DECOR] confirm click`, `exit placed`), crate 2, `Decor_*` with `LotX`/`LotZ` equal to the last state `x`/`z` and `Yaw` 135.
5. Reopen; `decorplace spot -10 0` (Stand keep-clear) → `valid` false, reason "Keep this area clear" in red, `placeActive` false, `placeDisabled` true; click the Place! button and click the ground under the cursor at a red spot → nothing placed, bar open; `key Q` → closed, crate unchanged.
6. Sleigh (3x10) near the lot edge with the mouse → red "That spot is outside your lot."; `key R` changes the footprint; `key Return` on a green spot → placed (`lastConfirm` "key").
7. Layout move: Layout tile, `layout pick <bench placementId>`, click Move → ghost on the bench's spot, then follows the mouse; click a green spot → `Decor.Move` ok, model moved, layout back. Again with Cancel → model unchanged.
8. Trees: open a bay (Stock prompt), hover the lot, click → one tree placed where the ghost stood, as before.
9. Phone 844x390: from the crate, tap 2 ground points → ghost jumps there; Turn, Place! → placed; reopen, Cancel → closed; no thumbstick or jump conflict; bar looks like the tree bar (PLACEBAR).
10. Runner: smoke plus steps 51, 91, 100 and the G14 and PLACEBAR steps, `{ only = {...} }` → PASS.

## Acceptance
- Checks: `lune run tools/check.luau` green; expected tests 1555/1555 on 6091984 (1548 + 7); if CM2-DECORBADGE lands first, its count + 7.
- Backlog ticket (a)-(f): playtest 1-10 PASS; trees unchanged (8, 10); no server, schema or remote change (`git diff --stat` shows no `src/server` file).
- No leaks: after playtest 1, no `DecorPlaceUI` or `DecorGhostFolder` left when closed.

## Out of scope
- Staying in the mode after a placement (decor still exits after one).
- Tree ghost models (CM2-PLACEGHOST); hover-over-bar handling for trees (StockingMode keeps today's behaviour).
- LayoutMode's own select/turn/put-away input; DecorCratePanel layout; DecorBadge (CM2-DECORBADGE).

## Amendment 1 (2026-12-05): a set spot holds until the mouse moves
Decision: option (a). The desktop ghost follows the mouse only after the mouse moves; a start spot or a scripted spot holds until then (real use, deterministic hooks, LAYOUTCAM `ghost.valid` after 0.3 s).
1. `GameConfig.Placement.Pointer` adds `HoldPixels = 6` (PROVISIONAL).
2. `PlacePointer.mouseMoved(heldAt: Vector2, now: Vector2): boolean` → `(now - heldAt).Magnitude >= POINTER.HoldPixels`.
3. Session field `holdMouse: Vector2?` (the mouse location when a spot was set). Set to `UserInputService:GetMouseLocation()` in `begin` (every session, after the start spot), in `setPointerSpot` and in the hook's `aim` branch (after `aimAt`).
4. RenderStepped desktop branch (`PreferredInput ~= Touch and not current.overBar`): `local hold = current.holdMouse`; if `hold == nil or PlacePointer.mouseMoved(hold, UserInputService:GetMouseLocation())` → `current.holdMouse = nil`, `aimAt(current, PlaceGhost.mouseRay())`; else leave the spot. Over the bar the hold is kept.
5. `MouseButton1` InputBegan: `current.holdMouse = nil` before `aimAt` (a real ground click always aims at the cursor). Touch paths unchanged.
6. `studioState` adds `held = current.holdMouse ~= nil`.

Tests: `PlacePointer_Test` +1 "mouse hold threshold": held (100,100): now (103,100) false, (105.9,100) false, (106,100) true, (100,94) true. run.luau DecorPlaceMode needles add `holdMouse` and `PlacePointer.mouseMoved(`. Expected 1556/1556 (1548 + 8).

Playtest changes:
- 2: before the moves, `state` right after opening shows `held` true and the spot unchanged for 1 s without a mouse move; after the first move `held` false.
- 5: after `spot -10 0`, hover Place! without clicking, run `spot -10 0` again, `state` → x -10, z 0, `valid` false, `held` true; then click Place! (no move) → nothing placed, bar open, reason still red. Then click the ground at a red spot (the click re-aims at the cursor) → nothing placed.
- 7: after `layout pick`, `state` shows the bench's spot and `held` true until the mouse moves.

Reviewer note (`Activated` with `Active = false`): nothing more is needed. A button press passes `confirmAllowed` only after the arm window and with its own press, and `place()` re-reads the lot and re-evaluates before any request, so a red spot sends nothing; the server checks again (`DecorPlacement.check`). Playtest 5 covers it.

## Amendment 2 (2026-12-05): geometric bar test (Studio FAIL step 3)
Cause: entering a child button fires the frame's `MouseLeave`, `overBar` turns false, the ghost jumps behind the bar, Place! is unreachable. BreakAreaMode (`hovering`) has the same bug and gets the same fix. StockingMode has no hover guard; out of scope (CM2-PLACEGHOST). LAYOUT5 Move uses `DecorPlaceMode.move`: fixed with it.

Decision: rect test each frame, not `GetGuiObjectsAtPosition`. `GetMouseLocation()` is viewport pixels (topbar included); `AbsolutePosition` is GUI space, which for every ScreenGui starts below `GuiService:GetGuiInset()` top-left (safe-area insets already inside `AbsolutePosition`). So point = `GetMouseLocation() - (GuiService:GetGuiInset())`.

1. `PlacePointer.insideRect(point: Vector2, position: Vector2, size: Vector2): boolean`: X in `[pos.X, pos.X+size.X)` and Y in `[pos.Y, pos.Y+size.Y)`.
2. `PlaceGhost.mouseOverGui(root: GuiObject?): boolean` (adds `GuiService`): false if root nil, unparented or not Visible; true if the point is in root's rect or in any Visible GuiObject descendant's rect (the sibling shadow does not count).
3. `DecorPlaceMode.lua`: drop field `overBar` (type, init) and both Mouse connections; add `bar: Frame?` (nil), `current.bar = frame` in `buildBar`; desktop condition `not PlaceGhost.mouseOverGui(current.bar)` (Amendment 1 hold logic unchanged inside); `studioState` adds `overBar = PlaceGhost.mouseOverGui(current.bar)` (closed: false); fix the "hovering the bar" comment.
4. `BreakAreaMode.lua`: same swap for `hovering` (type, init, connections); `bar: Frame?`; `and not PlaceGhost.mouseOverGui(current.bar)`; require PlaceGhost as DecorPlaceMode does if absent.

Tests: `PlacePointer_Test` +1 "point inside rect", pos (100,600) size (400,120): (100,600) T, (499.9,719.9) T, (500,650) F, (300,720) F, (99.9,650) F, (300,599) F; size (0,0) point (100,600) F. run.luau DECORPLACE block: DecorPlaceMode has `PlaceGhost.mouseOverGui(`; DecorPlaceMode lacks `MouseLeave` and `current.overBar =`; BreakAreaMode lacks `MouseLeave` and `current.hovering =`; PlaceGhost has `GetGuiInset()` and `PlacePointer.insideRect(`. Expected 1560/1560 (1559 + 1).

Playtest (re-run 3, 4, 5, 7, 11 and the runner; others keep the d974984 result):
- 3 (replaces): aim at a green spot, note x/z. Move onto the bar, then Turn, then Place! in small steps; `state` each time → `overBar` true, x/z kept, `valid` and `placeActive` true. `key R` twice → `yaw` 90, Turn → 135, x/z kept. Click Place! → placed at x/z (`lastConfirm` "button"). Inset: 3 px above the bar top → `overBar` false, 3 px below → true.
- 4: on a fresh crate open. 5: also hover Place! after `spot -10 0` → `overBar` true, spot kept.
- 7: Move, aim green, move onto Place! → spot kept; click → `Decor.Move` ok there.
- 11 (new): BreakAreaMode, aim, move onto its Place → outline unmoved (screenshot); click → area at the aim. BLOCKED, not FAIL, if no area can be opened on the test plot.

## Amendment 3 (2026-12-05, planner-high): real-click fixes
Cause (real clicks @ 54d7cf3): (1) `typeof(input) == "InputObject"` is never true (`typeof` of an InputObject is "Instance"), so every real Place! press ran as "hook" and skipped the press-began guard. (2) Prompt buttons near the ghost take ground clicks (LAYOUT5 A3 D1). (3) Hover aims through the lot plane, so the way down to the bar drags the ghost onto the snow: red, Place! off.
Decisions: the source test uses `IsA`; DecorPlace holds the prompt switch in every session (crate or Move: same click problem); hover aims only on lot ground (`PlaceGhost.groundParts`), off it the last spot holds; clicks, taps, touch drag and hooks keep the plane (an off-lot click still shows red with the reason).

Steps (`src/client/DecorPlaceMode.lua` only; needs LAYOUT5 A3 steps 1, 2, 4 in the same commit series):
1. PlaceButton action: `confirm(if typeof(input) == "Instance" and (input :: Instance):IsA("InputObject") then "button" else "hook")`; comment: a real activation passes its InputObject (an Instance).
2. `UiKit.holdPrompts("DecorPlace", true)` right after `session = current` in `begin`; `UiKit.holdPrompts("DecorPlace", false)` right after `session = nil` in `exit` (all exits pass there). `studioState` adds `promptsOn = UiKit.promptsEnabled()` (open and closed).
3. `aimAt(current: Session, ray: Ray?, plane: boolean?)` calls `PlaceGhost.lotHit(plot, ray, plane ~= false)`; only the RenderStepped hover call passes `false`. Amendment 1 hold logic unchanged.

Guard check (no code): a real press sets `placePressAt` in the button's `InputBegan`, before `Activated`; `confirmAllowed("button", ...)` then passes after `ArmSeconds`. The crate click began before `startedAt`, so a same-press activation stays ignored (`ignoredConfirms` +1, nothing placed).

Tests: count unchanged (1572 with LAYOUT5 A3). run.luau DECORPLACE block: DecorPlaceMode has `input :: Instance):IsA("InputObject")`, `UiKit.holdPrompts("DecorPlace", true)`, `UiKit.holdPrompts("DecorPlace", false)`, `aimAt(current, PlaceGhost.mouseRay(), false)`; lacks `typeof(input) == "InputObject"`.

Studio (real clicks, 92c expanded, player next to the radio):
1. Crate Place click, no further click for 1 s: nothing placed, `ignoredConfirms` unchanged or +1, `promptsOn` false, no prompt drawn.
2. Aim green on the lot, move straight down over snow onto Place!: x/z = the last lot spot, `valid` and `placeActive` true. Click Place! -> placed, `lastConfirm` "button".
3. Ground click next to the radio -> ghost aims, no RadioUI. Click the snow outside the lot -> red with reason, nothing placed. Cancel -> `promptsOn` true.
4. Layout Move (LAYOUT5 A3 Studio 3) -> `lastConfirm` "button" on the real Place! click.
