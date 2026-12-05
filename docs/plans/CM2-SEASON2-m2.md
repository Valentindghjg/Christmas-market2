# CM2-SEASON2-m2 — Winter decor models: New Year Clock, Snow Castle

Implementer `modeler`; stop on gaps. **Everything not stated here is in `CM2-SEASON2-m.md`** (tier A, skill checks, contract, asset.json, steps 1-7, acceptance, no upload, no Studio). Runs after m1 (reviewed).

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: both **A** (the castle is the top Winter step, $90k).

## Geometry
Notation as the parent.

### 1. WinterCountdownClock (seed 108; green four-faced street clock on a tall post, hands at five to twelve, gold star on top, gifts and drifts at the foot)
Keys (9): StoneGray, StoneGrayShade, SnowWhite, MetalDark, GoldAccent, RoofGreen, RoofGreenShade, LightWarm, RoofRed.
- Foot: `Base__StoneGray` box (2.4,2.4,0.6)@(0,0,0.3) b0.05; `K.snow_cap((2.3,2.3,0.1),(0,0,0.6))` (top 0.7); step `Step__StoneGrayShade` box (1.6,1.6,0.8)@(0,0,1.08) b0.04 (z 0.68..1.48).
- Post `Post__MetalDark`: cyl r0.3 d6.0@(0,0,4.45) (z 1.45..7.45); flare cone 0.5→0.3 d0.6@(0,0,1.75); capital cone 0.3→0.5 d0.4@(0,0,7.2). Rings `Trim__GoldAccent` cyl r0.36 d0.15 at z 2.1, 4.5, 6.6.
- Bow (front of the post) `Bow__RoofRed`: knot ball r0.12 d1@(0,-0.33,5.6); loops box (0.5,0.1,0.3)@(±0.3,-0.33,5.6) r(0,∓25,0) (outer ends up); tails box (0.1,0.05,0.6)@(±0.15,-0.33,5.25) r(0,∓15,0) (lower ends out).
- Case `Case__RoofGreen` box (2.2,2.2,2.2)@(0,0,8.5) b0.06 (z 7.4..9.6); ledge `Trim__GoldAccent` box (2.4,2.4,0.15)@(0,0,7.43); cornice `Roof__RoofGreenShade` box (2.4,2.4,0.2)@(0,0,9.6).
- Front face set (y −; then the same set three more times, every point rotated about Z by ψ = 90, 180, 270 (x' = x cos ψ − y sin ψ, y' = x sin ψ + y cos ψ) and ψ added as the z rotation):
  - dial `Face__LightWarm` cyl r0.85 d0.08 n10 r(90,0,0)@(0,-1.11,8.5) (front plane y −1.15);
  - bezel `Trim__GoldAccent` cyl r0.95 d0.06 n10 r(90,0,0)@(0,-1.10,8.5);
  - ticks `Hands__MetalDark` box (0.06,0.03,0.16)@(0,-1.16,9.2) and @(0,-1.16,7.8); box (0.16,0.03,0.06)@(±0.7,-1.16,8.5);
  - hour hand `Hands__MetalDark` box (0.12,0.04,0.5)@(0,-1.17,8.75) (to 12); minute hand box (0.08,0.04,0.7)@(-0.175,-1.17,8.803) r(0,-30,0) (to 11, i.e. 11:55 seen from the front);
  - hub `Trim__GoldAccent` cyl r0.08 d0.06 n6 r(90,0,0)@(0,-1.19,8.5).
- Roof `Roof__RoofGreenShade` cone 1.85→0.2 d1.2 n4 r(0,0,45)@(0,0,10.3) (z 9.7..10.9, overhang 0.2); snow `Snow__SnowWhite` cone 1.81→1.23 d0.4 n4 r(0,0,45)@(0,0,10.0).
- Top: spire `Trim__GoldAccent` cyl r0.06 d0.6 n6@(0,0,11.1); `star("Star","GoldAccent",0.45,0.2,0.12,(0,0,11.5))` (top 11.95).
- Ground (outside the foot): gift `Bow__RoofRed` box (0.5,0.5,0.45)@(1.5,-1.45,0.225) b0.03 with ribbons `Trim__GoldAccent` box (0.52,0.1,0.47) and (0.1,0.52,0.47) at the same loc; gift `Case__RoofGreen` box (0.4,0.4,0.35)@(1.55,-1.02,0.175) b0.03 with ribbons (0.42,0.08,0.37), (0.08,0.42,0.37); drifts `Snow__SnowWhite` ball r0.5 d2@(-1.45,1.4,0.15), ball r0.35 d2@(-1.5,0.85,0.1).
- `K.collider("Body",(2.4,2.4,11.2),(0,0,5.6))`. Expect 9 MP, ~1580 tris. Reductions: ticks dropped on the back face (ψ 180), drift balls d2 → d1.

### 2. WinterSnowCastle (seed 109; snow castle: four round towers with ice roofs and red flags, curtain walls with merlons, a central keep with a round tower and gold star, wooden gate in an ice arch, lit windows, a snowman by the gate)
Keys (9): SnowShade, SnowWhite, NeedleLushIce, GlassBlue, GoldAccent, RoofRed, WoodWarm, LightWarm, MetalDark.
- Base `Shade__SnowShade` box (7.6,7.6,0.4)@(0,0,0.2) b0.1 (top 0.4).
- Walls `Wall__SnowWhite` b0.08, z 0.38..3.38: front box (5.2,0.8,3.0)@(0,-2.6,1.88), back @(0,2.6,1.88); sides (0.8,5.2,3.0)@(±2.6,0,1.88). Merlons `Shade__SnowShade` b0.08: front/back (0.5,0.8,0.5)@(x,∓2.6,3.6) for x −1, 0, 1; sides (0.8,0.5,0.5)@(±2.6,y,3.6) for y −1, 0, 1.
- Towers at T = (±2.6,±2.6): `Wall__SnowWhite` cyl r1.1 d4.6 n10@(T,2.68) (z 0.38..4.98); band `Shade__SnowShade` cyl r1.15 d0.25 n10@(T,4.83); roof `Roof__NeedleLushIce` cone 1.3→0.05 d2.0 n10@(T,5.96) (z 4.96..6.96); snow brim `Wall__SnowWhite` cone 1.35→1.15 d0.3 n10@(T,5.16); pole `Trim__GoldAccent` cyl r0.05 d0.9 n6@(T,7.3); flag `Flag__RoofRed` box (0.6,0.04,0.4)@(Tx+0.33,Ty,7.45) (all four fly to +x).
- Keep `Wall__SnowWhite` box (3.2,3.2,5.6)@(0,0.5,3.2) b0.1 (z 0.4..6.0); `K.snow_cap((3.1,3.1,0.1),(0,0.5,6.0))`; merlons `Shade__SnowShade` box (0.5,0.5,0.45) b0.08 at z 6.2 on (±1.35,-0.85), (±1.35,1.85), (0,-0.85), (0,1.85), (±1.35,0.5).
- Keep tower `Wall__SnowWhite` cyl r1.0 d1.6 n10@(0,0.5,6.78) (z 5.98..7.58); roof `Roof__NeedleLushIce` cone 1.25→0.05 d1.5 n10@(0,0.5,8.33) (z 7.58..9.08); spire `Trim__GoldAccent` cyl r0.05 d0.4 n6@(0,0.5,9.2); `star("Star","GoldAccent",0.32,0.14,0.1,(0,0.5,9.55))` (top 9.87).
- Windows `Glow__LightWarm` (arched: box plus a half-hidden cyl r(90,0,0) n8 on top): keep box (0.5,0.12,0.8)@(±0.8,-1.12,4.6) + cyl r0.25 d0.12@(±0.8,-1.12,5.0); keep tower box (0.35,0.12,0.55)@(0,-0.47,6.75) + cyl r0.175 d0.12@(0,-0.47,7.025); front towers box (0.35,0.12,0.55)@(±2.6,-3.66,3.4) + cyl r0.175 d0.12@(±2.6,-3.66,3.675). A window that floats off or sinks into the n10 face in the render: move it along y to 0.01-0.03 embedded (deviation).
- Gate (front wall face y −3.0): door `Door__WoodWarm` box (1.3,0.12,1.8)@(0,-3.08,1.3) and cyl r0.65 d0.12 n10 r(90,0,0)@(0,-3.08,2.2); ice frame `Ice__GlassBlue` pillars box (0.3,0.2,1.9)@(±0.8,-3.05,1.35), arch cyl r0.95 d0.16 n10 r(90,0,0)@(0,-3.02,2.2) (behind the door, rim r 0.65..0.95 shows); icicles `Ice__GlassBlue` cone 0.08→0 d0.35 n4 r(180,0,0)@(x,-3.02,3.2) for x ±1.15, ±1.35.
- Snowman at S = (-1.3,-3.5): body `Wall__SnowWhite` ball r0.45 d2@(S,0.8); head ball r0.3 d2@(S,1.45); eyes `Hat__MetalDark` ball r0.05 d1@(-1.3±0.1,-3.77,1.52); nose `Flag__RoofRed` cone 0.06→0 d0.2 n6 r(90,0,0)@(-1.3,-3.87,1.43) (tip y −3.97); hat `Hat__MetalDark` cyl r0.3 d0.06@(S,1.72) and cyl r0.2 d0.35@(S,1.92).
- `K.collider("Body",(7.4,7.4,9.6),(0,0,4.8))`. Bounds: x, y within ±3.95 (snow brims, snowman), top 9.87. Expect 9 MP, ~2600 tris. Reductions: merlon bevel → 0, snowman balls d2 → d1, tower bands dropped.

## Acceptance
As the parent, plus: `_front.png` reads as a New Year street clock showing five to twelve (dial glow only) and as a snow castle with gate, lit windows and flags; the castle `preview_34.png` looks at least as rich as `MarketChristmasPyramid.png`.
