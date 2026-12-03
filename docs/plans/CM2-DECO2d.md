# CM2-DECO2d — Hot chocolate vending machine model (+ cocoa cup prop)

Implementer `modeler`; stop on gaps. **Art lane only:** `assets/art/**`, `docs/MODEL_INTEGRATION.md`; no `src/`, no Studio, no PROGRESS (reviewer records evidence).

## Goal
`Decor/CocoaMachine` (red cocoa vending machine with lit front panel, cup nook with a cup, snowy standing mat) and `Props/CocoaCup` (cup a customer holds) for CM2-COCOA1.

## Source of truth
`CM2-COCOA1.md` "DECO2d model contract" (binding); `CM2-DECO2b.md` (contract, files, pipeline step 4); MODEL_INTEGRATION "Decor art (CM2-DECO2a)" (axis mapping); quality-reference README; backlog DECO2d Accept.

## Implementer tier
Tier: MODEL. Reason: two Blender models, no code. Quality: CocoaMachine **A** (bought, on the own lot, used every visit); CocoaCup **B** (small, in an NPC's hand).

## Skill checks
- cm2-modeling: as DECO2b (do not open `cm2_kit.py`; flat, 6-10 sides, bevel 0.03-0.06 wood/metal, snow via `K.snow_cap`; no text or logos; ≤ 3 render rounds per model).
- K.run joins shapes per palette key into one MeshPart named after the **first** shape of that key: the first `LightWarm` shape must be `Glow`.
- roblox-building: no gaps, floating parts or z-fighting (≤ 0.1 embedded fine); 5-stud player scale; read back pivot, bounds, collider, attachments.
- roblox-lighting: no light objects; `LightWarm` is the only Neon; no `Bulb*` keys, no `K.string_lights`.
- Original only; provenance "original, cm2 kit". No palette or kit change.

## Axes
Blender: origin = footprint centre on the ground, front -Y, z up; Roblox z = Blender y, Roblox y = Blender z, Roblox x = -Blender x. Contract values converted: cabinet y 0..3, mat y -3..0; `CupSpot` Blender (0, -1.5, 0); `Dispenser` (0, 0.1, 3.2); collider Blender size (3.6, 2.6, 6.6) at (0, 1.6, 3.3). Rotations Blender degrees.

## asset.json (schema 1, version 1, `upload` {})
| artPath | displayName | tier | maxTriangles | maxMeshParts | requiredAttachments | envelope X x Z x H |
|---|---|---|---|---|---|---|
| Decor/CocoaMachine | Cocoa Machine | A | 2000 | 10 | ["CupSpot", "Dispenser"] | 4 x 6 x 7 |
| Props/CocoaCup | Cocoa Cup | B | 200 | 2 | ["Grip"] | 0.5 x 0.5 x 0.6 |

## Files
| File | New | Purpose |
|---|---|---|
| `assets/art/source/Decor/CocoaMachine/{build.py,model.blend,asset.json}`, `rbxm/Decor/CocoaMachine.rbxm`, `previews/Decor/CocoaMachine.png` + `_front.png` | New | machine |
| `assets/art/source/Props/CocoaCup/{build.py,model.blend,asset.json}`, `rbxm/Props/CocoaCup.rbxm`, `previews/Props/CocoaCup.png` | New | cup |
| `docs/MODEL_INTEGRATION.md` | Change | section "Cocoa machine art (CM2-DECO2d)" after "Decor art (CM2-DECO2c)" (or last decor section present) |

## Steps
1. **CocoaMachine** (`K.seed(66)`). Order in build.py as listed (keeps `Glow` first of `LightWarm`). Keys used (≤ 10 MP): MetalDark, RoofRed, RoofRedShade, WoodWarm, WoodWarmShade, SnowWhite, FabricCream, GoldAccent, LightWarm, NeedleGreen.
   - Body: `Plinth__MetalDark` (3.7, 2.7, 0.3) at (0, 1.6, 0.15) bevel 0.04; `Cabinet__RoofRed` (3.4, 2.4, 5.6) at (0, 1.65, 3.1) bevel 0.06 (front face y 0.45); `Pilasters__RoofRedShade` 4 boxes (0.25, 0.25, 5.6) at (±1.62, 0.5, 3.1) and (±1.62, 2.8, 3.1); `Vents__MetalDark` 3 boxes (0.06, 1.2, 0.08) per side at (±1.72, 1.65, z 1.2/1.4/1.6).
   - Roof: `Roof__WoodWarm` (3.7, 2.7, 0.3) at (0, 1.6, 6.05) bevel 0.04; `K.snow_cap((3.6, 2.6, 0.2), (0, 1.6, 6.2))` (top 6.4); `Sign__WoodWarmShade` (2.4, 0.2, 0.5) at (0, 0.6, 6.55) bevel 0.03 (top 6.8); mug icon `Icon__FabricCream` (0.28, 0.06, 0.3) at (0, 0.47, 6.55) and handle (0.08, 0.06, 0.16) at (0.19, 0.47, 6.57).
   - Lit panel: `Glow__LightWarm` (2.3, 0.1, 1.8) at (0, 0.38, 4.7) (first LightWarm shape, only one); `Frame__GoldAccent` (2.6, 0.08, 2.0) at (0, 0.42, 4.7). Picture on the glow (y 0.31, depth 0.06): `Mug__RoofRedShade` (0.8, 0.06, 0.9) at (-0.1, 0.31, 4.55) bevel 0.02 + handle (0.2, 0.06, 0.45) at (0.42, 0.31, 4.6); `Steam__SnowWhite` 3 boxes (0.08, 0.06, 0.35) at x -0.35/-0.1/0.15, z 5.3.
   - Cup nook (centre x 0): `Nook__MetalDark` (1.2, 0.1, 1.1) at (0, 0.42, 2.95); `Hood__RoofRedShade` (1.4, 0.5, 0.15) at (0, 0.2, 3.55) bevel 0.03 and cheeks (0.12, 0.5, 1.2) at (±0.66, 0.2, 2.95); `Nozzle__GoldAccent` cylinder r 0.06, depth 0.15 at (0, 0.15, 3.42); `Tray__GoldAccent` (1.2, 0.5, 0.08) at (0, 0.2, 2.44) (top 2.48).
   - Cup in the nook (same look as CocoaCup): `Cup__FabricCream` cylinder r 0.2, depth 0.5, 8 sides at (0, 0.15, 2.73) bevel 0.02; `Cocoa__WoodWarmShade` cylinder r 0.18, depth 0.04, 8 sides at (0, 0.15, 2.98).
   - Controls: `Keypad__MetalDark` (0.6, 0.08, 0.8) at (1.15, 0.41, 2.95); `Buttons__GoldAccent` 6 balls r 0.06 at x 1.0/1.3, z 3.2/2.95/2.7, y 0.36; `CoinPlate__MetalDark` (0.5, 0.08, 0.7) at (-1.15, 0.42, 2.95); `Slot__GoldAccent` (0.08, 0.06, 0.3) at (-1.15, 0.37, 3.1); `Flap__MetalDark` (1.6, 0.08, 0.5) at (0, 0.42, 1.2); `Stripe__GoldAccent` (3.4, 0.06, 0.12) at (0, 0.43, 2.0).
   - Garland: 7 `Garland__NeedleGreen` balls r 0.18 at x -1.5..1.5 step 0.5, y 0.3, z 5.9; `Bow__RoofRed` ball r 0.12 at (0, 0.12, 5.9).
   - Standing mat (z ≤ 0.2, outside the collider): `MatEdge__RoofRed` (3.0, 2.6, 0.06) at (0, -1.5, 0.03); `Mat__WoodWarm` (2.7, 2.3, 0.06) at (0, -1.5, 0.06) (top 0.09); `K.snow_cap((0.9, 0.8, 0.1), (-0.9, -2.3, 0.09))` and `K.snow_cap((0.7, 0.6, 0.1), (1.0, -0.6, 0.09))` (top 0.19).
   - `K.collider("Body", (3.6, 2.6, 6.6), (0, 1.6, 3.3))`; `K.attachment("CupSpot", (0, -1.5, 0))`; `K.attachment("Dispenser", (0, 0.1, 3.2))`. Expect 10 MP, 900-1600 tris.
2. **CocoaCup** (`K.seed(67)`; take-away cup, no handle). Origin = cup bottom centre. `Cup__FabricCream` cylinder r 0.22, depth 0.5, 8 sides at (0, 0, 0.25) bevel 0.02; foam `Cup__FabricCream` ball r 0.08 at (0, 0, 0.5) (top 0.58); `Sleeve__WoodWarmShade` cylinder r 0.235, depth 0.18, 8 sides at (0, 0, 0.22); cocoa `Sleeve__WoodWarmShade` cylinder r 0.2, depth 0.04, 8 sides at (0, 0, 0.49). `K.attachment("Grip", (0, 0, 0.3))`. No collider. Expect 2 MP, 80-160 tris.
3. Pipeline per model as DECO2b step 4 (build, render, checklist 1-7; `art.luau build`, upload only with the PC-2 key else BLOCKED by PC-2; previews; `rojo build release.project.json -o release.rbxlx`; `art.luau verify release.rbxlx`; `lune run tools/check.luau`). Over budget: drop hidden-face bevels, then garland 7 → 5, then buttons 6 → 4.
4. MODEL_INTEGRATION section in the 2b format: paths, tiers, envelopes, tris, MP, asset ids; `Collider_Body`, mesh bounds and both attachment positions read back in Roblox axes (expected `CupSpot` (0, 0, -1.5), `Dispenser` (0, 3.2, 0.1), `Grip` (0, 0.3, 0)); Neon only `Glow`; mat outside the collider; front -Z. Note for the code lane: the cup has no collider, so Normalize leaves its MeshParts CanCollide true; COCOA1 `holdCup` must set CanCollide/CanQuery/CanTouch false and Massless on every cloned part. Stage own files by path only.

## Acceptance
- `CM2_KIT_OK` within budget; bounds inside each envelope (machine x ±2, z -3..3, y 0..7; mat top ≤ 0.2); `Collider_Body` only on the machine and inside x ±1.8, z 0.3..2.9; attachments read back as above; only Neon part named `Glow`.
- `_front.png` reads as a vending machine with a lit panel and a cup in the nook; cup preview reads as a cocoa cup. Checklist 1-7 PASS (A: liked-1/3, B: ≥ liked-2).
- `art.luau verify` 0 pending 0 failed (or upload BLOCKED by PC-2, reported); check PASS, test count unchanged.
- Studio look check: COCOA1 step 96 (g); reviewer adds one "Studio-Test ausstehend" line for `Decor/CocoaMachine` + `Props/CocoaCup`.

## Out of scope
`src/`, wiring, shop/placement code, animation, steam particles, sound, DECO4.
