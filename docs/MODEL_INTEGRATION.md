# 3D model handoff contract

Ownership: see "3D asset ownership update" below.

## Roblox Studio hierarchy
Put models into `ReplicatedStorage/ArtAssets` during development, or server-only originals in `ServerStorage/ArtAssets` where appropriate:
- `Trees/<Species>/<Size>` (Small, Medium, Large)
- `Buildings/<TierId>`
- `Props/<AssetId>`
- `Vehicles/<AssetId>`
- `NPCs/<CharacterId>`
- `Environment/<AssetId>`

## Model conventions
- All models have a valid PrimaryPart or pivot and stable orientation (forward = -Z).
- Trees have `TreeBase` attachment or stable ground pivot.
- Buildings have `Entrance`, `Checkout_1`, `DeliveryPoint` attachments where relevant.
- Vehicles have `DriverSeat` or `DriveRoot` and `CargoAnchor` as relevant.
- NPCs use a Roblox-compatible Humanoid and HumanoidRootPart when AI animation/navigation is needed.
- Names are case-sensitive; use exact IDs from shared config, not visible display names.
- Anchoring/collision is controlled by placement service; avoid scripts inside imported models.
- Include bounding-box dimensions and note any required animation IDs.
- Upload models in small batches; integration team validates scale, pivot, attachments and collisions.

## Initial requested models
Detail: `docs/archive/MODEL_INTEGRATION_2026-11-30.md`, same heading.

CustomerRig note (CM2-N1, 2026-11-22): walking customers do not use `ArtAssets/NPCs/CustomerRig`. `NpcAvatar` builds one template from the default Roblox R15 body (`HumanoidDescription` without catalog asset IDs, created once on the server) and clones it per customer; body colours come from `GameConfig.Customers.Npc.Look`, and the beanie, pompom and scarf are our own welded Parts. Animations are Roblox's first-party default R15 walk and idle. A Blender customer mesh stays out of scope until a later task; staff (CM2-25/26) reuse `NpcAvatar.build(look)`. Sales stands: `WorldService.salesStand` levels the art's yaw to the nearest half turn of its largest part (CM2-N1 fix round 2), so a Studio-only template's rotation cannot tilt the stall.

## Integration behavior
Missing model: fail gracefully and log `MissingArtAsset`; never grant extra inventory or charge a player for a placement that failed. Config IDs must not be derived from art model filenames.

# 3D asset ownership update — 2026-11-19

**Supersedes prior owner-supplied asset responsibility.** Claude Code is now responsible for creating the game's original 3D models and snowy world, as well as their integration and tests. The owner may optionally contribute models, but is not required to.

Detail: `docs/archive/MODEL_INTEGRATION_2026-11-30.md`, same heading.

Asset contract remains: `ArtAssets/Trees/<Species>/<Size>`, `Buildings/<TierId>`, `Props/<AssetId>`, `Vehicles/<AssetId>`, `NPCs/<CharacterId>`, `Environment/<AssetId>`. Stable pivots/PrimaryPart; TreeBase, Entrance, Checkout_1, DeliveryPoint and CargoAnchor attachments as applicable. Model scripts must not bypass server gameplay logic.

Definition of done per model: original geometry, named/pivoted correctly, appropriate collision and scale, performant on mobile, screenshot-reviewed, Studio-tested, and documented in asset inventory.

# Asset pipeline (CM2-AP, 2026-11-22)
Larger models are Blender MeshParts; small items stay Parts. The `.blend` in `assets/art/source/<artPath>/` is the source; `tools/art/art.luau` exports it to FBX, uploads it through Open Cloud (or the Studio import fallback) and normalizes the result into `assets/art/rbxm/<artPath>.rbxm`, which Rojo maps into `ReplicatedStorage.ArtAssets`. Full rules and commands: `assets/art/README.md`.
- Pivot: Blender origin = ground pivot, front = Blender -Y, 1 unit = 1 stud; the normalized model's `PrimaryPart` is `ArtRoot` at `CFrame.identity` (size 0.05, transparent). `WorldPivot` is not used.
- Colour and material come from `src/shared/ArtPalette.lua` through the object name `<PartName>__<PaletteKey>`; no textures. `COL_<Name>` boxes become `Collider_<Name>`; `ATT_<Name>` empties become Attachments under `ArtRoot` (`Trees/*` always has `TreeBase`).
- Attributes on every normalized model: `ArtAssetId`, `ArtPath`, `ArtSource = "blender"`, `ArtVersion`, `ArtTier`. Budgets: tier A 4000 triangles / 10 MeshParts, tier B 1000 / 4.
- `ArtLibrary.find/prepareClone` (`src/shared/ArtLibrary.lua`) look art up and clone it; a missing or broken path logs `[ART] <MissingArtAsset|InvalidArtAsset|InvalidArtPath> <path>` once per path and the primitive fallback stays.
- `ArtLibrary.root` returns the first `ReplicatedStorage.ArtAssets` that holds a Model or MeshPart at any depth (`hasAssets`); a leftover folder of empty subfolders is ignored (CM2-ART2).
- Paths handed to Blender: `art.luau` resolves `--root`, the probe root and the Blender scripts against the working directory, so every path Blender gets is absolute; `Blender.run` refuses a relative one with `ART_RELATIVE_PATH` before starting Blender, and the three Blender scripts apply `os.path.abspath` (CM2-ART1).
- Checks: `tests/tools/art_pipeline.luau`, `art.luau verify <place>` (CI), playtest step `ART_ASSETS`.
- Re-normalizing an `.rbxm` while `rojo serve` is connected can leave that model's `PrimaryPart` nil in Studio (the live-sync patch drops the in-model ref; the file is fine) and `ArtLibrary.find` reports `InvalidArtAsset`: reconnect the Rojo plugin (full re-sync) before a Studio check (CM2-DECO4c).

## Tree art (CM2-12)
- Paths: `Trees/{DouglasFir,FrasierFir,NobleFir,BlueSpruce}/{Small,Medium,Large}`, the HQ 2 species `Trees/{BalsamFir,NorwaySpruce,EasternWhitePine,ConcolorFir}/{Small,Medium,Large}` (CM2-G9d part M; keys `NeedleLushBalsam`/`Norway`/`Pine`/`Concolor` with `Shade` cores), the HQ 3 species `Trees/{SerbianSpruce,NordmannFir,KoreanFir,SpanishFir}/{Small,Medium,Large}` (CM2-G9d-c batch 1; keys `NeedleLushSerbian`/`Nordmann`/`Korean`/`Pinsapo` with `Shade` cores, `ConeViolet`; new accent `cones` in `tree_common.py`), the HQ 4 species `Trees/{GoldenSpruce,BlueIceCypress,WeepingBlueAtlasCedar,GiantNobleFir}/{Small,Medium,Large}` (CM2-G9d-c batch 2; keys `NeedleLushGolden`/`Ice`/`Atlas`/`GiantNoble` with `Shade` cores; new species keys `profile`, `lean`, `core_h`, `nod`, `snow_on` in `tree_common.py`, defaults 1.0/0.0/1.0/0.0/True keep the older trees unchanged; `lean` is cubic and clamped by `LEAN_STEP`) plus `Trees/FrostcrownFir/Large` and `Trees/HollyberrySpruce/Large`; sources `assets/art/source/Trees/<Species>/<Size>/` built by the shared `assets/art/source/Trees/tree_common.py`, previews `assets/art/previews/Trees/<Species>/<Size>.png`. Expected playtest warning (ASSETWARN rule, not a missing asset): the Trees playtest step (e) asks for `Trees/FrostcrownFir/Small` on purpose to check the primitive fallback, so `[ART] MissingArtAsset Trees/FrostcrownFir/Small` appears once during that step and not in a smoke run. No game path requests it.
- Heights (total incl. leader/topper) and max radius: Small 6.0 / 1.9, Medium 8.0 / 2.5, Large 10.0 / 3.1, special trees 10.4 / 3.3 studs (below `Placement.FootprintRadius`); origin = trunk foot, `ATT_TreeBase` at (0, 0, 0), collider `COL_Tree` 1.1R x 1.1R x H.
Archived detail (budgets, measured sizes, clearances): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.
- Wired by CM2-12W (see below).

## Tree art in the world (CM2-12W)
- `src/shared/TreeArt.lua` holds the five roles (Display, Pickup, Carried, NpcCarried, Roof), the paths `Trees/<Species>/<Size>` (nil species -> `DouglasFir`, bad size -> `Medium`) and the primitive scales; `WorldService.buildTree` clones the art, else builds the primitive tree and logs `[ART]` once. Models carry `TreeArtMode` (`Art`/`Primitive`), `TreeArtPath` and, for art, `TreeArtScale`.
- Display and Pickup keep the art's native size (H 6/8/10) with the foot at the lot top 0.55; Carried, NpcCarried and Roof scale the art to the primitive's height (`11.5 x primitive scale`) and drop it by `2.5 x scale` so the foot sits where the primitive's did.
- Labels sit `UiTheme.WorldLabels[...].height` studs above the tree top (DisplayTree 1.0, PickupOrder 1.5, plus the pickup stagger), for art and primitive alike.
- The roof tree lies along the car's +Z, resting on the car's `CargoAnchor` (CM2-14W, done; the primitive car keeps `RoofRack` as its anchor); order cars carry `TreeSpeciesId` and `TreeSizeId`.
- The forest already uses `Environment/ForestFir` (CM2-10W) and stays unchanged.

## HQ art (CM2-13a)
- Paths: `Buildings/{SalesTent,TimberPavilion,AlpineHut,MountainChalet}` (tier A, maxMeshParts 10); sources `assets/art/source/Buildings/<Tier>/` built with the shared `assets/art/source/Buildings/hq_common.py`, previews `assets/art/previews/Buildings/<Tier>.png`.
Archived detail (budgets, measured sizes, clearances): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.
- Tier H (CM2-HQART0): 8000 triangles / 16 MeshParts, allowed only on these four paths, quality rules of tier A; the HQART tasks switch each `asset.json` to H (maxTriangles Tent 5000, Pavilion 6000, Hut 7000, Chalet 8000, maxMeshParts 16).
- Attachments: `Entrance` at ground on the front floor edge of the counter opening or door, `Computer` on the desk top at the keyboard, in front of the monitor, all tiers (CM2-13D); 2.5 studs free in front, `Radio` at the radio. Colliders: unrotated `COL_` boxes, one body box on Hut and Chalet.
- Front = -Z after export, so wiring (CM2-13W) turns the model 180 degrees on plots 1-3 and 0 degrees on plots 4-6 to face the road. Wired by CM2-13W.
Archived detail (colliders, attachments, measured values, imports): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.
- Effect attachments (CM2-HQFX): `ChimneySmoke` (AlpineHut, MountainChalet) gets the client smoke `HqSmoke`; `WarmLight` (all four) gets the client `PointLight` `HqWarmLight`, no shadows. Both client-only, within `GameConfig.HqFx.Range` and quality >= 4 (0 = Automatic counts as full). Art without them shows nothing; new HQ art keeps these names.

## Lot props art (CM2-13b)
- Paths: `Props/{CheckoutCounter,ReceivingBay}` (tier A), `Props/TreeBundle` (tier B), `Environment/{FenceRail8,FenceRail6,FencePost}` (tier A since CM2-GATE); sources `assets/art/source/<artPath>/`, fence parts from `assets/art/source/Environment/fence_common.py`, previews `assets/art/previews/<artPath>.png`.
Archived detail (budgets, measured sizes, clearances): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.
- Fence layout: superseded by CM2-13W (below); FenceRail6 is not placed.
Archived detail (colliders, attachments, measured values, imports): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.

## Lot gate and fence (CM2-GATE)
- Paths: `Props/LotGate` and fence v3 `Environment/{FencePost,FenceRail8,FenceRail6}`, all tier A; sources `assets/art/source/<artPath>/`, shared parts (lantern post, rails, garland) in `assets/art/source/Environment/fence_common.py`, which LotGate also imports; previews `assets/art/previews/<artPath>.png`.
Archived detail (budgets, measured sizes, clearances): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.
Detail: `docs/archive/MODEL_INTEGRATION_2026-11-30.md`, same heading.
- Attachments (model space after export, read from the `.rbxm`): `SignFace` (0, 14.65, -0.16), `Light1` (4.1, 12.9, -0.9), `Light2` (-4.1, 12.9, -0.9). The names have no underscore: the pipeline name rule `^[A-Z][A-Za-z0-9]*$` (kit, exporter, `AssetSpec`) rejects `Light_1`. No Light objects in the models; GATEW adds the PointLights there.
- World (CM2-GATEW): `LotArtWorld`-style placement in `LotGateWorld`: pivot at lot (x 0, z 28 = `LotHalfDepth` 27 + `LotArt.GATE_OFFSET` 1.0) in the gap of the front fence (CM2-LOTLAY: `Placement.Gate` X 0, PostX 8.9), y = lot top - `FENCE_BASE_DROP` (map ground 0), front to the road (`LotArt.roadYaw`: 180 deg plots 1-3, 0 deg plots 4-6); Part fallback without art. Posts (1.5 x 1.5 at +-8.9) stand at x -9.65..-8.15 and 8.15..9.65, z 27.25..28.75, off the placeable lot; the front fence runs end at the post faces x ±9.65 (`Placement.Gate.PostHalf` 0.75). Lights: `Light1`/`Light2` get one `MapWorld.nightLight` each (`DayCycle.GateLight` range 12, brightness 1.2, tag `NightLight`, off on the server). The `SignFace` attachment carries a transparent `SignBoard` (9.0 x 2.2) with a SurfaceGui whose name label mirrors the lot sign (`LabelKind` "LotSignName", same `NameSource`). Constants `LotArt.PIECE_HALF` 0.45, `RAIL_BEHIND` 4.45, `RAIL_AHEAD` 3.95; `DecorFenceRadius` 5.5 still covers (4.47).
Archived detail (colliders, attachments, measured values, imports): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.

## Vehicle art (CM2-14)
- Paths: `Vehicles/{SupplierTruck,CustomerHatchback,CustomerWagon,CustomerSuv}` (tier A); sources `assets/art/source/Vehicles/<Name>/`, cars from the shared `assets/art/source/Vehicles/vehicle_common.py`, previews `assets/art/previews/Vehicles/<Name>.png`.
Archived detail (budgets, measured sizes, clearances): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.
- Colour variants: each car has one MeshPart `Paint` (palette `CarPaint`); CM2-14W (done) sets its `Color` from `CAR_COLORS` (3 bodies x 6 colours via `carStyle`). Tail lights sit on a dark surround so they read on a red car.
Archived detail (colliders, attachments, measured values, imports): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.

## Vehicle art in the world (CM2-14W)
- `src/shared/VehicleArt.lua` (data and maths) and `src/server/Services/VehicleWorld.lua` (`truck`, `car`, `cargoTop`, `loadCargo`, `unloadCargo`); `WorldService` wires them. Models carry `VehicleKind` (`Truck`/`Car`), `VehicleArtMode` (`Art`/`Primitive`) and `VehicleArtPath`; primitives stay the fallback and log `[ART]` once.
- Poses (pivot = footprint centre on the wheel plane): truck `DeliveryTruck` at lot (46, `bayDepth(i)`), start at depth 66, y road top 0.35 at the start and lane top 0.05 at the stop, cab (-Z) toward the road (`LotArt.roadYaw`: 180 deg plots 1-3, 0 deg plots 4-6). Parked car at the parking centre, y lot top 0.55 + 0.27 = 0.82, nose into the lot (0 deg plots 1-3, 180 deg plots 4-6); it drives in from the road at y 0.35. Durations and XZ paths unchanged.
Detail: `docs/archive/MODEL_INTEGRATION_2026-11-30.md`, same heading.
- `carStyle(n)`: `m = max(1, floor(n))`, colour `(m-1) % 6 + 1`, body `((m-1) + (m-1) // 6) % 3 + 1` = 18 looks (the backlog's "n mod 3" would give 6). Car art parts do not collide (`CanCollide`, `CanTouch` false); `Paint` takes `CAR_COLORS[colour]`.
- Label: art cars lift `CarNumber` by 1.6 so it sits where the primitive's did; label, `LoadOrder` prompt and reach check stay on `PrimaryPart` (`ArtRoot`).
- Cargo: the truck brings `cargoCount(arriving)` (0..9) `Props/TreeBundle` in a Model `Cargo` at `CargoAnchor` (bundles lie along X: six in a row, three on top, rise 1.0, spacing 1.2 along the bed), removed when it leaves. The roof tree rests on `cargoTop(car)` (`CargoAnchor`, else the primitive's `RoofRack` top, else the pivot plus a fallback), settled so the lowest part is 0.05 above it and welded (`RoofWeld`) to `PrimaryPart` (CM2-14WR); `WorldService.carCargoTop` exports it.

## Lot sign (CM2-G15)
- Lot sign (CM2-G15): Parts at lot (23, 23), KeepClear `Sign`; art may replace the parts but keeps `LotSign.Board` with `SignFront`, `SignBack`, `LikePrompt`.
- Decor fences at `Placement.DecorFences`; the art must fit within `DecorFenceRadius` of its centre.

## Map layout (CM2-10)
- Contract for CM2-10b, CM2-10c and CM2-10W (plan `docs/archive/plans/CM2-10a.md`). World frame, y up, road along X: road x -190..190, z -16..16, top 0.35; plot centres cx -110, 0, 110 at cz -75 (plots 1-3) or +75 (4-6); lot 80 x 54, top 0.55, world z = cz + facing x depth; lot depth -27..-75 reserved for 6 expansion levels x 8 (`BackDepthPerLevel` 8 since CM2-G9a).
- Keep-out boxes K per plot (z for plots 1-3, mirrored for 4-6); every map piece's footprint stays >= 3 away: Road x -190..190, z -16..16 (bridge, approach road and square join its ends); Lot x cx-40..cx+49, z -150..-48 (lot, fence, truck lane, bays, signs, decor fences, spawn, reserve); Cars x cx-26..cx+26, z -48..-16 (from `Placement.CarPark.Apron`, CM2-LOTLAY; CM2-PARK Amendment 1); Truck x cx+43..cx+49, z -48..-16.
- Parts (CM2-10W, no Roblox Terrain): ground x -560..560, z -380..380, top 0, split at the stream; stream channel x -236..-200 (bank wedges 6 wide), ice x -230..-206 top -3, full length; approach road x -560..-246, z -16..16, top 0.35; square x 190..280, z -45..45, top 0.35; sidewalks z 16..20 (both sides), top 0.45; gravel truck lanes; boundary walls.
Landmark, square, lamp, sign and mountain positions: `MapLayout`. Detail: `docs/archive/MODEL_INTEGRATION_2026-11-30.md`, same heading.
- Forest, reserve and gap trees: see "Forest wall (CM2-VIBE2)" (zones, reserve bands, walls and plot gaps since CM2-VIBE2, reserve and gaps reworked by CM2-VIBE2B; CM2-10W hides the reserve rows the current expansion level uses).
Archived detail (budgets, measured sizes, clearances): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.

## Map art (CM2-10a)
- Paths: `Buildings/CoveredBridge`, `Environment/VillageTree` (tier A, 4000 / 10); sources `assets/art/source/<artPath>/`, previews `assets/art/previews/<artPath>.png`.
Archived detail (colliders, attachments, measured values, imports): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.
- The game is unchanged; CM2-10W places both (fallback Parts until the PC-2 upload makes the `.rbxm`).

## Map art (CM2-10b)
- Paths: `Props/LeaderboardBoard`, `Buildings/VillageHouse` (tier A), `Props/SignBoard`, `Props/LampPost`, `Props/Bench` (tier B); sources `assets/art/source/<artPath>/`, previews `assets/art/previews/<artPath>.png`. Origin = footprint centre on the ground, front = -Z after export, centred (|min + max| <= 0.03).
Detail: `docs/archive/MODEL_INTEGRATION_2026-11-30.md`, same heading.
Archived detail (colliders, attachments, measured values, imports): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.
- VillageHouse walls are the single MeshPart `Paint` (FabricCream); CM2-10W recolours it per house. The game is unchanged; CM2-10W places the pieces (positions in "Map layout (CM2-10)").

## Map art (CM2-10c)
- Paths (all tier B): `Environment/ForestFir`, `Environment/ForestClusterA`, `Environment/ForestClusterB`, `Environment/RockCluster`, `Environment/MountainPeak`, `Environment/MountainRidge`; sources `assets/art/source/<artPath>/` (shared shapes `assets/art/source/Environment/map_common.py`), previews `assets/art/previews/<artPath>.png`. Origin = footprint centre on the ground.
Detail: `docs/archive/MODEL_INTEGRATION_2026-11-30.md`, same heading.
Archived detail (colliders, attachments, measured values, imports): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.
- The game is unchanged; CM2-10W places them (zones and counts in "Map layout (CM2-10)").

## Map in the world (CM2-10W)
- Modules: `src/shared/MapLayout.lua` (pure data and maths: pieces, seed 1010, zones, surfaces, walls, hide levels, `plan`), `src/server/Services/MapWorld.lua` (builds `ChristmasMarketWorld.Map`, `applyReserve`), wired by `WorldService.build`; `ArtLibrary.root(ReplicatedStorage)` picks the non-empty `ArtAssets` folder.
- `Map` folders: `Surfaces`, `Walls`, `Landmarks`, `Square`, `Street`, `Forest`, `Rocks`, `Mountains`, `Dressing`, `Infrastructure`, `Reserve` (`Plot_01..06` with `Row_1..4`). Each placed model carries `MapPiece = id`.
- Missing art: Part fallbacks for CoveredBridge, VillageTree, LeaderboardBoard, SignBoard, LampPost (`Lamp`, CM2-G12a), ForestFir, ForestClusterA, ForestClusterB (attribute `MapFallback`); VillageHouse, Bench, RockCluster, MountainPeak, MountainRidge are skipped. One `[ART]` warning per missing path.
- Night lights (CM2-G12a): every lamp and each plot's checkout and lot sign carry a `NightLight` PointLight tagged `NightLight`, off on the server.
- Reserve clusters vanish by row as the lot grows: hide levels {1, 2, 3, 4}, hidden rows at levels 0–6: 0, 1, 2, 3, 4, 4, 4; levels 5–6 grow onto open snow (`maxLevel` 6).
- HQ 1–4 use the CM2-13a art since CM2-13W; the Part primitives of the CM2-13a footprints are the fallback (`WorldService.applyHQVisual`; the model keeps the name `StarterSalesTent`, attributes `HqLevel` and `HqTier`). The lot fence `ProgressionVisuals.LotFence` (Parts, `Progression.fenceBoxes`) moves back with every lot level.
- Fallback only: HQ 1 tent art is scaled to fit KeepClear Stand minus `StandFitMargin` 0.1 (≈ 0.977; uniform `Model:ScaleTo`, attribute `FitScale` on `StarterSalesTent`; the primitive fallback tent is unchanged; CM2-G9a Amendment 1).
- For CM2-G12: `Map.Square.Board_<Key>` (`CashEarned`, `Reputation`, `HoursPlayed`, `RobuxSpent`) has attribute `LeaderboardKey`, the Part `Screen` (11 x 10, attribute `LeaderboardScreen`) and the Part `Title` with `TitleGui`. A direct art child BasePart named Screen or Title is renamed ScreenPanel/TitlePanel at build (CM2-G12b A1).
- Budget: the pieces total 586 models, 274160 triangles and 1852 MeshParts since CM2-VIBE2D (586 / 275920 / 1884 after CM2-VIBE2C; 573 / 269220 / 1832 after CM2-VIBE2B, 533 / 285540 / 1794 after CM2-VIBE2, 585 / 292980 / 1886 after CM2-VIBE3W; 302 / 149700 / 1051 in CM2-10W; the contract's 298 models left out the 4 benches). `workspace.StreamingEnabled` is true in both project files (the server owns the map; clients read only their own nearby plot).

## Forest wall (CM2-VIBE2)
Reserve rows, near walls, gap strips and far zones are built by `MapLayout` (`RESERVE_BANDS`, `GAP_SEED`, `gapStripIssues`, `ZONES`). Detail: `docs/archive/MODEL_INTEGRATION_2026-11-30.md`, same heading.
- Lot ground: palette key `LotStraw` (206, 172, 116, matte Sand) for `LotGround` and `LotExpansionPad`; the map snow surfaces stay.
- VIBE5 note: the gap strip needs `ForestFir.w x 1.7 <= 15`, so a new fir keeps w <= 8.82; the tests read `ART` w, l and h, so VIBE5 updates `ART` and keeps these bounds or re-plans the scales.

## Map dressing (CM2-10D)
- Paths (all tier B, plan `docs/archive/plans/CM2-10D.md`): `Props/SnowPileA` (drift), `Props/SnowPileB` (heap), `Props/Snowman`, `Props/Sled`, `Props/WoodStack`, `Props/FirBarrel`; sources `assets/art/source/<artPath>/`, previews `assets/art/previews/<artPath>.png`, `.rbxm` in `assets/art/rbxm/Props/` (asset IDs in each `asset.json`, version 2). Origin = footprint centre on the ground, front = -Z after export; no attachments, no lights.
Archived detail (colliders, attachments, measured values, imports): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.
- **Placement contract.** Entry (art, x, z, yaw) makes a north piece (x, z, yaw) and a south piece (x, -z, (yaw+180) % 360); ids `Dress_<nn>_N/_S`, nn 01-55 in order; y 0, scale 1, yaw as in "Map layout" (270 faces +X). A SnowPileA, B SnowPileB, SM Snowman, SL Sled, WS WoodStack, FB FirBarrel, L LampPost, BE Bench, F ForestFir.
Coordinates: `MapLayout.DRESSING`. Detail: `docs/archive/MODEL_INTEGRATION_2026-11-30.md`, same heading.
Archived detail (budgets, measured sizes, clearances): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.
- Reserved for CM2-10I: gaps x -58..-43 / 52..67 at z ±(21..38), x 162..190 at z ±(46..76), stream-plot zones.
- In the world (CM2-10DW): `MapLayout.DRESSING` holds the contract, pieces in `Map.Dressing`; Part fallbacks SnowPileA/B (`Pile`) and FirBarrel (`Barrel` + `Needles`); Snowman, Sled, WoodStack skipped without art. Map totals 412 models, 179260 triangles, 1335 MeshParts; NightLights 56.

## Village infrastructure (CM2-10I)
- Paths (plan `docs/archive/plans/CM2-10I.md`; tier B, VillageShop and FireStation tier A): `Props/SnowStake`, `Props/FireHydrant`, `Props/TrashBin`, `Props/UtilityBox`, `Props/MailboxCluster`, `Props/GuardRail`, `Props/UtilityPole`, `Props/RoadSignSpeed`, `Props/RoadSignDirection`, `Props/BusStop`, `Buildings/GarageShed`, `Buildings/VillageShop`, `Buildings/FireStation`; sources `assets/art/source/<artPath>/`, previews `assets/art/previews/<artPath>.png`, `.rbxm` in `assets/art/rbxm/` (asset IDs in each `asset.json`). Origin = footprint centre on the ground, front -Y in Blender (-Z after export); lights are attachments only (CM2-10IW adds them).
- **Placement contract.** Pair (code, x, z, yaw) makes `Infra_<nn>_N` (x, z, yaw) and `Infra_<nn>_S` (x, -z, (yaw+180) % 360); singles `Infra_<nn>`; y 0, scale 1, yaw as "Map layout". Codes: ST 1, HY 2, TB 3, UB 4, MB 5, GR 6, UP 7, RS 8, RD 9, BS 10, GS 11, VS 12, FS 13.
Coordinates: `MapLayout.INFRA_PAIRS` / `INFRA_SINGLES`. Detail: `docs/archive/MODEL_INTEGRATION_2026-11-30.md`, same heading.
- Wires (10IW): per side, poles 01->10 in order, WireA to WireA and WireB to WireB. Signs (10IW): RD top board = "Village Square" on N, "Bridge" on S, bottom the other; RS shows the limit. Lights: BusStop x2 + VillageShop = 3 (NightLights 56 -> 59 <= 66).
Archived detail (budgets, measured sizes, clearances): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.
Archived detail (colliders, attachments, measured values, imports): `docs/archive/MODEL_INTEGRATION_2026-11-28.md`, same heading.
- In the world (CM2-10IW): `MapLayout.INFRA_PAIRS` / `INFRA_SINGLES` hold the contract and the 77 pieces stand in `Map.Infrastructure` (ids `Infra_<nn>_N/_S`, singles `Infra_37..41`); Part fallbacks SnowStake (`Stake`), GuardRail (`Rail`), UtilityBox (`Box`) and UtilityPole (`Pole`, `CrossArm` with `WireA`/`WireB`), the other 9 paths are skipped without art. `MapLayout.wires()` gives 36 straight Beam wires (`WireABeam`/`WireBBeam`, parented to the `from` pole) between neighbouring poles. Sign text sits on a clear Part `SignText_<attachment>` in front of the art's attachments and follows the arrows: the top arrow of the art points model -X (west on the north sign), so the north board reads "Bridge" on top and "Village Square" below, the south board the reverse; the speed signs read "20". 3 new night lights (BusStop x2, VillageShop; `LIT_PATHS`). Map totals 489 models, 203580 triangles, 1572 MeshParts; NightLights 59.

## Greenery (CM2-VIBE3)
- Paths (plan `docs/archive/plans/CM2-VIBE3.md`, all tier B): `Environment/BushA`, `BushB`, `BushC`, `GrassTuftA`, `GrassTuftB`, `Stump`; sources `assets/art/source/<artPath>/` (bushes share `greenery_common.lobe()`), previews `assets/art/previews/<artPath>.png`, `.rbxm` in `assets/art/rbxm/Environment/` (asset IDs in each `asset.json`). Origin = footprint centre on the ground, front -Y in Blender (-Z after export); no attachments, no lights. Palette keys `BushGreen`, `BushGreenShade`, `GrassDry` (PROVISIONAL).
Slots, roadside: `LotArt.GREENERY` and `MapLayout.GREENERY` (CM2-VIBE3W values replace the VIBE3 contract). Detail: `docs/archive/MODEL_INTEGRATION_2026-11-30.md`, same heading.
- Totals: map 585 models / 292,980 triangles / 1,886 MeshParts; per lot 16 / 2,540 / 28; world 681 / 308,220 / 2,054. **Caps replaced: <= 310,000 triangles, <= 2,100 MeshParts, <= 700 models** (not the 136 / 23,560 / 260 of the archived VIBE3 contract, an estimate with 14 slots).
- String lights (CM2-VIBE3W): no model, Parts only. `LotFence.StringLights` (art branch): 5 bulbs per rail (`LotArt.railBulbs`, 5 x (25 + 2 x level)), 0.28 balls 1.2 apart at y 4.10 over the fence base, colours BulbWarm/Amber/Red/Green in turn; `LotGate.StringLights`: 13 bulbs at y 12.46 (`LotArt.gateBulbs`). Bulbs carry the `NightGlow` tag (SmoothPlastic by day, Neon at night through `DayNight.client.lua`) and never collide or cast shadows; the middle bulb of FrontLeft and FrontRight carries one night PointLight (range 8, brightness 0.8): 2 per lot whose `LotFence` holds `StringLights` (`#LitRuns`), at every level.

## Lush trees (CM2-VIBE5)
- Plan `docs/plans/CM2-VIBE5.md` incl. Amendment 1; 18 models rebuilt (asset.json v3, re-uploaded), budgets, heights, pivots, colliders, attachments (`TreeBase`, `Star`) and part names unchanged, so the world totals stay 308,220 tris / 2,054 MP / 681 models. Before renders `assets/art/previews/vibe5-before/`, after renders `assets/art/previews/<artPath>.png`.
- Forest and village (B1, `map_common.lush_fir`): 8 pointed tiers on one envelope cone (z0 0.10 x top, tier h 0.42 x (top - z0), rims on the envelope, random twist), `open_frustum` snow bands from 0.65 x s on the lower tiers and a pointed snow tip from f 0.55 on the top tier; `flat_y_tiers` turns the lowest tiers' flat side to +-Y. Keys `ForestNeedle`/`ForestNeedleShade` (firs, clusters), `NeedleLushDeep`/`Shade` (VillageTree, 8 tiers, star, bulbs and planter unchanged).
Detail: `docs/archive/MODEL_INTEGRATION_2026-11-30.md`, same heading.
- Sale trees (B2/B3, `tree_common.build`): tiers Small 8, Medium 9, Large 10 (specials 10); tier h 0.34 x crown (Noble 0.30), step = (crown - h)/(n - 1); one `NeedlesCore` cone (0.45 R, verts 8); snow band from (1 - snow) x s to s + `SNOW_OVER` 0.03; needles and snow cap only the top tier. Snow share: Douglas 0.27, Frasier 0.40, Noble 0.50, Blue 0.35, Frostcrown 0.24, Holly 0.32. Keys `NeedleLushGreen` (Douglas), `NeedleLushDeep` (Frasier), `NeedleLushSage` (Noble), `NeedleLushBlue` (Blue), `NeedleLushSilver` (Frostcrown), `NeedleLushHolly` (Hollyberry), each with its `Shade` key as the core.

## Lot and HQ art in the world (CM2-13W)
- Modules: `src/shared/LotArt.lua` (pure paths `Buildings/<tier.id>`, yaws, fence layout, bundle maths) and `src/server/Services/LotArtWorld.lua` (clones HQ, counter, bay, bundle and decor-fence art); `WorldService` and `LotFenceWorld` call them and keep today's primitive for every missing path (one `[ART]` warning per path).
- Road yaw: 180 degrees on plots 1-3 (facing +1), 0 degrees on plots 4-6; the art's front (-Z) then points at the road. HQ art sits on its footprint centre (-8, -4) at the lot top, shrunk uniformly only if it exceeds the footprint (`FitScale`).
- `CheckoutCounter.CounterBase` and `Receiving.Bay_<i>` keep size, position and children (prompt, label) and are invisible (`Transparency` 1) when art is present; the counter art holds `Checkout1` and `CashierStand` on the config path. The night light moves to the art's `Register` part when it has one, else `CounterBase`.
- Bundles: the `Props/TreeBundle` art in rows of three on the deck top (rise 1.0 per row, z step 1.2), at most 9; `Bundles.LotArtMode` "Art".
- Lot fence (CM2-LOTLAY): one model per `Progression.fenceBoxes` id (`Back`, `Left`, `FrontLeft`, `FrontRight`, `Right`) with `Segment_<k>` (`FenceRail8`) and `EndPost` (`FencePost`); line at x ±40.45, z 27.45 (road side) and z -(27 + 8 x level + 0.45), base on the ground (y 0), 27 + 2 x level pieces (Back 10 rails + post, Left 7 + level, FrontLeft 4, FrontRight 4 + post, Right = level). The road side is fenced except the gate gap x ±8.15 (centred), the left side runs the full depth, the right side (bays, truck lane) stays open. The sales counter stands at (-14, 16.5) in front of the HQ (queue L toward the gate, cashier at (-14, 14)).
- Decorative fences: none since CM2-LOTLAY (`Placement.DecorFences` is empty; the code path stays for later entries, a model `DecorFence` with one `Segment_1` and one `EndPost`, no fallback (missing art leaves no fence)).
- Parked car: stands at the `Placement.CarPark` spot of its space (x `X[space]`, depth 40), outside the front fence; the `Parking_<i>` pad is 8 x 0.9 x 12 with its top at the car wheel plane (y 0.82) and its foot in the map ground. Car park (CM2-PARK, quality tier B, `ParkingArt` specs built by `ParkingWorld`, Parts only; Amendment 1: two bays each side of the gate, spaces 1/3 left at x -13.5/-22.5, 2/4 right at 13.5/22.5, pads 7 x 12, the corridor x -10..10 in front of the gate stays free): each bay is an asphalt pad with white `LineL`/`LineR` (0.3 inside its edges) and a `Stop` wheel stop 0.01 above it; `CarPark_DriveL` (16 x 13 asphalt at x -18, top 0.02 below the pads) and, from 2 spaces, `CarPark_DriveR` (x 18) reach the road edge; `CarPark_Sign` is a blue board with a Part-built "P" readable from the road; `CarPark_Lamp_1/2` have a Neon `Head` with the night light. Sign and lamps stand at `CarPark.Fixtures`, inside the inflated gate-fence obstacles and fence-side of the pads. Only the bought spaces are drawn.
- Attributes: `StarterSalesTent.HqArtMode` / `HqArtPath`, `LotArtMode` ("Art" or "Primitive") on `CheckoutCounter`, `Bay_<i>`, `Bundles`, `DecorFence` and `LotFence`.

## Break area art (CM2-BREAKART)
- Art path `Props/BreakCampfire` (tier A, one Blender model: ground patch, stone-ring fire pit, logs, two benches, log stool; `ArtRoot` at identity). `StaffNpcWorld.syncBreakArea` clones it via `ArtLibrary` into the `BreakArea` model when the template has a descendant `Embers` BasePart and an `ArtRoot` attachment `Stool`; the model is turned about Y so the `Stool` attachment points at `GameConfig.Staff.BreakArea.Logs[1]`, moved to the break spot, every part Anchored, `CanTouch` off, collision group Structure; `Fire` and the one `PointLight` (Range 12, Brightness 1.2) sit on `Embers`; attribute `BreakArt = true`.
- Fallback: a missing or incomplete template builds today's procedural pad, ring, embers and seats (`buildProcedural`), same `Fire` and light. `GameConfig.Staff.BreakArea` is unchanged.

## Netting machine art (CM2-NET2)
- Paths (all uploaded, version 2): `Props/NettingMachineManual` (tier A, 5 MeshParts `Funnel`, `Rim`, `FunnelInside`, `NetRoll`, `Grip`; `Collider_Body` 4 x 4 x 3), `Props/NettingMachineElectric` (tier A, 10 MeshParts incl. `Motor`, `StatusLamp`, `Leds`; `Collider_Body` 4.0 x 4.2 x 4.8), `Props/NettingRack` (tier B, 4 MeshParts; `Collider_Rack` 8 x 1.0 x 1.8), `Props/TreeNet` (tier A, MeshParts `Strands`, `Ties`; no collider, so its MeshParts collide until NET1 turns that off). Sources `assets/art/source/Props/<name>/build.py`, previews `assets/art/previews/Props/<name>.png` and `<name>_front.png`.
- Orientation: model front = -Z (Blender -Y), so with `LotArt.roadYaw` the front faces the road and the back (+Z) the bays. Flow runs +Z to -Z. Blender x maps to Roblox -x.
- Attachments under `ArtRoot` (Roblox model space, read back from the `.rbxm`): Manual `Mouth` (0, 2.9, 1.45), `Exit` (0, 2.9, -1.25). Electric `InputRack` (0, 0, 3.9), `OutputRack` (0, 0, -3.9), `PathIn` (0, 1.6, 2.4), `PathOut` (0, 1.6, -2.4), `Lamp` (1.5, 4.95, -1.3). Rack `Slot1`..`Slot5` at y 1.0, z 0, x 3.2 / 1.6 / 0 / -1.6 / -3.2 (Slot1 on +x; the rail is at +z). TreeNet `NetBase` (0, 0, 0).
- NET1: `Props/NettingMachineManual` at Machine (36, 3), yaw `roadYaw`; `Collider_Body` is the `MachineBase`.
- NET1 (`applyNetLook`): squeeze the tree to 0.5 width (each BasePart's Size X/Z and its offset from the trunk axis), then clone `Props/TreeNet`, `ScaleTo(treeHeight / 10)`, `NetBase` on the tree foot; every net part CanCollide, CanQuery and CanTouch false, Massless. Not in the NET1 plan yet: needs a small NET1 amendment. Net strands are 0.05 studs (plan value); check the look from the play camera in the NET1 Studio test.
- NET4: `Props/NettingMachineElectric` centre (36, 5); with racks the layout spans lot x 32..40, z 0.2..9.8 (inside `BrowseNettingZone`); NET4 widens KeepClear `Netting` to z 0..10. Input rack: `Props/NettingRack` pivoted at `InputRack`, machine yaw; output rack at `OutputRack`, machine yaw + pi (rail on the far side, slot order reversed). Tree path: input slot -> `PathIn` -> `PathOut` -> output slot. `StatusLamp` and `Leds` are SmoothPlastic: NET4 sets Neon while working; `Motor` may shake. Rack trees are shown squeezed (1.6 spacing). Wired (CM2-NET4): `NettingWorld.machine(plot, ctx, true)`, `Collider_Body` -> `MachineBase`, `Collider_Rack` -> `RackBase` with the `DropTree` prompt on the input rack; without art a 4 x 4.2 x 4.8 primitive and 8 x 1 x 1.8 Part racks with the same attachments; `NettingFx.client.lua` moves `MachineTree` from `PathIn` to `PathOut` and shakes `Motor`.

## Decor art (CM2-DECO2a)
- Paths (all uploaded, tier A, 8 MeshParts each, version 2 after upload): `Decor/MarketGiftPile` (envelope 4 x 4 x 3, 904 triangles, asset 74726827112259), `Decor/MarketSnowyBench` (6 x 3 x 4, 736 triangles, asset 93514196972275), `Decor/MarketFirewoodStack` (5 x 3 x 4, 1412 triangles, asset 79191410914264). Envelope = X x Z x height in studs. Sources `assets/art/source/Decor/<id>/build.py`, previews `assets/art/previews/Decor/<id>.png` and `<id>_front.png`.
- Contract: `ArtRoot` at identity = footprint centre on the ground; the whole model (snow and bows included) stays inside the envelope; one collider `Collider_Body`, no attachments; no light objects, `Glow` (firewood lantern, `LightWarm`) is the only Neon part. Front = -Z (Blender -Y); Blender x maps to Roblox -x.
- `Collider_Body` read back from the `.rbxm` (Roblox X x Y x Z, centre): GiftPile 3.6 x 2.2 x 3.4 at (0, 1.1, 0); SnowyBench 6.0 x 3.8 x 1.8 at (0, 1.9, 0.05); FirewoodStack 4.4 x 3.4 x 1.6 at (0, 1.7, 0).
- Mesh bounds read back (Roblox x / y / z): GiftPile -1.99..1.92 / 0..2.59 / -1.77..1.97; SnowyBench -2.90..2.90 / 0..3.82 / -0.90..0.80 (sitter faces -Z); FirewoodStack -2.45..2.45 / 0..3.79 / -1.45..1.13.
- DECO3: place `ArtRoot` at the decor cell centre on the ground, yaw as the cell sets it; every part Anchored; `LightWarm` stays Neon. Not wired yet (shop stays off until DECO3); the Studio look check on a lot runs in DECO3's Studio playtest.

## Decor art (CM2-DECO2b)
- Paths (all uploaded, tier A, version 2 after upload): `Decor/MarketSkateSign` (envelope 3 x 2 x 8, 620 triangles, 9 MeshParts, asset 119832487363137), `Decor/MarketSantaMailbox` (3 x 3 x 6, 656 triangles, 9 MeshParts, asset 74175219458526), `Decor/MarketLanternRow` (10 x 2 x 7, 2816 triangles, 8 MeshParts, asset 110936249409800). Budgets 1400 / 1400 / 3000 triangles. Envelope = X x Z x height in studs. Sources `assets/art/source/Decor/<id>/build.py`, previews `assets/art/previews/Decor/<id>.png` and `<id>_front.png`.
- Contract: as DECO2a (`ArtRoot` at identity = footprint centre on the ground, whole model inside the envelope, one collider `Collider_Body`, no attachments, no light objects). Neon: only `LightWarm`, i.e. the mailbox side-lantern `Glow` and the row's lantern `Glow` (the row's string-light bulbs share the `LightWarm` key and are merged into that `Glow` MeshPart); the skate sign has no Neon. Front = -Z (Blender -Y); Blender x maps to Roblox -x. The skate sign's picture (two skates, no letters) faces -Z.
- `Collider_Body` read back from the `.rbxm` (Roblox X x Y x Z, centre): SkateSign 2.8 x 7.8 x 1.8 at (0, 3.9, 0); SantaMailbox 2.0 x 5.3 x 1.6 at (0, 2.65, 0); LanternRow 9.4 x 6.8 x 1.4 at (0, 3.4, 0.1).
- Mesh bounds read back (Roblox x / y / z): SkateSign -1.35..1.40 / 0..7.84 / -0.95..0.75 (post on Roblox +x, ice patch in front); SantaMailbox -1.35..1.26 / 0..5.25 / -0.88..0.88; LanternRow -4.70..4.70 / 0..6.83 / -0.38..0.85.
- DECO3: placement as DECO2a. Not wired yet; the Studio look check on a lot runs in DECO3's Studio playtest.

## Decor art (CM2-DECO2c)
- Paths (all uploaded, tier A, version 2 after upload): `Decor/MarketLightArch` (String-Light Arch, envelope 10 x 3 x 12, 2188 triangles, 9 MeshParts, asset 135611573989757), `Decor/MarketCarouselHorse` (Carousel Horse, 4 x 6 x 8, 1464 triangles, 9 MeshParts, asset 116476502981440), `Decor/MarketChristmasPyramid` (Christmas Pyramid, 6 x 6 x 12, 2320 triangles, 10 MeshParts, asset 96264278192194). Budgets 2800 / 2000 / 3200 triangles. Envelope = X x Z x height in studs. Sources `assets/art/source/Decor/<id>/build.py`, previews `assets/art/previews/Decor/<id>.png` and `<id>_front.png`.
- Contract: as DECO2a (`ArtRoot` at identity = footprint centre on the ground, whole model inside the envelope, one collider `Collider_Body`, no attachments, no light objects). Neon: only `LightWarm`, i.e. the arch's and the carousel canopy's `Lights` bulbs and the pyramid's candle `Flames`. All three are static: the pyramid rotor and the carousel do not turn. Front = -Z (Blender -Y); Blender x maps to Roblox -x. The arch's garland, lights, bow and star face -Z; the horse's head points to -Z.
- `Collider_Body` read back from the `.rbxm` (Roblox X x Y x Z, centre): LightArch 9.6 x 11.2 x 1.4 at (0, 5.6, 0); CarouselHorse 3.8 x 7.8 x 4.8 at (0, 3.9, -0.2); ChristmasPyramid 5.6 x 11.6 x 5.6 at (0, 5.8, 0).
- Mesh bounds read back (Roblox x / y / z): LightArch -4.90..4.90 / 0..11.90 / -1.29..0.60 (firs in front of the pillar feet); CarouselHorse -1.86..1.86 / 0..7.94 / -2.53..1.95; ChristmasPyramid -2.68..2.68 / 0..11.75 / -2.68..2.68.
- DECO3: placement as DECO2a. The arch's 8.0-stud inner opening (pillar faces at x ±4.0) and 9.35-stud clearance under the bell leave room to walk through, but `Collider_Body` is one solid box (as the plan sets), so the arch blocks walking through until a later task splits the collider. Not wired yet; the Studio look check on a lot runs in DECO3's Studio playtest.

## Cocoa machine art (CM2-DECO2d)
- Paths (both uploaded, version 2 after upload): `Decor/CocoaMachine` (Cocoa Machine, tier A, envelope X 4 x Z 6 x height 7, 1172 triangles, 10 MeshParts, budget 2000 / 10, asset 111798077711898), `Props/CocoaCup` (Cocoa Cup, tier B, envelope 0.5 x 0.5 x 0.6, 168 triangles, 2 MeshParts `Cup`, `Sleeve`, budget 200 / 2, asset 134086181476217). Sources `assets/art/source/Decor/CocoaMachine/build.py` (seed 66) and `assets/art/source/Props/CocoaCup/build.py` (seed 67); previews `assets/art/previews/Decor/CocoaMachine.png` and `CocoaMachine_front.png`, `assets/art/previews/Props/CocoaCup.png`.
- Contract (CM2-COCOA1 "DECO2d model contract"): machine `ArtRoot` at identity = footprint centre on the ground; cabinet on z 0..3, snowy standing mat on z -3..0 (top y 0.19, outside the collider, so customers stand on it); one collider `Collider_Body`; no light objects. Neon: only `Glow` (the lit front panel, `LightWarm`). Front = -Z (Blender -Y); Blender x maps to Roblox -x. The lit panel (mug with steam), the cup nook with a cup under a gold nozzle, the keypad (Roblox -x) and the coin plate (Roblox +x) face -Z. Static: no steam particles, no animation. Cup `ArtRoot` = cup bottom centre, no collider.
- `Collider_Body` read back from the `.rbxm` (Roblox X x Y x Z, centre): 3.6 x 6.6 x 2.6 at (0, 3.3, 1.6), i.e. x -1.8..1.8, z 0.3..2.9 (cabinet only).
- Mesh bounds read back (Roblox x / y / z): CocoaMachine -1.85..1.85 / 0..6.80 / -2.80..2.95; CocoaCup -0.24..0.24 / 0..0.58 / -0.24..0.24.
- Attachments under `ArtRoot` read back (Roblox model space): `CupSpot` (0, 0, -1.5) on the mat where the customer stands (= `StandOffset`), `Dispenser` (0, 3.2, 0.1) at the nook; cup `Grip` (0, 0.3, 0).
- Collision: the machine's MeshParts are CanCollide false (it has `Collider_Body`). The cup has no collider, so Normalize leaves its MeshParts CanCollide, CanQuery and CanTouch true: COCOA1 `holdCup` must set CanCollide, CanQuery and CanTouch false and Massless true on every cloned cup part.
- COCOA1 / DECO3: place the machine `ArtRoot` at the cell centre on the ground with the cell's yaw; every part Anchored; `Glow` stays Neon. Not wired yet; the Studio look check runs in COCOA1's Studio playtest (step 96 (g)).

## Decor art (CM2-DECO4a)
- Paths (all uploaded, tier A, version 2 after upload): `Decor/AdventWreath` (Door Wreath, 748 triangles, 9 MeshParts, asset 118938209098831), `Decor/AdventStarLantern` (Star Lantern, 604, 9, asset 87814880319153), `Decor/AdventCandyLamp` (Candy Cane Lamp, 920, 7, asset 92655091709771), `Decor/AdventSnowman` (Little Snowman, 666, 8, asset 134228144336427), `Decor/AdventGingerbreadHut` (Gingerbread Hut, 1092, 10, asset 110907414391137), `Decor/AdventReindeerSleigh` (Reindeer Sleigh, 1168, 9, asset 86349980755811). Budgets 1400 / 1600 / 1400 / 1600 / 2400 / 2400 triangles, 10 MeshParts. Sources `assets/art/source/Decor/<id>/build.py` (seeds 50-55), previews `assets/art/previews/Decor/<id>.png` and `<id>_front.png`.
- DECO3 envelopes (X x Z x H, studs, binding): AdventWreath 3 x 2 x 5, AdventStarLantern 3 x 3 x 8, AdventCandyLamp 3 x 2 x 8, AdventSnowman 3 x 3 x 4, AdventGingerbreadHut 5 x 5 x 5, AdventReindeerSleigh 3 x 10 x 6.
- Contract: as DECO2a (`ArtRoot` at identity = footprint centre on the ground, whole model inside the envelope, one collider `Collider_Body`, no attachments, no light objects). Neon: only `LightWarm`, i.e. the wreath `Lights` bulbs, the hanging star's `Star` spikes, and the `Glow` parts of the candy-cane lantern, the snowman's lantern, the hut windows and the sleigh lantern; the reindeer's red `Nose` is not Neon. All six are static. Front = -Z (Blender -Y); Blender x maps to Roblox -x. The wreath, the snowman's face and the hut's gable and door face -Z; the reindeer stands on the -Z half and pulls the sleigh on the +Z half.
- `Collider_Body` read back from the `.rbxm` (Roblox X x Y x Z, centre): AdventWreath 2.8 x 4.7 x 1.6 at (0, 2.35, 0); AdventStarLantern 2.8 x 7.2 x 2.0 at (0.05, 3.6, 0); AdventCandyLamp 2.0 x 7.1 x 0.9 at (0.1, 3.55, 0); AdventSnowman 2.0 x 3.7 x 1.9 at (0, 1.85, -0.05); AdventGingerbreadHut 4.0 x 4.4 x 3.6 at (0, 2.2, 0); AdventReindeerSleigh 2.6 x 5.0 x 9.4 at (0, 2.5, -0.12).
- Mesh bounds read back (Roblox x / y / z): AdventWreath -1.40..1.40 / 0..4.72 / -0.80..0.80; AdventStarLantern -1.40..1.43 / 0..7.25 / -1.00..1.04 (post on Roblox +x, star hangs on -x); AdventCandyLamp -1.10..1.08 / 0..7.13 / -0.50..0.48; AdventSnowman -1.48..1.48 / 0..3.71 / -1.13..0.95; AdventGingerbreadHut -2.30..2.40 / 0..4.62 / -2.30..2.40; AdventReindeerSleigh -1.28..1.28 / 0..5.10 / -4.82..4.60.
- Deviations from the plan values (closing gaps found in the renders): wreath door 4.08 tall at z 2.32 and frame posts 4.06 (embedded into the lintel), wreath bow tails splay outward (+x tail r(0, -15, 0)); snowman scarf tail r(-24, 0, -10) at y -0.76 with the stripes on the tilted tail (the plan's r(8, 0, -10) at y -0.7 buried it in the torso); hut ridge candy at z 4.2 and chimney 1.5 tall at z 3.75 (top unchanged, it floated over the roof); sleigh struts 0.52 tall at z 0.40.
- DECO3: placement as DECO2a. Not wired yet; the Studio look check on a lot runs in DECO3's Studio playtest.

## Decor art (CM2-DECO4b)
- Paths (all uploaded, tier A, version 2 after upload): `Decor/CandleArch` (Candle Arch, 1298 triangles, 9 MeshParts, asset 91141131658151), `Decor/CandleLanternPost` (Lantern Post, 468, 7, asset 135008796852394), `Decor/CandleWreathStand` (Advent Wreath Stand, 936, 9, asset 94966700362731), `Decor/CandleMiniFir` (Little Candlelight Fir, 1280, 9, asset 91874698133796), `Decor/CandleStarSled` (Star Sled, 970, 8, asset 70461201821555). Budgets 2000 / 1400 / 1600 / 1800 / 1600 triangles, 10 MeshParts. Sources `assets/art/source/Decor/<id>/build.py` (seeds 56-60), previews `assets/art/previews/Decor/<id>.png` and `<id>_front.png`.
- DECO3 envelopes (X x Z x H, studs, binding): CandleArch 6 x 2 x 4, CandleLanternPost 2 x 2 x 8, CandleWreathStand 3 x 3 x 4, CandleMiniFir 3 x 3 x 6, CandleStarSled 3 x 5 x 5.
- Contract: as DECO2a (`ArtRoot` at identity = footprint centre on the ground, whole model inside the envelope, one collider `Collider_Body`, no attachments, no light objects). Neon: only `LightWarm`, i.e. the arch's `Flames` (candle flames and village windows), the post's `Glow` (top lantern and foot lantern), the wreath's single lit `Flame` (1st Advent), the fir's candle `Flames` and the sled's `Lights` (star bulbs and candle flames). All five are static (no flicker). Front = -Z (Blender -Y); Blender x maps to Roblox -x. The arch and its village, the post's bow, the wreath's gold bow and the sled's star face -Z; the sled's curled runners and pull rope point to -Z.
- `Collider_Body` read back from the `.rbxm` (Roblox X x Y x Z, centre): CandleArch 5.6 x 3.8 x 1.2 at (0, 1.9, 0); CandleLanternPost 1.2 x 7.8 x 1.2 at (0, 3.9, 0); CandleWreathStand 2.2 x 3.4 x 2.2 at (0, 1.7, 0); CandleMiniFir 2.4 x 5.8 x 2.4 at (0, 2.9, 0); CandleStarSled 2.4 x 4.1 x 4.5 at (0, 2.05, -0.15).
- Mesh bounds read back (Roblox x / y / z): CandleArch -2.80..2.80 / 0..3.80 / -0.60..0.60; CandleLanternPost -0.95..0.95 / 0..7.84 / -0.95..0.95 (foot lantern on Roblox -x, -z); CandleWreathStand -1.40..1.40 / 0..3.40 / -1.40..1.40; CandleMiniFir -1.20..1.11 / 0..5.83 / -1.18..1.18 (gift on Roblox -x, -z); CandleStarSled -1.19..1.19 / 0..4.05 / -2.44..2.10.
- Deviations from the plan values (closing gaps found in the renders): arch segments 0.92 long (0.85 left V-notches on the outer edge); wreath berries at z 2.5 (2.58 floated over the needle balls), lit flame at z 3.27 (3.28 left it 0.005 above the candle top), bow tails splay outward (+x tail r(0, -15, 0)) as on the DECO4a wreath; sled struts 0.52 tall at z 0.40 (top embedded into the bevelled slats).
- DECO3: placement as DECO2a. Not wired yet; the Studio look check on a lot runs in DECO3's Studio playtest.

## Decor art (CM2-DECO4c)
- Paths (all uploaded, tier A, version 2 after upload): `Decor/FrostSnowflakeArch` (Snowflake Arch, 1138 triangles, 6 MeshParts, asset 120009037173091), `Decor/FrostIceLantern` (Ice Lantern, 510, 4, asset 132053597604817), `Decor/FrostIgloo` (Little Igloo, 786, 7, asset 105685426518491), `Decor/FrostPolarBear` (Polar Bear, 912, 6, asset 75758427700187), `Decor/FrostCrystalFir` (Frosted Fir, 1040, 7, asset 126675019114838). Budgets 2000 / 1400 / 2000 / 1800 / 1800 triangles, 10 MeshParts. Sources `assets/art/source/Decor/<id>/build.py` (seeds 61-65), previews `assets/art/previews/Decor/<id>.png` and `<id>_front.png`.
- DECO3 envelopes (X x Z x H, studs, binding): FrostSnowflakeArch 6 x 2 x 6, FrostIceLantern 2 x 2 x 6, FrostIgloo 5 x 5 x 3, FrostPolarBear 3 x 5 x 3, FrostCrystalFir 3 x 3 x 7.
- Contract: as DECO2a (`ArtRoot` at identity = footprint centre on the ground, whole model inside the envelope, one collider `Collider_Body`, no attachments, no light objects). Frost palette from existing keys only (`GlassBlue`, `SnowWhite`, `SnowShade`, `NeedleSilver`, `NeedleBlue`, `StoneGray`, `MetalDark`, `FabricCream`, `BarkBrown`, `LightWarm`). Neon: only `LightWarm`, i.e. the arch's flake-tip `Lights`, the lantern's `Glow` (core and flame), the igloo window `Glow`, the bear's foot-lantern `Glow` and the fir's `Lights` bulbs. All five are static (no flicker). Front = -Z (Blender -Y); Blender x maps to Roblox -x. The arch and its snowflake, the lantern's icicles, the igloo tunnel and door, the bear's head and the fir's gift face -Z.
- `Collider_Body` read back from the `.rbxm` (Roblox X x Y x Z, centre): FrostSnowflakeArch 5.6 x 5.5 x 1.2 at (0, 2.75, 0); FrostIceLantern 1.3 x 5.1 x 1.3 at (0, 2.55, 0); FrostIgloo 4.0 x 2.1 x 4.4 at (0, 1.05, -0.2); FrostPolarBear 2.6 x 2.6 x 4.8 at (0, 1.3, -0.1); FrostCrystalFir 2.6 x 6.9 x 2.6 at (0, 3.45, 0).
- Mesh bounds read back (Roblox x / y / z): FrostSnowflakeArch -2.80..2.80 / 0..5.50 / -0.60..0.60; FrostIceLantern -0.95..0.95 / 0..5.10 / -0.95..0.95; FrostIgloo -2.40..2.40 / 0..2.10 / -2.49..2.40 (window and fir on Roblox +x, ice blocks on -x); FrostPolarBear -1.30..1.30 / 0..2.56 / -2.45..2.22 (foot lantern on Roblox -x, -z); FrostCrystalFir -1.29..1.24 / 0..6.90 / -1.30..1.23 (gift on Roblox -x, -z).
- Deviations from the plan values (closing gaps found in the renders): igloo window at R 1.76 tilted to the dome slope (rot rd of (cos 240, sin 240, 0.55); the upright disc at R 1.78 buried its lower edge and floated its upper edge off the dome); bear foot lantern at (0.9, -1.5) (at (1.0, -1.7) its base hung over the snow edges above the floe).
- DECO3: placement as DECO2a. Not wired yet; the Studio look check on a lot runs in DECO3's Studio playtest.

## CC0 removal (CM2-44)
- `AssetCatalog` and every CC0 template are removed; HQ level 1 without art falls back to the Part `StarterSalesTent`.
- `ReplicatedStorage.ArtAssets` in the place holds only Models with `ArtSource` "blender" (Rojo keeps unknown instances, so CC0 templates were deleted in Studio once).
