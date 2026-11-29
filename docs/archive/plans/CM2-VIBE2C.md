# CM2-VIBE2C — Natural far and back forest (no planted grid)

Written by: `planner` (Opus 5.5). Implemented by: `implementer-high`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The forest behind and beside the lots (WallBack, WallWest/East, gap strips, far zones) reads as natural forest: mixed art, free turn, varied heights and depth, uneven pitch. Nothing else changes.

## Source of truth
Owner, 2026-11-29 00:34, Studio screenshot after 16cf927: "Die Bäume stehen immer noch so hässlich da". Cause found: `WallBack` = 12 ClusterA on a fixed 30.98 x pitch, scale 1.7-1.9, yaw 0/180 only, so the cluster's internal five-fir pattern repeats as stripes and diagonals; `WallWest`/`WallEast` = fixed x, scale 1.3, yaw 0/180; gap firs on a near-even 6.214 pitch; far zones 3 discrete scales and right-angle yaws; BK zones hold no trees. Builds on `docs/archive/plans/CM2-VIBE2B.md`; MODEL_INTEGRATION "Forest wall (CM2-VIBE2)". All values PROVISIONAL (engineering). Every number below was verified on a scratch copy of the repository: headless 922/922, stylua and selene clean.

## Implementer tier
Tier: M. Reason: seeded world generation with constructive and retry placement in `MapLayout`; no save, money, inventory or remote change; no new geometry.

## Skill checks
- (luau-core) Deterministic: one Park-Miller stream (seed 1010), draws in exactly the order written here; arrays only; no `pairs` in generation.
- (building) No new art; names, pivots and anchoring unchanged; `MapWorld` places by `piece.yaw`/`piece.scale` as before (any yaw already works for the reserve).
- (lighting/performance) Forest keeps `CastShadow` false; world stays under 700 models / 310,000 triangles / 2,100 MeshParts.
- (building) Evidence: step 56 overlaps 0 and step 57 PASS, screenshots in PROGRESS.
- (collaboration) Low-risk art change: do it, show screenshots; no owner gate.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/MapLayout.lua` | Change | BK counts, COUNTS, gap pitch, WallBack, side walls, zone scale/yaw |
| `tests/studio/Cases/MapLayout_Test.lua` | Change | counts, budgets, VIBE2B test trim, new VIBE2C test |
| `docs/MODEL_INTEGRATION.md` | Change | "Forest wall (CM2-VIBE2)" bullets 1, 4, 5 and the budget line of "Map in the world (CM2-10W)" |
| `docs/PROGRESS.md` | Change | entry with evidence |

## Data and config (MapLayout)
| Key | Old → new |
|---|---|
| `ZONES` BK_N, BK_S | `a = 0, b = 0` → `a = 3, b = 4` (rocks 3 unchanged) |
| `COUNTS` | ClusterA 98 → 90, ClusterB 44 → 65 (ForestFir 122, RockCluster 24 unchanged) |
| removed locals | `GAP_PITCH`, `GAP_Z_JITTER`, `WALLBACK_SCALES`, `FAR_SCALES` |
| `WALL_YAWS` comment | "only WallEast_0 keeps a right angle; the other walls turn freely (CM2-VIBE2C)" |

Result (verified): WallBack S 12 (5 B, 7 A), N 11; map 586 models / 275,920 triangles / 1,884 MeshParts; world with lot greenery **682 / 291,160 / 2,052** (caps unchanged; was 669 / 284,460 / 2,000).

## Steps (all inside `MapLayout.generate()` unless noted; reserve, WallEast_0, Foreground unchanged)
1. Gap strips, per strip (order unchanged), before its firs: `weights[k] = rand(0.75, 1.25)` for k = 1..14, `total` = their sum; `t = 58.5`. Per fir k = 1..15, draws as now (`scale = rand(1.60, 1.71)`, `yaw = pick(YAWS)`, then x room draw last): `if k > 1 then t += 87 * weights[k - 1] / total end`; `tc = math.clamp(t, 51 + hz, 153 - hz)`; z = `strip.sign * tc`. The old `rand(-GAP_Z_JITTER, ...)` draw is gone.
2. WallBack, per side (S then N), constructive so the back sight line stays covered:
```lua
local k, prevX, prevC = 0, 0, 0
while k == 0 or prevX + prevC < 168 do
	k += 1
	assert(k <= 20, "MapLayout: back wall")
	local artPath = if nextRandom() < 0.3 then CLUSTER_B else CLUSTER_A
	local scale = if artPath == CLUSTER_B then rand(2.10, 3.00) else rand(1.55, 2.30)
	local yaw = rand(0, 360)
	local hx, hz = halfExtents(artPath, scale, yaw)
	local c = MapLayout.CANOPY * hx
	local x = if k == 1 then -192 + hx + rand(0, 3) else prevX + prevC + c - rand(2, 0.35 * (prevC + c))
	local z = side.sign * (153.5 + hz + rand(0, 12))
	near(string.format("WallBack_%s_%02d", side.name, k), artPath, "Forest", x, z, scale, yaw)
	prevX, prevC = x, c
end
```
3. New local `sideWall(id: string, inner: number, dir: number, z: number)` declared after WallBack: `scale = rand(1.30, 1.45)`; then up to 50 times `yaw = rand(0, 360)`, `hx = halfExtents(CLUSTER_A, scale, yaw)`; when `hx <= 19.9` call `near(id, CLUSTER_A, "Forest", inner + dir * hx, z, scale, yaw)` and return; after 50 `error("MapLayout: cannot place " .. id)`. WallWest calls `sideWall(id, -154.32, -1, side.sign * z)`, WallEast k = 1..4 `sideWall(id, 162.32, 1, side.sign * z)` (z lists unchanged; inner edges = the old ones, so lot clearance and the stream bank stay as they were).
4. Zone `place()`: `piece.scale = rand(1.45, 1.80)`; `piece.yaw = (pick(YAWS) + rand(-25, 25)) % 360`; right after the half extents: `if 2 * hx > zone.maxX - zone.minX or 2 * hz > zone.maxZ - zone.minZ then continue end`; attempts stay 200. (Free yaw in the zones was tried: SE cannot fit its trees; ±25 is the decided limit.)
5. Test file header comment: append "CM2-VIBE2C turns the walls and zones freely, mixes the back wall and fills the BK zones (573 -> 586 models, 269220 -> 275920 triangles, 1832 -> 1884 MeshParts; world 682 / 291160 / 2052)".
6. MODEL_INTEGRATION: rewrite the yaw sentence of bullet 1 ("reserve right angle ± 10; WallBack and side walls any yaw; zones right angle ± 25, scale 1.45-1.80; WallEast_0 and gap firs right angles"), the WallBack, WallWest, WallEast and GapFir parts of bullet 4 per steps 1-3, bullet 5 BK counts 3 / 4 / 3 and the counts and totals; the CM2-10W budget line gets "586 / 275920 / 1884 since CM2-VIBE2C".
7. If any test or the generator fails with these values, stop and report the assert (planner amends); do not retune.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| MapLayout_Test | "reserve, gaps and back wall vary like a forest (CM2-VIBE2B)" | drop the `back` table, its `WallBack_` branch and the final `expected` scales block; rest unchanged |
| MapLayout_Test | "places the contract counts within the map budget" | 1884 / 586 / 275920 |
| MapLayout_Test | "world budget with lot greenery (CM2-VIBE3W)" | 291160 / 2052 / 682 |
| MapLayout_Test | "keeps forest pieces inside their zones and apart" | `#zonePieces = 32 + 28 + 24`; `#forest = 84 + 96 + 60 + 23 + 10 + 10 + 8`; `#near = 96 + 60 + 23 + 10 + 10 + 8` |
| MapLayout_Test | new "the whole forest varies like a natural forest (CM2-VIBE2C)", inserted before the budget test | see below |

New test, groups by id prefix `^(Wall%a+_%a)_` (WallBack_S/N, WallWest_S/N, WallEast_S/N), zone pieces `^Forest[AB]_`, Forest-group ClusterA/B pieces, gap strips as in the VIBE2B test:
- `#WallBack_S == 12`, `#WallBack_N == 11`; zone pieces 60.
- Every wall group sorted by id: each piece except `WallEast_*_0` has `yaw % 90 ~= 0`; height (`ART.h * scale`) spread ≥ 1.5; depth spread ≥ 2 (|z| for WallBack, |x| for side walls).
- WallBack groups also: both ClusterA and ClusterB present; height spread ≥ 12; |z| spread ≥ 10; x step spread (max − min of consecutive x differences) ≥ 15; every three consecutive pieces span ≥ 2 in |z| (no straight row).
- Zone pieces: all `yaw % 90 ~= 0`; scale max − min ≥ 0.3.
- No twins: any two Forest-group clusters of the same art with centres ≤ 60 apart differ by ≥ 0.03 in scale or ≥ 5 degrees in yaw (shortest turn).
- Every gap strip: step spread (sorted by |z|) ≥ 2.
Measured on the scratch copy: WallBack heights 45.7-62.3 (S) / 46.7-63.5 (N), |z| spread 18-22, x steps 22-47, triple span ≥ 4.4; side walls x spread ≥ 2.8; zone scales 1.453-1.793; nearest twin 0.07 scale or 7 degrees; gap steps 4.8-8.1.
Unchanged and must pass: keep-out 3, FIXED_CLEARANCE, NEAR_SPACING, NEAR_MIN_HEIGHT, back and side sight gaps < 2.0, hide levels and per-piece hide clearance, far density, foreground, determinism, Progression reserve test.

## Playtest (Studio, via playtester; now: world wiring)
0. The owner is in Studio Play: wait until Studio is in Edit mode before starting; do not stop his session.
1. Smoke run; step 56 PASS (overlaps 0, pieces = plan count 586 + greenery), step 57 PASS.
2. Screenshots in PROGRESS: (a) elevated from plot 1 toward the back and left, the owner's angle (camera about 40 studs up over the lot's back fence, looking at -z and -x); (b) from the road at plot 2 toward the south back wall and the west gap strip; (c) plot 1 at expansion level 4 (reserve hidden, WallBack alone). Expected: no stripes or diagonals of equal trees, a ragged tree line, clusters turned differently, no visible gap through the back.

## Acceptance
- Checks: `stylua --check src tests`, `selene src tests`, `lune run tests/headless/run.luau` 922 run, 922 passed (921 + 1), `rojo build`.
- Counts and budgets exactly as above; layout deterministic.
- Owner look check from the screenshots.

## Out of scope
New tree art or taller fir variants (the `Trees/*` models are sale trees), reserve rules, WallEast_0, Foreground, lot greenery, caps, backlog and DECISION_LOG edits (the reviewer adds the backlog line).
