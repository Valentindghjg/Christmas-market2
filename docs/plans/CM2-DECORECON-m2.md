# CM2-DECORECON-m2 — Premium decor models, figures (Workshop Elf, Father Christmas, Snow Maker)

Implementer `modeler`; stop on gaps. **Everything not stated here is in `CM2-DECORECON-m.md`** (tier A, skill checks, contract, asset.json, pipeline steps 1-7, acceptance, no upload, no Studio). Runs after m1.

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: all **A** (figures: README liked-3 level, faceted, expressive proportions).

## Geometry
Notation as the parent. A tilted part whose lean looks reversed in the render: flip the sign of that rotation (deviation, as DECO2c's bow).

### 1. DecorWorkshopElf (seed 73; elf with a hammer beside a workbench with a toy and a lantern)
Keys (10): WoodWarmShade, WoodWarm, RoofRed, RoofGreen, MetalDark, GoldAccent, FabricCream, LightWarm, SnowWhite, NeedleGreen.
- `Base__WoodWarmShade` cyl r1.9 d0.3 n10@(0,0,0.15) b0.04; `Snow__SnowWhite` cyl r1.85 d0.06 n10@(0,0,0.33) (top 0.36; everything below stands on 0.3, embedded).
- Bench: `Bench__WoodWarm` top box (1.6,1.2,0.2)@(-0.9,-0.3,1.9) b0.04; legs box (0.18,0.18,1.5)@(-0.9±0.65,-0.3±0.45,1.05). Toy car `Toy__RoofRed` box (0.6,0.35,0.3)@(-0.9,-0.35,2.15) b0.03 with `Trim__GoldAccent` wheels ball r0.09 d0 at (-0.9±0.2,-0.35±0.18,2.0). Lantern: `Trim__MetalDark` base box (0.32,0.32,0.06)@(-1.45,0.05,2.03), cap cone 0.24→0.03 d0.15 n4 r(0,0,45)@(-1.45,0.05,2.46); `Glow__LightWarm` box (0.25,0.25,0.35)@(-1.45,0.05,2.23).
- Elf (centre x 0.7, y 0.1): boots `Trim__MetalDark` box (0.35,0.55,0.3)@(0.7±0.22,0.0,0.45) b0.05; legs `Toy__RoofRed` cyl r0.16 d1.0@(0.7±0.22,0.1,1.1); tunic `Tunic__RoofGreen` cone 0.75→0.45 d1.4 n8@(0.7,0.1,2.3); belt `Trim__MetalDark` cyl r0.68 d0.15 n8@(0.7,0.1,2.05); buckle `Trim__GoldAccent` box (0.2,0.06,0.16)@(0.7,-0.6,2.05); collar `Skin__FabricCream` cyl r0.5 d0.15@(0.7,0.1,3.05).
- Head `Skin__FabricCream` ball r0.45@(0.7,0.1,3.5); ears cone 0.12→0.02 d0.45 n6 r(0,±70,0)@(0.7±0.47,0.1,3.6); nose ball r0.09@(0.7,-0.36,3.45); eyes `Trim__MetalDark` ball r0.06 d0@(0.7±0.15,-0.38,3.6).
- Hat: brim `Skin__FabricCream` cyl r0.5 d0.18@(0.7,0.1,3.85); `Tunic__RoofGreen` cone 0.48→0.04 d1.4 n8 r(-20,0,0)@(0.7,0.34,4.6); pompom `Skin__FabricCream` ball r0.15@(0.7,0.58,5.25) (top 5.4).
- Arms `Tunic__RoofGreen` cyl r0.15 d1.0 r(0,∓15,0)@(0.7±0.62,0.1,2.45) (hands outward at the bottom); hands `Skin__FabricCream` ball r0.16@(0.7±0.75,0.1,1.95). Hammer in the +x hand: handle `Bench__WoodWarm` box (0.08,0.08,0.7)@(1.45,0.1,1.75), head `Trim__MetalDark` box (0.3,0.14,0.14)@(1.45,0.1,1.43).
- `K.fir(1.6, 0.45, (-1.2,1.2,0.3), tiers=3, trunk_key="WoodWarmShade")`; gift `Toy__RoofRed` box (0.5,0.5,0.45)@(1.2,-1.1,0.525) b0.03 with `Trim__GoldAccent` ribbons box (0.52,0.1,0.47) and (0.1,0.52,0.47).
- `K.collider("Body",(3.8,3.8,5.4),(0,0,2.7))`. Expect 10 MP, 1600-2600 tris. Reductions: hand balls d0, fir tiers 3 → 2.

### 2. DecorFatherChristmas (seed 74; long-robed Father Christmas with a lantern staff and a gift sack, larger than life on a snowy plinth)
Keys (10): StoneGray, SnowWhite, RoofRed, FabricCream, FabricCreamShade, MetalDark, GoldAccent, WoodWarm, LightWarm, RoofGreen.
- `Base__StoneGray` cyl r1.9 d0.5 n10@(0,0,0.25) b0.05; `Snow__SnowWhite` cyl r1.8 d0.12 n10@(0,0,0.56) b0.04 (top 0.62).
- Robe `Robe__RoofRed` cone 1.3→0.7 d4.2 n10@(0,0,2.72); hem `Fur__FabricCream` cyl r1.35 d0.3 n10@(0,0,0.77); front stripe `Fur__FabricCream` box (0.35,0.12,4.2)@(0,-1.02,2.72) r(-8.1,0,0) (top leans to +Y with the robe); belt `Trim__MetalDark` cyl r0.97 d0.25 n10@(0,0,3.2); buckle `Trim__GoldAccent` box (0.35,0.08,0.3)@(0,-0.98,3.2).
- Shoulders `Robe__RoofRed` ball r0.95@(0,0,4.85); collar `Fur__FabricCream` cyl r0.75 d0.25 n10@(0,0,5.55).
- Face `Face__FabricCreamShade` ball r0.55@(0,0,6.15); nose ball r0.12@(0,-0.56,6.2); eyes `Trim__MetalDark` ball r0.06 d0@(±0.2,-0.5,6.35); beard `Snow__SnowWhite` cone 0.1→0.62 d1.1 n8@(0,-0.25,5.65); moustache box (0.6,0.15,0.15)@(0,-0.52,6.05) b0.05; brows box (0.2,0.06,0.06)@(±0.2,-0.52,6.45).
- Hat: brim `Fur__FabricCream` cyl r0.62 d0.22 n10@(0,0,6.55); `Robe__RoofRed` cone 0.62→0.08 d1.6 n10 r(-15,0,0)@(0,0.15,7.2); pompom `Fur__FabricCream` ball r0.2@(0,0.36,8.0) (top 8.2).
- Arms `Robe__RoofRed` cyl r0.28 d1.8@(±1.0,0,4.1); cuffs `Fur__FabricCream` cyl r0.32 d0.2@(±1.0,0,3.2); mittens `Mitt__RoofGreen` ball r0.3 at (1.0,-0.2,2.9) and (-1.0,0,2.9).
- Staff in the +x mitten: `Staff__WoodWarm` cyl r0.09 d6.7 n6@(1.0,-0.35,3.95) (z 0.6..7.3); arm `Trim__MetalDark` box (0.5,0.06,0.06)@(1.22,-0.35,7.25); hook box (0.06,0.06,0.25)@(1.45,-0.35,7.1); lantern base box (0.45,0.45,0.08)@(1.45,-0.35,6.36); roof cone 0.35→0.05 d0.3 n4 r(0,0,45)@(1.45,-0.35,6.95); `Glow__LightWarm` box (0.36,0.36,0.5)@(1.45,-0.35,6.65).
- Sack at the -x side: `Mitt__RoofGreen` ball r0.75@(-1.15,-0.6,1.35); tie `Trim__GoldAccent` cyl r0.25 d0.2@(-1.15,-0.6,2.1); gift `Robe__RoofRed` box (0.4,0.4,0.4)@(-1.1,-0.6,2.35) r(0,0,20) b0.03.
- `K.collider("Body",(3.8,3.8,8.2),(0,0,4.1))`. Expect 10 MP, 1800-2800 tris. Reductions: shoulder ball d0, robe and plinth n10 → n8.

### 3. DecorSnowMaker (seed 75; snow cannon on a red tripod mast, blowing a snow plume to the front)
Keys (9): StoneGray, SnowWhite, RoofRed, MetalDark, FabricCream, GoldAccent, LightWarm, NeedleGreen, BarkBrown.
- `Base__StoneGray` box (3.0,3.0,0.3)@(0,0.3,0.15) b0.04; snow pile `Snow__SnowWhite` balls r1.0@(0,-0.8,0.2), r0.9@(-0.9,-1.0,0.3), r0.7@(0.9,-1.2,0.25).
- Tripod `Mast__RoofRed`, three legs box (0.22,0.22,5.46) b0.03 from feet (0,1.7,0.3), (-1.13,-0.25,0.3), (1.13,-0.25,0.3) to the top (0,0.4,5.6): each at the midpoint, rot rd(top - foot). `Trim__GoldAccent` bands box (0.26,0.26,0.25) on each leg at foot + 0.35·(top - foot), same rot.
- Head: hub `Trim__MetalDark` box (0.8,0.8,0.5)@(0,0.4,5.75); work lamps `Glow__LightWarm` box (0.3,0.2,0.3)@(±0.55,0.0,5.75).
- Barrel axis (0,-0.906,0.423), rot r(65,0,0) for all barrel parts: `Body__FabricCream` cyl r0.75 d2.2 n10@(0,0.1,6.4); back grille `Trim__MetalDark` cyl r0.7 d0.1@(0,1.15,5.91); nozzle ring `Trim__GoldAccent` cyl r0.8 d0.15@(0,-0.92,6.88); `Mast__RoofRed` stripe cyl r0.77 d0.25@(0,0.1,6.4).
- Plume (touching chain): `Snow__SnowWhite` ball r0.35@(0,-1.2,7.0), r0.3@(0.15,-1.6,6.85), r0.25@(-0.1,-1.7,6.55).
- Control box `Mast__RoofRed` box (0.8,0.6,1.0)@(1.2,1.2,0.8) b0.04; button `Glow__LightWarm` box (0.2,0.06,0.2)@(1.2,0.88,1.0); `K.snow_cap((0.8,0.6,0.1),(1.2,1.2,1.3))`.
- `K.fir(2.0, 0.6, (-1.25,1.2,0.3), tiers=3)`.
- `K.collider("Body",(3.6,3.6,7.6),(0,0,3.8))`. Expect 9 MP, 1500-2400 tris. Reductions: snow pile balls d0, fir tiers 3 → 2.

## Acceptance
As the parent, plus: `_front.png` reads as an elf with hammer and bench, a Father Christmas with staff lantern and sack, a snow cannon with a plume.

## Amendment 2 (2026-12-05, binding over the sections above)
Ball rule and estimates: parent Amendment 2. "+" adds a part, "→" changes one, "−" deletes one. EX 0.7, EY 0.1. A tilt that looks reversed in the render: flip its sign (deviation).

**1. DecorWorkshopElf** (10 MP, ~1680):
- detail=2: head, pompom, hands. detail=1: nose, eyes, toy wheels.
- → eyes `Trim__MetalDark` ball r0.07@(EX±0.15,-0.30,3.6) (seated: centre 0.44 from the head centre).
- + cheeks `Toy__RoofRed` ball r0.07@(EX±0.25,-0.27,3.42); + mouth `Trim__MetalDark` box (0.18,0.05,0.05)@(EX,-0.31,3.3).
- + toe tips `Trim__MetalDark` cone 0.13→0.03 d0.3 n6 r(90,0,0)@(EX±0.22,-0.38,0.42); + toe bells `Trim__GoldAccent` ball r0.06@(EX±0.22,-0.53,0.42).
- + tunic hem `Skin__FabricCream` cyl r0.78 d0.12 n8 r(0,0,22.5)@(EX,EY,1.64); + buttons `Trim__GoldAccent` ball r0.06@(EX,-0.45,2.45) and (EX,-0.38,2.75).
- → fir `K.fir(2.2, 0.55, (1.35,1.15,0.3), tiers=4, trunk_key="WoodWarmShade")` (back right: visible beside the elf in the 3/4 view).

**2. DecorFatherChristmas** (10 MP, ~1800):
- detail=2: shoulders, face, pompom, mittens, sack, beard balls. detail=1: nose, eyes.
- → robe cone, hem and belt get r(0,0,18) (a flat face to the front, not an edge). → belt r1.08 d0.28; → buckle box (0.4,0.1,0.34)@(0,-1.06,3.2) (in front of the stripe).
- → front stripe box (0.4,0.08,3.68)@(0,-0.956,2.76) r(-7.74,0,0) (z 0.92..4.6: starts on the hem top, back 0.03 inside the robe face, top runs under the shoulders).
- − beard cone, − moustache box. + beard `Snow__SnowWhite`: side lobes ball r0.36@(±0.3,-0.32,5.85); centre ball r0.4@(0,-0.62,5.45); tip cone 0.05→0.28 d0.45 n8 r(-20,0,0)@(0,-0.95,5.05) (point forward and down).
- + moustache `Snow__SnowWhite` box (0.32,0.18,0.12) b0.03 r(0,s·15,0)@(s·0.16,-0.64,6.0), s = ±1 (outer ends droop; front y -0.73, in front of the lobes).
- → eyes @(±0.2,-0.48,6.35); → brows box (0.22,0.08,0.07)@(±0.2,-0.40,6.45) (seated).
- + boots `Trim__MetalDark` box (0.45,0.6,0.28) b0.05@(±0.35,-1.2,0.76) (toes out of the hem).
- + sack neck `Mitt__RoofGreen` cone 0.22→0.34 d0.3 n8@(-1.15,-0.6,2.3); + gift ribbons `Trim__GoldAccent` box (0.42,0.08,0.42) and (0.08,0.42,0.42) r(0,0,20)@(-1.1,-0.6,2.35).

**3. DecorSnowMaker** (9 MP, ~1820; all z ≥ 0):
- − the 3 snow-pile balls, − the 3 plume balls.
- + `K.snow_cap((2.8,2.8,0.1),(0,0.3,0.3))`; + pile `K.snow_cap((1.8,1.0,0.25),(0,-0.6,0.4))`; + drifts `Snow__SnowWhite` ball detail=2 r0.4@(-0.45,-0.65,0.62), r0.35@(0.5,-0.55,0.6), r0.3@(0.05,-0.9,0.62).
- + foot drifts `Snow__SnowWhite` ball r0.22 detail=2 at each of the 3 feet (x,y,0.45).
- + nozzle `Trim__MetalDark` cone 0.6→0.4 d0.3 n10 rot BARREL@(0,-1.033,6.928) (on the barrel front, tip (0,-1.169,6.992)).
- + plume `Snow__SnowWhite` balls detail=2: r0.28@(0,-1.42,7.08), r0.25@(0.12,-1.68,6.92), r0.2@(-0.1,-1.72,6.62), r0.15@(0.05,-1.75,6.32) (touching chain from the tip, front ≥ -1.93).
- + grille spokes `Trim__GoldAccent` box (1.3,0.08,0.12) and (0.08,1.3,0.12) rot BARREL@(0,1.222,5.876); + lamp housings `Trim__MetalDark` box (0.36,0.1,0.36)@(±0.55,0.12,5.75).
- Fir stays `tiers=4`; + `K.fir(1.4, 0.4, (-1.2,-0.9,0.3), tiers=3)` (front left).
- No named reduction applies to any of the three.

**Checklist targets:** 2 (detail) by the detail=2 heads; 3 (silhouette) by the seated eyes and brows, moustache in front, lobed beard, seated stripe; envelope by the SnowMaker pile. Recopy previews, rerun Step 6, then MODEL_INTEGRATION and PROGRESS (deviations: "Amendment 2").
