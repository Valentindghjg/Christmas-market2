# CM2-HQART4 — Mountain Chalet becomes a cosy log cabin (HQ 4)

Planner → `modeler` → `reviewer` (`cm2-task`). All decided; if something is missing, stop and report.

## Goal
HQ 4 reads at a glance as a small, warm, lived-in log cabin; gameplay points unchanged.

## Source of truth
Backlog CM2-HQART4 + 0i rules/common Accept; DECISION_LOG 2026-12-01 "HQ art upgrade"; MODEL_INTEGRATION "HQ art (CM2-13a)"; keep-clear from `docs/plans/CM2-13D.md`.

## Implementer tier
Tier: MODEL (quality A, budget H). Reason: art lane only (`assets/art/**`); no `src/`, no wiring (rojo reads the `.rbxm`).

## Skill checks
- Prove every item (renders, `report.json`, `CM2_KIT_OK`); claim no unrun Studio test.
- Use kit and `hq_common` only, with `K.seed(134)` and merge by key.
- Bevel: wood 0.03-0.06, snow 0.08-0.12. Round shapes: 6-10 sides. Render rounds: at most 3.
- Snow on every upward outdoor surface.
- Player 5 studs; doors at least 4 x 7. Colliders stay unrotated and identical; add no `COL_`.
- Glow only via `LightWarm`; no Light/emitter objects (new attachments are bare).
- Quality README checklist 1-7 with evidence; no text/logos; original geometry.

## Files
| File | Change |
|---|---|
| `assets/art/source/Buildings/MountainChalet/build.py` | rewrite, `K.run(build, tier="H")` |
| `.../MountainChalet/asset.json` | see Data |
| `.../Buildings/hq_common.py` | **add only** `retro_radio`, `radio_shelf` |
| `.../Buildings/hq_views.py` | new: back + inside renders (HQART3..1 reuse) |
| `assets/art/previews/Buildings/MountainChalet{,_back,_inside}.png` | previews |

## Data and config
**`asset.json`:**
- `tier` "H", `version` 4, `maxTriangles` 8000, `maxMeshParts` 16.
- `requiredAttachments` ["Entrance","Computer","Radio","ChimneySmoke","WarmLight"].
- `upload`: only `art.luau build` writes it.

**Frozen values** (Roblox space, as in `report.json`; Blender (x,y,z) = Roblox (-X, Z, Y)):

| Item | Value |
|---|---|
| COL Body | centre (0, 6.5, 0), size 26 x 13 x 18 |
| COL Balcony | centre (0, 7.95, -9.9), size 26.4 x 1.7 x 1.8 |
| COL Sill | centre (-2.5, 3.45, -9.4), size 12.8 x 0.3 x 1.0 |
| Entrance / Computer / Radio | (8.5, 0, -9) / (1.5, 3.2, 5.7) / (-2.2, 3.2, 6.0) |
| Size limit | X ≤ 31.225, Z ≤ 23.31, height ≤ 23.0 |

**New values** (Blender coordinates):
- `ChimneySmoke` (-8, 7, 21.4); `WarmLight` (-3, 4.5, 6.5).
- Keep-clear box: x -2.3..-0.7, y 3.05..5.55, z 0.06..7.

**Palette** (15 keys, at most 16 MeshParts): BarkBrown(+Shade), WoodWarm(+Shade), StoneGray(+Shade), RoofRed(+Shade), SnowWhite, SnowShade, LightWarm, GoldAccent, NeedleGreen(+Shade), MetalDark.

**Triangles:** target ≤ 7600.

## Steps
Blender coordinates, front = -Y. BX 13, BY 9, eave 13, ridge 19, ROOF_OVER 2.5.

1. **Baseline.** Old preview and `report.json` to the scratchpad.
2. **Shell.** Remove the balcony, the sales window and the solid stone box.
   - Stone foundation z 0..1.2 (Shade blocks).
   - Hollow walls from `H.log` (r 0.5, 6 sides, `cap_key="WoodWarm"`), outer faces on the body box.
     front/back 13 courses at z 1.65+0.9k; sides 12 courses offset +0.45 plus a WoodWarmShade top plate to z 13; crossed corner ends stick out 0.9; logs split at openings.
   - Plank floor z 0..0.06.
   - Gables: WoodWarm board-and-batten; front: 2 x 2 LightWarm loft window at z 15 (frame, cross).
3. **Roof.**
   - `K.gable_roof("Roof","RoofRed",26,18,6,13,overhang=2.5,thickness=0.5,snow=False)` with RoofRedShade fascia.
   - `H.gable_snow(26,18,6,13,2.5,cover=0.8,segments=8,thick=0.45)`. Red must show under the snow edge.
   - 6 SnowShade icicles per side eave; X over the limit → ROOF_OVER -0.05 steps.
4. **Chimney.**
   - StoneGray stack 2.2 x 2.2 at (-8, 7) to z 20.5 (Shade bands); cap 2.6 x 2.6 x 0.3; flue pot 1 x 1 x 0.6 to z 21.4; snow ring; `ChimneySmoke`.
5. **Front wall** (y -9).
   - Door x -10.5..-6.5, z 1.2..8.2: WoodWarm jittered planks, WoodWarmShade Z-brace and frame, MetalDark handle.
   - Wreath at (-8.5, -9.35, 6.6): 8 `K.ball` detail 0 (NeedleGreen/Shade), 3 GoldAccent berries, `H.bow` RoofRed.
   - `H.lantern` x -11.2 and -5.8, z 6, on brackets.
   - Windows A (x -3..1.5) and B (x 3.5..8), z 3.6..7.0.
     **Open, no pane** (interior shows); frame, cross mullion, RoofRed shutters; one long sill on the Sill collider.
6. **Other windows** (3 x 3.5, sill z 4).
   - Sides x ±13, at y ±3.5; back wall at x 6.
   - LightWarm pane, frame, mullion, RoofRed shutters, snow on the sill.
7. **Porch.**
   - Deck top z 1.2; y -9..-11.3; x ±13.2.
   - 2 steps at the door (x -10.5..-6.5): z 0.8 at y -10.1..-10.7, z 0.4 at y -10.7..-11.6.
   - Posts y -11.0 at x -12.9, -4.8, 2.5, 10.5, 12.9; railing top z 2.3, balusters, open at the steps, side rails.
   - Lean-to RoofRed roof, top z 8.8 at the wall to 8.0 at y -11.45; front beam z 7.2..7.7; snow cap, 8 icicles.
   - `H.garland` (GoldAccent baubles, RoofRed bows) at y -11.35.
8. **Details.**
   - Firewood stack: x 9.8..12.6, y -9.2..-10.4, z 1.2..3.2, logs along Y.
   - Stump at (-14.5, -6): r 0.7, h 1.1, with an axe (WoodWarm handle, MetalDark head).
   - Sled leaning on the right wall: x 13..13.9, y -6..-3, top ≤ 3.5.
9. **Interior.**
   - Desk, computer, chair, `desk_props` calls unchanged.
   - `H.radio` → `H.radio_shelf(2.2, 6.42, 3.2)` plus `H.retro_radio((2.2, 6.0, 3.2))`.
   - Fireplace at (-8, 7.9): 3.4 x 1.2 x 4.0, LightWarm firebox 1.6 x 1.4 facing -Y, mantel.
   - Rug RoofRed with RoofRedShade border, 4.4 x 2.8, at (-8, 4.5).
   - Attachment `WarmLight`.
10. **`hq_common` additions.**
    - `retro_radio(loc, case_key="WoodWarm", trim_key="WoodWarmShade")`:
      foot = loc; case 1.1 x 0.55 x 0.75 (bevel 0.08); arched top: 8-sided cylinder along X, r 0.38 (top +1.13); MetalDark grille with 4 slats left, LightWarm dial 0.3 x 0.16 and 2 GoldAccent knobs right; no antenna.
    - `radio_shelf(x, y_back, z, width=1.4, key="WoodWarmShade")`:
      back board width x 0.08 x 1.6, sides 0.1 x 0.8 x 1.5, shelf at z+1.4 with 2 books (RoofRed, GoldAccent).
11. **`hq_views.py`.**
    - Run: `blender -b --factory-startup <blend> --python assets/art/source/Buildings/hq_views.py -- --out-dir <dir> --inside-cam x,y,z --inside-target x,y,z`.
    - Copy Workbench/colour/collider logic of `tools/art/blender_render.py` (no import); palette from `src/shared/ArtPalette.lua`.
    - Writes `preview_back.png` (ortho, azimuth 225, elevation 25) and `preview_inside.png` (perspective, 24 mm); prints `ART_VIEWS_OK`.
    - Chalet camera: (-0.75, -10.8, 5.6), aimed at (-1.5, 6.0, 3.0).
12. **Loop.** Build, then `art.luau export` and `render`, then `hq_views.py`, then compare with the README; at most 3 rounds. If over 7600 triangles, cut in this order: garland density, icicles, balusters.
13. **Upload.** Run `art.luau build Buildings/MountainChalet`; without the PC-2 key, report BLOCKED. Copy the 3 previews to `assets/art/previews/Buildings/`.
14. **Integration checks.** `rojo build release.project.json -o release.rbxlx`, then `art.luau verify release.rbxlx`: expect 0 pending, 0 failed. Then `lune run tools/check.luau`.
15. **PROGRESS**: tris/MP, rounds, checklist per item, before/after table (size, colliders, 5 attachments from the `.rbxm`); note `Entrance` now lies under the threshold (no `src` reads it). Stage own files by path.

## Tests (headless)
None new; `tools/check.luau` PASS, count as on `main`.

## Playtest (Studio, via playtester)
Queued in "Studio-Test ausstehend" (reviewer adds queue + index line).
1. HQ 4 on a lot: screenshot from the road.
2. TEST_PLAN steps 21, 58, 59, 66 for tier 4: PASS.
3. Computer prompt reachable as before (radio prompt once CM2-RADIO1 exists).

## Acceptance
- 0i common Accept (1)-(5).
- Items (a)-(i) visible in the renders, among them:
  - 7 windows, 5 of them glowing
  - porch with 2 steps
  - desk, radio shelf, fireplace glow and rug through window A in `_inside.png`
- Keep-clear empty; size in limits; colliders and old attachments identical.

## Out of scope
`src/`, smoke and lights, the MODEL_INTEGRATION bullet for the new attachments (all CM2-HQFX); other tiers.
