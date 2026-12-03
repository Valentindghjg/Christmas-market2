# CM2-41CASH — Step 41 cash check: +1000 outside the sale

Written by: `planner-high` (Opus 5.5, medium), tier L. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Playtest step 41 (CHECKOUT_MANUAL) judges the manual checkout's money only by the checkout itself, so a legitimate grant the player triggers elsewhere during the step's NPC walk cannot fail it, while a real double payout still fails. The step also names any extra cash it sees, so the next anomaly has its cause in the log.

## Source of truth
- Failure: smoke on 14a33b4 + uncommitted SHOPSCROLL A1/A2 and GOALPOP b (client only), Studio 931473d7, viewport 1564x730: `FAIL 41 CHECKOUT_MANUAL | double trigger: cash 2789 -> 3859, expected +70` (+1070 = 70 + 1000). Later in the same session the save's three quest rows showed "Done (claimed)".
- `tests/studio/Playtest/Steps/Checkout.lua` phases 3-10; `CompanyStateService:snapshotForTest`; `BusinessState.record` (ledger `state.history`, `{kind, amount, at}`, at most `GameConfig.MaxHistoryEntries` = 100).

## Root cause (suspected, strongly; confirm with re-check R0)
**Verdict: test isolation, not a money bug.**

1. **Window.** `start = snap()` is taken at the end of phase 3, before the NPC walk (phase 4 polls up to 120 s + `BrowseMaxSeconds`), the rest check, the capture hold and the reach check. Phase 9 compares `afterFirst.cash` with that `start.cash`, so every cash change during one to three minutes of live play counts against the checkout.
2. **Every server cash write audited** (`grep "cash +="` in `src/server`, `src/shared`): sale (`Sale`), storm bonus and Cash Rush bonus (tied to the same sale, multiples of 70, cannot give 1000), electric-net bonus (on loading, a fraction of the price), decor tip (`TipMin` 5 .. `TipMax`), cocoa cup, sell-back (client action), migration and netting-box refunds (load time only, i.e. step 19, not 41), dev-product grants (no product grants 1000; CashPinecone is 1200), `grantReward` (Daily, Advent, WelcomeGift), `_claimQuest`, `_claimGoal`.
3. **Exactly 1000 is possible only by player claims:** Quest board 150 + 150 + 150 + bonus 550 (bonus unlocks once the three rows are claimed) = **1000**, matching the "Done (claimed)" rows; or ladder goal 7 (`HqLevel 2`, 1000); or Advent door 7 (not before Dec 7 UTC); or Daily day 2 doubled (needs a group, `GroupId` 0). The quest sum is the most likely; the save accrues quest progress over today's many smoke runs (orders, sales, Small sales).
4. **No grant fires by itself.** `Quest.Claim`, `Goal.Claim`, `Daily.Claim`, `Advent.Open` are sent only from `UiKit.onActivated` handlers (QuestPanel claim buttons, daily button, Advent doors, the goal card). `onActivated` binds `GuiButton.Activated`; no client code sets `GuiService.SelectedObject`, so no gamepad/Enter activation without a press. The Quests auto-open (CM2-SPAWNPOP, 5 s after CompanyReady), the Welcome card (7 s) and the GOALPOP b `setGoalShown` change only show or hide UI; ReturnHooks sends only `Company.GetSummary`; the Studio hooks `goalcard`, `questbadge` do not claim. The Studio `press` hook could, but only when a caller names the button.
5. **Idempotent server side:** `QuestBoard.claim` refuses a claimed slot, the bonus is locked until slots 1-3 are claimed, `GoalLadder.claim` needs `step == current + 1`, both run inside the company critical section behind the request ledger (`DuplicateRequest`), covered by `CompanyStateService_Test` "Quest.Claim pays once" and "Goal.Claim pays once".
6. **Likely trigger:** real clicks in the game viewport during the step (the Studio window was restored from 1x1 this session; the playtester or owner clicked in the game while Quests was open). The step passed in every earlier run today, consistent with an input-dependent, not a code-dependent, cause.

If R0 shows a reward entry **without** a client request at that time (no click, no `press`), stop: the verdict flips to a real bug and this plan is replaced.

## Implementer tier
Tier: L. Reason: money check of a playtest with a cause confirmed only after R0, plus a change to `CompanyStateService:snapshotForTest` (money service, test-only read).

## Skill checks
- roblox-tooling: Rojo files are the source of truth; no Studio-only edits; checks in check mode (stylua --check, selene).
- roblox-security: the server stays authoritative; the snapshot is a read-only copy (no references to live tables leak to the caller; clone each entry).
- Playtest rules (CLAUDE.md): never claim a Studio run that did not happen; print only failures and the summary.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/server/Services/CompanyStateService.lua` | Change | `snapshotForTest` adds `historyTail` |
| `tests/studio/Playtest/Steps/Checkout.lua` | Change | narrow money windows in phases 9 and 10, NOTE on foreign cash |
| `tests/studio/Cases/CompanyStateService_Test.lua` | Change | one assertion block for `historyTail` |

## Data and config
No config, no schema change. New snapshot field only: `historyTail: { {kind: string, amount: number, at: number} }`, the last `HISTORY_TAIL = 12` entries of `state.history` in ledger order (oldest first), each a fresh table.

## Steps
1. `CompanyStateService.lua`: file-local `local HISTORY_TAIL = 12` near the other locals. In `snapshotForTest`, before the `return`, build `historyTail`: `for index = math.max(1, #state.history - HISTORY_TAIL + 1), #state.history do local e = state.history[index]; table.insert(historyTail, { kind = e.kind, amount = e.amount, at = e.at }) end`. Add `historyTail = historyTail, -- CM2-41CASH` to the returned table.
2. `Checkout.lua` phase 9 ("9 double"): right after `teleport(counterPart())` and before the `responses` loop, `local before9 = snap(R.userId)`. Replace the cash check with `afterFirst.cash == before9.cash + p1`, message `string.format("double trigger: cash %d -> %d, expected +%d", before9.cash, afterFirst.cash, p1)`. The sales check stays on `start.sales` (sales change only through sales).
3. Phase 10 ("10 second"): right before `prompt("checkout", 0)` (after `p2` is read), `local before10 = snap(R.userId)`. Cash check becomes `final.cash == before10.cash + p2`, message `string.format("second checkout: cash %d -> %d, expected +%d", before10.cash, final.cash, p2)`. The sales check (`start.sales + 2`) stays.
4. Phase 10, after the final checks: drift note. `local foreign = final.cash - start.cash - p1 - p2`; if `foreign ~= 0`, `emit("NOTE 41 cash outside the checkouts " .. foreign .. ": " .. tail)`, where `tail` is the entries of `final.historyTail` whose `kind` is not `"Sale"`, formatted `kind .. " " .. amount` joined with `", "` (`"none in tail"` if empty). A NOTE, not a FAIL (a legitimate grant).
5. File header comment of the step (where 41 is described, if any; else above `checkoutStep`): one line "CM2-41CASH: money is compared against a snapshot taken just before each checkout; cash from other sources during the walk is a NOTE."

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `CompanyStateService_Test.lua` | extend "Goal.Claim pays once" (after the first successful claim) | `local tail = service:snapshotForTest("personal:42").historyTail`; `tail[#tail].kind == "GoalReward"`, `tail[#tail].amount == 150`; `#tail <= 12`; mutating `tail[#tail].amount = 0` leaves `state.history[#state.history].amount == 150` (copy, not reference) |

Expected count: baseline unchanged (assertions added to an existing test).

## Playtest (Studio, via playtester)
R0 (diagnostic, read-only, before syncing the fix; works now on the same save): in the Server data model, `StudioTestHook:Invoke("snapshot", <player userId>)` (the existing command) and record `quests.period`, `quests.claimed`, `onboarding.goalStep`, `cash`. Expected: `claimed` = `{true, true, true, true}` (three rows plus bonus = 1000) for the current period, or `goalStep >= 7` (goal 7 = 1000). Record which; if neither, say so (the cause stays open, R2's NOTE will name it next time). Do not change any state.
R1. Smoke ×3 in a row (`runPlaytest {mode="smoke"}`), with no clicks in the game window during the runs: all steps PASS each time, step 41 in particular.
R2. Isolation proof, once: in the Server, `task.spawn` `runPlaytest {mode="smoke", only={"41"}, holdSeconds=20}`; at `HOLD 41` (phase 7, inside the window) press one claimable quest `ClaimButton` or the goal card through the client Studio `press` hook (a real player claim). Nothing claimable: record SKIP. Expected: step 41 PASS and a line `NOTE 41 cash outside the checkouts <n>: QuestReward 150` (or the claimed kind).
Record viewport size; a 1x1 viewport does not affect step 41 (server-only checks).

## Acceptance
- `lune run tools/check.luau` passes (stylua --check, selene, headless tests at baseline count, rojo build).
- R0 recorded (or SKIP with reason); R1 three smoke PASS; R2 PASS with the NOTE (or SKIP).
- A doubled checkout still fails phase 9 (the equality against `before9` is unchanged in strength).

## Out of scope
- No change to quest, goal, daily or advent claim logic (audited idempotent).
- No change to the Quests auto-open or Welcome timing (CM2-SPAWNPOP).
- Other playtest steps with long money windows: not touched; file a follow-up only if they fail the same way.

## Second item (no task): SHOPSCROLL R3 at Y 1062 vs "header top 1070"
Not a bug. `headerTops()` subtracts the list's `ClipInset` `UIPadding.PaddingTop` (`UiTheme.ClipInset`, at least 8): top = `header.AbsolutePosition.Y - (productList.AbsolutePosition.Y - CanvasPosition.Y) - insetTop()`. Scrolling to that value puts the header right under the inset, as Starter at Y 0 does. The playtester's 1070 left out the inset. The R3 expectation uses the same formula: `min(floor(header.AbsolutePosition.Y - productList.AbsolutePosition.Y + CanvasPosition.Y - ClipInset.PaddingTop.Offset), m)` ±1, so 1062 is a PASS.
