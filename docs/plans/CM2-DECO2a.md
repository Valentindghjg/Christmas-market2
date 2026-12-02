# CM2-DECO2a — Decor models batch a (Gift Pile, Snowy Bench, Firewood Stack)

Implementer `modeler`; all decided, stop and report on gaps. **Art lane only:** `assets/art/**`, `docs/MODEL_INTEGRATION.md`, `docs/PROGRESS.md`; no `src/`, no wiring (shop stays off until DECO3). **No Studio** (shared; code lane tests NET1).

## Goal
Three original models at `Decor/<id>` that DECO1's shop picture and DECO3's placement use as they are.

## Source of truth
DECISION_LOG 2026-11-30 decor list; `CM2-DECO1.md` R4 (art path, envelope binding; DECO3 dependency relaxed); backlog DECO2a Accept (`docs/BACKLOG_LATER.md`); MODEL_INTEGRATION "Asset pipeline"; quality-reference README.

## Implementer tier
Tier: MODEL. Reason: three Blender models, no code. Quality: all **A** (bought by the player, stand on the own lot every session, shown up close in the shop picture; must look richer than the free map `Props/Bench` and `Props/WoodStack`), with lowered budgets below.

## Skill checks
- cm2-modeling: pattern `tools/art/kit/examples/market_stall.py`, do not open `cm2_kit.py`; flat shading, 6-10 sides, bevel 0.03-0.06 wood / 0.08 snow; key plus `…Shade`; no textures, text, logos; ≤ 3 render rounds per model.
- roblox-building: no gaps, floating parts or z-fighting (touching or ≤ 0.1 embedded is fine); 5-stud player scale; read back pivot, bounds, collider.
- roblox-lighting: no light objects in the models; `LightWarm` (Neon) is the only glow.
- Original only; provenance "original, cm2 kit" in PROGRESS. No palette change.

## Contract (all three)
Origin = footprint centre on the ground; front -Y (Roblox -Z). Whole model (incl. snow, bows) inside the envelope: Blender x ±sizeX/2, y ±sizeZ/2, z 0..height. One collider `Body`, no attachments. `sys.path[:0] = ["tools/art/kit"]`.

## Files
| File | New | Purpose |
|---|---|---|
| `assets/art/source/Decor/<id>/{build.py,model.blend,asset.json}` | New | sources (blend Compress) |
| `assets/art/rbxm/Decor/<id>.rbxm` | New | `art.luau build` |
| `assets/art/previews/Decor/<id>.png`, `<id>_front.png` | New | preview copies |
| `docs/MODEL_INTEGRATION.md` | Change | section "Decor art (CM2-DECO2a)" |
| `docs/PROGRESS.md` | Change | evidence |

## asset.json (schema 1, version 1, `upload` {}, `requiredAttachments` [])
| artPath | displayName | tier | maxTriangles | maxMeshParts | envelope X x Z x H |
|---|---|---|---|---|---|
| Decor/MarketGiftPile | Gift Pile | A | 1800 | 9 | 4 x 4 x 3 |
| Decor/MarketSnowyBench | Snowy Bench | A | 1600 | 8 | 6 x 3 x 4 |
| Decor/MarketFirewoodStack | Firewood Stack | A | 2000 | 9 | 5 x 3 x 4 |

## Steps
1. **MarketGiftPile** (`K.seed(41)`). Helper in build.py `present(key, rkey, size, base, yaw, bow)`: `Box__<key>` (sx, sy, 0.82h) bevel 0.03; `Lid__<key>Shade` (sx+0.1, sy+0.1, 0.18h) on top; two `Ribbon__<rkey>` bands 0.2 wide crossing at the centre, 0.02 proud of body and lid, over top and sides; `bow` → two `Bow__<rkey>` cones r 0.2→0.05, depth 0.4, rot (0, ±55, yaw) from the lid-top centre, plus knot ball r 0.1 detail 0. All rot (0, 0, yaw).

   | # | centre x, y | base z | sx x sy x h | yaw | key / rkey | bow |
   |---|---|---|---|---|---|---|
   | 1 | -0.75, 0.45 | 0 | 1.8 x 1.6 x 1.3 | 6 | RoofRed / GoldAccent | no |
   | 2 | 1.1, 0.55 | 0 | 1.4 x 1.4 x 1.0 | -12 | RoofGreen / FabricCream | yes |
   | 3 | 0.55, -1.0 | 0 | 1.1 x 1.1 x 0.8 | 20 | FabricCream / RoofRed | yes |
   | 4 | -1.15, -1.05 | 0 | 1.0 x 0.9 x 0.65 | -25 | RoofGreen / GoldAccent | no |
   | 5 | -0.7, 0.35 | 1.3 | 1.2 x 1.1 x 0.9 | -10 | FabricCream / RoofGreen | yes |

   Hatbox at (-1.5, 1.55): `Box__RoofRed` cylinder r 0.38, depth 0.55, 8 sides; `Lid__RoofRedShade` r 0.42, depth 0.12 on top; `Ribbon__GoldAccent` ring r 0.4, depth 0.1 at z 0.28. Snow: `Snow__SnowWhite` box (0.8, 0.7, 0.08) bevel 0.03 on #4's lid, rot (0, 0, -25); disc r 0.34, depth 0.06 on the hatbox. `K.collider("Body", (3.6, 3.4, 2.2), (0, 0, 1.1))`. Expect 8 MP, 1200-1700 tris; top ≤ 2.7.
2. **MarketSnowyBench** (`K.seed(42)`; rustic, sitter faces -Y; differs from the iron park `Props/Bench`):
   - `Stumps__BarkBrown` 2 cylinders r 0.45, depth 1.1, 8 sides, bevel 0.04 at (±2.1, 0, 0.55).
   - Seat `K.planks("Seat", "WoodWarm", 3, (5.6, 0.42, 0.22), (0, -0.55, 1.21), (0, 0.44, 0), jitter=0.03)`.
   - Back: `BackPosts__WoodWarmShade` boxes (0.3, 0.3, 2.4) at (±2.5, 0.6, 2.3); `K.planks("Back", "WoodWarm", 2, (5.4, 0.2, 0.45), (0, 0.6, 1.85), (0, 0, 0.6), jitter=0.03)`; `TopRail__RoofRed` (5.8, 0.35, 0.35) bevel 0.06 at (0, 0.6, 3.25); `PostCaps__GoldAccent` balls r 0.22 detail 0 at (±2.5, 0.6, 3.6).
   - Snow: `K.snow_cap((5.8, 0.4, 0.12), (0, 0.6, 3.425))`; `K.snow_cap((3.0, 1.2, 0.15), (0.9, -0.11, 1.32))`.
   - Blanket (left end): `Blanket__FabricCream` (1.4, 1.35, 0.12) at (-1.9, -0.1, 1.38) and front fold (1.4, 0.12, 0.7) at (-1.9, -0.82, 1.05); `Stripes__RoofRedShade` (0.18, 1.37, 0.13) and (0.18, 0.13, 0.71) at x -2.3 and -1.5 on both.
   - `K.collider("Body", (6.0, 1.8, 3.8), (0, 0.05, 1.9))`. Expect 8 MP, 900-1400 tris.
3. **MarketFirewoodStack** (`K.seed(43)`; covered log store; differs from the open `Props/WoodStack`):
   - `Sleepers__WoodWarmShade` (4.4, 0.3, 0.2) at y ±0.55, z 0.1. `Posts__WoodWarmShade` `K.post` width 0.3 at (±2.0, -0.75) height 3.0, (±2.0, 0.75) height 3.35; posts end at the roof underside.
   - Roof (front lower): `Roof__RoofRed` (4.8, 2.4, 0.2) at (0, -0.05, 3.3), rot (12, 0, 0), bevel 0.05; `RoofEdge__RoofRedShade` (4.9, 0.2, 0.25) at (0, -1.22, 3.05), rot (12, 0, 0); `Snow__SnowWhite` (4.7, 2.3, 0.18) at (0, -0.05, 3.48), rot (12, 0, 0), bevel 0.08 (top ≤ 3.85).
   - Logs `Logs__BarkBrown` r 0.32, length 1.5 (± 0.08 seeded), 7 sides, axis Y, seeded twist; rows 5/4/5/4 at z 0.52/1.07/1.62/2.17; 5-rows x = -1.28 + 0.64k, 4-rows x = -0.96 + 0.64k. Each log a front `EndGrain__WoodWarm` disc r 0.26, depth 0.04 on its -Y end.
   - Lantern on the front-left post: `Hook__MetalDark` (0.08, 0.35, 0.08) at (-2.0, -0.95, 2.6); `Lantern__MetalDark` frame box 0.3 at (-2.0, -1.1, 2.35); `Glow__LightWarm` box 0.2 inside it.
   - `Drift__SnowWhite` (1.0, 0.7, 0.2) bevel 0.08 at (1.9, -1.1, 0.1). `K.collider("Body", (4.4, 1.6, 3.4), (0, 0, 1.7))`. Expect 8 MP, 1300-1900 tris.
4. Per model: build, export, render, checklist; over budget → drop bevels on hidden faces first, then 6 sides. Then `art.luau build` (upload only with the PC-2 key, else report BLOCKED by PC-2), copy previews, `rojo build release.project.json -o release.rbxlx`, `art.luau verify release.rbxlx`, `lune run tools/check.luau`.
5. MODEL_INTEGRATION section: three paths, tier, envelopes, contract above, `Collider_Body` size read back, front -Z, Blender x = Roblox -x; DECO3 places `ArtRoot` at the cell centre on the ground (Anchored, `LightWarm` stays Neon). PROGRESS: tris/MP, rounds and fixes, bounds read back from each `.rbxm` inside the envelope. Stage own files by path only.

## Acceptance
- `CM2_KIT_OK` within budget; `.rbxm` bounds inside the envelope; `Collider_Body` present; checklist 1-7 PASS in self-review.
- `art.luau verify` 0 pending 0 failed (or upload BLOCKED by PC-2, reported); check PASS, test count unchanged.
- Studio look check placed on a lot: moved to DECO3's Studio playtest (no placement before it; Studio busy). The reviewer adds one line for `Decor/MarketGiftPile`, `MarketSnowyBench`, `MarketFirewoodStack` to "Studio-Test ausstehend".

## Out of scope
`src/`, placement, shop switch, lights, sound, batches b and c.
