# CM2-DECO2c — Decor models batch c (String-Light Arch, Carousel Horse, Christmas Pyramid)

Implementer `modeler`; stop on gaps. Art lane as DECO2b; no `src/`, no Studio.

## Goal
Three original models at `Decor/<id>` for DECO1's shop and DECO3's placement.

## Source of truth
DECISION_LOG 2026-11-30; `CM2-DECO1.md` R4 (ids, envelopes); `CM2-DECO2b.md` (contract: origin footprint centre on the ground, front -Y, inside the envelope, one collider `Body`, no attachments; files; pipeline); quality-reference README.

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: all **A** (priciest decor, shown up close).

## Skill checks
- cm2-modeling: as DECO2b (do not open `cm2_kit.py`; flat, 6-10 sides, bevel 0.03-0.06 wood / 0.08 snow; no text; ≤ 3 render rounds).
- roblox-building: no gaps, floating parts or z-fighting; 5-stud player scale; read back pivot, bounds, collider.
- roblox-lighting: no light objects; only glow `LightWarm`; no `Bulb*` keys. Original only; no palette or kit change.

Rotations are Blender degrees (x, y, z); "at r, φ" = (r cos φ, r sin φ), φ from +X toward +Y. Doc section "Decor art (CM2-DECO2c)".

## asset.json (schema 1, version 1, `upload` {}, `requiredAttachments` [])
| artPath | displayName | tier | maxTriangles | maxMeshParts | envelope X x Z x H |
|---|---|---|---|---|---|
| Decor/MarketLightArch | String-Light Arch | A | 2800 | 10 | 10 x 3 x 12 |
| Decor/MarketCarouselHorse | Carousel Horse | A | 2000 | 10 | 4 x 6 x 8 |
| Decor/MarketChristmasPyramid | Christmas Pyramid | A | 3200 | 10 | 6 x 6 x 12 |

## Star helper (in each build.py)
`star(part, key, r_out, r_in, depth, loc)`: 10 points at 90° + 36°·k in XZ (r_out even k, r_in odd), rings at y ±depth/2, centre vertex per face, fans plus side quads; `K._mesh_object` then `K._finish_shape(obj, part, key, loc, (0, 0, 0), 0)` as `Props/BreakCampfire/build.py` lines 44-55.

## Steps
1. **MarketLightArch** (`K.seed(47)`; wooden arch gate, garland, lights). Pillars at x = ±4.3, y 0:
   - `Foot__StoneGray` (1.2, 1.2, 0.5) at (±4.3, 0, 0.25) bevel 0.04; `K.snow_cap((1.1, 1.1, 0.1), (±4.3, 0, 0.5))`; `K.post("Pillar", "WoodWarmShade", 5.9, (±4.3, 0, 0.5), width=0.6)` (top 6.4); `Bands__RoofRed` (0.66, 0.66, 0.25) at z 2.0, 3.8, 5.6 bevel 0.03; `Capital__WoodWarmShade` (0.8, 0.8, 0.3) at (±4.3, 0, 6.4) bevel 0.04.
   - Arch: semicircle centre (0, 0, 6.4), R 4.3. 8 segments `Arch__WoodWarm` (1.75, 0.5, 0.45) bevel 0.04, θ = 11.25° + 22.5°·i: loc (R cos θ, 0, 6.4 + R sin θ), rot (0, 90 - θ, 0). Snow on i = 2..5: `Snow__SnowWhite` (1.6, 0.55, 0.14) bevel 0.06 at radius 4.6, same θ and rot.
   - Garland: 12 `Garland__NeedleGreen` balls r 0.32 at θ = 7.5° + 15°·k, radius 4.3, y -0.25. Lights: 15 `Lights__LightWarm` balls r 0.14 at θ = 11.25°·k (k = 1..15), radius 4.3, y -0.5.
   - Star: `star("Star", "GoldAccent", 0.55, 0.24, 0.16, (0, -0.05, 11.35))` (top 11.9).
   - Bell: `Hook__GoldAccent` (0.06, 0.06, 0.4) at (0, 0, 10.3); `Bell__GoldAccent` cone r 0.4→0.12, depth 0.6 at (0, 0, 9.8); clapper ball r 0.1 at (0, 0, 9.45); `Bow__RoofRed` knot ball r 0.12 at (0, -0.12, 10.15) plus two cones r 0.05→0.18, depth 0.3 at (±0.18, -0.12, 10.15), rot (0, ±90, 0), narrow end at the knot (swap radii if flipped).
   - `K.fir(2.4, 0.7, (±3.3, -0.6, 0), tiers=3)`.
   - `K.collider("Body", (9.6, 1.4, 11.2), (0, 0, 5.6))`. 9 MP, 1900-2500 tris.
2. **MarketCarouselHorse** (`K.seed(48)`; white horse on a gold pole under a round canopy; head to -Y):
   - `Plinth__WoodWarmShade` cylinder r 1.9, depth 0.3, 10 sides at (0, 0, 0.15) bevel 0.04; `Deck__WoodWarm` cylinder r 1.6, depth 0.3, 10 sides at (0, 0, 0.45) bevel 0.04. `Pole__GoldAccent` cylinder r 0.1, depth 6.3 at (0, 0, 3.75); `Collar__RoofRed` cylinders r 0.16, depth 0.15 at z 1.2 and 5.8.
   - Horse (`FabricCream` unless named): `Body` (1.0, 2.2, 1.0) at (0, 0, 3.2) bevel 0.06; `Neck` (0.6, 0.8, 1.2) at (0, -1.15, 3.85) rot (30, 0, 0) bevel 0.05; `Head` (0.5, 1.0, 0.5) at (0, -1.75, 4.45) rot (25, 0, 0) bevel 0.05; `Muzzle__FabricCreamShade` (0.44, 0.35, 0.42) at (0, -2.3, 4.17) rot (25, 0, 0) bevel 0.04; `Ears` cones r 0.1→0.02, depth 0.3, 6 sides at (±0.15, -1.54, 4.95); `Eyes__MetalDark` balls r 0.07 at (±0.25, -1.92, 4.46).
   - Legs `Legs` (0.24, 0.24, 1.2) bevel 0.03: front at (±0.3, -0.8, 2.45) rot (-35, 0, 0), hind at (±0.3, 0.8, 2.45) rot (35, 0, 0); `Hooves__GoldAccent` (0.28, 0.28, 0.18) at (±0.3, -1.16, 1.93) rot (-35, 0, 0) and (±0.3, 1.16, 1.93) rot (35, 0, 0).
   - `Mane__GoldAccent` (0.24, 0.2, 1.3) at (0, -0.81, 4.16) rot (30, 0, 0); `Tail__GoldAccent` cone r 0.22→0.06, depth 1.0, 6 sides at (0, 1.5, 3.2) rot (-125, 0, 0).
   - `Saddle__RoofRed` (1.06, 0.9, 0.18) at (0, 0.05, 3.75) bevel 0.04 and flaps (1.1, 0.7, 0.6) at (0, 0.05, 3.45); `Bridle__RoofRed` (0.54, 0.1, 0.54) at (0, -2.02, 4.32) rot (25, 0, 0); `Studs__GoldAccent` balls r 0.07 at (±0.28, -2.02, 4.32).
   - Canopy: `Rim__GoldAccent` cylinder r 1.95, depth 0.2, 10 sides at (0, 0, 6.8); `Canopy__RoofRed` cone r 1.9→0.15, depth 0.9, 10 sides at (0, 0, 7.25); `Scallops__FabricCream` 10 balls r 0.16 at r 1.8, φ = 18° + 36°·k, z 6.62; `Lights__LightWarm` 10 balls r 0.1 at r 1.5, φ = 18° + 36°·k, z 7.0; `Snow__SnowWhite` cone r 1.3→0.2, depth 0.55, 10 sides at (0, 0, 7.425); `Finial__GoldAccent` ball r 0.14 at (0, 0, 7.8) (top 7.94).
   - `K.collider("Body", (3.8, 4.8, 7.8), (0, -0.2, 3.9))`. 9 MP, 1200-1700 tris.
3. **MarketChristmasPyramid** (`K.seed(49)`; Erzgebirge-style, three tiers, candles, rotor). Octagons: 8 sides, rot (0, 0, 22.5); posts and candles "at r" = 8 at φ = 22.5° + 45°·k:
   - `Base__WoodWarmShade` cylinder r 2.9, depth 0.4 at (0, 0, 0.2) bevel 0.05. Decks `Decks__WoodWarm` depth 0.2, bevel 0.04: r 2.3 at z 3.6, r 1.8 at z 6.4, r 1.3 at z 8.8. `Snow__SnowWhite` cylinder r 1.25, depth 0.1 at (0, 0, 8.95) bevel 0.04. `Shaft__WoodWarmShade` cylinder r 0.12, depth 10.2 at (0, 0, 5.5).
   - `Posts__WoodWarmShade`: (0.16, 0.16, 3.1) at r 2.1, z 1.95; (0.14, 0.14, 2.6) at r 1.6, z 5.0; (0.12, 0.12, 2.2) at r 1.1, z 7.6.
   - Candles at r 2.55: `CandleCups__GoldAccent` cylinder r 0.18, depth 0.1, 6 sides at z 0.45; `Candles__FabricCream` cylinder r 0.12, depth 0.8, 6 sides at z 0.8; `Flames__LightWarm` cone r 0.08→0.01, depth 0.22, 6 sides at z 1.32.
   - `figure(coat, hat, x, y, z)`: `Coats__<coat>` cone r 0.32→0.12, depth 0.8, 8 sides at (x, y, z+0.4); `Heads__FabricCream` ball r 0.17 at (x, y, z+0.95); `Hats__<hat>` cone r 0.17→0.02, depth 0.3, 6 sides at (x, y, z+1.2). Red: coat `RoofRed`, hat `RoofGreen`; green reversed.
   - Tier 1 (floor 0.4): red figure (0, -1.2), green figure (1.04, 0.6), `K.fir(1.6, 0.45, (-1.04, 0.6, 0.4), tiers=3)`; `Gifts__RoofGreen` (0.35, 0.35, 0.3) at (0.55, -1.0, 0.55) and `Gifts__RoofRed` (0.3, 0.3, 0.25) at (-0.55, -1.05, 0.525), bevel 0.02.
   - Tier 2 (floor 3.7): `K.fir(1.4, 0.4, (0, -0.9, 3.7), tiers=3)`; red figure (0.78, 0.45), green figure (-0.78, 0.45).
   - Tier 3 (floor 6.5): red figure (0, -0.6); `K.fir(1.2, 0.3, (0, 0.55, 6.5), tiers=2)`.
   - Rotor: `Hub__GoldAccent` cylinder r 0.25, depth 0.3 at (0, 0, 10.5); 8 `Blades__WoodWarm` (2.3, 0.5, 0.06) at r 1.45, φ = 45°·k, z 10.6, rot (25, 0, φ); `Spire__GoldAccent` cylinder r 0.06, depth 0.6 at (0, 0, 10.95); `star("Star", "GoldAccent", 0.45, 0.2, 0.12, (0, 0, 11.3))` (top 11.75).
   - `K.collider("Body", (5.6, 5.6, 11.6), (0, 0, 5.8))`. 10 MP, 1900-2700 tris.
4. Pipeline as DECO2b step 4; over budget → drop hidden-face bevels, then arch lights 15 → 11, pyramid fir tiers 3 → 2.
5. MODEL_INTEGRATION as 2b; Neon only `LightWarm` (arch and canopy `Lights`, pyramid `Flames`); static (rotor and carousel do not turn). PROGRESS evidence. Stage by path.

## Acceptance
- As DECO2b (in budget and envelope, `Collider_Body`, checklist 1-7 PASS, verify 0/0 or PC-2 BLOCKED, check PASS); `_front.png` reads as horse, three-tier pyramid, starred arch.
- Studio look check in DECO3's playtest; reviewer adds one "Studio-Test ausstehend" line.

## Out of scope
`src/`, placement, shop switch, animation, sound, DECO2d.
