# CM2-PEDS — Passers-by on the village sidewalks

Planner `planner`; implementer `implementer-high`; pipeline `cm2-task`. Everything is decided; anything missing → stop and report.

## Goal
Villagers stroll along the main-street sidewalks and around the square. Client-side scenery only: no economy effect, never on a lot, car bay or delivery lane, no collisions.

## Source of truth
PRODUCT_SPEC "20 decorations" Addendum 3 (a); DECISION_LOG Addendum 3 (a) rulings; backlog CM2-PEDS (a)–(c).
**Planner ruling:** `CreateHumanoidModelFromDescription` is server-only, so the server builds 4 static **template rigs** once into `ReplicatedStorage.PassersbyTemplates` (no logic, replicated once). Each client clones and animates its own walkers. No server walkers, no remote.

## Implementer tier
Tier: M. Reason: NPC path logic and a client animation loop across shared, server and client; no saves, money or remotes.

## Skill checks
- npc-ai: presentation-only NPCs on the client; no PathfindingService and no per-frame raycasts (fixed polylines). All clones in one folder; cleanup disconnects and destroys it.
- performance: one Heartbeat for all walkers, dt ≤ 0.1; no pivot beyond `CullDistance` from the camera (time still advances); no per-frame allocation beyond the CFrame.
- streaming: client-created walkers never stream out; ground height comes from config.
- performance: soak gate = server frame ≤ 16 ms; client FPS report-only.
- luau/architecture: `--!strict`; pure logic in `src/shared`; Roblox calls only in the client script and server module.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | `GameConfig.Passersby` table (after `GameConfig.Storm`) |
| `src/shared/Passersby.lua` | New | Pure paths, count, assignment, stepping, pose |
| `src/server/Services/PassersbyTemplates.lua` | New | Builds and destroys the template folder |
| `src/server/main.server.lua` | Change | `build()` after `NpcAvatar.registerCollisionGroups()`; `shutdown()` in BindToClose after `staff:shutdown()` |
| `src/client/Passersby.client.lua` | New | Clones, animates and moves the walkers |
| `tests/headless/run.luau` | Change | Module map: `Passersby = "src/shared/Passersby.lua"` |
| `tests/studio/Cases/Passersby_Test.lua` | New | 8 tests (below) |
| `tests/studio/Playtest/Steps/Passersby.lua` | New | Step `95 PEDS_TEMPLATES` |
| `tests/studio/Playtest/RunPlaytest.lua` | Change | Installer list: `"Passersby", -- CM2-PEDS` after `"Netting"` |
| `docs/TEST_PLAN.md`, `docs/TECHNICAL_ARCHITECTURE.md` | Change | One line each: step 95; walkers and templates |

## Data and config
`GameConfig.Passersby` (PROVISIONAL; MaxCount, LowQualityCount and WalkSpeed come from DECISION_LOG):
```
Enabled = true, MaxCount = 6, LowQualityCount = 3, LowQualityBelow = 4, -- 1 <= q < 4 -> low, as Snow
WalkSpeed = 6, EndPauseSeconds = 2, TemplateCount = 4, LookSeeds = { 101, 202, 303, 404 },
SidewalkZ = 18, SidewalkY = 0.45, -- sidewalk slabs z 16-20, top 0.45
SpanX = 188, Clearance = 2, MinPathLength = 20, WalkerHalfWidth = 1, CullDistance = 300,
Square = { y = 0.35, points = { {x=214,z=28}, {x=256,z=28}, {x=256,z=-28}, {x=214,z=-28} } }, -- closed loop
Order = { "Square", "N2", "S3", "N4", "S1", "N3", "S2", "N1", "S4" },
```

No save fields, remotes or Localization keys.

## Steps
1. **`Passersby.lua`** (requires GameConfig and MapLayout). Types: `Point = {x: number, z: number}`; `Path = {id: string, points: {Point}, loop: boolean, y: number}`; `Walker = {pathId: string, distance: number, direction: number, pause: number}`.
   - `Passersby.paths(): {Path}` (cached). For each side (z = −SidewalkZ, ids `S1..`; z = +SidewalkZ, ids `N1..`), start from [−SpanX, SpanX] and subtract the x range of every `MapLayout.keepOut()` box except `"Road"` whose z range contains the line. Inflate both ranges by `Clearance` first. Keep the pieces ≥ `MinPathLength`, west to east, as 2-point paths (`loop = false`, `y = SidewalkY`). Expected on both sides: [−188,−138], [−59,−28], [51,82], [161,188]. Then append `Square` (`loop = true`). Order: S1–S4, N1–N4, Square.
   - `Passersby.length(path): number`. Polyline length; a loop adds its closing edge.
   - `Passersby.countFor(qualityLevel: number): number` → `LowQualityCount` if 1 ≤ q < `LowQualityBelow`, else `MaxCount` (0 = Automatic).
   - `Passersby.assign(count: number): {string}` → the first `math.clamp(count, 0, #Order)` ids of `Order`.
   - `Passersby.start(index: number, path: Path): Walker`. `distance = length * ((index * 0.37) % 1)`, `direction = index % 2 == 0 and -1 or 1`, `pause = 0`.
   - `Passersby.step(w: Walker, path: Path, dt: number): Walker` (mutates and returns `w`).
     - While `pause > 0`: subtract dt, clamp at 0, and do not move.
     - Loop path: `distance = (distance + WalkSpeed*dt) % length`.
     - Open path: add `direction*WalkSpeed*dt`. On reaching 0 or `length`, clamp there, flip `direction` and set `pause = EndPauseSeconds`. Leftover time is dropped.
   - `Passersby.pose(w: Walker, path: Path): (number, number, number, number, boolean)`. Returns x, z, a unit heading (hx, hz) in the direction of travel, and `walking = w.pause <= 0`.
2. **`PassersbyTemplates.lua`** (server, Roblox-only).
   - `build(): Folder?`: returns nil when `Enabled` is false. Otherwise creates the Folder `PassersbyTemplates` in ReplicatedStorage. For i = 1..TemplateCount: `NpcAvatar.build(NpcLook.forVisit(LookSeeds[i]))`; on nil, warn once `[ChristmasMarket2] PassersbyTemplateFailed` and skip. Name `Passerby_<i>`; every BasePart gets CanCollide, CanTouch, CanQuery and CastShadow false and `Anchored = (Name == "HumanoidRootPart")`; PrimaryPart = root; `Humanoid.EvaluateStateMachine = false`. Parent the model to the folder.
   - `shutdown()`: destroys the folder.
3. **`Passersby.client.lua`**
   - If `Enabled` is false, return. `WaitForChild("PassersbyTemplates", 30)`; on nil, warn `[ChristmasMarket2] PassersbyTemplatesMissing` and return. Sort the templates by name. Create the Folder `PassersbyLocal` in Workspace.
   - **Spawn walker k:** clone template `((k-1) % n) + 1` into the folder; compute `rootY = path.y + humanoid.HipHeight + root.Size.Y/2` once. Load Looped walk and idle tracks (`GameConfig.Customers.Npc.Animations`) in a pcall; on failure, warn once `[ChristmasMarket2] PassersbyAnimationFailed` and let the walker glide. State: `Passersby.start(k, path)`.
   - **`apply()`** (at start and on `SavedQualityLevel` change): `assign(countFor(UserGameSettings.SavedQualityLevel.Value))`; spawn the missing walkers, destroy the surplus from the end.
   - **One Heartbeat:** `dt = math.min(dt, 0.1)`, then `step` and `pose` each walker. Swap walk and idle only when `walking` changes (fade 0.2). If the camera is within `CullDistance`, call `PivotTo(CFrame.lookAt(p, p + Vector3.new(hx, 0, hz)))` with `p = (x, rootY, z)`.
   - **Cleanup:** on `script.Destroying`, disconnect everything and destroy `PassersbyLocal`.
4. **`main.server.lua`**: wire `build()` and `shutdown()` as in Files.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| Passersby_Test.lua | config values | Every scalar key equals the table above; `#LookSeeds == TemplateCount`; `#Order == 9` and the Order ids are unique |
| | count by quality | countFor 0→6, 1→3, 3→3, 4→6, 10→6 |
| | path layout | 9 ids in order S1–S4, N1–N4, Square; S/N x ends as in step 1; z ±18; lengths ≥ 20; Square loop, length 196 |
| | clear of keep-out | Every segment (loop closing edge included) passes `NpcPath.segmentClear` against all `MapLayout.keepOut()` boxes, inflated by 1 |
| | clear of props and lanes | Same against `MapLayout.footprint` of every `MapLayout.pieces()` entry and the `TruckLane_*` surfaces, inflated by 1 |
| | assign order | assign(3) = Square, N2, S3; assign(6) is 6 distinct ids; assign(−1) = {}; assign(99) has 9 |
| | ping-pong with pause | S2 (length 31), walker {distance 0, direction 1, pause 0}: step 6 s → distance 31 (clamped), direction −1, pause 2; step 1 s → still 31, pause 1; step 1 s → 31, pause 0; step 1 s → 25 |
| | loop wraps and heading | Square: distance 190, then step 2 s → (190+12) % 196 = 6; pose at 6 is (220, 28) with heading (1, 0); `walking` is true |

Expected count: 1253 + 8 = **1261** passed/run.

## Playtest (Studio, via playtester)
Now: world wiring. Run the smoke run with `only = {"95"}`, then the full run, then the soak.
1. `95 PEDS_TEMPLATES` (needs none; server side). `ReplicatedStorage.PassersbyTemplates` holds 4 Models `Passerby_1..4`. Each has a Humanoid with `EvaluateStateMachine` false, and a HumanoidRootPart as PrimaryPart that is Anchored. Every BasePart has `CanCollide`, `CanTouch` and `CanQuery` false. Workspace (server) has no descendant named `PassersbyLocal` and no Model named `Passerby_*`.
2. Client (Play, client context): `#workspace.PassersbyLocal:GetChildren()` is 6 at quality Automatic, 3 at quality 2 and 6 at quality 10 (restore afterwards). Every root has 16 ≤ |z| ≤ 20 and |x| ≤ 190, or lies in x 214..256, z −28..28. One screenshot along the road: walkers on the sidewalk, none on a lot. If the MCP has no client context: screenshot only, count BLOCKED.
3. Full run PASS. Soak PASS with the existing gates (server ≤ 16 ms). Record min and mean FPS next to the previous RC soak values in PROGRESS; this is report-only.

## Acceptance
- `lune run tools/check.luau` PASS; tests 1261/1261; rojo build OK.
- (a) Client walkers on the 9 paths: 6 (3 at quality 1–3), speed 6. No server walkers, remote or economy effect; no diff in the Company*, Customer* or Save* services.
- (b) Headless: the paths stay off lots, bays, the delivery lane, the road and props. Step 95: templates do not collide.
- (c) Step 95, the client check and screenshot, the full run and the soak (FPS recorded) PASS.

## Out of scope
Approach road, bridge, crossing bays; reacting to players, storm or time of day; new avatar art (customer look palette reused).
