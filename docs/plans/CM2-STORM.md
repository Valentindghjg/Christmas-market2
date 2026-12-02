# CM2-STORM — Snowstorm every 10 min, sales pay 2x

Written by: `planner-high` (Opus 5.5, medium). Implemented by: `implementer-opus`. Playtested by: `playtester` (Haiku 5.5). Reviewed and committed by: `reviewer` (Sonnet 5.5, high). Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.
**Order:** step 0 (wind sound discovery) runs in `playtester` before the implementer ("Step 0 only", as `docs/plans/CM2-G18.md`); its result goes to `implementer-opus`. Step 0 needs only Studio Edit.

## Goal
Every 10 min a 75 s snowstorm (denser snow, wind, fog, darker light, wind sound); a top-centre banner warns 10 s ahead and counts down "2x $"; every tree sale settled during it pays double, decided once on the server.

## Source of truth
PRODUCT_SPEC owner decisions, "20 decorations" bullet, Addendum 3 (b); DECISION_LOG "Addendum 3 … snowstorm" planner rulings (1)-(3) and (c); backlog entry CM2-STORM (a)-(d); archived DECISION_LOG 2026-11-19..23 "Stacking" (sale cash multipliers multiply).
Planner rulings (this plan, minor gameplay/technical): (R1) the storm multiplies with Golden Till / Cash Rush like they multiply with each other (base x storm x paid: up to x8); quest progress (`QuestBoard.noteSale`) and the order's `salePrice` stay the base price. (R2) The banner shows only during the warning and the storm. (R3) Order `stormMultiplier` is accepted as any integer 1..10 by the validator so a later PROVISIONAL change never invalidates a save; no schema bump (old orders: nil = 1). (R4) Studio-only test overrides on `ReplicatedStorage` attributes, read only when `RunService:IsStudio()`.

## Implementer tier
Tier: L. Reason: changes the money credited by the sale path (cash, revenue) and a saved order field.

## Skill checks
- security: the client never influences the multiplier (server time, inside the company section); Studio overrides ignored outside Studio; hook not in the release build.
- networking: no new remote; settle stays exactly-once (reservation consumed before credit).
- data: no schema bump; optional validated order field (R3); old saves still validate.
- lighting: Atmosphere Density < 0.5 (cap 0.48); DayNight writes only `CM2*` targets.
- performance: `SnowRate x Snow.LifetimeMax <= Storm.MaxParticles`; quality 1-3 light rate; one emitter.
- gui: banner in `CoreUISafeInsets` (UiKit.screenGui), no overlap with pills, column, toast; string keys only.
- luau: `--!strict`; pure `Storm.*At(now)`; game services only inside the `*Now` readers.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/Storm.lua`, `src/client/StormBanner.client.lua` | New | steps 1, 12 |
| `src/shared/{GameConfig,BusinessState,LightingBlend,UiTheme,Localization}.lua` | Change | config, step 4, 7, 11, strings |
| `src/server/Services/{CustomerSimulationService,CustomerOrderService,CompanyStateService,StudioTestService}.lua`, `src/server/main.server.lua` | Change | steps 2, 3, 5, 6 |
| `src/client/{DayNight.client,Snow.client,Effects}.lua` | Change | steps 8-10 |
| `tests/studio/Cases/Storm_Test.lua` (new) and the 6 `_Test` files below | New/Change | headless |
| `tests/studio/Playtest/Steps/Storm.lua` (new), `RunPlaytest.lua` (`"Storm"` after `"Events"` in the installer list), `Support/Fixtures.lua` | New/Change | step 13 |
| `docs/TEST_PLAN.md`, `docs/AUDIO.md` | Change | step 14 |

## Data and config
`GameConfig.Storm` (all PROVISIONAL; first four from DECISION_LOG addendum 3):
`IntervalSeconds = 600, DurationSeconds = 75, SaleMultiplier = 2, WarningSeconds = 10, RampSeconds = 4, ClientUpdateSeconds = 0.25, SnowRate = 120, LightSnowRate = 25, MaxParticles = 900, Wind = { x = 14, y = 0, z = 4 }, WindSoundId = nil :: number?, WindVolume = 0.35, AtmosphereMaxDensity = 0.48, Lighting = { CM2Atmosphere = { Density = 0.2, Haze = 1.3, Glare = -0.4 }, CM2ColorCorrection = { Brightness = -0.06, Saturation = -0.12 }, Lighting = { ExposureCompensation = -0.3 } }` (Lighting = additive deltas at full storm). `WindSoundId` = step 0 PASS id with comment `-- step 0 <date>; docs/AUDIO.md`, else nil.
`GameConfig.stormSnowRate(q)`: `Snow.Enabled` false → 0; `q >= 1 and q < Snow.MinQualityLevel` → `LightSnowRate`; else `SnowRate`.
Order field `stormMultiplier` (integer; 1 or `SaleMultiplier` when written). Studio attributes on `ReplicatedStorage`: `StormTestOffset` (number, seconds), `StormTestCalm` (boolean).
`UiTheme.StormBanner = { maxWidth = 300, height = 48, compactMaxWidth = 240, compactHeight = 36, textSize = 20, compactTextSize = 15, displayOrder = 9, pad = 6 }`; `UiTheme.ArtIcons.storm = "art_icon_storm"` (no `IconFallback` entry).
Strings: `stormWarning` en "Snowstorm in %ds!", de "Schneesturm in %d s!"; `stormActive` en "Snowstorm! %dx $ · %s", de "Schneesturm! %dx $ · %s".

## Steps
0. (playtester, Studio Edit, before the implementer) Wind discovery exactly as `docs/plans/CM2-G18.md` step 0 a-b, with queries `wind`, `blizzard`, `winter wind`, `howling wind`; drop titles with `vocal`, `voice`, `scream`, `music`, `explosion`; at most 6 candidates in search order; PASS = `AssetTypeId == 3`, allowed creator (`docs/AUDIO.md`), loads, 5-120 s. Report the first PASS (id, title, creator, seconds) or BLOCKED with the closest candidate. BLOCKED does not stop the task: `WindSoundId = nil`, wind ships later (report it; the planner files the owner pick).
1. `Storm.lua` (`--!strict`, requires `GameConfig`; asserts at load: all integer config values positive, `IntervalSeconds > DurationSeconds + WarningSeconds`, `SaleMultiplier >= 1`):
   - `export type Phase = { active: boolean, warning: boolean, secondsLeft: number }`
   - `Storm.phaseAt(now: number): Phase` — non-number, NaN or ±inf → `{false, false, 0}`; `t = now - math.floor(now / I) * I`; `active = t < D`; `secondsLeft = active and D - t or I - t`; `warning = not active and I - t <= W`.
   - `Storm.multiplierAt(now): number` → `SaleMultiplier` if active else 1.
   - `Storm.visualBlendAt(now): number` → active: `math.clamp(math.min(t, D - t) / RampSeconds, 0, 1)`, else 0.
   - `Storm.formatClock(seconds): string` → `math.ceil(math.max(0, seconds))` as `"%d:%02d"`.
   - `Storm.testOverride(): (number, boolean)` → `(0, false)` unless `RunService:IsStudio()`; then the two attributes (offset non-number → 0, calm ~= true → false).
   - `Storm.now(): number?` → nil when calm, else `workspace:GetServerTimeNow() + offset`. `Storm.phaseNow()`, `Storm.multiplierNow()`, `Storm.visualBlendNow()`: nil now → calm phase / 1 / 0, else the `At` function.2. `CustomerSimulationService.completeVisit(state, visit, timestamp, parkingSpace, claims, queueSeconds, cashMultiplier, stormMultiplier: number?)`: `storm` = `stormMultiplier` if it is an integer 2..10, else 1. After `completeReservedSale` succeeds: `sale.stormMultiplier = storm`; if `storm > 1`: `stormBonus = sale.salePrice * (storm - 1)`, `state.cash += stormBonus`, `state.revenue += stormBonus`, `sale.stormBonus = stormBonus`, `BusinessState.record(state, "StormBonus", stormBonus)`. The paid bonus becomes `math.floor(sale.salePrice * storm * (cashMultiplier - 1))` (R1). Update the header comment.
3. `CustomerOrderService.createFromSale`: order gets `stormMultiplier = sale.stormMultiplier` when it is an integer 1..10, else 1. `summary` rows add `salePrice = order.salePrice`, `stormMultiplier = order.stormMultiplier or 1`.
4. `BusinessState` `validCustomerOrders`: add `or (order.stormMultiplier ~= nil and (not isFiniteInteger(order.stormMultiplier) or order.stormMultiplier < 1 or order.stormMultiplier > 10))`.
5. `CompanyStateService`: field `self._stormSource = nil` in `new`; `function CompanyStateService:setStormSource(source: (() -> number)?)`; `function CompanyStateService:stormMultiplierNow(): number` → no source → 1; value an integer 1..`GameConfig.Storm.SaleMultiplier` → value; else 1. Pass `self:stormMultiplierNow()` as the 8th argument at all three calls (`simulateCustomerVisits` with `nil` for the 7th, `npcSettle`, `visitForTest`), evaluated inside the section. `main.server.lua`: require `Storm`, call `companies:setStormSource(Storm.multiplierNow)` right after construction.
6. `StudioTestService` `commands.stormNow(arg)`: `arg = { mode }`, mode `"calm"|"auto"|"start"|"warning"|"end"`, else `failure("BadArgument")`. calm: `StormTestCalm = true`, offset nil. auto: both nil. Others: calm nil, `phase = workspace:GetServerTimeNow() % I`, target start 0.5, warning `I - W + 0.5`, end `D - 3`; `offset = (target - phase) % I`. Returns `success({ mode = mode, active, secondsLeft, multiplier })` from `Storm.phaseNow()`/`multiplierNow()`.
7. `LightingBlend.withStorm(values: Values, stormBlend: number): Values` → deep copy; for each numeric key in `GameConfig.Storm.Lighting` add `delta * math.clamp(stormBlend, 0, 1)`; then clamp `CM2Atmosphere.Density` to [0, `AtmosphereMaxDensity`], `Glare` and `Haze` to >= 0. Load-time assert: every storm key exists as a number in `Config.Day`.
8. `DayNight.client.lua`: `storm = Storm.visualBlendNow()` in `update`; re-apply when blend or storm moved > 0.001 (track `lastStorm`); `apply` writes `LightingBlend.withStorm(LightingBlend.values(blend), storm)`.
9. `Snow.client.lua`: `update()` sets `emitter.Rate = base + (GameConfig.stormSnowRate(q) - base) * s` (base = `snowRate(q)`, s = `Storm.visualBlendNow()`) and `emitter.Acceleration = Vector3.new(Wind.x, Wind.y, Wind.z) * s`; runs on quality change and in a `task.spawn` loop every `ClientUpdateSeconds`.
10. `Effects.lua`: when `GameConfig.Storm.WindSoundId` is a number, `addSound("StormWind", MusicSettings.soundId(id), WindVolume)` with `Looped = true`, preloaded and load-checked with the library keys. `Effects.setLoop(key: string, on: boolean)`: unknown key → nothing; on and not playing → `Play()`; off and playing → `Stop()`.
11. `UiTheme.stormBannerLayout(m: Metrics): { frame: Box, text: Box }`: compact uses the compact values; `w = math.min(maxWidth, m.width - 2 * hudSide(m))`; `frame = box(math.floor((m.width - w) / 2), m.margin, w, h)`; `text = box(pad, 4, w - 2 * pad, h - 8)`.
12. `StormBanner.client.lua`: `UiKit.screenGui("StormUI", UiTheme.StormBanner.displayOrder)`; Frame `Banner` (`UiKit.card`, hidden) with TextLabel `Text` (`UiKit.label`, text size by compact) and `UiKit.setIcon(Text, "storm", "left", compact)`; place both from `stormBannerLayout` in `UiKit.onLayout`. Loop every `ClientUpdateSeconds`: `p = Storm.phaseNow()`; `Banner.Visible = p.active or p.warning`; active → `UiKit.localizedFormat("stormActive", SaleMultiplier, Storm.formatClock(p.secondsLeft))`; warning → `localizedFormat("stormWarning", math.ceil(p.secondsLeft))`; set Text only on change; on the rising edge of `warning` → `Effects.play("Notice")`; `Effects.setLoop("StormWind", p.active)`.
13. Runner: `Steps/Storm.lua` step `86 STORM_SALE`, needs `{ "03" }`, `withNpcCleanup`. `Fixtures.preflight(soak)` calls `stormNow { mode = soak and "start" or "calm" }`; `cleanup` calls `stormNow { mode = "auto" }`. Step 86 for R, placing a displayed tree before each sale with the existing ctx helpers: (a) mode calm, `visit` → order row from `customerOrders`; `P = cashDelta / salePrice`, `stormMultiplier == 1`; (b) mode start (`active` true) → sale: `stormMultiplier == 2`, delta `== salePrice * 2 * P`; (c) mode end, poll <= 6 s until `active` false → sale: `stormMultiplier == 1`, delta `== salePrice * P`; (d) mode calm. Detail: `"calm x<P>, storm x<2P>, after end x<P>"`.
14. Docs: TEST_PLAN (step 86, `stormNow`, preflight calm/soak start, full run 83 steps); AUDIO.md wind row (step 0 PASS) or the step 0 table (BLOCKED).

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| Storm_Test | config is consistent | asserts of step 1 hold; values 600/75/2/10 |
| Storm_Test | start inclusive, end exclusive | `phaseAt(600)` active, left 75; `674.999` active; `675` inactive, left 525 |
| Storm_Test | warning window | `590` warning, left 10; `589.9` no warning; `599.99` warning |
| Storm_Test | multiplier per cycle | `multiplierAt(1200) == 2`, `1275 == 1`, `599.9 == 1` |
| Storm_Test | visual ramp | `visualBlendAt(602) == 0.5`, `637 == 1`, `673 == 0.5`, `700 == 0` |
| Storm_Test | bad input is calm | NaN, inf, "x" → inactive, multiplier 1 |
| Storm_Test | clock text | `formatClock(75) == "1:15"`, `9.2 → "0:10"`, `0 → "0:00"` |
| CustomerSimulationService_Test | storm sale pays double | cash, revenue +2x salePrice; sale/order `stormMultiplier` 2; history `StormBonus` |
| CustomerSimulationService_Test | calm sale pays once | nil and 1 → +1x; order field 1 |
| CustomerSimulationService_Test | replay pays nothing more | 2nd `completeVisit` same visit → false `ReservationRequired`, cash unchanged |
| CustomerSimulationService_Test | storm stacks with cash multiplier | storm 2, cash 2 → +4x; quest progress counts base |
| CustomerSimulationService_Test | invalid storm values pay once | 1.5, -1, math.huge, 11, "2" → +1x |
| CompanyStateService_Test | sale at start/end through the service | source `multiplierAt(600)` → `visitForTest` +2x; `multiplierAt(675)` → +1x |
| CompanyStateService_Test | no source pays once | default service → +1x |
| LightingBlend_Test | storm 0 is unchanged | `withStorm(values(0.4), 0)` deep-equals input |
| LightingBlend_Test | full storm at night | `withStorm(values(1), 1)`: Density 0.48, Glare 0, ExposureCompensation 0.05, colours unchanged |
| GameConfig_Test | storm snow rate and budget | `stormSnowRate` 0→120, 2→25, 5→120; `SnowRate * Snow.LifetimeMax <= MaxParticles` |
| BusinessState_Test | order storm field | nil, 1, 2 valid; 0, 1.5, 11 invalid |
| UiTheme_Test | storm banner layout | 1565x730, 1024x710, 1920x1022, 844x390 and every `PHONES`: `w >= 140`, inside the screen, no intersection with `hudLayout(m, 5).hud`, the tile column box or the toast |

## Playtest (Studio, via playtester)
Studio now: yes (money). Full run (the checkout credit and the runner change). Viewport readings are blocked by PC-22 (Play reads 1x1) and phones by PC-14; those go to the queue.
1. Step 0 above (before the implementer).
2. `runPlaytest {mode="full"}` → PASS including `86 STORM_SALE` (expect `calm x1, storm x2, after end x1` without paid perks).
3. In Play (client reads work at 1x1): `stormNow {mode="warning"}` → client `PlayerGui.StormUI.Banner.Visible` true, `Text` starts "Snowstorm in"; within 11 s `Text` contains "2x $".
4. 6 s into the storm: client `Lighting.CM2Atmosphere.Density` = pre-storm value + 0.2 (cap 0.48) ±0.01; `workspace.CurrentCamera.SnowEmitter.Snow.Rate` 120 ±1 (quality Automatic) and `Acceleration.X` 14 ±0.5; `SoundService.Effects.StormWind.IsPlaying` true if `WindSoundId` is set.
5. `stormNow {mode="end"}` → within 6 s `Banner.Visible` false, Density and `Rate` (60) back; then `stormNow {mode="auto"}`.
6. Queue to "Studio-Test ausstehend" (reviewer): desktop 1565x730 and 1024x710 `Banner` `AbsoluteSize` 300x48, no overlap with pills/column, `probe "StormUI"` 0, storm screenshot (PC-22); two clients (Local Server, 2 players) show the same banner text within 1 s (PC-22); phone 844x390 and 667x317 `Banner` 240x36, `probe` 0, `perfProbe` frame time during a storm within the RC soak limits (PC-14).

## Acceptance
- Checks: `lune run tools/check.luau` PASS; expected tests `1052/1052` (1032 + 20 new; if the baseline moved, baseline + 20).
- Backlog (a)-(c) as built above; (b) proven by the headless rows; (d) steps 2-5 PASS now, step 6 readings queued.
- No change to `SCHEMA_VERSION`; no new remote; release build contains no `stormNow` (StudioTestService excluded).
- Wind: step 0 PASS → wind plays; BLOCKED → reported, rest of the task complete.

## Out of scope
Electric netting bonus and cocoa cups do not exist yet: CM2-NET2 and CM2-COCOA1 must compute from `sale.salePrice` (base), never including `stormBonus`. No "2x" sale popup, no wind on trees, no passers-by (CM2-PEDS).
