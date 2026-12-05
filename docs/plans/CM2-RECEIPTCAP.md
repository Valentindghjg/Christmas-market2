# CM2-RECEIPTCAP — A paid receipt is never consumed without its full value

Written by: `planner-high`. Implemented by: `implementer-opus`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Every developer-product receipt that returns `PurchaseGranted` has put its full value into the save. Where the full value would break a save invariant, the receipt returns `NotProcessedYet` (nothing written, nothing acknowledged) and the buyer gets a toast; Roblox retries it on the next join.

## Source of truth
- Base-chat ruling 2026-12-05 (owner delegation), DECISION_LOG "CM2-RECEIPTCAP": requirement, lean (grant over the cap), NotProcessedYet + toast only where an overflow breaks an invariant, idempotency unchanged, tests now, time box.
- Finding from planning CM2-DECORECON-b A2 (same pattern, decor crate > 999).

## Implementer tier
Tier: L. Reason: money and purchases in the live receipt path, save validation bounds, concurrency (receipt races).

## Audit (origin/main 7e1058c)
| Product | Cap or clamp in the grant | Overflow-safe? | Decision |
|---|---|---|---|
| CashPinecone, CashSleigh, CashCabin, CashVillage, CashMountain | none (`state.cash += cash`; validator: integer ≥ 0, no max) | yes | no change; race test |
| StarterPack | none; `perPlayer` checked only at prompt | yes | no change (a 2nd receipt in a race grants in full); race test |
| BoostCashX2 | `apply`: `math.min(before + 1800, 21600)` cuts; validator and `normalize` bound 21600 | yes, with a raised save bound | full grant over the 21600 soft cap up to new bound `BoostHardCapSeconds` 57600; above: NotProcessedYet + toast |
| BoostRested | none (staff energy set to Max) | yes | no change; race test |
| VipGuest | `apply`: `math.min(before + 1, PendingCap 20)` cuts; validator bound 20; prompt only at pending 0 | no: 20 is the save invariant (no lower soft cap) | at 20: NotProcessedYet + toast; below: +1 (race receipts all count) |
| Passes (4) | no receipt; perks are runtime and recomputed | n/a | none |
| Not-ready products (SpecialTrees, Event, PremiumDecor) | grant `{}`, `owned` +1 only | n/a (never prompted) | none; DECORECON-b adds its rule to `Purchases.fits` |
| All: `owned` count `math.min(+1, 10000)` | counter only, no value | yes | none |
| All: receipts trimmed to `MaxSaveReceipts` 100 | idempotency record, not value | n/a | unchanged (ruling: idempotency stays) |
| Secondary: `CompanyQuests.grantReward` `math.min(before + s, 21600)` | would LOWER a paid boost over 21600 | no | `math.max(before, …)` |
| Secondary: `Purchases.normalize` clamps CashX2 to 21600 on every load | would cut the overflow on rejoin | no | clamp to the hard bound |

57600 = 21600 + `LedgerPendingCap` 20 × 1800 (one buyer's most in flight): refusal practically unreachable, validator still bounded.

## Skill checks
- monetization: grant value only from the server receipt handler; return `PurchaseGranted` only after the full benefit is saved; any failure stays `NotProcessedYet` (retry on rejoin, no invented timer, no waiting loop).
- monetization: test duplicates, absent players, failed saves and races against the real save validator.
- data: one bad value fails the save; every new bound must pass `BusinessState.validate` on write and on reload (no clamp on load below a granted value).
- security: new hooks only in `StudioTestService`; no new remote.
- luau: `--!strict`, integer checks with the existing `isFiniteInteger`; no yields inside `_withSession` callbacks.
- localization: new keys in `en` and `de`.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/ShopConfig.lua` | Change | `BoostHardCapSeconds` |
| `src/shared/Purchases.lua` | Change | `fits`, `apply` without clamps, validator and `normalize` bound |
| `src/server/Services/CompanyPurchases.lua` | Change | `grantPurchase` refuses on `fits`; two test instruments |
| `src/server/Services/MonetizationService.lua` | Change | `onRefused` dep, header comment |
| `src/server/Services/CompanyQuests.lua` | Change | reward never lowers the boost |
| `src/server/main.server.lua` | Change | wire `onRefused` → toast |
| `src/server/Services/StudioTestService.lua` | Change | `shopSetBoost`, `vipSetPending`; `shopClearBoosts` ticks the hard bound |
| `src/shared/Localization.lua` | Change | 2 keys × en/de |
| `tests/studio/Cases/Purchases_Test.lua` | Change | updated + 1 new test |
| `tests/studio/Cases/MonetizationService_Test.lua` | Change | 5 new tests, `onRefused` in `setup` |
| `tests/studio/Cases/AdventService_Test.lua` | Change | 1 new test |
| `tests/studio/Playtest/Steps/Shop.lua` | Change | steps `51r`, `102r` and their header lines |
| `docs/TEST_PLAN.md` | Change | full-mode list/count +2 (`51r`, `102r`) |

## Data and config
- `ShopConfig.BoostHardCapSeconds = 57600` (PROVISIONAL; comment: "CM2-RECEIPTCAP: save bound for Cash Rush; BoostCapSeconds + LedgerPendingCap x 1800; only receipts go over BoostCapSeconds"). `BoostCapSeconds` 21600 stays the soft cap for prompts, quests, Advent and the community boost.
- `GameConfig.VipGuest.PendingCap` 20 unchanged (hard bound).
- No schema bump: the validator only widens. Roll forward only: an older build clamps CashX2 to 21600 in `normalize` (no lockout); the publish restarts all servers (PC-31).

## Steps
1. `ShopConfig.lua`: add `BoostHardCapSeconds` after `BoostCapSeconds`.
2. `Purchases.lua`:
   - New `function Purchases.fits(state: any, product: ShopConfig.Product): (boolean, string?)`: grant = `product.grant or {}`; if `type(grant.boostSeconds) == "number"` and `state.purchases.boosts.CashX2 + grant.boostSeconds > ShopConfig.BoostHardCapSeconds` → `false, "BoostFull"`; if `type(grant.vipGuest) == "number"` and `Purchases.vipPending(state) + 1 > GameConfig.VipGuest.PendingCap` → `false, "VipFull"`; else `true, nil`.
   - `apply`: boost `after = before + grant.boostSeconds` (no `math.min`); VIP `after = before + 1` (no `math.min`). Header comment of `apply`: "Callers check hasReceipt and fits first (CompanyPurchases.grantPurchase); apply never cuts a grant (CM2-RECEIPTCAP)." VIP block comment: "fits keeps it ≤ PendingCap".
   - `isValid`: CashX2 bound `ShopConfig.BoostHardCapSeconds`. `normalize`: clamp CashX2 to `ShopConfig.BoostHardCapSeconds`. vipGuests bound and clamp unchanged.
3. `CompanyPurchases.lua` `grantPurchase`: inside the `_withSession` callback, after the `hasReceipt` check: `local fits, refuse = Purchases.fits(state, product); if not fits then return false, refuse end`. Read the results as `local entered, applied, refused = self:_withSession(...)`. After `if not entered then … end` add `if refused ~= nil then return false, refused, false end` (no save, nothing dirty, no revision). Update the doc comment: "(false, "BoostFull" | "VipFull", false) when the full grant does not fit the save; nothing is written."
   - New test instruments next to `clearVipForTest`, same pattern (`_withSession`, `session.dirty = true`, return false without a healthy session): `CompanyStateService:setBoostForTest(companyId: string, seconds: number): boolean` sets `state.purchases.boosts.CashX2 = seconds`; `CompanyStateService:setVipPendingForTest(companyId: string, count: number): boolean` sets `state.purchases.vipGuests = count`. Comment: "CM2-RECEIPTCAP, Studio test instrument only".
4. `MonetizationService.lua`:
   - deps comment: add `onRefused(userId, companyId, product, errorCode)?` (CM2-RECEIPTCAP: the full grant did not fit; toast).
   - `_process` step 3, inside `if not granted then`: before the warn, `if grantError == "BoostFull" or grantError == "VipFull" then local ok, err = self:_dep("onRefused", userId, companyId, product, grantError); if not ok then warn(string.format("[ChristmasMarket2] purchase refusal hook failed: %s", tostring(err))) end end`. Return stays `NOT_PROCESSED`; the ledger entry stays bound (the retry re-binds the same save as `Bound`, or moves it per the existing `Other` path).
   - Header: add one line "A receipt whose full value does not fit the save (Purchases.fits) stays NotProcessedYet; nothing is ever granted cut (CM2-RECEIPTCAP)."
   - `_prompt` `BoostFull` check unchanged (soft cap 21600).
5. `CompanyQuests.lua` `grantReward`: `local after = math.max(before, math.min(before + boostSeconds, ShopConfig.BoostCapSeconds))`; comment "never lowers a paid boost over the soft cap (CM2-RECEIPTCAP)". The `boostSeconds > BoostCapSeconds` argument check stays.
6. `main.server.lua` deps: `onRefused = function(userId: number, _companyId: string, _product, errorCode: string) local player = Players:GetPlayerByUserId(userId); if player then tell(player, if errorCode == "VipFull" then "shopReceiptWaitVip" else "shopReceiptWaitBoost") end end,` right after `onApplied`.
7. `Localization.lua`, next to `shopThanks` in each table:
   - en `shopReceiptWaitBoost = "Your Cash Rush is full. Your boost comes the next time you join."`, `shopReceiptWaitVip = "Your VIP line is full. Your VIP guest comes the next time you join."`
   - de `shopReceiptWaitBoost = "Dein Cash Rush ist voll. Dein Boost kommt beim nächsten Beitreten."`, `shopReceiptWaitVip = "Deine VIP-Schlange ist voll. Dein VIP-Gast kommt beim nächsten Beitreten."`
8. `StudioTestService.lua` (Robux shop block):
   - `shopClearBoosts`: tick `ShopConfig.BoostHardCapSeconds` instead of `BoostCapSeconds`.
   - `commands.shopSetBoost(arg)`: `{userId: number, seconds: integer 0..BoostHardCapSeconds}` else `failure("BadArgument")`; `companyIdFor` nil → `failure("NoActiveSave")`; `companies:setBoostForTest`, then `companies:flushDirty(true)`; `success({ seconds = arg.seconds })`.
   - `commands.vipSetPending(arg)`: `{userId: number, count: integer 0..GameConfig.VipGuest.PendingCap}`, same pattern with `setVipPendingForTest`; `success({ pending = arg.count })`.
9. `Steps/Shop.lua`: add the two steps below with `addStep("51r", "SHOP_RECEIPT_RACE", { "02a" }, raceStep)` after step 53 and `addStep("102r", "VIP_RECEIPT_RACE", { "03" }, ctx.withNpcCleanup(vipRaceStep))` after 102; header lines in the step-details comment; purchase IDs via the existing `purchaseId("51r-a1")` etc.
10. `docs/TEST_PLAN.md`: add `51r` and `102r` to the full-mode description and raise its step count by 2.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| Purchases_Test | rejects broken purchases (existing) | mutation now `CashX2 = BoostHardCapSeconds + 1` |
| Purchases_Test | "grants boost over the soft cap and trims receipts" (replaces "caps boost time and trims receipts") | 13 BoostCashX2 applies → CashX2 23400, each `applied.boostSeconds` 1800, `isValid` true; receipts trim part unchanged; `CashX2 = 99999` → `normalize` → 57600 |
| Purchases_Test | VIP apply test (existing) | loop only to `cap` (20): pending 20, `isValid` true; replace the "vip-over" apply lines with `fits` → `false, "VipFull"` |
| Purchases_Test | "fits refuses only what breaks the save" (new) | `BoostHardCapSeconds == 57600`; CashX2 55800 → BoostCashX2 fits; 55801 → `false, "BoostFull"`; pending 19 → VipGuest fits; 20 → `false, "VipFull"`; StarterPack, CashMountain, BoostRested fit at any boost/pending |
| MonetizationService_Test | `setup`: add `refused = {}` and dep `onRefused = function(_, _, product, code) table.insert(env.refused, product.key .. ":" .. code) end` | — |
| MonetizationService_Test | "two Cash Rush receipts in a race both grant in full" (new) | CashX2 19800; `Shop.Prompt BoostCashX2` ok twice (prompts 2); two `processReceiptByKey("BoostCashX2", …)` with ids `rush-1`, `rush-2` → both `PurchaseGranted`; CashX2 23400; stored CashX2 23400; `BusinessState.validate(state)` true; prompt now `BoostFull`; `unloadCompany`, `loadCompany(COMPANY_A, USER)` → CashX2 23400 |
| MonetizationService_Test | "a Cash Rush receipt over the save bound waits and toasts" (new) | CashX2 56000 → `NotProcessedYet`, CashX2 56000, `hasReceipt` false, `ledgerOf(env).pending["rush-x"]` set, `env.refused` = `{"BoostCashX2:BoostFull"}`, `#env.applied` 0, revision unchanged; CashX2 set 0 → same id → `PurchaseGranted`, CashX2 1800, `#env.refused` 1, `#env.applied` 1, ledger done; a third call → `PurchaseGranted`, CashX2 1800 |
| MonetizationService_Test | "a VIP receipt at PendingCap waits and toasts" (new) | vipGuests 20 → `NotProcessedYet`, pending 20, `env.refused` = `{"VipGuest:VipFull"}`, no VipGuest in `env.applied`; `Purchases.consumeVip` once → same id → `PurchaseGranted`, pending 20, stored 20 |
| MonetizationService_Test | "two VIP receipts in a race both count" (new) | pending 0, ids `vip-a`, `vip-b` → both `PurchaseGranted`, pending 2, stored 2, `#env.applied` 2 |
| MonetizationService_Test | "cash, Starter and Rested receipts in a race grant in full" (new) | 2 × CashMountain (+180000), 2 × StarterPack (+40000 cash, +1500 reputation, the second while `_unlocked` is already true), 2 × BoostRested (both granted, staff energy Max) → all `PurchaseGranted`, stored cash equals live cash, `#env.refused` 0 |
| AdventService_Test | "a reward boost never lowers a paid boost" (new) | CashX2 23400 → `grantReward(…, "AdventReward", 0, 0, { boostSeconds = 1800 })` ok, `result.boostSeconds` 0, CashX2 23400, `BusinessState.validate` true |

Expected: `1577/1577` (origin/main 7e1058c `1570/1570` + 7); on a newer `main`: its count + 7.

## Playtest (Studio, via playtester)
Not batched (base-chat ruling): smoke run plus `only = { "02a", "03", "51", "51r", "52", "53", "102", "102r" }`. Steps 51, 52, 53, 102 must stay green unchanged.
1. `51r SHOP_RECEIPT_RACE` (R, deps 02a): (a) two CashPinecone receipts `pt51r-a1`, `pt51r-a2` → both `PurchaseGranted`, cash +2400; (b) two StarterPack receipts `b1`, `b2` → both `PurchaseGranted`, cash +40000, reputation +1500; (c) `shopSetBoost 21600`, BoostCashX2 `c1` → `PurchaseGranted`, CashX2 in 23390..23400; `rejoin R` → CashX2 ≥ 23370 (loaded unclamped); (d) `shopSetBoost 57000`, BoostCashX2 `c2` → `NotProcessedYet`, CashX2 in 56990..57000, `c2` not in the save's receipts, `shopLedger` pending has `c2`; `shopSetBoost 0`, `c2` again → `PurchaseGranted`, CashX2 in 1790..1800, `c2` in ledger done; (e) two BoostRested receipts `e1`, `e2` → both `PurchaseGranted`; (f) `shopClearBoosts` → CashX2 0. Returns a summary string.
2. `102r VIP_RECEIPT_RACE` (R, deps 03, `withNpcCleanup`, `vipReset` at start and end, also on failure, as step 102): `vipSetPending 20`, `vipGrant pt102r-1` → `NotProcessedYet`, `vipState` pending 20; `vipSetPending 0`, `vipGrant pt102r-1` → `PurchaseGranted`, pending 1; `vipGrant pt102r-2` → `PurchaseGranted`, pending 2 (read at once after each call).
3. Optional, no gate: R sees the boost toast in 51r (d).

## Acceptance
- `lune run tools/check.luau` → `CHECK PASS`, tests `1577/1577`.
- No receipt path returns `PurchaseGranted` with less than the product's full grant (headless tests above; `Purchases.apply` has no `math.min` left).
- BoostCashX2 over the 21600 soft cap is granted in full, saved, validated and kept after reload; only above 57600 it is `NotProcessedYet` with the toast and granted in full on retry.
- VipGuest at 20 pending is `NotProcessedYet` with the toast, granted in full once there is room; two VIP receipts in a race both count.
- Quest, Advent and community-boost rewards never lower a boost over the soft cap.
- Idempotency unchanged: replays stay `PurchaseGranted` with no second grant (existing tests green).
- Studio: 51, 52, 53, 102, 51r, 102r PASS plus smoke.
- Time box: not green and merged by Sun 2026-12-06 10:00 CET → stays on `wip/CM2-RECEIPTCAP`, becomes a post-ad row (first in the post-ad merge order, before GAMEPAD); the 12:00 freeze has priority.

## Out of scope
- Decor crate (CM2-DECORECON-b amends `Purchases.fits` and the `onRefused` toast map with `"DecorFull"`).
- Soft caps, prompt checks, receipt ring, ledger, idempotency; make-goods for past cuts (none known).

## Amendment 1 (2026-12-05)
Cause: the step 7 texts break Localization_Test "CM2-KID3" (unclassed keys fall in the error class, ≤ 8 words); the toasts also need the error style. Shortened, no ALLOW entry, same family as DECORECON-b ("Crate full! Make space, item comes on rejoin." / "Kiste voll! … kommt nächstes Mal.").

**Step 7 strings replace the ones above (exact):**
| Key | en | de |
|---|---|---|
| `shopReceiptWaitBoost` | `Cash Rush full! Boost comes on rejoin.` (7) | `Cash Rush voll! Boost kommt nächstes Mal.` (7) |
| `shopReceiptWaitVip` | `VIP line full! Guest comes on rejoin.` (7) | `VIP-Schlange voll! VIP-Gast kommt nächstes Mal.` (6) |
Both keys stay in no class of the KID3 test (default error class, ≤ 8); do not touch `Localization_Test`.

**Error style:** yes. New step 7a: `src/client/WorldLabels.client.lua`, append both keys to `ERROR_TOAST_KEYS`:
`local ERROR_TOAST_KEYS = { handsFull = true, wrongCar = true, outOfReach = true, alreadyCarried = true, shopReceiptWaitBoost = true, shopReceiptWaitVip = true }` (one line, existing order kept; add a trailing comment `-- CM2-RECEIPTCAP: receipt waits for room`). Nothing else in that file changes.

**Files:** add row `| src/client/WorldLabels.client.lua | Change | both wait keys in ERROR_TOAST_KEYS (error toast style) |`.
**Playtest:** optional step 3 (51r boost toast) now also expects the red error badge; still no gate.
**Out of scope note:** DECORECON-b adds its `"DecorFull"` toast key to `ERROR_TOAST_KEYS` the same way.
