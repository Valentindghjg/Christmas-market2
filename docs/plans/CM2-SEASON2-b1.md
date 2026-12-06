# CM2-SEASON2-b1 — Winter goods models 1-8

Implementer `modeler`; stop on gaps. **Art lane only** (files below); no `.rbxm`, upload, normalize or **Studio**. Branch `wip/CM2-SEASON2`; never on `main` before Thu 2026-12-10 09:00 CET.

## Goal
Eight original static goods at `Goods/<GoodId>` (design rows 1-8) replacing the trees on the same spots in Winter.

## Source of truth
Design `CM2-SEASON2.md` S5, S7, goods table; `CM2-SEASON2-a.md` "Contract for b1/b2" plus its **Amendment 1** (WrapOverlay is a MeshPart, hidden by Normalize); WF-ART3D eval (`origin/main` `docs/research/2026-12-05_ART3D_EVAL.md`: kit only, no generated mesh, never Toolbox); DECORECON-m Amendments 1-2 (ball and wheel rules); MODEL_INTEGRATION "Asset pipeline", "Tree art"; quality-reference README.

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: **all eight A** (sold, seen close on every lot, README "if in doubt, higher").

**Split (plan budget):** two modeler runs in this order; this file binds both.
| Sub-plan | Models |
|---|---|
| `CM2-SEASON2-b1a.md` | FirewoodBundle, WoolScarf, SnowShovel, WoodenSled (HQ 1) |
| `CM2-SEASON2-b1b.md` | KnitMittens, SnowBoots, IceSkates, Snowshoes (HQ 2) |

## Skill checks
- cm2-modeling: do not open `cm2_kit.py`; flat shading, 6-10 sides, bevel 0.03-0.06 wood, 0.08-0.12 snow and fabric; no textures, text or logos; ≤ 3 render rounds per model.
- roblox-building: no gaps, floating parts or z-fighting (≤ 0.1 embedded is fine); 5-stud player scale; read back pivot, bounds, collider.
- roblox-lighting: no light objects, no Neon on goods (no `LightWarm`, no `Bulb*`).
- Original only, provenance "original, cm2 kit, <date>"; no Toolbox, no generated or third-party mesh (ART3D gate).
- A value that leaves a gap or the envelope is fixed in the render loop and listed as a deviation; anything else stops the run.

## Contract (all eight)
- Origin = footprint centre on the ground; front -Y (Blender). `sys.path[:0] = ["tools/art/kit"]`; `K.seed(n)` first in `build()`; end with `K.run(build, tier="A")` (merge by key).
- Like the trees: `K.attachment("TreeBase", (0,0,0))`; one collider `K.collider("Body", …)` from the sub-plan; `requiredAttachments` [].
- **Footprint rule (binding, tighter than S5's 6 x 6):** goods use `Placement.FootprintRadius` (Small 2.1, Medium 2.8, Large 3.5) at `GoodsScale` 0.8/1.0/1.25, so every vertex stays within **2.6 studs** horizontally of the origin (2.1/0.8 = 2.625). The sub-plan envelopes (X x Y x H) meet it; height 4-9 (S5).
- `K.ball` always names `detail` (2 = 80 tris for r ≥ 0.15, 1 = 20 tris below). No `K.wheel`.
- Notation: `Part__Key box (sx,sy,sz)@(x,y,z) b<bevel> r(<deg>)`, `cyl r d n`, `cone r1→r2 d n`; "±x" mirrors.
- **WrapOverlay (S7):** every good ends `build()` with the two local helpers below, copied into each build.py, geometry from the sub-plan. Part name `WrapOverlay`, key `WrapRibbon`; no other shape uses that key, so it merges into one MeshPart `WrapOverlay`. Skipped when the env var `CM2_NO_WRAP` is `"1"` (previews only).
```python
def band(cx, cy, w, d, z):  # ribbon ring, 0.35 high, 0.06 thick, outside a w x d rectangle
    for s in (-1, 1):
        K.box("WrapOverlay", "WrapRibbon", (w + 0.12, 0.06, 0.35), (cx, cy + s * (d / 2 + 0.03), z))
        K.box("WrapOverlay", "WrapRibbon", (0.06, d, 0.35), (cx + s * (w / 2 + 0.03), cy, z))
def bow(cx, y, z):  # y = front face of the band
    K.ball("WrapOverlay", "WrapRibbon", 0.16, (cx, y - 0.08, z), detail=2)
    for s in (-1, 1):
        K.cone("WrapOverlay", "WrapRibbon", 0.05, 0.24, 0.4, (cx + s * 0.22, y - 0.08, z), rot=(0, s * 90, 0), verts=6)
        K.box("WrapOverlay", "WrapRibbon", (0.1, 0.04, 0.5), (cx + s * 0.1, y - 0.04, z - 0.35), rot=(0, s * 15, 0))
```
About 190 tris; the overlay stays inside the envelope (bow reaches y − 0.32).

## Data and config
**ArtPalette** (b1a appends, `src/shared/ArtPalette.lua`, block comment `-- Winter goods (CM2-SEASON2-b1, PROVISIONAL)` before the closing `}`): `WoolBlue = { rgb = { 64, 100, 168 }, material = "SmoothPlastic" }`, `WrapRibbon = { rgb = { 210, 40, 90 }, material = "SmoothPlastic" }` (reserved for WrapOverlay).

**asset.json** (schemaVersion 1, version 1, `upload` {}, `requiredAttachments` []; tier A, **maxTriangles 1400, maxMeshParts 8** each; trees: 800-1200 / 7):
| artPath | displayName | X x Y x H | seed | MP |
|---|---|---|---|---|
| Goods/FirewoodBundle | Firewood Bundle | 4.0 x 3.0 x 4.4 | 90 | 7 |
| Goods/WoolScarf | Wool Scarf | 3.6 x 2.6 x 6.0 | 91 | 8 |
| Goods/SnowShovel | Snow Shovel | 3.0 x 2.8 x 5.2 | 92 | 7 |
| Goods/WoodenSled | Wooden Sled | 2.8 x 2.4 x 4.6 | 93 | 6 |
| Goods/KnitMittens | Knitted Mittens | 3.6 x 2.4 x 5.4 | 94 | 8 |
| Goods/SnowBoots | Snow Boots | 3.6 x 2.8 x 4.6 | 95 | 8 |
| Goods/IceSkates | Ice Skates | 3.4 x 2.4 x 5.6 | 96 | 8 |
| Goods/Snowshoes | Snowshoes | 2.6 x 2.0 x 5.2 | 97 | 6 |
**Floor:** each good ≥ 600 tris; below → stop and report (never improvise geometry).

## Files
| File | New/Change |
|---|---|
| `assets/art/source/Goods/<GoodId>/{build.py,model.blend,asset.json}` (8) | New |
| `assets/art/previews/Goods/<GoodId>.png`, `_front.png`, `_wrapped.png` (24) | New |
| `src/shared/ArtPalette.lua` | Change (b1a: two keys) |
| `docs/MODEL_INTEGRATION.md` | Change: section "## Goods art (CM2-SEASON2-b1)" after the last section |
| `docs/PROGRESS.md` | Change: evidence per sub-plan |

## Steps (per model)
1. Write `build.py` and `asset.json`.
2. `CM2_NO_WRAP=1 blender -b --factory-startup --python assets/art/source/Goods/<id>/build.py -- --out assets/art/source/Goods/<id>/model.blend`; `lune run tools/art/art.luau export Goods/<id>`; `render Goods/<id>`. Check `_build/Goods/<id>/preview_34.png` (front: `preview_front.png`) against README 1-7; copy both to `previews/Goods/<id>.png` and `<id>_front.png`.
3. Rebuild **without** `CM2_NO_WRAP` (final `model.blend`) → `CM2_KIT_OK` within 1400/8; export (pivot, bounds inside the envelope, `Collider_Body`, `TreeBase`, MeshPart `WrapOverlay` listed); render; copy `preview_34.png` to `<id>_wrapped.png` (ribbon and bow read as a gift wrap).
4. Over budget → drop hidden-face bevels first, then the sub-plan's named reductions.
5. **Never** run `art.luau build`, `upload` or `normalize`.
6. After the sub-plan's four models: `rojo build release.project.json -o release.rbxlx`, `lune run tools/art/art.luau verify release.rbxlx` (0 failed; new goods pending until the upload), `lune run tools/check.luau`.
7. MODEL_INTEGRATION section (b1a writes the contract line, b1b appends): paths, tier A 1400/8, envelopes, footprint rule 2.6, origin and front (-Z after export), `TreeBase`, `Collider_Body`, `WrapOverlay` (key `WrapRibbon`, ships hidden by Normalize, NetLook shows it), tris, MP, seeds, "asset id: pending PC upload", deviations, provenance. PROGRESS: tris/MP, rounds, fixes. Stage own files by path.

## Tests (headless)
None new; check PASS, count unchanged (Normalize test: SEASON2-a A1).

## Playtest (Studio, via playtester)
None before the upload. After it, SEASON2-a step 109 SEASON_FLIP covers the goods; the reviewer adds one "Studio-Test ausstehend" line per sub-plan: forced Winter, each good on a display spot at Small/Medium/Large, no ribbon until wrapped, ribbon after wrapping, no overlap of neighbours at gap 0.5.

## Acceptance
- Per model: `CM2_KIT_OK` ≥ 600 and ≤ 1400 tris, ≤ 8 MP; export green (bounds in envelope and the 2.6 radius); README 1-7 PASS; three previews; `_front.png` reads as the named good.
- Per sub-plan: verify 0 failed (pending = BLOCKED by the PC entry); check PASS.
- After the upload: verify 0 pending, 0 failed; each `WrapOverlay` has Transparency 1 in its `.rbxm`.

## Owner upload
PC draft at the end of `CM2-SEASON2-b1b.md`; filed by the planner after b1b is reviewed AND SEASON2-a Amendment 1 is committed (the owner's `build` runs Normalize).

## Out of scope
`src/` except ArtPalette, Normalize/NetLook (SEASON2-a A1), goods 9-16 (b2), icons (PC-47), uploads, Studio.
