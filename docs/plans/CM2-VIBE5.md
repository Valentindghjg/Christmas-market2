# CM2-VIBE5 — Fuller tree art

Pattern: CM2-VIBE3 plan; archive plans CM2-10c, CM2-12.

## Goal
Forest, village and sale trees look thick and lush (≥ 8 overlapping tiers, richer green, white snow) with the same footprints, pivots and triangle budgets, so no placement, test or world cap changes.

## Source of truth
Backlog CM2-VIBE5 (a)-(e); DECISION_LOG 2026-11-28 "vibe pass before the launch" and "CM2-VIBE2 forest wall (engineering)" (fir w ≤ 8.82); plan CM2-VIBE3W (world cap 310,000 tris / 2,100 MP / 700 models, planned 308,220 / 2,054 / 681); MODEL_INTEGRATION "Tree art (CM2-12)", "Map art (CM2-10c)", "Forest wall (CM2-VIBE2)". Reference: qualities only (saturated firs, bright snow tips).

## Implementer tier
Tier: MODEL. Reason: 18 Blender models plus palette data; no game code. Quality: sale trees and VillageTree **A**, forest firs/clusters **B** (unchanged).

## Skill checks
- cm2-modeling: kit + `K.seed`, flat shading, colour pairs main/Shade, snow on upward faces, ≤ 3 render rounds per model, no text.
- building: pivot unchanged (trunk foot / footprint centre), front -Y, colliders and attachments unchanged and unrotated; nothing floats.
- performance: per-model `maxTriangles`/`maxMeshParts` unchanged (hard); world totals must not move.
- lighting: no lights or Neon added (VillageTree bulbs stay as they are).
- collaboration: original geometry; repo is the truth; report measured numbers only.

## Replaced art (18; `asset.json` version 2 → 3, budgets unchanged)
| Batch | artPath | maxTris / MP | Keep (measured today) |
|---|---|---|---|
| B1 | Environment/ForestFir | 240 / 3 | W 8.75 × L 8.67 × H 16 |
| B1 | Environment/ForestClusterA | 1000 / 4 | 21.81 × 20.56 × 28 |
| B1 | Environment/ForestClusterB | 700 / 4 | 14.26 × 13.22 × 20 |
| B1 | Environment/VillageTree | 4000 / 10 | 29.89 × 29.89 × 48 |
| B2 | Trees/{DouglasFir,FrasierFir,NobleFir,BlueSpruce}/{Small,Medium,Large} (12) | 800 / 1000 / 1200, 7 MP | H 6 / 8 / 10, W/L = today's report |
| B3 | Trees/FrostcrownFir/Large, Trees/HollyberrySpruce/Large | 1600 / 7 | H 10.4, W/L today |

Note: the "6 species in S/M/L" are 4 species × 3 sizes plus the 2 specials (Large only); no new sizes are made.
Bounds: H exact (±0.05); forest pieces W and L in [0.95 × ART, ART + 0.05] (`MapLayout.ART`; ForestFir therefore ≤ 8.80 < 8.82); sale trees and VillageTree W/L ±10 % of today; same colliders, attachments (`TreeBase`, `Star`) and part names (`Needles*` stay non-colliding via `MapWorld.harden`).
**World totals:** budgets unchanged and `MapLayout` cap accounting uses `ART.triangles`, so the delta is **0**: 308,220 tris / 2,054 MP / 681 models after VIBE3W stay. Sale trees are spawned per lot; their budgets are unchanged too.

## Data and config
New `ArtPalette` keys (PROVISIONAL, SmoothPlastic) under `-- Lush trees (CM2-VIBE5, PROVISIONAL)` at the table end; no existing value changes (other models use the old Needle keys).
| Key | RGB | Key (Shade) | RGB | Used by |
|---|---|---|---|---|
| ForestNeedle | 38,122,62 | ForestNeedleShade | 24,88,48 | forest firs/clusters |
| NeedleLushGreen | 46,136,72 | NeedleLushGreenShade | 28,96,54 | DouglasFir |
| NeedleLushDeep | 30,110,76 | NeedleLushDeepShade | 18,76,54 | FrasierFir, VillageTree |
| NeedleLushSage | 80,142,106 | NeedleLushSageShade | 52,104,78 | NobleFir |
| NeedleLushBlue | 84,136,160 | NeedleLushBlueShade | 54,98,124 | BlueSpruce |
| NeedleLushSilver | 150,200,192 | NeedleLushSilverShade | 100,152,150 | FrostcrownFir |
| NeedleLushHolly | 26,114,62 | NeedleLushHollyShade | 16,80,44 | HollyberrySpruce |
Snow: `SnowWhite` (240,244,248, ≥ 235 ✓); no `SnowShade` on trees.

## Steps
0. `art.luau doctor` (exit ≠ 0 or no key: upload BLOCKED, report). Before any change render all 18 and copy `_build/<artPath>/preview_34.png` to `assets/art/previews/vibe5-before/<artPath>.png`.
1. **B1 shared code.** `tree_common.star_cone(..., cap_bottom=True, rot=(0,0,0), cap_top=True)`: new last kwarg; `False` omits the top p-gon (default keeps today's output). `map_common.lush_fir(top, base_radius, loc, tiers=8, verts=7, needle_key="ForestNeedle")`:
   - z0 = 0.10·top (lowest rim); trunk `K.cylinder("Trunk","BarkBrown", 0.14·R0, z0+0.5, …, verts=6)`.
   - h = 0.42·(top − z0); step = (top − z0 − h)/(n − 1); tier i base z_i = z0 + i·step; rim R_i = R0·(top − z_i)/(top − z0) (rims on the envelope, wider low); twist `K._rng.uniform(0, 360/verts)`.
   - needles: `K.cone("Needles", key, R_i, 0, h, …, verts)` (pointed, closed bottom).
   - snow (s = step/h): tiers 0..n−2 an open frustum ("Snow", SnowWhite, no caps, own bmesh in map_common) from f0 = 0.5·s to f1 = s + 0.1 of the tier height, radius 1.04 × cone radius + 0.06 lift; top tier a pointed `Snow` cone from f 0.12 to the apex, no bottom cap.
   - Round fix range: snow f0 0.35-0.65 × s; h 0.38-0.46.
2. **B1 models** (same seeds, colliders, positions, tops, base radii as today):
   - ForestFir: `lush_fir(16, 4.5, (0,0,0), 8, 7)`; W over 8.80 → R0 4.45.
   - ClusterA: same `FIRS` rows; tiers 8, verts 6; key column NeedleGreen → ForestNeedle, NeedleGreenShade → ForestNeedleShade.
   - ClusterB: same rows/rocks; tiers 8, verts 6, ForestNeedle.
   - VillageTree: `TIERS` = (13.0,6.0,11.0,9) (11.8,10.6,10.5,9) (10.5,15.2,10.0,9) (9.1,19.8,9.5,8) (7.7,24.4,9.0,8) (6.2,29.0,8.5,8) (4.7,33.5,8.0,7) (3.2,38.0,8.0,7); `BAUBLES_PER_TIER` (7,6,5,5,4,3,2,0); `SNOW_FROM` 0.22, `SNOW` 0.33; NeedleLushDeep/Shade; star, bulbs, planter unchanged.
   - Over budget, in order: trunk verts 6 → 5; smallest fir in the cluster verts −1; never fewer than 8 tiers, never a higher budget.
3. **B2 `tree_common.build`:** tiers Small 8, Medium 9, Large 10 (specials 10); tier height h = 0.34·crown (Noble 0.30), step = (crown − h)/(n − 1) (replaces `overlap`); needles and snow `cap_top` only on the top tier; the per-tier `NeedlesCore` cones become one `NeedlesCore` cone (r 0.45·R, from `base` to `crown_top`, verts 8); snow band via `_tier_band` from f0 = (1 − snow)·s to f1 = s + 0.10 (s = step/h). Species `snow` (share of the visible band): Douglas 0.45, Frasier 0.40, Noble 0.50, Blue 0.35, Frostcrown 0.60, Holly 0.40. Needle/core keys per the palette table; p, inner, droop, taper, t, leader, accents unchanged. Over budget: p −1 (min 7), then tiers −1 (min 8).
4. **B3:** Frostcrown and Hollyberry through the same builder; berries keep `BERRY_CLUSTERS` on tiers 1-6.
5. Per model (B1, B2, B3 in this order; one run per batch): build → `CM2_KIT_OK`, `export`, check `report.json` against the bounds, `render`, checklist vs `docs/art/quality-reference/`, ≤ 3 rounds; then `art.luau build <artPath>` (upload + normalize) and copy the preview to `assets/art/previews/<artPath>.png`.
6. `rojo build release.project.json -o release.rbxlx`; `art.luau verify release.rbxlx` → **67 integrated, 0 pending, 0 failed**.
7. Docs: MODEL_INTEGRATION new section "Lush trees (CM2-VIBE5)" after "Greenery (CM2-VIBE3)" (≤ 10 lines: paths, measured W×L×H and tris/MP, keys, builder rules); DECISION_LOG "CM2-VIBE5 tree art (engineering)" (keys, round changes, fallbacks used); PROGRESS before/after renders and self-review.

## Tests (headless)
None new. stylua, selene (`src tests tools`), headless count unchanged, `tests/tools/art_pipeline.luau` PASS, `rojo build` both project files, verify (step 6).

## Playtest (Studio, at once: art)
1. Smoke; step 21 "67 blender models … 0 failed, 0 duplicates", no `[ART]` warning for the 18.
2. Step 64 TREE_ART PASS (art mode, size, ground contact, labels for 4 species × 3 sizes).
3. Step 56 PASS (overlaps 0, counts unchanged). Screenshot from the road and from a lot: no gap between fir tiers, trees read green with white tips.

## Acceptance
- Backlog (a)-(e); every model ≥ 8 tiers, no see-through between tiers at eye height (front render), bounds table holds, budgets unchanged, world totals unchanged (308,220 / 2,054 / 681).
- No code change beyond the palette keys and the two Python builders; MapLayout untouched.

## Out of scope
Placement and counts (VIBE2/VIBE3W), Props/TreeBundle, `MapWorld` fallback Parts, lighting, new sizes/species.

## Amendment 1 (2026-11-28, after the B1 stop)
Cause: the clusters' edge firs have a bottom-rim corner pointing along ±Y (random twist), so L goes over `ART.l + 0.05`. Measured OK and kept: ForestFir 221 tris, 8.75 × 8.67 × 16.0; VillageTree 2,598 tris, 29.89 × 29.89 × 48.0.
1. **Option (b), not (a):** the radius stays (fuller look). In `lush_fir` add kwarg `flat_y_tiers=0`: the lowest `flat_y_tiers` tiers get a fixed twist instead of the random one, chosen so a flat side of the polygon faces ±Y (verts 6: rim y extent = R·cos 30° = 0.866 R; check in `report.json`, ±0.01). The random draw still happens for those tiers (`K._rng` sequence and all other twists unchanged).
   - ForestClusterA: fir 5 ((-8.0, 7.5), R 3.0) gets `flat_y_tiers=2`. Expected y max ≈ 10.1-10.25, L ≈ 20.4-20.5 (bound 19.53-20.61).
   - ForestClusterB: fir 3 ((3.5, 4.2), R 2.8) gets `flat_y_tiers=2`. Expected y max ≈ 6.62, L ≈ 13.1 (bound 12.56-13.27).
   - If a cluster is still over after this, fall back to (a) for that fir only: A fir 5 R 3.0 → 2.83, B fir 3 R 2.8 → 2.59. Record which one was used in DECISION_LOG.
   - Leave all other firs, `ART` and `MapLayout` as they are.
2. **Snow tip:** in `lush_fir` the top tier's pointed `Snow` cone starts at f **0.55** of the tier height (was 0.12), so the white reads as a tip of about the top 2.7 studs on a 16-stud fir. Round fix range 0.45-0.65. The lower tiers' bands (f0 = 0.5·s) stay as they are. This applies to ForestFir and both clusters, not to VillageTree or the sale trees (`tree_common` keeps step 3).
3. Rebuild ForestFir with the new snow tip and re-upload it (`art.luau build`). `asset.json` stays at version 3 if v3 is not in a pushed commit yet; otherwise set it to 4. VillageTree stays as uploaded.
4. Acceptance for B1 is unchanged: bounds table, budgets, and a green-dominant read at 20 studs with white tips only.
