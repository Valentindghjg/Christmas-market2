# CM2-DECORECON-m3 — Premium decor models, scenes (Lantern Boardwalk, Giant Snow Globe, Photo Corner)

Implementer `modeler`; stop on gaps. **Everything not stated here is in `CM2-DECORECON-m.md`** (tier A, skill checks, contract, asset.json, pipeline steps 1-7, acceptance, no upload, no Studio). Runs after m2. After its review the planner files the parent's PC entry draft.

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: all **A**.

## Geometry
Notation as the parent. `star(part, key, r_out, r_in, depth, loc)` as DECO2c (lies in XZ, faces -Y). Arch segments as DECO2c step 1: θ = 11.25° + 22.5°·i (i 0..7), loc (R cos θ, y, z0 + R sin θ), rot (0, 90 - θ, 0).

### 1. DecorLanternBoardwalk (seed 76; raised plank boardwalk with a back railing, three tall posts with hanging lanterns, garland, potted firs)
Keys (9): WoodWarm, WoodWarmShade, MetalDark, LightWarm, GoldAccent, NeedleGreen, RoofRed, SnowWhite, BarkBrown. Must not read as the cash `MarketLanternRow` (deck, railing, hanging lanterns, pots).
- Deck: `Beam__WoodWarmShade` beams box (9.8,0.3,0.3)@(0,±1.0,0.2); feet box (0.4,0.4,0.35)@(x,±1.0,0.175) for x -4.6, 0, 4.6; `K.planks("Deck","WoodWarm",16,(0.58,2.6,0.25),(-4.5,0,0.45),(0.6,0,0),jitter=0.03)`; `K.snow_cap((9.8,0.5,0.1),(0,-1.2,0.575))`.
- Railing (y 1.15): `Beam__WoodWarmShade` posts box (0.25,0.25,1.6)@(±2.3,1.15,1.37); `Deck__WoodWarm` top rail box (9.6,0.3,0.18)@(0,1.15,2.1) b0.04, lower rail box (9.6,0.2,0.14)@(0,1.15,1.35) b0.03; `K.snow_cap((9.6,0.35,0.08),(0,1.15,2.19))`. Small lanterns on the ±2.3 posts: `Glow__LightWarm` box (0.22,0.22,0.3)@(±2.3,1.15,2.42), `Post__MetalDark` cap cone 0.2→0.03 d0.15 n4 r(0,0,45)@(±2.3,1.15,2.645).
- Tall posts at x -4.6, 0, 4.6: `Post__MetalDark` cyl r0.13 d5.6 n6@(x,1.15,3.37); arm box (0.08,0.9,0.08)@(x,0.75,5.9); hook box (0.06,0.06,0.3)@(x,0.35,5.75); lantern base box (0.55,0.55,0.08)@(x,0.35,4.71), frame posts box (0.06,0.06,0.6)@(x±0.24,0.35±0.24,5.05), roof cone 0.35→0.05 d0.3 n4 r(0,0,45)@(x,0.35,5.5); `Glow__LightWarm` box (0.42,0.42,0.6)@(x,0.35,5.05); finial `Trim__GoldAccent` ball r0.15@(x,1.15,6.32).
- Garland per span (spans between x -4.6, -2.3, 0, 2.3, 4.6; xa = left + 0.15, xb = right - 0.15): 5 `Garland__NeedleGreen` balls r0.2 at t = (k+0.5)/5, x = lerp(xa, xb, t), y 1.0, z = 2.15 - 0.5·4t(1-t); `K.string_lights((xa,0.95,2.0),(xb,0.95,2.0), 5, sag=0.5, radius=0.12)`. Bows `Bow__RoofRed` on the 5 rail post x: knot ball r0.12@(x,0.95,2.1) plus cones 0.05→0.18 d0.3 r(0,±90,0)@(x±0.18,0.95,2.1).
- Potted firs at x ±4.3: `Bow__RoofRed` pot cone 0.45→0.55 d0.6 n8@(±4.3,-0.6,0.875); `K.fir(2.2, 0.6, (±4.3,-0.6,1.175), tiers=3)`.
- `K.collider("Body",(9.8,2.8,6.4),(0,0,3.2))`. Expect 9 MP, 2200-3000 tris. Reductions: garland 5 → 4 per span, planks 16 → 12 (size x 0.78, step 0.8).

### 2. DecorSnowGlobe (seed 77; giant snow globe with a village scene on a gilded pedestal)
Keys (9): WoodWarmShade, WoodWarm, GoldAccent, LightWarm, GlassBlue, SnowWhite, RoofRed, NeedleGreen, BarkBrown.
- Pedestal: `Base__WoodWarmShade` cyl r2.3 d0.5 n10@(0,0,0.25) b0.05; `Trim__GoldAccent` band cyl r2.32 d0.12 n10@(0,0,0.3); `Snow__SnowWhite` cyl r2.25 d0.1 n10@(0,0,0.55); `Base__WoodWarmShade` cone 2.0→1.7 d1.2 n10@(0,0,1.1); `Trim__GoldAccent` cyl r1.75 d0.15 n10@(0,0,1.7); 10 `Lights__LightWarm` balls r0.12 at r 1.9, φ = 18° + 36°·k, z 1.1. Bow `Roof__RoofRed` at the front: knot ball r0.15@(0,-1.95,1.1) plus cones 0.05→0.2 d0.35 r(0,±90,0)@(±0.2,-1.95,1.1).
- Globe centre C = (0,0,3.9), R 2.3 (bottom 1.6, top 6.2). Back shell (written in build.py with bmesh, as the `star` helper does): `bmesh.ops.create_uvsphere(u_segments=12, v_segments=8, radius=2.3)`, `bmesh.ops.bisect_plane(plane_co=(0,0,0), plane_no=(0,1,0), clear_inner=True)` (keeps y ≥ 0), `bmesh.ops.solidify(thickness=0.1)`; then `K._mesh_object` and `K._finish_shape(obj, "Glass", "GlassBlue", C, (0,0,0), 0)`. If normals face inward in the render, recalculate them outside (deviation).
- Front ribs `Glass__GlassBlue`, box (0.12,0.12,0.92): meridians for φ = 225°, 270°, 315°, segments θ = -78.75° + 22.5°·i (i 0..7) at C + R(cos θ cos φ, cos θ sin φ, sin θ), rot rd(-sin θ cos φ, -sin θ sin φ, cos θ); equator half ring 8 segments box (0.92,0.12,0.12) at φ = 191.25° + 22.5°·i, loc C + R(cos φ, sin φ, 0), rot (0,0,φ + 90).
- Scene: `Snow__SnowWhite` floor cyl r1.6 d0.2 n10@(0,0,2.3) (top 2.4); house `House__WoodWarm` box (1.0,0.8,0.8)@(-0.35,0.25,2.8) b0.03 with `Roof__RoofRed` `K.prism(1.2,1.0,0.5,(-0.35,0.25,3.2))` and window `Lights__LightWarm` box (0.3,0.06,0.3)@(-0.35,-0.17,2.8); `K.fir(1.8, 0.5, (0.65,-0.1,2.4), tiers=3)` with `star("Star","GoldAccent",0.25,0.11,0.08,(0.65,-0.1,4.35))`; snowman `Snow__SnowWhite` balls r0.28@(-0.5,-0.8,2.65) and r0.2@(-0.5,-0.8,3.05).
- Crown: `Trim__GoldAccent` cyl r0.5 d0.2 n10@(0,0,6.25); `star("Star","GoldAccent",0.45,0.2,0.12,(0,0,6.85))` (top 7.3).
- `K.collider("Body",(4.6,4.6,7.4),(0,0,3.7))`. Expect 9 MP, 1600-2600 tris. Reductions: shell u 12 → 10, equator ring off.

### 3. DecorPhotoCorner (seed 78; photo spot: green backdrop wall with a red crest and stars, sleigh bench, flanking firs, gifts, lantern posts)
Keys (10): WoodWarm, SnowWhite, RoofGreen, GoldAccent, RoofRed, LightWarm, FabricCream, MetalDark, NeedleGreen, BarkBrown.
- `Deck__WoodWarm` platform box (9.6,5.6,0.3)@(0,0,0.15) b0.04; `K.snow_cap((9.6,0.6,0.1),(0,-2.5,0.3))`.
- Backdrop: `Wall__RoofGreen` box (8.4,0.3,6.0)@(0,2.4,3.3) b0.05 and half disc cyl r2.3 d0.3 n16 r(90,0,0)@(0,2.4,6.3); `Trim__GoldAccent` top trim box (8.8,0.4,0.3)@(0,2.4,6.45), side trims box (0.3,0.4,6.0)@(±4.35,2.4,3.3); crest: 8 arch segments `Crest__RoofRed` box (0.95,0.4,0.35) b0.04, R 2.4, y 2.4, z0 6.3; `Lights__LightWarm` 13 balls r0.13 at R 2.15, θ = 15°·k (k 0..12), y 2.2, z0 6.3; `star("Star","GoldAccent",0.55,0.24,0.18,(0,2.3,9.3))` (top 9.85); wall stars `star("Star","GoldAccent",0.35,0.15,0.08,(x,2.22,z))` at (-3.2,5.2), (-1.6,4.4), (1.8,5.4), (3.3,4.2); `K.snow_cap((2.0,0.5,0.12),(±3.6,2.4,6.6))`.
- Firs `K.fir(6.5, 1.4, (±3.4,0.8,0.3), tiers=4)`.
- Sleigh bench: `Sleigh__RoofRed` body box (3.0,1.4,1.0)@(0,0.9,0.95) b0.08, back box (3.0,0.4,1.6)@(0,1.5,1.9) b0.08; `Cushion__FabricCream` box (2.8,1.0,0.2)@(0,0.8,1.55) b0.05; `Trim__GoldAccent` runners box (0.15,3.0,0.15)@(±1.2,0.6,0.38) and curls cyl r0.35 d0.15 n8 r(0,90,0)@(±1.2,-0.9,0.7); `K.snow_cap((3.0,0.4,0.1),(0,1.5,2.7))`.
- Gifts: `Sleigh__RoofRed` box (0.8,0.8,0.7)@(-2.4,-1.8,0.65), `Wall__RoofGreen` box (0.7,0.7,0.9)@(-1.7,-2.0,0.75), `Cushion__FabricCream` box (0.6,0.6,0.5)@(2.2,-1.9,0.55), all b0.03; `Trim__GoldAccent` ribbons on the first two (two crossed boxes 0.02 larger, 0.14 wide, as the truck's gift).
- Lantern posts at (±4.5,-2.4): `Post__MetalDark` cyl r0.12 d3.2@(±4.5,-2.4,1.9); base box (0.5,0.5,0.08)@(±4.5,-2.4,3.54); `Glow__LightWarm` box (0.4,0.4,0.55)@(±4.5,-2.4,3.855); roof cone 0.35→0.05 d0.3 n4 r(0,0,45)@(±4.5,-2.4,4.28).
- `K.collider("Body",(9.6,5.6,9.6),(0,0,4.8))`. Expect 10 MP, 2600-3600 tris. Reductions: crest lights 13 → 9, fir tiers 4 → 3.

## Acceptance
As the parent, plus: `_front.png` reads as a lit boardwalk, a snow globe with a house and tree inside, a photo backdrop with a sleigh bench.
