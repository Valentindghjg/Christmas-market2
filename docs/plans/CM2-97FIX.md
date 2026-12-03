# CM2-97FIX — Step 97 APPEAL_STATS flakes on a game-day rollover

Written by: `planner-high` (Opus 5.5, medium). Implemented by: `implementer` (tier S). Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Steps 97 `APPEAL_STATS` and 100 `DECOR_SIGHTSEERS` no longer fail when the save's game day rolls over while they run, and a rollover, if it ever happens anyway, fails with a clear message instead of a wrong count.

## Source of truth
CM2-50 full Studio regression on origin/main 17c40bf: `FAIL 97 APPEAL_STATS | soldToday 1, expected 147`; re-run of 97 alone PASS. Plans `docs/archive/plans/CM2-35a.md` (sales stats per game day), CM2-35c (decor counters per day), CM2-G12a (day cycle).

## Root cause (analysis, settled for this plan)
- `SalesStats.summary` (`src/shared/SalesStats.lua`) reports `soldToday` from the entry whose `day == state.dayCycle.day`; `noteSale` appends a new entry when the day is newer than the last one. Per-day stats resetting at the rollover is intended (CM2-35a), not a bug.
- The day cycle runs on real time for every loaded save (`main.server.lua`, `tickDayAll` each 1 s; one day = `DaySeconds 720 + NightSeconds 360` = 1080 s). `advanceClock` (the business clock offset) does not move it. Only `preflight` (run start) and step 60 (`setDay elapsed 0` at its end) reset `elapsed`; a full run lasts several game days, so step 97 starts at an arbitrary point in R's day.
- Step 97 reads `soldBefore` (146) through `setAppeal`, then waits for a sale (poll up to `120 + BrowseMaxSeconds` s) and reads again. The day rolled over inside that window: the one new sale created the new day's entry, so `soldToday = 1 = delta`. No other path gives exactly 1: a clock set back keeps `soldToday` unchanged (`entryFor` writes to the last entry), no save is reloaded between the two reads (the rejoin comes after the check), and a failed save never touches in-memory state. Status: suspected with strong evidence (the value matches only this path); the new day check below proves it if it recurs.
- Re-running 97 alone passes because `preflight` sets `elapsed = 0` minutes before.
- Same latent flake: step 100 compares `sightseersToday`, `visitsToday`, `tipsToday` across sightseer visits (`Steps/Sightseers.lua` ~lines 178-251).

## Not a game bug; no stat loss
- No player stats are lost: per-day counters start at 0 on a new game day by design; `totalSold`, `soldBySpecies`, `days` history are untouched.
- Step-62 `DataStoreService: AccessForbidden ... UpdateAsync, ChristmasMarket2_CompanyState_v1`: this is the main save store, written by an autosave/flush of R or S that happened to run during step 62 (step 62 itself only touches the leaderboard stores). It is not a test targeting a forbidden store on purpose. One printed line means one failed attempt; `PersistenceService:_retry` (3 attempts, back-off 1 s, 2 s) retries, and `CompanyStateService` keeps the session dirty on a failed save, so the next save writes the same state; all later rejoin steps passed. Treat it as a transient Roblox/Studio DataStore response, not a defect; record it in the playtest report. If it recurs in two more full runs, open a ticket to log the failing key and attempt count.
- `DataStore request was added to queue ... Key = profile:...` x3: per-key write throttling from the runner's frequent flush/rejoin; expected in a full run.
- SessionLocked at step 28: expected (the step tests it).

## Implementer tier
Tier: S. Reason: test-runner change only (two playtest steps and one headless case); the cause is settled above; no change to save schema, money, inventory, purchases or remotes.

## Skill checks
- roblox-collaboration-mode: done means verified; never claim a Studio run that did not happen (PROGRESS records only real evidence).
- roblox-tooling: Rojo repo is the source of truth; `stylua --check` and `selene` stay clean on `tests`; CI judges by parsed counts (expected headless count = previous + 1).

## Files
| File | New/Change | Purpose |
|---|---|---|
| `tests/studio/Playtest/Steps/Progression.lua` | Change | step 97 pins the morning and checks the day is unchanged |
| `tests/studio/Playtest/Steps/Sightseers.lua` | Change | step 100 pins the morning |
| `tests/studio/Cases/SalesStats_Test.lua` | Change | headless case: a rollover starts today's count anew |

## Data and config
None. No schema, config or server change.

## Steps
1. `Progression.lua`, `appealStatsStep`: directly after `local first = snap(R.userId)` and its three checks, add
   ```lua
   -- CM2-97FIX: the day runs on real time (1080 s); start at the morning so no rollover splits soldToday.
   call("setDay", { userId = R.userId, elapsed = 0 })
   ```
2. Same function: after `local soldBefore = analytics.stats.soldToday` add `local dayBefore = analytics.stats.day`. After the second `analytics = setAppeal(100)` and `local now = snap(R.userId)`, before the soldToday check, add
   ```lua
   check(
       analytics.stats.day == dayBefore,
       string.format("game day rolled over during the step: %s -> %s", tostring(dayBefore), tostring(analytics.stats.day))
   )
   ```
   and change the soldToday failure text to `string.format("soldToday %s, expected %d (day %s)", tostring(analytics.stats.soldToday), soldBefore + delta, tostring(analytics.stats.day))`.
3. Update the CM2-35a header comment of `Progression.lua` (line ~17-20): append "R's clock is set to the morning first (CM2-97FIX)".
4. `Sightseers.lua`, `body()`: directly after `call("npcReset", nil)` (line ~147) add
   ```lua
   -- CM2-97FIX: start at the morning so no day rollover resets the per-day counters mid-step.
   call("setDay", { userId = R.userId, elapsed = 0 })
   ```
   No other change in that file (step 100 has no day field in `decorStats`; the pin is enough, its run stays far below 1080 s).
5. `SalesStats_Test.lua`: add after the "clock set back" case
   ```lua
   t.test("rollover starts today anew", function()
       local state = newState(7)
       SalesStats.noteSale(state, "FrasierFir", 10)
       SalesStats.noteSale(state, "FrasierFir", 10)
       state.dayCycle.day = 8
       SalesStats.noteSale(state, "FrasierFir", 10)
       local summary = SalesStats.summary(state)
       expect.equal(summary.day, 8)
       expect.equal(summary.soldToday, 1)
       expect.equal(#state.salesStats.days, 2)
       expect.equal(state.salesStats.days[1].sold, 2)
       state.sales = 3
       expect.equal(SalesStats.summary(state).totalSold, 3)
   end)
   ```
   (`setDay` accepts `elapsed = 0`; `call` already fails the step on a non-ok response.)

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `tests/studio/Cases/SalesStats_Test.lua` | rollover starts today anew | new day's soldToday 1, old day kept with 2, totalSold from `state.sales` |

## Playtest (Studio, via playtester)
Studio test now (step 97 was a failing full-run step; not queued).
1. `runPlaytest {mode = "full", only = {"97", "100"}}` (prerequisites auto-added): both PASS; 97's detail line unchanged in form.
2. Console: no `game day rolled over` failure. (A forced rollover cannot be reproduced through the runner: `preflight` resets `elapsed` at run start.)
3. Confirmation of the flake fix: the next full run (end of the current hasseln run, or CM2-50 re-run) shows `97 APPEAL_STATS` and `100 DECOR_SIGHTSEERS` PASS; record any `AccessForbidden` lines with their step number.

## Acceptance
- Checks: `lune run tools/check.luau` passes (stylua, selene, headless, rojo build); headless count = count before this change + 1, all passed.
- Steps 97 and 100 PASS in Studio (`only = {"97","100"}`, full mode).
- Step 97 fails with "game day rolled over during the step" rather than a wrong soldToday if a rollover ever occurs.

## Out of scope
- Any server change to `SalesStats`, `DayCycle` or `PersistenceService`.
- Changing the inconsistency for a clock set back (sale lands on the last entry while `summary` reads `byDay[today]`); only the test instrument `setDay {day}` can set the day back.
- Investigating `AccessForbidden` further unless it recurs (see above).
