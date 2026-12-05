# CM2-SEASON2-m1 — Winter decor models: Snow Lantern, Ice Swan Sculpture

Implementer `modeler`; stop on gaps. **Everything not stated here is in `CM2-SEASON2-m.md`** (tier A, skill checks, contract, asset.json, steps 1-7, acceptance, no upload, no Studio). Runs before m2.

## Implementer tier
Tier: MODEL. Reason: Blender models only. Quality: both **A**.

## Geometry
Notation as the parent. Ring ball i (0-based) of a ring with n balls, radius R, phase p sits at (R cos φ, R sin φ, z), φ = p + 360 i / n.

### 1. WinterSnowLantern (seed 106; Nordic snowball lantern: a cone of stacked snowballs glowing from inside, a little fir and snow drifts)
Keys (5): SnowShade, SnowWhite, LightWarm, NeedleGreen, BarkBrown (the last two from `K.fir`).
- Base `Base__SnowShade` cyl r1.9 d0.2 n10@(0,0,0.1) b0.08 (top 0.2).
- Snowballs `Balls__SnowWhite` (contact checked for the worst phase offset; every pair overlaps 0.01-0.15):
| Ring | n | ball r | R | z | phase p | detail |
|---|---|---|---|---|---|---|
| 1 | 8 | 0.48 | 1.22 | 0.62 | 22.5 | 2 |
| 2 | 6 | 0.44 | 0.85 | 1.30 | 0 | 1 |
| 3 | 4 | 0.40 | 0.55 | 1.94 | 45 | 1 |
| top | 1 | 0.40 | 0 | 2.46 | - | 2 |
- Glow core `Glow__LightWarm` cone 0.9→0.35 d1.9 n8@(0,0,1.15) (z 0.2..2.1; shows in the gaps between the balls).
- Drifts `Balls__SnowWhite` ball r0.35 d1@(1.45,-1.25,0.25), ball r0.25 d1@(1.0,-1.55,0.2).
- `K.fir(1.6, 0.4, (-1.5,1.45,0), tiers=3)` (on the ground behind the base edge; lowest tier starts at z 0.22, above the base top; x min -1.9, y max 1.85).
- `K.collider("Body",(3.4,3.4,2.9),(0,0,1.45))`. Expect 5 MP, ~1290 tris (top of the model 2.86). Reductions: ring 1 detail 2 → 1 (−480), fir tiers 3 → 2.

### 2. WinterIceSculpture (seed 107; carved ice swan with raised fanned wings on an ice block and a snowy stone plinth; no glow)
Keys (6): StoneGray, GoldAccent, SnowWhite, GlassBlue, NeedleFrost, NeedleLushIceShade.
- Plinth `Base__StoneGray` box (2.6,2.6,0.8)@(0,0,0.4) b0.05; band `Trim__GoldAccent` box (2.66,2.66,0.1)@(0,0,0.62); `K.snow_cap((2.5,2.5,0.12),(0,0,0.8))` (top 0.92).
- Ice block `Ice__GlassBlue` box (1.8,1.8,1.0)@(0,0,1.4) b0.06 (z 0.9..1.9); top `Ice__GlassBlue` cyl r1.0 d0.2 n8@(0,0,2.0) (top 2.1).
- Crystals `Wing__NeedleFrost` cone 0.16→0 d0.7 n4@(±1.05,±1.05,1.27) (four corners of the snow cap, against the block).
- Body `Ice__GlassBlue`: rear ball r0.8 d2@(0,0.3,2.75); chest ball r0.7 d2@(0,-0.3,2.75); tail cone 0.45→0.05 d0.9 n8 r(-60,0,0)@(0,1.15,3.15) (points back and up; base inside the rear ball).
- Neck `Ice__GlassBlue`, an S through P0 (0,-0.6,3.1) (inside the chest), P1 (0,-0.85,3.95), P2 (0,-0.6,4.75), P3 (0,-0.8,5.35); each segment a cyl at the midpoint, depth = length + 0.1, rot rd(B − A):
| Segment | r | depth | loc | rd of |
|---|---|---|---|---|
| P0→P1 | 0.24 | 0.98 | (0,-0.725,3.525) | (0,-0.25,0.85) |
| P1→P2 | 0.20 | 0.93 | (0,-0.725,4.35) | (0,0.25,0.8) |
| P2→P3 | 0.17 | 0.72 | (0,-0.7,5.05) | (0,-0.2,0.6) |
  Joints ball r0.24 d2@P1, ball r0.2 d2@P2.
- Head `Ice__GlassBlue` ball r0.3 d2@(0,-0.88,5.45) (top 5.75); beak `Beak__NeedleLushIceShade` cone 0.13→0.02 d0.4 n6 r(90,0,0)@(0,-1.3,5.42) (points -Y; tip y -1.5); eyes `Beak__NeedleLushIceShade` ball r0.06 d1@(±0.2,-1.05,5.52).
- Wings `Wing__NeedleFrost`, four feathers per side, box (0.12,0.5,L) b0.02, root (±0.55,0.35,3.05) inside the rear ball; right wing (+x) below, left wing mirrors x and uses r(α,−25,0):
| k | L | rot | loc (+x wing) |
|---|---|---|---|
| 0 | 2.2 | r(-10,25,0) | (1.008,0.541,4.032) |
| 1 | 2.0 | r(-30,25,0) | (0.916,0.85,3.835) |
| 2 | 1.7 | r(-50,25,0) | (0.781,1.001,3.545) |
| 3 | 1.3 | r(-70,25,0) | (0.644,0.961,3.252) |
  (loc = root + L/2 · (cos α sin β, −sin α, cos α cos β); tips fan up and back, x max ≈ 1.55, y max ≈ 1.81, z max ≈ 5.1.)
- `K.collider("Body",(2.6,2.6,5.8),(0,0,2.9))`. Expect 6 MP, ~1150 tris. Reductions: feather bevel → 0, joint balls d2 → d1.

## Acceptance
As the parent, plus: `_front.png` reads as a glowing snowball lantern and as an ice swan with raised wings; the swan shows no Neon part.
