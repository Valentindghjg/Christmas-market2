# CM2-BUSART — Village bus model

Written by: `planner` (Opus 5.5). Implemented by: `modeler`. Reviewed and committed by: `reviewer`. Pipeline: `cm2-task`.
Rule: everything below is decided. If something is missing, the modeler stops and reports; it never chooses.

## Goal
An original red-and-cream winter village bus exists as `Vehicles/VillageBus` (source, preview, `asset.json`), ready for the owner upload batch and for CM2-BUS.

## Source of truth
Backlog CM2-BUSART (a)-(e); DECISION_LOG 2026-12-03 "a bus with passengers, VIP guest" (item 3) and "art uploads run by the owner in batches" (R1, R2); MODEL_INTEGRATION "Asset pipeline (CM2-AP)", "Vehicle art (CM2-14)"; `assets/art/README.md`; quality-reference README. CM2-TRAFFIC plan: lanes z +-5, keep right, `CarHalfWidth` 2.5. CoveredBridge portal opening x -11..11, deck top 0.35 to 12.35 (`Buildings/CoveredBridge/build.py`), so clear height 12.0 above the road.

## Implementer tier
Tier: MODEL. Reason: one new Blender vehicle, no code. Quality tier **A** (a vehicle seen on the road all the time).

## Skill checks
- cm2-modeling: kit workflow build -> `export` -> `render`, at most three rounds; compare `preview_34.png` with quality checklist items 1-7 and report each.
- Origin = footprint centre on the wheel contact plane, front = Blender -Y (Roblox -Z), 1 unit = 1 stud; Blender x maps to Roblox -x.
- Objects `<Part>__<PaletteKey>`, existing palette keys only; the CarPaint body is built first, so the merged MeshPart is `Paint`.
- Low-poly, flat shading, 8-10 sides on round shapes, bevel 0.12-0.2 on body masses, snow on the roof; no textures, logos or text (the destination sign is a blank lit panel).
- roblox-lighting: no Light objects in the model; lamps are `LightWarm` (Neon) parts only.
- roblox-building: one unrotated `COL_Body` collider, so MeshParts do not collide (Normalize sets Box fidelity, CastShadow); original geometry only, no Toolbox or MCP generation (CLAUDE.md conflict 5).
- Budget from `asset.json` (3000 tris, 10 MeshParts), mobile-safe; no extra LOD meshes (the cars have none).
- Collaboration (autonomous): done = proven: `CM2_KIT_OK` line, `report.json` size, preview path.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `assets/art/source/Vehicles/VillageBus/build.py` | New | build script (header docstring with the blender command, as the cars) |
| `assets/art/source/Vehicles/VillageBus/asset.json` | New | metadata |
| `assets/art/source/Vehicles/VillageBus/model.blend` | New | built source (Compress) |
| `assets/art/previews/Vehicles/VillageBus.png` | New | copy of `preview_34.png` |
| `docs/MODEL_INTEGRATION.md` | Change | one bullet, see step 6 |
| `docs/PROGRESS.md` | Change | evidence entry |

`vehicle_common.py`, the kit and every other source stay unchanged (CM2-VIPCARART may run in parallel).

## Data and config
`asset.json`: `schemaVersion` 1, `artPath` "Vehicles/VillageBus", `displayName` "Village Bus", `tier` "A", `version` 1, `maxTriangles` 3000, `maxMeshParts` 10, `requiredAttachments` ["DoorRight"], `upload` {}.
Palette keys (9 MeshParts): CarPaint, FabricCream, GlassBlue, MetalDark, StoneGray, LightWarm, RoofRed, SnowWhite, NeedleGreen.

## Steps
Coordinates are Blender (x, y, z), studs. `import cm2_kit as K, vehicle_common as V` with the same `sys.path` line as `CustomerHatchback/build.py`; `K.seed(161)`; `K.run(build, tier="A")`. Use V helpers `V.extrude_x`, `V.loft`, `V.panel`, `V.wheel`, `V.wheel_z`, `V.arch_angles`, `V.bow`; `W = V.W` (4.6), `hx = 2.3`.
1. **Lower body (Paint, first)**: `V.extrude_x("Paint","CarPaint", profile, -2.3, 2.3, bevel=0.15)`; profile like `V.car`: start (-6.9, 0.6), arches for axles y -4.4 and 4.0 (r 1.0, ra 1.12, zc `V.wheel_z(1.0)`, sill 0.6), then (6.9, 0.6), (6.9, 3.4), (-6.9, 3.4).
2. **Upper body (Paint)**: `V.loft("Paint","CarPaint", (2.3, -6.9, 6.9, 3.4), (2.2, -6.7, 6.8, 7.6), bevel=0.2)`. Cream band: `V.panel("Band","FabricCream", side, 0.02, 0.98, 0.0, 0.1, (s,0,0))` on each upper side quad (z 3.4-3.8), plus the same on the front and rear quads.
3. **Glass and door** (side-quad u = (y + 6.9) / 13.8): windscreen `V.panel` on the front quad u 0.06-0.94, v 0.12-0.9; rear window u 0.12-0.88, v 0.25-0.85. Left side (Blender +x, Roblox -x): 5 windows, v 0.18-0.88, equal width over u 0.04-0.96 with 0.03 gaps. Right side (Blender -x, passenger side): door y -3.4..-1.4; windows over y -1.2..6.5 (4 equal, 0.15 gaps) and one over y -6.6..-3.6, v 0.18-0.88. Door: `Door__MetalDark` frame box (0.1, 2.0, 6.25) at (-2.31, -2.4, 3.775); two glass leaves `Glass__GlassBlue` (0.1, 0.9, 5.6) at (-2.35, -2.9 and -1.9, 3.8); step `Steps__MetalDark` (0.4, 2.0, 0.15) at (-2.15, -2.4, 0.55).
4. **Running gear and front/rear**: wheels `V.wheel(1.0, 0.7, (s*2.0, axle, zc))` for both axles; bumpers `Bumpers__MetalDark` (4.6, 0.35, 0.5) at y -6.825 and 6.825, z 0.85, bevel 0.08; grille `Grille__MetalDark` (2.6, 0.08, 0.9) at (0, -6.95, 1.45) with 2 StoneGray slats (2.4, 0.06, 0.06); headlights `Lights__LightWarm` (0.8, 0.1, 0.45) at (+-1.55, -6.95, 1.5); destination sign `Lights__LightWarm` (2.8, 0.1, 0.5) at (0, -6.75, 7.25); tail lights `TailLights__RoofRed` (0.5, 0.1, 0.7) on MetalDark surrounds (0.66, 0.06, 0.86) at (+-1.75, 6.95, 1.9); mirrors `Mirrors__MetalDark` (0.12, 0.2, 0.7) at (+-2.33, -6.95, 5.6). Wreath: `Wreath__NeedleGreen` `K.cylinder` r 0.55, depth 0.12, rot (90,0,0), verts 8 at (0, -6.97, 2.55); `V.bow((0, -7.0, 2.2), scale=0.8)`.
5. **Roof and pipeline objects**: `K.snow_cap((4.2, 13.2, 0.18), (0, 0, 7.6))`; heater box `Roof__StoneGray` (2.4, 3.0, 0.4) at (0, 2.0, 7.98) with `K.snow_cap((2.2, 2.8, 0.1), (0, 2.0, 8.18))`. `K.collider("Body", (4.6, 14.0, 7.2), (0, 0, 4.0))`; `K.attachment("DoorRight", (-2.8, -2.4, 0))` (Roblox (+2.8, 0, -2.4): ground just outside the door, right side when driving -Z).
6. Build, `art.luau export Vehicles/VillageBus`, `render Vehicles/VillageBus`; check `_build/Vehicles/VillageBus/report.json`: size x 4.6-4.8, z 13.8-14.2, `bboxMin` y 0 (+-0.01), height (size y) 8.0-8.6 (hard limit <= 11.5, the bridge's 12.0 minus 0.5). Fix and repeat (three rounds). MODEL_INTEGRATION: append one bullet as the last line of section "Vehicle art (CM2-14)" (before "## Vehicle art in the world"): "Bus (CM2-BUSART): `Vehicles/VillageBus` tier A, 14 x 4.6, height <measured>, `Paint` (CarPaint), `DoorRight` at Roblox (+2.8, 0, -2.4) (passenger side, keep right), collider `Body`, no `CargoAnchor`; mesh upload in the owner batch with VipSportsCar."
7. **No upload** (DECISION_LOG R1). Copy the preview; PROGRESS entry (tris/MP, rounds, `report.json` size, provenance: original, cm2 kit, 2026-12-03). Report to the dispatcher: "upload ready: Vehicles/VillageBus"; the planner files the shared PC entry when CM2-VIPCARART is also ready, command `foreach ($a in "VillageBus","VipSportsCar") { lune run tools/art/art.luau build "Vehicles/$a" }`.
8. After the owner upload (follow-up by the art-lane reviewer, same task): commit `assets/art/rbxm/Vehicles/VillageBus.rbxm` and the filled `upload` block, then the integration checks below.

## Tests (headless)
None new; `art_pipeline` tests and `art.luau verify` cover the contract.

## Playtest (Studio, via playtester)
None for this task (nothing references the path yet); CM2-BUS step 103 shows the bus. After the upload, the next batched smoke run's step 64 must still PASS (no duplicate ArtAssets).

## Acceptance
- `CM2_KIT_OK` within 3000 / 10; `report.json` values in step 6; DoorRight present in the export contract.
- Before upload: `rojo build release.project.json -o release.rbxlx`, `lune run tools/art/art.luau verify release.rbxlx` -> 0 failed (pending only the batch paths). After upload: 0 pending, 0 failed.
- `lune run tools/check.luau` PASS, test count unchanged.
- Quality checklist 1-7 reported with the preview; visibly a bus (long box body, big windows, front door), not a copy of any reference model.

## Out of scope
Bus driving, stops, passengers, recolouring (CM2-BUS); interior seats; Light objects; any `src/` change.
