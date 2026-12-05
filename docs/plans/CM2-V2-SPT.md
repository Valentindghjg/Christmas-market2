# CM2-V2-SPT — Robux special trees orderable (TreeFrostcrown, TreeHollyberry)

Written by `planner-high`; implemented by `implementer-opus`; pipeline `cm2-task`.
Rule: all decided; anything missing → stop and report.
Branch: `wip/CM2-V2-SPT` (= `wip/CM2-FIRSMALL-B` @ d68bd33 + `origin/main` cff8bb7). Merge chain step 2 together with FIRSMALL-B (backlog Launch order item 3).

## Goal
Buying Frostcrown Fir or Hollyberry Spruce (149 R$) unlocks the species for good: on every save the buyer plays it is a supplier card, orderable in S/M/L, sold for about $1,740 (Medium). Without the owner's IDs both stay "Coming soon", never prompted.

## Source of truth
- Entry: `docs/archive/BACKLOG_DONE_2026-11-29.md` line 140 ("sells for ~$1,740 each, cheap to restock, attracts rich customers" OBSERVED text, numbers PROVISIONAL).
- DECISION_LOG 2026-12-05 "every Coming soon Robux item before the release" and the RECEIPTCAP ruling.
- Precedents: CM2-G9d D8 (24247bb, new species without a schema bump, backfill on load); DECORECON-b plan (`ready = (id > 0)`).

## Rulings (PROVISIONAL, reversible)
- **R1 What a purchase grants:** the existing per-player ledger unlock (`unlocks[productKey] = true`, written by `PurchaseLedgerService:finish` for `perPlayer` products). The save records only the receipt and `owned.<key>` +1; no stock. Ledger version 1, schema 29: **no schema bump**.
- **R2 Where it applies:** a save may order a special while one of its players on this server holds the unlock (like pass perks; runtime, never saved). When he leaves the card hides; stock already ordered, in bays or on display stays and sells.
- **R3 Prices:** both species Wholesale Small 60, Medium 80, Large 115; typical Medium 1740 (Small 1392, Large 2262 by the OBSERVED size multipliers). PROVISIONAL, from the OBSERVED "about $1,740" shop text.
- **R4 Rich customers:** every customer wants a special like an exact match (`Interest` 1); budgets already scale to each tree's own benchmark, so customers can pay ~$1,740. No spawn-rate effect.
- **R5 Not automatic:** the supplier recommendation and the Lot Manager never order specials; customers never pick a special as preferred species.
- **R6 Duplicate receipt** (two prompts in a race, two PurchaseIds): granted like StarterPack in CM2-RECEIPTCAP (owned 2, Robux counted, unlock stays one flag); the prompt refuses `AlreadyOwned` in the normal case. No make-good.

## Implementer tier
Tier: L. Reason: receipt path, money (order debit, sale), a remote error code, runtime state across services.

## Skill checks
- monetization: grant only in the receipt path; `PurchaseGranted` only after save and ledger commit; a replayed PurchaseId grants nothing; ID 0 never prompted; test failed finish, duplicates, other-save binding.
- security: the server re-checks the unlock in `placeCart`; card visibility is never trusted.
- networking: new error code in the `{ok, errorCode, revision, data}` envelope; no new remote.
- server-data: no new persisted field; new species keys backfilled in `migrate`.
- localization/game-design: new text only as keys in both tables; new numbers tagged PROVISIONAL.

## Files
Change only: `src/shared/{GameConfig,ShopConfig,BusinessState,CustomerProfile,LotStatsView,UiTheme,Localization}.lua`; `src/server/Services/{CompanyPurchases,CompanyStateService,PricingService,MonetizationService,PurchaseLedgerService,StudioTestService}.lua`; `src/server/main.server.lua`; `src/client/LotManagerTabs/SupplierTab.lua`; the test cases below; `tests/studio/Playtest/Steps/{Shop,Trees}.lua`; one bullet each in `docs/GAME_DESIGN.md` §11, `docs/TECHNICAL_ARCHITECTURE.md` §2, `docs/TEST_PLAN.md`, `docs/DECISION_LOG.md`.

## Data and config
`GameConfig.Trees` (append after `GiantNobleFir`), both with `requiredHqLevel = 1`, `rarity = "Special"`, `special = true`, `evidence = GameConfig.Evidence.Provisional`, `wholesale = { Small = 60, Medium = 80, Large = 115 }`:
- `FrostcrownFir` displayName "Frostcrown Fir"; `HollyberrySpruce` displayName "Hollyberry Spruce".
- `GameConfig.SpeciesOrder`: append `"FrostcrownFir", "HollyberrySpruce"` last (18; earlier supplier rolls keep their order).
- `GameConfig.Pricing.TypicalMediumOverride`: add `FrostcrownFir = 1740, HollyberrySpruce = 1740` with comment `-- CM2-V2-SPT: PROVISIONAL from the OBSERVED "about $1,740" shop text`.
- `GameConfig.SpecialTrees = { Interest = 1 } -- CM2-V2-SPT R4, PROVISIONAL`.
- `ShopConfig.Grant` gets `species: string?`. Products: `product("TreeFrostcrown", "SpecialTrees", 149, false, true, { species = "FrostcrownFir" })`, `product("TreeHollyberry", "SpecialTrees", 149, false, true, { species = "HollyberrySpruce" })`. After the `CREATED_IDS` loop: `if entry.category == "SpecialTrees" then entry.ready = entry.id > 0 end`. Update the `ready = false` comment (specials wait only for IDs).
- Strings (en / de): `raritySpecial` "Special" / "Besonders"; `supplierSpecialLocked` "Buy this tree in the Shop to order it." / "Kaufe diesen Baum im Shop, um ihn zu bestellen."; `shopSpecialThanks` "New tree unlocked! Order it at the supplier." / "Neuer Baum freigeschaltet! Bestell ihn beim Lieferanten."
- `UiTheme.SpeciesIcons`: `FrostcrownFir = "treespruce", HollyberrySpruce = "treespruce"`.
- Save: none new. Old saves: `BusinessState.migrate` already runs `backfillMediumPrices` and `backfillSupplierStock` over `GameConfig.Trees` (adds 1740 and base stock). Ledger: none new.
- Roll forward only (older builds may refuse the new stock keys); the RC10 publish restarts all servers, as for G9d-c.

## Steps
1. **GameConfig.** Add the data above and:
   - `GameConfig.isSpecial(speciesId: unknown): boolean` (a `Trees` entry with `special == true`).
   - `GameConfig.speciesUnlocked(speciesId: unknown, hqLevel: number, specials: { [string]: boolean }?): boolean`: unknown → false; special → `specials ~= nil and specials[speciesId] == true`; else the HQ rule as today.
   - `GameConfig.unlockedSpecies(hqLevel: number, specials: { [string]: boolean }?): { string }` passes `specials` on.
   - `GameConfig.speciesAtHqLevel`: skip special species.
   - `GameConfig.specialSet(list: unknown): { [string]: boolean }`: an array of strings → set of the entries that are special species; anything else → `{}`.
2. **ShopConfig** as in Data.
3. **BusinessState.placeCart**: new last parameter `specials: { [string]: boolean }?`. In the lock loop, per line: a special not in `specials` → `return false, "SpecialLocked"`; then `speciesUnlocked(line.speciesId, hq, specials)` → `"SpeciesLocked"` as today. The legacy single-line wrapper passes nil.
4. **CustomerProfile.interestIn**: first check `if GameConfig.isSpecial(placement.speciesId) then return GameConfig.SpecialTrees.Interest end` (after the existing argument guard).
5. **CompanyPurchases.install**: `CompanyStateService:setSpecials(companyId: string, specials)` stores a copy of the `true` keys that are `GameConfig.isSpecial`; `:specialsOf(companyId): { [string]: boolean }` (frozen `{}` when none); module `CompanyPurchases.specialsList(service, companyId): { string }` in `SpeciesOrder` order.
6. **CompanyStateService**: `SupplierPlaceOrder` passes `self:specialsOf(companyId)` as the new last argument of `placeCart`; `CompanyGetSummary` uses `pricing = PricingService.summary(state, self:specialsOf(companyId))` and adds `specials = CompanyPurchases.specialsList(self, companyId), -- CM2-V2-SPT`. `staffOrderTrees` (CompanyStaff) stays without specials (R5).
7. **PricingService.summary(state, specials: { [string]: boolean }?)**: `GameConfig.unlockedSpecies(Progression.hqLevel(state), specials)`.
8. **MonetizationService**:
   - `refreshPerks(companyId, excludeUserId)`: in the same player loop, for each product whose `grant.species` is a string and `self:_unlocked(userId, product.key)` → `specials[grant.species] = true`; after `setPerks` call `self._companies:setSpecials(companyId, specials)`.
   - `_process`: after each `_cacheRecord` that ends in `return GRANTED` (step 4 and the "Other"/"Applied" branch), when `product.grant` has a `species`, call `self:refreshPerks(companyId)`. The receipt order is unchanged (bind → `grantPurchase` with hasReceipt and `fits` → `finish` sets the unlock → `PurchaseGranted`; any failure `NotProcessedYet`).
   - `reloadForTest(userId: number)` = `self:onPlayerJoined(userId)` ("Studio test instrument only").
   - `_prompt`, `_state` unchanged (already `ComingSoon` for ID 0, `AlreadyOwned`/`Owned` once unlocked).
9. **PurchaseLedgerService:clearUnlockForTest(userId: number, productKey: string): (any, string?)**: one `_update` setting `unlocks[productKey] = nil` (changed only if set); returns like `finish`; "Studio test instrument only".
10. **StudioTestService**: `commands.shopUnlockReset {userId: number, productKey: string}` (else `BadArgument`): `ledger:clearUnlockForTest`, `monetization:reloadForTest`, `monetization:refreshPerks(companyIdFor(userId))`; `success()` or `failure(<code>)`.
11. **main.server.lua `onApplied`**: toast `"vipThanks"` (VIP), `"shopSpecialThanks"` (string `grant.species`), else `"shopThanks"`.
12. **SupplierTab**: error map `SpecialLocked = "supplierSpecialLocked", -- CM2-V2-SPT`; buy-view filter `GameConfig.unlockedSpecies(level, GameConfig.specialSet(summaryPart("specials")))`; sell view unchanged.
13. **LotStatsView.catalog**: `GameConfig.unlockedSpecies(level, GameConfig.specialSet(summary.specials))`.
14. **Playtest steps** (see Playtest) and the step header comments in `Shop.lua` and `Trees.lua`.
15. **Docs**: GAME_DESIGN §11 (R1-R5, numbers); TECHNICAL_ARCHITECTURE §2 MonetizationService (unlock in the ledger, runtime `setSpecials`); TEST_PLAN (51s, 64); DECISION_LOG entry "2026-12-05 — planner-high: CM2-V2-SPT rulings R1-R6 (plan docs/plans/CM2-V2-SPT.md; PROVISIONAL, reversible)", one line per ruling.
16. Existing tests assuming 16 species or every species reachable by HQ level: 18 species / skip `special`; name each changed assertion in the report.

## Tests (headless)
`MonetizationService_Test`: add `TreeFrostcrown = 1011, TreeHollyberry = 1012` to `IDS`; tests that need a promptable special set `env.config.byKey("TreeFrostcrown").ready = true`.

| Test case file | Test name | Asserts |
|---|---|---|
| GameConfig_Test | special trees are configured | 18 in `SpeciesOrder`, specials last; flags, wholesale, typical 1740 |
| GameConfig_Test | special trees need the unlock set | HQ 4 without set false, with set true; `unlockedSpecies(1, set)` = 4 starters + FrostcrownFir; no special in `speciesAtHqLevel(1..4)`; `specialSet({"FrostcrownFir","DouglasFir",3})` = `{FrostcrownFir = true}` |
| ShopConfig_Test | special tree products grant their species | `grant.species` a special, `perPlayer`, 149, `ready == (id > 0)`; one product per special |
| CustomerProfile_Test | a special tree interests every customer | `interestIn` = 1 for a special placement with any profile |
| CustomerSelection_Test | a displayed special sells within budget | one FrostcrownFir Medium at 1740, budgetPercent 100 → chosen, `salePrice` 1740 |
| BusinessState_Test | placeCart refuses a special without the unlock | nil, `{}` → `SpecialLocked`, nothing changes; with set → ok, cash −80 for 1 Medium |
| BusinessState_Test | an old save gets the specials on load | schema-29 fixture without them → valid, still 29, price 1740, `FrostcrownFir:Large` stock = BaseStock.Large |
| PricingService_Test | summary lists a special only when unlocked | row only with set; `typicalMedium` 1740, `wholesaleMedium` 80 |
| LotStatsView_Test | catalog shows unlocked specials | `specials = {"HollyberrySpruce"}` → its cell; without → none |
| MonetizationService_Test | a special tree receipt unlocks the species | `{USER, 1011, "st1", 149}` → granted; unlock, `robuxSpent` 149; save owned 1, cash same; `specialsOf(A)` has it; `applied` 1 |
| MonetizationService_Test | a replayed special tree receipt grants nothing more | same ID → granted; owned 1, 149, `applied` 1 |
| MonetizationService_Test | a failed ledger finish grants the unlock once on retry | `env.ledger.finish` replaced once (returns `nil, "LoadFailed"`, restores itself) → `NotProcessedYet`, owned 1, no unlock, specials empty; retry → granted, owned 1, unlock, specials set |
| MonetizationService_Test | a special receipt already saved in another save finishes there | like "finishes a purchase already saved in another save" with 1011: B owned nil, unlock, `specialsOf(B)` has it |
| MonetizationService_Test | two special receipts in a race both grant | "st1", "st2" → both granted; owned 2, 298, one flag |
| MonetizationService_Test | a teammate's unlock applies while he plays | USER, OTHER_USER on A; OTHER_USER unlocked → `specialsOf(A)` has it; `refreshPerks(A, OTHER_USER)` → empty; a FrostcrownFir placement stays in `sellableCounts` |
| MonetizationService_Test | special prompts: ComingSoon at ID 0, AlreadyOwned once unlocked | ID 0 → `ComingSoon`, 0 prompts; ready → 1 prompt; after the receipt `AlreadyOwned`, catalog `Owned` |
| PurchaseLedger_Test | clearUnlockForTest removes one unlock | two unlocks → one left, rest unchanged; missing key → no write |

Expected count: baseline of the branch + 17, all PASS.

## Playtest (Studio, via playtester)
Studio now (purchases): smoke plus 51, 51r, 51s, 52, 53, 64. Step 53 counts are unchanged (IDs still 0).
1. **51s SHOP_SPECIAL_TREE** (new, `addStep("51s", "SHOP_SPECIAL_TREE", { "03" }, specialStep)` in `Shop.lua`; `shopUnlockReset {R, TreeFrostcrown}` at start and end, also on failure; boosts and open orders as in step 52):
   (a) `act Company.GetSummary`: `specials` lacks FrostcrownFir; `act Supplier.PlaceOrder` lines `{FrostcrownFir, Medium, 1}` → `SpecialLocked`, cash unchanged.
   (b) `shopAction Shop.Prompt {productKey = "TreeFrostcrown"}` → `ComingSoon`; `shopPrompts` unchanged.
   (c) `shopReceipt {R, TreeFrostcrown, pt51s-<clock>, 149}` → `PurchaseGranted`; `shopLedger` unlock true, ID in `done`, `robuxSpent` +149; summary `specials` = {"FrostcrownFir"}, pricing row `typicalMedium` 1740; `snapshot` owned +1. Same call again → `PurchaseGranted`, nothing changes.
   (d) order FrostcrownFir Medium ×1 → ok, cash −80; delivery and stocking as in step 52 (S places it); `visit {S, 8}` until it sells; cash delta = `Economy.priceForSize(mediumPrices.FrostcrownFir, "Medium")` read before the visit.
   (e) after `shopUnlockReset`: summary `specials` empty again.
2. **64 TREE_ART** (change): `SPECIALS` in all three sizes (6 combos, was 2), all in art mode (FIRSMALL-B models, no `MissingArtAsset`); header comment updated.
3. Look (else BLOCKED → RC10 live check (8)): after (c) a "Frostcrown Fir" supplier card tagged "Special", three rows with pictures.

## Acceptance
- `lune run tools/check.luau` PASS (stylua, selene, rojo, tests = baseline + 17).
- Entry (a)-(e): one unlock per player, replay grants nothing, species on every save the buyer plays; config with evidence tags; S/M/L models; tests above; Studio 51s, 64 PASS.
- No schema bump (`SCHEMA_VERSION` 29, `LEDGER_VERSION` 1); no product created or enabled; both products stay "Coming soon" while their ID is 0.

## Merge notes
- After DECORECON-b (step 1): keep both `ready` lines in `ShopConfig`, both toasts in `onApplied`, both ID sets in the test `IDS`. FIRSMALL-B goes in the same push (contained here); step 64 ticks its L2.
- CM2-EVENTROBUX may reuse `grant.species` and `setSpecials` (only `special = true` species count).

## Follow-up: CM2-V2-SPT-ID (tier S, after the owner's direct confirmation)
Trigger: the two IDs relayed verbatim **and** the owner's direct OK to enable. Add `TreeFrostcrown = <id>, TreeHollyberry = <id>` to `CREATED_IDS` (`-- CM2-V2-SPT-ID`); counts from 2 more IDs (ShopView_Test soon −2, step 53 with ID +2 / `ComingSoon` −2); RELEASE_CHECKLIST rows get the IDs. Check PASS; Studio smoke, 53, 51s; owner live test purchase of one tree.

## Out of scope
Creating or enabling products; the event trees and pack (CM2-EVENTROBUX); a spawn-rate "rich customer" effect; a locked-card teaser in the supplier; make-good for duplicate receipts; Lot Manager ordering of specials.

## Amendment 1 (2026-12-05)
Implementer blockers after check 1614/1616. Overrides the sections named; everything else stands.
1. **Strings** (Data, replaces the two lines):
   | Key | en | de |
   |---|---|---|
   | `supplierSpecialLocked` (hint, 8-word limit) | "Buy this tree in the Shop first." | "Kauf diesen Baum zuerst im Shop." |
   | `shopSpecialThanks` (toast, 5-word limit) | "New tree! Order it now." | "Neuer Baum! Jetzt bestellen." |
   `Localization_Test`: add `shopSpecialThanks = true, -- CM2-V2-SPT` to `TOAST_KEYS` directly after `shopThanks = true,`. No other test-list change.
2. **Short name** (Data, new line): `GameConfig.SpeciesShortNames` gets `HollyberrySpruce = "Hollyberry", -- CM2-V2-SPT` (10 characters; "Placing Hollyberry" = 18 ≤ 22). `FrostcrownFir` gets none ("Placing Frostcrown Fir" = 22 fits). Short names are used only by `GameConfig.speciesShortName` in `StockingMode.client.lua` (placing-bar title); the supplier card, tags and order rows keep `displayName` "Hollyberry Spruce", so nothing else changes. GameConfig_Test "special trees are configured" also asserts `speciesShortName("HollyberrySpruce") == "Hollyberry"` (no new test).
3. **Step 51s (d)** (Playtest, replaces (d)): **everything runs on R** (S plays another save, so R's unlock cannot apply there); `shopUnlockReset {R, TreeFrostcrown}` at start, end and on failure as before. Order FrostcrownFir Medium ×1 → ok, cash −80 (one `supplierRestock` retry on `SupplierOutOfStock`); `awaitDelivery`; R places it via `ctx.freeSlot(R)` / `ctx.stockPayload(bay, x, z, 1)` with `speciesId` FrostcrownFir, `sizeId` Medium; `price = Economy.priceForSize(mediumPrices.FrostcrownFir, "Medium")` read before the visits. Up to `SPECIAL_VISITS = 6` times: `orderNumber = visit {R, 8}`; read the row with that `orderNumber` from `customerOrders R` (as `Storm.lua` `sale()` does); stop when its `speciesId == "FrostcrownFir"`, else `clearOrdersOf(R)`. The sale checks (no exact cash delta, since R may carry a paid multiplier, step 102): row found within 6 visits; `row.sizeId == "Medium"`; `row.salePrice == price`; cash delta of that visit `d > 0` and `d % row.salePrice == 0` (integer multiplier ≥ 1, like Storm's P). Return string reports `sold <salePrice> x<d / salePrice>`. Header comment in `Shop.lua` and the TEST_PLAN 51s line say "all on R" and this check.
4. **Counts**: no new test (Acceptance unchanged): expected `lune run tools/check.luau` **1616/1616 PASS** (the two failures fixed: Localization word limit, UiTheme "placement bar title fits its plaque").
