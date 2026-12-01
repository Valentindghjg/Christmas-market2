# CM2-HQART1 — Sales Tent upgrade (HQ 1)

Planner → `modeler` → `reviewer`. All decided; if something is missing, stop and report.

## Goal
HQ 1 reads as a festive market tent, the humble start of the row but no longer bare: striped folded canvas, scalloped valance, timber frame, string lights, crates, a blank hanging sign; gameplay points unchanged.

## Source of truth
Backlog CM2-HQART1 + 0i rules/common Accept; DECISION_LOG 2026-12-01 "HQ art upgrade"; MODEL_INTEGRATION "HQ art (CM2-13a)"; keep-clear per CM2-13D; patterns per `CM2-HQART2.md` / `CM2-HQART3.md`.

## Implementer tier
Tier: MODEL (quality A, budget H). Reason: art lane only; no `src/`, no wiring.

## Skill checks
- Prove every item (renders, `report.json`, `CM2_KIT_OK`); no unrun Studio claims.
- Kit + `hq_common` only, `K.seed(131)`, merge by key; no new `hq_common` functions; no `K.awning` (none needed, CM2-KAWN open).
- Bevel: wood 0.03-0.06; exception: strips < 0.25 wide, braces, hangers, trim get bevel 0.
- Round shapes 6-10 sides; at most 3 render rounds.
- Snow: the canopy top only (deck, counter, crates lie under the eave ±9.7 x ±6.7).
- Player 5 studs; head room ≥ 5 above the floor (0.4) under the sign and beams. Colliders unchanged; add no `COL_`.
- Glow only via `LightWarm`; `WarmLight` bare (no Light/emitter).
- README checklist 1-7 with evidence; no text/logos (sign blank).

## Files
| File | Change |
|---|---|
| `assets/art/source/Buildings/SalesTent/build.py` | rewrite, `K.run(build, tier="H")`; docstring names the new parts |
| `.../SalesTent/asset.json` | see Data |
| `assets/art/previews/Buildings/SalesTent{,_back,_inside}.png` | previews (`_back`, `_inside` new) |

## Data and config
**`asset.json`:** `tier` "H", `version` stays **3** (`art.luau build` bumps it to 4), `maxTriangles` 5000, `maxMeshParts` 16, `requiredAttachments` ["Entrance","Computer","Radio","WarmLight"]. No `ChimneySmoke` (no chimney).

**Frozen** (Roblox space, `report.json`; Blender (x,y,z) = Roblox (-X, Z, Y)):

| Item | Value |
|---|---|
| COL Deck | (0, 0.2, 0), 18 x 0.4 x 12 |
| COL Pole1..4 | (±8.6, 4.025, ±5.6), 0.5 x 7.25 x 0.5 |
| COL BackWall | (0, 3.0, 5.6), 17 x 5.2 x 0.3 |
| COL Counter / Desk | (1.6, 2.2, -5.25) 12 x 3.6 x 1.4 / (0, 2.0, 4.6) 6 x 3.2 x 0.9 |
| Entrance / Computer / Radio | (-6.4, 0, -6.0) / (1.2, 3.6, 4.3) / (-2.0, 3.6, 4.6) |
| Size limit | X ≤ 19.84, Z ≤ 13.75, height ≤ 13.02 |

Keep verbatim: every `K.collider`/`K.attachment` call (the Desk collider stays 6 wide), the deck `K.planks`, the 4 `K.post` poles, `H.counter`, `H.computer`, `H.stool`, `H.desk_props` (keys unchanged), the 3 `K.string_lights` calls, constants `FLOOR`, `EAVE_*`, `APEX_Z`, `CLOTH`.

**New** (Blender): `WarmLight` (0, 0, 7.0). Keep-clear box: x -2.0..-0.4, y 1.65..4.15, z 0.4..7.4.

**Palette** (11 keys): WoodWarm(+Shade), RoofRed(+Shade), FabricCream(+Shade), SnowWhite, MetalDark, LightWarm, NeedleGreen, GoldAccent.

**Triangles:** target ≤ 4700 (budget 5000; old 2702).

## Steps
Blender, front = -Y.

1. **Baseline** (old `SalesTent.png` from git, `report.json`) to the scratchpad. Remove the pennant valance and `H.radio`.
2. **Folded canvas** (in `canopy()`). Each of the 8 gores (apex, P, Q) becomes two slabs meeting at a fold point `F = (mx, my, EAVE_Z - 0.2)`, m = midpoint of P, Q: `H.slab("Canopy", key, [apex, P_eave, F], CLOTH)` and `[apex, F, Q_eave]`; keys alternate RoofRed / FabricCream as now. Snow slabs unchanged (they cover the top ~45 %, which is the "ridge" snow).
3. **Scalloped valance.** Local helper `scallop(part, key, p0, p1, depth, segments=5)`: mid = (p0+p1)/2, u = p0-mid; arc points k = 0..segments, θ = π·k/segments: `mid + u·cos θ + (0,0,-depth·sin θ)`; verts [mid] + arc; faces fan `(0,k+1,k+2)` plus the reversed winding; `H.mesh(part, key, verts, faces, recalc=False)`. Per side: n = max(1, round(length/1.2)), same p0/p1 offsets (0.03 outward, z = EAVE_Z - CLOTH) as the old valance, depth 0.6, part "Valance", keys alternate RoofRedShade / FabricCreamShade by running count.
4. **Gold cord** on the valance top (bevel 0): GoldAccent boxes (19.5, 0.06, 0.1) at (0, ±6.76, EAVE_Z - CLOTH - 0.05) and (0.06, 13.5, 0.1) at (±9.76, 0, same z).
5. **Frame** (WoodWarm unless named).
   - Eave beams, bevel 0.04, centre z 7.45: front/back (17.7, 0.3, 0.3) at y ±5.6; sides (0.3, 11.7, 0.3) at x ±8.6.
   - Knee braces, bevel 0: (0.2, 0.2, 1.41) at (-8.1, ±5.6, 6.8) rot (0, 45, 0) and (8.1, ±5.6, 6.8) rot (0, -45, 0).
   - WoodWarmShade footings (0.8, 0.8, 0.3) at (±8.6, ±5.6, FLOOR + 0.15), bevel 0.04.
   - Finial: WoodWarm (0.2, 0.2, 1.2) at (0, 0, 10.5); `H.star((0, 0, 11.4), 0.9, "GoldAccent")`.
6. **Back wall folds.** Replace the cloth box with 8 panels (2.15, 0.2, 5.0), centres x = -8.5 + 2.125·(i + 0.5), y 5.6, z FLOOR + 2.5, rot (0, 0, 3 for even i, -3 for odd i), keys FabricCream (even) / FabricCreamShade (odd), bevel 0.04. Top rail unchanged.
7. **Hanging sign** (blank) over the counter: WoodWarm board (3.0, 0.1, 0.9) at (-1.6, -5.75, 6.6), bevel 0.03; RoofRed frame, 4 strips 0.1 wide, 0.04 deep on its -Y face (y -5.82); 2 MetalDark hangers (0.06, 0.06, 0.25) at x -2.8 and -0.4, y -5.6, z 7.175 (beam bottom to board top).
8. **Crate stack** (left inside behind the counter end; no colliders). Local helper `crate(loc, size, rot_z)` as in `TimberPavilion/build.py` (WoodWarm cube bevel 0.04 on its foot + 2 WoodWarmShade bands size+0.06 x size+0.06 x 0.12 at 0.25 and 0.75 height). A 1.4 at (-7.6, -3.6, FLOOR) rot 0; B 1.2 at (-7.7, -2.0, FLOOR) rot 8; C 1.0 on A (foot z FLOOR + 1.4) rot -12. 3 NeedleGreen saplings `K.cone("Saplings","NeedleGreen",0.28,0.0,0.9,…,verts=6)` at C centre + (±0.25, 0) and (0, 0.25), foot z FLOOR + 2.4.
9. **Interior.**
   - `top = H.desk((0, 4.6, FLOOR), 7)` (width 6 → 7 so the potted tree at x 3.25 clears the shelf, as HQART3; collider stays 6).
   - `H.radio_shelf(2.0, 5.1, top[2])` + `H.retro_radio((2.0, 4.6, top[2]))`.
   - Attachment `WarmLight`.
10. **Loop.** Build, `art.luau export` + `render`, then `hq_views.py` with `--inside-cam 6.0,-9.5,4.8 --inside-target 0.0,4.6,4.2` (through the entrance opening). Compare with the README; at most 3 rounds. Over 4700 tris: footing bevel 0, then back panels 8 → 6 (width 2.85, step 2.833), then scallop segments 5 → 4.
11. **Upload.** `art.luau build Buildings/SalesTent` (no PC-2 key: BLOCKED). Copy the 3 previews to `assets/art/previews/Buildings/`.
12. **Checks.** `rojo build release.project.json -o release.rbxlx`; `art.luau verify release.rbxlx` 0 pending/0 failed; `lune run tools/check.luau`.
13. **PROGRESS**: tris/MP, rounds, README checklist per item, before/after table (size, colliders, 4 attachments from the `.rbxm`); note desk width 6 → 7. Stage own files by path.

## Tests (headless)
None new; `tools/check.luau` PASS, 986/986 as on `main`.

## Playtest (Studio, via playtester)
Queued in "Studio-Test ausstehend" (reviewer adds queue + index line): 0i common Accept (5) for tier 1 (computer and radio prompts reachable as before).

## Acceptance
- 0i common Accept (1)-(5); `.rbxm` ArtVersion 4, ArtTier H.
- Steps 2-9 visible in the renders: folds, scallops, frame, string lights, crates, blank sign, ridge snow; `_inside.png` shows desk, monitor and the radio on its shelf.
- Humbler than HQ 2 (no half-walls, no shingles, cloth roof); clearly richer than the old tent.
- Keep-clear empty; size in limits; colliders and old attachments identical.

## Out of scope
`src/`, the light itself and the MODEL_INTEGRATION bullet (CM2-HQFX); other tiers; `hq_common.py`/`hq_views.py`; `K.awning` (CM2-KAWN).
