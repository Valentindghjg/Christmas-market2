# CM2-GOALPOP — Goal banner only when a goal is new; "!" on the Quests tile

Planner `planner`; implementer `implementer-high`; pipeline `cm2-task`. Everything below is decided; anything missing → stop and report.
**Order:** lane 2, on top of CM2-TOASTFIT (`WorldLabels.client.lua` toast, `UiTheme.toastHeight` by `hudLayout`); this plan leaves `WorldLabels` alone and puts its `UiTheme` lines by `UiTheme.GoalBar`. Studio steps go to "Studio-Test ausstehend".

## Goal
The goal card pops 6 s per new goal, then slides out; the Quests tile shows a red "!" while a quest is unseen this session.

## Source of truth
Backlog CM2-GOALPOP (a)-(d); owner 2026-12-03 (screenshot `docs/art/owner-feedback/2026-12-03/01_*`); CM2-ONB4 (goal card, hook `goalcard`); CM2-KID2.
Planner rulings (minor gameplay):
- (R1) Banner key = goal identity, not progress (keys in steps 1 and 5); progress text never re-pops.
- (R2) A complete ladder goal ("Collect $150!") stays shown until collected (sticky): the card is its only claim button.
- (R3) The 6 s run only while the card could show; a blocked pop waits (not lost behind the tutorial or auto-opened Quests).
- (R4) "!" counts quest-board rows only (not the ladder). Active = not claimed, not locked; rows rendered while the panel is open count seen. It returns at a quest rotation or a bonus unlock outside the panel.
- (R5) A save switch (`ActiveSaveId`) resets the banner's shown keys and the seen set.
- (R6) A visible toast hides the card (after TOASTFIT the toast no longer covers the row).

## Implementer tier
Tier: M. Reason: client timers and seen state across `UiController`, `QuestPanel`, `UiKit`; no save, money or remote.

## Skill checks
- gui: pairs shown together: card vs. toast (R6), hint bar, details, modal; badge inside the tile at 1564x730 and 666x374.
- ui_scan: no literal `Color3`, font or `TextSize` in `src/client`.
- gui: open/close Quests 20 times keeps one `AlertBadge`; one Heartbeat connection, made at load.
- localization: "!" through key `questsNewBadge` (en + de); `AutoLocalize = false` on the badge.
- luau: `--!strict`; `GoalPop` pure, nil-safe.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GoalPop.lua` | New | step 1 |
| `src/shared/UiTheme.lua` | Change | step 2 |
| `src/shared/Localization.lua` | Change | step 3 |
| `src/client/UiKit.lua` | Change | step 4 |
| `src/client/QuestPanel.lua` | Change | step 5 |
| `src/client/UiController.client.lua` | Change | step 6 |
| `tests/headless/run.luau` | Change | `GoalPop = "src/shared/GoalPop.lua", -- CM2-GOALPOP` in `sourcePaths` (alphabetical) |
| `tests/studio/Cases/GoalPop_Test.lua` | New | tests |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | 1 test (append after TOASTFIT's test) |
| `docs/DECISION_LOG.md`, `docs/TEST_PLAN.md` | Change | entry R1-R6; one line for the Studio steps |

## Data and config
`UiTheme.GoalBannerSeconds = 6`; `UiTheme.RailAlert = table.freeze({ size = 24, inset = 2, text = 16 })` (both PROVISIONAL). No save, config or server change.

## Steps
1. **`src/shared/GoalPop.lua`** (`--!strict`):
   - `export type Banner = { key: string?, shown: { [string]: boolean }, remaining: number, sticky: boolean }`; `newBanner(): Banner`.
   - `GoalPop.setKey(b, key: string?, seconds: number, sticky: boolean): boolean`: `b.sticky = sticky and key ~= nil`; if `key == b.key` return false; `b.key = key`; if `key ~= nil and not b.shown[key]` then mark shown, `b.remaining = seconds`, return true; else `b.remaining = 0`, return false.
   - `tick(b, dt, canShow: boolean)`: if `canShow and not b.sticky`: `remaining = max(0, remaining - dt)`.
   - `showing(b): boolean` = `key ~= nil and (sticky or remaining > 0)`.
   - `replay(b, seconds)`: if `key ~= nil`, `remaining = seconds`.
   - `ladderKey(goal): string` = `"ladder:<step>"`, plus `":collect"` when `complete == true`.
   - `questId(period, slot): string` = `"<period>:<slot>"` (tostring).
   - `export type Seen = { ids: { [string]: boolean } }`; `newSeen()`.
   - `GoalPop.activeIds(board: any): { string }`: `questId(board.period, row.slot)` of table rows in `board.quests` with `claimed ~= true and locked ~= true`; `{}` on a malformed board.
   - `markSeen(seen, board)`; `unseenCount(seen, board): number`.
2. **UiTheme**: the two constants, after `UiTheme.goalTextBottom`.
3. **Localization**: `questsNewBadge = "!"` in en and de, next to `questsButtonCount`.
4. **UiKit** `UiKit.railAlert(railButton: TextButton, shown: boolean)`: first call creates `TextLabel` "AlertBadge" (square `RailAlert.size`, AnchorPoint (1,0), `colors.Red` fill, `colors.Snow` text, font Title, TextSize `RailAlert.text`, text `questsNewBadge`, AutoLocalize/Active/Interactable false, ZIndex `zLayer.icon + 2`, corner `size // 2`); sets `Visible = shown`; local `placeAlert(railButton)`: Position `UDim2.new(1, -inset, 0, inset - padTop)`, `padTop` = `TileInset.PaddingTop.Offset` (0 if missing). `styleTile` calls `placeAlert` at its end when an `AlertBadge` exists (it destroys only "Badge").
5. **QuestPanel**:
   - `Panel.onGoal` type: `(listener: (text: string?, key: string?) -> ()) -> ()`.
   - `local seen = GoalPop.newSeen()`; local `updateAlert()` = `UiKit.railAlert(railButton, GoalPop.unseenCount(seen, board) > 0)`.
   - `renderBoard()`, before `updateBadge()`: `if panel.Visible then GoalPop.markSeen(seen, board) end; updateAlert()` (`open()` renders after `panel.Visible = true`).
   - `render(summary)`: when `summary` is not a table → `seen = GoalPop.newSeen()` (save switch, R5).
   - local `goalKey(): string?` mirrors `goalText()`: `claimCount() > 0` → `"claim:" .. tostring(board and board.period) .. ":" .. <claimable slots joined by ","> .. (if dailyClaimable() then ":d" .. dailyNext() else "")`; first open row → `"quest:" .. GoalPop.questId(board.period, row.slot)`; else nil.
   - `updateBadge()`: notify on text **or** key change (`lastKey`), `listener(goal, key)`; registration passes `goalKey()` too.
   - Studio hook `"questbadge"`: arg `"forget"` → new seen set, `updateAlert()`; returns `{ ok = true, shown, unseen, size }` (AlertBadge Visible, unseenCount, AbsoluteSize.X; false/0 if missing).
6. **UiController** (require `GoalPop`, `RunService`, `TweenService`):
   - Locals: `banner`, `questKey: string?`, `toastLabel: GuiObject?`, `goalBox: UiTheme.Box?` (= `layout.toast` in `onLayout`), `goalShown = false`, `slideToken = 0`.
   - `canPop(): boolean` = today's `updateGoal` gates `and not (toastLabel ~= nil and toastLabel.Visible)`.
   - `setGoalShown(want, slide: boolean)`: no-op if `want == goalShown`; `slideToken += 1`; show: start at `goalBox.y - Motion.toastSlide`, Visible, tween to `goalBox` (`Motion.toastTime`, Quad Out); hide with `slide`: tween up by `toastSlide` (Quad In), on Completed (same token) Visible false, Position reset; else hide at once. `goalBox == nil` → plain Visible.
   - `updateGoal()`: sets `goalSlot.Text` as today, then `setGoalShown(canPop() and GoalPop.showing(banner), not GoalPop.showing(banner))`.
   - `computeGoal()`: after the branches, key = ladder table → `GoalPop.ladderKey(ladderGoal)`, sticky = `ladderGoal.complete == true`; else `questKey`, sticky false; `GoalPop.setKey(banner, key, UiTheme.GoalBannerSeconds, sticky)`; then `updateGoal()`.
   - `questPanel.onGoal(text, key)`: set `questLine`, `questKey`; `computeGoal()`.
   - One `RunService.Heartbeat` connection at load: if `banner.remaining > 0 and not banner.sticky`: `was = showing`; `GoalPop.tick(banner, dt, canPop())`; `if was and not GoalPop.showing(banner) then updateGoal() end`.
   - A second `task.spawn` like the HintBar one: `toastLabel` = PlayerGui `ChristmasMarketNotifications.Toast` (WaitForChild), `Visible` change → `updateGoal`.
   - `ActiveSaveId` handler: `banner = GoalPop.newBanner()` next to `ladderGoal = nil`.
   - `goalcard` hook: `"settle"` also `GoalPop.replay(banner, UiTheme.GoalBannerSeconds)` before `updateGoal()`; result adds `pop = { key, remaining, sticky }` and `blockers.toast`.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| GoalPop_Test | new key pops once | `setKey("ladder:1",6,false)` true; same key false; "a"→"b"→"a": third false, not showing |
| GoalPop_Test | timer counts only while shown | tick 4 blocked → 6 left; ticks 4 + 2.5 → not showing, 0 |
| GoalPop_Test | sticky collect stays | `ladderKey` = "ladder:1:collect"; sticky tick 60 → showing; nil key → not |
| GoalPop_Test | replay re-arms | expired + `replay` → showing; key nil → not |
| GoalPop_Test | seen set | period 3, slot 2 claimed, 4 locked: ids {"3:1","3:3"}, unseen 2; markSeen → 0; period 4 → 2 |
| GoalPop_Test | bonus unlock is new | then slot 4 unlocked → unseen 1 |
| GoalPop_Test | malformed board | nil, `{}`, `{quests="x"}` → empty, unseen 0 |
| UiTheme_Test | goal pop constants | `GoalBannerSeconds == 6`; `RailAlert.size >= 24` and `<= HudTiles.compact.tile.h`; `inset >= 0` |

## Playtest (Studio, via playtester)
Batched; hooks `goalcard`, `questbadge` via the MCP.
1. Desktop 1564x730, tutorial-Done save: Quests auto-opens, `questbadge` `shown` false. Close it: `goalcard` `visible` true; after 7 s false.
2. `questbadge forget` → `shown` true, `size` ≥ 24; open Quests → false; close: `goalcard` `visible` stays false.
3. Rejoin: while the welcome toast shows, `blockers.toast` true, `visible` false.
4. Step 90 hold: `goalcard settle` → ONB4 values unchanged (`visible` true, "Add a parking spot", `bar` true, `fill` 0).
5. Fresh save: hint bar and arrow as before, card hidden; after the tutorial the card pops once, `questbadge` `shown` true. Phone 666x374: badge ≥ 24 px, `probe ""` 0.

## Acceptance
- Checks: `lune run tools/check.luau` green; tests = count after CM2-TOASTFIT **+8 passed / +8 run**; `lune run tests/tools/ui_scan.luau` 0 hits.
- Backlog (a)-(d) with R1-R6; Studio steps 1-5 and step 90 PASS; no `src/server`, save or remote diff.

## Out of scope
Toast layout (TOASTFIT); badges on other tiles; persisted seen state; quest or ladder content.

## Amendment 2026-12-03 (summary order)
- `refreshSummary`: `ladderGoal = response.data.goal` is set **before** `questPanel.render(response.data)` (accepted implementer decision; keep its comment). Reason: `render` fires `onGoal` → `computeGoal()`; with the old ladder goal (nil on first load or after a save switch) the quest key would be marked shown and never pop once the ladder ends. The final `computeGoal()` after the renders stays.
- No headless test (client-only wiring). Studio check, added to step 3: after the welcome toast ends, `goalcard` `pop.key` is the ladder key (`"ladder:<step>"`) while the ladder is active, else `"quest:<period>:<slot>"`, and `visible` is true with `pop.remaining` > 0 (the pop was not burned during the toast).

## Amendment 2026-12-03 b (Studio FAIL steps 1-2: card stuck visible)
**Verdict: real bug, exposed by a Studio session with frozen tweens (viewport 1x1).** The slide-out sets `Visible = false` only in `tween.Completed`; Heartbeat still ran (`remaining` 0.00), the tween did not, so the card stayed visible. `setGoalShown` then no-ops (`want == goalShown`, already false), so nothing ever hides it again: step 2's "visible true" is the same stuck card (it was visible before the open). SPAWNPOP's 5 s auto-open delay is not a cause (see re-check 1). Implementer tier: **S** (one client function plus hook fields, no save, money or remote).

Fix in `src/client/UiController.client.lua` only:
- New local `slideTween: Tween? = nil`. Local `finishSlide(token: number, want: boolean, box)`: if `token ~= slideToken` return; cancel `slideTween` if set, set it nil; `goalSlot.Position = UDim2.fromOffset(box.x, box.y)`; `goalSlot.Visible = want`.
- `setGoalShown`: after `slideToken += 1`, cancel and clear any `slideTween`. Show: as today, store the tween in `slideTween`, then `task.delay(motion.toastTime, finishSlide, token, true, box)`. Slide-out: store the tween, **drop the `Completed` handler**, `task.delay(motion.toastTime, finishSlide, token, false, box)`. Instant hide and `box == nil`: unchanged. The end state no longer depends on the tween running.
- `goalcard` hook result adds `shown = goalShown`, `y = goalSlot.Position.Y.Offset`, `restY = goalBox and goalBox.y or false`.
- No headless test (client wiring; GoalPop logic unchanged).

Studio re-check (replaces steps 1-2; steps 3-5 as before). Precondition: the Studio window restored, not minimized; record the client viewport (must not be 1x1; if it is, record BLOCKED, not FAIL). Judge by state (`shown`, `pop.remaining`, `y`), `visible` as well:
1. Tutorial-Done save, after join: before the delayed auto-open the card may pop (its timer runs); once Quests opens, `goalcard` `shown` false, `visible` false, `pop.remaining` unchanged over 2 s (paused). Close Quests, then `goalcard settle`: `shown` true, `visible` true, `pop.remaining` about 6. Poll every 1 s: by 7 s `pop.remaining` 0, `shown` false, `visible` false, `y == restY`.
2. Then `questbadge forget` → `shown` true, `size` ≥ 24; open Quests → badge `shown` false, `goalcard` `visible` false; close → `goalcard` `shown` false, `visible` false (the pop is used up).
