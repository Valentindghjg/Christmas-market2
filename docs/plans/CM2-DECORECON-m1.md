# CM2-DECORECON-m1 — Premium decor models, vehicles (Farm Truck, Toy Train, Village Express)

Implementer `modeler`; stop on gaps. **Everything not stated here is in `CM2-DECORECON-m.md`** (tier A, skill checks, contract, asset.json, pipeline steps 1-7, acceptance, no upload, no Studio).

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: all **A**.

## Geometry
Notation as the parent. Wheels: `K.wheel(radius, width, loc, key="MetalDark", hub_key="GoldAccent")`, axis X. "±x" mirrors left and right.

### 1. DecorFarmTruck (seed 70; vintage red farm pickup, hood to -Y, a lit fir in the bed)
Keys (9): CarPaint, MetalDark, GoldAccent, LightWarm, GlassBlue, WoodWarm, NeedleGreen, SnowWhite, BarkBrown.
- Wheels r1.0 w0.6 at (±2.15, -3.4, 1.0) and (±2.15, 3.4, 1.0). `Frame__MetalDark` box (3.6,10.6,0.4)@(0,0,1.1) b0.03.
- Hood `Paint__CarPaint` box (3.8,3.2,1.6)@(0,-3.7,2.3) b0.1; front fenders box (0.9,2.4,0.5)@(±2.0,-3.4,2.3) b0.08; rear fenders box (0.6,2.4,0.5)@(±2.25,3.4,2.3) b0.08.
- Cab `Paint__CarPaint` box (4.2,2.7,2.8)@(0,-0.75,2.9) b0.1; roof box (4.4,2.9,0.25)@(0,-0.75,4.42) b0.06. `Glass__GlassBlue` windshield box (3.4,0.1,0.95)@(0,-2.13,3.75), side windows box (0.1,1.8,0.9)@(±2.12,-0.75,3.75). `Trim__MetalDark` running boards box (0.5,2.8,0.15)@(±2.35,-0.75,1.45).
- Front: `Trim__MetalDark` grille box (2.8,0.16,1.1)@(0,-5.35,2.3); `Lights__LightWarm` headlights cyl r0.32 d0.16 n8 r(90,0,0)@(±1.45,-5.4,2.6); `Trim__GoldAccent` bumper box (4.2,0.3,0.3)@(0,-5.45,1.4) b0.05. Wreath on the grille: 8 `Garland__NeedleGreen` balls r0.16 on a circle R 0.45 in XZ around (0,-5.5,2.3); bow `Paint__CarPaint` knot ball r0.12@(0,-5.6,2.7) with two cones 0.05→0.18 d0.3 r(0,±90,0)@(±0.18,-5.6,2.7), narrow end at the knot.
- Bed (y 0.6..5.4): `Bed__WoodWarm` floor box (4.2,4.8,0.3)@(0,3.0,1.6) b0.03; sides box (0.25,4.8,1.2)@(±1.975,3.0,2.35) b0.04; tailgate box (4.2,0.25,1.2)@(0,5.3,2.35) b0.04; `Trim__MetalDark` stakes box (0.2,0.2,1.6)@(±2.0, y,2.55) for y 0.8, 3.0, 5.2.
- Load: `K.fir(3.6, 1.4, (0,3.0,1.75), tiers=4)` (top 5.35); `K.string_lights((±2.0,0.8,3.05),(±2.0,5.2,3.05), 6, sag=0.3, radius=0.12)`; gift `Paint__CarPaint` box (0.8,0.8,0.7)@(-1.2,4.75,2.1) b0.03 with `Trim__GoldAccent` ribbons box (0.82,0.14,0.72) and (0.14,0.82,0.72) at the same centre.
- Snow: `K.snow_cap((4.2,2.7,0.15),(0,-0.75,4.55))`, `K.snow_cap((3.6,2.0,0.12),(0,-4.0,3.1))`.
- `K.collider("Body",(5.4,11.4,5.4),(0,0,2.7))`. Expect 10 MP, 2400-3400 tris. Reductions: string lights 6 → 4 per side, fir tiers 4 → 3.

### 2. DecorToyTrain (seed 71; big wooden toy train on a display board: loco to -Y, gift wagon, fir wagon)
Keys (9): WoodWarm, MetalDark, RoofRed, RoofGreen, GoldAccent, LightWarm, SnowWhite, NeedleGreen, BarkBrown.
- `Base__WoodWarm` box (5.6,11.6,0.4)@(0,0,0.2) b0.05; `K.snow_cap((5.4,11.4,0.1),(0,0,0.4))`; 14 ties `Base__WoodWarm` box (2.6,0.35,0.12)@(0,-5.2+0.8k,0.56); `Trim__MetalDark` rails box (0.12,11.2,0.14)@(±1.0,0,0.69). All wheels r0.45 w0.25 at (±1.0, y, 1.21).
- Loco (y -5.6..-1.4): `Trim__MetalDark` chassis box (2.2,4.0,0.4)@(0,-3.4,1.4); `Loco__RoofRed` boiler cyl r0.85 d2.6 n10 r(90,0,0)@(0,-4.0,2.45); `Trim__MetalDark` smokebox cyl r0.88 d0.3 r(90,0,0)@(0,-5.2,2.45); `Trim__GoldAccent` bands cyl r0.9 d0.12 r(90,0,0)@(0,-4.6,2.45) and (0,-3.4,2.45); chimney `Trim__MetalDark` cone 0.3→0.45 d1.0@(0,-4.6,3.75); dome `Trim__GoldAccent` ball r0.35@(0,-3.6,3.3); `Lights__LightWarm` headlamp cyl r0.22 d0.12 r(90,0,0)@(0,-5.37,3.0); `Trim__GoldAccent` cowcatcher box (1.8,0.4,0.4)@(0,-5.5,1.15) r(30,0,0); cab `Loco__RoofRed` box (2.2,1.4,1.9)@(0,-2.1,2.55) b0.06; cab roof `Wagon__RoofGreen` box (2.5,1.7,0.2)@(0,-2.1,3.6) b0.04; glowing windows `Lights__LightWarm` box (0.08,0.6,0.6)@(±1.11,-2.1,2.9). Wheels y -4.6, -3.4, -2.2.
- Gift wagon (centre y 0.5): `Trim__MetalDark` floor box (2.2,3.0,0.3)@(0,0.5,1.35); `Wagon__RoofGreen` body box (2.3,2.9,0.9)@(0,0.5,1.95) b0.05; `Trim__GoldAccent` rim box (2.4,3.0,0.12)@(0,0.5,2.42); gifts `Loco__RoofRed` box (0.8,0.8,0.7)@(-0.45,0.0,2.6) b0.03 and `Trim__GoldAccent` box (0.7,0.7,0.6)@(0.45,0.9,2.55) b0.03. Wheels y -0.3, 1.3.
- Fir wagon (centre y 3.9): same floor, body, rim at y 3.9; `K.fir(1.9, 0.8, (0,3.9,2.4), tiers=3)`. Wheels y 3.1, 4.7.
- Couplers `Trim__MetalDark` box (0.3,0.5,0.2)@(0,-1.2,1.45) and (0,2.2,1.45). Lights: `K.string_lights((±1.25,-0.9,2.5),(±1.25,1.9,2.5), 4, sag=0.2, radius=0.1)` and the same for y 2.5..5.3.
- Corner firs `K.fir(1.6, 0.5, (-2.25,4.8,0.5), tiers=3)` and `(2.25,-4.8,0.5)`.
- `K.collider("Body",(5.6,11.6,4.4),(0,0,2.2))`. Expect 9 MP, 2400-3400 tris. Reductions: ties 14 → 10, corner firs tiers 3 → 2.

### 3. DecorVillageExpress (seed 72; green steam loco to -Y, tender with logs, red coach, on a short track)
Keys (9): StoneGray, WoodWarmShade, MetalDark, TruckGreen, CarPaint, GoldAccent, LightWarm, NeedleGreen, SnowWhite.
- Track: `Ballast__StoneGray` box (5.0,17.6,0.3)@(0,0,0.15) b0.04; 22 ties `Ties__WoodWarmShade` box (4.8,0.45,0.2)@(0,-8.4+0.8k,0.4); `Frame__MetalDark` rails box (0.18,17.6,0.2)@(±1.9,0,0.6); `K.snow_cap((0.6,17.4,0.12),(±2.65,0,0.3))`.
- Loco: chassis `Frame__MetalDark` box (3.4,6.8,0.5)@(0,-5.4,2.45); drivers r1.0 w0.35 at (±1.9, y, 1.7) for y -7.6, -5.6, -3.6; boiler `Paint__TruckGreen` cyl r1.35 d4.8 n10 r(90,0,0)@(0,-6.0,4.05); smokebox `Frame__MetalDark` cyl r1.4 d0.6 r(90,0,0)@(0,-8.4,4.05); `Trim__GoldAccent` bands cyl r1.42 d0.15 r(90,0,0) at y -7.2, -6.0, -4.8; chimney `Frame__MetalDark` cone 0.45→0.65 d1.3@(0,-7.6,6.0) with rim `Trim__GoldAccent` cyl r0.7 d0.15@(0,-7.6,6.7); steam dome `Trim__GoldAccent` ball r0.55@(0,-5.6,5.45); headlamp `Lights__LightWarm` cyl r0.35 d0.2 r(90,0,0)@(0,-8.78,5.1); buffer beam `Paint__CarPaint` box (3.6,0.3,0.5)@(0,-8.6,2.45); cowcatcher `Paint__CarPaint` box (3.0,0.6,0.7)@(0,-8.4,1.6) r(35,0,0). Wreath on the smokebox door: 8 `Garland__NeedleGreen` balls r0.18 on R 0.55 in XZ around (0,-8.8,3.7), bow `Paint__CarPaint` knot ball r0.13@(0,-8.85,4.25) plus cones as the truck's.
- Cab: `Paint__TruckGreen` box (3.8,2.2,3.2)@(0,-2.7,4.3) b0.08; roof `Paint__CarPaint` box (4.2,2.6,0.3)@(0,-2.7,6.05) b0.06; windows `Lights__LightWarm` box (0.08,1.0,0.9)@(±1.91,-2.7,4.9).
- Tender: chassis `Frame__MetalDark` box (3.4,3.5,0.4)@(0,0.45,2.4); body `Paint__TruckGreen` box (3.8,3.4,1.8)@(0,0.45,3.5) b0.06; rim `Trim__GoldAccent` box (3.9,3.5,0.12)@(0,0.45,4.42); logs `Ties__WoodWarmShade` cyl r0.35 d3.0 n6 r(90,0,0)@(x,0.45,4.6) for x -0.8, 0, 0.8; wheels r0.8 w0.35 at (±1.9, y, 1.5) for y -0.5, 1.4.
- Coach: chassis box (3.4,6.0,0.4)@(0,5.7,2.4); body `Paint__CarPaint` box (4.0,6.0,2.8)@(0,5.7,4.0) b0.08; belt `Trim__GoldAccent` box (4.06,6.0,0.12)@(0,5.7,3.6); windows `Lights__LightWarm` box (0.08,0.9,0.9)@(±2.01,4.05+1.1k,4.4), k 0..3; roof `Paint__TruckGreen` box (4.3,6.4,0.35)@(0,5.7,5.6) b0.12; end railing `Trim__GoldAccent` box (3.6,0.1,0.8)@(0,8.85,3.0); wheels r0.8 w0.35 for y 3.6, 7.8; `K.string_lights((±2.1,2.9,5.3),(±2.1,8.5,5.3), 7, sag=0.35, radius=0.12)`.
- Snow: `K.snow_cap((1.4,4.0,0.12),(0,-6.0,5.4))`, `K.snow_cap((3.8,2.2,0.15),(0,-2.7,6.2))`, `K.snow_cap((4.0,6.0,0.2),(0,5.7,5.775))`, `K.snow_cap((3.4,3.2,0.12),(0,0.45,4.95))` on the logs.
- `K.collider("Body",(5.0,17.6,6.8),(0,0,3.4))`. Expect 9 MP, 2800-3800 tris. Reductions: ties 22 → 16, coach lights 7 → 5.

## Acceptance
As the parent, plus: `_front.png` reads as a red pickup with a tree, a toy loco with two wagons, a steam loco with coach.
