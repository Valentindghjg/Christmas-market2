# CM2-AUDITFIX1a — One popup at a time after the tutorial

Written by: `planner-high` (Opus 5.5, medium). Implemented by: the agent for the tier below. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
When the tutorial ends the player sees one thing at a time: the completion text, then the goal card, then the starter-boost toast, then daily rewards, offers and the community pop-up. The Robux VIP comes after 300 s, the community pop-up after 4 min of play. Toasts stay up long enough to read.

## Source of truth
`docs/audit/CM2-AUDIT1.md` AU-08 (A-09), AU-34 (C-09), AU-41 (C-10); base-chat rulings 2026-12-07 (DECISION_LOG "CM2-AUDIT1 base-chat rulings"); PRODUCT_SPEC "Kid-simple UI".

## Implementer tier
Tier: M. Reason: client timing state shared by six scripts (a small state machine), no schema, money or remote change.

## Skill checks
- gui: check every element pair that can show together; the goal card and the centre toast share one slot and never show together (existing `canPop` rule stays).
- gui: a button is not an authority boundary; nothing here changes a server action.
- luau: new pure module is `--!strict`, no Roblox services, frozen constants.
- localization: no new player text in this plan.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/PostTutorial.lua` | New | Phase after Done, which toasts wait |
| `src/shared/OfferRotation.lua` | Change | Gate fields `afterTutorial`, `toastOpen` |
| `src/shared/CommunityBoost.lua` | Change | `PopupState` forwards both fields |
| `src/shared/GameConfig.lua` | Change | Two values |
| `src/shared/UiTheme.lua` | Change | `toastSeconds` |
| `src/client/UiKit.lua` | Change | Done time, toast state, popup log |
| `src/client/Tutorial.client.lua` | Change | Records the Done time |
| `src/client/WorldLabels.client.lua` | Change | Toast duration, held toast, log, hook |
| `src/client/UiController.client.lua` | Change | Log the goal card |
| `src/client/QuestPanel.lua` | Change | Auto-open waits |
| `src/client/OfferPopup.client.lua` | Change | Gate fields |
| `src/client/CommunityPopup.client.lua` | Change | Gate fields, log |
| `tests/studio/Cases/PostTutorial_Test.lua` | New | Pure tests |
| `tests/studio/Cases/OfferRotation_Test.lua`, `CommunityBoost_Test.lua`, `UiTheme_Test.lua` | Change | New cases |
| `tests/studio/Playtest/Steps/AuditFix.lua` | New | Runner step 120 (later plans add 121-126) |
| `tests/studio/Playtest/RunPlaytest.lua` | Change | `"AuditFix", -- CM2-AUDITFIX1 (steps 120-126)` after `"StarterBoost"` |

## Data and config
- `GameConfig.VipGuest.FirstDelaySeconds = 300` (comment: `-- BASE CHAT 2026-12-07 (CM2-AUDIT1 C-09): was 20`).
- `GameConfig.CommunityBoost.PopupAfterSeconds = 4 * 60` (comment: `-- BASE CHAT 2026-12-07 (CM2-AUDIT1 C-10): replaces the owner's 12-min addendum, average session 6.3 min`).
- `PostTutorial.Timing = table.freeze({ goalAt = 5, toastAt = 11, freeAt = 17 })` (seconds after Done; PROVISIONAL; `goalAt` equals `UiTheme.TutorialBar.doneSeconds`).
- `PostTutorial.HeldToasts = table.freeze({ starterBoostToast = true })`.
- No save field, no schema change.

## Steps
1. `src/shared/PostTutorial.lua`:
   - `export type Phase = "Tutorial" | "Done" | "Goal" | "Toast" | "Free"`.
   - `PostTutorial.phase(step: unknown, doneAt: number?, now: number): Phase`: step not `"Done"` and not `"Skipped"` → `"Tutorial"`; `doneAt == nil` → `"Free"`; `t = now - doneAt`: `t < goalAt` → `"Done"`, `t < toastAt` → `"Goal"`, `t < freeAt` → `"Toast"`, else `"Free"`.
   - `PostTutorial.toastAllowed(phase): boolean` = phase is `"Toast"` or `"Free"`.
   - `PostTutorial.popupAllowed(phase): boolean` = phase is `"Free"`.
   - `PostTutorial.holds(key: string, phase: Phase): boolean` = `HeldToasts[key] == true and not toastAllowed(phase)`.
2. `OfferRotation.GateState` gains `afterTutorial: boolean?` and `toastOpen: boolean?`. In `gate`, right after the `"Tutorial"` check: `if s.afterTutorial == true then return "AfterTutorial" end`; right before `return "Show"`: `if s.toastOpen == true then return "Toast" end`. `CommunityBoost.PopupState` gains the same two optional fields and passes them to `OfferRotation.gate`.
3. `UiTheme.toastSeconds(text: string): number` = `math.clamp(2 + 0.35 * words, 3, 5.5)`, words = tokens with a letter after removing `%` specifiers (same rule as `Localization_Test` line 10).
4. `UiKit` (client):
   - `UiKit.setTutorialDoneAt(t: number)` / `UiKit.tutorialDoneAt(): number?` (module-local value, nil at start).
   - `UiKit.postTutorialPhase(): PostTutorial.Phase` = `PostTutorial.phase(LocalPlayer TutorialStep, tutorialDoneAt(), os.clock())`.
   - `UiKit.centreToastShown(): boolean`: `PlayerGui.ChristmasMarketNotifications.Toast` exists and is `Visible` (FindFirstChild chain, false when missing).
   - `UiKit.markPopup(name: string)` appends `{ name = name, at = os.clock() }` to a list capped at 30 (drop the oldest); `UiKit.popupLog()` returns a copy.
5. `Tutorial.client.lua`, in the `TutorialStep` handler: when `lastStep` was an active step and the new step is `"Done"` or `"Skipped"`, call `UiKit.setTutorialDoneAt(os.clock())` and `UiKit.markPopup("done")`. `doneUntil` stays Done-only as today.
6. `WorldLabels.client.lua`:
   - `showToast`: `local seconds = UiTheme.toastSeconds(text)`; fade at `seconds - 0.2`, hide at `seconds` (replaces 2.8 and 3); call `UiKit.markPopup("toast:" .. (key or "?"))`.
   - Notify handler: if `PostTutorial.holds(message.key, UiKit.postTutorialPhase())`, store `{ key, args }` in `heldToast` (one slot; a newer held toast replaces it) and return. A loop (`task.wait(0.5)`) shows `heldToast` once `toastAllowed` is true and `UiKit.centreToastShown()` is false, then clears it.
   - Studio hook `"popuplog"`: `{ ok = true, phase = UiKit.postTutorialPhase(), doneAt = UiKit.tutorialDoneAt(), held = heldToast and heldToast.key, log = <popupLog with at made relative to doneAt, rounded to 0.1 s> }`.
7. `UiController.client.lua`: in `setGoalShown` when the card turns visible (was hidden), `UiKit.markPopup("goal")`. Nothing else here (the goal card already waits for the hint bar and hides under a toast).
8. `QuestPanel.lua` `checkAutoOpen`: after the `"Tutorial"` branch add `elseif not PostTutorial.popupAllowed(UiKit.postTutorialPhase()) then autoOpenState = "AfterTutorial"`; when it opens, `UiKit.markPopup("daily")`.
9. `OfferPopup.client.lua` `currentGate` passes `afterTutorial = not PostTutorial.popupAllowed(UiKit.postTutorialPhase())`, `toastOpen = UiKit.centreToastShown()`; on show `UiKit.markPopup("offer")`. `CommunityPopup.client.lua` `currentGate` passes the same two fields; on show `UiKit.markPopup("community")`. Its header comment names 4 min and the base-chat ruling.
10. `StarterBoostService` is not changed (its `ToastGapSeconds` stays; the client hold decides the order for new players; profiles already past the tutorial get the toast at once).

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `PostTutorial_Test.lua` | phases | Stock → Tutorial; Done with nil doneAt → Free; Done at t = 0, 4.9, 5, 10.9, 11, 16.9, 17 → Done, Done, Goal, Goal, Toast, Toast, Free; Skipped behaves like Done |
| `PostTutorial_Test.lua` | holds | starterBoostToast held in Tutorial, Done, Goal; not in Toast, Free; `welcomeGiftToast` never held |
| `PostTutorial_Test.lua` | timing matches the bar | `Timing.goalAt == UiTheme.TutorialBar.doneSeconds` |
| `OfferRotation_Test.lua` | after tutorial and toast | `afterTutorial = true` → "AfterTutorial" (after "Tutorial"); `toastOpen = true` → "Toast" only when every other check passes; fields nil → old results |
| `CommunityBoost_Test.lua` | forwards the new gates | Waiting before 240 s with the config value; then "AfterTutorial" and "Toast" forwarded |
| `UiTheme_Test.lua` | toast seconds | 1 word → 3; "Double cash for 30 minutes!" (4 words) → 3.4; 8 words → 4.8; 20 words → 5.5 |
| `VipGuestService_Test.lua` | (unchanged) | Still green with 300 (uses the config value) |

## Playtest (Studio, via playtester)
Runner step **120 POST_TUTORIAL_ORDER** in `Steps/AuditFix.lua` (needs `"02a"`; full mode, budget 120 s): delete and create save T (`ctx.SAVE_T`, like step 118), play it, expect step Stock; fire `Remotes.Notify:FireClient(R, { key = "starterBoostToast" })`; send `Tutorial.Skip`; wait 25 s; the step passes on the server part and sets ServerStorage `PlaytestPopupLogReady = true`.
1. While step 120 waits, the playtester reads hook `popuplog` at about 2 s after the skip → `phase` "Done" or "Goal", `held` = "starterBoostToast".
2. After the step: hook `popuplog` → log order `done`, `goal` (at ≥ 5.0), `toast:starterBoostToast` (at ≥ 11.0); any `daily`, `offer` or `community` entry has at ≥ 17.0; no `toast:*` entry between `goal` and 11.0.
3. Hook `goalcard` read while the starter toast is up → `visible` false.
4. Steps 119 and 119b (combined run) still PASS.

## Acceptance
- Checks: `lune run tools/check.luau` green (stylua, selene, headless, rojo build); test count = previous count + the new cases.
- At Done the order is completion text, goal card, starter toast, then daily, offers, community; never two at once.
- VIP first offer 300 s after Done; community pop-up at 240 s play time, after the tutorial, only with no window and no toast, at most once per session.
- Every centre toast stays `toastSeconds(text)` seconds.

## Out of scope
New texts (1b-1f), the goal line (1c), the VIP interval, the community reward, the welcome-gift toast timing.

## Amendment 1 (planner-high 2026-12-07: step 8 never re-checks)
`QuestPanel.checkAutoOpen` runs only on attribute or window changes, so after `"AfterTutorial"` nothing calls it at the Free phase. Decision: option (a).
1. In the `"AfterTutorial"` branch schedule one re-check: `local doneAt = UiKit.tutorialDoneAt()`; if `doneAt ~= nil` and no re-check is pending (local `afterTutorialPending` flag, cleared when it fires), `task.delay(math.max(0, doneAt + PostTutorial.Timing.freeAt - os.clock()) + 0.1, function() afterTutorialPending = false; afterTutorialCheck = true; checkAutoOpen(); afterTutorialCheck = false end)`.
2. The open is logged by cause: `UiKit.markPopup(if afterTutorialCheck then "daily:afterTutorial" else "daily:load")` (replaces `"daily"` in step 8). Offers and the community pop-up keep `"offer"`/`"community"`.
3. Step 120 (playtest 2): the log entry for the daily panel must be `daily:afterTutorial` with at ≥ 17.0 when `DailyClaimable` was true at the skip (the step records it in its result detail); a `daily:load` entry after the skip is a FAIL; with `DailyClaimable` false no daily entry is expected.
4. Headless: none new (client timing); step 120 proves it.

