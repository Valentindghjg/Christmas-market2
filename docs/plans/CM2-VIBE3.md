# CM2-VIBE3 — Bush, grass tuft and stump art

Pattern: archive plans CM2-10D, CM2-10I.

## Goal
6 greenery models and a placement contract for CM2-VIBE3W (fences and roadsides).

## Source of truth
Backlog CM2-VIBE3; DECISION_LOG 2026-11-28 "vibe pass before the launch"; PRODUCT_SPEC "Vibe pass"; MODEL_INTEGRATION "Asset pipeline", "Map layout (CM2-10)", "Lot and HQ art in the world (CM2-13W)". Reference: qualities only (lush lumpy bushes, tufts, cut stump), never its shapes.

## Implementer tier
Tier: MODEL. Reason: models, palette data and a contract, no game code. Quality **B** for all 6.

## Skill checks
- cm2-modeling: kit, flat-shaded, `K.seed`, bevel 0.03-0.06 wood, snow on upward faces, <= 3 render rounds, no text.
- building: ground pivot at footprint centre, front -Y; colliders unrotated; no loose or floating parts.
- performance: budgets are hard (placed by the hundred); one MeshPart per key; few keys.
- lighting: no lights or Neon. collaboration: original geometry; repo is the truth.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `assets/art/{source,previews,rbxm}/Environment/<Name>` x6 | New | `build.py`, `asset.json`, `.blend`, preview, `.rbxm` |
| `assets/art/source/Environment/greenery_common.py` | New | `lobe()` shared by the 3 bushes |
| `src/shared/ArtPalette.lua` | Change | 3 keys under `-- Greenery (CM2-VIBE3, PROVISIONAL)` at the table end; no value changed |
| `docs/MODEL_INTEGRATION.md` | Change | "Greenery (CM2-VIBE3)" after "Village infrastructure (CM2-10I)" |
| `docs/DECISION_LOG.md` | Change | "CM2-VIBE3 greenery art (engineering)" |

## Data and config
Palette (PROVISIONAL): `BushGreen` {70, 138, 64}, `BushGreenShade` {44, 98, 48}, `GrassDry` {156, 150, 86}; all SmoothPlastic.
Reuse check: `Props/WoodStack` (pile), `RockCluster` are no stump, so `Stump` is built. `GrassTuft` becomes A/B and a third bush size C.
`asset.json`: schemaVersion 1, version 1, tier "B", `requiredAttachments` [], budgets below, `upload` {}. Blender X = W, Y = L, Z = H; W, L maxima, H ±0.2; centred (|min+max| <= 0.3); bbox min z: bushes -0.2, tufts -0.1, stump 0 ±0.05.

| artPath | W x L x H | maxTris / MP | Keys | Seed | Collider (size; loc) |
|---|---|---|---|---|---|
| Environment/BushA | 4.6 x 3.0 x 2.4 | 360 / 3 | BushGreen, BushGreenShade, SnowWhite | 1301 | `COL_Bush` (3.6, 2.2, 1.6); (0,0,0.8) |
| Environment/BushB | 3.2 x 2.2 x 1.8 | 280 / 3 | same | 1302 | `COL_Bush` (2.4, 1.6, 1.2); (0,0,0.6) |
| Environment/BushC | 2.2 x 1.6 x 1.3 | 200 / 3 | same | 1303 | `COL_Bush` (1.6, 1.2, 0.8); (0,0,0.4) |
| Environment/GrassTuftA | 1.6 x 1.6 x 1.5 | 80 / 1 | BushGreen | 1304 | `COL_Base` (0.3, 0.3, 0.1); (0,0,-0.05) |
| Environment/GrassTuftB | 1.8 x 1.8 x 1.1 | 80 / 1 | GrassDry | 1305 | `COL_Base` (0.3, 0.3, 0.1); (0,0,-0.05) |
| Environment/Stump | 3.6 x 2.1 x 1.2 | 260 / 3 | BarkBrown, WoodWarm, SnowWhite | 1306 | `COL_Stump` (1.5, 1.5, 1.0); (-0.8,0.1,0.5), `COL_Log` (1.8, 0.6, 0.6); (0.9,-0.3,0.3) |

The tufts' buried `COL_Base` makes their MeshParts non-colliding (any collider turns MeshPart collision off).

**`greenery_common.lobe(part, radii, loc, jitter=0.1, snow_nz=0.75)`**: `map_common.icosphere1()` (80 faces) scaled by `radii`, centred on `loc`, vertices jittered ±jitter (axis points exact, as `map_common.rock`); faces with normal z > snow_nz → SnowWhite, < -0.15 → BushGreenShade, else BushGreen; emit with `map_common._emit(..., recalc=False)`. Round fix allowed: snow_nz 0.7-0.85.

Lobes (radii; centre):
- **BushA:** (1.5,1.3,1.3); (-0.5,0.1,1.1) · (1.2,1.1,1.1); (1.0,-0.2,0.9) · (1.0,0.9,0.9); (-1.4,-0.5,0.7) · (0.9,0.9,0.8); (0.4,0.7,0.7)
- **BushB:** (1.1,1.0,1.0); (-0.4,0,0.8) · (0.9,0.8,0.8); (0.8,-0.2,0.6) · (0.7,0.7,0.6); (0.1,0.5,0.45)
- **BushC:** (0.8,0.75,0.75); (-0.25,0,0.55) · (0.6,0.55,0.55); (0.5,-0.1,0.4)

Tufts: blades are `K.cone(part, key, 0.12, 0, h, loc, rot=(0, t, a), verts=4)`, base centre at z -0.05, `loc` = base + (h/2)(sin t cos a, sin t sin a, cos t).
- **GrassTuftA:** 9 blades, h 1.0-1.5, tilt t 12-30°, bases on a ring r 0-0.3, azimuth a in 40° steps ±10°; one centre blade t 5°, h 1.5.
- **GrassTuftB:** 11 blades, h 0.7-1.1, t 20-40°, ring r 0.35, a in ~33° steps ±10°, r_bottom 0.14.
**Stump:** BarkBrown 8-sided frustum r 0.8→0.7, 1.0 high at (-0.8, 0.1); 3 root flares (4-vert cones r 0.25, 0.5 long, tilted 60° out, at 0/120/240°); WoodWarm top disc r 0.66, 0.06 thick, bevel 0.03; SnowWhite `K.snow_cap((0.9, 0.7, 0.1), (-0.95, 0.25, 1.06))`. Log: BarkBrown 6-sided cylinder r 0.3, length 1.8 along X at (0.9, -0.3, 0.3); WoodWarm end discs; SnowWhite `K.snow_cap((1.5, 0.35, 0.08), (0.9, -0.3, 0.6))`.
±15 % on design values; over budget drop a flare, then a blade.

**Placement contract** (copy to MODEL_INTEGRATION). Codes: BA/BB/BC, TA/TB, ST. Lot-local frame: u = world x − cx (right = +u: bays, truck), d = distance from lot centre toward the road; front fence line d 27.45, left fence line u -40.45. Model front faces away from the fence (front run: `LotArt.roadYaw`; left run: -u). y 0, scale 1.
1. Front run (per lot, u, d): BA -36.0,29.7 · TA -32.4,29.0 · TB -29.5,29.1 · TA -17.0,29.0 · BB -12.2,29.3 · BB 12.2,29.3 · TB 17.0,29.1 · ST 31.0,29.3 · BA 36.2,29.7 · TA 39.4,29.0
2. Left run (per lot, u, d): BB -42.3,20 · TA -42.0,16.5 · BC -41.95,8 · TB -42.0,-2
3. Not on: the right side and back fence, the gate corridor u -10..10, car-park pads and drives, inside the fence. Slots hug the level-0 fence: nothing moves or hides on expansion.
4. Roadside (main and approach road, both sides): band |z| 21.5..28 (main), 18.5..26 (approach), outside the Cars/Truck keep-outs and drives. Per 40 studs of free band one cluster: a bush (BB, BC alternating) plus TA and TB within 1.5 of its edge; clusters >= 8 apart; one ST per 120 studs. Caps: 16 clusters, 4 stumps.
5. Clearances: footprint edge >= 0.6 from a fence line (posts reach 0.45), >= 1.0 from road, sidewalk and other map pieces; centre >= 1.5 from a forest piece's centre (canopies may overlap); tufts may touch their cluster's bush. Greenery is exempt from the 3-stud Lot keep-out clearance only inside 5 studs of a fence line.
Sums (W/L maxima, maxTris): per lot 14 pieces (2 BA, 3 BB, 1 BC, 7 T, 1 ST) = 2,580 tris, 28 MeshParts; 6 lots 84 / 15,480 / 168; roadside <= 52 pieces / 8,080 / 92. **Greenery <= 136 models, 23,560 triangles, 260 MeshParts** (VIBE3W cap minus VIBE2 cap: 30,000 / 300). String lights: no model; VIBE3W builds them from Parts in `LotArt` (fence art has a LightWarm garland at 4.6; bulbs go on the top rail).

## Steps
0. `lune run tools/art/art.luau doctor`; exit 1 or no PC-2 key: BLOCKED, report.
1. Palette keys; `greenery_common.py`. Order: BushB, BushA, BushC, GrassTuftA, GrassTuftB, Stump. Per model as CM2-10D steps 1-2 (build → `CM2_KIT_OK`, `export`, check `report.json` vs table, `render`, checklist, <= 3 rounds).
2. `rojo build release.project.json -o release.rbxlx`; `art.luau verify release.rbxlx` → **67 integrated, 0 pending, 0 failed**.
3. MODEL_INTEGRATION section (<= 14 lines): paths, measured W x L x H, tris/MP, colliders, the contract and sums verbatim. DECISION_LOG entry: paths, palette keys, seeds, A/B/C naming, stump reuse check, round changes.
4. PROGRESS: one render per model and the self-review (checklist 1-7) against `docs/art/quality-reference/`.

## Tests (headless)
None new. stylua, selene (`src tests tools`), headless count unchanged from the previous run, `tests/tools/art_pipeline.luau` PASS, `rojo build` both project files, `verify` (step 2).

## Playtest (Studio; batch allowed, no world wiring)
1. Edit: the 6 under `ArtAssets/Environment` carry `ArtPath`, `ArtAssetId`, `ArtVersion`, `ArtTier "B"`; tuft MeshParts `CanCollide` false.
2. Smoke + step 21 → "67 blender models, … 0 failed, 0 duplicates"; no `[ART]` warning for the 6.

## Acceptance
- Checks PASS; checklist 1-7 at tier B; table values hold; at 20 studs bushes read round, lush, snow-capped (not rocks); no neon lime.
- Contract section written; no game code beyond the 3 palette keys.

## Out of scope
Placement, string lights, keep-out code (CM2-VIBE3W); tree art (CM2-VIBE5).
