# CM2-VIPCARART — VIP sports car model

Written by: `planner` (Opus 5.5). Implemented by: `modeler`. Reviewed and committed by: `reviewer`. Pipeline: `cm2-task`.
Rule: everything below is decided. If something is missing, the modeler stops and reports; it never chooses.

## Goal
An original low, luxurious two-seat coupe with gold trim exists as `Vehicles/VipSportsCar` (source, preview, `asset.json`), ready for the owner upload batch and for CM2-VIP (`VehicleWorld.sportsCar`).

## Source of truth
Backlog CM2-VIPCARART (a)-(d); DECISION_LOG 2026-12-03 "a bus with passengers, VIP guest" (items 2, 3) and "art uploads run by the owner in batches" (R1, R2); `docs/plans/CM2-VIP.md` step 6 (art path, `rig`, roof tree, primitive fallback red); CM2-TRAFFIC `CarLength` 9, `CarHalfWidth` 2.5 (footprint <= 9 x 5); MODEL_INTEGRATION "Vehicle art (CM2-14)", "Vehicle art in the world (CM2-14W)" (`Paint`, `CargoAnchor`, roof tree along +Z); quality-reference README.

## Implementer tier
Tier: MODEL. Reason: one new Blender vehicle, no code. Quality tier **A** (a car the player looks at while the VIP waits).

## Skill checks
- cm2-modeling: kit workflow build -> `export` -> `render`, at most three rounds; compare `preview_34.png` with quality checklist items 1-7 and report each.
- Origin = footprint centre on the wheel contact plane, front = Blender -Y (Roblox -Z), 1 unit = 1 stud; Blender x maps to Roblox -x.
- Objects `<Part>__<PaletteKey>`, existing palette keys only; the CarPaint body is built first, so the merged MeshPart is `Paint` (code may recolour it).
- Low-poly, flat shading, 8-10 sides on round shapes, bevel 0.12-0.15 on body masses, snow on roof and bonnet; no textures, logos, badges or text.
- roblox-lighting: no Light objects; lamps are `LightWarm` (Neon) parts only.
- roblox-building: one unrotated `COL_Body` collider, so MeshParts do not collide (as the cars); original geometry only, no Toolbox or MCP generation.
- Budget from `asset.json` (1800 tris, 8 MeshParts), mobile-safe; no extra LOD meshes (the cars have none).
- Collaboration (autonomous): done = proven: `CM2_KIT_OK` line, `report.json` size, preview path.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `assets/art/source/Vehicles/VipSportsCar/build.py` | New | build script (docstring with the blender command, as the cars) |
| `assets/art/source/Vehicles/VipSportsCar/asset.json` | New | metadata |
| `assets/art/source/Vehicles/VipSportsCar/model.blend` | New | built source (Compress) |
| `assets/art/previews/Vehicles/VipSportsCar.png` | New | copy of `preview_34.png` |
| `docs/MODEL_INTEGRATION.md` | Change | one bullet, see step 6 |
| `docs/PROGRESS.md` | Change | evidence entry |

`vehicle_common.py` (no new `CARS` entry; `V.car` keeps its roof rack and proportions), the kit and every other source stay unchanged (CM2-BUSART may run in parallel).

## Data and config
`asset.json`: `schemaVersion` 1, `artPath` "Vehicles/VipSportsCar", `displayName` "VIP Sports Car", `tier` "A", `version` 1, `maxTriangles` 1800, `maxMeshParts` 8, `requiredAttachments` ["CargoAnchor"], `upload` {}.
Palette keys (7 MeshParts): CarPaint, GoldAccent, GlassBlue, MetalDark, LightWarm, RoofRed, SnowWhite.

## Steps
Coordinates are Blender (x, y, z), studs. Imports and `sys.path` as `CustomerHatchback/build.py`; `K.seed(171)`; `K.run(build, tier="A")`. V helpers: `V.extrude_x`, `V.loft`, `V.panel`, `V.wheel`, `V.wheel_z`, `V.arch_angles`; snow with `K.snow_cap` and `K.box`. `hx = 2.3`, r 0.75, axles (-2.75, 2.75), zc `V.wheel_z(0.75)`, ra 0.87, sill 0.4, belt 1.6, y0 -0.6, y1 3.0, roof 2.65.
1. **Lower body (Paint, first)**: `V.extrude_x("Paint","CarPaint", profile, -2.3, 2.3, bevel=0.15)`; profile as `V.car`: (-4.3, 0.4), arches (`V.arch_angles(zc, ra, 0.4)`) for both axles, (4.3, 0.4), (4.3, 1.6), (-0.6, 1.6), (-4.3, 1.05) (long wedge bonnet, drop 0.55).
2. **Cabin (Paint)**: `V.loft("Paint","CarPaint", (2.15, -0.6, 3.0, 1.6), (1.7, 0.5, 2.0, 2.65), bevel=0.12)` (raked windscreen, fastback). Glass with `V.panel` (key GlassBlue): windscreen u 0.07-0.93, v 0.12-0.88; rear u 0.1-0.9, v 0.18-0.86; one window per side (two-door coupe) u 0.06-0.94, v 0.14-0.86. Mirrors as `V.car`: Paint (0.25, 0.18, 0.3) at (+-2.325, -0.2, 1.92), arms `Mirrors__MetalDark` (0.3, 0.1, 0.1) at (+-2.23, -0.2, 1.85).
3. **Gold trim (GoldAccent)**: belt strips `Trim` (0.06, 7.4, 0.1) at (+-2.33, 0, 1.45); grille surround `Trim` (2.2, 0.06, 0.5) at (0, -4.33, 0.68) behind `Grille__MetalDark` (2.0, 0.08, 0.36) at (0, -4.36, 0.68); door seams `Trim` (0.04, 0.05, 1.0) at (+-2.33, -0.5, 1.0) and (+-2.33, 2.1, 1.0); twin exhausts `K.cylinder("Trim","GoldAccent", 0.14, 0.3, (+-0.8, 4.3, 0.55), rot=(90,0,0), verts=8)`; wheel hubs gold: `V.wheel(0.75, 0.6, (s*2.05, axle, zc), hub_key="GoldAccent")`.
4. **Lights, bumpers, wing**: headlights `Lights__LightWarm` (0.9, 0.1, 0.22) at (+-1.55, -4.33, 0.95), rot (-15, 0, 0); tail strip `TailLights__RoofRed` (3.6, 0.1, 0.2) on `TailLights__MetalDark` (3.8, 0.06, 0.34) at (0, 4.33, 1.3); bumpers `Bumpers__MetalDark` (4.6, 0.3, 0.3) at y -4.3 and 4.3, z 0.5, bevel 0.06 (length stays <= 9.0); rear wing `Wing__CarPaint` (3.6, 0.5, 0.1) at (0, 3.95, 2.0) on two `Wing__MetalDark` struts (0.12, 0.2, 0.4) at (+-1.2, 3.95, 1.75).
5. **Roof rack, snow, pipeline**: gold rack (GoldAccent): two rails (0.12, 1.6, 0.12) at (+-1.2, 1.25, 2.94), four feet (0.18, 0.25, 0.3) at (+-1.2, 1.25 +- 0.6, 2.8), two crossbars (2.52, 0.12, 0.12) at (0, 1.25 +- 0.5, 2.94). Snow: `K.snow_cap((3.1, 1.25, 0.1), (0, 1.25, 2.65))`; bonnet `Snow__SnowWhite` slab (3.7, 2.9, 0.1) on the bonnet slope (centre (0, -2.45, 1.4), rot = atan(0.55 / 3.7) as `V.car`, bevel 0.05). `K.collider("Body", (4.6, 8.8, 2.35), (0, 0, 1.475))`; `K.attachment("CargoAnchor", (0, 1.25, 3.0))` (rack top; the roof tree lies along +Z there).
6. Build, `art.luau export Vehicles/VipSportsCar`, `render Vehicles/VipSportsCar`; check `_build/Vehicles/VipSportsCar/report.json`: size x <= 5.0, z <= 9.0, `bboxMin` y 0 (+-0.01), height (size y) 3.0-3.2 (lower than the hatchback's 4.0 roof rack top). Fix and repeat (three rounds). MODEL_INTEGRATION: append one bullet as the last line of section "Vehicle art in the world (CM2-14W)" (before "## Lot sign (CM2-G15)"): "VIP car (CM2-VIPCARART): `Vehicles/VipSportsCar` tier A, <measured> footprint within 9 x 5, height <measured>, `Paint` (CarPaint), `CargoAnchor` on the gold roof rack (0, 3.0, 1.25 Roblox), collider `Body`; CM2-VIP wires it; mesh upload in the owner batch with VillageBus."
7. **No upload** (DECISION_LOG R1). Copy the preview; PROGRESS entry (tris/MP, rounds, `report.json` size, provenance: original, cm2 kit, 2026-12-03). Report "upload ready: Vehicles/VipSportsCar"; the planner files the shared PC entry when CM2-BUSART is also ready (command in `docs/plans/CM2-BUSART.md` step 7).
8. After the owner upload (art-lane reviewer, same task): commit `assets/art/rbxm/Vehicles/VipSportsCar.rbxm` and the filled `upload` block, then the integration checks below.

## Tests (headless)
None new; `art_pipeline` tests and `art.luau verify` cover the contract.

## Playtest (Studio, via playtester)
None for this task; CM2-VIP step 102 shows the car. After the upload, the next batched smoke run's step 64 must still PASS (no duplicate ArtAssets).

## Acceptance
- `CM2_KIT_OK` within 1800 / 8; `report.json` values in step 6; `CargoAnchor` in the export contract.
- Before upload: `rojo build release.project.json -o release.rbxlx`, `lune run tools/art/art.luau verify release.rbxlx` -> 0 failed (pending only the batch paths). After upload: 0 pending, 0 failed.
- `lune run tools/check.luau` PASS, test count unchanged.
- Quality checklist 1-7 with the preview: reads as a rich sports car next to the three customer cars (lower, longer bonnet, gold trim), own design, no brand look.

## Out of scope
`VehicleWorld.sportsCar`, colour choice in code, the VIP figure (CM2-VIPLOOK), interior seats, Light objects, any `src/` change.

## Amendment 1 (2026-12-03, planner): geometry fix, option A
Modeler found three crossings (arch through bonnet, belt over arches, exhausts in bumper). Option A (smaller wheels, flatter wedge) is chosen; option B (fender humps) is dropped. Rebuild with these values; everything not listed stays as in Steps 1-8. The three-round limit restarts.

| Item | Was | Now |
|---|---|---|
| Wheels | r 0.75, ra 0.87, width 0.6 | r 0.6, ra 0.7, width 0.7: `V.wheel(0.6, 0.7, (s*2.05, axle, zc), hub_key="GoldAccent")`; zc = `V.wheel_z(0.6)` = 0.571 |
| Bonnet (step 1 profile) | last point (-4.3, 1.05), drop 0.55 | last point (-4.3, 1.4), drop 0.2 |
| Gold belt strips (step 3) | `Trim` (0.06, 7.4, 0.1) at (+-2.33, 0, 1.45) | removed; instead gold rocker `Trim__GoldAccent` (0.1, 4.04, 0.22) at (+-2.32, 0, 0.53), between the arches |
| Door seams (step 3) | (0.04, 0.05, 1.0) at z 1.0, y -0.5 and 2.1 | (0.04, 0.05, 0.8) at (+-2.33, y, 1.05), y -0.5 and 1.6 |
| Exhausts (step 3) | centre (+-0.8, 4.3, 0.55) | centre (+-0.8, 4.38, 0.5), same r 0.14, length 0.3, rot, 8 verts |
| Grille (step 3) | surround (2.2, 0.06, 0.5) z 0.68; grille (2.0, 0.08, 0.36) z 0.68 | surround (2.0, 0.06, 0.5) at (0, -4.33, 0.85); grille (1.8, 0.08, 0.36) at (0, -4.36, 0.85) |
| Bonnet snow (step 5) | centre (0, -2.45, 1.4), rot atan(0.55 / 3.7) | same slab (3.7, 2.9, 0.1), centre (0, -2.45, 1.54), rot = atan(0.2 / 3.7) (3.09 deg), sign as `V.car` |

Unchanged: hx 2.3, axles +-2.75, sill 0.4, belt 1.6, y0 -0.6, y1 3.0, roof 2.65, cabin, glass, mirrors, headlights, tail lights, bumpers, wing, rack, roof snow, collider, `CargoAnchor`, palette, budget.

**Cross-checks (all must hold; measure them again with ray casts after the build):**
- Front arch top = 0.571 + 0.7 = 1.271; bonnet top at the axle (y -2.75) = 1.4 + 0.2 x 1.55 / 3.7 = 1.484; margin 0.213 > bevel 0.15. Over the whole arch span (y -3.43..-2.07) the bonnet is >= 1.447.
- Rear arch top 1.271 vs belt 1.6: margin 0.33.
- Wheel top 1.141 (10-gon, flat top) under arch top 1.271: tyre gap 0.13.
- Rocker y -2.02..2.02 = arch reach 0.679 (from `V.arch_angles` at sill 0.4) + 0.05 from each axle; z 0.42-0.64 lies below both door seams (bottom 0.65) and on solid body.
- Rear door seam y 1.6 is in front of the rear arch (starts at y 2.07); seam top 1.45 = start of the belt bevel.
- Grille surround z 0.60-1.10, x +-1.0, sits above the front bumper (top 0.65 only overlaps the surround's lower 0.05 behind the bumper face, no coplanar faces) and clears the headlights (x 1.1-2.0) by 0.1; nose top 1.4 minus bevel 0.15 = 1.25 > 1.10.
- Exhausts y 4.23-4.53: gold tips 0.08 proud of the bumper face (4.45); no coplanar faces. Length -4.45..4.53 = 8.98 <= 9.0.
- Bonnet snow bottom 1.49 at y -2.45 (surface 1.5, 0.01 embedded); the slab spans y -3.9..-1.0, in front of the windscreen (y -0.6).
- Footprint x: wheels to +-2.40, mirrors to +-2.45 -> 4.9 <= 5.0. Height (rack top) 3.0 unchanged.

Report each cross-check with its measured value in the PROGRESS entry.

## Amendment 2 (2026-12-03, planner): rocker length
Modeler measured the bevelled arch edge at the outer face: y +-1.953 at z 0.53, +-1.974 at z 0.64; the rocker (ends +-2.02) overlaps the openings by 0.05-0.07. The proposed 3.86 (ends +-1.93) is rejected: margin only 0.023, and the rocker's lower edge z 0.42 sits next to the convex sill/arch corner, where the 0.15 bevel pulls the edge in furthest.

| Item | Was | Now |
|---|---|---|
| Gold rocker (Amendment 1) | `Trim__GoldAccent` (0.1, 4.04, 0.22) at (+-2.32, 0, 0.53) | (0.1, **3.80**, 0.22), same position; ends y +-1.90 |

Check against the bevelled edge (unbevelled circle: zc 0.571, ra 0.7, axle 2.75):
- z 0.64: edge 1.974, margin 0.074. z 0.53: edge 1.953, margin 0.053.
- z 0.42: unbevelled edge 2.75 - sqrt(0.49 - 0.151^2) = 2.066; minus full bevel 0.15 = 1.916 worst case; margin >= 0.016.
- Rule: after the build, ray-cast the arch edge at x 2.3 for z 0.42, 0.53, 0.64. All three >= 1.915: keep 3.80. Any lower: length = 2 x (lowest edge - 0.015), rounded down to 0.02; report the value in PROGRESS.
- The cross-check line "Rocker y -2.02..2.02" in Amendment 1 now reads "Rocker y -1.90..1.90, >= 0.015 inside the bevelled arch edge at z 0.42-0.64". Everything else unchanged; the round count continues.
