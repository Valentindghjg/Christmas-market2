# CM2-DECO2b — Decor models batch b (Ice-Skate Sign, Santa Mailbox, Lantern Row)

Implementer `modeler`; stop and report on gaps. **Art lane only:** `assets/art/**`, `docs/MODEL_INTEGRATION.md`, `docs/PROGRESS.md`; no `src/`, no wiring. **No Studio** (code lane tests NET1).

## Goal
Three original models at `Decor/<id>` for DECO1's shop picture and DECO3's placement.

## Source of truth
DECISION_LOG 2026-11-30 decor list; `CM2-DECO1.md` R4; `CM2-DECO2a.md` (conventions); backlog DECO2 Accept; MODEL_INTEGRATION "Decor art (CM2-DECO2a)"; quality-reference README.

## Implementer tier
Tier: MODEL. Reason: three Blender models, no code. Quality: all **A** (bought, on the own lot, shown up close).

## Skill checks
- cm2-modeling: pattern `tools/art/kit/examples/market_stall.py`, do not open `cm2_kit.py`; flat shading, 6-10 sides, bevel 0.03-0.06 wood / 0.08 snow; key plus `…Shade`; no textures, text, logos (the skate sign shows a skate picture, no letters); ≤ 3 render rounds per model.
- roblox-building: no gaps, floating parts or z-fighting (touching or ≤ 0.1 embedded is fine); 5-stud player scale; read back pivot, bounds, collider.
- roblox-lighting: no light objects; `LightWarm` (Neon) is the only glow.
- Original only; provenance "original, cm2 kit". No palette change. `K.ball` = 20 tris.

## Contract (all three, as DECO2a)
Origin = footprint centre on the ground; front -Y. Whole model inside the envelope: Blender x ±sizeX/2, y ±sizeZ/2, z 0..height. One collider `Body`, no attachments. `sys.path[:0] = ["tools/art/kit"]`. Rotations are Blender degrees (x, y, z).

## Files
| File | New | Purpose |
|---|---|---|
| `assets/art/source/Decor/<id>/{build.py,model.blend,asset.json}`, `rbxm/Decor/<id>.rbxm`, `previews/Decor/<id>.png` + `_front.png` | New | as DECO2a |
| `docs/MODEL_INTEGRATION.md` | Change | section "Decor art (CM2-DECO2b)" after the 2a one |
| `docs/PROGRESS.md` | Change | evidence |

## asset.json (schema 1, version 1, `upload` {}, `requiredAttachments` [])
| artPath | displayName | tier | maxTriangles | maxMeshParts | envelope X x Z x H |
|---|---|---|---|---|---|
| Decor/MarketSkateSign | Ice-Skate Sign | A | 1400 | 10 | 3 x 2 x 8 |
| Decor/MarketSantaMailbox | Santa Mailbox | A | 1400 | 10 | 3 x 3 x 6 |
| Decor/MarketLanternRow | Lantern Row | A | 3000 | 9 | 10 x 2 x 7 |

## Steps
1. **MarketSkateSign** (`K.seed(44)`; post with a hanging picture board over a small ice patch):
   - `Base__StoneGray` box (0.8, 0.8, 0.3) at (-1.0, 0, 0.15) bevel 0.04; `K.post("Post", "WoodWarmShade", 7.2, (-1.0, 0, 0.3), width=0.35)`; `Cap__GoldAccent` ball r 0.22 at (-1.0, 0, 7.62) (top 7.84).
   - `Arm__WoodWarmShade` (2.4, 0.22, 0.22) at (0.15, 0, 6.9) bevel 0.03; `Brace__WoodWarmShade` (0.85, 0.15, 0.15) at (-0.56, 0, 6.5), rot (0, -45, 0) (right end up).
   - `Hooks__MetalDark` 2 boxes (0.06, 0.06, 0.45) at (-0.35, 0, 6.6) and (0.95, 0, 6.6).
   - `Frame__RoofRed` (1.95, 0.12, 1.45) at (0.3, 0.06, 5.75) bevel 0.03; `Board__WoodWarm` (1.8, 0.15, 1.3) at (0.3, 0, 5.75) bevel 0.04.
   - Skate picture, two skates, cx = -0.15 and 0.65, all at y -0.105: `Boot__FabricCream` shaft (0.3, 0.06, 0.5) at (cx-0.12, z 5.85) and foot (0.55, 0.06, 0.22) at (cx, z 5.6); `Blade__StoneGray` (0.7, 0.06, 0.06) at (cx+0.02, z 5.47) plus toe curl cylinder r 0.06, depth 0.06, rot (90, 0, 0) at (cx+0.37, z 5.52); `Laces__GoldAccent` (0.2, 0.07, 0.04) at (cx-0.12, y -0.11, z 5.95 and 5.8).
   - Snow: `K.snow_cap((2.3, 0.3, 0.1), (0.15, 0, 7.01))`; `K.snow_cap((2.0, 0.3, 0.12), (0.3, 0.03, 6.475))`; `K.snow_cap((0.8, 0.8, 0.12), (-1.0, 0, 0.3))`.
   - `Ice__GlassBlue` cylinder r 0.85, depth 0.06, 10 sides at (0.45, -0.1, 0.03).
   - `K.collider("Body", (2.8, 1.8, 7.8), (0, 0, 3.9))`. Expect 9 MP, 500-900 tris.
2. **MarketSantaMailbox** (`K.seed(45)`; red round-top mailbox on a post):
   - `Base__StoneGray` cylinder r 0.9, depth 0.3, 8 sides at (0, 0, 0.15) bevel 0.04; `Post__MetalDark` cylinder r 0.18, depth 2.0 at (0, 0, 1.3); `Collar__GoldAccent` cylinder r 0.3, depth 0.15 at (0, 0, 2.3).
   - `Box__RoofRed` (1.8, 1.4, 1.9) at (0, 0, 3.3) bevel 0.06; `Top__RoofRed` cylinder r 0.9, depth 1.4, 10 sides, rot (90, 0, 0) at (0, 0, 4.25); `Trim__RoofRedShade` (1.9, 1.5, 0.12) at (0, 0, 4.25).
   - Front (-Y): `Slot__GoldAccent` (0.9, 0.06, 0.18) at (0, -0.72, 3.85); `SlotDark__MetalDark` (0.75, 0.06, 0.06) at (0, -0.76, 3.85); `Letter__FabricCream` (0.6, 0.04, 0.4) at (0.05, -0.8, 4.0), rot (0, 8, 0); `Seal__RoofRed` cylinder r 0.07, depth 0.03, rot (90, 0, 0) at (0.05, -0.835, 4.0); `Door__RoofRedShade` (1.2, 0.05, 0.9) at (0, -0.72, 2.95); `Handle__GoldAccent` ball r 0.08 at (0.45, -0.77, 2.95); `Emblem__GoldAccent` cylinder r 0.2, depth 0.04, rot (90, 0, 0) at (0, -0.72, 4.6).
   - Side lantern (+X): `Hook__MetalDark` (0.35, 0.08, 0.08) at (1.07, 0, 3.9) and (0.06, 0.06, 0.25) at (1.2, 0, 3.83); `Lantern__MetalDark` (0.3, 0.3, 0.4) at (1.2, 0, 3.55); `Glow__LightWarm` (0.2, 0.34, 0.28) at (1.2, 0, 3.55) (shows front and back).
   - `Gift__RoofGreen` (0.6, 0.6, 0.5) at (-0.95, -0.55, 0.25) bevel 0.03; `Ribbon__GoldAccent` (0.62, 0.12, 0.52) and (0.12, 0.62, 0.52) at (-0.95, -0.55, 0.26).
   - Snow: `K.snow_cap((1.2, 1.5, 0.18), (0, 0, 5.05))` (top 5.23); `K.snow_cap((0.6, 0.5, 0.1), (0.35, 0.35, 0.3))`.
   - `K.collider("Body", (2.0, 1.6, 5.3), (0, 0, 2.65))`. Expect 9 MP, 500-1000 tris.
3. **MarketLanternRow** (`K.seed(46)`; four lamp posts, garland with lights, three small firs). Posts at x = -4.2, -1.4, 1.4, 4.2, y 0:
   - Per post: `Foot__StoneGray` (0.6, 0.6, 0.3) at (x, 0, 0.15) bevel 0.04; `K.snow_cap((0.55, 0.55, 0.08), (x, 0, 0.3))`; `Post__MetalDark` cylinder r 0.12, depth 5.4, 6 sides at (x, 0, 3.0); `Ring__GoldAccent` cylinder r 0.18, depth 0.12 at (x, 0, 1.2); `LanternBase__MetalDark` (0.5, 0.5, 0.1) at (x, 0, 5.75); `Glow__LightWarm` (0.36, 0.36, 0.55) at (x, 0, 6.075); `Frame__MetalDark` 4 boxes (0.06, 0.06, 0.55) at (x±0.2, ±0.2, 6.075); `LanternRoof__MetalDark` cone r 0.38→0.05, depth 0.35, 4 sides, rot (0, 0, 45) at (x, 0, 6.525); `Finial__GoldAccent` ball r 0.08 at (x, 0, 6.75) (top 6.83).
   - Garland per post: `Garland__NeedleGreen` ball r 0.26 at (x, 0.1, 4.95); bow `Bow__RoofRed` knot ball r 0.1 at (x, -0.2, 4.85) plus two cones radius_bottom 0.05, radius_top 0.18, depth 0.3 at (x±0.18, -0.2, 4.85), rot (0, ±90, 0), narrow end at the knot (swap radii if the render shows it flipped).
   - Per span (3 spans between neighbours, xa = x_i + 0.12, xb = x_(i+1) - 0.12): 6 `Garland__NeedleGreen` balls r 0.2 at t = (k+0.5)/6, x = lerp(xa, xb, t), y 0.1, z = 4.95 - 0.7·4t(1-t); `K.string_lights((xa, -0.1, 4.85), (xb, -0.1, 4.85), 5, sag=0.7, radius=0.12)`.
   - `K.fir(1.8, 0.5, (x, 0.35, 0.15), tiers=3)` at x = -2.8, 0, 2.8; `K.snow_cap((9.4, 1.0, 0.15), (0, 0.2, 0))` as a drift strip.
   - `K.collider("Body", (9.4, 1.4, 6.8), (0, 0.1, 3.4))`. Expect 8 MP, 2000-2700 tris.
4. Per model: build, render, checklist; over budget → drop hidden-face bevels, then (LanternRow) garland 6 → 5 per span, then fir tiers 3 → 2. Then `art.luau build` (upload only with the PC-2 key, else BLOCKED by PC-2), copy previews, `rojo build release.project.json -o release.rbxlx`, `art.luau verify release.rbxlx`, `lune run tools/check.luau`.
5. MODEL_INTEGRATION section "Decor art (CM2-DECO2b)" in the 2a format (paths, tier, envelopes, tris, asset ids, collider and bounds read back, contract); `Glow` parts (mailbox lantern, row lanterns) and the row's `Lights` bulbs are the only Neon. PROGRESS: tris/MP, rounds, fixes, bounds. Stage own files by path only.

## Acceptance
- `CM2_KIT_OK` within budget; bounds inside the envelope; `Collider_Body` present; checklist 1-7 PASS in self-review; skate picture readable as two skates in `_front.png`.
- `art.luau verify` 0 pending 0 failed (or upload BLOCKED by PC-2, reported); check PASS, test count unchanged.
- Studio look check on a lot: in DECO3's playtest. The reviewer adds one line for `Decor/MarketSkateSign`, `MarketSantaMailbox`, `MarketLanternRow` to "Studio-Test ausstehend".

## Out of scope
`src/`, placement, shop switch, sound, batch c.
