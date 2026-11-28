# CM2-HANG41 — Playtest hangs after 19 REJOIN in 41 CHECKOUT_MANUAL (diagnose, then fix)

Written by `planner-high`; implemented by `implementer-opus`; playtested by `playtester`; reviewed by `reviewer` (skill `cm2-task`). Everything below is decided. If something is missing, the implementer stops and reports.

## Goal
No run can go silent: every wait reachable from step 41 is bounded. Each bound ends in a FAIL that names the hook command and the sub-step. A heartbeat prints every 30 s. perfProbe and runPlaytest cannot overlap. One Studio run (Phase B) then names the cause; Phase C applies the matching row. Blocks CM2-RC6.

## Source of truth
The task message (PASS 19, then 8 min silent; perfProbe called during runs; save revision about 10452 persists across Play sessions). TEST_PLAN "Studio playtest" (smoke at most 180 s; output lines).

## Implementer tier
Tier: L. Reason: bug of unknown cause; bounds the company session critical section (`CompanyStateService:_enter`) and its unload path.

## Skill checks
- luau-patterns: every wait loop has a deadline; spawn and cancel deliberately; no legacy `wait()`.
- luau-core: `--!strict` stays; new functions typed.
- server-data: on a lock timeout fail closed; never save a possibly half-mutated record.
- tooling: stylua and selene check mode; Lune tests for every new pure function.
- collaboration-mode and studio-mcp: Play start, evaluate, evidence, Play stop; BLOCKED instead of claiming an unrun Studio test.

## Diagnosis facts (static, HEAD 129dcef)
1. `poll` (Base.lua:140-151) checks its deadline only between conditions. A condition blocked in a hook call blocks the poll.
2. The runner caps a step at 600 s (RunPlaytest.lua:50-58, 381-383), then prints TRACE, DIAG (5 s), CLEANUP (120 s) and SUMMARY, so a stall prints its SUMMARY 10 to 12 min after PASS 19. The 8-min observation and run 1 ("stalled for minutes, then finished") fit a hook call blocked for at least 8 min under that cap; run 3 was stopped before it.
3. Step 41 has no unbounded yield of its own. Only a hook call can block. Of the calls it makes, only the critical-section spin `_enter` can wait forever (`act`, `npcVisit`, `prompt`, `npcReset`). `snapshot`, `npcSnapshot` and `diagnose` take no lock.
4. Latent wedge: `_withSession` calls `tutorialAttribute` after `_enter` and outside its pcall (CompanyStateService.lua:285). An error there leaves `busy = true` forever.
5. perfProbe fills every plot with load NPCs (StudioTestService.lua:745-758), which explains run 2's FAIL 23 (customer still on the shadow plot). Nothing refuses a probe during a run.

### (a) Waits reachable from 41 and its wrappers
| # | File:line | Wait | Bound today |
|---|---|---|---|
| W1 | tests/studio/Playtest/Support/Base.lua:72-74 `invoke` (under call, snap, act, actOk, prompt, npcSnapshot, visit, advance, orderTrees) | `hook:Invoke` | none |
| W2 | Base.lua:140-151 `poll` | blocked condition | between conditions only |
| W3 | Steps/Checkout.lua:219-224 | 2 spawned `invoke("prompt")` | poll 3 s; threads may stay |
| W4 | Steps/Npc.lua:73-75 `npcVisit`; 303-334 `ensureDouglas` (326 `task.wait(10)`) | W1 per call | none per call |
| W5 | Support/Fixtures.lua:146-158 `withNpcCleanup`, 114-142 `resetCustomers`, 90-110 `expireOrders` | W1 per call | polls 8 s |
| W6 | RunPlaytest.lua:386-388, 395-397 (runner thread) | customersPaused, pauseCustomers | none; can block SUMMARY |
| W7 | RunPlaytest.lua:376-383 | step wait | 600 s in smoke |
| W8 | src/server/Services/StudioTestService.lua:1491-1497 | handlers run inline | none |
| W9 | src/server/Services/CompanyStateService.lua:265-270 `_enter` | `while session.busy do task.wait()` | none |
| W10 | CompanyStateService.lua:285 | fact 4 | wedges W9 |
| W11 | CompanyStateService.lua:302-305 `_save`; 396-398, 410 `unloadCompany` | `saving` spin; second unloader; `_enter` | none |
| W12 | src/server/Services/SaveSlotPicker.lua:642-644 `SaveSlotService:leave` | `while self._busy[userId]` | none |
| W13 | src/server/Services/PersistenceService.lua:63-75 `_retry` | 3 UpdateAsync tries | DataStore's own |

W11 (except line 410), W12 and W13 are reached only from CLEANUP (shadowLeave). The test-side bound covers them; their server code stays unchanged.

## Files
| File | Change |
|---|---|
| tests/studio/Playtest/RunPlaytest.lua | pure helpers, guard, smoke 300 s, runner invokes bounded, heartbeat, DIAG |
| tests/studio/Playtest/Support/Base.lua | bounded `invoke`, `PlaytestCall` |
| tests/studio/Playtest/Steps/Checkout.lua, Steps/Npc.lua, Support/Fixtures.lua | phases; stale-customer block in 41 |
| src/server/Services/CompanyStateService.lua | bounded `_enter`, holder record and warn, tutorial read in pcall, unload fail-closed |
| src/shared/GameConfig.lua | `SessionLockWaitSeconds` |
| src/server/Services/StudioTestService.lua | probe/run exclusion; diagnose fields |
| tests/headless/run.luau | ServerStorage stub Get/SetAttribute |
| tests/studio/Cases/Playtest_Test.lua, CompanyStateService_Test.lua, StudioTestHook_Test.lua | tests |
| docs/TEST_PLAN.md, docs/PROGRESS.md | Step 9 |

## Data and config
- `GameConfig.SessionLockWaitSeconds = 10` (PROVISIONAL), next to `SessionLockSeconds`. Sections never yield (line 276), so 10 s means a broken holder.
- No save schema change. No new error code: a lock timeout returns `CompanyUnavailable` (already localized).

## Steps
1. **RunPlaytest pure functions**, all exported:
   - `hookTimeout(command: string): number`: 400 for `npcLoadTest`. 60 for the set `snapshot npcSnapshot staffSnapshot act npcVisit npcGiveUp npcReset npcNextArrival prompt advanceClock pauseCustomers customersPaused clock visit setStaff setDay setProgression shopClearBoosts shopPasses diagnose respawn customerOrders`. 180 for anything else.
   - `heartbeatText(id: string, seconds: number, phase: any, call: any): string`: `"WAIT %s %ds phase=%s call=%s"`, with a nil phase or call shown as `none` and other values through `tostring`.
   - `heartbeatSeconds(mode: string): number`: 120 for soak, else 30.
   - `stepTimeout`: smoke 300, other values unchanged.
   - `guard(isStudio, isServer, hookPresent, status, probeStatus: string?)`: after AlreadyRunning, `probeStatus == "running"` gives `false, "ProbeRunning"`. `run` passes `ServerStorage:GetAttribute("PerfProbeStatus")`.
   - `execute` sets `ctx.hookTimeout = RunPlaytest.hookTimeout` before installing Support.
2. **Runner `execute`**:
   - `local function runnerInvoke(command: string, arg: any): (boolean, any)` spawns `pcall(hook.Invoke, hook, command, arg)` and waits at most `DIAG_WAIT_SECONDS` (5) in 0.1-s steps. It returns true and the response only when the call finished without an error. `collectDiagnosis`, `customersPaused` and `pauseCustomers` use it (W6).
   - Step wait loop, after each `task.wait(0.5)`: if the step is not done and the elapsed time ≥ `nextBeat` (starts at `heartbeatSeconds(mode)`), emit `heartbeatText(step.id, math.floor(elapsed), <PlaytestPhase>, <PlaytestCall>)` and add `heartbeatSeconds(mode)` to `nextBeat`.
   - A finished step whose FAIL detail contains `did not return within` (plain find) also emits `"DIAG " .. collectDiagnosis()` before `record`.
3. **Base.lua `invoke`**:
   - `limit = ctx.hookTimeout(command)`; set `ServerStorage` attribute `PlaytestCall = command`.
   - Spawn `ok, result = pcall(hook.Invoke, hook, command, arg); done = true`. While not done and under `limit`, `task.wait(0.05)`. A handler that does not yield finishes inside `task.spawn`, so the double trigger stays in one frame.
   - Clear `PlaytestCall`.
   - Not done: `error(string.format("hook %s did not return within %d s at %s", command, limit, tostring(<PlaytestPhase>)), 0)`. Not ok: `error(result, 0)`. Else return `result`.
4. **Phases** (`ctx.phase(text)` writes `"<id> <text>"`):
   - Checkout `checkoutStep`, at the start of blocks 0 to 11: `"0 stale"`, `"1 cashier"`, `"2 store"`, `"3 douglas"`, `"4 queue"`, `"5 rest"`, `"6 prompt"`, `"7 hold"`, `"8 reach"`, `"9 double"`, `"10 second"`, `"11 hide"`.
   - Npc `ensureDouglas`: `"douglas order"`, `"douglas delivery"`, `"douglas pause"` (before `task.wait(10)`), `"douglas place"`.
   - Fixtures: `withNpcCleanup` sets `"npc reset"` before `pcall(resetCustomers)`. `resetCustomers` sets `"reset npcReset"`, `"reset expire"` and `"reset clean"` before its three parts.
5. **Stale state at 41**: a new block 0 before block 1.
   - `local before = npcSnapshot()`. If `before.count > 0`: emit `"NOTE 41 reset " .. before.count .. " stale customer(s): " .. describeVisits(before.visits)`, call `resetCustomers()`, then `check(npcSnapshot().count == 0, "stale customers survive the reset before 41")`.
   - Take `describeVisits` and `resetCustomers` from `ctx`.
6. **CompanyStateService**:
   - `_enter(session, companyId: string): boolean`:
     - While `session.busy`, accumulate `waited += self._lockWait()`. `new` sets `self._lockWait` to a function returning `task.wait()`; `task` is resolved lazily, as `_wait` is.
     - At `waited >= GameConfig.SessionLockWaitSeconds`: if not `session.lockWarned`, set it and warn `"[ChristmasMarket2] %s section lock held over %d s; a caller gave up. Holder: %s"` with `debug.traceback(session.busyThread)` (or `"unknown"`). Return false.
     - On entry, set `busy = true`, `busySince = os.clock()`, `busyThread = coroutine.running()` and return true.
   - `_leave`: `busy = false`, `busyThread = nil`, `lockWarned = false`.
   - `_withSession`: `if not self:_enter(session, companyId) then return false, "CompanyUnavailable", nil end`. Line 285 becomes `local gotTutorial, tutorialBefore = pcall(self.tutorialAttribute, self, companyId)`; set `tutorialBefore = nil` when not `gotTutorial`.
   - `unloadCompany` line 410: `if self:_enter(session, companyId) then self:_leave(session) else session.healthy = false; session.corrupt = true end`.
     - It never releases a lock it does not hold. Outcome "Corrupt" means no save, release, `InternalError`.
     - Today that thread hangs and also never saves, so the data outcome is unchanged.
7. **StudioTestService**:
   - `perfProbe`: after argument validation and before Busy, return `failure("PlaytestRunning")` while `PlaytestStatus == "running"`.
   - `runPlaytest`: after the already-running check, return `"refused: perfProbe running"` while `PerfProbeStatus == "running"`.
   - `diagnose` adds:
     - `session.busyFor`: `os.clock() - busySince` while busy, else 0.
     - `session.busyTrace`: the first 600 characters of `debug.traceback(busyThread)` while busy.
     - Per user, `npc = {live, load}`: visits on that user's plot from `npc:snapshot()`, with `loadTest` ones in `load`.
     - Top level: `perfProbe` (`PerfProbeStatus`), `paused` (`context.customersPaused()`) and `call` (`PlaytestCall`).
8. **run.luau**: the `serverStorage` stub gets `GetAttribute` and `SetAttribute` over a local table.
9. **Docs**:
   - TEST_PLAN "Output" bullet, one sentence: `WAIT <id> <s>s phase=… call=…` every 30 s (soak 120 s); `hook <command> did not return within N s at <phase>` (60/180/400 s); `PlaytestCall`; smoke step limit 300 s; `REFUSED ProbeRunning` and perfProbe `PlaytestRunning`.
   - PROGRESS entry with the evidence.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| Playtest_Test.lua | hookTimeout bounds every hook command | `snapshot`, `npcVisit`, `act` 60; `rejoin`, `shadowLeave`, `x` 180; `npcLoadTest` 400 |
| Playtest_Test.lua | heartbeat names step, seconds, phase and call | `heartbeatText("41",30,"41 4 queue","npcVisit") == "WAIT 41 30s phase=41 4 queue call=npcVisit"`; nil, nil gives `phase=none call=none`; `heartbeatSeconds` smoke 30, soak 120 |
| Playtest_Test.lua | guard refuses while a perf probe runs | `("done","running")` gives false, `ProbeRunning`; `("running","running")` gives `AlreadyRunning`; `("done","done")` ok |
| Playtest_Test.lua | (existing) finite timeout | add `stepTimeout("smoke",10,"CHECKOUT_MANUAL") == 300` |
| CompanyStateService_Test.lua | a stuck section lock times out with CompanyUnavailable | session `busy = true`; `service._lockWait` counts calls and returns 1; `handle(order(..)).errorCode == "CompanyUnavailable"`; 10 calls; `busy` still true |
| CompanyStateService_Test.lua | a failing tutorial read does not wedge the lock | `service.tutorialAttribute` errors; `handle` ok; `busy == false`; a second `handle` is ok |
| CompanyStateService_Test.lua | unload with a stuck lock fails closed without a save | busy, `_lockWait` returns 1; `unloadCompany` returns false, `InternalError`; persistence save count unchanged; `isAvailable` false |
| StudioTestHook_Test.lua | perfProbe refuses during a playtest run | save `PlaytestStatus`, set `running`; `perfProbe({seconds=10,load=false,staff=false}).errorCode == "PlaytestRunning"`; restore |

## Playtest (Studio, via playtester) — Phase B
Stop Play, then start it fresh. Never call perfProbe during a run.
1. Run `perfProbe {seconds=10, load=false, staff=false}`, then `runPlaytest {mode="smoke"}` → `REFUSED ProbeRunning`. Wait until `PerfProbeStatus` is `done`.
2. Run `runPlaytest {mode="smoke"}` and wait for `PlaytestStatus` `done` (at most 15 min). A SUMMARY must print in every case. During step 41, a `WAIT 41` line prints every 30 s.
3. If a `WAIT 41` line shows the same `call=` for 60 s or more, run this snippet once in the Server data model. Report its JSON, the `WAIT`, `FAIL 41`, `TRACE` and `DIAG` lines and any `section lock held` warning.
```lua
local SS,H=game:GetService("ServerStorage"),game:GetService("HttpService");local k=SS.StudioTestHook
local u=game.Players:GetPlayers()[1].UserId;local o={phase=SS:GetAttribute("PlaytestPhase"),call=SS:GetAttribute("PlaytestCall"),probe=SS:GetAttribute("PerfProbeStatus"),paused=k:Invoke("customersPaused").data,diag=k:Invoke("diagnose",{u,999999999001}).data}
local s=k:Invoke("snapshot",u);if s.ok then local d=s.data;o.R={cashier=d.staff.Cashier,lotWorker=d.staff.LotWorker,placements=d.placementCount,bays=d.receiving.baysUsed.."/"..d.receiving.bayCount,orders=#d.customerOrders,pending=#d.pendingOrders,cash=d.cash} else o.R=s.errorCode end
local n=k:Invoke("npcSnapshot").data;o.npc={count=n.count,held=#n.held,v={}};for i,v in n.visits do if i<=8 then table.insert(o.npc.v,v.visitId.." "..tostring(v.plotId).." "..v.state..(v.loadTest and " load" or "")) end end
print(H:JSONEncode(o))
```
4. If 41 passes: run `only={"41"}` twice, then smoke once more. Report each SUMMARY. Stop Play.

Phase C: apply the row the evidence matches. Any other evidence: stop for a planner amendment (≤ 3 KB).
| Evidence | Cause | Fix |
|---|---|---|
| `hook act/npcVisit/prompt/npcReset did not return` or `CompanyUnavailable`; `section lock held` warning with a traceback; DIAG `busy=true` | a section yields or errors outside its pcall | amendment naming the traced function. Step 6 already ends the wedge. |
| `hook snapshot/npcSnapshot did not return`, `busy=false` | scheduler starvation | amendment with DIAG `physicsFps` |
| A check FAIL in 41 with `npc.load > 0` or `probe=running` | probe interference | fixed by Step 7; rerun once |
| A check FAIL in 41 without load | an existing step bug, now visible | report it; amendment |
| 2 smoke and 2 `only 41` runs pass; no `WAIT 41` past 180 s | not reproduced; it needed a concurrent probe | Phase A is the fix; RC6 goes on |

## Acceptance
- Checks: `stylua --check src tests`, `selene src tests`, `lune run tests/headless/run.luau` (HEAD count + 7, 0 failed), `rojo build`.
- No step-41 path waits past its hook limit (60 s) or the smoke step limit (300 s) without a FAIL that names the command and phase. A SUMMARY always follows.
- A heartbeat prints every 30 s, and `PlaytestCall` and `PlaytestPhase` can be read during a stall.
- perfProbe and runPlaytest refuse each other.
- `_enter` gives up after 10 s with `CompanyUnavailable`, warns once per holder with its traceback, and never releases a lock it does not hold. A stuck lock at unload fails closed without a save.
- PROGRESS has the Phase B evidence or BLOCKED with the reason, and names the Phase C row.

## Out of scope
- Server bounds for W11 to W13. They are reached only from CLEANUP and covered by the test-side bound.
- Step 41 assertions and poll timeouts.
- Wiping persisted Studio saves.
- The uncommitted VIBE2B files: do not stage them.
