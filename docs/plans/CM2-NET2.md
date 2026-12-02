# CM2-NET2 — Netting machine models

Implementer `modeler`; all decided, stop and report on gaps. **Art lane only:** no `src/`, no wiring (NET1 held until RC8 is published).

## Goal
Four original models: manual machine, electric machine, tree rack (input and output), net sleeve for any tree; NET1/NET4 wire them by the contract below.

## Source of truth
DECISION_LOG 2026-11-30 "tree netting machine"; backlog CM2-NET2; `CM2-NET1.md` (Machine, KeepClear `Netting`, `LotArt.PATHS`); MODEL_INTEGRATION "Asset pipeline"; quality-reference README.

## Implementer tier
Tier: MODEL. Reason: four Blender models, no code. Quality: manual, electric, TreeNet **A** (every lot and sale); rack **B** (simple, HQ 2 only).

## Skill checks
- cm2-modeling: kit pattern of `examples/market_stall.py`, do not open `cm2_kit.py`; custom shapes via `bmesh` in build.py; flat shading, 8-10 sides, bevel 0.03-0.06; key plus `…Shade`; no textures/text/logos; ≤ 3 render rounds per model.
- roblox-building: no gaps, floating parts, z-fighting; 5-stud player scale.
- Original only (owner photo = inspiration); provenance "original, cm2 kit" in PROGRESS.
- `Motor`, `StatusLamp`, `Leds` are the only parts with their key.
- No palette change (`src/`): galvanized steel = `StoneGray`/`StoneGrayShade`.

## Orientation (all four)
Origin = ground pivot, front -Y. With `LotArt.roadYaw` front faces the road (lot +z), back (+Y) the bays. Flow +Y to -Y. Keep code-used positions X-symmetric.

## Files
| File | New | Purpose |
|---|---|---|
| `assets/art/source/Props/<name>/{build.py,model.blend,asset.json}` | New | sources (blend Compress) |
| `assets/art/rbxm/Props/<name>.rbxm` | New | `art.luau build` |
| `assets/art/previews/Props/<name>.png`, `<name>_front.png` | New | preview copies |
| `docs/MODEL_INTEGRATION.md` | Change | section "Netting machine art (CM2-NET2)" = contract |
| `docs/PROGRESS.md`, own backlog/index line | Change | evidence |

## asset.json (schema 1, version 1, `upload` {})
| artPath | displayName | tier | maxTriangles | maxMeshParts | requiredAttachments |
|---|---|---|---|---|---|
| Props/NettingMachineManual | Netting Machine | A | 2500 | 6 | Mouth, Exit |
| Props/NettingMachineElectric | Electric Netting Machine | A | 3600 | 10 | InputRack, OutputRack, PathIn, PathOut, Lamp |
| Props/NettingRack | Tree Rack | B | 1000 | 4 | Slot1, Slot2, Slot3, Slot4, Slot5 |
| Props/TreeNet | Tree Net | A | 2000 | 2 | NetBase |

## Steps
1. **NettingMachineManual** (`K.seed(31)`; footprint x ±2, y ±1.5, height ≤ 4; handle may reach y 1.75):
   - `Funnel__StoneGray`: frustum along Y, 10 sides, r 0.95 at y +1.4 to r 0.5 at y -0.2, axis z 2.9. `Rim__StoneGrayShade` ring r 1.0, depth 0.12 at y 1.42. `FunnelInside__MetalDark` disc r 0.85, depth 0.02 at y 1.47.
   - `Barrel__StoneGray` cylinder r 0.5, y -0.2..-1.2. `NetRoll__FabricCream` r 0.72, depth 0.35, centre y -0.95. `BarrelEnd__MetalDark` disc r 0.42 at y -1.22.
   - Stand: 4 `Legs__StoneGrayShade` boxes 0.22 x 0.22, feet (±1.5, ±1.1, 0) to tops (±0.7, ±0.75, 2.35); `Saddle__StoneGrayShade` box 1.6 x 1.8 x 0.15 at z 2.35; 2 `Brace__StoneGrayShade` 0.12 x 0.12 along X at z 0.9, y ±1.0; 4 `Feet__MetalDark` 0.45 x 0.45 x 0.1.
   - Push handle (back): `Handle__MetalDark` bar r 0.08, length 2.4 along X at (0, 1.7, 2.1), two arms 0.1 x 0.4 x 0.1 to the rim at x ±1.1; `Grip__WoodWarm` sleeves r 0.11, length 0.5 at x ±0.8. No snow.
   - `K.collider("Body", (4, 3, 4), (0, 0, 2))`; attachments `Mouth` (0, 1.45, 2.9), `Exit` (0, -1.25, 2.9). Expect 5 MP, 1200-2200 tris.
2. **NettingMachineElectric** (`K.seed(32)`; housing x ±2, y ±1.6, conveyor y ±2.4, height ≤ 5.2):
   - `Frame__StoneGrayShade`: 4 posts 0.3 at (±1.0, ±2.2), height 1.2; side rails 0.2 x 4.8 x 0.25 at x ±0.95, z 1.25.
   - `Rollers__MetalDark`: 10 cylinders r 0.16, length 1.7 along X, 8 sides, y = -2.25 + 0.5k (k 0..9), z 1.3.
   - Housing: `Housing__RoofRed` side walls 0.5 x 3.2 x 2.6 at x ±1.75, z 1.2..3.8, bevel 0.06; roof 4.0 x 3.4 x 0.4 at z 3.8..4.2, bevel 0.08. `Panel__RoofRedShade` lintels 3.0 x 0.2 x 0.6 at y ±1.6, z 3.2..3.8.
   - Inside: `Funnel__StoneGray` frustum along Y r 1.0 at y +1.5 to r 0.55 at y -0.3, axis z 2.2; `FunnelInside__MetalDark` disc r 0.88 at y 1.52; `Barrel__StoneGray` r 0.55, y -0.3..-1.6; `NetRoll__FabricCream` r 0.75, depth 0.3 at y -1.5.
   - Roof: `Motor__TruckGreen` 1.4 x 1.2 x 0.9 at (0.8, 0.6, 4.65), bevel 0.06; `Fins__MetalDark` 4 boxes 0.08 x 1.0 x 0.6 on its +X face; `K.snow_cap((4.0, 3.4), (0, 0, 4.2))`.
   - Status: `LampPost__MetalDark` r 0.06, z 4.2..4.7 at (-1.5, -1.3); `StatusLamp__BulbGreen` ball r 0.25, detail 0 at (-1.5, -1.3, 4.95). `Leds__BulbAmber` 3 boxes 0.18 x 0.06 x 0.18 on the front lintel face (y -1.71), z 3.5, x -0.5/0/0.5.
   - `Cable__MetalDark`: 3 segments 0.1 thick, motor back (0.8, 1.2, 4.6) down the back to (1.9, 1.75, 0.05), plug box 0.4.
   - `K.collider("Body", (4.0, 4.8, 4.2), (0, 0, 2.1))`; attachments `InputRack` (0, 3.9, 0), `OutputRack` (0, -3.9, 0), `PathIn` (0, 2.4, 1.6), `PathOut` (0, -2.4, 1.6), `Lamp` (-1.5, -1.3, 4.95). Expect 10 MP, 2400-3400 tris.
3. **NettingRack** (`K.seed(33)`; footprint x ±4, y ±0.9): 6 `Sleeper__WoodWarmShade` 0.3 x 1.8 x 0.2 at x -3.75 + 1.5k, z 0.1; `K.planks("Beam", "WoodWarm", 2, (8.0, 0.3, 0.3), (0, -0.6, 0.35), (0, 1.2, 0), jitter=0.03)`; `Board__WoodWarmShade` 8.0 x 1.0 x 0.1 at z 0.55; 5 `Holder__StoneGray` cylinders r 0.35, depth 0.4, 8 sides at x -3.2/-1.6/0/1.6/3.2, z 0.6..1.0; back rail `Post__WoodWarm` 0.25 at x ±3.9, y 0.75, height 1.6, `Rail__WoodWarm` 8.0 x 0.15 x 0.15 at (0, 0.75, 1.5); `K.snow_cap((8.0, 0.3), (0, 0.75, 1.58))`. `K.collider("Rack", (8, 1.8, 1.0), (0, 0, 0.5))`. `Slot1`..`Slot5` at (x, 0, 1.0), x ascending. ≤ 900 tris.
4. **TreeNet** (tree height 10): bmesh lattice `Strands__FabricCream`: 7 rings at z 1.6/3.0/4.2/5.4/6.6/7.8/8.8 with radii 1.45/1.65/1.5/1.3/1.05/0.8/0.5, 12 vertices each, odd rings turned 15 deg; edges from each vertex to the two nearest on the next ring, plus every ring-1 vertex to (0, 0, 0.9) and every ring-7 vertex to (0, 0, 9.7); Wireframe modifier 0.05, applied. `Ties__FabricCreamShade`: cylinder r 0.35, depth 0.3 at z 0.9 and r 0.2, depth 0.25 at z 9.75, 8 sides. No collider. Attachment `NetBase` (0, 0, 0). Over budget: 10 vertices per ring, odd turned 18 deg.
5. Per model: build, export, render, quality checklist; then `art.luau build`, copy previews. Then `rojo build release.project.json -o release.rbxlx`, `art.luau verify release.rbxlx`, `lune run tools/check.luau`.
6. MODEL_INTEGRATION section; PROGRESS: tris/MP, rounds and fixes, attachments and named MeshParts read back from each `.rbxm`. Stage own files by path only.

## Wiring contract (for NET1, NET4; recorded in MODEL_INTEGRATION)
- NET1: `Props/NettingMachineManual` at Machine (36, 3), yaw `roadYaw`; `Body` = `MachineBase`.
- NET1 (`applyNetLook`): squeeze the tree to 0.5 width (each BasePart's Size X/Z and offset from the trunk axis), then clone `Props/TreeNet`, `ScaleTo(treeHeight / 10)`, `NetBase` on the tree foot; parts CanCollide/CanQuery/CanTouch false, Massless. **Not in the NET1 plan yet: needs a small NET1 amendment.**
- NET4: `Props/NettingMachineElectric` centre (36, 5), so with racks the layout spans lot x 32..40, z 0.2..9.8 (inside `BrowseNettingZone`); NET4 widens KeepClear `Netting` to z 0..10. Input rack: `Props/NettingRack` pivoted at `InputRack`, machine yaw; output rack at `OutputRack`, machine yaw + pi (rail on the far side; slot order reversed). Tree path: input slot → `PathIn` → `PathOut` → output slot. `StatusLamp`/`Leds` are SmoothPlastic: NET4 sets Neon while working; `Motor` may shake. Rack trees are shown squeezed (1.6 spacing).

## Acceptance
- `CM2_KIT_OK` within budget; attachments and named MeshParts in each `.rbxm`; electric visibly richer.
- `art.luau verify` 0 pending 0 failed; check PASS, count unchanged.
- Backlog (a)-(c) here; (d) keep-clear and Studio look come with NET1/NET4 wiring.

## Out of scope
`src/`, placement, keep-clear config, animation, palette, sound.
