# CM2-VIBE2B — Natural forest behind and between the lots

Written by: `planner` (Opus 5.5). Implemented by: `implementer-high`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The reserve behind each lot, the plot-gap strips and the back wall read as a natural forest (mixed art, uneven spacing, varied size and turn) instead of rigid identical rows. Hide rule, sight lines, clearances and budgets stay intact.

## Source of truth
Owner, chat 2026-11-28 22:15, Studio screenshot of plot 1: "Den Rest der dichten Bäume hast du gut gemacht, aber zwischen den Huts, was für eine Scheiße ist das? Also, das sieht komplett kacke aus mit diesen Baumreihen." Fix to CM2-VIBE2 before RC6 (`docs/archive/plans/CM2-VIBE2.md`, MODEL_INTEGRATION "Forest wall (CM2-VIBE2)"). Totals from CM2-VIBE3W. All new values PROVISIONAL (engineering).

## Implementer tier
Tier: M. Reason: seeded world generation with retry and constraint logic in `MapLayout`; no save, money, inventory or remote changes; no new geometry.

## Skill checks
- (luau-core) Deterministic: one Park-Miller stream (seed 1010), arrays only, no `pairs` order in generation; same layout every call.
- (building) No new art; names, pivots, anchoring unchanged; `MapWorld` places by `piece.yaw`/`piece.scale` as before.
- (lighting/performance) Forest and Reserve keep `CastShadow` false; budgets stay under caps (world ≤ 310,000 triangles / 2,100 MeshParts / 700 models).
- (building) Readback evidence: step 56 overlaps 0, step 57 rows per level, screenshots in PROGRESS.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/MapLayout.lua` | Change | footprint for any yaw; reserve bands; gap strips; WallBack; COUNTS |
| `tests/studio/Cases/MapLayout_Test.lua` | Change | counts, totals, new variety and footprint tests |
| `docs/MODEL_INTEGRATION.md` | Change | "Forest wall (CM2-VIBE2)": reserve, GapFir, WallBack bullets, counts, totals, yaw sentence |
| `docs/PROGRESS.md` | Change | entry with evidence |
`MapWorld.lua` stays unchanged (files Reserve by `plot`/`row`).

## Data and config (MapLayout, local unless noted)
| Key | Value |
|---|---|
| `RESERVE_BANDS` (replaces `RESERVE_ROWS`, `RESERVE_JITTER`) | `{ {near=30.5,count=4}, {near=38.5,count=4}, {near=46.5,count=4}, {near=54.5,count=4} }` |
| `RESERVE_MIX` (bands 1-3, per plot) | 5 × ClusterA, 4 × ClusterB, 3 × ForestFir; band 4 = 4 × ForestFir |
| `RESERVE_SCALES` | ClusterA 0.95–1.10, ClusterB 1.30–1.45, ForestFir 1.60–1.90 (all ≥ `NEAR_MIN_HEIGHT`) |
| `RESERVE_YAW_OFFSET` | 10 (degrees, ±) |
| `RESERVE_Z_JITTER` | 6 |
| `RESERVE_FAR` | 75 (far edge limit, = reserve test bound) |
| `SPACING_MARGIN` | 0.25 |
| `SAME_ART_SCALE_GAP` (MapLayout field) | 0.06 |
| `GAP_FIRS` | 15 per strip, pitch 6.214, z jitter ±1.2, scale 1.60–1.71 |
| `WALLBACK_SCALES` | `{1.8, 1.7, 1.9, 1.75, 1.85, 1.9, 1.7, 1.85, 1.75, 1.9, 1.9, 1.8}` (k = 1..12) |
| `COUNTS` | ForestFir 122, ForestClusterA 98, ForestClusterB 44 (others unchanged) |

Totals: map 573 models / 269,220 triangles / 1,832 MeshParts; world (with 6 × 16 lot greenery) 669 / 284,460 / 2,000. Caps unchanged.

## Steps
1. `MapLayout.footprint(piece)`: if `piece.yaw % 90 == 0` keep the current branch exactly. Otherwise `c, s = |cos(rad yaw)|, |sin(rad yaw)|`; `halfX = (c*w + s*l)/2`, `halfZ = (s*w + c*l)/2`; then multiply by scale as now. Update the `WALL_YAWS` comment: walls, WallBack and gap firs keep right angles.
2. `MapLayout.hideLevel(row)`: `gap = RESERVE_BANDS[row].near` (no art term); loop unchanged. Result stays 1,2,3,4; `hiddenRowCount` loops `#RESERVE_BANDS`.
3. Reserve in `generate()` (replaces the current loop; stream order: plot 1..6, then per plot):
   a. Art deal: list = `RESERVE_MIX` bands 1-3 in the order A×5, B×4, Fir×3; Fisher–Yates (`for i = #list, 2, -1 do j = floor(nextRandom()*i)+1`); deal items 1-4 to band 1, 5-8 band 2, 9-12 band 3. Valid when no two consecutive items inside a band share art; else reshuffle the current list, at most 50 times, then `error("MapLayout: cannot deal reserve " .. plotIndex)`. Band 4 = 4 × Fir.
   b. Per band, per item i = 1..4 (left to right), up to 100 attempts, draws in this order: `scale = rand(lo, hi)`; `yaw = (pick(YAWS) + rand(-10, 10)) % 360`; `hx, hz` = footprint half extents at the origin; `lx = -40 + (i - 0.5) * 20 + rand(-6, 6)`, clamped to `[-40 + hx, 40 - hx]`; `n = band.near + rand(0, min(RESERVE_Z_JITTER, RESERVE_FAR - band.near - 2*hz))`; `x = plot.x + lx`; `z = plot.z - plot.facing * (n + hz)`.
   c. Accept when (1) centre distance to every reserve piece generated so far ≥ `NEAR_SPACING * meanWidth + SPACING_MARGIN` (meanWidth from both footprints, as the test) and (2) if item i-1 has the same art, `|scale - its scale| >= SAME_ART_SCALE_GAP`. Else redraw. After 100 failures `error("MapLayout: cannot place " .. id)`.
   d. Id `Reserve_Plot_%02d_%d_%d` (plot, band, i); group "Reserve"; `piece.plot`, `piece.row = band`; insert via `near(...)`.
4. Gap strips (replaces 24 × 4; same strip order W_N, W_S, E_N, E_S, ids `GapFir_01..60`), per k = 1..15: `scale = rand(1.60, 1.71)`; `yaw = pick(YAWS)`; `hx, hz` from footprint; `t = 58.5 + (k-1) * 6.214 + rand(-1.2, 1.2)`, clamped to `[51 + hz, 153 - hz]`; `z = strip.sign * t`; `room = max(0, 7.5 - hx)`; `x = strip.x + rand(-room, room)`.
5. WallBack: per side and k, `s = WALLBACK_SCALES[k]`, `yaw = pick(WALL_YAWS)`, x unchanged (`-192 + 19.629 + (k-1)*30.9765`), `hz = 20.56 * s / 2`, `z = side.sign * (153.5 + hz + rand(0, 6))`. Draw order: yaw, then z.
6. WallWest, WallEast, Foreground and zones unchanged (their random values shift with the stream; that is accepted).
7. `COUNTS` per the table; test header comment and totals per the table; MODEL_INTEGRATION bullets rewritten to the new rules (replace "near pieces take yaw 0 or 180" by "walls, WallBack and gap firs take right angles; reserve yaw = 0/90/180/270 ± 10, footprint = rotated bounding box").
8. If any existing test or the generator fails with these values, stop and report the failing assert (planner amends); do not retune.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| MapLayout_Test | "keeps the 96 reserve trees inside their plot's reserve" (renamed) | art ∈ {A, B, Fir}; 16 per plot; per plot A 5, B 4, Fir 7; band 4 all Fir; x/depth bounds as now |
| MapLayout_Test | "places the contract counts within the map budget" | 1832 / 573 / 269220 |
| MapLayout_Test | world budget test (line ~652) | 284460 / 2000 / 669 |
| MapLayout_Test | "keeps forest pieces inside their zones and apart" | `#forest = 70 + 96 + 60 + 24 + 10 + 10 + 8`; `#near = 96 + 60 + 24 + 10 + 10 + 8` |
| MapLayout_Test | new "footprint covers any yaw (CM2-VIBE2B)" | ClusterA scale 1 at yaw 30: halfX 14.584, halfZ 14.355 (±1e-3); at yaw 90 exactly l/2, w/2 |
| MapLayout_Test | new "reserve, gaps and back wall vary like a forest (CM2-VIBE2B)" | per plot+band sorted by x: bands 1-3 neighbours differ in art; same-art neighbours differ in scale ≥ 0.06; per plot ≥ 3 distinct yaws and some yaw not a multiple of 90; per band z spread (max − min of centre z) ≥ 1.0; per gap strip sorted |z| steps spread (max − min) ≥ 1.0 and ≥ 2 distinct scales; WallBack scales per side equal `WALLBACK_SCALES` in k order |
Unchanged and must pass: hide levels "1,2,3,4" and "0,1,2,3,4,4,4", per-piece hide clearance, back and side sight gaps < 2.0, keep-out 3, FIXED_CLEARANCE, NEAR_SPACING, NEAR_MIN_HEIGHT, far density, determinism.

## Playtest (Studio, via playtester; now: world wiring)
1. Smoke run; step 56 PASS (overlaps 0, walls 4, streaming on, pieces = plan count).
2. Step 57 PASS (rows present per level 0-6 = 4 − hiddenRowCount).
3. Screenshots in PROGRESS: from plot 1 looking at the back (as the owner's shot), from the road at plot 2 (gap strip west of it), and plot 1 at expansion level 3 (band 4 plus WallBack visible). Expected: no visible straight rows of equal trees.

## Acceptance
- Checks: `stylua --check src tests`, `selene src tests`, `lune run tests/headless/run.luau` (latest PROGRESS count + 2, 0 failed), `rojo build`.
- All tests in the table pass; budgets within caps; layout deterministic.
- Owner look check (from screenshots): mixed art, uneven spacing and depth, varied heights and turns behind and between lots.

## Out of scope
New tree art, far zones, WallWest/WallEast/Foreground rules, lot greenery, backlog and DECISION_LOG edits (the reviewer adds the backlog line).

## Amendment 1 (2026-11-28, after implementer stop at step 8)
Cause: rejection sampling in step 3a succeeds only 1,224 / 27,720 = 4.4% per shuffle, so 50 tries fail about 10.5% per plot (plot 6 with seed 1010). Raising the limit is rejected: it still can fail when the stream shifts. Step 3a is replaced by a construction that cannot fail.

| Item | Decision |
|---|---|
| 3a (replaces it) | Build once, at module load, local `RESERVE_DEALS`: every 12-item art sequence with exactly 5 ClusterA, 4 ClusterB, 3 ForestFir in which no two consecutive items inside the same band of 4 (positions 1-4, 5-8, 9-12) share art. Build by depth-first recursion: at each position try art in the order ClusterA, ClusterB, ForestFir; skip an art whose remaining count is 0 or that equals the previous item when the position is not a band start (positions 1, 5, 9). Append each complete sequence (a copy) to the array. |
| Size guard | After building, `assert(#RESERVE_DEALS == 1224, "MapLayout: reserve deal table")`. First entry A,B,A,B / A,B,A,F / A,F,B,F; last F,B,F,A / F,A,B,A / B,A,B,A (verified by enumeration). |
| Per plot | Exactly one draw: `deal = RESERVE_DEALS[math.floor(nextRandom() * #RESERVE_DEALS) + 1]`; items 1-4 band 1, 5-8 band 2, 9-12 band 3; band 4 = 4 × Fir as before. This draw takes the place of the Fisher-Yates draws in the stream (same position: start of each plot, before band 1 placement). |
| Removed | the 50-reshuffle loop and `error("MapLayout: cannot deal reserve ...")`. Steps 3b-3d unchanged. |
| Float tolerance | Accepted: the reserve test's x-bound assert uses a 1e-9 tolerance (clamp at `-40 + hx` rounds). Use the same 1e-9 for the depth bound if it needs one; no larger value. |
| Spacing scope | Accepted: the 3c spacing check runs against every reserve piece placed so far, across plots (this is what 3c says). |
| Helper names | `halfExtents`, `dealReserve`, `placed`, `previous` accepted (minor details). |

Re-verify after the change (the stream shift moves every later random value):
1. Full headless suite, 0 failed, count = latest PROGRESS count + 2; all tests in the Tests table plus the "Unchanged and must pass" list, especially spacing, hide clearance, sight gaps < 2.0, keep-out, FIXED_CLEARANCE and determinism.
2. Counts and budgets unchanged from the table (map 1832 / 573 / 269220, world 284460 / 2000 / 669).
3. No `cannot place` error from 3c or the gap strips. If any assert or placement fails, stop and report again (rule of step 8 still holds).
4. Then finish step 7 (MODEL_INTEGRATION bullets), stylua, selene, rojo build, and the Studio playtest as planned.

## Amendment 2 (2026-11-28, after 907/908: plot 1 band 4 z spread 0.975 < 1.0)
Choice: enforce the spread in the generator (guaranteed minimum); the test threshold stays 1.0, `RESERVE_Z_JITTER` stays 6, the draw order stays as written.

| Item | Decision |
|---|---|
| New local | `RESERVE_MIN_SPREAD = 1.0` (MapLayout, next to `RESERVE_Z_JITTER`) |
| 3c, condition (3) | Only when `i == entry.count` (last item of the band): with the candidate included, `max(z) - min(z)` over the centre `z` of the band's pieces of this plot must be ≥ `RESERVE_MIN_SPREAD`; else redraw (same 100-attempt loop and `cannot place` error). Track the band's accepted pieces in a local array reset per band. |
| Why it cannot starve | A fir's possible centre depth spans ≥ 5 studs (hz 7.0-8.3 plus room ≥ 3.9 at band 4), so a candidate outside the first three's window always exists; the existing 100 attempts cover it. |
| Blast radius | Draws change only from the first band that hits condition (3) (plot 1 band 4 in the current stream); later values shift. Accepted. |

Re-verify: full headless suite 908/908 (0 failed), all Amendment 1 re-verify items 1-4 again (counts/budgets unchanged, no `cannot place`, determinism), then finish step 7, stylua, selene, `rojo build`, Studio playtest. If anything fails, stop and report.

## Amendment 3 (2026-11-28, step 56 fails the 55-fps heartbeat gate)
Decision: (b) conditionally. The geometry argues against a real 34% cost, since VIBE2B lowers map triangles 292,980 → 269,220, MeshParts 1,886 → 1,832 and models 585 → 573, and CastShadow stays off. The A/B was also confounded: the "without" side reverted the whole working tree to 129dcef, which includes non-VIBE2B edits (ParkingWorld, UiKit, UiSkins, SkinPreload, StudioTestService and others). So first measure cleanly, then gate step 56 on server work.

**M. Measurement (playtester, one Studio session, nothing else running, same camera: default spawn on plot 1, no input)**
| Run | Build | Command |
|---|---|---|
| A1-A3 | VIBE2B working tree | `perfProbe {seconds = 10, load = false, staff = false}` ×3, each after the previous returns |
| B1-B3 | same tree with **only** `src/shared/MapLayout.lua` reverted (`git stash push -- src/shared/MapLayout.lua`; `git stash pop` afterwards), rebuilt with `rojo build` / re-synced | same ×3 |
| A4-A6, B4-B6 | each build | `perfProbe {seconds = 10, load = false, staff = false, hide = {"Forest"}}` ×3 |
Do not run a playtest while perfProbe runs. Record idleMeanFps, idleMinFps, physicsMs and heartbeatMs per run in PROGRESS. Delta = (mean B1-3 − mean A1-3) / mean B1-3.

**Outcome rule**
| Delta | Action |
|---|---|
| ≤ 10% | Accept VIBE2B as is; apply G below. |
| > 10% | Stop, apply nothing, report the 12 runs. The Forest-hidden runs tell whether the reserve causes it; the planner then writes the cut (Amendment 4). |

**G. Step 56 gate (separate small item, `tests/studio/Playtest/Steps/Map.lua` (h) only)**
- Keep the 5-s heartbeat frame count. Additionally take 5 one-second windows; at the end of each, read `Stats.PhysicsStepTimeMs` and `Stats.HeartbeatTimeMs` (pcall, −1 on failure) into `{physicsMs, heartbeatMs}`.
- Gate: `local ok, worst = (require(ctx.Services:WaitForChild("StudioTestService")) :: any).serverWorkOk(windows)`; `check(ok, string.format("server frame work %.1f ms, expected <= 16", worst))`. Remove the `fps >= 55` check.
- Result string: replace `server fps %.0f` with `server fps %.0f (not gated), server work %.1f ms`.
- Comment above (h): "CM2-VIBE2B A3: gates on server frame work (16 ms) like soak 03a; FPS is reported only (Studio shares one process with the client, CM2-RC5FIX)."
- No headless test change (step 56 is Studio-only); stylua/selene must pass.

Re-verify: after G, playtest smoke plus steps 56 and 57 PASS, and PROGRESS holds the 12 perfProbe runs and the delta. Headless stays at 908/908.
