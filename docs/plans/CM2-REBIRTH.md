# CM2-REBIRTH — Rebirth: reset the market for a permanent cash bonus

`planner-high`, 2026-12-05 → `implementer-opus` (`cm2-task`); on a gap the implementer stops.
**Branch** `wip/CM2-REBIRTH` from `main` d291704. POST-AD: merges after Thu 2026-12-10 09:00 CET, last of the chain (Launch order item 3, step 7), after the rebase below.

## Goal
A save at HQ 4 restarts its market for a permanent sale bonus (+0.5 per rebirth, x1.5 … x6); paid things and owned decor stay.

## Source of truth
PRODUCT_SPEC bullet "Post-Christmas season and rebirth" (OWNER DECIDED 2026-12-04); DECISION_LOG 2026-12-04 item 2; `docs/BACKLOG_LATER.md` entry; SEASON2 design S4 (`wip/CM2-SEASON2-D`): SEASON2 stays on 29, REBIRTH takes 33.

## Implementer tier
Tier: L. Reason: schema 33 + migration, money multiplier, new rate-limited remote, session reload.

## Skill checks
- data: versioned schema; migrate, then normalize; finite integers in bounds or the record is refused.
- networking/security: payload exactly `{rebirths}`; requirement and permission only from server state; own limiter 2/60 s.
- networking: a requestId never runs twice; a new ID with the old count is `StaleRebirth`.
- monetization: no paid value removed. gui: phone first; button is no authority. localization: en/de keys, KID3.

## Rulings (into DECISION_LOG "planner-high: CM2-REBIRTH rulings")
| # | Ruling |
|---|---|
| RB1 | Schema **33** (31 G9d-b, 32 32/33b); on `main` after the rebase: 29 → 31 → 32 → 33. |
| RB2 | **Reset:** cash = `StartingCash` + kept paid cash (RB4); `progression = Progression.new()` (HQ 1, lot 0, parking 1, no electric netter); `layout = {placements = {}}`; `reservations`, `pendingOrders`, `customerOrders` = `{}`; `bays = Receiving.newBays()`; `onboarding.starterGranted = false` then `BusinessState.grantStarter(state)` (instant first order); `supplier = BusinessState.newSupplier()`; `staff = {Cashier = 0, LotWorker = 0, LotManager = 0}`; `staffEnergy = Staff.newEnergy()`; `breakArea = Staff.defaultBreakArea(state)` (after the layout); `appeal = Appeal.new()`. |
| RB3 | **Kept:** `purchases` whole; passes and V2-SPT unlocks (per player); `reputation`; all stats, `history`, `salesStats`, `nextOrderNumber`; `reviews`, `likes`, `quests`, `tutorial`, `dayCycle`, `eventPurchases`, `mediumPrices`, `autoPricing`, `decorInventory`, `cocoaMachine`; `onboarding.goalStep`/`netHintDone`; identity and team fields; `recentRequests`. |
| RB4 | **Paid cash survives:** `rebirth.paidCash` = cash granted by Robux receipts since the last rebirth (`Purchases.apply`); rebirth keeps `min(cash, paidCash)`, then `paidCash = 0`. Migration backfills it from `purchases.owned` × today's `grant.cash` (StarterPack, 5 Cash products; PROVISIONAL, generous). |
| RB5 | **Decor:** each placed decor goes back to `decorInventory` (+1); placed CocoaMachine entries are dropped, `cocoaMachine` stays true (COCOA1 R7). A crate over `Advent.DecorMaxCount` → `DecorFull`, nothing changes. Premium decor too. |
| RB6 | Only role `"Owner"` (`OwnerOnly`); no other player on the save on this server (`TeamOnline`; one server per save). |
| RB7 | Needs `Progression.hqLevel >= 4` (`NotEligible`) and `count < 10` (`MaxRebirths`). |
| RB8 | Multiplier `1 + 0.5 × count`, one more factor in `Purchases.cashMultiplier` (Golden Till x2 × Cash Rush x2 × rebirth, top x24); only sale bonuses, cocoa and tips stay flat. |
| RB9 | **World:** after success `main.server.lua` reloads the save (`saveSlots:play(userId, saveId, {reload = true})`, the Studio `rejoin` path); the final save writes the rebirth, the load rebuilds the world. Every world-changed flag is set too, so a failed reload still refreshes the plot; `data.reloaded` reports it. |
| RB10 | TUT5: tutorial kept (`Tutorial.reconcile` on load). CHECKOUTCARRY: carried trees go with `customerOrders`. RECEIPTCAP: `fits`, cap 57600 and the ledger unchanged; a receipt during the reload is `NotProcessedYet`, granted after it (and counted in `paidCash`). A paid VIP is consumed only at the sale (stays pending). SEASON2: slot ids unchanged. |

## Files
New: `src/shared/Rebirth.lua` (state, validation, multiplier, view, paid cash; requires GameConfig, ShopConfig, Progression), `src/server/Services/CompanyRebirth.lua` (mixin), `src/client/RebirthPanel.lua`, `tests/studio/Cases/Rebirth_Test.lua`, `CompanyRebirth_Test.lua`, `tests/studio/Playtest/Steps/Rebirth.lua`.
Change: `src/shared/` BusinessState, Purchases, GameConfig (`Rebirth` before `return`), Protocol, Localization, UiTheme (`LandIcons.Rebirth = "cash"`); `src/server/Services/` CompanyStateService, CompanyProgression (test field); `src/server/main.server.lua`; `src/client/LotManagerTabs/LandTab.lua`; tests BusinessState, Purchases, Protocol, Localization (existing schema literals `29` → `33`, expected version only); `RunPlaytest.lua`; docs (step 12).

## Data and config
`GameConfig.Rebirth = { RequiredHqLevel = 4, BonusPerRebirth = 0.5, MaxRebirths = 10, MaxPaidCash = 1000000000, RateLimit = { limit = 2, window = 60 }, evidence = GameConfig.Evidence.Provisional }` (PROVISIONAL, DECISION_LOG 2026-12-04).
Schema 33: `rebirth = { count: integer 0..10, paidCash: integer 0..MaxPaidCash }`; `BusinessState.SCHEMA_VERSION = 33 -- CM2-REBIRTH: rebirth`.

## Steps
1. **Rebirth.lua** (`--!strict`): `new()` → `{count = 0, paidCash = 0}`; `isValid(v)` (exactly those keys, integers in range); `count(state)` (0 if not a table); `multiplierFor(n)` = `1 + BonusPerRebirth * n`; `multiplier(state)`; `format(m)` = `string.format("%g", m)`; `backfillPaidCash(purchases)` (Σ integer `owned[key] >= 0` × `grant.cash` over products with `grant.cash > 0`, clamped; non-table → 0); `migrated(state)` → `{count = 0, paidCash = backfillPaidCash(state.purchases)}`; `normalize(state)` (nil → `new()`); `notePaidCash(state, cash)` (table `rebirth`, cash > 0, clamped); `view(state, isOwner)` → `{count, max, multiplier, nextMultiplier (nil at max), eligible, reason ("HqLocked" | "Max" | "OwnerOnly" | nil), requiredHqLevel}`, `eligible = reason == nil`; reason priority Max, HqLocked, OwnerOnly.
2. **BusinessState**: `new` and the legacy-v1 path set `rebirth = Rebirth.new()`. After the 28 → 29 block:
   ```lua
   -- Schema 33 (CM2-REBIRTH): no rebirth yet, paid cash backfilled (RB4). REBASE: keys on 32
   -- after the 31 -> 32 block once G9d-b and 32/33b are on main.
   if state.schemaVersion == 29 then
   	state.schemaVersion = 33
   	state.rebirth = Rebirth.migrated(state)
   end
   ```
   `Rebirth.normalize(state)` in the `== SCHEMA_VERSION` section before `validated`; `validate` refuses `not Rebirth.isValid(state.rebirth)` after the 35a check.
3. **Purchases**: `cashMultiplier` ends `multiplier *= Rebirth.multiplier(state)`; `apply` calls `Rebirth.notePaidCash(state, cash)` after `state.cash += cash`.
4. **Protocol**: `Actions.RebirthConfirm = "Rebirth.Confirm"` in `actionSet`; `hasExactKeys(payload, {rebirths = true})` else `UnexpectedField`; finite integer 0..MaxRebirths else `InvalidRebirths`.
5. **CompanyRebirth** `install(CompanyStateService)`: `setRebirthPresenceHandler(fn: (companyId) -> number)` (nil handler = 1); `_rebirth(state, userId, payload, companyId)`: checks in order, all before any change: not Owner → `OwnerOnly`; `payload.rebirths ~= Rebirth.count(state)` → `StaleRebirth`; `MaxRebirths`; `NotEligible`; presence > 1 → `TeamOnline`; `DecorFull`. Then RB5, RB2, `state.rebirth = {count = n + 1, paidCash = 0}`, `BusinessState.record(state, "Rebirth", 0)`; returns `{rebirths, multiplier, cash, keptPaidCash, decorReturned}`. `CompanyProgression.TEST_FIELDS.rebirths = {min = 0, max = 10}`; `setProgressionForTest` writes it to `state.rebirth.count`.
6. **CompanyStateService**: install after `CompanyDecorVisit`; `self._rebirthLimiter` (`GameConfig.Rebirth.RateLimit`, also in `forgetUser`) checked in `handle` for this action (`RateLimited`); `MEMBER_ACTIONS[RebirthConfirm] = true` (owner check is RB6); dispatch branch calls `self:_rebirth(...)`; on success this action sets `placementsChanged`, `ordersChanged`, `receivingChanged`, `breakAreaChanged`, `decorChanged`, `progressionChanged` true; GetSummary `rebirth = Rebirth.view(state, role == "Owner")`; `snapshotForTest` `rebirth = table.clone(state.rebirth)`.
7. **main.server.lua**: `companies:setRebirthPresenceHandler(function(companyId) return #saveSlots:playersOn(companyId) end)`; in `handleBusinessAction` after `afterOrderAction`, for `RebirthConfirm`: `saveId = string.match(companyId, "^save:(.+)$")`; `response.data.reloaded = saveId ~= nil and saveSlots:play(player.UserId, saveId, {reload = true}) == true`; `warn` on failure.
8. **Localization** (en / de after the cocoa keys; KID3: Title, Button, Yes, No into `LABEL_KEYS`, DoneToast into `TOAST_KEYS`):

| Key | en | de |
|---|---|---|
| rebirthTitle | Start Again | Neu starten |
| rebirthButton | Start again | Neu starten |
| rebirthYes | Yes, start! | Ja, los! |
| rebirthNo | No | Nein |
| rebirthAsk | Start over for x%s money forever? | Neu anfangen für x%s Geld für immer? |
| rebirthDoneToast | Bonus now x%s! | Bonus jetzt x%s! |
| rebirthCount | Restarts: %d of %d | Neustarts: %d von %d |
| rebirthBonusLine | Money bonus x%s, next x%s | Geld-Bonus x%s, dann x%s |
| rebirthKeepLine | Robux items and decor stay yours. | Robux-Sachen und Deko bleiben deins. |
| rebirthLocked | Needs HQ level 4. | Braucht HQ-Stufe 4. |
| rebirthMax | Top bonus reached! | Höchster Bonus erreicht! |
| rebirthErrorOwner | Only the owner can do this. | Nur der Besitzer kann das. |
| rebirthErrorTeam | Your team must leave first. | Dein Team muss erst gehen. |
| rebirthErrorDecor | Your decor box is full. | Deine Deko-Kiste ist voll. |
| rebirthErrorFailed | That did not work. Try again. | Das ging nicht. Versuch es nochmal. |

9. **RebirthPanel.lua** (ModuleScript): `open(options: {request: (string, {[string]: any}) -> any, rebirths: number, nextMultiplier: number, onDone: () -> ()})`. Lazy `UiKit.screenGui("RebirthUI", 25)`, `UiKit.window(panel, {dim = true})`, boxes from `UiTheme.communityPopupLayout(m, true)` (join = Yes, claim = No), pattern `CommunityPopup.client.lua`. Title `rebirthTitle`; picture = empty TextLabel with `UiKit.setIcon(picture, "cash", "top")`; body one line `rebirthAsk` (`Rebirth.format(nextMultiplier)`); Yes Primary, No Sand. `claimModal("Rebirth", hide)` (closes the Lot Manager) / `releaseModal`. Yes disables both buttons and sends `Rebirth.Confirm {rebirths = options.rebirths}`: `ok`, or `DuplicateRequest` with `previousResult == "Success"` → body `rebirthDoneToast` (`data.multiplier`, else nextMultiplier), hide after 2 s, `onDone()`; `StaleRebirth` → hide, `onDone()`; else body from `{OwnerOnly = "rebirthErrorOwner", TeamOnline = "rebirthErrorTeam", DecorFull = "rebirthErrorDecor", NotEligible = "rebirthLocked", MaxRebirths = "rebirthMax"}`, default `rebirthErrorFailed`, buttons on again. Attribute `RebirthState`: `Closed` | `Open` | `Busy` | `Done` | `Error`.
10. **LandTab**: `makeCard("Land_Rebirth", "Rebirth", "rebirthTitle", true)`, button text `rebirthButton`; `render` keeps `summary.rebirth`; card visible when it is a table; status `rebirthCount` (count, max); next line: eligible → `rebirthBonusLine`; `HqLocked` → `rebirthLocked`; `Max` → `rebirthMax`; `OwnerOnly` → `rebirthErrorOwner`; row2: `needs` = `rebirthKeepLine`, `gets` hidden; button only when eligible, opens `RebirthPanel.open({request = context.request, rebirths = view.count, nextMultiplier = view.nextMultiplier, onDone = context.refresh})`; `renderView` lists it after the workshop.
11. **Playtest**: `Steps/Rebirth.lua`, installed last in `RunPlaytest` (`"Rebirth", -- CM2-REBIRTH` after `"Exploit"`).
12. **Docs**: TECHNICAL_ARCHITECTURE, GAME_DESIGN (RB2-RB8), TEST_PLAN (106); PRODUCT_SPEC "No rebirth/prestige" → points to the 2026-12-04 decision; DECISION_LOG RB1-RB10; PROGRESS (Studio pending).

## Tests (headless)
| File | Test names (asserts) |
|---|---|
| Rebirth_Test (5) | "multiplier per count and cap" (0 → 1, 1 → 1.5, 2 → 2, 10 → 6; format "1.5", "2"); "isValid" (refuses nil, count 11, -1, 1.5, NaN, paidCash > Max, extra key); "backfill paid cash" (owned {CashPinecone 2, StarterPack 1, BoostCashX2 5} → 22400; bad counts ignored; non-table 0); "notePaidCash caps" (adds, clamps, ignores 0, negative, missing); "view" (HQ 3 HqLocked, HQ 4 eligible, 10 Max with nextMultiplier nil, member OwnerOnly) |
| BusinessState_Test (4) | "schema 33 new save" ({0, 0}, validates); "v29 migrates to 33" (CashPinecone 2 → paidCash 2400, rerun no-op); "v28 migrates on to 33"; "rebirth round-trips" ({3, 500} unchanged, nil → {0, 0}, `{count = "x"}` refused) |
| Purchases_Test (2) | "multiplier stacks" (rebirth 1: 1.5; pass + boost + 1: 6; + 10: 24); "apply notes paid cash" (CashPinecone +1200, BoostCashX2 +0) |
| Protocol_Test (1) | "Rebirth.Confirm payload" ({0} ok; extra key `UnexpectedField`; -1, 1.5, 11, "1", NaN, missing `InvalidRebirths`) |
| CompanyRebirth_Test (11) | "requirement" (HQ 3 `NotEligible`, 10 at HQ 4 `MaxRebirths`, record deep-equal); "owner only"; "team online" (presence 2); "reset set" (RB2 per field; cash 500000/paid 1200 → 1284, 300/1200 → 384; starter trees in a bay); "kept set" (RB3 deep-equal incl. receipts, owned, CashX2 3600, vipGuests 2; 2 placed decor +1 each; CocoaMachine unplaced, owned; rebirth {1, 0}); "idempotent" (same ID `DuplicateRequest` + `previousResult "Success"`, new ID {0} `StaleRebirth`, revision +1 once); "decor full" (crate 999 + placed → unchanged); "rate limit" (third in 60 s); "sale pays the multiplier" (`cashMultiplierOf` 1.5, `completeVisit` bonus `floor(paid × 0.5)`); "summary view" (member reason OwnerOnly); one more: "refusals change nothing" (each code: record deep-equal) |
| Localization_Test (1) | "rebirth keys" (every key in en and de, ≠ key) |

24 new tests: **1601/1601** on base d291704 (1577 + 24; a moved base: base + 24).

## Playtest (Studio, via playtester)
At the merge (after the rebase): smoke + `106 REBIRTH` (needs `02a`, `03`) + a full run:
1. `saveAction` Create "Playtest Rb", `playSave`; `act Rebirth.Confirm {rebirths = 0}` → `NotEligible`.
2. `setProgression {userId = R, hqLevel = 4, lotExpansion = 5, parkingTier = 4, cash = 500000, reputation = 3000}`; `shopReceipt` CashPinecone `studio-rb-<clock>` granted; `shopClearBoosts`.
3. Confirm → ok, `rebirths` 1, `multiplier` 1.5, `reloaded` true; within 30 s `CompanyReady`; `snapshot`: hqLevel 1, lotExpansion 0, cash 1284, count 1, reputation 3000, starter trees; plot `HqLevel` = `LotArt.hqLevel(1)`.
4. Same requestId → `DuplicateRequest`; new ID {0} → `StaleRebirth`; count 1.
5. `ensureDouglas`; `visit` → delta = salePrice + floor(salePrice × 0.5); `shopSetBoost` Cash Rush on, `visit` → salePrice + floor(salePrice × 2); `shopClearBoosts`.
6. `rejoin` → count 1, summary multiplier 1.5.
7. By hand (phone-size screenshots): card "Restarts: 1 of 10", no button; `setProgression hqLevel = 4` → button; tap → `RebirthState` Open, "x2"; No → Closed.
8. Always: `playSave` SAVE_A; `saveAction` Delete "Playtest Rb".

## Rebase (step 7, after G9d-b, 32/33b, DECORECON-b, SEASON2 on `main`)
| File | Resolution |
|---|---|
| BusinessState.lua | 29 → 31, 31 → 32, then the rebirth block with `== 32`; version 33; both `validate` checks; tests unchanged |
| CompanyRebirth.lua | RB2 adds `state.hqPlacement = HqFrame.default()` (32/33b) |
| Purchases.lua | DECORECON-b's decor grant stays; `notePaidCash` after the cash line |
| other shared files | union of both sides |
Then `lune run tools/check.luau` (new base + 24).

## Acceptance
- `lune run tools/check.luau` PASS (stylua, selene, 1601/1601, rojo build).
- Ticket (a)-(e): schema 33 + migration tests; `Rebirth.Confirm` on `{ok, errorCode, revision, data}`, rate-limited, idempotent, owner-only, codes as in steps 4-6; the test table; kid window (one picture, one line, two buttons, KID3); Studio 106 + smoke + full run at the merge.
- No paid value lost (RB3, RB4). No merge before Thu 2026-12-10 09:00 CET.

## Out of scope
Rebirth leaderboard, badge or rewards; rising requirement; HUD multiplier; any Robux product; EconomySim retuning.

## Amendment 1 (2026-12-05): review findings
| # | Decision (overrides the sections above) |
|---|---|
| A1 | RB10 exact: `_awaitSave` polls `isAvailable` up to `ShopConfig.ReceiptWaitSeconds` (60); a receipt during the reload grants after it in the same call; past 60 s `NotProcessedYet`, Roblox retries. Both count in `paidCash`. |
| A2 | `data.reloaded == false`: the rebirth is done (saved or retried in memory). Panel body `rebirthReloadFailed`, state `Done`, hide after 3 s, `onDone()`. Pure `Rebirth.doneKey(data) -> string` (`reloaded == false` → `rebirthReloadFailed`, else `rebirthDoneToast`) used by the panel. |
| A3 | Backfill kept, PROVISIONAL for the owner. Effective rule for old and new paid cash alike: keep `min(cash, paidCash)`; spending never lowers `paidCash`. Max advantage: once, at the first rebirth, up to Σ cash bought with Robux before schema 33, capped by cash on hand; never more than was paid. |
| A4 | `validate` bounds cash only to finite integer ≥ 0 (no top), so earned cash never fails a save. `summaryOf` returns nil over `SaveSummary.MAX_CASH` (1e12; a stale card): change to `cash = math.min(state.cash, SaveSummary.MAX_CASH)`. |
| A5 | `rebirthAsk` en `Market starts new. Money x%s forever.` / de `Markt startet neu. Geld x%s für immer.`. |
| A6 | `TEST_FIELDS.rebirths` is reached only by `setProgressionForTest` ← `StudioTestService` `commands.setProgression` ← `StudioTestHook` (ServerStorage BindableFunction), installed only when `RunService:IsStudio()` and the module exists (release build omits it). No `Protocol` action reaches it. |

**New key** (step 8 table, default class ≤ 8 words): `rebirthReloadFailed` en `Done! Join again to see it.` / de `Fertig! Komm wieder rein zum Anschauen.`; add it to the "rebirth keys" list. Also changed: `MonetizationService_Test.lua`.

**New tests (+5):**
| File | Test (asserts) |
|---|---|
| Rebirth_Test | "done key" (`{reloaded = true}`, `{}`, nil fields → `rebirthDoneToast`; `{reloaded = false}` → `rebirthReloadFailed`) |
| BusinessState_Test | "huge cash stays valid" (cash 2e12 validates; `summaryOf(...).cash == 1e12`) |
| CompanyRebirth_Test | "a rebirth without reload saves" (after success `saveCompany` ok; `unloadCompany` + `loadCompany` → count 1, cash as returned) |
| MonetizationService_Test | "a receipt during a rebirth reload waits and counts" (state.rebirth `{1, 0}`, `unloadCompany(A)`, `env.onWait` replays A at wait 2 → `PurchaseGranted`; reloaded cash +1200, `paidCash` 1200) |
| MonetizationService_Test | "a receipt with no save after a rebirth retries" (unloaded, no onWait → `NotProcessedYet`, waits 30; `play` A, retry → `PurchaseGranted`, `paidCash` 1200, cash +1200 once) |

**Count:** 29 new tests, **1606/1606** on d291704 (moved base: base + 29); Acceptance and Rebase lines read +29.
**Playtest:** step 3a after step 3: `shopReceipt` CashPinecone `studio-rb2-<clock>` → granted; `snapshot` cash 2484, `rebirth.paidCash` 1200.

## Amendment 2 (2026-12-05): held data and a tolerant record
Base: the staged merge `merge/rebirth2` (67121df0 + 55079984), 1781/1781.
| # | Decision (overrides above) |
|---|---|
| A7 | Rebirth filters `unknownHeld` (paid stays, reset goes): drop `trees`, `stock`, `customerOrders`, `supplierOrders`, `progression`; held `placedDecor` with a string `itemId` → `decor[itemId]` +1 (RB5), others stay; keep `decor`, `boosts`, `tutorial`, `goalStep` and unnamed keys. |
| A8 | `Rebirth.isValid` tolerant: table; `count` finite integer 0..`Rebirth.STORED_MAX_COUNT` (1000); `paidCash` finite integer ≥ 0, no top; unknown keys kept. Effects use `math.min(count, MaxRebirths)`. |
| A9 | Success writes `state.rebirth.count = n + 1; state.rebirth.paidCash = 0` (unknown keys stay). `notePaidCash` never lowers: `paidCash = math.max(paidCash, math.min(paidCash + cash, MaxPaidCash))`. |

**Steps on top of the merge (commit the merge first):**
1. `SaveTolerance.lua`: move the end-of-`restore` cleanup into `local function prune(state)`; add `function SaveTolerance.afterRebirth(state: any)` (A7; no-op unless `unknownHeld` is a table; a non-table `held.decor` keeps `placedDecor`; ends with `prune`).
2. `CompanyRebirth.lua`: call `SaveTolerance.afterRebirth(state)` right after `state.decorPlacements = {}`; A9 record write.
3. `Rebirth.lua`: `Rebirth.STORED_MAX_COUNT = 1000`; A8 `isValid`; `effectiveCount(state)` (A8 min); `multiplier` and `view.count` use it, reason `Max` on raw count ≥ max; A9 `notePaidCash`.
4. Docs: DECISION_LOG A7-A9; TEST_PLAN (+4, 107 1a/3b); PROGRESS.

**Tests (+4; "isValid" now: count 11, paidCash Max + 1, extra key valid; count 1001, -1, 1.5, NaN, paidCash -1/NaN, missing key, nil refused):**
| File | Test (asserts) |
|---|---|
| Rebirth_Test | "newer build record" (`{count = 15, paidCash = 5, future = {a = 1}}` valid; multiplier 6; view count 10, reason Max, nextMultiplier nil; paidCash 2e9 + note 100 stays 2e9) |
| SaveTolerance_Test | "afterRebirth" (all A7 parts + `futureThing`: decor `{X = 3}` from 2 + one placed, placed `{itemId = 5}` kept, reset parts nil, rest deep-equal; only reset parts → nil; nil, `"bad"` unchanged) |
| CompanyRebirth_Test | "a rebirth filters held data" (held decor, placedDecor, trees, stock, `progression {hqLevel = 9}`, boosts; record `{0, 0, future = "x"}` → ok, held per A7, `future` kept, count 1; save, unload, load → same) |
| BusinessState_Test | "newer rebirth record loads" (`{count = 15, paidCash = 2e9, future = true}` validates, round-trips) |

**Count:** **1785/1785** (1781 + 4); `lune run tools/check.luau` PASS.
**Studio (release gate):** smoke + `107 REBIRTH` + full run. `Steps/Rebirth.lua` 1a after step 1: hook `saveTolerance {op = "inject"}` ok, `ActiveSaveId` back in 10 s; 3b after step 3: `read` → `decor.StudioFutureDecor == 3`, `boosts.StudioFutureBoost == 60`, no `placedDecor`, `trees`, `supplierOrders`, else FAIL "held after rebirth: <key>".
**Freeze:** schema 33 only if check + Studio green by Sun 12:00 CET; else REBIRTH ships later as optional fields without a bump (own amendment), A7-A9 unchanged.
