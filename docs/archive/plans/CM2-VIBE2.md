# CM2-VIBE2 — Dense forest wall and warm lot ground

Written by: `planner` (Opus 5.5). Implemented by: `implementer-high`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Every lot is hemmed in by a closed wall of tall trees at its back and sides; the far forest is twice as dense; the lot ground is warm straw.

## Source of truth
PRODUCT_SPEC "Vibe pass" item (2); DECISION_LOG 2026-11-28 "vibe pass before the launch" (owner: "die Bäume um die Hubs müssen viel größer und dichter sein"); backlog CM2-VIBE2 (a)-(f); MODEL_INTEGRATION "Map layout (CM2-10)", "CM2-10W", "CM2-13W". Qualities only, never the reference's look.
Depends on VIBE1 only for order: no shared file (VIBE1 owns `GameConfig`, `DayNight`, project files; this plan touches none of them).

## Implementer tier
Tier: M. Reason: world generation across `MapLayout`, `WorldService` and tests; existing art only, no save, money, remote or inventory change.

## Skill checks
- (collaboration-mode) Done = tests below plus Studio readbacks; never claim an unrun step.
- (building) Pieces only from data (x, z, yaw, scale); no Studio-only parts.
- (building) Map acceptance: keep-out boxes and the road, sidewalks, car parks, gates, truck lanes and the square stay free.
- (building) Colour and material are explicit (palette key), not a literal in code.
- (performance) Budget by the art caps in `MapLayout.ART`; `StreamingEnabled` stays on; forest `CastShadow` stays false (step 56).
- (lighting) Lot ground matte `Sand`, no Neon.
- (luau-core) Deterministic: one seeded RNG stream, no `pairs` order dependence in generation.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/MapLayout.lua` | Change | wall data, reserve rows, zones, scales, generation, counts |
| `src/shared/ArtPalette.lua` | Change | key `LotStraw` |
| `src/server/Services/WorldService.lua` | Change | `LotGround` and `LotExpansionPad` use `LotStraw` |
| `tests/studio/Cases/MapLayout_Test.lua` | Change | counts, budget, hide rule, sight lines, clearances |
| `tests/studio/Playtest/Steps/Map.lua` | Change | step 57 also reads the lot ground colour |
| `docs/MODEL_INTEGRATION.md` | Change | new section "Forest wall (CM2-VIBE2)", totals |
| `docs/PROGRESS.md` | Change | entry with evidence |
`MapWorld.lua` stays unchanged (scales by `piece.scale`, files Reserve by `row`).

## Data and config (all in `MapLayout`, PROVISIONAL)
- `ArtEntry` gains optional `h: number?`; set `h` FIR 16, CLUSTER_A 28, CLUSTER_B 20 (MODEL_INTEGRATION "Map art (CM2-10c)").
- `MapLayout.NEAR_MIN_HEIGHT = 25.6` (1.6 x 16), `MapLayout.NEAR_SPACING = 0.25`, `MapLayout.CANOPY = 0.8`, `MapLayout.SIGHT_GAP = 2.0`, `MapLayout.FIXED_CLEARANCE = 0.5`.
- Local `WALL_YAWS = { 0, 180 }` (all near pieces and reserve); `FAR_SCALES = { 1.45, 1.6, 1.75 }` replaces `SCALES` for zone pieces.
- `ArtPalette.LotStraw = { rgb = { 206, 172, 116 }, material = "Sand" }` (comment "Lot ground (CM2-VIBE2, PROVISIONAL)").

**Reserve** (replaces `RESERVE_DEPTHS/COLUMNS`, `RESERVE_Z_JITTER`, `FIR_HALF_LENGTH`): `RESERVE_ROWS`, art CLUSTER_A, x jitter ±1.0 (`RESERVE_JITTER = 1.0`), no z jitter, yaw from `WALL_YAWS`; ids unchanged `Reserve_Plot_%02d_%d_%d`, `row`/`plot` set.

| Row | depth | scale | lx |
|---|---|---|---|
| 1 | -40.8 | 1.0 | -27.5, -9.17, 9.17, 27.5 |
| 2 | -48.8 | 1.0 | -18.33, 18.33 |
| 3 | -56.8 | 1.0 | -27.5, -9.17, 9.17, 27.5 |
| 4 | -64.29 | 0.95 | -18.33, 18.33 |
`hideLevel(row)`: `gap = |depth| - ART[CLUSTER_A].l * scale / 2` (no jitter term), rest unchanged → still 1,2,3,4 and hidden counts 0,1,2,3,4,4,4. 12 pieces (60 trees) per plot.

**Near walls** (group "Forest"; side "S" uses z < 0, "N" the mirror; yaw `pick(WALL_YAWS)` per piece):

| Id | Art, scale | x | z (north; south = -z unless noted) |
|---|---|---|---|
| `WallBack_<N/S>_%02d` k=1..12 | A 1.8 | -192 + 19.629 + (k-1) x 30.9765 | 172 (k odd), 179 (k even) |
| `WallWest_<N/S>_%d` k=1..5 | A 1.3 | -168.5 | 64.4, 83.2, 102.0, 120.8, 139.6 |
| `WallEast_<N/S>_0` | FIR 1.6 | 176.5 | N 78.44, S -79.44 (shop and fire station differ) |
| `WallEast_<N/S>_%d` k=1..4 | A 1.3 | 176.5 | 94, 109.2, 124.4, 139.6 |
| `GapFir_%02d` 1..96 | FIR | strips x -50.5 and 59.5 | see below |
| `Foreground_%02d` 1..8 | FIR 2.2, yaw `pick(YAWS)` | (-275, ±65), (-345, ±70), (300, ±55), (330, ±105) | north first per pair |
Gap strips (order as today: W_N, W_S, E_N, E_S): k = 1..24, `z = 51 + 7.3695 + (k-1) x 3.79396` (mirrored), k odd scale 1.7 at the strip x, k even scale 1.6 at x + 0.5 (k % 4 == 2) or x - 0.5 (k % 4 == 0).

**Far zones** (`ZONES`; `SP_N/SP_S` deleted, west part of C becomes `BK`):

| id | x | |z| | a | b | rocks |
|---|---|---|---|---|---|
| W_N / W_S | -410..-242 | 22..260 | 6 | 5 | 4 |
| BK_N / BK_S (new) | -194..190 | 200..260 | 0 | 0 | 3 |
| C_N / C_S | 192..410 | 156..260 | 3 | 2 | 2 |
| NE / SE | 194..410 | 78..156 | 3 | 2 | 2 |
| E | 286..410 | -80..80 | 2 | 2 | 2 |

**COUNTS**: FIR 162 → 116, CLUSTER_A 40 → 140, CLUSTER_B 30 → 20 (ROCK 24). Totals: 533 models, 285,540 triangles, 1,794 MeshParts.

## Steps
1. `MapLayout`: add the constants, `h`, `RESERVE_ROWS`, `ZONES`, counts above; rewrite `hideLevel`.
2. `generate()` order (one RNG stream): reserve (plots 1-6, rows, lx; `rand(-1,1)` then `pick(WALL_YAWS)`), gap firs (`pick(WALL_YAWS)`), `WallBack` (S then N), `WallWest` (S, N), `WallEast` (S, N), `Foreground` (pairs in table order, N then S). Every near piece goes into `generated` and `boxes`. Then add the footprints of all `fixedPieces()` except group "Mountains", all `dressingPieces()` and all `infraPieces()` to `boxes`, then the zones with `FAR_SCALES` (unchanged `place`, grow 1). Output order unchanged: fixed, generated, dressing, infra.
3. Add `MapLayout.sightGap(intervals: { {number} }, lo: number, hi: number): number` (largest uncovered length of [lo, hi]) for the tests.
4. `ArtPalette.LotStraw`; `WorldService`: `LotGround` and `LotExpansionPad` use `paletteColor("LotStraw")` and `Enum.Material[ArtPalette.LotStraw.material]` instead of `Color3.fromRGB(224, 239, 244)`/`Snow` (both sites; geometry unchanged). Map snow surfaces stay.
5. Step 57: per plot and level, `LotGround` and `LotExpansionPad` colour equals `LotStraw` rgb, material `Sand` (message `"<plot>: lot ground <color>"`).
6. MODEL_INTEGRATION: new section "Forest wall (CM2-VIBE2)" with the tables above, the sight-line rule and the VIBE5 note; in "Map layout (CM2-10)" replace the forest-zone and reserve lines with a pointer to it; 10W budget line → the new totals.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| MapLayout_Test | keeps every map piece 3 studs from every keep-out box | unchanged, PASS with new pieces |
| MapLayout_Test | keeps the 72 reserve clusters inside their plot's reserve | 12 per plot, ForestClusterA, x ±40, depth -75..-30 |
| MapLayout_Test | places the contract counts within the map budget | counts; 285540 / 1794 / 533 exact; ≤ 290000 / 2100 / 560 |
| MapLayout_Test | hides reserve rows only where the lot reaches them | unchanged expectations |
| MapLayout_Test | keeps forest pieces inside their zones and apart | zone pieces (`ForestA_`, `ForestB_`, `Rock_`) inside `ZONES`, `GapFir_` inside `GAP_ZONES`, zone pieces strictly apart from every forest piece; near pieces pairwise centre distance ≥ `NEAR_SPACING` x mean footprint width |
| MapLayout_Test | near trees are tall and clear of fixed pieces (new) | every Reserve/Gap/Wall piece `h x scale ≥ 25.6`; every forest piece ≥ `FIXED_CLEARANCE` from every non-mountain fixed, dressing and infra footprint |
| MapLayout_Test | no view through the back of any plot (new) | per plot, level 0-6: `WallBack` of its side + its unhidden reserve, intervals x ± `CANOPY`·w·scale/2 → `sightGap` over [cx-44, cx+53] < 2.0 |
| MapLayout_Test | no view through the plot sides (new) | strips x [-194,-153], [-58,-43], [52,67], [162,191], each side: non-reserve forest centred in the strip (z ± `CANOPY`·l·scale/2, by |z|) plus, for the east strip, the VillageShop/FireStation footprints → gap over |z| [53, 150] < 2.0 |
| MapLayout_Test | far zones are twice as dense (new) | zone pieces scale ≥ 1.45; for each old rect (W_N/S, C_N/S x -194..410, SP_N/S, NE/SE x 165..410, E) Σ w·l·scale² of Forest pieces centred in it ≥ 2 x (a·448.41 + b·188.52) with the old a/b |
| MapLayout_Test | foreground trees frame the views (new) | 8 `Foreground_`, scale 2.2, each ≥ 40 from every `Lot_`/`Cars_` box |
| MapLayout_Test | the lot ground is warm straw (new) | `LotStraw` exists, r > g > b, r ≥ 180, material "Sand" |

## Playtest (Studio, via playtester; at once)
1. Smoke run; step 56 PASS with overlaps 0, walls 4, streaming on (pieces = plan count).
2. Step 57 PASS, including the new lot ground readback; a lot expansion 1 → 2 on a test plot: `Reserve.Plot_xx.Row_2` gone, lot ground straw.
3. `runPlaytest {mode="soak"}` PASS.
4. Screenshots from the road at plots 2 and 5 and from plot 1 looking left (no open view) in PROGRESS.

## Acceptance
- Checks: `stylua --check src tests`, `selene src tests`, `lune run tests/headless/run.luau` (VIBE1's final count + 6, 0 failed), `rojo build`.
- Backlog (a)-(f) as above, with the deviations below.
- Deviations (technical, engineering decision): map triangle cap ≤ 290,000 instead of 260,000 (the count targets need 285,540 at cap accounting); VIBE3W's cap (290,000) must be revised by its planner. Foreground trees stand at the approach road, the square side and the north-east, because the plot fronts have no free space and must keep the picker view and entrances clear. The sight lines are orthographic projections at canopy 0.8.

## Out of scope
New art (VIBE3/VIBE5); greenery and string lights (VIBE3W); lighting (VIBE1). VIBE5 note: the gap strip needs `ForestFir.w x 1.7 ≤ 15` (w ≤ 8.82) and the tests read `ART` w/l/h, so VIBE5 updates `ART` and keeps these bounds or re-plans the scales.
