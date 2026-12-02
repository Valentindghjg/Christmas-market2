# CM2-SKINRETRY — Skins keep retrying in the background

Rule: everything below is decided; if something is missing, the implementer stops and reports.

## Goal
Failed UI skin pieces keep retrying slowly (capped backoff) until they load; open UI swaps to the art without a rejoin.

## Source of truth
Backlog CM2-SKINRETRY (a)-(d); DECISION_LOG 2026-12-02 "owner: release plan"; archive DECISION_LOG 2026-11-26 "CM2-ASSETWARN closed as engine noise".

## Implementer tier
Tier: M. Reason: client state machine and scheduling across three modules; no save, money or remote change.

## Skill checks
- luau-patterns: every listener has a cleanup owner (owner `Destroying` removes it); no duplicate registration per control.
- luau-patterns: one scheduled round at a time; `task.delay`/`task.cancel`, no legacy `wait()`.
- luau-patterns: `Success` stays distinct from `TimedOut`/other statuses.
- performance: bounded request rate (round cap 300 s, only not-ready pieces); no per-frame work.
- gui: flat look stays complete while a piece is missing; never a blank control.
- luau-core: `--!strict`; no reliance on dictionary order in tested results.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/SkinPreload.lua` | Change | slow phase, `isComplete`, `takeNewlyReady`, `roundTimeout`, `shouldWarn`, `forceFail` |
| `src/client/UiSkins.lua` | Change | round scheduler with slow phase, permanent owned listeners, Studio force hook |
| `src/client/UiKit.lua` | Change | pass owners to `onReady`; `skinWith` registers once per target; hook action `skinsretry` |
| `tests/studio/Cases/SkinPreload_Test.lua` | Change | 4 changed, 7 new tests |
| `docs/TEST_PLAN.md` | Change | step 5 |

## Data and config
`SkinPreload.Defaults` (PROVISIONAL):
`{ maxAttempts = 3, attemptTimeout = 10, retryDelays = { 4, 15 }, slowDelays = { 30, 60, 120, 300 }, slowAttemptTimeout = 30 }`.
`Config` type gains `slowDelays: { number }`, `slowAttemptTimeout: number`. Delays after rounds 1..8: 4, 15, 30, 60, 120, 300, 300, 300 (cap = last entry). Empty `slowDelays` = no slow phase.
`State` gains `newlyReady: number` (0) and `warned: boolean` (false). `Report` gains `complete: boolean`. `done` = `settled` (fast phase over). `failed` = not loaded after the fast phase, still retried.

## Steps
1. `SkinPreload` (pure, no clock):
   - `isComplete(state): boolean` true when every name is `ready` (true for an empty list).
   - `beginRound(state): {string}`: `{}` if `isComplete`; else `round += 1`, `answered = {}`, returns the sorted names whose status is not `ready` (pending in the fast phase, failed in the slow phase). The `settled` early return goes.
   - `record(state, name, round, result): boolean`: unknown name or status `ready` → false. `"Success"` in any round and any phase → status `ready`, reason nil, answered, `newlyReady += 1`, true. Else only if `round == state.round`: set reason, answered, true; else false. Status stays `pending`/`failed`.
   - `roundComplete`: every not-ready name answered.
   - `endRound(state): number?`: unanswered not-ready names get reason `"TimedOut"`. Then in this order: none open → `settled = true`, return nil; not settled and `round < maxAttempts` → `retryDelays` as today; not settled and `round >= maxAttempts` → open names become `failed`, `settled = true`, return `slowDelays[1]` (nil if empty); settled → `slowDelays[math.min(round - maxAttempts + 1, #slowDelays)]` (nil if empty).
   - `roundTimeout(state): number`: `attemptTimeout` while `round <= maxAttempts`, else `slowAttemptTimeout`.
   - `takeNewlyReady(state): number`: returns `newlyReady`, resets it to 0.
   - `shouldWarn(state): boolean`: true once, when `settled`, not `warned` and at least one name `failed`; sets `warned = true`.
   - `forceFail(state, reason: string): number`: every `ready` name → `failed` with that reason; `settled = true`; `round = math.max(round, maxAttempts)`; returns how many changed. `warned` is not reset.
   - `report`: add `complete = isComplete(state)`. Header comment: describe the slow phase.
2. `UiSkins`:
   - Listeners: `listeners: { [number]: () -> () }`, `nextListenerId`. `UiSkins.onReady(fn: () -> (), owner: Instance)`: register `fn` under a new id, `owner.Destroying:Once(function() listeners[id] = nil end)`; if `state.settled`, also `task.spawn(fn)` at once. Listeners are never cleared in bulk. `fire()` spawns every listener.
   - Scheduler (replaces the `while true` loop): locals `roundActive = false`, `pendingThread: thread? = nil`, `forceSoon = false`. `runRound()`: `pendingThread = nil`; `names = beginRound`; if empty → return; `roundActive = true`; preload each name (unchanged `preloadOne`); wait while not `roundComplete` and `os.clock() < deadline` (`deadline = os.clock() + SkinPreload.roundTimeout(state)`, `task.wait(0.1)` as today); `local wasSlow = state.round > state.config.maxAttempts`; `delay = endRound`; `newly = takeNewlyReady`; `roundActive = false`; if `RunService:IsStudio() and SkinPreload.shouldWarn(state)` → warning (step 3); fire if `not wasSlow or newly > 0`; if `delay == nil`: Studio-only `print` of the recovery line when `wasSlow`, return; else `schedule(if forceSoon then FORCE_DELAY else delay)`, `forceSoon = false`. `schedule(d)`: cancel `pendingThread` if set, `pendingThread = task.delay(d, runRound)`. `UiSkins.start()`: as today (empty → `fire()` + return), then `task.spawn(runRound)`.
   - `FORCE_DELAY = 5` (seconds).
   - `UiSkins.studioForceRetry(): { [string]: any }`: not Studio → `{ ok = false, errorCode = "NotStudio" }`; not started → `{ ok = false, errorCode = "NotReady" }`; else `n = forceFail(state, "Forced")`, `fire()`, then if `roundActive` → `forceSoon = true`, else `schedule(FORCE_DELAY)`; return `{ ok = true, failed = n }`.
   - Update the header and `onReady` comments.
3. Strings (developer log, not player text, no Localization key):
   - warn: `"[UiSkins] %d of %d skin pieces failed after %d attempts, flat look, retrying in the background: %s"` (same args and list limit as today).
   - print: `"[UiSkins] all %d skin pieces loaded after %d rounds (background retry)"` (total, round).
4. `UiKit`:
   - `skinWith` (line ~694): condition becomes `if piece and not value.waiting then`; the listener no longer resets `value.waiting` (now means "listener bound"; keep the name). Owner `target`.
   - Pass owners to the other `onReady` calls: ~1152 `target`, ~1229 `target`, ~1282 `target`, ~1358 `badge`, ~1514 `target`, ~1644 `frame`, ~1886 `title`, ~1992 `button`, ~2156 `frame`, ~3160 `button`.
   - `studioHook`: `elseif action == "skinsretry" then return UiSkins.studioForceRetry()`.
5. `docs/TEST_PLAN.md` line "UI skins (CM2-UISKIN)": add field `complete`; `Invoke("skinsretry", "")` marks loaded pieces failed, retries after 5 s.
6. 203785492 (ticket (c)): no code change. Repo grep outside docs: 0 hits. Source (DECISION_LOG 2026-11-26): engine/Studio noise (0 hits in Edit/Play scans; shows before project scripts run). PROGRESS states that plus step 4's line count.

## Tests (headless)
All in `tests/studio/Cases/SkinPreload_Test.lua`.
| Test name | Asserts |
|---|---|
| defaults (changed) | also `#slowDelays == 4`, values 30, 60, 120, 300; `slowAttemptTimeout == 30` |
| empty list settles at once (changed) | also `isComplete` true, `report.complete` true |
| bounded retry then failed (changed) | `delays[3] == 30`; `report.done` true, `report.complete` false, failed `"a"` |
| settled: late success still loads (replaces "settled ignores records") | after 3 failed rounds: `record("a", 3, "Success")` true, ready, `complete` true; a `Failure` for an old round returns false |
| slow schedule backoff and cap | one piece failing rounds 1..8: delays 4,15,30,60,120,300,300,300 |
| slow round retries only failed pieces | a ready in round 1, b fails 3 rounds → `beginRound` = `"b"`, round 4 |
| stops once all loaded | b `Success` in round 4 → `endRound` nil, `beginRound` `{}`, `report.complete` true |
| newly ready counted once per swap | `takeNewlyReady` 1 then 0; second `Success` for the same name returns false, count stays 0 |
| round timeout per phase | `roundTimeout` 10 in rounds 1-3, 30 in round 4 |
| warning once | after the fast phase with a failure `shouldWarn` true, then false; after `forceFail` still false; all-ready settle → false |
| forceFail sends ready pieces to the slow phase | all ready → `forceFail(state, "Forced")` returns 2, failed `"a,b"`, reason `Forced`, `complete` false, next `beginRound` returns both at round `maxAttempts + 1` |

## Playtest (Studio, via playtester)
Studio now (owner-reported bug, RC9). Smoke run plus:
1. Play; poll `StudioUiHook:Invoke("skins", "")` until `done`; record `ready/total`, `complete`. If `failed > 0` (natural timeout): Output shows the new warn text once; poll every 60 s up to 10 min and record `ready` over time (informational).
2. With `complete` true: `Invoke("skinsretry", "")` → `ok` true, `failed == total`. Within 2 s `skins` shows `complete` false; screenshot of the HUD rail: flat look (no blank controls).
3. Within 45 s: `skins` → `complete` true, `ready == total`; screenshot: illustrated icons back without a rejoin; Output has the "all N skin pieces loaded … (background retry)" line once and no new warn line. No asset loads at all this session → steps 2-3 BLOCKED, not FAIL.
4. Count `rbxassetid://203785492` lines in this Play session; ≤ 6 = known noise (DECISION_LOG 2026-11-26), more = report.

## Acceptance
- `lune run tools/check.luau` PASS, tests 1115/1115 (baseline 1108 + 7 new); `ui_scan`/probe 0.
- Fast phase unchanged (≤ 49 s); failed pieces retry at 30/60/120/300 s (cap) until loaded; loaded pieces never re-requested; slow rounds fire listeners only when a piece loaded; warning once (Studio).
- Studio smoke PASS and steps 1-4 as above; PROGRESS names the 203785492 source.

## Out of scope
Why Studio fetches time out; `UiAssets` ids; batching PreloadAsync; the owner's live check (6).
