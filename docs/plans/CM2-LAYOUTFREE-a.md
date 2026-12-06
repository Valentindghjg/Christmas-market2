# CM2-LAYOUTFREE-a — Break area with the fire pit selectable in layout mode

Written by `planner-high`; implemented by `implementer-high`; playtested by `playtester`; reviewed by `reviewer` (skill `cm2-task`). Everything below is decided; if something is missing, the implementer stops and reports.

## Goal
In layout mode the player taps or clicks the break area (the campfire with stools) on the own lot to select it, then Move (ghost, as in the Employees tab) or Turn (90 degrees); Put away stays off. No new save field.

## Source of truth
- Owner request 2026-12-06 (via base chat): "jedes einzelne Item einzeln bewegen … den Feuerplatz … ausser die Loading Bay". Base-chat ruling: part a = break area only, reusing `Staff.MoveBreakArea` (validation, save, rate limit unchanged).
- CM2-25/26 part b (BreakAreaMode, `Staff.MoveBreakArea`), CM2-LAYOUT5 (select first), CM2-LAYOUTCAM (camera), CM2-32/33b (HQ selection pattern), CM2-GAMEPAD R6 (layout tile hidden on gamepad).
- **Branch and merge:** build on `wip/CM2-LAYOUTFREE-a` from `main`. Merge to `main` only after an explicit owner or base-chat go for shipping during the ad; without it, merge after Thu 2026-12-10 09:00 (backlog: only hotfixes during the ad). No schema change, so RC10 stays a valid rollback base either way.

## Implementer tier
Tier: M. Reason: a modal hand-off between two client modes (LayoutMode, BreakAreaMode) and the layout camera; no save, money or remote validation change.

## Skill checks
- input: tap vs drag via `PlacePointer.isTap`; ignore `gameProcessed`; read `PreferredInput` at render time (no cached touch flag).
- input/gui: gamepad keeps today's path (layout tile hidden, CM2-GAMEPAD R6); BreakAreaMode's R2/R1 bindings unchanged.
- gui: one modal owner at a time (`UiKit.claimModal`); the bar on phone 666x374 shows no new element; per-screen cleanup (connections disconnected on every exit).
- networking/security: the client sends only `Staff.MoveBreakArea {x, z, rotation}`; the server check (`Staff.moveBreakArea`) stays the authority; no new remote.
- localization: no new key; texts only via existing keys.
- luau: `--!strict`, no new globals; pure mapping in `LayoutView` so it is testable headless.

## Files
| File | New/Change | Purpose |
|---|---|---|
| src/shared/LayoutView.lua | Change | fixture id mapping (pure) |
| src/client/LayoutMode.lua | Change | select, glow, Turn, Move for `breakArea` |
| src/client/BreakAreaMode.lua | Change | optional `onExit`, boolean return |
| tests/studio/Cases/LayoutView_Test.lua | Change | mapping tests |
| tests/studio/Cases/Staff_Test.lua | Change | turn keeps a valid spot valid |

## Data and config
- Selection id `BREAK_ID = "breakArea"` (LayoutMode constant, next to `HQ_ID = "hq"`).
- The world model is the plot child `BreakArea` (StaffNpcWorld.syncBreakArea, rebuilt on every move); the spot is read from plot attributes `BreakAreaX`, `BreakAreaZ`, `BreakAreaRotation`.
- No GameConfig, Protocol, Localization or save change.

## Steps
1. **LayoutView.lua** add:
   - `LayoutView.fixtureId(childName: string): string?` returns `"hq"` for `StarterSalesTent` or a name starting with `CheckoutCounter`, `"breakArea"` for `BreakArea`, else nil.
   - `LayoutView.canPutAway(id: string?): boolean` true only when id is a string and not `"hq"`/`"breakArea"`.
   - `hintKey`: rename the 4th parameter `hq` to `fixture` (meaning unchanged: a selected thing without Put away gets `layoutHintHq`).
2. **BreakAreaMode.lua**: `BreakAreaMode.start(plotId: string, request: Request, onDone: () -> (), onExit: ((reason: string) -> ())?): boolean`.
   - Returns false on every early return (session open, not ready, no plot), true once the session exists. Keep the `trace` lines.
   - Store `onExit` on the Session (`onExit: ((string) -> ())?`). In `exit(reason)`, after the cleanup: `if current.onExit then task.defer(current.onExit, reason) end`.
   - The "placed" path keeps its order: `exit("placed")` then `current.onDone()`; the deferred onExit runs after both.
   - EmployeesTab caller unchanged (ignores the return, passes no onExit).
3. **LayoutMode.lua**:
   - Header comment: one line `-- CM2-LAYOUTFREE-a: the break area (selection id "breakArea") is selectable: Move starts BreakAreaMode, Turn sends Staff.MoveBreakArea with rotation + 90; no Put away.`
   - `local BreakAreaMode = require(script.Parent:WaitForChild("BreakAreaMode") :: ModuleScript) -- CM2-LAYOUTFREE-a` (BreakAreaMode does not require LayoutMode: no cycle).
   - `findModel`: `if placementId == BREAK_ID then local area = plot:FindFirstChild("BreakArea"); return if area and area:IsA("Model") then area else nil end`.
   - `classify`: in the own-plot branch, replace the `isHqGroupModel(node)` test with `local fixture = if node ~= part then LayoutView.fixtureId(node.Name) else nil; if fixture then return "Own", fixture end`. `isHqGroupModel` stays for glows, ChildAdded and `fixedPart`.
   - `render`: `local isBreak = model ~= nil and current.selected == BREAK_ID`; header `UiKit.localized("breakAreaTitle")` when isBreak; hint `LayoutView.hintKey(model ~= nil, false, touch, isHq or isBreak)`; Put away enabled/Active only when `LayoutView.canPutAway(current.selected)` (replaces `not isHq`).
   - `refreshGlow`: after the HQ group and before the decor, insert the `BreakArea` model when it exists and `current.selected ~= BREAK_ID` (still capped by GlowMax).
   - `putAway`: return when `not LayoutView.canPutAway(id)` (replaces `id == HQ_ID`).
   - New `turnBreak(current)`: read `BreakAreaX/Z/Rotation` from `current.plot`; if any is not a number set `current.result = UiKit.localized("layoutGone")`, render, return. Else inFlight, `request("Staff.MoveBreakArea", { x = x, z = z, rotation = (rotation + 90) % 360 })`; on `mode ~= current` return; on failure `current.result = UiKit.localized(errorKey(response, BREAK_ERROR_KEYS))`; render. `turn` calls it first when `current.selected == BREAK_ID` (guard inFlight and `findModel` nil like the HQ branch).
   - `BREAK_ERROR_KEYS = { OutsideLot = "stockOutsideLot", KeepClear = "stockKeepClear", TooClose = "breakAreaTrees", RateLimited = "shopErrorBusy", DuplicateRequest = "shopErrorBusy" }`.
   - New `moveBreak(current)`: guard inFlight / model nil; `local plotId = player:GetAttribute("PlotId")`, return if not a string; `close("move")`; `local started = BreakAreaMode.start(plotId, request, refresh, function(reason) if reason == "placed" or reason == "cancel" or reason == "keyQ" then open(BREAK_ID) end; if mode == nil then LayoutCamera.exit(not INSTANT[reason]) end end)`; `if not started then open(BREAK_ID); if mode == nil then LayoutCamera.exit(true) end end`. `move` calls it first when `current.selected == BREAK_ID`.
   - `open`'s `plot.ChildAdded` filter: also pass `child.Name == "BreakArea"` (the area is rebuilt on every move; the selection is found again).
   - `fixedPart`: also skip `child.Name == "BreakArea"` (the Studio `fixed` target must stay a really fixed model).
4. No server change; `git diff --stat src/server` stays empty.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| LayoutView_Test | `fixtureId maps plot children (CM2-LAYOUTFREE-a)` | StarterSalesTent, CheckoutCounter, CheckoutCounter_2 -> "hq"; BreakArea -> "breakArea"; Decor, NettingMachine, "" -> nil |
| LayoutView_Test | `canPutAway refuses fixtures (CM2-LAYOUTFREE-a)` | "hq", "breakArea", nil -> false; "p1" -> true; hintKey(true, false, false, true) = layoutHintHq |
| Staff_Test | `a turn keeps a valid break area valid (CM2-LAYOUTFREE-a)` | new state: moveBreakArea(state, a.x, a.z, (a.rotation + 90) % 360) ok, x/z unchanged, rotation turned; four turns return to the start |

## Playtest (Studio, via playtester)
Smoke run plus these client steps after runner step `50 BREAK_AREA_MODE` (server part unchanged). Desktop first, then phone 666x374 (Device Simulator, touch), then gamepad.
1. Setup: own lot, Cashier hired, no decor on the break area candidates; open layout mode (Layout tile).
2. Desktop: click the campfire → outline on `BreakArea`, header "Break area", hint "Move or turn. Then Done.", Move and Turn enabled, Put away greyed. Other things still glow; BreakArea glows when not selected.
3. Turn → within 2 s plot `BreakAreaRotation` = old + 90 (mod 360), X/Z unchanged; the selection stays on the rebuilt `BreakArea`.
4. Move → layout bar gone, `BreakAreaBar` and `BreakAreaGhost` exist, camera stays overhead. Point on the HQ → ghost red, reason "stockKeepClear" text. Point on a free spot, Place → "breakAreaMoved", then the layout bar returns with `breakArea` selected; `BreakAreaX/Z` are the new spot; the resting Cashier walks to the new seat within 20 s.
5. Move, then Cancel → layout bar returns with `breakArea` selected; attributes unchanged. Done → camera swings back.
6. Click the Loading Bay (receiving bays) → nothing selected, "fixed" reason text (unchanged rule).
7. Phone 666x374: steps 2-5 by tap; a drag does not select; the bar's four buttons fit, no overlap with the jump button.
8. Gamepad (Controller Emulator): the Layout tile stays hidden (R6); Lot Manager > Employees > Move break area still works with R2 place / R1 turn.

## Acceptance
- Checks: `lune run tools/check.luau` PASS (stylua, selene, rojo, tests `1833/1833` at base 885a36c7; on another base: base count + 3).
- The break area is selectable in layout mode by mouse and touch; Move and Turn work and save through `Staff.MoveBreakArea`; Put away is off for it.
- Keep-clear zones, trees and decor still refuse a spot (server check unchanged); customers' routes are unaffected (the break area is already a KeepClear-checked box).
- Leaving BreakAreaMode by Place, Cancel or Q reopens layout mode with the area selected; died/character/company/save/plot close both and restore the camera.
- Employees tab path unchanged on all inputs.
- Built on `wip/CM2-LAYOUTFREE-a`; merged to `main` only per the rule under "Source of truth".

## Out of scope
HQ, checkouts, netting machine and display trees (CM2-LAYOUTFREE-b); layout mode on gamepad (CM2-GAMEPAD2); hint text changes ("Click a decoration …" stays until -b2).
