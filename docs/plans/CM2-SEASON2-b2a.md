# CM2-SEASON2-b2a — Winter goods, HQ 3 (Winter Jacket, Toboggan, Ski Set, Snowboard)

Implementer `modeler`; stop on gaps. **Everything not stated here is in `CM2-SEASON2-b2.md` and, through it, `CM2-SEASON2-b1.md`** (tier A, skill checks, contract, `band`/`bow`, asset.json, steps 1-7, acceptance, no upload, no Studio). No Neon in these four.

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: all **A**.

## Geometry
"z a..b" = bottom..top. Every model ends with `K.attachment("TreeBase",(0,0,0))`, its collider, then `band`/`bow` unless `CM2_NO_WRAP`. Cylinders are upright unless rotated; `r(90,0,0)` lays one along Y.

### 9. WinterJacket (seed 98; padded jacket with fur trim on a headless dress form)
Keys (8): WoodWarmShade, SnowWhite, MetalDark, RoofRed, FabricCream, FabricCreamShade, GoldAccent, WrapRibbon.
- `Base__WoodWarmShade` cyl r1.2 d0.3 n8 @(0,0,0.15) b0.04; `Snow__SnowWhite` cyl r1.05 d0.08 n8 @(0,0,0.34).
- `Stand__MetalDark` pole cyl r0.1 d2.4 n6 @(0,0,1.5) (z 0.3..2.7).
- `Jacket__RoofRed`: body cyl r0.75 d1.6 n8 @(0,0,3.4) (z 2.6..4.2); chest cone 0.75→0.6 d0.8 n8 @(0,0,4.6) (z 4.2..5.0); shoulders ball r0.34 detail=2 @(±0.74,0,4.85); sleeves cyl r0.22 d1.5 n8 @(±0.86,0,4.1) (z 3.35..4.85, inner edge embedded in the body); folded hood box (0.9,0.35,0.8)@(0,0.45,5.0) b0.12.
- `Trim__FabricCream` (fur): hem cyl r0.8 d0.2 n8 @(0,0,2.7); cuffs cyl r0.24 d0.2 n8 @(±0.86,0,3.45); collar cyl r0.45 d0.25 n8 @(0,0,5.05).
- `Form__FabricCreamShade`: neck cyl r0.2 d0.5 n6 @(0,0,5.3) (z 5.05..5.55); knob ball r0.14 detail=1 @(0,0,5.6). No face.
- `Zip__GoldAccent`: zipper box (0.08,0.06,1.4)@(0,−0.72,3.5); pocket zips box (0.36,0.06,0.06)@(±0.4,−0.64,3.3).
- `K.snow_cap((0.7,0.3,0.06),(0,0.45,5.4))` on the hood.
- `K.collider("Body",(2.2,2.2,5.6),(0,0,2.8))`. Wrap (on the pole): `band(0,0,0.2,0.2,1.5)`, `bow(0,−0.16,1.5)`.
- Expect 8 MP, 800-950 tris. Reductions: knob detail 1 → off, pocket zips off.

### 10. Toboggan (seed 99; flat slatted toboggan upright, nose curling over the front, blue cushion, rope rails, leaning on two struts)
Keys (7): WoodWarmShade, SnowWhite, WoodWarm, RoofRed, LotStraw, WoolBlue, WrapRibbon. Board plane y 0 (front face −0.06, back face 0.06).
- `Base__WoodWarmShade` box (2.4,2.4,0.3)@(0,0,0.15) b0.04; `K.snow_cap((2.2,2.2,0.1),(0,0,0.3))`.
- `Board__WoodWarm` slats box (0.4,0.12,4.12)@(x,0,2.44) b0.03, x −0.6, −0.2, 0.2, 0.6 (z 0.38..4.5). Nose curl: 5 boxes (1.6,0.12,0.42) at (0, −0.5+0.5·cosφ, 4.5+0.5·sinφ) r(φ,0,0), φ = 22.5°, 67.5°, 112.5°, 157.5°, 202.5° (curls up and over to the front, tip at y ≈ −0.96, z ≈ 4.31).
- `Rail__RoofRed` crossbars box (1.8,0.12,0.14)@(0,−0.11,z), z 1.0, 2.2, 3.4.
- `Cushion__WoolBlue` box (1.2,0.2,1.6)@(0,−0.15,1.6) b0.08 (z 0.8..2.4).
- `Rope__LotStraw`: side rails box (0.08,0.08,2.54)@(±0.86,−0.2,2.2); pull loop from the curl tip: box (0.08,0.08,1.0)@(±0.5,−1.0,3.8) and box (1.08,0.08,0.08)@(0,−1.0,3.3).
- `Stand__WoodWarmShade` struts box (0.2,0.2,3.05)@(±0.6,0.53,1.8) r(18.6,0,0) (foot (1.02, 0.35) in the snow, top (0.04, 3.25) on the board's back).
- `K.collider("Body",(2.2,2.2,5.0),(0,0,2.5))`. Wrap: `band(0,0,1.62,0.14,3.0)`, `bow(0,−0.13,3.0)`.
- Expect 7 MP, 650-800 tris. Below 600: curl boxes b0.02, then stop and report.

### 11. SkiSet (seed 100; wooden ski rack, two ski pairs upright with curled tips, a pair of poles between them)
Keys (8): WoodWarmShade, SnowWhite, WoodWarm, CarPaint, WoolBlue, MetalDark, FabricCream, WrapRibbon.
- `Rack__WoodWarmShade` base box (3.2,1.8,0.3)@(0,0,0.15) b0.04; posts box (0.24,0.24,4.2)@(±1.45,0.5,2.4) b0.03 (z 0.3..4.5). `K.snow_cap((3.0,1.6,0.1),(0,0,0.3))`.
- `Bars__WoodWarm` box (3.14,0.2,0.2)@(0,0.5,z) b0.03, z 1.6 and 4.3 (front face y 0.4).
- Ski at x (front face −Y = top surface): ski box (0.32,0.08,4.8)@(x,0.37,2.8) b0.02 (z 0.4..5.2); tip box (0.32,0.08,0.4)@(x,0.27,5.37) r(30,0,0); `Binding__MetalDark` toe box (0.36,0.2,0.5)@(x,0.25,2.2) b0.03, heel box (0.36,0.16,0.25)@(x,0.27,1.5). Pair 1 `Ski__CarPaint` x −1.0, −0.62; pair 2 `SkiB__WoolBlue` x 0.62, 1.0.
- `Strap__FabricCream` per pair box (0.8,0.1,0.14)@(±0.81,0.29,3.6).
- Poles at x ±0.15: `Pole__MetalDark` shaft cyl r0.05 d4.6 n6 @(x,0.37,2.7) (z 0.4..5.0); baskets cyl r0.18 d0.05 n8 @(−0.15,0.37,0.8) and @(0.15,0.37,0.95); `Grip__FabricCream` cyl r0.08 d0.5 n6 @(x,0.37,4.85).
- `K.collider("Body",(3.2,1.8,5.4),(0,0,2.7))`. Wrap (around skis and poles): `band(0,0.37,2.36,0.1,3.0)`, `bow(0,0.26,3.0)`.
- Expect 8 MP, 1000-1150 tris. Reductions: heel pieces off, bar bevels off.

### 12. Snowboard (seed 101; one board upright in a floor holder, rounded ends, gold double chevron, two bindings with red straps)
Keys (7): WoodWarmShade, SnowWhite, MetalDark, ConeViolet, GoldAccent, CarPaint, WrapRibbon. Board plane y 0 (front face −0.07).
- `Base__WoodWarmShade` box (2.4,1.8,0.3)@(0,0,0.15) b0.04; `K.snow_cap((2.2,1.6,0.1),(0,0,0.3))`.
- `Stand__MetalDark`: holder floor box (1.5,0.3,0.08)@(0,0,0.44); lips box (1.5,0.08,0.4)@(0,±0.11,0.6); back post box (0.2,0.2,4.0)@(0,0.16,2.4) (z 0.4..4.4).
- `Board__ConeViolet` box (1.3,0.14,3.64)@(0,0,2.98) b0.03; ends cyl r0.68 d0.14 n10 r(90,0,0)@(0,0,1.16) and @(0,0,4.8) (board z 0.48..5.48).
- `Graphic__GoldAccent` chevrons: box (0.7,0.04,0.16)@(s·0.28,−0.08,z) r(0,s·30,0), s ±1, z 3.05 and 3.55.
- Bindings at z 1.45 and 4.45: `Binding__MetalDark` plate box (0.9,0.12,0.55)@(0,−0.13,z) b0.03, highback box (0.12,0.45,0.55)@(0.42,−0.38,z) b0.03; `Strap__CarPaint` box (0.2,0.2,0.56)@(xs,−0.28,z) b0.05, xs −0.25, 0.12.
- `K.collider("Body",(2.2,1.6,5.4),(0,0,2.7))`. Wrap: `band(0,0,1.36,0.14,2.3)`, `bow(0,−0.13,2.3)`.
- Expect 7 MP, 800-950 tris. Reductions: strap bevels off.

## Acceptance
As the parents, plus: `_front.png` reads as a jacket on a dress form, an upright toboggan with a curled nose, a ski rack with skis and poles, a snowboard with bindings; the toboggan does not read as b1's WoodenSled (no runners, cushion, full-width curl).
