# CM2-EVENTROBUX — Event Robux items: 3 event trees and the event decor pack

Written by `planner-high`; implemented by `implementer-opus`; pipeline `cm2-task`. All decided; anything missing → stop and report.
Status: planned 2026-12-05 on `wip/CM2-EVENTROBUX` (from `wip/CM2-V2-SPT` @ 1170aa5); code not started; sub-task CM2-EVENTROBUX-m (MODEL) and CM2-EVENTROBUX-ID (S) follow-ups below.

## Goal
`EventTreeCandlelight`, `EventTreeStarlight`, `EventTreeSnowberry` (199 R$) unlock a new special species per player for good, exactly like the V2-SPT specials; `EventDecorPack` (29 R$) puts the five Candlelight decorations ×3 into the active save's decor crate, once per receipt. Without IDs all four stay "Coming soon".

## Source of truth
- Backlog entry 38a (CLAUDE_BACKLOG on `main`); DECISION_LOG 2026-12-05 "every Coming soon Robux item before the release" (points 1, 3, 6).
- Plans CM2-V2-SPT (R1-R6, step 51s), CM2-DECORECON-b (+A2), CM2-RECEIPTCAP (`fits`, `onRefused`).

## Rulings (PROVISIONAL, reversible)
- **E1 Event tree = special species.** Three new `GameConfig.Trees` entries with `special = true`; the product grants `{ species = <id> }`, `perPlayer = true`. V2-SPT R1, R2, R4, R5, R6 apply unchanged.
- **E2 Sold always**, not only during an event: Advent1 (the only event listing them) ends 2026-12-06 00:00 UTC, before the release. Shop tab Event. `EventConfig` and the event panel unchanged.
- **E3 Value:** 199 R$ vs 149 R$ → typical Medium 2090 (1740 × 1.2), wholesale Small 70, Medium 95, Large 135 (all three species).
- **E4 Decor pack = the Candlelight set** (`CandleArch`, `CandleLanternPost`, `CandleWreathStand`, `CandleMiniFir`, `CandleStarSled`, 3 each; models exist, `assets/art/rbxm/Decor/Candle*`). Repeatable consumable, `perPlayer = false`, into the active save's crate.
- **E5 Full crate:** a pack whose any id would pass `Advent.DecorMaxCount` (999) after +3 is refused whole: prompt `DecorFull`; a receipt gets `fits` → `false, "DecorFull"` → `NotProcessedYet` (RECEIPTCAP pattern, nothing written, Roblox retries). No partial grant, no clamp loss.
- **E6 Models:** no event tree model exists. A tint alias of an existing species is rejected (a 199 R$ tree looking like a 149 R$ one; runtime recolor in 5 roles, ghost and shop viewport). New original models via the parametric Blender kit (`tree_common.py`), sub-task CM2-EVENTROBUX-m. The tree products may get IDs only after those models are uploaded (ID-step trigger), so no primitive tree is ever sold live.
- **E7 No schema bump** (save 29, ledger 1): unlock in the ledger, crate ids already valid (`EventConfig.isDecorItem`), `owned` per key as every product.

## Implementer tier
Tier: L. Reason: Robux receipt grants into the save's crate and the ledger, a new refusal in the RECEIPTCAP gate, prompt validation.

## Skill checks
- monetization: value only in `grantPurchase`'s session section; `PurchaseGranted` only after save + ledger commit; replayed PurchaseId grants nothing; a refused receipt stays `NotProcessedYet` and writes nothing; ID 0 never prompted.
- security: client sends only `productKey`; server re-checks ready, id, crate room, unlock in `placeCart`.
- networking: no new remote or error code.
- server-data: no new persisted field; new species backfilled by `migrate` (V2-SPT path); roll forward only.
- localization/game-design: new text as keys en+de within word limits; new numbers tagged PROVISIONAL.

## Step 0 — base
Before any code: if `origin/main` already contains both `wip/CM2-DECORECON-b` and `wip/CM2-V2-SPT`, `git merge origin/main`. Else `git merge origin/wip/CM2-DECORECON-b` (merge commit `Merge wip/CM2-DECORECON-b into wip/CM2-EVENTROBUX (CM2-EVENTROBUX)`) and resolve:

| Conflict | Resolution |
|---|---|
| `Purchases.refusal` (DECORECON-b) vs `Purchases.fits` (RECEIPTCAP) | Delete `refusal`; its premium check becomes a branch in `fits` (`return false, "DecorFull"`), before the boost check. `grantPurchase` keeps the RECEIPTCAP form only (one `fits` call). |
| `onRefused` signatures | Keep RECEIPTCAP `(userId, companyId, product, errorCode)`; `_process` calls it for `BoostFull`, `VipFull`, `DecorFull`; main.server maps `VipFull` → `shopReceiptWaitVip`, `DecorFull` → `shopDecorFullPending`, else `shopReceiptWaitBoost`. |
| All other conflicts | Keep both sides (V2-SPT merge notes); DECORECON-b's 9 IDs stay. |
| DECORECON-b A2 tests calling `refusal` / old `onRefused` | Port to `fits` / the 4-argument dep; same assertions. |

Then check PASS (count = baseline); commit the merge alone.

## Files
Change only: `src/shared/{GameConfig,ShopConfig,Purchases,ShopView,UiTheme}.lua`; `src/server/Services/MonetizationService.lua`; `src/server/main.server.lua` (only if step 0 needs it); the test cases below; `tests/studio/Playtest/Steps/Shop.lua`; one bullet each in `docs/GAME_DESIGN.md` §11, `docs/TEST_PLAN.md`, `docs/DECISION_LOG.md`, `docs/TECHNICAL_ARCHITECTURE.md` §2.

## Data and config
- `GameConfig.Trees` (after `HollyberrySpruce`, comment `-- CM2-EVENTROBUX E1, E3: event trees (Robux), wholesale PROVISIONAL`), each `rarity = "Special"`, `requiredHqLevel = 1`, `special = true`, `evidence = GameConfig.Evidence.Provisional`, `wholesale = { Small = 70, Medium = 95, Large = 135 }`:
  `CandlelightFir` "Candlelight Fir"; `StarlightSpruce` "Starlight Spruce"; `SnowberryPine` "Snowberry Pine".
- `GameConfig.SpeciesOrder`: append the three in that order (21).
- `Pricing.TypicalMediumOverride`: `CandlelightFir = 2090, StarlightSpruce = 2090, SnowberryPine = 2090` (comment `-- CM2-EVENTROBUX E3: PROVISIONAL, 1740 x 1.2`).
- `SpeciesShortNames`: `CandlelightFir = "Candlelight", StarlightSpruce = "Starlight", -- CM2-EVENTROBUX` ("Placing Snowberry Pine" = 22 fits, no short name).
- `UiTheme.SpeciesIcons`: `CandlelightFir = "treespruce", StarlightSpruce = "treespruce", SnowberryPine = "treespruce", -- CM2-EVENTROBUX`.
- `ShopConfig`:
  - `Grant` gets `decorSet: { { id: string, count: number } }?, -- CM2-EVENTROBUX: event decor into the crate`.
  - Products: `EventTreeCandlelight` `{ species = "CandlelightFir" }`, `EventTreeStarlight` `{ species = "StarlightSpruce" }`, `EventTreeSnowberry` `{ species = "SnowberryPine" }` (199, perPlayer true); `EventDecorPack` 29, perPlayer false, `{ decorSet = { {id="CandleArch",count=3}, {id="CandleLanternPost",count=3}, {id="CandleWreathStand",count=3}, {id="CandleMiniFir",count=3}, {id="CandleStarSled",count=3} } }`.
  - Ready loop: `if entry.category == "SpecialTrees" or entry.category == "Event" then entry.ready = entry.id > 0 end`; update the `ready = false` comment (Event waits only for IDs; tree IDs only after CM2-EVENTROBUX-m upload).
- `ShopView.Pictures`: `EventTreeCandlelight = { icon = "treespruce", model = "Trees/CandlelightFir/Large" }`, same for Starlight (`StarlightSpruce`) and Snowberry (`SnowberryPine`). `EventDecorPack` keeps the `adventspecial` fallback.
- Strings: none new (all keys exist).
- Save, ledger, EventConfig: unchanged.

## Steps
1. **GameConfig, ShopConfig, ShopView, UiTheme** as in Data.
2. **Purchases** (require `EventConfig` at the top; it requires nothing):
   - local `decorSetOf(grant): { {id: string, count: number} }` → `grant.decorSet` filtered to entries with `EventConfig.isDecorItem(id)` and integer `count` in 1..`Advent.DecorMaxCount`; else `{}`.
   - `fits`: after the premium `DecorFull` branch (from step 0): for each entry of `decorSetOf(grant)`, `(state.decorInventory[id] or 0) + count > GameConfig.Advent.DecorMaxCount` → `return false, "DecorFull"`.
   - `apply`: after the premium block, for each entry: `before`, `after = math.min(before + count, DecorMaxCount)`, store, `decor += after - before` (same `Applied.decor` field, now the total items added).
3. **MonetizationService._prompt** (Product branch, after the premium `DecorFull` check): for `grant.decorSet` (table): for each entry, `(self._companies:decorCrateCount(companyId, entry.id) or GameConfig.Advent.DecorMaxCount) + entry.count > GameConfig.Advent.DecorMaxCount` → `{ ok = false, errorCode = "DecorFull" }`. `_process` needs no change (species → `refreshPerks` exists; `DecorFull` → `onRefused` after step 0).
4. **main.server `onApplied`**: unchanged (species → `shopSpecialThanks`, pack → `shopThanks`).
5. **Client**: none (ShopPanel tabs from `ShopConfig`; `DecorFull` in `ERROR_KEYS` after step 0; SupplierTab/LotStatsView use `specials`).
6. **Existing tests with fixed counts:** species 18 → 21 (GameConfig_Test lines 21, 49, 757; the "last two are Frostcrown/Hollyberry" assertion becomes "the last five are Frostcrown, Hollyberry, Candlelight, Starlight, Snowberry"); UiTheme_Test SpeciesIcons count if fixed; ShopConfig_Test asserts on the Event grants being `{}` follow the new grants. Purchases_Test "stores products without an effect as owned only" (EventDecorPack per DECORECON-b A1 #4; no catalog product keeps grant `{}`): use a local product `{ key = "Unknown1", category = "Starter", kind = "Product", id = 0, price = 1, ready = false, perPlayer = false, grant = {} }`, same asserts with that key. Name each changed assertion in the report.
7. **Playtest step 51e** (see below) in `Steps/Shop.lua`, header comment.
8. **Docs**: GAME_DESIGN §11 "Event Robux items (CM2-EVENTROBUX)" E1-E5 with numbers; TECHNICAL_ARCHITECTURE §2 one line (`grant.decorSet`, `fits` DecorFull); TEST_PLAN 51e; DECISION_LOG "2026-12-05 — planner-high: CM2-EVENTROBUX rulings E1-E7 (plan docs/plans/CM2-EVENTROBUX.md; PROVISIONAL, reversible)", one line each.

## Tests (headless)
`MonetizationService_Test`: add `EventTreeCandlelight = 1021, EventTreeStarlight = 1022, EventTreeSnowberry = 1023, EventDecorPack = 1024` to `IDS`; tests needing a promptable one set `env.config.byKey(key).ready = true`.

| Test case file | Test name | Asserts |
|---|---|---|
| GameConfig_Test | event trees are configured | 21 species, the three last in order; special, wholesale 70/95/135, typical 2090; `speciesShortName` Candlelight/Starlight; `unlockedSpecies(4, {})` has none of them |
| ShopConfig_Test | event products grant their items | 3 trees: `grant.species` special, perPlayer, 199, `ready == (id > 0)`; pack: 29, not perPlayer, 5 entries ×3, each `EventConfig.isDecorItem`, `ready == (id > 0)` |
| Purchases_Test | event decor pack grant and fit | empty crate: `fits` true, apply → each Candle id 3, `decor` 15, cash unchanged; CandleArch 996 → `fits` true; 997 → `false, "DecorFull"`; a local product with `decorSet` id `"NotADecor"` or count 0 → nothing added, `decor` 0 |
| CustomerSelection_Test | a displayed event tree sells within budget | one StarlightSpruce Medium at 2090, budgetPercent 100 → chosen, `salePrice` 2090 |
| BusinessState_Test | placeCart refuses an event tree without the unlock | `{}` → `SpecialLocked`; `{SnowberryPine=true}` → ok, cash −95 for 1 Medium |
| MonetizationService_Test | an event tree receipt unlocks its species | `{USER, 1022, "et1", 199}` → granted; unlock, `robuxSpent` 199, owned 1, cash same, `specialsOf(A)` has StarlightSpruce; replay same ID → granted, nothing changes, `applied` 1 |
| MonetizationService_Test | an event tree unlock applies to a teammate's save | OTHER_USER buys on A while USER plays; `specialsOf(A)` has it; after `refreshPerks(A, OTHER_USER)` it is gone; USER's own save B never gets it |
| MonetizationService_Test | an event decor pack receipt fills the crate once | `{USER, 1024, "pk1", 29}` → granted, crate 3 each, owned 1; replay → granted, crate still 3, `applied` 1, `#done` 1 |
| MonetizationService_Test | a failed save keeps the pack receipt unprocessed | `env.companyStore.failCount = 3` (as the existing save-fail test) → `NotProcessedYet`, `done` empty; retry → granted, crate 3 each (not 6), owned 1 |
| MonetizationService_Test | a full crate keeps the pack receipt unprocessed | CandleArch 998 → `NotProcessedYet`, crate unchanged, owned nil, `pending.pk1.saveId == SAVE_A`, `refused = {"EventDecorPack:DecorFull"}`; CandleArch 996 → granted, CandleArch 999, others 3 |
| MonetizationService_Test | two pack receipts in a race both grant | "pk1", "pk2" → both granted; crate 6 each, owned 2, `robuxSpent` 58 |
| MonetizationService_Test | event prompts: ComingSoon at ID 0, DecorFull, AlreadyOwned | ID 0 → `ComingSoon`, 0 prompts; pack ready with CandleMiniFir 997 → `DecorFull`, 0 prompts; tree ready → 1 prompt, after its receipt `AlreadyOwned` |

Existing fakes only (`failCount`, the `onRefused` recorder). Expected count: step-0 baseline + 12, all PASS.

## Playtest (Studio, via playtester)
Studio now: smoke plus 51, 51c, 51s, 51e, 52, 53.
1. **51e SHOP_EVENT_ITEMS** (new, `addStep("51e", "SHOP_EVENT_ITEMS", { "03" }, eventStep)`; all on R; `shopUnlockReset {R, EventTreeStarlight}` and `decorClear` at start, end and on failure):
   (a) `shopAction Shop.Prompt` for `EventTreeStarlight` and `EventDecorPack` → `ComingSoon`; `shopPrompts` unchanged.
   (b) `shopReceipt {R, EventTreeStarlight, pt51e-t-<clock>, 199}` → `PurchaseGranted`; `shopLedger` unlock true, `robuxSpent` +199; summary `specials` contains `StarlightSpruce`, pricing row `typicalMedium` 2090. Same call again → `PurchaseGranted`, nothing changes.
   (c) `shopReceipt {R, EventDecorPack, pt51e-p-<clock>, 29}` → `PurchaseGranted`; `snapshot` crate 3 for each Candle id, `owned.EventDecorPack` +1, cash unchanged. Same call again → crate unchanged.
   (d) `rejoin(R.userId)`: crate counts and `owned` kept; summary `specials` still has StarlightSpruce (ledger reloaded).
   (e) after `shopUnlockReset`: `specials` without StarlightSpruce.
   No event tree is ordered in 51e (no models before -m; step 64 covers them in -m).
2. Look (else BLOCKED → RC10 live check): the 4 items "Coming soon" with names and prices in the shop.

## Acceptance
- `lune run tools/check.luau` PASS (baseline + 12); Studio 51e, 51c, 51s PASS.
- Entry (a) one grant per receipt, replay and failed save safe; (b) `ready` only with a `CREATED_IDS` ID; (c) tests above; (d) no schema bump (save 29, ledger 1); (e) Studio buy in test mode, receive, rejoin keeps.
- No product created or enabled; all four stay "Coming soon" while their ID is 0.

## Sub-task CM2-EVENTROBUX-m (MODEL, tier A, modeler; own plan ≤ 8 KB by `planner`)
Binding inputs: 9 models `Trees/{CandlelightFir,StarlightSpruce,SnowberryPine}/{Small,Medium,Large}`, built only with the Blender kit (`tree_common.py` new `SPECIES` entries, `"special": True`, `SPECIAL_SIZES`, budgets as FrostcrownFir: Large ≤ 1600 tris, ≤ 7 MeshParts), `build.py` + `asset.json` per model like `FrostcrownFir`. Looks: Candlelight = deep green fir with small cream candles and warm flame tips; Starlight = blue-green spruce with small gold stars and a star topper; Snowberry = pine with heavy snow and white berries. New palette keys only in `ArtPalette.lua`. Step 64 `SPECIALS` gains the three (15 combos). Files a PC upload entry (like PC-42) when green. Original, no Toolbox, no generated meshes. Runs in parallel with the code (no shared files).

## Follow-up CM2-EVENTROBUX-ID (S, after the owner's direct confirmation)
Trigger: the IDs relayed verbatim **and** the owner's direct OK. Pack ID may go alone. Tree IDs only once CM2-EVENTROBUX-m is uploaded (`art.luau verify` 0 pending) and step 64 with the event species PASS. Add the IDs to `CREATED_IDS` (`-- CM2-EVENTROBUX-ID`); adjust counts (ShopView_Test soon, step 53 `ComingSoon`); RELEASE_CHECKLIST rows. Check PASS; Studio smoke, 53, 51e; owner live test purchase.

## RC10 feasibility
Code: yes (lean, V2-SPT/DECORECON-b paths). Pack: yes, needs only its ID. Trees: only if -m is built and reviewed today and the owner uploads it (PC entry) and relays the IDs with a direct OK before the freeze Sun 12:00 CET; otherwise the trees stay "Coming soon" in RC10 and go live in the next update.

## Out of scope
Creating/enabling products; the event panel's Robux rows; event-only sale windows; a pack per Advent week; animated candles.
