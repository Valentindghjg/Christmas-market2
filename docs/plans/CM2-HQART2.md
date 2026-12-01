# CM2-HQART2 — Timber Pavilion upgrade (HQ 2)

Planner → `modeler` → `reviewer`. All decided; if something is missing, stop and report.

## Goal
HQ 2 reads as an open, festive timber pavilion: richer than the tent, lighter than the hut (no closed walls, no door, no chimney); gameplay points unchanged.

## Source of truth
Backlog CM2-HQART2 + 0i rules/common Accept; DECISION_LOG 2026-12-01 "HQ art upgrade"; MODEL_INTEGRATION "HQ art (CM2-13a)"; keep-clear per CM2-13D; patterns per `CM2-HQART3.md`.

## Implementer tier
Tier: MODEL (quality A, budget H). Reason: art lane only; no `src/`, no wiring.

## Skill checks
- Prove every item (renders, `report.json`, `CM2_KIT_OK`); no unrun Studio claims.
- Kit + `hq_common` only, `K.seed(132)`, merge by key; no new `hq_common` functions; no `K.awning` (none needed).
- Bevel: wood 0.03-0.06, snow 0.08-0.12; exception: strips < 0.25 wide and floor boards get bevel 0-0.02.
- Round shapes 6-10 sides; at most 3 render rounds.
- Snow on every upward outdoor surface: here only the roof (plinth, beams, counter, sign lie under the eave ±11.7 x ±8.7).
- Player 5 studs; head room ≥ 5 above the floor (0.6) under lanterns. Colliders unchanged; add no `COL_`.
- Glow only via `LightWarm`; `WarmLight` bare (no Light/emitter).
- README checklist 1-7 with evidence; no text/logos (sign board blank).

## Files
| File | Change |
|---|---|
| `assets/art/source/Buildings/TimberPavilion/build.py` | rework, `K.run(build, tier="H")` |
| `.../TimberPavilion/asset.json` | see Data |
| `assets/art/previews/Buildings/TimberPavilion{,_back,_inside}.png` | previews |

## Data and config
**`asset.json`:** `tier` "H", `version` stays **3** (`art.luau build` bumps it to 4), `maxTriangles` 6000, `maxMeshParts` 16, `requiredAttachments` ["Entrance","Computer","Radio","WarmLight"]. No `ChimneySmoke` (no chimney).

**Frozen** (Roblox space, `report.json`; Blender (x,y,z) = Roblox (-X, Z, Y)):

| Item | Value |
|---|---|
| COL Plinth | (0, 0.3, 0), 22 x 0.6 x 16 |
| COL Post1..6 | (∓10/0, 4.2, ±7), 1.3 x 7.2 x 1.3 |
| COL RailSideL/R | (±10, 1.15, 0), 0.3 x 1.1 x 12.7 |
| COL RailBack | (0, 1.15, 7), 18.7 x 1.1 x 0.3 |
| COL Counter / Desk | (0.5, 2.4, -7.45) 11 x 3.6 x 1.4 / (0, 2.2, 6.2) 7 x 3.2 x 0.9 |
| Entrance / Computer / Radio | (-7, 0, -8) / (1.5, 3.8, 5.9) / (-2.2, 3.8, 6.2) |
| Size limit | X ≤ 23.65, Z ≤ 17.65, height ≤ 15.85 |

Keep every `K.collider`/`K.attachment` call, `H.counter`, `H.desk`, `H.computer`, `H.chair`, `H.desk_props` and both front/side `H.garland` calls verbatim.

**New** (Blender): `WarmLight` (0, 0, 6.1). Keep-clear box: x -2.3..-0.7, y 3.25..5.75, z 0.6..7.6.

**Palette** (12 keys): StoneGray, WoodWarm(+Shade), RoofGreen(+Shade), SnowWhite, SnowShade, RoofRed, MetalDark, LightWarm, NeedleGreen, GoldAccent.

**Triangles:** target ≤ 5600 (budget 6000).

## Steps
Blender, front = -Y. Constants FLOOR 0.6, POSTS, BEAM_Z 8.2, ROOF_A/B, EAVE_Z, RIDGE_Z, RIDGE_R, ROOF_T unchanged.

1. **Baseline** (old preview, `report.json`) to the scratchpad. Remove `railing()` and its calls, and `H.radio`.
2. **Plank floor.** `K.planks("Floor","WoodWarmShade",15,(20.0,0.9,0.05),(0,-6.533,0.625),(0,0.933,0),bevel=0.02,jitter=0.1)`; the 0.033 gaps show the stone as seams.
3. **Half-walls (back and sides; front stays open).** Rationale: rail colliders are frozen at 1.1, so the wall top stays within 0.15 of the collider top (a taller wall would let jumping players clip through it).
   - Boards, 3 rows, height 0.34, step 0.36, row centres z 0.82/1.18/1.54, bevel 0.03:
     - sides: `K.planks("HalfWall","WoodWarm",3,(0.2,12.7,0.34),(±10,0,0.82),(0,0,0.36),jitter=0)`;
     - back: two segments, size (8.7, 0.2, 0.34), start (±5.0, 7.0, 0.82), jitter 0.06.
   - WoodWarmShade cap rail 0.12 high, top z 1.83, 0.32 wide, same spans (bevel 0.03).
4. **Frame.** Posts, footings, knee braces, beams unchanged. Add a WoodWarm tie beam (19.2, 0.6, 0.6) at (0, 0, BEAM_Z), bevel 0.04.
5. **Shingle-look roof.** Replace BANDS/STEP:
   - `COURSES = (0.0, 0.12, 0.24, 0.36, 0.48, 0.60)`, `STEP = 0.07`; `hip(f0, STEP*i, ROOF_T, key, "Roof")`, key RoofGreen for even i, RoofGreenShade for odd i.
   - Snow for i ≥ 2: `hip(f0 + 0.04, STEP*i + 0.01, 0.12, "SnowWhite", "Snow")` (green lip per course, thick snow edge at f 0.28).
   - Fascia unchanged.
   - Icicles: 6 per long eave, `K.cone("Icicles","SnowShade",0.12,0.0,0.7,(x, ±8.7, 7.45), rot=(180,0,0), verts=6)`, x in -10, -6, -2, 2, 6, 10.
6. **Lanterns.**
   - Keep the 4 front-beam lanterns + hangers.
   - Centre: `H.lantern((0,0,6.75),"WoodWarmShade")` + WoodWarmShade hanger (0.06,0.06,0.7) at (0,0,7.55) up to the tie beam.
   - Attachment `WarmLight`.
7. **Crate corner** (front-left inside; no colliders, like the hut bench).
   - Local helper `crate(loc, size, rot_z)`: WoodWarm cube `size` (bevel 0.04) on loc (foot), plus 2 WoodWarmShade bands (size+0.06, size+0.06, 0.12) at 0.25 and 0.75 of its height, same rot.
   - Crates: A 1.4 at (-8.4,-5.9,0.65) rot 0; B 1.2 at (-8.9,-4.4,0.65) rot 8; C 1.0 on A (foot z 2.05) rot -12.
   - 3 NeedleGreen saplings in C: `K.cone("Saplings","NeedleGreen",0.28,0.0,0.9,…,verts=6)` at C centre + (±0.25, 0) and (0, 0.25), foot z 2.9.
8. **Blank sign** on the front face of post (-10, -7):
   - WoodWarm board (1.6, 0.1, 1.1) at (-10, -7.55, 4.6), bevel 0.03.
   - RoofRed frame, 4 strips 0.1 wide, 0.04 deep, on its -Y face (y -7.62).
   - No text.
9. **Interior.**
   - `H.radio_shelf(2.2, 6.72, top[2])` + `H.retro_radio((2.2, 6.2, top[2]))` (shelf back overhangs the desk by 0.07; the radio arch stays inside the back board).
   - Desk props unchanged (pot at x 3.25 clears the shelf at x 1.5..2.9).
10. **Loop.** Build, `art.luau export` + `render`, then `hq_views.py` with `--inside-cam 7.0,-9.5,4.6 --inside-target 0.5,6.2,4.2` (through the entry). Compare with the README; at most 3 rounds. Over 5600 tris: garland `GARLAND_SPACING` 0.8 → 1.0, then icicles 6 → 4 per eave, then floor-plank bevel 0.
11. **Upload.** `art.luau build Buildings/TimberPavilion` (no PC-2 key: BLOCKED). Copy the 3 previews to `assets/art/previews/Buildings/`.
12. **Checks.** `rojo build release.project.json -o release.rbxlx`; `art.luau verify release.rbxlx` 0 pending/0 failed; `lune run tools/check.luau`.
13. **PROGRESS**: tris/MP, rounds, README checklist per item, before/after table (size, colliders, 4 attachments from the `.rbxm`), plus the half-wall height rationale. Stage own files by path.

## Tests (headless)
None new; `tools/check.luau` PASS, 986/986 as on `main`.

## Playtest (Studio, via playtester)
Queued in "Studio-Test ausstehend" (reviewer adds queue + index line): 0i common Accept (5) for tier 2 (computer and radio prompts reachable as before).

## Acceptance
- 0i common Accept (1)-(5); `.rbxm` ArtVersion 4, ArtTier H.
- Steps 2-9 visible in the renders; `_inside.png` shows desk, monitor and the radio on its shelf.
- Richer than the tent (half-walls, plank floor, shingle courses, lanterns), lighter than the hut (open front, no door/chimney/windows).
- Keep-clear empty; size in limits; colliders and old attachments identical.

## Out of scope
`src/`, the light itself and the MODEL_INTEGRATION bullet (CM2-HQFX); other tiers; `hq_common.py`/`hq_views.py`; `K.awning` (CM2-KAWN).
