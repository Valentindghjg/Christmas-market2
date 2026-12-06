# CM2-SEASON2-b2 — Winter goods models 9-16

Implementer `modeler`; stop on gaps. **Art lane only**; no `.rbxm`, upload, normalize or **Studio**. Branch `wip/CM2-SEASON2`; never on `main` before Thu 2026-12-10 09:00 CET.

## Goal
Eight original static goods at `Goods/<GoodId>` (design rows 9-16) replacing the HQ 3/4 trees on the same spots in Winter.

## Binding parent
**`CM2-SEASON2-b1.md` binds b2 in full** (source of truth, skill checks, contract incl. `band`/`bow` helpers copied verbatim, footprint rule 2.6, `K.ball` names `detail`, no `K.wheel`, asset.json fields, tier A 1400 tris / 8 MP, floor 600, Files, Steps 1-7, Tests, Playtest, Acceptance), with only the deltas below. b1's finished builds (`assets/art/source/Goods/*/build.py`) are the style reference; b1's gap-fix lessons apply (read-back slits ≥ 0.01 → embed 0.01, record as a deviation).

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: **all eight A** (sold, seen close on every lot).

**Split:** two modeler runs in this order; this file binds both.
| Sub-plan | Models |
|---|---|
| `CM2-SEASON2-b2a.md` | WinterJacket, Toboggan, SkiSet, Snowboard (HQ 3) |
| `CM2-SEASON2-b2b.md` | SparklerBox, RocketBundle, FireworkFountain, FireworkBattery (HQ 4) |

## Deltas to b1
1. **Glow (fireworks only, b2b):** each of goods 13-16 has exactly one Neon MeshPart, part name `Glow`, key `LightWarm` (the palette's only Neon key; DECO precedent "`Glow` is the only Neon part"). Static: no light objects, no particles, no beams, no scripts. Goods 9-12 have no Neon. This replaces b1's "no Neon on goods" for 13-16 only; `Bulb*` stay banned.
2. **ArtPalette: no new key.** All colours come from existing keys (b1's `WoolBlue`, `WrapRibbon` included; `ConeViolet`, `GoldAccent`, `CarPaint`, `LotStraw`, `LightWarm` reused). `src/shared/ArtPalette.lua` is not touched.
3. **asset.json table** (schemaVersion 1, version 1, `upload` {}, `requiredAttachments` [], tier A, maxTriangles 1400, maxMeshParts 8):
| artPath | displayName | X x Y x H | seed | MP |
|---|---|---|---|---|
| Goods/WinterJacket | Winter Jacket | 2.6 x 2.6 x 6.0 | 98 | 8 |
| Goods/Toboggan | Toboggan | 2.6 x 2.6 x 5.4 | 99 | 7 |
| Goods/SkiSet | Ski Set | 3.4 x 2.0 x 6.0 | 100 | 8 |
| Goods/Snowboard | Snowboard | 2.6 x 2.0 x 6.0 | 101 | 7 |
| Goods/SparklerBox | Sparkler Box | 3.0 x 2.2 x 5.0 | 102 | 8 |
| Goods/RocketBundle | Rocket Bundle | 2.8 x 2.8 x 5.8 | 103 | 8 |
| Goods/FireworkFountain | Firework Fountain | 3.4 x 2.4 x 5.2 | 104 | 8 |
| Goods/FireworkBattery | Grand Firework Battery | 3.4 x 2.6 x 4.8 | 105 | 8 |
4. **Files:** as b1 for the eight new GoodIds (24 source files, 24 previews); no ArtPalette row. `docs/MODEL_INTEGRATION.md`: append to the existing section "## Goods art (CM2-SEASON2-b1)" (no new heading): b2a adds a "b2a" line and a "b2a deviations" line in b1's format; b2b adds "b2b" and "b2b deviations" lines and appends to the **Contract** line: "Exception (CM2-SEASON2-b2b): goods 13-16 carry one static Neon MeshPart `Glow` (key `LightWarm`); no light objects or particles." `docs/PROGRESS.md`: one entry per sub-plan like b1a/b1b.
5. **Step 6 verify:** pending count = 8 (b1) + the b2 goods built so far (b2a: 12, b2b: 16), 0 failed.
6. **Acceptance add-on (b2b):** each firework's export lists exactly one Neon MeshPart `Glow`; no `PointLight`/`SurfaceLight`/`SpotLight`/`ParticleEmitter` anywhere (static model).

## Playtest (Studio, via playtester)
As b1 (none before the upload; one "Studio-Test ausstehend" line per sub-plan after it), plus for b2b: the `Glow` parts read as sparks in day and night light and do not wash out the label.

## Owner upload
PC draft at the end of `CM2-SEASON2-b2b.md`; filed by the planner after b2b is reviewed (SEASON2-a Amendment 1 is already a prerequisite of PC-51 and covers b2 too).

## Out of scope
`src/` (incl. ArtPalette), goods 1-8 (b1), winter decor (m), icons (PC-47), uploads, Studio.
