# CM2-25HANG — full run stalled at step 25 SAVE_SWITCH (diagnosis, runner liveness beat, stale own lock on delete)

Written by: `planner-high` (Opus 5.5, medium), 2026-12-03. Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
A stalled Studio run is told apart from a server hang within seconds, and a save whose only lock is a stale lock of this server's own job can be deleted. No gameplay change.

## Observation (CM2-50 full run on 46eac1e, 2026-12-03)
Steps 01-21 and 24 PASS; step 25 SAVE_SWITCH showed `PlaytestPhase = "25 start"`, `PlaytestCall = "saveAction"` unchanged for > 10 min; no hook-timeout line, no `WAIT` line, Studio responsive. Steps 22 LEAK_CHECK and 23 CLEANUP run last in the order (`RunPlaytest.lua` 380-381); they were not reached, not skipped.

## Root cause
**Verdict: test environment (suspected, not confirmed in Studio); not a save bug, not a hook bug.** This planner has no Studio MCP tools, so nothing was read live.

Evidence (code, `tests/studio/Playtest`):
1. `saveAction` is not in `QUICK_HOOK_COMMANDS`, so its limit is 180 s, not 60 s (`RunPlaytest.hookTimeout`). `Base.invoke` runs the hook in `task.spawn` and polls `task.wait(0.05)` against `os.clock()`; it clears `PlaytestCall` and raises "did not return within" at 180 s whatever the server does.
2. The step loop (`RunPlaytest.lua` 487-500) runs the step in its own thread and polls `task.wait(0.5)`: it prints `WAIT 25 30s ...` every 30 s, and at 600 s (`stepTimeout` full) prints TRACE/DIAG and FAILs the step.
3. Every server wait in the save path yields (`_enter` uses `_lockWait`, `_save` uses `task.wait`, unload uses `_wait`, DataStore calls yield). A server that only yields, even forever, cannot stop items 1 and 2.
4. A non-yielding server loop freezes the whole Studio process (server and client share the main thread) until the script timeout kills that thread; Studio was responsive.
5. So three independent timers on two threads all stopped: the server DataModel stopped resuming Luau threads while its attributes stayed readable. The known causes are a paused Play session (Pause button), a Script Debugger break (for example "Pause on exceptions: All" hitting a `pcall`ed DataStore or `check` error; DataStore queue warnings were present) or the runner's threads dying with their script. The owner may have used the Studio place by hand.

Not the cause:
- Slot limit: step 24 created "Playtest B" (+1 listed).
- Leftover "Reveal Test" lock: step 25 plays "Playtest B" and "Playtest A" only.
- Session lock from an earlier Play: the Studio job ID is the constant `"studio"` (`main.server.lua` 184), so an old lock counts as this server's own and `load` re-enters it.

**Secondary finding (real, minor, fixed here):** `PersistenceService:markDeleted` (around line 395) refuses `SaveActive` for **any** lock with `jobId == self._jobId`, even an expired one with no live session here. In Studio (constant job ID), a Play stopped before `release` leaves such a lock, and the save cannot be deleted until it is played and released again. That is the "Reveal Test" refusal (`4584569287_ae357a0eaa13adca`). Live: a server whose final save gave up keeps its own lock, so the owner cannot delete that save on that server until it closes. No data loss either way.

## Implementer tier
Tier: L. Reason: a session-lock rule in `PersistenceService` changes, and the cause of the stall is not confirmed.

## Skill checks
- roblox-data: session locks stay authoritative: a lock of another job that has not expired always refuses (`SaveInUse`). Only this server's own lock is relaxed, and only when it is expired and no live session holds it here.
- roblox-data: `UpdateAsync` transform stays pure and retry-safe; reset `refusal`/`info` at its start (already done).
- roblox-tooling: the new runner helper is a pure function tested headless; CI gates on counts.
- roblox-luau-core: no new yields inside the transform; `--!strict` types on the new helper.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/server/Services/PersistenceService.lua` | Change | `markDeleted`: own lock refuses only while held live or unexpired |
| `tests/studio/Cases/PersistenceService_Test.lua` | Change | 2 new tests |
| `tests/studio/Playtest/RunPlaytest.lua` | Change | `PlaytestBeat` attribute, `RunPlaytest.stallVerdict` |
| `tests/studio/Cases/Playtest_Test.lua` | Change | 1 new test |
| `docs/TEST_PLAN.md` | Change | 3-line "Stalled run" triage under the runPlaytest bullets (around line 84) |

## Data and config
No schema, config or string change. Constant in `RunPlaytest.lua`: `local BEAT_STALE_SECONDS = 5`.

## Steps
1. **`PersistenceService:markDeleted`**: replace the own-lock branch with:
   ```lua
   if type(session) == "table" and session.jobId == self._jobId
       and (self._sessions[companyId] ~= nil or (session.expiresAt or 0) > self._clock()) then
       refusal = "SaveActive"
       return nil
   end
   ```
   Take `self._clock()` once into a local before `_retry` and use it for this check, for `_lockedByOther` and for `_deletedAt` (today `_lockedByOther` already reads the clock). In the success branch also set `previous._session = nil` when `previous._session` is our own (expired) lock, so the tombstoned record carries no stale lock. Nothing else in the function changes; the other own-lock checks (`release`, `_clearLegacyLock`, `migrateLegacy`, the save path at 186/215/424/558) stay as they are.
2. **Runner liveness beat** (`RunPlaytest.lua`, `execute`): set `ServerStorage:SetAttribute("PlaytestBeat", os.clock())` before `task.spawn` of each step and in every iteration of the `while not done` loop, after `task.wait(0.5)`. `RunPlaytest.run` sets it to `nil` at both places where it clears `PlaytestPhase`.
3. **Pure helper** in `RunPlaytest.lua`:
   ```lua
   -- "idle" when no run is in progress, "stalled" when the beat is older than BEAT_STALE_SECONDS, else "running".
   function RunPlaytest.stallVerdict(status: any, beat: any, now: number): string
   ```
   `status ~= "running"` → `"idle"`; `type(beat) ~= "number"` or `now - beat > BEAT_STALE_SECONDS` → `"stalled"`; otherwise `"running"`.
4. **`docs/TEST_PLAN.md`**, after the line that starts runPlaytest (around line 84), add a bullet "Stalled run (CM2-25HANG)" that says:
   - The playtester reads `PlaytestStatus` and `PlaytestBeat` every check and compares the beat with `os.clock()` in the same server DataModel (`RunPlaytest.stallVerdict`).
   - `stalled` means the DataModel is not resuming threads, not a game hang. Read `workspace.DistributedGameTime` twice, 2 s apart (unchanged means the simulation is paused), take a screenshot for a debugger break or Pause, and report the run BLOCKED (environment) with these readings.
   - Then stop Play (the stuck run keeps `PlaytestStatus = "running"` and refuses new runs), start Play again and re-run the failed and later steps.
   - The Script Debugger's "Pause on exceptions" must be "Never" for runner runs.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `PersistenceService_Test.lua` | `deletes a save whose own lock expired` | record `_session = {jobId="job-a", expiresAt=50}`, clock 100, service "job-a" with no live session → `markDeleted` ok, `_deletedAt == 100`, `_session == nil`, cash kept |
| `PersistenceService_Test.lua` | `refuses a live own session even after expiry` | "job-a" loads SAVE_A (live in `_sessions`), then the stored `expiresAt` is set to 50 at clock 100 → `markDeleted` false, `SaveActive`, `_deletedAt == nil` |
| `PersistenceService_Test.lua` | existing `deletes only unlocked saves` | unchanged and still green (unexpired own lock `expiresAt = 1000` → `SaveActive`; other job → `SaveInUse`) |
| `Playtest_Test.lua` | `stallVerdict tells a stalled run apart` | `("done", nil, 10)` → idle; `("running", 10, 14)` → running; `("running", 10, 15.5)` → stalled; `("running", nil, 1)` → stalled |

Use the file's existing `service(store, job)`/`copyingStore()` helpers; the clock in `service` is the one the existing test uses (`_deletedAt` 100). If `service` fixes the clock at 100, set `expiresAt` relative to it as above.

## Playtest (Studio, via playtester)
Now (saves are touched). Fresh Play session on the new build, R on "Playtest A".
0. Before the run: Script Debugger "Pause on exceptions" = Never (screenshot); `RunService:IsRunning()` true.
1. `StudioTestHook:Invoke("saveAction", {userId = R, action = "Save.Delete", payload = {saveId = "4584569287_ae357a0eaa13adca", confirmName = "Reveal Test"}})` → `ok == true` (or `SaveNotFound` if the owner already removed it; then record that and skip). "Reveal Test" is no longer in `saves(R)`.
2. `runPlaytest {mode = "full"}`; while it runs, a check reads `stallVerdict(PlaytestStatus, PlaytestBeat, os.clock())` = `running` at least once during step 25. Expected: step 25 PASS ("same plot …, A cash … kept, B cash …"), 22 and 23 PASS, the summary as in the CM2-50 baseline (107/108 on 17c40bf, 97 since fixed by CM2-97FIX).
3. If step 25 stalls again: follow the TEST_PLAN triage; if `stallVerdict` is `running` while `PlaytestCall` stays `saveAction` past 180 s, the cause is in the runner thread itself. Then record `debug.traceback` via the hook `diagnose` with `{R.userId}`, report FAIL, and the planner amends this plan (cause then real, tier L stays).

## Acceptance
- `lune run tools/check.luau` green; test count = previous + 3 (2 Persistence, 1 Playtest).
- Studio: playtest steps 1-2 PASS on the same build; the report names the build SHA.
- No change to other lock checks; reviewer greps that `_lockedByOther` and `load` are untouched.

## RC10
Does not block RC10 as a product defect: no save hangs in the code path, and the delete fix is minor (no data loss). RC10 still needs a green CM2-50 full run, so playtest step 2 (the full re-run) is the gate. If the fix is not green by the freeze, re-run the full run on `main` without it. Steps 0 and 3 still apply.

## Out of scope
- A unique Studio job ID per Play session: it would turn every stale Studio lock into `SaveInUse` for `SessionLockSeconds` and slow test runs.
- Changes to `release`, `load`, unload retries or DataStore budget handling.
- The runner cannot detect a paused DataModel from inside; the beat is read from outside.
