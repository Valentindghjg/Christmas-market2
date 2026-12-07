# CM2-HOTFIX5 — Trees fit closer to decor (tree clearance = visible base)

Written by: `planner-high` (Opus 5.5, medium). Pipeline: skill `cm2-task`. Live hotfix: no schema bump, no new feature, no save field.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
A tree can stand right beside any decor item: the tree-vs-decor check uses the decor's visible solid base and the tree's real canopy radius, not the whole-stud art envelope and the spacing circle. Walk collision, decor-vs-decor, decor-vs-KeepClear and tree-vs-tree spacing stay exactly as they are.

## Source of truth
- Owner 2026-12-07 (verbatim): "die hitboxen von den 3d modellen sind zu gros weil man kann die baume dann nicht uberall plazieren".
- Base-chat ruling 2026-12-07: shrink decor and model footprints to the visible ground area; player collision unchanged; test a tree beside every decor item.
- Feature freeze (owner 2026-12-05): bug/look fix only. Tree-tree spacing `Gap 0.5` is OBSERVED and untouched.
- MODEL_INTEGRATION: decor contract (one `Collider_Body`, whole model inside the envelope); tree max radii Small 1.9, Medium 2.5, Large 3.1, special 3.3.

## Cause (measured from `assets/art/source/Decor/*/build.py` `K.collider("Body", ...)`)
The tree-vs-decor test today is `hitsBox(x, z, FootprintRadius[size], DecorFootprint.box(...))`. Three generous layers add up:
1. **Envelope, not base.** `DecorFootprint.box` uses the config envelope (`DecorShop.Items` / `DecorPlacement.Footprints` / `CocoaMachine` sizeX x sizeZ): the art contract's whole-stud bound around everything incl. overhangs (snowman arms, lanterns, garlands, snow plates). The solid body (`Collider_Body`) is 0.05 to 0.8 studs smaller per side (table below).
2. **45 degree yaw.** At odd multiples of 45 the box becomes the axis-aligned square of half (hx+hz)·√½: a 6 x 18 Village Express blocks a 17 x 17 square.
3. **Tree circle.** `FootprintRadius` Small 2.1 / Medium 2.8 / Large 3.5 is the spacing circle; the canopy reaches 1.9 / 2.5 / 3.3 (special trees 3.3).
Example: Large tree beside the Little Snowman at yaw 0: centre distance 5.0 today, 4.3 after; beside the Countdown Clock 5.5 -> 4.5; beside the Village Express at 45: about 12.0 -> 8.2 off its side.

Not decor (functional zones, unchanged, see "Out of scope"): KeepClear `Stand` 32 x 24 for every HQ tier vs HQ art 18 x 12 (Sales Tent) to 26 x 17 (Mountain Chalet); `Checkout*` (queue lanes), `Gate` (entrance path), `Pickup`, `Bays`, `Spawn`, `Sign`, `Netting` (machine 4 x 3 plus browse room). Parking is outside the lot.

## Implementer tier
Tier: L. Reason: changes the server-authoritative Stock.Place / Decor.Place spot validation on a live game (remote validation); owner asked for L.

## Skill checks
- roblox-security: the server keeps validating every spot with the shared `Stocking.check`; the client preview uses the same module, never a client-only rule.
- roblox-luau-types: `--!strict`; the new `base` field is optional (`Base?`) so every existing `Box` literal (KeepClear, break area) still type-checks; no `any` casts added.
- roblox-luau-core/patterns: pure functions, no new requires cycles (DecorFootprint requires only GameConfig and DecorShop).
- roblox-tooling: `lune run tools/check.luau` gates on the test count; new tests are pure (no services).
- collaboration-mode: no Studio claim without a run; collision unchanged is proven by the playtest collider check, not by intent.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | `DecorPlacement.TreeClear`, `Placement.CanopyRadius` |
| `src/shared/DecorFootprint.lua` | Change | `Base` type, `treeSize`, `base`; `box` carries `base` |
| `src/shared/Stocking.lua` | Change | `Box` = `DecorFootprint.Box`; `canopyRadius`, `hitsBase`, `treeHitsDecor`; decor loop in `check` |
| `src/shared/DecorPlacement.lua` | Change | tree loop in `check` uses `Stocking.treeHitsDecor` |
| `tests/studio/Cases/TreeClear_Test.lua` | New | headless tests below |
| `tests/studio/Playtest/Steps/DecorPlace.lua` | Change | step `116 TREE_BESIDE_DECOR` |
| `docs/DECISION_LOG.md`, `docs/MODEL_INTEGRATION.md` | Change | one entry; one contract line |

No change to client modules, `DecorWorld`, art, `DecorShop.Items`, `DecorPlacement.Footprints`, `CocoaMachine` sizes, `DecorAppeal`, `Staff`, `HqMove`, `BusinessState`, `RunPlaytest.decorBlocks` (it calls `Stocking.check` and follows automatically).

## Data and config
`GameConfig.Placement.CanopyRadius = { Small = 1.9, Medium = 2.5, Large = 3.3 }` (MODEL_INTEGRATION tree max radii; Large takes the special-tree 3.3). Comment: `-- CM2-HOTFIX5: tree vs decor only; spacing keeps FootprintRadius`.

`GameConfig.DecorPlacement.TreeClear` = map `{ [id] = { x = <studs>, z = <studs> } }`, value = collider size + 2·|collider offset| per axis (symmetric about the pivot, so it is facing-independent), rounded up to 0.05. Blender x -> sizeX, Blender y -> sizeZ. Comment: `-- CM2-HOTFIX5: tree clearance = the art's Collider_Body XY (+ |offset| both sides); never above the envelope`. All 39 ids:

| id | envelope | collider X x Z | offset | TreeClear x, z |
|---|---|---|---|---|
| MarketGiftPile | 4x4 | 3.6x3.4 | 0 | 3.6, 3.4 |
| MarketSnowyBench | 6x3 | 6.0x1.8 | z .05 | 6.0, 1.9 |
| MarketFirewoodStack | 5x3 | 4.4x1.6 | 0 | 4.4, 1.6 |
| MarketSkateSign | 3x2 | 2.8x1.8 | 0 | 2.8, 1.8 |
| MarketSantaMailbox | 3x3 | 2.0x1.6 | 0 | 2.0, 1.6 |
| MarketLanternRow | 10x2 | 9.4x1.4 | z .1 | 9.4, 1.6 |
| MarketLightArch | 10x3 | 9.6x1.4 | 0 | 9.6, 1.4 |
| MarketCarouselHorse | 4x6 | 3.8x4.8 | z .2 | 3.8, 5.2 |
| MarketChristmasPyramid | 6x6 | 5.6x5.6 | 0 | 5.6, 5.6 |
| WinterSnowLantern | 4x4 | 3.4x3.4 | 0 | 3.4, 3.4 |
| WinterIceSculpture | 4x4 | 2.6x2.6 | 0 | 2.6, 2.6 |
| WinterCountdownClock | 4x4 | 2.4x2.4 | 0 | 2.4, 2.4 |
| WinterSnowCastle | 8x8 | 7.4x7.4 | 0 | 7.4, 7.4 |
| AdventWreath | 3x2 | 2.8x1.6 | 0 | 2.8, 1.6 |
| AdventStarLantern | 3x3 | 2.8x2.0 | x .05 | 2.9, 2.0 |
| AdventCandyLamp | 3x2 | 2.0x0.9 | x .1 | 2.2, 0.9 |
| AdventSnowman | 3x3 | 2.0x1.9 | z .05 | 2.0, 2.0 |
| AdventGingerbreadHut | 5x5 | 4.0x3.6 | 0 | 4.0, 3.6 |
| AdventReindeerSleigh | 3x10 | 2.6x9.4 | z .12 | 2.6, 9.65 |
| CandleArch | 6x2 | 5.6x1.2 | 0 | 5.6, 1.2 |
| CandleLanternPost | 2x2 | 1.2x1.2 | 0 | 1.2, 1.2 |
| CandleWreathStand | 3x3 | 2.2x2.2 | 0 | 2.2, 2.2 |
| CandleMiniFir | 3x3 | 2.4x2.4 | 0 | 2.4, 2.4 |
| CandleStarSled | 3x5 | 2.4x4.5 | z .15 | 2.4, 4.8 |
| FrostSnowflakeArch | 6x2 | 5.6x1.2 | 0 | 5.6, 1.2 |
| FrostIceLantern | 2x2 | 1.3x1.3 | 0 | 1.3, 1.3 |
| FrostIgloo | 5x5 | 4.0x4.4 | z .2 | 4.0, 4.8 |
| FrostPolarBear | 3x5 | 2.6x4.8 | z .1 | 2.6, 5.0 |
| FrostCrystalFir | 3x3 | 2.6x2.6 | 0 | 2.6, 2.6 |
| DecorLanternBoardwalk | 10x3 | 9.8x2.8 | 0 | 9.8, 2.8 |
| DecorFarmTruck | 6x12 | 5.4x11.4 | 0 | 5.4, 11.4 |
| DecorSnowGlobe | 5x5 | 4.6x4.6 | 0 | 4.6, 4.6 |
| DecorWorkshopElf | 4x4 | 3.8x3.8 | 0 | 3.8, 3.8 |
| DecorToyTrain | 6x12 | 5.6x11.6 | 0 | 5.6, 11.6 |
| DecorSnowMaker | 4x4 | 3.6x3.6 | 0 | 3.6, 3.6 |
| DecorFatherChristmas | 4x4 | 3.8x3.8 | 0 | 3.8, 3.8 |
| DecorPhotoCorner | 10x6 | 9.6x5.6 | 0 | 9.6, 5.6 |
| DecorVillageExpress | 6x18 | 5.0x17.6 | 0 | 5.0, 17.6 |
| CocoaMachine | 4x6 | 3.6x2.6 | z 1.6 | 3.6, 5.8 |

Excess per side today (envelope minus TreeClear, halved): 0 to 0.8 studs, plus 0.2 to 0.3 from the tree circle; at 45 degrees several studs on long items.

## Steps
1. **GameConfig**: add the two tables above (TreeClear right after `Footprints` inside `GameConfig.DecorPlacement`, typed `{ [string]: { x: number, z: number } }`; CanopyRadius after `FootprintRadius`).
2. **DecorFootprint**:
   - `export type Base = { x: number, z: number, hx: number, hz: number, diagonal: boolean }`; `export type Box = { minX: number, maxX: number, minZ: number, maxZ: number, base: Base? }`.
   - `DecorFootprint.treeSize(id: unknown): { sizeX: number, sizeZ: number }?`: the TreeClear entry for a string id with an entry; else the envelope sizeX/sizeZ of `size(id)`; else nil.
   - `DecorFootprint.base(itemId: unknown, x: number, z: number, yaw: number): Base?`: hx, hz = treeSize/2; `turn = yaw % 180`; `turn % 90 ~= 0` -> `diagonal = true` (halves unchanged); `turn == 90` -> swap; else as is. Centre (x, z).
   - `box(...)`: min/max exactly as now; add `base = DecorFootprint.base(itemId, x, z, yaw)`.
3. **Stocking**:
   - `export type Box = DecorFootprint.Box` (replaces the local definition; KeepClear and break-area boxes simply have no `base`).
   - `Stocking.canopyRadius(sizeId: string): number` = `GameConfig.Placement.CanopyRadius[sizeId] or Stocking.radius(sizeId)`.
   - `Stocking.hitsBase(x: number, z: number, r: number, base: DecorFootprint.Base): boolean`: `dx, dz` from the base centre; local `near(a, b, ha, hb)` = distance from (a, b) to the clamped point in [-ha, ha] x [-hb, hb] is `< r`. Not diagonal: `near(dx, dz, hx, hz)`. Diagonal: `u = (dx + dz) * SQRT_HALF`, `v = (dz - dx) * SQRT_HALF`; true when `near(u, v, hx, hz) or near(u, v, hz, hx)` (both 45 degree orientations: the lot frame mirrors z on plots with facing -1, so the union is the facing-independent shape; it lies inside today's 45 degree box).
   - `Stocking.treeHitsDecor(x: number, z: number, sizeId: string, box: Box): boolean`: with `box.base` -> `hitsBase(x, z, canopyRadius(sizeId), box.base)`; without -> `hitsBox(x, z, radius(sizeId), box)` (old rule).
   - `Stocking.check` decor loop: `if Stocking.treeHitsDecor(x, z, sizeId, box) then return false, "TooClose" end`. Order and codes unchanged. Header comment: `-- CM2-HOTFIX5: trees test decor by its base and the canopy radius`.
4. **DecorPlacement.check** tree loop: `Stocking.treeHitsDecor(tree.x, tree.z, tree.sizeId, box)` (same rule both ways, so a decor can be picked up and put back beside a tree). Decor-vs-decor `overlaps`, KeepClear, browse zone and break area keep the envelope box.
5. **Docs**: DECISION_LOG entry "2026-12-07 CM2-HOTFIX5: trees test decor by the art's Collider_Body footprint (`DecorPlacement.TreeClear`) and the canopy radius (`Placement.CanopyRadius`); 45 degree decor by both diagonals; decor-decor, KeepClear, collision and tree spacing unchanged; only loosens, saves stay valid; HQ Stand box left as is (owner question)." MODEL_INTEGRATION, decor contract: "A new decor id needs a `DecorPlacement.TreeClear` entry = Collider_Body XY + 2·|offset| (CM2-HOTFIX5; TreeClear_Test enforces it)."

## Saved placements
Shrinking only loosens: TreeClear <= envelope per axis, CanopyRadius <= FootprintRadius, and the ±45 union lies inside the old 45 degree square, so any spot the new rule rejects the old rule rejected too (test 5 proves it on a grid). Saves hold no footprint; no field, migration or load-time change; every existing tree and decor stays valid.

## Tests (headless)
New `tests/studio/Cases/TreeClear_Test.lua` (auto-found by `tests/headless/run.luau`). It keeps its own `MEASURED = { [id] = { cx, cz, ox, oz } }` copied from the table above. Fixture: `input = { lotExpansion = maxLevel, trees = {}, decor = { DecorFootprint.box(id, 0, -50, yaw) } }`; yaws {0, 45, 90, 135}; sizes Small, Medium, Large; `e` = half extent per axis (`base.hx`/`base.hz`; diagonal: `(hx + hz) * sqrt(0.5)` both).
| Test name | Asserts |
|---|---|
| TreeClear covers every decor id | each `DecorFootprint.ids()` id has an entry; `x <= sizeX`, `z <= sizeZ`; `cx + 2|ox| - 0.001 <= x <= cx + 2|ox| + 0.1`, same for z |
| canopy radius within the spacing circle | each size: `CanopyRadius <= FootprintRadius`; values 1.9 / 2.5 / 3.3 |
| tree beside every decor fits | every id x yaw x size x side (+x, -x, +z, -z) at `e + canopy + 0.05`: `Stocking.check` ok; `DecorPlacement.check({lotExpansion=max, trees={that tree}}, id, 0, -50, yaw)` ok |
| overlap is still rejected | tree at (0, -50): `TooClose` for every id x yaw x size, and `DecorPlacement.check` with that tree `TooClose`; yaw 0 and 90, every side at `e + canopy - 0.05`: `TooClose` |
| tree clearance only loosens | every id x yaw x size, dx, dz in -14..14 step 1 around (0, -50): `not treeHitsDecor(...) or hitsBox(x, z, radius(size), box)` |
| a Large tree sits closer than before | every id, yaw 0, +x at `old half + FootprintRadius.Large - 0.1`: `Stocking.check` ok |

Existing tests: all must pass unchanged. If one asserts a `TooClose` the new rule allows, stop and report (do not edit it).

## Playtest (Studio, via playtester) — runs NOW (placement rules on a live game)
New step `addStep("116", "TREE_BESIDE_DECOR", { "03", "92" }, ...)` in `Steps/DecorPlace.lua` (full mode, not in SMOKE; header comment lists it). Body, always cleaning up in a `pcall` wrapper like 92b:
1. `pauseCustomers` true (restore the found state at the end, as 92c), `decorGate {clear = true}`, `decorClear`, `setProgression` lotExpansion max; ids = the 92b list (Winter ids only when Winter is enabled; no CocoaMachine). 4 Medium Douglas in a bay via `bayWith(R.userId, 4)`, else `orderTrees(R.userId, 4)` + `awaitDelivery` (as RowFill).
2. Per id (index i): `decorCrate` 1, place at (0, -50), yaw `({0, 90, 45})[(i - 1) % 3 + 1]`. Check: `Decor_<id>` is "Art"; its `Collider_Body` has `CanCollide` true and `Size.X`, `Size.Z` within 0.05 of MEASURED cx, cz (collision unchanged).
3. Probe (before any tree): Stock.Place 1 Medium at +x, distance `e + 2.5 - 0.5` for yaw 0/90, at the decor centre (0, -50) for yaw 45 (a 45 degree corner is not on the x axis) -> not ok, errorCode `TooClose`.
4. Sides +x, -x, +z, -z at `e + 2.5 + 0.1` (`Stocking.round`): pure `Stocking.check(layoutInput(snap), ...)`; when ok, Stock.Place count 1 must be ok; when not, the code must be `TooClose` from a tree this step placed (skip). +x must be ok for every id.
5. If ServerStorage `PlaytestHoldTreeBeside` is true: set `PlaytestTreeBesideReady` = id, wait until the playtester clears it or 12 s.
6. Stock.Store every tree placed, Decor.PickUp the decor. On errorCode `RateLimited`: wait 2 s, resend with a new request id, at most 3 times.
7. Result: `"ids <n>, trees <placed>, skipped <k>"`.
Playtester: smoke run, then `only = {"116"}` with `PlaytestHoldTreeBeside` true, one screenshot per id (tree beside decor, no visible gap beyond a few tenths, no needles through the solid body); walk the character into the Farm Truck, Snowman and Village Express: blocked as before.

## Acceptance
- `lune run tools/check.luau` green; test count = previous passed/run + 6.
- Step 116 PASS in Studio with the smoke run PASS; screenshots recorded; collider sizes match MEASURED.
- A tree fits beside every decor item at every yaw; overlap still `TooClose`; old saves load with every tree and decor kept.

## Out of scope
- KeepClear boxes (HQ Stand per tier, checkouts, gate, pickup, bays, spawn, sign, netting), break-area, parking: functional zones; a tier-aware Stand box needs tree moves on HQ upgrade (new behaviour, post-freeze).
- Decor-vs-decor and decor-vs-KeepClear footprints, appeal points (`DecorAppeal` reads the envelope), art and colliders.
- Tree-tree spacing (`FootprintRadius`, Gap) and tree-vs-KeepClear.

## Amendment 1 (2026-12-07): step 116 needs a clear test spot
**Diagnosis: test tooling, not a regression.** Decor.Place returns `InvalidPlacement` whenever `DecorPlacement.check` fails (DecorPlacement.lua, `place`). The save "Playtest A" has Large trees beside (0, -50). Example: the Korean fir at (-2, -45.5) is 2.81 studs from the Gift Pile's new base (half 1.8 x 1.7), which is less than the canopy radius 3.3, so the result is `TooClose`. The old rule blocked it as well (2.5 < 3.5). The step had assumed an empty back area. The production rules stay unchanged. Collisions PASS.

Changes, only in `Steps/DecorPlace.lua`, step 116:
1. **Clear the disc first.** Run this right after `decorClear`, before the loop. `CLEAR_RADIUS = 18`: the largest half extent 8.8, plus the side offset 2.6, plus the Medium spacing radius 2.8, plus the Large spacing radius 3.5, rounded up. From `snap(R.userId).placements`, take every tree whose centre lies within `CLEAR_RADIUS` of (`BESIDE_X`, `BESIDE_Z`). Save its `speciesId`, `sizeId`, `x`, `z` and `rotation` in `besideMoved`. Then send `Stock.Store { placementId = placement.placementId }` through `actRetry`. If a Store fails: restore the trees already stored (step 3), then `check(false, "116 clear: Stock.Store <code>")`.
2. **Check before placing.** Call `DecorPlacement.check(layoutInput(snap), id, BESIDE_X, BESIDE_Z, yaw)` before each `Decor.Place`. When it fails, fail the step with `"<id> spot blocked: <code>"`. When it passes, `Decor.Place` must return ok as before.
3. **Restore the trees.** This runs in the step's cleanup `pcall`, after the step's own trees are stored and the decor is picked up, so it also runs when the step fails. For each `besideMoved` entry, in order, find a bay from the snapshot whose `speciesId` matches and whose `counts[sizeId] >= 1`. Send `Stock.Place { bay, speciesId, sizeId, x, z, rotation, count = 1, gap = 0.5 }` through `actRetry`. Restore failures do not throw. They are added to the result as `"restore failed <n>"`, and the step fails when `n > 0`, after cleanup.
4. **Result.** `"ids <n>, trees <placed>, skipped <k>, moved <m>, restored <r>"`.
5. **No new test.** Nothing headless changes; the test count stays at previous + 6.

Playtester: rerun the smoke run plus `only = {"116"}` with the hold. Expect all ids (35, or 39 with Winter) to reach the hold. Afterwards confirm that "Playtest A" shows the moved trees back at their spots (count and positions from the snapshot before and after).
