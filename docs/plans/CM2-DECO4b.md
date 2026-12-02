# CM2-DECO4b — Models for the 5 Candlelight decorations

Implementer `modeler`; stop on gaps. Art lane as DECO2b/4a; no `src/`, no Studio.

## Goal
Models at `Decor/<id>` for the five `EventConfig` Advent1 `CandlelightPack` ids.

## Source of truth
DECISION_LOG 2026-11-30 "20 decorations" (2), 2026-12-02 (b); `CM2-DECO1.md` R4; `CM2-DECO2b.md` (contract, pipeline); `CM2-DECO4a.md`; names `decorName<id>`. **Envelopes below are new and binding for DECO3.**

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: all **A** (on the own lot, close up).

## Skill checks
- cm2-modeling: as DECO2b (no `cm2_kit.py` reading; flat; bevel 0.03-0.06; ≤ 10 keys = MeshParts; no text; ≤ 3 render rounds).
- roblox-building: no gaps, floating parts, z-fighting (embed ≤ 0.1); read back pivot, bounds, collider.
- roblox-lighting: no light objects; only `LightWarm` glows. Original only; unlike the 2c/4a cousins (light arch, star/candy lanterns, door wreath, reindeer sleigh).

Notation as DECO4a. φ in XY from +X; θ in XZ from +X to +Z; "rd" = rot `Vector((0,0,1)).rotation_difference(d).to_euler()` in degrees.

## asset.json (schema 1, version 1, `upload` {}, `requiredAttachments` [])
| artPath | displayName | tier | maxTriangles | maxMeshParts | X x Z x H | `K.seed` |
|---|---|---|---|---|---|---|
| Decor/CandleArch | Candle Arch | A | 2000 | 10 | 6 x 2 x 4 | 56 |
| Decor/CandleLanternPost | Lantern Post | A | 1400 | 10 | 2 x 2 x 8 | 57 |
| Decor/CandleWreathStand | Advent Wreath Stand | A | 1600 | 10 | 3 x 3 x 4 | 58 |
| Decor/CandleMiniFir | Little Candlelight Fir | A | 1800 | 10 | 3 x 3 x 6 | 59 |
| Decor/CandleStarSled | Star Sled | A | 1600 | 10 | 3 x 5 x 5 | 60 |

## Steps
1. **CandleArch** (Schwibbogen, faces -Y):
   - `Base__WoodWarmShade` box (5.6,1.2,0.4)@(0,0,0.2) b0.05; `K.snow_cap((5.4,0.4,0.08),(0,-0.4,0.4))`; `K.snow_cap((5.4,0.4,0.1),(0,0.4,0.4))`.
   - Arch (centre (0,0,0.4), band 2.1-2.6): 9 `Arch__WoodWarm` box (0.5,0.3,0.85) at θ=10+20i, i=0..8: (2.35cosθ,0,0.4+2.35sinθ) r(0,-θ,0) b0.03; feet box (0.6,0.34,0.3)@(±2.35,0,0.55).
   - 7 candles at θ=15+25k, k=0..6, p=(2.6cosθ,0,0.4+2.6sinθ): `Cups__GoldAccent` cyl 0.14,d0.1,n6@p+(0,0,0.05); `Candles__FabricCream` cyl 0.1,d0.6,n6@p+(0,0,0.3); `Flames__LightWarm` cone 0.07→0.01,d0.2,n6@p+(0,0,0.7).
   - Scene inside (all y 0, depth 0.2, `WoodWarm`): house box (0.9,0.2,0.7)@(-1.0,0,0.75), house (0.7,0.2,0.55)@(1.05,0,0.675), tower (0.5,0.2,1.4)@(0,0,1.1). `Roofs__RoofRed`: `K.prism` (1.0,0.24,0.45)@(-1.0,0,1.1) and (0.8,0.24,0.4)@(1.05,0,0.95); spire cone 0.36→0,d0.6,n4 r(0,0,45)@(0,0,2.1). `Flames__LightWarm` windows box (0.2,0.06,0.2)@(-1.0,-0.12,0.75), (1.05,-0.12,0.68), (0.16,0.06,0.3)@(0,-0.12,1.3). `K.fir(0.9,0.25,(±0.5,0,0.4),tiers=2)`.
   - `K.collider("Body",(5.6,1.2,3.8),(0,0,1.9))`. 9 MP, 900-1500 tris.
2. **CandleLanternPost** (lantern on top):
   - `K.snow_cap((1.9,1.9,0.08),(0,0,0))`; `Base__StoneGray` box (1.2,1.2,0.4)@(0,0,0.2) b0.05; `K.snow_cap((1.1,1.1,0.1),(0,0,0.4))`.
   - `Post__MetalDark` cyl 0.14,d5.6@(0,0,3.2); `Trim__GoldAccent` rings cyl 0.22,d0.15@(0,0,0.575) and (0,0,5.9).
   - Lantern (`Post__MetalDark` unless named): plate box (0.9,0.9,0.12)@(0,0,6.06); corner posts box (0.08,0.08,1.0)@(±0.38,±0.38,6.62); band box (0.74,0.74,0.06)@(0,0,6.57); roof cone 0.65→0.1,d0.5,n4 r(0,0,45)@(0,0,7.37); `Glow__LightWarm` box (0.7,0.7,0.9)@(0,0,6.57); `Trim__GoldAccent` finial ball 0.12@(0,0,7.72).
   - `Bow__RoofRed` knot ball 0.12@(0,-0.2,4.6), cones 0.05→0.18,d0.3@(±0.18,-0.2,4.6) r(0,±90,0) narrow end at the knot; `Holly__RoofGreen` box (0.3,0.06,0.14)@(±0.2,-0.18,4.82) r(0,±30,0).
   - Foot lantern at (0.78,-0.78): `Post__MetalDark` base box (0.3,0.3,0.06)@(…,0.11), roof cone 0.22→0.03,d0.16,n4 r(0,0,45)@(…,0.52); `Glow__LightWarm` box (0.22,0.22,0.3)@(…,0.29).
   - `K.collider("Body",(1.2,1.2,7.8),(0,0,3.9))`. 7 MP, 400-800 tris.
3. **CandleWreathStand** (table with a lying wreath; 1st Advent = one lit candle):
   - `K.snow_cap((2.8,2.8,0.12),(0,0,0))`; `Table__WoodWarm` cyl 1.1,d0.2,n12@(0,0,2.1) b0.04; `Legs__WoodWarmShade` box (0.16,0.16,2.0)@(±0.6,±0.6,1.06), braces box (1.36,0.1,0.1)@(0,±0.6,0.5) and (0.1,1.36,0.1)@(±0.6,0,0.5).
   - Wreath ring R 0.75 at z 2.35: 12 `Wreath__NeedleGreen` balls 0.24 at φ=30k; `Berries__RoofRed` balls 0.08 at R 0.75, φ=15+90k, z 2.58.
   - 4 candles at φ=45+90k, R 0.75: `Berries__RoofRed` cyl 0.13,d0.95,n8@(…,2.675). Lit one φ=225: `Flame__LightWarm` cone 0.08→0.01,d0.25,n6@(…,3.28). The other three: `Wicks__MetalDark` cyl 0.02,d0.1@(…,3.2).
   - `Ribbon__GoldAccent` knot ball 0.1@(0,-1.12,2.1), cones 0.04→0.15,d0.26@(±0.16,-1.12,2.1) r(0,±90,0), tails box (0.08,0.04,0.4)@(±0.08,-1.13,1.82) r(0,±15,0).
   - `Gift__RoofGreen` box (0.5,0.5,0.4)@(0.2,0.1,0.32) b0.03; `Ribbon__GoldAccent` boxes (0.52,0.1,0.42) and (0.1,0.52,0.42)@(0.2,0.1,0.33).
   - `K.collider("Body",(2.2,2.2,3.4),(0,0,1.7))`. 9 MP, 700-1300 tris.
4. **CandleMiniFir** (fir in a tub with clip candles):
   - `Tub__WoodWarm` cyl 0.7,d0.7,n10@(0,0,0.35) b0.04; `Bands__MetalDark` cyl 0.73,d0.08,n10@(0,0,0.15) and (0,0,0.55); `Soil__BarkBrown` cyl 0.62,d0.06,n10@(0,0,0.7).
   - `K.fir(4.2,1.2,(0,0,0.7),tiers=4)`: tier bottoms z_b 1.288 / 2.191 / 3.094 / 3.997, radii r 1.2 / 0.912 / 0.624 / 0.336, top 5.216.
   - Candles on tiers 0-2 at φ = 270+72k (k 0..4), 225+90k (0..3), 270+120k (0..2); p=(0.9r cosφ,0.9r sinφ,z_b): `Clips__GoldAccent` cyl 0.1,d0.06,n6@p+(0,0,0.03); `Candles__FabricCream` cyl 0.07,d0.35,n6@p+(0,0,0.175); `Flames__LightWarm` cone 0.06→0.01,d0.16,n6@p+(0,0,0.43).
   - Star c=(0,0,5.35): `Clips__GoldAccent` ball 0.18@c; 6 `Clips__GoldAccent` cones 0.1→0,d0.35,n4 at c+0.3·d, d=(sin 60k,0,cos 60k), rot rd.
   - `Gift__RoofRed` box (0.45,0.45,0.4)@(0.95,-0.85,0.2) b0.03; `Clips__GoldAccent` ribbons (0.47,0.1,0.42) and (0.1,0.47,0.42)@(0.95,-0.85,0.21).
   - `K.collider("Body",(2.4,2.4,5.8),(0,0,2.9))`. 9 MP, 900-1500 tris.
5. **CandleStarSled** (hand sled, curl and rope to -Y, star at the back):
   - `Runners__WoodWarmShade`: box (0.14,3.6,0.14)@(±0.8,0.3,0.07) b0.02; curl box (0.14,0.6,0.14)@(±0.8,-1.7,0.3) r(-45,0,0); tip ball 0.1@(±0.8,-1.92,0.52); struts box (0.1,0.1,0.5)@(±0.8,-0.9 and 1.5,0.39); mast box (0.16,0.16,1.76)@(0,0.9,1.58).
   - `Deck__WoodWarm` 5 slats box (1.9,0.5,0.12)@(0,-1.1+0.6i,0.7) b0.03; `K.snow_cap((1.8,0.4,0.08),(0,1.3,0.76))`.
   - `Rope__FabricCream` cyl 0.03,n4 from (±0.8,-1.92,0.52) to (0,-2.4,0.25) (mid, length, rot rd); handle box (0.4,0.08,0.08)@(0,-2.4,0.25).
   - Star c=(0,0.9,2.8), facing -Y: `Star__GoldAccent` cyl 0.45,d0.25,n10 r(90,0,0)@c; 5 cones 0.32→0,d0.9,n4 at c+0.8·d, d=(sin 72k,0,cos 72k), rot rd; `Lights__LightWarm` balls 0.07@c+0.5·(sin(72k+36),0,cos(72k+36))+(0,-0.15,0).
   - Front candles on the deck at y -0.8, x/h = -0.5/0.6, 0/0.8, 0.5/0.5: `Star__GoldAccent` cup cyl 0.16,d0.1,n6@(x,-0.8,0.81); `Rope__FabricCream` candle cyl 0.11,d h,n6@(x,-0.8,0.86+h/2); `Lights__LightWarm` flame cone 0.07→0.01,d0.2,n6@(x,-0.8,0.96+h).
   - `Gift__RoofRed` box (0.6,0.6,0.5)@(0.45,0.2,1.01) b0.03 with `Star__GoldAccent` ribbons (0.62,0.1,0.52)+(0.1,0.62,0.52); `Blanket__RoofGreen` box (0.8,0.6,0.2)@(-0.45,0.2,0.86) b0.04.
   - `K.collider("Body",(2.4,4.5,4.1),(0,-0.15,2.05))`. 8 MP, 700-1300 tris.
6. Pipeline as DECO2b step 4 (stage by path, PROGRESS evidence); over budget → no hidden-face bevels, then arch candles 7 → 5 (θ 30+30k), wreath balls 12 → 10, fir candles drop tier 2, sled star lights 5 → 0. Gaps found in the render: fix and list as deviations (as 4a).
7. MODEL_INTEGRATION "Decor art (CM2-DECO4b)" in the 4a format, with a line "DECO3 envelopes (X x Z x H, studs, binding)" carrying the table values. Neon only `LightWarm`; all static.

## Acceptance
- As DECO2b; `_front.png` reads as candle arch with village, top-lantern post, wreath on a table with one lit candle, small fir with candles in a tub, hand sled with a gold star.
- Studio look check in DECO3's playtest; reviewer adds one queue line for the five paths.

## Out of scope
`src/` (also `EventConfig`), DECO3 config, animation or flicker, DECO4c.
