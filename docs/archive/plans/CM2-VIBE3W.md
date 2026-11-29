# CM2-VIBE3W — Greenery and string lights in the world

## Goal
Greenery outside every lot fence and on both roadsides; string lights on fence top rails and gate beams that glow only at night.

## Source of truth
Backlog CM2-VIBE3W; plans CM2-VIBE3 (contract), CM2-VIBE2 (totals), CM2-LOTLAY, CM2-PARK; MODEL_INTEGRATION "Greenery (CM2-VIBE3)". VIBE2 and VIBE3 committed first.

## Implementer tier
Tier: M. Reason: world generation over shared data, five world services and the day/night client; no save, money, inventory or remote change.

## Skill checks
- building: ground pivots from data only; anchoring, collision, CastShadow, colour, material explicit; nothing floats.
- performance: caps below; greenery and bulbs CastShadow false; bulbs CanCollide/CanQuery/CanTouch false.
- lighting: night glow by material switch (Neon), one PointLight per `LitRuns` entry (2) per lot whose `LotFence` holds `StringLights` (art fence, every level; Part fallback none), Shadows false (wording settled in CM2-RC5FIX).
- npc-ai: no colliding piece on a customer route.
- luau-core: no RNG, `ipairs` order. collaboration: never claim an unrun reading.

## Contract changes (engineering, record in DECISION_LOG)
VIBE3 slots BB ±12.2 hit the car-park lamps (±13.5, 30.5) and the walk band: now TA ±11.4; two left slots added. Lot slots live in the plot, not `Map` (front run is inside the `Cars` keep-out, step 56 (c)). Tree paths (ForestFir/ClusterA/B, dressing firs too): centre ≥ 1.5; others footprint ≥ 1.0.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/{LotArt,MapLayout,GameConfig,ArtPalette}.lua` | Change | data below |
| `src/server/Services/{MapWorld,LotArtWorld,LotFenceWorld,LotGateWorld,WorldService}.lua` | Change | steps 5-8 |
| `src/client/DayNight.client.lua` | Change | step 9 |
| `tests/studio/Cases/{MapLayout,LotArt}_Test.lua` | Change | tests below |
| `tests/studio/Playtest/Steps/{Map,DayNight,LotArt,Progression}.lua` | Change | steps 56, 61, 66, 59 |
| `docs/{MODEL_INTEGRATION,DECISION_LOG,PROGRESS}.md` | Change | step 10 |

## Data and config (all PROVISIONAL)
**`LotArt.GREENERY_ART`** (path → `{w,l,h,triangles,meshParts,fallback}`): BushA 4.6,3.0,2.4,360,3,"Bush" · BushB 3.2,2.2,1.8,280,3,"Bush" · BushC 2.2,1.6,1.3,200,3,"Bush" · GrassTuftA 1.6,1.6,1.5,80,1,nil · GrassTuftB 1.8,1.8,1.1,80,1,nil · Stump 3.6,2.1,1.2,260,3,nil (all `Environment/…`). `LotArt.GREENERY_CODES` BA/BB/BC/TA/TB/ST → those paths.
**`LotArt.GREENERY`** (lot frame `{code, x, z, run}`, index = nn):
- Front: 01 BA -36.0,29.7 · 02 TA -32.4,29.0 · 03 TB -29.5,29.1 · 04 TA -17.0,29.0 · 05 TA -11.4,29.0 · 06 TA 11.4,29.0 · 07 TB 17.0,29.1 · 08 ST 31.0,29.3 · 09 BA 36.2,29.7 · 10 TA 39.4,29.0
- Left: 11 BB -42.3,20 · 12 TA -42.0,16.5 · 13 BC -41.95,8 · 14 TB -42.0,-2 · 15 BB -42.3,-12 · 16 TA -42.0,-16
Yaw: Front `LotArt.roadYaw(facing)` (W along x); Left `math.pi / 2` (front to -x, W along z). Base y = `lotTop - FENCE_BASE_DROP`.
**`MapLayout.GREENERY`** (north half `{code, x, z}`, mirrored as dressing: z → -z, yaw 0 → 180; ids `Green_%02d_N/S`, group "Greenery"; appended after infra, not added to the generation `boxes`):
01-24 clusters (bush, TA, TB): BB -166,25.5 / TA -168.2,25.9 / TB -163.7,25.2 · BC -74.5,23 / -76.2,23.4 / -72.7,22.7 · BB 35.5,23 / 33.3,23.4 / 37.8,22.7 · BC 58.5,26 / 56.8,26.4 / 60.3,25.7 · BB 145.5,23 / 143.3,23.4 / 147.8,22.7 · BC -410,22 / -411.7,22.4 / -408.2,21.7 · BB -357,22 / -359.2,22.4 / -354.7,21.7 · BC -300,24 / -301.7,24.4 / -298.2,23.7; 25 ST 182,25; 26 ST -310,20.5. (Planner-checked both sides: keep-out ≥ 3, pieces ≥ 1.0, forest ≥ 0.5.)
`MapLayout.ART` gains the 5 paths used (BushB, BushC, both tufts, Stump) as `LotArt.GREENERY_ART[path]`; COUNTS BushB 8, BushC 8, GrassTuftA 16, GrassTuftB 16, Stump 4.
**Budget:** map 585 models / 292,980 tris / 1,886 MP; per lot 16 / 2,540 / 28; world 681 / 308,220 / 2,054. **New caps (replace backlog's 290k / 2,400): ≤ 310,000 triangles, ≤ 2,100 MeshParts, ≤ 700 models** (VIBE2 285,540 + greenery 22,680; MP kept at VIBE2's 2,100). VIBE5 must re-plan the cap if its trees add triangles.
**`GameConfig.StringLights`**: `BulbDiameter 0.28, BulbsPerRail 5, BulbSpacing 1.2, RailBulbY 4.10, GateBulbs 13, GateBulbY 12.46, Colors {"BulbWarm","BulbAmber","BulbRed","BulbGreen"}, DayMaterial "SmoothPlastic", NightMaterial "Neon", LitRuns {"FrontLeft","FrontRight"}`. `DayCycle.NightGlowTag = "NightGlow"`, `DayCycle.StringLight = { range = 8, brightness = 0.8 }`.
**ArtPalette** "-- String lights (CM2-VIBE3W, PROVISIONAL)", all SmoothPlastic: BulbWarm {255,214,140}, BulbAmber {255,166,64}, BulbRed {226,64,56}, BulbGreen {92,196,110}.

## Steps
1. `LotArt`: tables above; `LotArt.greeneryBox(slot): Box` (front: ±w/2 in x, ±l/2 in z; left swapped); `LotArt.greeneryYaw(slot, facing): number`; `LotArt.greeneryBudget(): (number, number, number)` → 2540, 28, 16.
2. `LotArt.railBulbs(level): { { box: string, x: number, z: number, color: string, lit: boolean } }`: for each Rail piece of `fenceSegments(level)` in order, offsets `(k - 3) * BulbSpacing`, k = 1..5, along (dirX, dirZ) from the piece centre; colour `Colors[(i - 1) % 4 + 1]` with i counted per box; `lit` on bulb `math.ceil(n / 2)` of each box in `LitRuns` (n = bulbs in that box). Count `5 x (25 + 2 x level)`.
3. `LotArt.gateBulbs(): { { x: number, color: string } }`: x = `(k - 7) * BulbSpacing`, k = 1..13, colours cycle the same way.
4. `MapLayout`: ART, COUNTS, `GREENERY`, local `greeneryPieces()` (as `dressingPieces`), appended last in `generate()`.
5. `MapWorld`: GROUPS + "Greenery"; NO_SHADOW_GROUPS + Greenery; `MapWorld.bushFallback(parent: Instance, name: string, pivot: CFrame, w: number, h: number): Model` = Model (attribute `MapFallback` true) with two Ball Parts `Lobe_1/2`, size h, at pivot * (±(w - h) / 2, h / 2 - 0.2, 0), BushGreen SmoothPlastic, anchored, CanCollide true, CastShadow false; `FALLBACKS.Bush` calls it with the ART w/h. After `placePiece`, tuft pieces (paths GrassTuftA/B): all BaseParts CanCollide/CanTouch/CanQuery false.
6. `LotArtWorld.greenery(plot: Model, ctx: Ctx): Model`: Model `LotGreenery` (parent plot); per slot `Greenery_%02d` from art (`LotArt.choose` + `prepareClone`, PivotTo at `lotPosition(x, z, base)` * yaw), else `MapWorld.bushFallback` for fallback "Bush", else skipped after `ctx.reportMissing`; attribute `GreeneryCode`; tufts non-colliding as step 5; all BaseParts CastShadow false; `ctx.setCollisionGroup(model, ctx.group)`. WorldService calls it right after `LotGateWorld.build(plot, ART_CTX)`.
7. `LotFenceWorld.build`, art branch only: Model `StringLights` child of `LotFence` (not of a side model), attribute `BulbCount`; per `railBulbs(growth)` a Ball Part `Bulb_<i>` (size 0.28, at `lotPosition(x, z, baseY + RailBulbY)`, palette colour, DayMaterial, anchored, CanCollide/CanQuery/CanTouch/CastShadow false, tag `NightGlowTag`); lit bulbs get `MapWorld.nightLight(bulb, DayCycle.StringLight)`. Primitive branch: none.
8. `LotGateWorld.build`, both branches: Model `StringLights` in `LotGate`, 13 bulbs at `pose * CFrame.new(x, GateBulbY, 0)`, same part rules, no PointLight.
9. `DayNight.client.lua`: `setGlow(instance, on)` sets a BasePart's Material to NightMaterial when on, else DayMaterial; `setLights` also loops `GetTagged(NightGlowTag)`; an InstanceAdded handler as for lights.
10. MODEL_INTEGRATION greenery section: slots, rules, totals, a "String lights (CM2-VIBE3W)" line; DECISION_LOG "CM2-VIBE3W greenery and string lights (engineering)" (contract changes, caps); PROGRESS.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| MapLayout_Test | places the contract counts within the map budget | exact 292980 / 1886 / 585; caps 310000 / 2100 / 700 |
| MapLayout_Test | plan falls back or skips missing art… | fallback 17, skip 20, missing 37, partial 36 |
| MapLayout_Test | places the 52 roadside greenery pieces (CM2-VIBE3W) | ids, mirror, yaw, bands abs(z) 21.5-28 (x > -240) / 18.5-26, bushes ≥ 8 apart |
| MapLayout_Test | lot greenery clears the map on all 6 plots (CM2-VIBE3W) | world boxes of 16 slots: trees centre ≥ 1.5, other non-mountain pieces ≥ 1.0 |
| MapLayout_Test | world budget with lot greenery (CM2-VIBE3W) | map + 6 x `greeneryBudget` = 308220 / 2054 / 681 ≤ caps |
| LotArt_Test | greenery hugs the level-0 fence (CM2-VIBE3W) | edge ≥ 0.6 from lines z 27.45 / x -40.45; outside x -10..10, pads, `ParkingArt.footprints()` ≥ 0.6, gate posts ≥ 0.6, truck lane x ≥ 43 by 2.0; not `inLot` and ≥ 0.6 from `fenceBoxes(L)`, L 0-6 |
| LotArt_Test | colliding greenery stays off customer routes (CM2-VIBE3W) | for spaces 1-4, `route(door, aisle, 0)` and back: every segment `segmentClear` vs BA/BB/BC/ST boxes inflated 2.1 |
| LotArt_Test | rail bulbs follow the fence at every level (CM2-VIBE3W) | L 0-6: count 125 + 10L, each on its box line (±0.01), ≥ 0.4 from every Post piece and rail post centre, colour cycle, 2 lit (FrontLeft, FrontRight); 4 palette keys exist |
| LotArt_Test | gate bulbs hang between the posts (CM2-VIBE3W) | 13, abs(x) ≤ 7.2 < 8.15 - 0.14, symmetric |
Headless count: previous run + 7, 0 failed.

## Playtest (Studio, via playtester; at once)
1. Smoke; step 56: overlaps 0, Greenery in the no-shadow list.
2. Step 61 rule: + `#LitRuns` (= 2) tagged NightLight PointLights per plot whose `LotFence` holds `StringLights`, at every expansion level (wording settled in CM2-RC5FIX).
3. Step 66 adds: `LotGreenery` one child per non-skipped slot (±0.05), tufts non-colliding; `LotGate.StringLights` 13 bulbs; `LotFence.StringLights` `BulbCount` = `#railBulbs(level)`, tagged NightGlow, SmoothPlastic on the server.
4. Step 59 per level 0-6: bulbs = `#railBulbs(level)`, each within 0.3 of a `fenceBoxes(level)` box.
5. Measured night reading (no captures): `setDay` 750 for R; client context: NightGlow parts Neon, string PointLights Enabled; 100 → SmoothPlastic, off. No client context: BLOCKED.
6. Expansion 1 → 2: `StringLights` 135 → 145 bulbs on the new back line; `LotGreenery` unchanged.

## Acceptance
- stylua, selene, headless (previous + 7), `rojo build`; backlog (a)-(d) with the caps and contract changes above.

## Out of scope
New art, tree art (VIBE5), NpcPath/parking changes, right/back fence greenery.

## Amendment 1 (2026-11-28, LotArt_Test fence clearance)
Cause: the left-run x values gave edges 0.5-0.6 from the `fenceBoxes(0)` Left box (x -40.6..-40.3); slot 14 (TB, half 0.9) failed too, behind slot 13, and slots 11/12/15/16 sat exactly at 0.6.
Fix (keep the rule ≥ 0.6 from the line and from every `fenceBoxes(L)` box): every left-run edge goes to x -41.3 (0.7 from the box, 0.85 from the line). New `LotArt.GREENERY` x, z unchanged: 11 BB -42.4 · 12 TA -42.1 · 13 BC -42.1 · 14 TB -42.2 · 15 BB -42.4 · 16 TA -42.1. Front slots unchanged.
Re-checked by planner script: map pieces ≥ 1.0 on all 6 plots (only the known dressing fir at BA 01, centre rule), forest centres ≥ 1.5, left neighbours unchanged (z unchanged). Budget and test count unchanged. Write the same x values into the MODEL_INTEGRATION greenery left-run list (VIBE3 contract text).
