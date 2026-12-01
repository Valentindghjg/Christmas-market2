# CM2-HQART3 — Alpine Hut upgrade (HQ 3)

Planner → `modeler` → `reviewer`. All decided; if something is missing, stop and report.

## Goal
HQ 3 reads as a closed, snowy plank hut on a stone base, the step below HQ 4; gameplay points unchanged.

## Source of truth
Backlog CM2-HQART3 + 0i rules/common Accept; DECISION_LOG 2026-12-01 "HQ art upgrade"; MODEL_INTEGRATION "HQ art (CM2-13a)"; keep-clear per CM2-13D; patterns per `CM2-HQART4.md`.

## Implementer tier
Tier: MODEL (quality A, budget H). Reason: art lane only; no `src/`, no wiring.

## Skill checks
- Prove every item (renders, `report.json`, `CM2_KIT_OK`); no unrun Studio claims.
- Kit + `hq_common` only, `K.seed(133)`, merge by key; no new `hq_common` functions.
- Bevel: wood 0.03-0.06, snow 0.08-0.12; exception: battens and trim < 0.25 wide get bevel 0.
- Round shapes 6-10 sides; at most 3 render rounds.
- Snow on every upward outdoor surface; none on the step or the sheltered hatch counter.
- Player 5 studs; door 4 x 7. Colliders unchanged; add no `COL_`.
- Glow only via `LightWarm`; new attachments bare (no Light/emitter).
- README checklist 1-7 with evidence; no text/logos.

## Files
| File | Change |
|---|---|
| `assets/art/source/Buildings/AlpineHut/build.py` | rewrite, `K.run(build, tier="H")` |
| `.../AlpineHut/asset.json` | see Data |
| `assets/art/previews/Buildings/AlpineHut{,_back,_inside}.png` | previews |

## Data and config
**`asset.json`:** `tier` "H", `version` stays **3** (`art.luau build` bumps it to 4), `maxTriangles` 7000, `maxMeshParts` 16, `requiredAttachments` ["Entrance","Computer","Radio","ChimneySmoke","WarmLight"];

**Frozen** (Roblox space, `report.json`; Blender (x,y,z) = Roblox (-X, Z, Y)):

| Item | Value |
|---|---|
| COL Base | centre (0, 0.6, 0), size 24 x 1.2 x 16 |
| COL Body | centre (0, 4.85, 0), size 22.8 x 7.3 x 14.8 |
| COL Step | centre (-7.5, 0.35, -8.5), size 4.6 x 0.7 x 1.0 |
| Entrance / Computer / Radio | (-7.5, 0, -8) / (1.2, 4.4, 4.7) / (-2.0, 4.4, 5.0) |
| Size limit | X ≤ 27.83, Z ≤ 19.87, height ≤ 19.0 |

Keep their `K.collider`/`K.attachment` calls verbatim.

**New** (Blender): `ChimneySmoke` (8.0, 5.0, 16.3); `WarmLight` (-3.0, 3.8, 6.4). Keep-clear box: x -2.0..-0.4, y 2.05..4.55, z 1.2..8.2.

**Palette** (15 keys): StoneGray(+Shade), WoodWarm(+Shade), BarkBrownShade, RoofSlate(+Shade), SnowWhite, SnowShade, LightWarm, GoldAccent, NeedleGreen, RoofRed, FabricCream, MetalDark.

**Triangles:** target ≤ 6600.

## Steps
Blender, front = -Y. Walls: outer faces x ±11.4, y ±7.4, 0.3 thick, z 1.2..8.5. Roof unchanged: EAVE 8.5, RIDGE 14.5, SPAN 24, ROOF_DEPTH 16, ROOF_OVER 1.8, ROOF_T 0.4. HATCH (-5, 5, 3.6, 7.1), DOOR (5.5, 9.5, 1.2, 8.2).

1. **Baseline** (old preview, `report.json`) to the scratchpad. Remove logs, log ends, propped shutter + props, gable light, `H.radio`.
2. **Base.** Keep base + corner blocks. Snow strips `K.snow_cap` 0.5 deep x 0.1 on the 0.6 ledge: front x -11.6..4.9 and 10.1..11.6, both sides and the back full length.
3. **Walls (board-and-batten).**
   - WoodWarm panels (bevel 0.03) split at openings. Front: x -11.4..-5 full; under the hatch z 1.2..3.6; over it z 7.1..8.5; x 5..5.5 full; over the door z 8.2..8.5; x 9.5..11.4 full. Sides: split around the window y -3.2..-0.8, z 3.7..6.1. Back: solid.
   - BarkBrownShade battens 0.22 x 0.1 every 1.6 on outer faces, 0.4 clear of openings, z 1.2..8.4.
   - WoodWarmShade corner boards 0.45 x 0.45 x 7.3 at x ±11.375, y ±7.375.
   - Floor: WoodWarmShade slab 22.2 x 14.2 x 0.05 on z 1.2.
   - Gables: `K.prism("Gable","WoodWarm",22.8,0.3,5.2,(0, ±7.25, 8.5))`. Front battens as in the old code at x ±2, ±5, ±8 (y -7.45). `H.star((0,-7.55,11.6), 1.4, "GoldAccent")`.
4. **Roof.**
   - `K.gable_roof` (RoofSlate, `snow=False`) and RoofSlateShade fascia as before.
   - `H.gable_snow(24,16,6,8.5,1.8,cover=0.75,segments=8,thick=0.4)`. Slate must show under the snow edge.
   - 4 SnowShade icicles per side eave: `K.cone("Icicles","SnowShade",0.12,0.0,0.7,(±13.5, y, 6.95), rot=(180,0,0), verts=6)`, y in -6, -2, 2, 6. Top in the slab (z ±0.1).
5. **Chimney** at (8, 5).
   - StoneGrayShade stack 1.6 x 1.6, z 9.5..15.45; 2 StoneGray bands 1.7 x 1.7 x 0.15 at z 11.0 and 13.5.
   - Cap 2.0 x 2.0 x 0.3, z 15.45..15.75. StoneGray flue pot 0.8 x 0.8 x 0.5, z 15.75..16.25.
   - Snow ring of 4 `K.snow_cap`s on the cap around the pot, 0.2 thick: front/back strips 1.9 x 0.5 at y 5 ± 0.7, sides 0.5 x 0.9 at x 8 ± 0.7.
   - Attachment `ChimneySmoke`.
6. **Door.**
   - `K.planks` WoodWarm, 4 boards 0.96 x 0.22 x 7.0, y -7.25, jitter 0.04.
   - WoodWarmShade frame: jambs 0.3 x 0.5 at x 5.35 and 9.65; header 4.6 x 0.5 x 0.3 at z 8.35.
   - BarkBrownShade brace as before. MetalDark handle 0.12 x 0.15 x 0.4 at (9.0, -7.45, 4.6).
   - Step box unchanged.
   - Wreath centre (7.5, -7.6, 6.6): 8 `K.ball` NeedleGreen r 0.28, detail 0, on a 0.6 circle; 3 GoldAccent berries r 0.1; `H.bow((7.5,-7.85,6.0),"RoofRed",size=0.6)`.
7. **Lantern.** `H.lantern((10.6,-7.95,6.4),"BarkBrownShade")` with a BarkBrownShade bracket 0.12 x 0.6 x 0.12 at (10.6, -7.65, 7.05).
8. **Windows (2)**, one per side: centre (±11.4, -2.0, 4.9), opening 2.4 x 2.4.
   - LightWarm pane 0.1 thick at x ±11.35.
   - WoodWarmShade frame 0.2 deep and a cross mullion (0.1 bars).
   - Sill 0.5 x 2.8 x 0.15 at z 3.55 with a snow cap. No shutters.
9. **Sales hatch** (open, no pane).
    - WoodWarm counter (11.6, 1.6, 0.22) at (0, -7.6, 3.49); posts and header as old `hatch()`, at y -7.25.
    - `K.awning(11.2, 1.6, (0,-7.45,7.9), stripes=7, key_a="RoofRed", key_b="FabricCream", tilt=20)`.
    - Snow: `K.box("Snow","SnowWhite",(10.8,1.3,0.1), …, rot=(-20,0,0), bevel=0.08)` at the awning centre + 0.12 along its normal.
    - Garland as before at y -7.7 (top sag 0.2, two sides).
    - `K.string_lights((-5.4,-8.95,7.25),(5.4,-8.95,7.25),7,sag=0.3,radius=0.18,wire=False)`.
10. **Bench** on the ground, x -10.5..-7.0.
    - WoodWarm seat 3.5 x 0.8 x 0.2, top z 1.7, at y -8.8.
    - 2 BarkBrownShade leg pairs; WoodWarm backrest 3.5 x 0.15 x 0.7 at y -8.3, z 2.0..2.7.
    - `K.snow_cap((1.4,0.6,0.1),(-9.5,-8.8,1.7))`.
11. **Interior.**
    - `top = H.desk((0,5.0,1.2), 7, "BarkBrownShade")` (width 6 → 7: potted tree clears the shelf).
    - `H.computer` unchanged; `H.chair` frame "BarkBrownShade" (BarkBrown dropped). `H.desk_props(top, 7, -1.2, …)`, keys unchanged.
    - `H.radio_shelf(2.0, 5.42, 4.4)` + `H.retro_radio((2.0, 5.0, 4.4))`.
    - Attachment `WarmLight`.
12. **Loop.** Build, `art.luau export` + `render`, then `hq_views.py` with `--inside-cam 0,-9.5,5.8 --inside-target 0.2,5.0,4.6`. Compare with the README; at most 3 rounds. Over 6600 triangles: cut garland density, then icicles, then batten count (spacing 2.0).
13. **Upload.** `art.luau build Buildings/AlpineHut` (no PC-2 key: BLOCKED). Copy the 3 previews to `assets/art/previews/Buildings/`.
14. **Checks.** `rojo build release.project.json -o release.rbxlx`; `art.luau verify release.rbxlx` 0 pending/0 failed; `lune run tools/check.luau`.
15. **PROGRESS**: tris/MP, rounds, README checklist per item, before/after table (size, colliders, 5 attachments from the `.rbxm`); note desk width 6 → 7. Stage own files by path.

## Tests (headless)
None new; `tools/check.luau` PASS, 986/986 as on `main`.

## Playtest (Studio, via playtester)
Queued in "Studio-Test ausstehend" (reviewer adds queue + index line): 0i common Accept (5) for tier 3.

## Acceptance
- 0i common Accept (1)-(5); `.rbxm` ArtVersion 4, ArtTier H.
- Steps 2-11 visible in the renders; `_inside.png` shows desk, monitor and radio on its shelf through the hatch.
- Simpler than HQ 4: no porch, no log corners, 2 windows.
- Keep-clear empty; size in limits; colliders and old attachments identical.

## Out of scope
`src/`, smoke and lights, the MODEL_INTEGRATION bullet for the new attachments (CM2-HQFX); other tiers; `hq_common.py`/`hq_views.py`.
