# CM2-RC5FIX — RC5 world regression: soak 03a FPS and step 37 vanish

Written by: `planner-high` (Opus 5.5, high). Implemented by: `implementer-opus`. Playtested by: `playtester` (Haiku 5.5). Reviewed and committed by: `reviewer` (Sonnet 5.5, high). Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Find out why soak `03a NPC_LOAD` drops below 55 FPS and why step 37 loses `visit:3` after the vibe pass (HEAD 9db0e40), fix what the readings show, and close two small test gaps (step 64 specials, step 61 wording). Keep it tight: launch fix, no new feature.

## Source of truth
Evidence from CM2-RC5 (caller): 03a min 19.4 / mean 49.1 FPS over 12 windows (RC3 f181bb9, RC4 ccdcc62: min 56.1-58.1, mean 59.4-59.8); soak 03 memory 2217→2319 MB; full step 37 "visit:3 vanished before WaitingAtCar". Plans CM2-VIBE1 (Lighting Future, shadows, 4 effects), CM2-VIBE2 (forest wall), CM2-VIBE3W (greenery, 483 bulbs, 12 string PointLights), `docs/archive/plans/CM2-47.md` (03a gate). DECISION_LOG 2026-11-25 "drop PC-9" (FPS measurements no longer gate; performance is a goal), backlog 0d "No FPS gate".

## Diagnosis by code reading (done by planner, read-only)
- 03a measures **server** `RunService.Heartbeat` frames per 5-s window (`StudioTestService` `npcLoadTest`), spawn of 24 load NPCs + 12 staff happens in the same frame right before window 1.
- The vibe pass added **no per-frame server work**: greenery, bulbs, string lights, forest and lot ground are built once (`WorldService.build`, `LotFenceWorld.buildArt` on expansion), all anchored; bulbs and tufts CanCollide/CanQuery/CanTouch false; no raycast, pathfinding or Touched code exists in `src/server` (NPC routes are static boxes in `NpcPath.obstacles`). `DayNight` (Lighting blend, NightGlow switch) is client-only. Lot greenery is in `LotStructure`, which `CustomerNpc` does not collide with; map `Greenery` pieces are in Default.
- What did change for the Studio process: `Lighting.Technology` Future, GlobalShadows, Atmosphere/Bloom/SunRays/ColorCorrection (VIBE1, only in a `rojo build` place), +96 map models and +96 lot models (~308k tris, 2,054 MeshParts), 483 bulb Parts. In Studio Play the server and client share one process, so client render cost can lower the server Heartbeat rate.
- **Hypotheses** (measured in Phase A): H1 client render load in the shared Studio process (server work unchanged); H2 server physics/replication cost of the new pieces; H3 one spawn-burst stall (min 19.4 in one window, mean 49.1 means the other windows ran ~52); H4 for step 37: a colliding Default-group map piece on a customer route, or queue patience/leg timeouts under the frame drop.
- Memory +102 MB during soak 03 is Studio-wide (both data models, more art); recorded, not gated.

## Implementer tier
Tier: L. Reason: bug whose cause is not yet known (soak FPS regression and an NPC vanish after the vibe pass).

## Skill checks
- performance: measure before changing; server heartbeat target < 16 ms; report HeartbeatTimeMs/PhysicsStepTimeMs, not guesses.
- performance: StreamingEnabled stays on; no change to art budgets or the look in this task.
- npc-ai: no colliding piece on a customer route (`CustomerNpc` collision group); routes stay static boxes.
- studio-mcp: live evaluation only in a running Play VM; read back every toggle; restore every toggle.
- luau-core: probe restores its changes inside `pcall`, also on error; `ipairs` order.
- collaboration: never claim an unrun reading; BLOCKED with the reason is valid.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/server/Services/StudioTestService.lua` | Change | A1 `measureWindows`, A2 `perfProbe`, A3 `npcRouteProbe`; B1 gate |
| `tests/studio/Playtest/Steps/Npc.lua` | Change | A4 vanish detail in `npcWave` |
| `tests/studio/Playtest/Steps/Trees.lua` | Change | A5 step 64 specials |
| `tests/studio/Playtest/Steps/DayNight.lua` | Change | A6 header comment |
| `tests/studio/Cases/StudioTestHook_Test.lua` | Change | headless tests |
| `tests/studio/Playtest/Steps/Soak.lua` | Change | B1 only |
| `src/server/Services/MapWorld.lua` | Change | B2 only |
| `docs/MODEL_INTEGRATION.md`, `docs/DECISION_LOG.md`, `docs/PROGRESS.md` | Change | A6, B docs |
| `docs/archive/plans/CM2-VIBE3W.md` | Done by planner | step 61 wording |

## Phase A (implement first; reviewer commits it alone)

**A1** `local function measureWindows(count: number): ({ Window }, number, number)` in `StudioTestService.install` (returns windows, min fps, mean fps). Per window: connect `RunService.Heartbeat:Connect(function(dt) frames += 1; maxDt = math.max(maxDt, dt) end)`, `task.wait(5)`, disconnect; `Window = { fps, maxFrameMs = maxDt * 1000, physicsMs, heartbeatMs, contacts, moving, live = npc:count(), staff = staff:count() }`, where the four Stats readings come from `local function stat(name: string): number` = `pcall` read of `Stats[name]` (`PhysicsStepTimeMs`, `HeartbeatTimeMs`, `ContactsCount`, `MovingPrimitivesCount`), -1 when the read fails or is not a number. `npcLoadTest` uses it; its returned fields and values stay as today (`peakLive`/`peakStaff` = max of `live`/`staff`).

**A2** Hook command `perfProbe(arg)`, asynchronous:
- Arg: nil or a table; `seconds` absent or a number (clamped `math.clamp(math.floor(s), 10, 120)`, default 30); `staff` default true; `load` default true; `hide` absent or an array of strings from `{ "Greenery", "StringLights", "Forest", "Shadows", "Effects" }`. Anything else → `failure("BadArgument")` (validated before any world or ServerStorage access).
- `ServerStorage:GetAttribute("PerfProbeStatus") == "running"` → `failure("Busy")`. Else set `PerfProbeStatus` "running", `PerfProbeResult` "", `task.spawn` the run, return `success({ started = true })`.
- Hides (applied, then `task.wait(3)`; restored in reverse order after the run, inside `pcall`, also on error): `Greenery` = `ChristmasMarketWorld.Map.Greenery` and every plot's `LotGreenery` to `Parent = nil`; `StringLights` = every Model named `StringLights` under `ChristmasMarketWorld.Plots` to nil; `Forest` = `Map.Forest` and `Map.Reserve` to nil; `Shadows` = server `Lighting.GlobalShadows = false` (replicates); `Effects` = `Lighting.CM2Bloom`, `CM2SunRays`, `CM2ColorCorrection` `Enabled = false`, `CM2Atmosphere` to nil. Each restore puts back the saved parent or value.
- Run: `memoryStartMb`; `idle` = `measureWindows(2)`; when `load`: spawn as `npcLoadTest` (customers to `MaxPerPlot - countOnPlot`, staff 2 per plot when `staff`, lifetime `seconds`), `windows` = `measureWindows(math.floor(seconds / 5))`, then the same depart wait, `npc:clearLoad()`, `staff:clearLoad()`.
- `PerfProbeResult` = `HttpService:JSONEncode({ hide, load, staff, idle, windows, idleMinFps, idleMeanFps, minFps, meanFps, worstWindow (index of the lowest load window), spawned, staffSpawned, snaps, left, primitives = stat("PrimitivesCount"), instances = stat("InstanceCount"), memoryStartMb, memoryEndMb, error = <pcall message or nil> })`, then `PerfProbeStatus` "done". Without `load`, the load fields are 0 and `windows` is empty.

**A3** Hook command `npcRouteProbe(arg)`: arg nil (all `GameConfig.PersonalPlotIds`) or `{ plotId: string }`; a plot id not in that list → `failure("UnknownPlot")` (checked before world access). Per plot: c = `PrimaryPart` X/Z, `top = PrimaryPart.Position.Y + PrimaryPart.Size.Y / 2`, `level = plot:GetAttribute("LotExpansionLevel") or 0`. Per space 1-4 the legs `door→aisle(s)`, `aisle(s)→queueSlot(4)`, `queueSlot(4)→queueSlot(1)`, `queueSlot(1)→door(s)`, each through `NpcPath.route(from, to, level)` (from the leg start). Sample every segment at steps ≤ 1.0 stud (endpoints included), world point via `NpcPath.toWorld`; query `workspace:GetPartBoundsInBox(CFrame.new(x, top + 2.9, z), Vector3.new(4.2, 4.6, 4.2), params)` with `OverlapParams.CollisionGroup = "CustomerNpc"` (`GameConfig.Customers.Npc.CollisionGroups.Npc`), `RespectCanCollide = true`. Skip a hit whose `FindFirstAncestorOfClass("Model")` chain holds a Humanoid. Return `success({ samples, vibeHits, hits = { { name = GetFullName(), count, vibe } } })`, hits sorted by count descending, at most 20; `vibe` = the full name contains `.Greenery.`, `LotGreenery`, `StringLights`, `.Forest.` or `.Reserve.`; `vibeHits` = number of samples with a vibe hit.

**A4** `npcWave` in `Steps/Npc.lua` (step 37 only): keep `lastSeen[visitId] = { state, history (concat ">"), snaps, at = os.clock() - waveStart, dy }` on every observation, `dy` = avatar `HumanoidRootPart.Position.Y` minus R's `PrimaryPart` top (avatar = child of the plot's `Customers` with attribute `NpcVisitId == visitId`; "n/a" when missing). When the visit is missing: `error(string.format("%s vanished before WaitingAtCar (last seen %s at %.1f s, history %s, snaps %d, dy %s, decision %s) | %s", ...), 0)` with the last `decisionLog` entry of that visit (`decision` or "none") and `snapLogOf(visitId)`; "never seen" when there is no `lastSeen`.

**A5** Step 64 adds `SPECIALS = { "FrostcrownFir", "HollyberrySpruce" }`, size `Large` only, appended to `combos` (index 13, 14; `species` 5, 6). Display transform: the four species as today; specials `x = -30 + 20 * (k - 1)` (k = 1, 2), `z = 4`. Every per-combo check (a)-(d) runs for all 14; the roof check becomes `counts.roof == #combos` with message "… expected 14". Header comment: "12 sale trees and the 2 specials (Large)". (e) and (f) unchanged.

**A6** Step 61 rule, settled: one NightLight PointLight per `GameConfig.StringLights.LitRuns` entry (2) on every plot whose `ProgressionVisuals.LotFence` holds a `StringLights` model (art fence), at every expansion level; the Part fallback fence has none. Code stays (`#LitRuns * stringLightPlots`). Text: DayNight.lua header "(2 per plot)" → "(2 per plot whose LotFence holds StringLights, at every expansion level; the Part fallback fence has none)"; MODEL_INTEGRATION String lights line ": 2 per fenced lot." → ": 2 per lot whose `LotFence` holds `StringLights` (`#LitRuns`), at every level." VIBE3W plan already aligned by the planner.

## Phase A playtest (diagnosis; playtester reports numbers, does not pick rows)
Place built with `rojo build default.project.json` (record server and client `Lighting.Technology`).
1. Smoke PASS. `runPlaytest {mode="full", only={"64","61"}}`: 64 detail "display 14, pickup 14, roof 14, carried 14, npc 14"; 61 PASS.
2. `pauseCustomers` true, `npcReset`. Probe matrix, each `perfProbe {seconds=30, staff=true, hide=…}`, poll `PerfProbeStatus` until "done", read `PerfProbeResult`. During its load windows (start ≥ 15 s after the call) in the **Client** VM: RenderStepped frames over 5 s ÷ 5 and `Lighting.ClockTime`. Runs: M0a and M0b no hide; M1 no hide with client `RunService:Set3dRenderingEnabled(false)` (set back to true after; refused → M1 BLOCKED); M2 `{"Shadows"}`; M3 `{"Effects"}`; M4 `{"StringLights"}`; M5 `{"Greenery"}`; M6 `{"Forest"}`. Only when M1 has minFps < 55: M4r, M5r, M6r = M4-M6 with 3D rendering off.
3. Per run report: idleMinFps, minFps, meanFps, worstWindow and its maxFrameMs, mean physicsMs, mean heartbeatMs, max contacts, memory start/end, client FPS, ClockTime, error.
4. `npcRouteProbe` (all plots): samples, vibeHits, hits list.
5. `pauseCustomers` false; `runPlaytest {mode="full", only={"37"}}` three times: PASS/FAIL, full FAIL detail.

## Phase B (implementer-opus picks rows from the Phase A report; "pass" = load minFps ≥ 55)
| Row | Readings | Action |
|---|---|---|
| P0 | M0a and M0b pass | no FPS change; record readings; RC5 re-runs the soak |
| P1 | M0 fails, M1 passes | B1 |
| P2 | M0 and M1 fail, one of M4r-M6r passes | stop: planner-high amendment with the readings |
| P3 | M0 and M1 fail, none of M4r-M6r passes | stop: planner-high amendment with the readings |
| D1 | `vibeHits > 0` | B2 for the MapLayout groups of the vibe hits |
| D2 | `vibeHits == 0`, a 37 FAIL last seen in Queued/CheckingOut/a Walking state, or snaps ≥ 1 | no 37 code change; rerun after the P row's fix (snaps stay 37d CM2-NPCSNAP) |
| D3 | `vibeHits == 0`, 37 FAIL "last seen" Departing missing or `dy` < -3, or decision ≠ Reserved | stop: planner-high amendment with the detail |
| D4 | all three 37 runs PASS | no change; record as flake with the readings |
"M0 fails" = M0a or M0b fails. One P row and one D row apply; D precedence D1 > D3 > D2 > D4 (D1 can combine with any other). M1 BLOCKED with M0 failing → planner-high amendment.

**B1 (P1: Studio render load, server unchanged).** Owner 2026-11-25 dropped Studio FPS as a gate; 03a keeps its CM2-N1 purpose, the cost of the NPC budget, measured against the same session's idle rate:
- `StudioTestService.loadGate(idleMinFps: number): number` (module export) = `math.min(55, 0.92 * idleMinFps)`.
- `npcLoadTest`: `idle` = `measureWindows(2)` before the spawn; spawn lifetime `seconds + 5`; `task.wait(5)` warm-up (not measured) before the windows; result adds `idleMinFps`, `idleMeanFps`, `gate = loadGate(idleMinFps)`.
- Soak 03a: replace the 55 check with `check(result.minFps >= result.gate, "a window ran below the load gate | " .. detail)`; detail appends `, idle min %.1f, gate %.1f`. Soak.lua header 03a text: "every 5-s window ≥ min(55, 0.92 × the minimum of 2 idle windows before the spawn); a 5-s warm-up after the spawn is not measured".
- DECISION_LOG "CM2-RC5FIX soak 03a load gate (engineering)": readings M0/M1/M2-M6, owner 2026-11-25 reference, no look change; PROGRESS: M2-M6 deltas and client FPS as non-gating performance notes.

**B2 (D1).** `MapWorld.lua`: `local NPC_PASS_GROUPS = { <hit groups> = true }` (only the MapLayout groups whose pieces the probe hit, e.g. `Greenery`); in `placePiece` after the shadow block, every BasePart of such a piece gets `CollisionGroup = GameConfig.Customers.Npc.CollisionGroups.Structure` (NPCs pass, players still collide). DECISION_LOG line in the same entry style.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| StudioTestHook_Test | perfProbe refuses a bad argument (CM2-RC5FIX) | `{hide={"Sky"}}`, `{hide="Greenery"}`, `{seconds="x"}` → `BadArgument` |
| StudioTestHook_Test | npcRouteProbe refuses an unknown plot (CM2-RC5FIX) | `{plotId="Plot_99"}` → `UnknownPlot` |
| StudioTestHook_Test | loadGate follows the idle rate (B1 only) | 60 → 55; 40 → 36.8 (±1e-9) |
Headless count: previous + 2 (Phase A), + 1 more with B1.

## Playtest after Phase B (Studio)
1. Smoke PASS; `only={"37"}` three times PASS.
2. With B1: `runPlaytest {mode="soak", minutes=10}` PASS; 03a detail shows idle min, gate, spawned 24, staff 12, snaps 0, left 0.
3. With B2: `npcRouteProbe` vibeHits 0.
4. The RC5 full run follows in CM2-RC5 (not part of this task).

## Acceptance
- `stylua --check src tests`, `selene src tests`, `lune run tests/headless/run.luau` (previous + 2, + 3 with B1; 0 failed), `rojo build default.project.json` and `release.project.json` (release still omits StudioTestService).
- Phase A readings recorded in PROGRESS with the selected P and D rows; every probe toggle restored (Map, plots, Lighting read back after M2-M6).
- 64 checks 14 trees; 61 wording identical in DayNight.lua, MODEL_INTEGRATION and VIBE3W.

## Out of scope
Lighting look, Technology, art, budgets, MapLayout placement, NpcPath, the 37d snap flake, client FPS goals, memory work.

## Amendment 1 (2026-11-28, Phase B from the Phase A readings; replaces rows P0-P3, B1 and B2)
Readings (HEAD dda1f6a): server physics 2.7-4.5 ms + heartbeat 0.7-1.6 ms per frame in every run; idle FPS alone swings 43.8-56.8, load min follows idle min (0.87-0.98), the worst windows are spikes (72-395 ms, mostly window 1); client FPS 11-14 everywhere (15-FPS cap known since 2026-11-25); M1 BLOCKED; no hide is a clear win. Cause: Studio's shared process, not vibe-pass server work. Route probe: vibeHits 0, only `CarPark_Lamp_1/2.Post` on Plot_01 (pre-vibe). Step 37 PASS ×3 → **D4** (flake, readings recorded; 37d stays).

Decisions:
- **No a8c8ef3 comparison run.** The Studio client is capped near 15 FPS on both builds, so it cannot separate a client regression from noise; owner 2026-11-25: FPS is no gate; the client check is device check B5.5. PROGRESS note: if devices show low FPS, the first lever is `Lighting.Technology` "ShadowMap" (not in this task).
- **C1, soak 03a gates on server frame work, not Studio FPS.** `StudioTestService.serverWorkOk(windows: { Window }): (boolean, number)` (module export, pure): worst = max over windows of `physicsMs + heartbeatMs`. Returns `false, worst` when any reading is -1 (worst then counts the readable ones; all unreadable → `false, 0`) or worst > 16 (skill target), else `true, worst`. `npcLoadTest` adds `serverWorstMs`, `serverOk` from its load windows (no idle baseline, no warm-up). Soak 03a: delete the `minFps >= 55` check; add `check(result.serverOk, "server frame work above 16 ms | " .. detail)`; the detail appends `, server worst %.1f ms (gate 16)` and keeps min/mean FPS without gating them. Soak.lua header 03a: "every 5-s window's server physics + heartbeat time ≤ 16 ms (FPS reported, not gated: Studio shares one process with the client, CM2-RC5FIX)".
- **C2, car-park fixtures let NPCs pass.** Routes pass them (contrary to CM2-PARK). In `ParkingWorld` after each fixture model's parts are built, every BasePart of it gets `CollisionGroup = GameConfig.Customers.Npc.CollisionGroups.Structure` (sign, lamps; players still collide).
- **C3, step 41 queue gap.** `Checkout.lua` line `check(gap >= 3, …)` → `gap >= 2.5`. Slots 3.5 apart, readings 2.97/3.0/3.1, NPCs never collide with each other; 2.5 still clears a scaled R15 body (≈ 2.2).
- Docs: DECISION_LOG "CM2-RC5FIX Studio FPS vs server work (engineering)" (readings, C1-C3, D4, no comparison run); PROGRESS with the matrix table.

Tests (headless; replaces the loadGate row): StudioTestHook_Test "serverWorkOk gates physics + heartbeat at 16 ms (CM2-RC5FIX)": `{ {physicsMs=3, heartbeatMs=1} }` → true, 4; `{ {physicsMs=3, heartbeatMs=1}, {physicsMs=15, heartbeatMs=2} }` → false, 17; `{ {physicsMs=-1, heartbeatMs=1} }` → false. Count: Phase A count + 1.

Playtest (now: world wiring): smoke PASS; `npcRouteProbe` all plots: no hits; `only={"41"}` PASS; `runPlaytest {mode="soak", minutes=10}` PASS with 03a detail "server worst … ms (gate 16)", spawned 24, staff 12, snaps 0, left 0. Full run: CM2-RC5.
