# CM2-DECORECON-m — Nine premium decor models (Robux decor)

Implementer `modeler`; stop on gaps. **Art lane only** (files below); no `src/`, `.rbxm`, upload or **Studio**. Branch `wip/CM2-DECORECON-b` (shared with -b); never on `main` before Thu 2026-12-10 09:00 CET.

## Goal
Nine original static models at `Decor/<id>`, clearly richer than the cash decor, ready for the owner upload and -b.

## Source of truth
Backlog entry (`docs/BACKLOG_LATER.md`, CM2-DECORECON-m); `CM2-DECORECON-b.md` "Data and config" (ids, binding envelopes); `CM2-DECO2b.md` (contract, file set); `CM2-DECO2c.md` (`star` helper); `CM2-DECO4b.md` (notation, "rd"); quality-reference README; DECISION_LOG 2026-12-03 (owner uploads in batches).

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: **all nine A** (sold for Robux, placed on the own lot, seen close up and in the shop picture; README "if in doubt, higher").

**Split (plan budget):** geometry is in three sub-plans, three modeler runs in this order on the branch; this file binds all three:
| Sub-plan | Models |
|---|---|
| `CM2-DECORECON-m1.md` | DecorFarmTruck, DecorToyTrain, DecorVillageExpress |
| `CM2-DECORECON-m2.md` | DecorWorkshopElf, DecorFatherChristmas, DecorSnowMaker |
| `CM2-DECORECON-m3.md` | DecorLanternBoardwalk, DecorSnowGlobe, DecorPhotoCorner |

## Skill checks
- cm2-modeling: do not open `cm2_kit.py` (interface in the skill); flat shading, 6-10 sides, bevel 0.03-0.06 wood / 0.08-0.12 snow; key plus `…Shade` where listed; no textures, text, logos; ≤ 3 render rounds per model.
- roblox-building: no gaps, floating parts or z-fighting (≤ 0.1 embedded is fine); 5-stud player scale; read back pivot, bounds, collider.
- roblox-lighting: no light objects; `LightWarm` (Neon) is the only glow; no `Bulb*` keys.
- Original only, provenance "original, cm2 kit, <date>"; no Toolbox, no generated or third-party mesh; no palette or kit change.
- A value that leaves a gap or the envelope is fixed in the render loop and listed as a deviation (as DECO4a/4b); anything else stops the run.

## Contract (all nine)
Origin = footprint centre on the ground; front -Y. Whole model inside the envelope: Blender x ±X/2, y ±Z/2, z 0..H. One collider `Body` (`K.collider`), no attachments, `requiredAttachments` []. `sys.path[:0] = ["tools/art/kit"]`; end with `K.run(build, tier="A")`. Static: nothing animated, no scripts. At most 10 palette keys per model (= MeshParts). Notation as DECO4b plus: "b" bevel, "n" sides, `K.ball` detail 1 unless "d0". `star(...)` = the DECO2c helper, copied into each build.py that uses it.

## asset.json (schema 1, version 1, `upload` {}, `requiredAttachments` [])
| artPath | displayName | tier | maxTriangles | maxMeshParts | X x Z x H | `K.seed` |
|---|---|---|---|---|---|---|
| Decor/DecorLanternBoardwalk | Lantern Boardwalk | A | 3200 | 10 | 10 x 3 x 7 | 76 |
| Decor/DecorFarmTruck | Farm Truck | A | 3600 | 10 | 6 x 12 x 7 | 70 |
| Decor/DecorSnowGlobe | Giant Snow Globe | A | 3000 | 10 | 5 x 5 x 8 | 77 |
| Decor/DecorWorkshopElf | Workshop Elf | A | 2800 | 10 | 4 x 4 x 6 | 73 |
| Decor/DecorToyTrain | Toy Train | A | 3600 | 10 | 6 x 12 x 5 | 71 |
| Decor/DecorSnowMaker | Snow Maker | A | 2600 | 10 | 4 x 4 x 8 | 75 |
| Decor/DecorFatherChristmas | Father Christmas | A | 3000 | 10 | 4 x 4 x 9 | 74 |
| Decor/DecorPhotoCorner | Photo Corner | A | 4000 | 10 | 10 x 6 x 10 | 78 |
| Decor/DecorVillageExpress | Village Express | A | 4000 | 10 | 6 x 18 x 8 | 72 |

**Richer than cash decor (measurable):** each model ≥ 1500 triangles and ≥ 8 MeshParts, at least one `LightWarm` glow group, snow on its upward surfaces, three levels of shape (main mass, secondary forms, accents). (Cash decor: 468-2816 tris, 4-10 MP.)

**Snow globe (planner ruling):** `ArtPalette` has no transparent key and stays unchanged, so the globe is a solid `GlassBlue` back half-shell with open ribs in front; the scene stays visible.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `assets/art/source/Decor/<id>/{build.py,model.blend,asset.json}` (9) | New | sources |
| `assets/art/previews/Decor/<id>.png`, `<id>_front.png` (9 + 9) | New | copies of `_build/.../preview_34.png` and `preview_front.png` |
| `docs/MODEL_INTEGRATION.md` | Change | section "Decor art (CM2-DECORECON-m)" after DECO4c's, extended per sub-plan |
| `docs/PROGRESS.md` | Change | evidence per sub-plan |

## Steps (per model, every sub-plan)
1. Write `build.py` (geometry from the sub-plan) and `asset.json` (table above).
2. `blender -b --factory-startup --python assets/art/source/Decor/<id>/build.py -- --out assets/art/source/Decor/<id>/model.blend` → `CM2_KIT_OK triangles=… meshparts=…`.
3. `lune run tools/art/art.luau export Decor/<id>` (contract: pivot, bounds inside the envelope, `Collider_Body`), then `lune run tools/art/art.luau render Decor/<id>` (Blender; no Studio). Check `_build/Decor/<id>/preview_34.png` (`preview_front.png` for the front) against README checklist 1-7; once per sub-plan compare with `previews/Decor/MarketChristmasPyramid.png` (must look richer).
4. Over budget → drop hidden-face bevels first, then the sub-plan's named reductions. Fix gaps from the render, list them as deviations.
5. Copy the two previews to `assets/art/previews/Decor/`. **Never** run `art.luau build`, `upload` or `normalize` (owner batch, PC entry below).
6. After the sub-plan's three models: `rojo build release.project.json -o release.rbxlx`, `lune run tools/art/art.luau verify release.rbxlx` (expect 0 failed; the new models count as pending until the upload), `lune run tools/check.luau`.
7. MODEL_INTEGRATION in the DECO4c format (paths, tier, envelopes, tris, MP, budgets, seeds, bounds, "asset id: pending PC upload", deviations); PROGRESS: tris/MP, rounds, fixes. Stage own files by path.

## Tests (headless)
None new; `lune run tools/check.luau` PASS, count unchanged.

## Playtest (Studio, via playtester)
None (no `.rbxm` before the upload). Look check on a lot in -b's step 51c after the upload; the reviewer adds one "Studio-Test ausstehend" line per sub-plan.

## Acceptance
- Per model: `CM2_KIT_OK` in budget; export contract green (bounds, `Collider_Body`); checklist 1-7 PASS with renders; "richer" numbers met; `_front.png` reads as the named object.
- Per sub-plan: `art.luau verify` 0 failed (pending = not yet uploaded, BLOCKED by the PC entry); check PASS.
- After the owner upload: `art.luau verify` 0 pending, 0 failed; no premium cell appears without its `.rbxm` (-b's rule, unchanged).

## Owner upload (PC entry draft, filed by the planner when m3 is reviewed; next free number at filing, now PC-50)
### PC-50 Neun Premium-Deko-Modelle hochladen (CM2-DECORECON-m L1)
- Status: offen · Art: zugriff
- Problem: Die 9 Robux-Dekos liegen als Quelle auf `wip/CM2-DECORECON-b` (`<SHA>`); Uploads machst du (DECISION_LOG 2026-12-03). Erst nach dem RC10-Publish; live mit CM2-DECORECON-b nach der Werbung.
- Deine Schritte: 1. PowerShell öffnen. 2. Ausführen:
  `cd "C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; git worktree add .claude\worktrees\decorecon-b wip/CM2-DECORECON-b; cd .claude\worktrees\decorecon-b; foreach ($d in "LanternBoardwalk","FarmTruck","SnowGlobe","WorkshopElf","ToyTrain","SnowMaker","FatherChristmas","PhotoCorner","VillageExpress") { lune run tools/art/art.luau build "Decor/Decor$d" }`
  Zweig schon anderswo ausgecheckt: dorthin `cd`, nur die `foreach`-Schleife. 3. Im Chat: „PC-50 hochgeladen“ (bei Fehler die letzte Meldung dazu).
- Prüfen: 9 Dateien `assets/art/rbxm/Decor/Decor*.rbxm`; jede der 9 `asset.json` hat `upload.modelAssetId` und `"version": 2`.
- Blockiert: CM2-DECORECON-m L1, danach -b Studio-Schritt 51c.
- Danach: Reviewer committet `.rbxm` und `upload`-Blöcke auf dem Zweig (`art.luau verify` 0 pending, 0 failed), Asset-IDs in MODEL_INTEGRATION, push.
- WIP-Branch: wip/CM2-DECORECON-b · Seit: <Datum>, planner

## Out of scope
`src/` (-b), animation, sound, particles, uploads, product IDs (PC-44), Studio.

## Amendment 1 (2026-12-05, planner ruling on m1 deviation 1)
**Ruling: deviation 1 accepted.** It removes only geometry no camera sees (inner wheel faces, faces under roof, rim or ground); the look is unchanged, and the ties 14 → 10 cut is a named m1 reduction. List it in MODEL_INTEGRATION as a deviation ("inner wheel side and hidden bevels dropped, Amendment 1").

**Wheel rule (binding for m1-m3):** every wheel uses the local helper from `DecorToyTrain/build.py` (`wheel(radius, width, loc, key, hub_key)`: 10 sides, bevel 0.03 on the outer rim only, hub on the outer face only), copied into each build.py that has wheels; never `K.wheel`. m2 and m3 plan no `K.wheel` (the m2 toy car's wheels are balls), so the rule changes no m2/m3 estimate.

**Triangle estimates, corrected (Step 4 order unchanged: hidden-face bevels, then named reductions):**
| Model | Was | Now | Built |
|---|---|---|---|
| DecorFarmTruck | 10 MP, 2400-3400 | **9 MP**, 2400-3400 | 2472 |
| DecorToyTrain | 2400-3400 | 3400-3600 (ties 10) | 3576 |
| DecorVillageExpress | 2800-3800 | 3700-4000 | 3888 |

**SnowMaker (m2):** the 1500-triangle floor stays binding. Below 1500: apply no reduction and raise `K.fir` tiers 3 → 4; still below 1500 → stop and report.

**Gift fixes (modeler, one render round each, then rerun Step 6 and update MODEL_INTEGRATION/PROGRESS):**
1. FarmTruck `bed()`: keep the red gift and its ribbons; add a stacked gift on it: `K.box("Trim","GoldAccent",(0.6,0.6,0.8),(-1.2,4.75,2.84),bevel=0.03)` (bottom 2.44, 0.01 into the red gift; top 3.24, 0.29 above the bed walls) and its ribbon `K.box("Paint","CarPaint",(0.62,0.12,0.82),(-1.2,4.75,2.84))`. No new key (9 MP); about +40 tris.
2. ToyTrain gift wagon: the second gift `box("Trim","GoldAccent",(0.7,0.7,0.6),(0.45,0.9,2.55),…)` becomes key `Wagon`/`RoofGreen` (same size, place, bevel). Zero triangle change (3576 stays); the gold rim then separates two coloured gifts.
Checklist 1-7 must still PASS on the new renders; previews recopied.

## Amendment 2 (2026-12-05, planner ruling after the m2 stop)
**Cause:** `K.ball` calls the icosphere with `subdivisions=max(1, detail)`, so detail 0 and 1 both give 20 triangles; the kit docstring and the cm2-modeling skill say 80. The kit stays unchanged (other rebuilds must not move); follow-up `CM2-KITBALL` (backlog, post-ad) fixes the docs only.

**Ball rule (m2, m3; replaces "`K.ball` detail 1 unless d0" in the contract):** every `K.ball` call names `detail` explicitly.
| detail | Triangles | Use |
|---|---|---|
| 2 | 80 | single round parts r ≥ 0.15: heads, bodies, hands, mittens, pompoms, sacks, finials, knots, snowman, snow drifts, plume |
| 1 | 20 | eyes, noses, cheeks, buttons, wheels, lights, garland balls, every ball r < 0.15; plan "d0" means detail=1 |

**m1 unaffected:** built and committed (f77fbcf) with kit-default balls; the measured counts in Amendment 1 stand; no rebuild.

**Triangle estimates, corrected:**
| Model | Was | Now |
|---|---|---|
| DecorWorkshopElf | 1600-2600 | ~1680 (geometry: m2 Amendment 2) |
| DecorFatherChristmas | 1800-2800 | ~1800 (same) |
| DecorSnowMaker | 1500-2400 | ~1820 (same) |
| DecorLanternBoardwalk | 2200-3000 | 2950-3300; over 3200 → its named reductions |
| DecorSnowGlobe | 1600-2600 | 1650-1900; below 1500 → no reduction, shell `u_segments` 12 → 16 and `v_segments` 8 → 10 |
| DecorPhotoCorner | 2600-3600 | 2000-2400 |

**Floor:** a model still below 1500 after the amended geometry → stop and report; never improvise geometry. Render rounds count anew from this amendment (≤ 3 per model).

## Amendment 3 (2026-12-05, planner ruling on the m3 deviations and observations)
**Deviations accepted** (list both in MODEL_INTEGRATION as m3 deviations):
1. SnowGlobe crown star at z 6.65 (top 7.1): closes a 0.14 gap to the crown; inside the collider.
2. Boardwalk planks start x -4.4 (12 planks, size x 0.78, step 0.8; deck -4.79..4.79): the value the plan left open.

**Fixes (modeler, one render round; zero new keys):**
| # | Model | Part | Change | Tris |
|---|---|---|---|---|
| a | PhotoCorner | wall star (-3.2, 5.2) | move to (-2.3, 5.5) (clear of the left fir) | 0 |
| a2 | PhotoCorner | wall star (3.3, 4.2) | move to (2.2, 4.0): the same defect behind the right fir (front render: only two stars visible) | 0 |
| b | SnowGlobe | pedestal light k 7 (φ 270°, inside the bow knot) | delete; 9 lights remain (k 0..6, 8, 9) | -20 |
| c | SnowGlobe | equator ring end segments i 0 and i 7 | size (0.62,0.12,0.12), loc (-2.2265,-0.5958,3.9) for i 0 and (2.2265,-0.5958,3.9) for i 7, rot unchanged (inner ends stay, outer ends pulled 0.15 along the tangent, inside the shell silhouette) | 0 |
Wall stars keep y 2.22 and size. Expected SnowGlobe 1776/9, PhotoCorner 2116/10, Boardwalk unchanged 3164/9.

Then rerun Step 6 (checklist 1-7 on the new renders, previews recopied), `art.luau verify` (137/9/0) and check; update the m3 lines in MODEL_INTEGRATION and PROGRESS. Any other defect seen: stop and report.

**PC entry:** the draft above is filed as PC-50 in `docs/CLAUDE_BACKLOG.md` on this branch (number free on `origin/main` at filing).
