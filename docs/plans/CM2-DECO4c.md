# CM2-DECO4c — Models for the 5 Frost decorations

Implementer `modeler`; stop on gaps. Art lane as DECO2b/4a/4b; no `src/`, no Studio.

## Goal
Models at `Decor/<id>` for the five `EventConfig` Advent2 `FrostPack` ids.

## Source of truth
DECISION_LOG 2026-12-02 "2nd Advent event content (CM2-45b)" R1-R4; `CM2-DECO1.md` R4; `CM2-DECO2b.md` (contract, pipeline); `CM2-DECO4b.md` (notation, foot lantern, flake star); names `decorName<id>` (en). **Envelopes below are new and binding for DECO3.**
**PC-29 open:** R1 (25 decorations) ships by default. If the owner answers "PC-29: nein", this task is dropped (do not start it; if running, stop, nothing lands).

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: all **A** (on the own lot, close up, as 4a/4b; planner ruling, supersedes R4's "B").

## Skill checks
- cm2-modeling: as DECO2b (no `cm2_kit.py` reading; flat; bevel 0.03-0.06; ≤ 10 keys = MeshParts; no text; ≤ 3 render rounds).
- roblox-building: no gaps, floating parts, z-fighting (embed ≤ 0.1); read back pivot, bounds, collider.
- roblox-lighting: no light objects; only `LightWarm` glows (warm light against cold ice). Original only; unlike the 2c/4b cousins (light arch, candle arch, lantern post, mini fir).
- Palette (existing keys only): ice `GlassBlue`, snow `SnowWhite`/`SnowShade`, frost needles `NeedleSilver`, accent `NeedleBlue`, stone `StoneGray`, dark `MetalDark`, fur `FabricCream`, trunk `BarkBrown`, glow `LightWarm`. No `RoofRed`, `GoldAccent`, `WoodWarm`.

Notation as DECO4b. `K.ball` detail 1 unless "d2". Flake arms: d=(sin 60k,0,cos 60k), k=0..5, box rot r(0,60k,0).

## asset.json (schema 1, version 1, `upload` {}, `requiredAttachments` [])
| artPath | displayName | tier | maxTriangles | maxMeshParts | X x Z x H | `K.seed` |
|---|---|---|---|---|---|---|
| Decor/FrostSnowflakeArch | Snowflake Arch | A | 2000 | 10 | 6 x 2 x 6 | 61 |
| Decor/FrostIceLantern | Ice Lantern | A | 1400 | 10 | 2 x 2 x 6 | 62 |
| Decor/FrostIgloo | Little Igloo | A | 2000 | 10 | 5 x 5 x 3 | 63 |
| Decor/FrostPolarBear | Polar Bear | A | 1800 | 10 | 3 x 5 x 3 | 64 |
| Decor/FrostCrystalFir | Frosted Fir | A | 1800 | 10 | 3 x 3 x 7 | 65 |

## Steps
1. **FrostSnowflakeArch** (ice arch, snowflake on top, faces -Y):
   - `Base__StoneGray` box (5.6,1.2,0.3)@(0,0,0.15) b0.05; `K.snow_cap((5.4,1.0,0.1),(0,0,0.3))`.
   - Arch (centre (0,0,0.4), R 2.4, band 2.15-2.65): 9 `Arch__GlassBlue` box (0.5,0.4,0.92) at θ=10+20i, i=0..8: (2.4cosθ,0,0.4+2.4sinθ) r(0,-θ,0) b0.03; feet box (0.6,0.44,0.3)@(±2.4,0,0.55).
   - Icicles `Arch__GlassBlue` cone 0.08→0,d0.35,n4 r(180,0,0)@(2.2cosθ,0,0.27+2.2sinθ), θ=30+20j, j=0..6.
   - Flake c=(0,0,4.2), in XZ: `Flake__SnowWhite` hub cyl 0.3,d0.15,n6 r(90,0,0)@c; 6 arms box (0.14,0.12,1.2)@c+0.6d; 12 branches box (0.1,0.1,0.4)@c+0.85d+0.15e, e=(sin(60k±40),0,cos(60k±40)), r(0,60k±40,0); `Lights__LightWarm` tips ball 0.08@c+1.22d. Bottom arm embeds into the arch top (3.05).
   - `K.fir(1.4,0.35,(±1.4,-0.25,0.4),tiers=2,needle_key="NeedleSilver")`.
   - `K.collider("Body",(5.6,1.2,5.5),(0,0,2.75))`. 6 MP, 1000-1600 tris.
2. **FrostIceLantern** (ice-block lantern on a snowy plinth):
   - `K.snow_cap((1.9,1.9,0.08),(0,0,0))`; `Base__StoneGray` box (1.3,1.3,1.6)@(0,0,0.88) b0.05; `K.snow_cap((1.2,1.2,0.1),(0,0,1.68))`.
   - `Ice__GlassBlue`: floor slab box (1.1,1.1,0.16)@(0,0,1.86) b0.03; pillars box (0.22,0.22,1.7)@(±0.45,±0.45,2.79) b0.03; top slab box (1.2,1.2,0.2)@(0,0,3.74) b0.04; roof cone 0.85→0.1,d0.7,n4 r(0,0,45)@(0,0,4.19); icicles cone 0.06→0,d0.3,n4 r(180,0,0)@(x,-0.58,3.54), x=-0.25/0/0.25.
   - `Glow__LightWarm` core cyl 0.25,d0.9,n8@(0,0,2.39); flame cone 0.12→0.01,d0.3,n6@(0,0,2.99).
   - Finial `Flake__SnowWhite` 3 box (0.08,0.06,0.6)@(0,0,4.8) r(0,60k,0), k=0..2.
   - `K.collider("Body",(1.3,1.3,5.1),(0,0,2.55))`. 5 MP, 300-700 tris.
3. **FrostIgloo** (snow-block dome, tunnel and door to -Y):
   - `K.snow_cap((4.8,4.8,0.1),(0,0,0))`.
   - `Dome__SnowWhite` frustums n12 (r1→r2,d@z): 2.0→1.94,0.5@0.35; 1.94→1.73,0.5@0.85; 1.73→1.32,0.5@1.35; 1.32→0,0.5@1.85.
   - `Seams__SnowShade` rings cyl n12 d0.05: r1.96@z0.6, r1.76@1.1, r1.35@1.6; tunnel band cyl 0.83,d0.1,n12 r(90,0,0)@(0,-2.35,0.9).
   - Tunnel `Dome__SnowWhite` box (1.6,1.2,0.8)@(0,-1.85,0.5) b0.05 + cyl 0.8,d1.2,n12 r(90,0,0)@(0,-1.85,0.9).
   - Door `Door__MetalDark` box (1.0,0.06,1.0)@(0,-2.46,0.65) + cyl 0.5,d0.06,n10 r(90,0,0)@(0,-2.46,1.15).
   - Window `Glow__LightWarm` cyl 0.28,d0.12,n8 at R 1.78, φ=240, z 1.0, rot rd of d=(cos240,sin240,0).
   - `Blocks__GlassBlue` ice blocks box (0.5,0.4,0.35) b0.03 @(1.6,-1.6,0.275), (1.95,-1.25,0.275), (1.75,-1.45,0.625).
   - `K.fir(1.6,0.4,(-1.9,-1.9,0.1),tiers=2,needle_key="NeedleSilver")`.
   - `K.collider("Body",(4.0,4.4,2.1),(0,-0.2,1.05))`. 7 MP, 800-1500 tris.
4. **FrostPolarBear** (on an ice floe, head to -Y):
   - `Floe__GlassBlue` box (2.6,4.2,0.3)@(0,0,0.15) b0.06; `K.snow_cap((2.2,3.6,0.08),(0,0.1,0.3))`.
   - `Fur__FabricCream`: body cyl 0.75,d2.0,n10 r(90,0,0)@(0,0.3,1.55); ends ball d2 0.75@(0,-0.7,1.55) and (0,1.3,1.55); legs cyl 0.28,d1.0,n8@(±0.42,y,0.88), y=-0.6/1.2; paws box (0.4,0.5,0.14)@(±0.42,y-0.06,0.45) b0.05; neck cyl 0.42,d0.7,n8@(0,-1.3,1.8) rot rd of d=(0,-0.83,0.55); head ball d2 0.5@(0,-1.7,2.0); snout cyl 0.24,d0.4,n8 r(90,0,0)@(0,-2.2,1.9); ears ball 0.14@(±0.32,-1.6,2.42); tail ball 0.16@(0,2.08,1.7).
   - `Eyes__MetalDark` nose ball 0.08@(0,-2.38,1.96); eyes ball 0.06@(±0.2,-2.12,2.18).
   - `Scarf__NeedleBlue` ring cyl 0.48,d0.2,n10@(0,-1.35,1.82) rot as neck; tail box (0.2,0.06,0.55)@(0.3,-1.55,1.5) r(-20,0,0).
   - Floe lantern at (1.0,-1.7) (DECO4b foot lantern, ground 0.38): `Eyes__MetalDark` base box (0.3,0.3,0.06)@(…,0.41), roof cone 0.22→0.03,d0.16,n4 r(0,0,45)@(…,0.82); `Glow__LightWarm` box (0.22,0.22,0.3)@(…,0.59).
   - `K.collider("Body",(2.6,4.8,2.6),(0,-0.1,1.3))`. 6 MP, 700-1300 tris.
5. **FrostCrystalFir** (frosted fir in a stone pot, ice baubles, flake top):
   - `Pot__StoneGray` cyl 0.75,d0.6,n10@(0,0,0.3) b0.04; rim cyl 0.8,d0.12,n10@(0,0,0.6); `Snow__SnowWhite` cyl 0.7,d0.1,n10@(0,0,0.68).
   - `K.fir(5.0,1.3,(0,0,0.7),tiers=4,needle_key="NeedleSilver")`: tier bottoms z_b 1.4 / 2.475 / 3.55 / 4.625, radii r 1.3 / 0.988 / 0.676 / 0.364, top 6.076.
   - Tiers 0-2 at φ = 270+72k (k 0..4), 225+90k (0..3), 270+120k (0..2), p=(0.9r cosφ,0.9r sinφ,z_b+0.1): `Crystals__GlassBlue` ball 0.11@p; `Lights__LightWarm` ball 0.07 at the same p with φ+36 / +45 / +60.
   - Flake c=(0,0,6.4): `Crystals__GlassBlue` hub ball 0.14@c; 6 arms box (0.08,0.08,0.5)@c+0.25d.
   - `Gift__NeedleBlue` box (0.45,0.45,0.4)@(0.95,-0.95,0.2) b0.03; `Snow__SnowWhite` ribbons (0.47,0.1,0.42)+(0.1,0.47,0.42)@(0.95,-0.95,0.21).
   - `K.collider("Body",(2.6,2.6,6.9),(0,0,3.45))`. 7 MP, 800-1400 tris.
6. Pipeline as DECO2b step 4 (stage by path, PROGRESS evidence); over budget → no hidden-face bevels, then arch branches 12 → 0, fir baubles drop tier 2, bear d2 balls → detail 1, igloo seams 3 → 1. Gaps found in the render: fix and list as deviations (as 4a/4b).
7. MODEL_INTEGRATION "Decor art (CM2-DECO4c)" in the 4b format, with a line "DECO3 envelopes (X x Z x H, studs, binding)" carrying the table values. Neon only `LightWarm`; all static.

## Acceptance
- As DECO2b; `_front.png` reads as ice arch with a big snowflake, ice-block lantern on a plinth, snow igloo with tunnel and lit window, polar bear with a blue scarf on an ice floe, silver fir with ice baubles in a stone pot; cool palette, warm glow only.
- Studio look check in DECO3's playtest; reviewer adds one queue line for the five paths.

## Out of scope
`src/` (also `EventConfig`, `Localization`), DECO3 config, animation or flicker, PC-29 fallback swap.
