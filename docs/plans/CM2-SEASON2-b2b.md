# CM2-SEASON2-b2b — Winter goods, HQ 4 fireworks (Sparkler Box, Rocket Bundle, Firework Fountain, Grand Firework Battery)

Implementer `modeler`; stop on gaps. **Everything not stated here is in `CM2-SEASON2-b2.md` and, through it, `CM2-SEASON2-b1.md`**. Runs after b2a. One Neon MeshPart `Glow` (`LightWarm`) each, static (b2 delta 1).

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: all **A**.

## Geometry
"z a..b" = bottom..top. Every model ends with `K.attachment("TreeBase",(0,0,0))`, its collider, then `band`/`bow` unless `CM2_NO_WRAP`. "Asterisk(c, L, d, h)" = 3 boxes (L,d,h) at c, r(0,0,0), r(0,60,0), r(0,−60,0) (6-ray star facing −Y).

### 13. SparklerBox (seed 102; open red box on a crate, lid propped up behind, three fanned sparkler bundles, lit tips)
Keys (8): WoodWarmShade, SnowWhite, WoodWarm, RoofRed, GoldAccent, StoneGray, LightWarm, WrapRibbon.
- `Base__WoodWarmShade` box (2.8,2.0,0.3)@(0,0,0.15) b0.04; battens box (2.3,0.08,0.18)@(0,−0.77,z), z 0.8, 1.5. `K.snow_cap((2.6,1.8,0.1),(0,0,0.3))`.
- `Crate__WoodWarm` box (2.2,1.5,1.5)@(0,0,1.15) b0.04 (z 0.4..1.9).
- `Box__RoofRed`: floor box (2.0,1.2,0.1)@(0,0,1.95); walls box (2.0,0.1,0.9)@(0,±0.55,2.35); sides box (0.1,1.0,0.9)@(±0.95,0,2.35) (z 1.9..2.8); lid box (2.0,0.1,1.1)@(0,0.74,3.33) r(−15,0,0) (leans back).
- `Trim__GoldAccent`: diamonds box (0.2,0.04,0.2)@(x,−0.61,2.1) r(0,45,0), x −0.6, 0, 0.6; lid strip box (2.04,0.12,0.16)@(0,0.69,3.34) r(−15,0,0); bundle ties box (0.26,0.26,0.1)@(bx,by,2.5).
- Bundles at (bx,by) A (−0.55,0.1), B (0,−0.1), C (0.55,0.1); each 5 `Spark__StoneGray` boxes (0.07,0.07,L) at (bx+ox, by+oy, 2.0+L/2) r(−60·oy, 60·ox, 0), (ox,oy) ∈ (0,0), (±0.08,0), (0,±0.08); L 2.6 for B, 2.3 for A and C (fanned).
- `Glow__LightWarm` on each bundle's centre tip (bx,by,top): ball r0.12 detail=1 + Asterisk(tip, 0.4, 0.03, 0.03).
- `K.collider("Body",(2.8,2.0,4.6),(0,0,2.3))`. Wrap (around the box): `band(0,0,2.0,1.2,2.45)`, `bow(0,−0.66,2.45)`.
- Expect 8 MP, 800-950 tris. Reductions: battens off, diamonds 3 → 1 (x 0).

### 14. RocketBundle (seed 103; steel bucket heaped with snow, six rockets on sticks fanned out, glowing star sign in the middle)
Keys (8): WoodWarmShade, SnowWhite, StoneGray, RoofRed, WoolBlue, GoldAccent, LightWarm, WrapRibbon.
- `Base__WoodWarmShade` cyl r1.3 d0.3 n8 @(0,0,0.15) b0.04; `Snow__SnowWhite` cyl r1.15 d0.08 n8 @(0,0,0.34).
- `Bucket__StoneGray`: body cone 0.75→0.92 d1.3 n10 @(0,0,1.03) (z 0.38..1.68); hoops cyl r0.82 d0.08 n10 @(0,0,0.7) and r0.89 d0.08 @(0,0,1.25); lip cyl r0.97 d0.1 n10 @(0,0,1.6).
- `Fill__SnowWhite` snow heap cone 0.9→0.6 d0.25 n10 @(0,0,1.8) (top 1.925).
- Rockets k 0..5 at a = 30°+60°k: P0 = (0.5·cos a, 0.5·sin a, 1.9), axis u = (0.139·cos a, 0.139·sin a, 0.990), all parts r(−8·sin a, 8·cos a, 0). Even k: `Stick__WoodWarmShade` box (0.06,0.06,1.7) at P0+0.75u, body P0+2.1u, nose P0+2.8u; odd k: stick (0.06,0.06,1.3) at P0+0.55u, body P0+1.7u, nose P0+2.4u. Body cyl r0.17 d1.0 n8 (`Rocket__RoofRed` even k, `RocketB__WoolBlue` odd k); `Nose__GoldAccent` cone 0.17→0 d0.4 n8.
- Sign: `Stick__WoodWarmShade` box (0.08,0.08,3.25)@(0,0,3.475) (z 1.85..5.1); `Glow__LightWarm` ball r0.12 detail=1 @(0,0,5.3) + Asterisk((0,0,5.3), 0.7, 0.1, 0.14).
- `K.collider("Body",(2.4,2.4,5.2),(0,0,2.6))`. Wrap (on the sign stick under the star): `band(0,0,0.1,0.1,4.6)`, `bow(0,−0.11,4.6)`.
- Expect 8 MP, 800-950 tris. Reductions: hoops 2 → 1 (z 0.7), base bevel off.

### 15. FireworkFountain (seed 104; slatted crate, one tall red and two violet fountain cones with gold rims, a static spark spray on the centre fuse)
Keys (8): WoodWarmShade, SnowWhite, WoodWarm, RoofRed, ConeViolet, GoldAccent, LightWarm, WrapRibbon.
- `Base__WoodWarmShade` box (3.2,2.2,0.3)@(0,0,0.15) b0.04; corner posts box (0.2,0.2,1.5)@(±1.4,±0.75,1.15) b0.03; battens box (2.8,0.06,0.16)@(0,−0.81,z), z 0.75, 1.45. `K.snow_cap((3.0,2.0,0.1),(0,0,0.3))`; `K.snow_cap((2.4,0.4,0.08),(0,0.55,1.8))`.
- `Crate__WoodWarm` box (2.9,1.6,1.4)@(0,0,1.1) b0.04 (z 0.4..1.8).
- Centre cone `Cone__RoofRed` cone 0.55→0.18 d1.8 n8 @(0,−0.1,2.7) (z 1.8..3.6). `Rim__GoldAccent`: disc cyl r0.6 d0.12 n8 @(0,−0.1,1.86); cap cyl r0.22 d0.1 n8 @(0,−0.1,3.65); band cone 0.45→0.42 d0.14 n8 @(0,−0.1,2.4).
- Side cones `ConeB__ConeViolet` cone 0.38→0.12 d1.3 n8 @(±1.0,0.1,2.45) (z 1.8..3.1); `Rim__GoldAccent` discs cyl r0.42 d0.1 n8 @(±1.0,0.1,1.85), caps cyl r0.15 d0.08 n8 @(±1.0,0.1,3.14).
- `Fuse__WoodWarmShade` box (0.05,0.05,0.3)@(0,−0.1,3.85); box (0.05,0.05,0.25)@(±1.0,0.1,3.3).
- `Glow__LightWarm` spray from the centre tip T = (0,−0.1,4.0): ball r0.1 detail=1 at T; 5 rays box (0.05,0.05,1.0) at T + 0.5·(sin φ, 0, cos φ) r(0,φ,0), φ −40°, −20°, 0°, 20°, 40° (top z 5.0).
- `K.collider("Body",(3.0,2.0,4.0),(0,0,2.0))`. Wrap (around crate and posts): `band(0,0,3.0,1.7,1.1)`, `bow(0,−0.91,1.1)`.
- Expect 8 MP, 900-1050 tris. Reductions: post bevels off, back snow cap off.

### 16. FireworkBattery (seed 105; two stacked tube batteries on a pallet, red below, blue on top, gold bands, glowing stars on the front)
Keys (8): WoodWarm, SnowWhite, RoofRed, WoolBlue, GoldAccent, MetalDark, LightWarm, WrapRibbon.
- `Pallet__WoodWarm`: bottom boards box (3.2,0.3,0.12)@(0,y,0.06), y −0.95, 0, 0.95; blocks box (0.36,0.36,0.3)@(x,y,0.27), x −1.4, 0, 1.4 × the same y (9); deck boards box (0.5,2.2,0.1)@(x,0,0.47), x −1.35, −0.81, −0.27, 0.27, 0.81, 1.35 (top 0.52).
- Snow: `K.snow_cap((3.0,0.4,0.08),(0,−0.85,0.52))`; `K.snow_cap((2.0,0.24,0.06),(0,0.78,4.12))` on the top battery's back ledge.
- `Wrap__RoofRed` big battery box (3.0,2.0,2.0)@(0,0,1.52) b0.06 (z 0.52..2.52); `WrapB__WoolBlue` top battery box (2.0,1.2,1.6)@(0,0.3,3.32) b0.06 (z 2.52..4.12).
- `Trim__GoldAccent` bands box (3.04,2.04,0.14)@(0,0,z), z 0.8 and 2.3; box (2.04,1.24,0.12)@(0,0.3,3.7).
- `Tube__MetalDark` mouths cyl r0.24 d0.2 n8 @(x,−0.6,2.56), x −1.2, −0.4, 0.4, 1.2 (front ledge of the big battery); cyl r0.2 d0.2 n8 @(x,y,4.16), x −0.6, 0, 0.6, y −0.05, 0.45; fuse box (0.06,0.3,0.06)@(1.3,−1.13,0.9).
- `Glow__LightWarm` stars: Asterisk((±0.8,−1.01,1.35), 0.7, 0.05, 0.14) and Asterisk((0,−0.31,3.32), 0.6, 0.05, 0.12).
- `K.collider("Body",(3.2,2.2,4.2),(0,0,2.1))`. Wrap (around the big battery): `band(0,0,3.0,2.0,1.95)`, `bow(0,−1.06,1.95)`.
- Expect 8 MP, 950-1100 tris. Reductions: blocks 9 → 6 (y ±0.95 only), top tube row y 0.45 off.

## Acceptance
As the parents, plus: `_front.png` reads as a sparkler box, rockets in a bucket, fountain cones on a crate, a firework battery on a pallet; `Glow` reads as sparks or stars, not as a lamp.

## Owner upload (PC draft for all of b2; filed 2026-12-05 as PC-52 in CLAUDE_BACKLOG, that entry wins)
### PC-52 Acht Winter-Waren-Modelle 9-16 hochladen (CM2-SEASON2-b2)
- Status: offen · Art: zugriff
- Problem: Die Waren 9-16 (Winterjacke bis Feuerwerksbatterie) liegen als Quelle auf `wip/CM2-SEASON2` (`<SHA>`); Uploads machst du (DECISION_LOG 2026-12-03). Ohne sie bleibt der Markt im Winter bei Bäumen (S2). Bis Do 2026-12-17.
- Deine Schritte: 1. PowerShell öffnen. 2. Ausführen:
  `cd "C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market"; git worktree add .claude\worktrees\season2 wip/CM2-SEASON2; cd .claude\worktrees\season2; foreach ($g in "WinterJacket","Toboggan","SkiSet","Snowboard","SparklerBox","RocketBundle","FireworkFountain","FireworkBattery") { lune run tools/art/art.luau build "Goods/$g" }`
  Worktree schon da (z. B. von PC-51): dorthin `cd`, `git pull`, nur die `foreach`-Schleife. 3. Im Chat: „PC-52 hochgeladen“ (bei Fehler die letzte Meldung dazu).
- Prüfen: 8 neue Dateien `assets/art/rbxm/Goods/*.rbxm`; jede dieser `asset.json` hat `upload.modelAssetId` und `"version": 2`.
- Blockiert: CM2-SEASON2-c (`WinterEnabled`).
- Danach: Reviewer committet `.rbxm` und `upload`-Blöcke auf dem Zweig (verify 0 pending, 0 failed), Asset-IDs in MODEL_INTEGRATION, push.
- WIP-Branch: wip/CM2-SEASON2 · Seit: <Datum>, planner

## Amendment 1 (2026-12-05, planner; modeler round on FireworkBattery only)
Ruling on the b2b flags (previews viewed):
- **Gap fixes accepted** as recorded (MODEL_INTEGRATION b2b deviations): rocket stick 3.35 @ z 3.525; rocket `band(0,0,0.06,0.06)` + `bow(0,−0.09)`; fountain `band(0,0,3.0,1.64)` + `bow(0,−0.88)`.
- **(a) Bow:** keep `bow(0,−1.06,1.95)`. FireworkBattery envelope Y widened **2.6 → 2.8** (now 3.4 x 2.8 x 4.8; Y bounds limit ±1.40). The 2.6-stud radius rule is untouched (radius 1.94). In MODEL_INTEGRATION: battery envelope `3.4 x 2.8 x 4.8 (Amendment 1)`; drop the "Open, not fixable" sentence; envelope table in `CM2-SEASON2-b2.md` stays as is (this amendment wins).
- **(b) Tube mouths:** the 3/4 view reads as a car battery (solid black caps). Fix: gold rim + dark hole. Same 8 MP and keys; no new MeshPart.

| Part | Change (cyl axis Z, as the plan) |
|---|---|
| `Trim__GoldAccent` | add rims: cyl r0.24 d0.2 n8 @(x,−0.6,2.6), x −1.2, −0.4, 0.4, 1.2 (z 2.50..2.70); cyl r0.2 d0.2 n8 @(x,y,4.2), x −0.6, 0, 0.6, y −0.05, 0.45 (z 4.10..4.30) |
| `Tube__MetalDark` | replace the 10 mouths with holes: cyl r0.15 d0.04 n8 @(x,−0.6,2.69) (z 2.67..2.71) and cyl r0.12 d0.04 n8 @(x,y,4.29) (z 4.27..4.31), same x/y lists; fuse box unchanged |

- Expect about 1300 tris / 8 MP (+280); height 4.31. Over 1400: top row y 0.45 off (rims and holes, −168). Holes stay 0.01 above the rim tops (no z-fight); rims embed 0.02 in the box tops.
- Re-run b1 steps 3-6 for `Goods/FireworkBattery` only (build, export, three previews); 3/4 view must read as firework tubes (gold rings, dark openings), not terminals. Update the MODEL_INTEGRATION battery line (tris, MP, bounds z ..4.31, `Glow` unchanged) and the PROGRESS b2b line (render round 2, Amendment 1).
