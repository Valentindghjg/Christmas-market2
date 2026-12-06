# CM2-SEASON2-b1a — Winter goods, HQ 1 (Firewood Bundle, Wool Scarf, Snow Shovel, Wooden Sled)

Implementer `modeler`; stop on gaps. **Everything not stated here is in `CM2-SEASON2-b1.md`** (tier A, skill checks, contract, `band`/`bow`, asset.json, steps 1-7, acceptance, no upload, no Studio).

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: all **A**.

## First
Append the two ArtPalette keys (parent "Data and config") before building.

## Geometry
"z a..b" = bottom..top. Every model ends with `K.attachment("TreeBase",(0,0,0))`, its collider, then `band`/`bow` unless `CM2_NO_WRAP`.

### 1. FirewoodBundle (seed 90; log stack in a wooden rack, rope ties, ends to the front)
Keys (7): WoodWarmShade, BarkBrown, BarkBrownShade, WoodWarm, LotStraw, SnowWhite, WrapRibbon.
- `Rack__WoodWarmShade` base box (3.9,2.5,0.3)@(0,0,0.15) b0.04; posts box (0.3,0.3,3.5)@(±1.8,±1.05,2.05) b0.03 (z 0.3..3.8); top rails box (3.9,0.3,0.25)@(0,±1.05,3.9) b0.03.
- Logs cyl r0.38 d2.2 n7 r(90,0,0)@(x,0,z): row A `Logs__BarkBrown` z 0.68, x −1.14, −0.38, 0.38, 1.14; row B `LogsB__BarkBrownShade` z 1.34, x −0.76, 0, 0.76; row C `Logs__BarkBrown` z 2.0, x as row A (11 logs).
- `LogEnds__WoodWarm` cyl r0.3 d0.06 n7 r(90,0,0)@(x,−1.11,z) on every log (front ends only).
- `Rope__LotStraw` for y ±0.55: top box (3.2,0.14,0.14)@(0,y,2.42); sides box (0.14,0.14,2.0)@(±1.6,y,1.42).
- Snow: `K.snow_cap((3.0,2.0,0.12),(0,0,2.38))`; `K.snow_cap((3.9,0.3,0.1),(0,±1.05,4.025))`.
- `K.collider("Body",(4.0,2.5,4.0),(0,0,2.0))`. Wrap: `band(0,0,3.1,2.24,1.34)`, `bow(0,−1.18,1.34)`.
- Expect 7 MP, 1150-1300 tris. Reductions: post bevels off, rail snow caps off.

### 2. WoolScarf (seed 91; coat stand, three striped scarves)
Keys (8): WoodWarmShade, WoodWarm, RoofRed, FabricCream, WoolBlue, RoofGreen, SnowWhite, WrapRibbon.
- `Base__WoodWarmShade` cyl r1.1 d0.3 n8 @(0,0,0.15) b0.04; `Snow__SnowWhite` cyl r0.95 d0.08 n8 @(0,0,0.32).
- `Pole__WoodWarm` cyl r0.16 d5.0 n8 @(0,0,2.8) (z 0.3..5.3); finial ball r0.22 detail=2 @(0,0,5.45); bar box (2.8,0.16,0.16)@(0,0,5.0); bar knobs ball r0.1 detail=1 @(±1.45,0,5.0); front hook box (0.14,0.6,0.14)@(0,−0.38,4.4), knob ball r0.1 detail=1 @(0,−0.7,4.4).
- `K.snow_cap((1.6,0.18,0.06),(0,0,5.08))` (between the scarf folds).
- Scarf strips are stacks of 0.5-high segments, top segment first, key alternating main (even k) / stripe (odd k); segment k centre z = top − 0.25 − 0.5k.
  - Red (`Scarf__RoofRed`, stripe FabricCream), over the bar at x −1.15: fold box (0.6,0.36,0.16)@(−1.15,0,5.14) b0.04; front and back strips box (0.6,0.1,0.5) at y ∓0.13, top 5.12, 6 segments each.
  - Blue (`ScarfB__WoolBlue`, stripe FabricCream), at x 1.15: same fold and strips, 5 segments each.
  - Green (`ScarfC__RoofGreen`, stripe FabricCream), over the front hook: fold box (0.8,0.3,0.14)@(0,−0.5,4.54) b0.04; two strips box (0.36,0.1,0.5) at x ±0.2, y −0.5, top 4.47, 4 segments each.
- Fringe (main key) under the red and blue front strips: 3 boxes (0.1,0.08,0.25) at x offsets −0.2, 0, 0.2, centre z = strip bottom − 0.12; under each green strip 2 at ±0.1.
- `K.collider("Body",(2.8,1.6,5.6),(0,0,2.8))`. Wrap: `band(0,0,0.32,0.32,1.6)`, `bow(0,−0.22,1.6)`.
- Expect 8 MP, 1050-1250 tris. Reductions: back strips 6/5 → 3 segments, fringe off.

### 3. SnowShovel (seed 92; slatted crate, two snow shovels blade up)
Keys (7): WoodWarmShade, WoodWarm, CarPaint, WoolBlue, MetalDark, SnowWhite, WrapRibbon.
- `Crate__WoodWarmShade` floor box (2.6,1.8,0.2)@(0,0,0.1); front/back walls box (2.6,0.16,1.4)@(0,±0.82,0.9) b0.03; side walls box (0.16,1.5,1.4)@(±1.22,0,0.9) b0.03; corner posts box (0.24,0.24,1.7)@(±1.24,±0.84,0.85) b0.03.
- `Slats__WoodWarm` box (2.7,0.08,0.3)@(0,±0.92,z) b0.02 for z 0.45 and 1.35.
- `Snow__SnowWhite` box (2.3,1.5,0.2)@(0,0,1.4) b0.08 (fills the crate top); `K.snow_cap((2.6,0.2,0.08),(0,±0.82,1.6))`.
- Left shovel (x −0.6): `Handles__WoodWarm` cyl r0.1 d3.2 n6 @(−0.6,0,1.8) (z 0.2..3.4); `Trim__MetalDark` neck cone 0.12→0.3 d0.5 n6 @(−0.6,0,3.3); `Blade__CarPaint` box (1.1,0.12,1.5)@(−0.6,0,4.15) b0.05; side lips box (0.1,0.35,1.5)@(−0.6±0.5,−0.12,4.15); `Trim__MetalDark` wear strip box (1.12,0.16,0.12)@(−0.6,0,4.94).
- Right shovel (x 0.6), 0.4 lower: handle d2.8 @(0.6,0,1.6); neck @(0.6,0,2.9); `BladeB__WoolBlue` box (1.1,0.12,1.5)@(0.6,0,3.75) b0.05; lips @(0.6±0.5,−0.12,3.75); strip @(0.6,0,4.54).
- `K.collider("Body",(2.8,2.0,5.0),(0,0,2.5))`. Wrap: `band(0,0,2.72,1.92,0.9)`, `bow(0,−1.02,0.9)`.
- Expect 7 MP, 1000-1200 tris. Reductions: wall bevels off, back slats off.

### 4. WoodenSled (seed 93; sled upright on its tail, deck to the front, red runners with curled nose, leaning on a stand)
Keys (6): WoodWarmShade, WoodWarm, RoofRed, LotStraw, SnowWhite, WrapRibbon.
- `Base__WoodWarmShade` box (2.6,2.2,0.3)@(0,0,0.15) b0.04; `K.snow_cap((2.4,2.0,0.1),(0,0,0.3))`.
- `Deck__WoodWarm` slats box (1.7,0.14,0.45)@(0,−0.1,0.9+0.55k) b0.03, k 0..5.
- `Frame__WoodWarmShade` rails box (0.16,0.16,3.4)@(±0.6,0.07,2.3); struts box (0.5,0.14,0.14)@(±0.75,0.14,z) for z 1.0, 2.3, 3.6.
- `Runners__RoofRed` box (0.14,0.2,3.6)@(±0.9,0.2,2.1) b0.03 (z 0.3..3.9). Curl (local helper `curl(x)`): 4 boxes (0.14,0.2,0.36) at (x, −0.25+0.45·cosθ, 3.9+0.45·sinθ), r(θ,0,0), θ = 22.5°, 67.5°, 112.5°, 157.5°.
- `Rope__LotStraw` box (1.66,0.1,0.1)@(0,−0.68,3.95) between the curl tips.
- Stand `Frame__WoodWarmShade` struts box (0.2,0.2,3.25)@(±0.6,0.575,1.85) r(15.3,0,0) (foot (1.0, 0.28) on the base, top on the rails' back).
- `K.collider("Body",(2.4,1.9,4.4),(0,0.2,2.2))`. Wrap: `band(0,0.065,1.94,0.48,2.3)`, `bow(0,−0.235,2.3)`.
- Expect 6 MP, 700-900 tris. Below 600: slats k 0..6 at step 0.47 (7 slats), then stop and report.

## Acceptance
As the parent, plus: `_front.png` reads as a firewood rack, a coat stand with scarves, a crate of shovels, an upright sled.
