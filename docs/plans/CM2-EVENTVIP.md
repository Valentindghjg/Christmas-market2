# CM2-EVENTVIP — VIP Night: every customer is a free VIP for 5 hours

Written by `planner-high`; implemented by `implementer-opus` in a worktree on `wip/CM2-EVENTVIP` (merge after Thu 2026-12-10 09:00 CET, ready by Fri 2026-12-11). Everything below is decided; if something is missing, the implementer stops and reports.

## Goal
On Sat 2026-12-12 16:00-21:00 UTC ("VIP Night") every customer arrives in the VIP look and pays the VIP price without any Robux; a top-centre banner counts down to the event and through it.

## Source of truth
Backlog 54r; PRODUCT_SPEC Frame "Five features after the ad" (1); DECISION_LOG 2026-12-07; base-chat rulings 2026-12-07 (binding, OWNER DECIDED): `PriceMultiplier` 3 (configurable, the owner may change it until Fri 17:00), VIP look + bonus for every customer, no Robux, name "VIP Night", window Sat 16:00-21:00 UTC, banner from Fri 16:00 UTC. CM2-VIP plan (paid VIP), CM2-STORM (slot and test-offset pattern).

## Implementer tier
Tier: L. Reason: changes money in the sale path (`completeVisit`) and the paid VIP / receipt interplay.

## VIP path today (verified, main @ 12688f7e)
- `VipGuestService.lua:86-112` `_offer`: unpaid Offer VIP 20 s after the tutorial, then every 600 s; `:60-83` `_servePending` serves pending paid VIPs (late receipt); `:150-162` `promptable` only for a waiting Offer with 0 pending.
- `MonetizationService.lua:488-493`: `VipGuest` prompt refused `VipGone` unless `vipPromptable`; `:562` offers exclude VipGuest. `VipWindow.lua:180-200` opens only from the VIP's prompt.
- `Purchases.lua:239` receipt grant adds `vipGuests`; `:270-280` `consumeVip`.
- `CustomerNpcService.lua:1346-1349` `visit.vip` at arrival; `:577` settle passes `visit.vip == "Paid"`; `:650,:660` look flag `visit.vip ~= nil` (sports car, `NpcLook.vip`, `CustomerNpcWorld.lua:87,148-165`); `:703` only Offer waits with the prompt.
- `CustomerSimulationService.lua:100-138`: `vipPaid = vip == true and Purchases.consumeVip(state)`; bonus `salePrice x 9` as `VipBonus`, storm skipped, cash multiplier on the VIP price.
- `CompanyStateService.lua:1643-1688` `npcSettle` passes `vip`; `:805` and `:1834` pass none. `main.server.lua:354` VIP clock is `os.clock` (not calendar): the event needs its own `os.time` clock.

Result: the proposal holds. An event sale pays the bonus without `consumeVip`; VipGuestService needs three changes (no spawn, no prompt, send away a waiting Offer). Money is decided at settle time, the look at arrival: a customer straddling a boundary may pay without the look or the reverse (accepted).

## Skill checks
- security: no new remote; event state and money only from server `os.time()`.
- money: the bonus sits in the existing `completeReservedSale` mutation (once per reservation, idempotent); invalid multipliers pay a normal sale.
- gui: every pair that can show together at 666x374 and PC checked; the storm slot is shared by priority, never overlapped; `TextScaled` with `UITextSizeConstraint`, min 10.
- localization: keys en + de, `%s` placeholder, no concatenation.
- luau: `--!strict`; pure shared module, side effects only in the server clock.

## Files
New: `src/shared/EventVip.lua`, `src/server/Services/EventVipClock.lua`, `src/client/EventVipBanner.client.lua`, `tests/studio/Cases/EventVip_Test.lua`, `tests/studio/Playtest/Steps/EventVip.lua`.
Change: `src/shared/{GameConfig,Localization,UiTheme}.lua`; `src/server/Services/{CustomerSimulationService,CompanyStateService,VipGuestService,CustomerNpcService,StudioTestService}.lua`; `src/server/main.server.lua`; `tests/studio/Cases/{CustomerSimulationService,CompanyStateService,VipGuestService,CustomerNpcService,UiTheme}_Test.lua`; `tests/studio/Playtest/RunPlaytest.lua`. Details per step below.

## Data and config
```lua
-- VIP Night (CM2-EVENTVIP, docs/plans/CM2-EVENTVIP.md): OWNER DECIDED 2026-12-07 (base chat). UTC seconds;
-- the owner may move the window or change PriceMultiplier (integer 2..10); only these numbers change.
GameConfig.EventVip = {
	Enabled = true,
	AnnounceAt = 1797004800, -- Fri 2026-12-11 16:00 UTC
	StartsAt = 1797091200, -- Sat 2026-12-12 16:00 UTC
	EndsAt = 1797109200, -- Sat 2026-12-12 21:00 UTC
	PriceMultiplier = 3,
	ClientUpdateSeconds = 0.5,
	PublishSeconds = 1,
}
```
No save field, no schema bump, no Robux product, no new remote. `VipBonus` is the existing history kind.

## Steps
1. **`src/shared/EventVip.lua`** (pure, no services). `export type Phase = { phase: "None" | "Announce" | "Active", secondsLeft: number }`.
   - `EventVip.validMultiplier(value: unknown): boolean` — number, integer, `2 <= value <= 10`.
   - `EventVip.configValid(config): boolean` — `Enabled == true`, the three times are finite numbers, `AnnounceAt <= StartsAt < EndsAt`.
   - `EventVip.phaseAt(now: number, config?): Phase` (config defaults to `GameConfig.EventVip`): invalid config or `now` not finite → `{None, 0}`; `AnnounceAt <= now < StartsAt` → `{Announce, StartsAt - now}`; `StartsAt <= now < EndsAt` → `{Active, EndsAt - now}`; else `{None, 0}`. `StartsAt` inclusive, `EndsAt` exclusive.
   - `EventVip.multiplierAt(now: number, config?): number` — `config.PriceMultiplier` when `phaseAt` is Active and `validMultiplier`, else 1.
   - `EventVip.formatDuration(seconds: number): string` — `whole = math.ceil(math.max(0, seconds))`, `string.format("%d:%02d:%02d", whole // 3600, (whole // 60) % 60, whole % 60)`.
2. **`src/server/Services/EventVipClock.lua`** (module table, module-local `offset = 0`).
   - `now(): number` = `os.time() + offset`; `phaseNow(): EventVip.Phase`; `multiplierNow(): number` = `EventVip.multiplierAt(now())`; `activeNow(): boolean` = `multiplierNow() > 1`.
   - `setOffsetForTest(seconds: number?)` — nil or non-finite → 0; Studio test instrument only.
   - `publish(target: Instance)`: phase = `phaseNow()`; sets attribute `EventVipPhase` to `"Announce"`/`"Active"` or nil, and `EventVipTarget` to `(StartsAt if Announce, EndsAt if Active) - offset` or nil (this is real server time, comparable to `workspace:GetServerTimeNow()`). Writes only when the value differs.
3. **`CustomerSimulationService.completeVisit`**: add param 10 `eventMultiplier: number?`. After `vipPaid`: `local eventPaid = not vipPaid and EventVip.validMultiplier(eventMultiplier)`. Storm applies only when `not vipPaid and not eventPaid`. Replace the VIP bonus block's multiplier with `local multiplier = if vipPaid then GameConfig.VipGuest.PriceMultiplier else eventMultiplier :: number`, run it when `vipPaid or eventPaid` (same `VipBonus` record, `sale.vipBonus`, `sale.vip = true`, `paidPrice = salePrice x multiplier`); set `sale.eventVip = true` only when `eventPaid`. Cash multiplier, quests, order `salePrice` unchanged. Update the header comment. A paid VIP in the window still consumes one pending VIP and pays `VipGuest.PriceMultiplier` (10x).
4. **`CompanyStateService`**: `self._eventVipSource = nil` in `new`; `setEventVipSource(source: (() -> number)?)`; `eventVipMultiplierNow(): number` — source nil → 1; `pcall(source)`; result passes `EventVip.validMultiplier` → it, else 1. Pass `self:eventVipMultiplierNow()` as arg 10 at all three call sites (`:805` gets `nil` for arg 9; `:1673` after `vip`; `:1834` `nil` for arg 9).
5. **`VipGuestService`**: `self._eventActive = deps.eventActive` (optional); private `_eventOn(): boolean` = `self._eventActive ~= nil and self._eventActive() == true`.
   - `_tickCompany`: after `_servePending` returned false, if `_eventOn()`: when `runtime.active` is an `"Offer"`, call `self._npc:dismissVip(active.visitId)` (false until he waits; retried each tick; step 1 clears it once gone); then `return` (skip `_offer`).
   - `_offer`: first line after the `_offersOn` check: `if self:_eventOn() then return end` (before `nextOfferAt` is set; after the window the next offer follows the normal schedule).
   - `promptable`: return false when `_eventOn()` (Shop.Prompt then answers `VipGone`).
   - `_servePending`, `wake`, `dismiss`, receipts: unchanged.
6. **`CustomerNpcService`**: `self._eventVip = deps.eventVip` (optional). `newVisit` gets `eventVip = false`. In `_arrive` after `visit.vip = vip`: `visit.eventVip = vip == nil and sightseer ~= true and self._eventVip ~= nil and self._eventVip() == true`. Look flag at `:650` and `:660`: `visit.vip ~= nil or visit.eventVip`. Snapshot row (`:1794`) adds `eventVip = visit.eventVip`. Settle, decide, patience, `VipWaiting`: unchanged (event customers are normal customers in VIP look).
7. **`main.server.lua`**: require `EventVipClock`; `companies:setEventVipSource(EventVipClock.multiplierNow)` next to `setStormSource`; npc deps `eventVip = EventVipClock.activeNow`; vip deps `eventActive = EventVipClock.activeNow`; a `task.spawn` loop like the VIP tick: `pcall(EventVipClock.publish, ReplicatedStorage)` every `config.EventVip.PublishSeconds`, warn once per error text (`[ChristmasMarket2] VIP Night publish errored: %s`).
8. **Studio hook `eventVip {mode}`** in StudioTestService (next to `stormNow`): `mode` `"announce"` → offset `StartsAt - 600 - os.time()`; `"active"` → `StartsAt + 1 - os.time()`; `"ending"` → `EndsAt - 5 - os.time()`; `"clear"` → nil; other → `failure("BadArgument")`. Then `EventVipClock.publish(ReplicatedStorage)`; return `success({ phase, secondsLeft, multiplier = EventVipClock.multiplierNow() })`.
9. **Localization** (en / de):
   - `eventVipAnnounce = "VIP Night starts in %s"` / `"VIP-Nacht beginnt in %s"`
   - `eventVipActive = "VIP Night! Every customer is a VIP. Ends in %s"` / `"VIP-Nacht! Jeder Kunde ist ein VIP. Endet in %s"`
10. **UiTheme**: `UiTheme.EventVipBanner = { maxWidth = 460, height = 56, compactMaxWidth = 340, compactHeight = 44, textSize = 18, compactTextSize = 14, minTextSize = 10, displayOrder = 9, pad = 6 }` (PROVISIONAL). `UiTheme.eventVipBannerLayout(m): { frame: Box, text: Box }` — storm-banner rule: `w = min(maxWidth, m.width - 2 * hudSide(m))`, `frame = box(floor((m.width - w) / 2), m.margin, w, h)`, `text = box(pad, 3, w - 2 * pad, h - 6)`. Top-centre slot between tile column and pills, above the toast row (y `m.margin + 82`).
11. **`src/client/EventVipBanner.client.lua`**: `UiKit.screenGui("EventVipUI", displayOrder)`, Frame `Banner` (`UiKit.card`, `Active = false`, `Interactable = false`), label `Text` (centred, `TextWrapped`, `TextScaled`, `UITextSizeConstraint` Max = text size for `m.compact`, Min = `minTextSize`); layout via `UiKit.onLayout`. Loop every `ClientUpdateSeconds`: read `ReplicatedStorage` attributes `EventVipPhase` / `EventVipTarget`; visible only when phase is Announce or Active, target is a number, and neither `PlayerGui.StormUI.Banner` nor `PlayerGui.SocialToastUI.Toast` is visible (priority storm > social toast > VIP Night; same slot, never overlapping). Text `UiKit.localizedFormat(phase == "Active" and "eventVipActive" or "eventVipAnnounce", EventVip.formatDuration(target - workspace:GetServerTimeNow()))`, set only when changed. `Effects.play("Notice")` once when the phase turns Active. The client decides only what it shows; money never reads it.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `EventVip_Test.lua` | phase boundaries | `AnnounceAt-1` None; `AnnounceAt` Announce left 86400; `StartsAt-1` Announce left 1; `StartsAt` Active left 18000; `EndsAt-1` Active left 1; `EndsAt` None |
| `EventVip_Test.lua` | multiplier only inside the window | `multiplierAt(StartsAt)` 3, `(EndsAt-1)` 3, `(StartsAt-1)` 1, `(EndsAt)` 1 |
| `EventVip_Test.lua` | invalid config is off | `Enabled=false`, `StartsAt>=EndsAt`, `AnnounceAt>StartsAt` → None; multiplier 1, 1.5, 11, `0/0` → `multiplierAt` 1 |
| `EventVip_Test.lua` | formatDuration | 18000 "5:00:00", 86400 "24:00:00", 59.2 "0:01:00", 0 and -3 "0:00:00" |
| `EventVip_Test.lua` | clock test offset | `setOffsetForTest(StartsAt - os.time())`: `activeNow` true, `multiplierNow` 3; `setOffsetForTest(nil)` restores offset 0 (clear also on failure) |
| `CustomerSimulationService_Test.lua` | an event sale pays 3x without using a pending VIP | `vipGuests = 1`, `vip=false`, event 3: cash `3 x price`, `vipBonus` and history `VipBonus` `2 x price`, `sale.vip` and `sale.eventVip` true, `vipGuests` 1, order `salePrice` = price |
| same | an event sale ignores the storm, cash x2 applies | storm 3, cash 2, event 3: cash `6 x price`, `stormMultiplier` 1, `stormBonus` nil, `bonus` `3 x price` |
| same | a paid VIP in the window pays 10x and uses one | `vipGuests = 1`, `vip=true`, event 3: cash `10 x price`, `vipGuests` 0, `eventVip` nil |
| same | an invalid event multiplier is a normal sale | event nil, 1, 1.5, 11 each: cash = price, `vipBonus` nil |
| `CompanyStateService_Test.lua` | event source through the service | `stormSaleDelta` pattern via `visitForTest`: source `→3` cash `3 x price`; source nil, `→1.5`, erroring source → `1 x price` |
| `VipGuestService_Test.lua` | no offer spawns in the window | harness option `h.event` via `eventActive`; tutorial done, event on, run 700 → 0 spawns; event off, run 19 → 0, run 1 → 1 Offer spawn |
| same | the window sends a waiting offer away and blocks the prompt | offer spawned (promptable true); event on; run 1 → `dismisses` has it, state WalkingOut, `promptable` false |
| same | a pending VIP is still served in the window | event on, pending 1, run 1 → one `paid = true` spawn |
| `CustomerNpcService_Test.lua` | VIP look in the window | fake world records the `vip` arg of `spawnCar`/`spawnAvatar` in a separate `vipLooks[visitId]` table (existing log calls unchanged); deps `eventVip → true`: a normal arrival gets look true, `visit.vip` nil, settle `vip` false; `eventVip` absent → look false |
| `UiTheme_Test.lua` | VIP Night banner layout | sizes of the storm test + `PHONES` + 1280x720, 1366x768: frame inside screen, `w >= 200`, no overlap with `hud.hud`, `hud.rail`, `hud.toast`, `tutorialBarLayout(m).frame`; text inside frame; `hudTextWidth(en eventVipActive with "4:59:59", size) <= 2 x text.w` and `text.h >= 2 x size` (size by `m.compact`) |

## Playtest (Studio, via playtester)
Now (money). Step **117 `EVENT_VIP`** (needs `03`, R = the real player), new `Steps/EventVip.lua`, installed in `RunPlaytest.lua` after `"BoostHud"` (`"EventVip", -- CM2-EVENTVIP (step 117)`); helpers from `ctx` as in `Steps/Shop.lua` (`visit`, `placeOne`, `bayWith`, `orderTrees`, `awaitDelivery`, `snap`, `poll`, `call`).
1. Setup: tutorial Done (`Tutorial.Skip`), `stormNow {calm}`, `eventVip {clear}`, `vipReset`, `trafficMode {direct}`; place a Medium Douglas Fir; `visit(R, 8)` → `P = delta / salePrice` (integer ≥ 1).
2. `eventVip {active}` → returns phase Active, multiplier 3; within 3 s `ReplicatedStorage` `EventVipPhase == "Active"` and `EventVipTarget - GetServerTimeNow()` in 17990..18000.
3. Place a tree, `visit(R, 8)` → cash delta `== 3 x salePrice x P`; `vipState().pending == 0` (unchanged).
4. `vipSpawn {paid=false}`: within 40 s his npc row is gone or WalkingOut/Departing; `vipState().promptable` never true while polled.
5. `eventVip {announce}` → `EventVipPhase == "Announce"`, target − now in 590..600.
6. `eventVip {clear}` → attributes nil; a placed tree, `visit(R, 8)` → delta `== salePrice x P`.
7. Cleanup, also on failure: `eventVip {clear}`, `vipReset`, `stormNow {auto}`.
8. Client (MCP or by eye) during 2-3: `PlayerGui.EventVipUI.Banner` visible, text starts "VIP Night!", countdown falls each second, a walking customer shows the VIP look and sports car; at 666x374 and ≥ 1280x720 no overlap with pills, tiles, toast row; during a forced storm (`stormNow {start}`) the VIP banner hides and returns after.

## Acceptance
- `lune run tools/check.luau` green: stylua, selene, rojo build, headless = base count on the branch + 15 new, 0 failed.
- Backlog 54r: inside the window a sale adds `salePrice x (PriceMultiplier - 1)` as `VipBonus` and leaves `vipGuests` unchanged; outside unchanged; `StartsAt` inclusive, `EndsAt` exclusive; no offer spawn and no `VipGuest` prompt in the window; a pending paid VIP is still served (10x, consumes one); banner and countdown from `AnnounceAt`; Studio step 117 PASS.
- No new remote, no save field, no product; client code never feeds money.

## Out of scope
The paid VIP (10x, 5 R$), `PassVip`, picks or patience for event customers, a banner icon, merge before 2026-12-10 09:00 CET.

## Amendment 1 (2026-12-07)
Step 9 en `eventVipActive` = `"VIP Night! All customers are VIPs. Ends %s"` (7 words; the old text had 9, over the CM2-KID3 limit of 8 in `Localization_Test`); `eventVipAnnounce` en 4 / de 4 and de `eventVipActive` 8 words stay unchanged and within limit 8.

## Amendment 2 (2026-12-07, from CM2-LEAK22)
Smoke+117 fails 22 LEAK_CHECK: step 117 makes three `visit(R.userId, 8)` sales and leaves their open orders (car and pickup tree, 120 s) on R's plot. On `wip/CM2-EVENTVIP`, `Steps/EventVip.lua`: `addStep("117", "EVENT_VIP", { "03" }, ctx.withNpcCleanup(function(): string ... end))`, inner function unchanged (its cleanup (7) runs first, then `resetCustomers`); add `ctx.withNpcCleanup` to the locals or call it via `ctx`. Header (7) gets: `then withNpcCleanup expires the open orders (CM2-LEAK22)`. Studio: smoke with only {"117"}: 22 PASS.
