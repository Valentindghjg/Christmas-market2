# CM2-DECO4a — Models for the 6 Advent decorations

Implementer `modeler`; stop on gaps. Art lane as DECO2b; no `src/`, no Studio.

## Goal
Models at `Decor/<id>` for the six `GameConfig.Advent.DecorItems` ids.

## Source of truth
DECISION_LOG 2026-11-30 "20 decorations" (2), 2026-12-02 (b); `CM2-DECO1.md` R4; `CM2-DECO2b.md` (contract, files, pipeline); names `decorName<id>`. **Envelopes below are new and binding for DECO3.**

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: all **A** (on the own lot, close up).

## Skill checks
- cm2-modeling: as DECO2b (no `cm2_kit.py` reading; flat; bevel 0.03-0.06; ≤ 10 keys = MeshParts; no text; ≤ 3 render rounds).
- roblox-building: no gaps, floating parts, z-fighting (embed ≤ 0.1); read back pivot, bounds, collider.
- roblox-lighting: no light objects; only glow `LightWarm`. Original only (snowman unlike `Props/Snowman`).

Notation: `Part__Key`; box size@loc; cyl r,d (8 sides unless nN); cone r1→r2,d; ball r (d2 = detail 2); r(x,y,z) degrees; b bevel; ± = mirrored pair; (…) = same x, y.

## asset.json (schema 1, version 1, `upload` {}, `requiredAttachments` [])
| artPath | displayName | tier | maxTriangles | maxMeshParts | X x Z x H | `K.seed` |
|---|---|---|---|---|---|---|
| Decor/AdventWreath | Door Wreath | A | 1400 | 10 | 3 x 2 x 5 | 50 |
| Decor/AdventStarLantern | Star Lantern | A | 1600 | 10 | 3 x 3 x 8 | 51 |
| Decor/AdventCandyLamp | Candy Cane Lamp | A | 1400 | 10 | 3 x 2 x 8 | 52 |
| Decor/AdventSnowman | Little Snowman | A | 1600 | 10 | 3 x 3 x 4 | 53 |
| Decor/AdventGingerbreadHut | Gingerbread Hut | A | 2400 | 10 | 5 x 5 x 5 | 54 |
| Decor/AdventReindeerSleigh | Reindeer Sleigh | A | 2400 | 10 | 3 x 10 x 6 | 55 |

## Steps
1. **AdventWreath** (little green door):
   - `Base__StoneGray` box (2.8,1.6,0.3)@(0,0,0.15) b0.04; `K.post("Frame","WoodWarmShade",4.0,(±1.15,0,0.3),width=0.3)`; lintel `Frame__WoodWarmShade` box (2.6,0.4,0.3)@(0,0,4.45) b0.04; `K.snow_cap((2.7,0.5,0.12),(0,0,4.6))`.
   - `Door__RoofGreen` box (2.0,0.25,4.0)@(0,0,2.3) b0.04; `Panels__RoofGreenShade` box (0.7,0.06,1.2)@(±0.45,-0.15,1.1); `Knob__GoldAccent` ball 0.08@(0.75,-0.2,2.1).
   - Wreath centre (0,-0.35,2.95), ring R 0.6 in XZ, φ from +X to +Z: 10 `Wreath__NeedleGreen` balls 0.24 at φ=36°k; `Berries__RoofRed` balls 0.08 at φ=0,90,180, y -0.55; `Lights__LightWarm` balls 0.07 at φ=45+90k, y -0.6.
   - Bow at the bottom: `Bow__RoofRed` knot ball 0.12@(0,-0.6,2.35), cones 0.05→0.18,d0.3@(±0.18,-0.6,2.35) r(0,±90,0) narrow end at the knot; tails box (0.1,0.04,0.45)@(±0.1,-0.6,2.05) r(0,±15,0).
   - `K.collider("Body",(2.8,1.6,4.7),(0,0,2.35))`. 9 MP, 600-1000 tris.
2. **AdventStarLantern**:
   - `Base__StoneGray` cyl 0.45,d0.3@(-1.0,0,0.15) b0.04; `K.snow_cap((0.8,0.8,0.1),(-1.0,0,0.3))`; `K.post("Post","WoodWarmShade",6.6,(-1.0,0,0.3),width=0.3)`; `Cap__GoldAccent` ball 0.2@(-1.0,0,7.05).
   - `Arm__WoodWarmShade` box (1.7,0.2,0.2)@(-0.25,0,6.6) b0.03; brace box (0.7,0.14,0.14)@(-0.65,0,6.25) r(0,-45,0); `Chain__MetalDark` box (0.05,0.05,0.6)@(0.4,0,6.2).
   - Star centre c=(0.4,0,4.9): `Core__GoldAccent` ball 0.35; 14 `Star__LightWarm` cones 0.22→0, d0.7, n4 at c+0.65·d, rot = `Vector((0,0,1)).rotation_difference(d).to_euler()` in degrees, d = ±X, ±Y, ±Z and the 8 normalised (±1,±1,±1).
   - `K.fir(1.6,0.45,(0.6,0.6,0),tiers=3)`; `Gift__RoofRed` box (0.5,0.5,0.4)@(0.5,-0.7,0.2) b0.03; `Ribbon__GoldAccent` boxes (0.52,0.1,0.42) and (0.1,0.52,0.42)@(0.5,-0.7,0.21).
   - `K.collider("Body",(2.8,2.0,7.2),(-0.05,0,3.6))`. 9 MP, 600-1000 tris.
3. **AdventCandyLamp**:
   - `Base__StoneGray` cyl 0.5,d0.3@(-0.6,0,0.15) b0.04; `K.snow_cap((0.9,0.9,0.1),(-0.6,0,0.3))`; `K.snow_cap((1.0,0.8,0.1),(0.6,-0.1,0))`.
   - Pole: 12 cyl 0.16,d0.5@(-0.6,0,0.55+0.5i), i=0..11, `Stripes__RoofRed` i even, `Pole__FabricCream` i odd (top 6.3).
   - Hook, centre (0,0,6.3), R 0.6: 6 cyl 0.16,d0.36 at θ=165-30i: (0.6cosθ,0,6.3+0.6sinθ) r(0,-θ,0), red i even, cream i odd; tip `Stripes__RoofRed` ball 0.16@(0.6,0,6.3); `Snow__SnowWhite` box (0.45,0.34,0.1)@(0,0,7.08) b0.04.
   - Lantern: `Chain__MetalDark` box (0.05,0.05,0.4)@(0.6,0,5.95); `LanternTop__MetalDark` cone 0.32→0.06,d0.3,n4 r(0,0,45)@(0.6,0,5.6); `Glow__LightWarm` box (0.36,0.36,0.55)@(0.6,0,5.175); frame `LanternTop__MetalDark` 4 boxes (0.06,0.06,0.55)@(0.6±0.2,±0.2,5.175); base box (0.48,0.48,0.1)@(0.6,0,4.85).
   - `Bow__RoofGreen` knot ball 0.12@(-0.6,-0.2,4.3), cones as step 1 at (-0.6±0.18,-0.2,4.3).
   - `K.collider("Body",(2.0,0.9,7.1),(-0.1,0,3.55))`. 7 MP, 600-1000 tris.
4. **AdventSnowman**:
   - `K.snow_cap((1.4,1.4,0.2),(0,0,0))`; `Torso__SnowWhite` ball 0.95 d2@(0,0,0.95); `Head__SnowWhite` ball 0.62 d2@(0,0,2.4).
   - `Cap__RoofGreen` cone 0.6→0.12,d0.75@(0,0,3.125); `Band__FabricCream` cyl 0.62,d0.18@(0,0,2.8); `Pom__FabricCream` ball 0.16@(0,0,3.55).
   - Face (`Eyes__MetalDark`): eyes balls 0.06@(±0.2,-0.56,2.5); smile balls 0.045@(±0.18,-0.55,2.22), (±0.06,-0.585,2.17); buttons balls 0.07@(0,-0.93,1.2), (0,-0.93,0.85). `Nose__GoldAccent` cone 0.09→0,d0.45,n6 r(90,0,0)@(0,-0.78,2.38).
   - `Scarf__RoofRed` cyl 0.6,d0.25@(0,0,1.85); tail box (0.28,0.1,0.7)@(0.3,-0.7,1.5) r(8,0,-10) b0.02; `Band__FabricCream` stripes box (0.3,0.11,0.06)@(0.3,-0.7,1.35) and (…,1.6), same rot.
   - `Arms__BarkBrown` box (0.08,0.08,0.8)@(1.128,0,1.628) r(0,55,0) and @(-1.128,0,1.628) r(0,-55,0).
   - Lantern at (0.95,-0.95): `Glow__LightWarm` box (0.26,0.26,0.36)@(…,0.26); `Eyes__MetalDark` base box (0.36,0.36,0.08)@(…,0.04), roof cone 0.26→0.04,d0.2,n4 r(0,0,45)@(…,0.54), frame 4 boxes (0.05,0.05,0.36)@(0.95±0.14,-0.95±0.14,0.26), handle box (0.04,0.04,0.12)@(…,0.7).
   - `K.collider("Body",(2.0,1.9,3.7),(0,-0.05,1.85))`. 8 MP, 700-1100 tris.
5. **AdventGingerbreadHut** (gable to -Y):
   - `K.snow_cap((4.6,4.6,0.2),(0,0,0))`; `Walls__WoodWarm` box (3.4,3.0,2.4)@(0,0,1.4) b0.06; gables `K.prism("Walls","WoodWarm",3.4,3.0,1.4,(0,0,2.6))`; `K.gable_roof("Roof","WoodWarmShade",3.4,3.0,1.4,2.6,overhang=0.4,thickness=0.25)` (snow = icing).
   - `Walls__WoodWarm` chimney box (0.5,0.5,1.0)@(0.9,0.5,4.0); `K.snow_cap((0.6,0.6,0.12),(0.9,0.5,4.5))`.
   - Front: `Door__BarkBrown` box (0.9,0.1,1.5)@(0,-1.52,0.95) and cyl 0.45,d0.1 r(90,0,0)@(0,-1.52,1.7); `Knob__GoldAccent` ball 0.06@(0.28,-1.6,0.95); `Icing__FabricCream` door posts box (0.1,0.12,1.5)@(±0.5,-1.54,0.95), eave band box (3.5,0.14,0.12)@(0,-1.52,2.55).
   - Windows: `Glow__LightWarm` box (0.6,0.08,0.6)@(±1.05,-1.52,1.6) and (0.08,0.6,0.6)@(±1.72,0,1.6), gable cyl 0.25,d0.08 r(90,0,0)@(0,-1.52,3.1); `Icing__FabricCream` crosses (0.08,0.1,0.6)+(0.6,0.1,0.08) on the front windows at y -1.55 (side windows: rotated 90° about Z, at x ±1.75), sills box (0.75,0.16,0.08)@(±1.05,-1.56,1.26).
   - Candy: `Candy__RoofRed` 5 balls 0.14 on the ridge at y -1.6,-0.8,0,0.8,1.6, z 4.3 (on the ridge, ±0.1 after render 1), balls 0.12@(±1.0,-1.65,0.32); `Gumdrop__RoofGreen` cones 0.18→0.08,d0.2,n6@(±1.45,-1.7,0.3). Lollipops: `Icing__FabricCream` stick cyl 0.04,d1.0@(±2.0,-1.9,0.7); discs cyl 0.3,d0.08,n10 r(90,0,0)@(±2.0,-1.9,1.45), `Candy__RoofRed` at -x, `Gumdrop__RoofGreen` at +x.
   - `K.fir(1.6,0.45,(-1.95,1.95,0.2),tiers=3)`.
   - `K.collider("Body",(4.0,3.6,4.4),(0,0,2.2))`. 10 MP, 1200-1900 tris.
6. **AdventReindeerSleigh** (sleigh +Y, reindeer -Y):
   - Runners `Runners__GoldAccent`: box (0.14,4.0,0.14)@(±1.0,2.6,0.07) b0.02; curl box (0.14,0.6,0.14)@(±1.0,0.4,0.3) r(-45,0,0); tip ball 0.1@(±1.0,0.18,0.52); struts box (0.1,0.1,0.5)@(±1.0,1.4 and 3.8,0.39); `Trim__GoldAccent` box (0.08,3.6,0.12)@(±1.24,2.7,1.5).
   - `Sleigh__RoofRed` box (2.4,3.6,0.9)@(0,2.7,1.1) b0.06, backrest (2.4,0.4,1.2)@(0,4.3,2.1) b0.06, dash (2.4,0.3,0.7)@(0,1.05,1.85) r(25,0,0) b0.05; `K.snow_cap((2.3,0.36,0.1),(0,4.3,2.7))`; `Seat__RoofGreen` box (2.1,1.4,0.25)@(0,3.4,1.675).
   - Gifts: `Seat__RoofGreen` box (0.7,0.7,0.6)@(-0.5,3.6,2.1) with `Runners__GoldAccent` ribbons (0.72,0.1,0.62)+(0.1,0.72,0.62); `Chest__FabricCream` box (0.6,0.6,0.8)@(0.45,3.7,2.2) with `Sleigh__RoofRed` ribbons (0.62,0.1,0.82)+(0.1,0.62,0.82). All gift boxes b0.03.
   - Lantern: `Hooves__MetalDark` post box (0.06,0.06,0.6)@(1.05,0.95,2.15), top cone 0.2→0.04,d0.15,n4 r(0,0,45)@(1.05,0.95,2.835); `Glow__LightWarm` box (0.24,0.24,0.32)@(1.05,0.95,2.6).
   - Reindeer (`Torso__BarkBrown` unless named): torso box (1.0,2.2,1.0)@(0,-2.4,2.3) b0.08; neck (0.55,0.6,1.1)@(0,-3.55,3.1) r(25,0,0) b0.05; head (0.55,0.9,0.5)@(0,-4.0,3.75) b0.06. `Legs__BarkBrownShade` box (0.22,0.22,1.7)@(±0.3,-3.2 and -1.6,0.95); snout (0.45,0.4,0.38)@(0,-4.5,3.65); ears cone 0.1→0.02,d0.3,n6@(±0.38,-3.55,4.0) r(0,±60,0); reins box (0.05,3.7,0.05)@(±0.57,-0.875,2.2) r(-6.25,0,0). `Hooves__MetalDark` box (0.26,0.26,0.12)@(±0.3,-3.2 and -1.6,0.06); eyes balls 0.06@(±0.28,-4.05,3.85). `Nose__RoofRed` ball 0.12@(0,-4.72,3.7) (not Neon). `Chest__FabricCream` patch box (0.7,0.1,0.6)@(0,-3.52,2.3), tail ball 0.15@(0,-1.25,2.7); antlers: beam box (0.1,0.1,0.9)@(±0.35,-3.6,4.4) r(0,±25,0), tines box (0.08,0.08,0.4)@(±0.42,-3.685,4.73) and (±0.5,-3.685,4.9) r(25,0,0). `Sleigh__RoofRed` harness box (1.06,0.3,1.06)@(0,-2.7,2.3) b0.03, collar (0.65,0.7,0.2)@(0,-3.35,2.85) r(25,0,0); `Runners__GoldAccent` bells balls 0.09@(±0.56,-2.7,2.1) and (0,-2.7,1.72).
   - `K.collider("Body",(2.6,9.4,5.0),(0,-0.12,2.5))`. 9 MP, 1000-1600 tris.
7. Pipeline as DECO2b step 4; over budget → no hidden-face bevels, then wreath balls 10 → 8, star diagonals 8 → 0. PROGRESS evidence; stage by path.
8. MODEL_INTEGRATION "Decor art (CM2-DECO4a)" in the 2c format plus a line "DECO3 envelopes (X x Z x H)" with the table values. Neon only `LightWarm`; all static.

## Acceptance
- As DECO2b; `_front.png` reads as wreathed door, hanging star, candy-cane lamp, two-ball snowman, gingerbread house, reindeer with sleigh.
- Studio look check in DECO3's playtest; reviewer adds one queue line for the six paths.

## Out of scope
`src/`, DECO3 config, animation, DECO4b/4c.
