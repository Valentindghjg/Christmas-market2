# CM2-DECORECON-b — Robux decor half: 9 premium decorations that bring the most customers (merges CM2-V2-PDC)

Written by: `planner-high` (Opus 5.5, medium). Implemented by: the agent for the tier below. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The 9 Robux decorations already listed in the Robux shop become real: buying one puts it into the save's decor crate (once per receipt), it is placed like any decor, brings +10 % to +25 % customers, and shows that on its card. Without the owner's product IDs every one stays "Coming soon" and nothing can be prompted.

## Source of truth
- Owner wish 2026-12-04 ~18:30 (DECISION_LOG "CM2-DECORECON"); `docs/plans/CM2-DECORECON-a.md` (ladder, `DecorAppeal`, `DecorBadge`).
- Backlog CM2-V2-PDC (archive `BACKLOG_DONE_2026-11-29.md` l.141): replaced by this task; "animated" is dropped (static models with glow only, see Out of scope).
- PRODUCT_SPEC monetization: the owner creates every paid product himself (PC-44); agents never create or enable one.
- `docs/plans/CM2-DECORECON-m.md` (with sub-plans -m1, -m2, -m3): the 9 models; this task starts only after all nine are on the branch.

## Implementer tier
Tier: L. Reason: developer-product receipt grant into the save's crate (purchases, inventory), a new prompt refusal and a crate validation change.

## Skill checks
- monetization: value only from the server receipt path (`Purchases.apply` inside `grantPurchase`'s session section); `PromptProductPurchaseFinished` is never a grant; duplicate receipt = no second item.
- security: the client sends only `productKey`; server re-checks ready, id and crate room; `Shop.Prompt` keeps its rate limit.
- data: no schema bump; new crate ids are valid on new servers only (DECO1/45b precedent: an older server refuses to load such a save with `LoadFailed`, it never overwrites it).
- gui: Robux cells share the cash grid (no layout shift); "Coming soon" is text plus a disabled button, not colour only.
- localization: keys only; en and de.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | `PremiumDecor.Ids`, 9 footprints, 9 `DecorAppeal.Overrides` |
| `src/shared/ShopConfig.lua` | Change | `Grant.decor`, the 9 grants, `ready` from the ID |
| `src/shared/DecorShop.lua` | Change | `isPremium`, `nameKey` for premium ids |
| `src/shared/AdventCalendar.lua` | Change | crate accepts premium ids |
| `src/shared/Purchases.lua` | Change | decor grant |
| `src/server/Services/CompanyDecor.lua` | Change | `decorCrateCount` |
| `src/server/Services/MonetizationService.lua` | Change | `DecorFull` prompt refusal |
| `src/client/DecorShopPanel.lua`, `src/client/ShopPanel.client.lua` | Change | Robux cells, badges |
| `src/shared/Localization.lua` | Change | 2 texts changed, 1 key added |
| tests (below), `tests/studio/Playtest/Steps/Shop.lua` | Change | headless and step 51c |
| `docs/GAME_DESIGN.md` §11, `docs/TEST_PLAN.md`, `docs/MODEL_INTEGRATION.md` | Change | Robux decor line, step 51c, envelopes reference |

## Data and config
All PROVISIONAL except the Robux prices (OBSERVED reference prices, unchanged).

| id = product key | Robux | customers (points) | footprint X x Z x H (studs, binding for -m) |
|---|---|---|---|
| DecorLanternBoardwalk | 49 | 10 | 10 x 3 x 7 |
| DecorFarmTruck | 75 | 12 | 6 x 12 x 7 |
| DecorSnowGlobe | 79 | 13 | 5 x 5 x 8 |
| DecorWorkshopElf | 79 | 13 | 4 x 4 x 6 |
| DecorToyTrain | 99 | 16 | 6 x 12 x 5 |
| DecorSnowMaker | 99 | 16 | 4 x 4 x 8 |
| DecorFatherChristmas | 99 | 16 | 4 x 4 x 9 |
| DecorPhotoCorner | 129 | 20 | 10 x 6 x 10 |
| DecorVillageExpress | 149 | 25 | 6 x 18 x 8 |

- `GameConfig.PremiumDecor = { Ids = { <the 9 ids in table order> } }` (after `GameConfig.DecorShop`).
- `GameConfig.DecorPlacement.Footprints`: append the 9 rows (comment `-- CM2-DECORECON-b: premium decor (Robux)`).
- `GameConfig.DecorAppeal.Overrides`: add the 9 points.
- `ShopConfig`: `Grant` gets `decor: string?`; each PremiumDecor `product(...)` gets grant `{ decor = "<key>" }`, `perPlayer = false`; after the `CREATED_IDS` loop: `if entry.category == "PremiumDecor" then entry.ready = entry.id > 0 end` (no ID → "Coming soon" in both shops).
- Localization en: `shopNameDecorLanternBoardwalk = "Lantern Boardwalk"` (drop "×25"), `shopDescPremiumDecor = "A premium decoration that brings lots of customers."`, new `decorRobuxTag = "Robux"`; de: `"Laternen-Steg"`, `"Eine Premium-Deko, die viele Kunden bringt."`, `"Robux"`.
- Save schema: unchanged (29). `purchases.owned[key]` counts as for every product.

Balance: cash alone reaches at most 80 % (Cap) only with ~6 Pyramids ($540,000, about 18 h at HQ 4); Robux reaches it with 4 items. A single Robux item outranks every cash item but the cap is the same for both: Robux is faster, not stronger at the top (not pay-to-win only).

## Steps
1. Config and ShopConfig as above.
2. `DecorShop`: `DecorShop.isPremium(id: unknown): boolean` (id in `GameConfig.PremiumDecor.Ids`); `nameKey(id)` returns `"shopName" .. id` when `isPremium(id)`, else as today. `isItem` and `isOnSale` stay cash-only (so `Decor.Buy` never sells a premium id: `UnknownItem`).
3. `AdventCalendar.isDecorItem`: add `or DecorShop.isPremium(value)`.
4. `Purchases.apply`: after the VIP block: `if type(grant.decor) == "string" and DecorShop.isPremium(grant.decor) then` count = `state.decorInventory[id] or 0`, new = `math.min(count + 1, GameConfig.Advent.DecorMaxCount)`, store it, `decor = new - count`. `Applied` gains `decor: number` (0 when none). Purchases may require DecorShop (check no require cycle: DecorShop requires only ArtLibrary and GameConfig).
5. `CompanyDecor.install`: `CompanyStateService:decorCrateCount(companyId: string, itemId: string): number?` → nil if the session is unavailable, else `state.decorInventory[itemId] or 0`.
6. `MonetizationService._prompt`, inside the `kind == "Product"` branch after the boost check: `if grant ~= nil and type(grant.decor) == "string"` and `(self._companies:decorCrateCount(companyId, grant.decor) or GameConfig.Advent.DecorMaxCount) >= GameConfig.Advent.DecorMaxCount` → `{ ok = false, errorCode = "DecorFull" }`. The existing `id <= 0 or not ready` check already gives `ComingSoon`.
7. `DecorShopPanel`:
   - After the cash cells, one cell per `GameConfig.PremiumDecor.Ids` id for which `ArtLibrary.find(ArtLibrary.root(ReplicatedStorage), DecorShop.artPath(id)) ~= nil` (no model → no cell, never the Studio fallback), `LayoutOrder = 100 + index`, built by `buildCell(id)` (badge from -a included).
   - `renderCells` for a premium id: `Price` = `localizedFormat("shopPrice", product.price)`; `Owned` = the crate count from `summary.decorInventory[id]` in the same format as the cash cells (empty when 0); button text `shopBuy` and Active only when `product.ready and not inFlight`; not ready → text `shopComingSoon`, Active false.
   - `buy(id)` for a premium id: `UiKit.request(shopAction, "Shop.Prompt", { productKey = id })` (`ShopAction` RemoteFunction as `OfferPopup`); errors to the status label: `ComingSoon` → `shopErrorComingSoon`, `NoActiveSave` → `shopErrorNoSave`, `DecorFull` → `decorErrorFull`, `RateLimited` → `shopErrorBusy`, other → `shopErrorUnavailable`. Nothing changes locally; the crate count updates from the next summary after the receipt.
   - A small tag label `RobuxTag` (text `decorRobuxTag`, `UiKit.Colors.Gold` background, Snow text, top-right of the picture, 6 px inset, 22 px high) on premium cells only.
8. `ShopPanel.client.lua`: in `buildCard` and `buildSoon`, when `product.category == "PremiumDecor"`, call `DecorBadge.attach(card, product.key)` on the card frame.
9. Docs: GAME_DESIGN §11 one paragraph "Robux decor (CM2-DECORECON-b)"; TEST_PLAN step 51c; MODEL_INTEGRATION points to the envelope table of this plan for -m.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| Purchases_Test (existing file) | premium decor grant | apply DecorToyTrain → crate +1, `decor` 1, cash unchanged, `hasReceipt` true (the replay guard of `grantPurchase`); at 999 → stays 999, `decor` 0; a grant `decor = "MarketGiftPile"` (not premium) → crate unchanged, `decor` 0 |
| ShopConfig_Test | premium decor ready follows id | all 9 PremiumDecor have `grant.decor == key`, `perPlayer == false`, `ready == (id > 0)` |
| DecorShop_Test | premium ids | `isPremium` true for the 9, false for Market ids; `isItem` false for the 9; `nameKey("DecorToyTrain") == "shopNameDecorToyTrain"`; every id has a footprint |
| AdventCalendar_Test (crate case) | crate takes premium ids | `isDecorInventory({DecorToyTrain = 1})` true |
| DecorAppeal_Test | premium ladder | points equal the table; strictly rising with Robux price except equal prices (equal points); VillageExpress 25 |
| MonetizationService_Test | DecorFull and ComingSoon | (fake companies get `decorCrateCount`) ready product with crate 999 → `DecorFull`, no prompt; id 0 → `ComingSoon`, no prompt |

## Playtest (Studio, via playtester)
Studio now (purchases and inventory). Smoke run plus new step `51c PREMIUM_DECOR` in `Steps/Shop.lua` after 51 (needs 03):
1. `decorClear`; `shopReceipt {R, DecorToyTrain, pt51c-<clock>, 99}` → `PurchaseGranted`; crate DecorToyTrain 1, `owned.DecorToyTrain` +1, cash unchanged.
2. The same call again → `PurchaseGranted`, crate still 1.
3. `Decor.Place` DecorToyTrain on a free spot → ok; `decorStats` `extraStoppingPercent` 16.
4. `Shop.Prompt {productKey = "DecorToyTrain"}` as R (IDs still 0) → `ComingSoon`; `promptCount` unchanged.
5. flush + rejoin: the placement and `owned` kept. Detail: `"premium decor granted once, placed, +16 %, prompt ComingSoon"`.
6. Visual: decor shop shows the 9 Robux cells after the cash cells with "Robux" tag, "+N% customers" badge, "99 Robux" price and a disabled "Coming soon" button; the Robux shop's Soon section shows the same badges.

## Acceptance
- `lune run tools/check.luau` green; step 51c PASS; steps 51, 91, 100 still PASS.
- No product is prompted while its ID is 0; no paid product is created or enabled by an agent.
- After PC-44 and CM2-DECORECON-ID, a live test purchase (owner, PC-44 Prüfen) puts the item into the crate once.

## Out of scope
The 9 models (CM2-DECORECON-m); animations (V2-PDC "animated" dropped; glow parts only, per -m); product creation (PC-44); entering IDs (CM2-DECORECON-ID, tier S); Robux price changes; Offer pop-up rules (a ready premium decor may appear there like any ready product, unchanged code).

## Amendment 1 (2026-12-05)
Rulings on the implementer's open points.

| # | Ruling |
|---|---|
| 1 | Confirmed. DecorPlacement_Test footprint ids 26 → 35 (premium ids accepted in "every crate id"), GameConfig_Test and UiAssets_Test footprints 16 → 25 are in scope; only the fixed counts change. |
| 2 | Confirmed. Step 51c (3) forces `decorGate {open = true}` only when `Decor/DecorToyTrain` is missing (as step 96) and always runs `decorGate {clear = true}` in the cleanup `pcall`, with `decorClear`. |
| 3 | No new key: reuse the existing `decorErrorFull` ("Crate is full" / "Kiste ist voll"). Add `DecorFull = "decorErrorFull",` to `ERROR_KEYS` in `src/client/ShopPanel.client.lua` and `src/client/OfferPopup.client.lua` (after `BoostFull`). No Localization change. |
| 4 | Switch the product: in Purchases_Test "stores products without an effect as owned only" use `ShopConfig.byKey("EventDecorPack")` (grant `{}`), receipt id `"pack-1"`, assert `state.purchases.owned.EventDecorPack == 1`, and add `expect.equal(applied.decor, 0)`. Name unchanged. |
| 5a | `decorCrateCount` returns nil when unavailable: confirmed (step 5; the prompt treats nil as full). |
| 5b | MonetizationService requires GameConfig for `DecorMaxCount`: confirmed. |
| 5c | Robux tag layout details (helper, text size Small): confirmed as minor, within step 7's colours, inset and height. |
| 5d | Corrected: a successful premium prompt sets the status to `localized("shopPromptOpen")` with `UiKit.setStatusError(status, false)`, as in ShopPanel. |
| 5e | ShopAction looked up lazily on the first premium buy: confirmed. |
| 5f | "DecorFull and ComingSoon" using the real CompanyStateService: confirmed, provided the test stays headless and sets the crate through the service's state (no DataStore). |
| 5g | Step 51c copying step 96's free-spot search: confirmed (a local copy in `Steps/Shop.lua` is fine). |

Expected headless count after these changes: 1576/1576 (no test added or removed).

## Amendment 2 (2026-12-05)
Finding: a premium decor receipt at a full crate (999) is consumed with `decor` 0 (lost Robux). Ruling (a) NotProcessedYet. Not (c): `isDecorInventory` rejects >999 (LoadFailed) and pickup clamps to 999. Not (b): schema field. (a) reuses the idempotent retry path: receipt unwritten, ledger stays `pending` (same-save re-bind writes nothing), Roblox retries; no loop in our code. Schema 29.

| File | Change |
|---|---|
| `Purchases.lua` | `Purchases.refusal(state: any, product: ShopConfig.Product): string?` → `"DecorFull"` when `grant.decor` is premium and its crate count >= `Advent.DecorMaxCount`, else nil. `apply`'s `math.min` stays. |
| `CompanyPurchases.lua` `grantPurchase` | In the section after the `hasReceipt` check (granted stays granted): `local refusal = Purchases.refusal(state, product); if refusal ~= nil then return refusal end` (no revision, not dirty). After `_withSession`: `if entered and applied == "DecorFull" then return false, "DecorFull", false end` before `_save`. Doc comment. |
| `MonetizationService.lua` `_process` | In `if not granted`, first: `if grantError == "DecorFull"` → `self:_dep("onRefused", userId, product.key, "DecorFull")`, warn `refusal notice failed` on error; return `NOT_PROCESSED` as today. Header: DecorFull also NotProcessedYet. |
| `main.server.lua` | dep `onRefused(userId, productKey, errorCode)`: present player and `DecorFull` → `tell(player, "shopDecorFullPending")`. |
| `Localization.lua` | `shopDecorFullPending` en/de: see "A2 text ruling" below. |
| `WorldLabels.client.lua` | `ERROR_TOAST_KEYS.shopDecorFullPending = true` |

Prompt check `DecorFull` stays. A save with room gets it via the existing Other/peek-Free move.

Tests (MonetizationService_Test; setup: `refused = {}`, dep `onRefused` inserts `key .. ":" .. code`; both set `byKey("DecorToyTrain").ready = true`, crate 999, receipt `{USER, IDS.DecorToyTrain, "deco-1", 99}`):
- "a full crate keeps a premium decor receipt unprocessed": `NotProcessedYet`; crate 999; `owned.DecorToyTrain` nil; `#applied` 0; `companyStore.writes` unchanged; `pending["deco-1"].saveId == SAVE_A`; `#done` 0; `robuxSpent` 0; `refused == {"DecorToyTrain:DecorFull"}`.
- "a refused premium decor receipt grants once after space is made": refused as above; crate 998 → `PurchaseGranted`, crate 999, `owned` 1, `#applied` 1; replay at full crate → `PurchaseGranted`, crate 999, `owned` 1, `#applied` 1, `robuxSpent` 99, `#done` 1, stored crate 999, `#refused` 1.
- Purchases_Test "premium decor grant": `refusal` nil at 1, `"DecorFull"` at 999, nil for the stray grant.

Expected headless count: 1578/1578. Studio unchanged (headless-only edge).

A2 text ruling (2026-12-05): `shopDecorFullPending` is an error toast (`ERROR_TOAST_KEYS`), so Localization_Test CM2-KID3 limit is the default 8 words; do not add it to `TOAST_KEYS` (5) or `ALLOW`. en `"Crate full! Make space, item comes on rejoin."` (8), de `"Kiste voll! Mach Platz, Artikel kommt nächstes Mal."` (8). No test-list change.

## Amendment 3 (2026-12-05)
Studio FAILs at 58a5bc2; causes confirmed in code.

| # | Cause | Ruling |
|---|---|---|
| F1 | `DecorShopPanel.render` reads `summary.decorInventory`; the client summary only has `decorCrate (`{ items = {{id, count}} }`)` | Panel reads `decorCrate` via a shared parser |
| F2 | `DecorShop.nameKey` already returns `shopName<id>` for premium ids, but 4 client sites build `"decorName" .. id` | Use `DecorShop.nameKey` everywhere; no new keys |

| File | Change |
|---|---|
| `src/shared/DecorShop.lua` | Add `DecorShop.crateCounts(crate: unknown): { [string]: number }`: reads `crate.items`; keeps `id -> count` when `id` is a string and `count` a finite number `>= 0`. No new require. |
| `src/client/DecorShopPanel.lua` `render` | `crate = DecorShop.crateCounts(if type(summary) == "table" then summary.decorCrate else nil)`; drop the `inventory` local; fix the l.223 comment. |
| `src/client/DecorCratePanel.lua` | Remove local `nameKey`; l.205 uses `DecorShop.nameKey(id)`; add the require. |
| `src/client/DecorPlaceMode.lua` l.388 | `DecorShop.nameKey(current.itemId)`; add the require. |
| `src/client/LayoutMode.lua` l.143 | `DecorShop.nameKey(itemId)`; add the require. |
| `src/client/WorldLabels.client.lua` l.164 | `DecorShop.nameKey(itemId)`; add the require. |

`AdventPanel`/`AdventReveal` stay (advent ids only). No server change, schema 29.

Tests (`tests/studio/Cases/DecorShop_Test.lua`, 2 new; also `require` DecorPlacement there):
- "premium names localize": for each of the 9 ids and `en`, `de`: `text = Localization.get(lang, DecorShop.nameKey(id))`; `text ~= DecorShop.nameKey(id)`, `text ~= ""`. Plus `nameKey("AdventWreath") == "decorNameAdventWreath"`, `nameKey("CocoaMachine") == "decorNameCocoaMachine"`.
- "crate counts come from decorCrate": `state = BusinessState.new("personal:42", 42)`; `state.decorInventory.DecorSnowGlobe = 999`; `state.decorInventory.MarketGiftPile = 2`; `counts = DecorShop.crateCounts(DecorPlacement.crateView(state, function() return true end))` → SnowGlobe 999, GiftPile 2; `next(DecorShop.crateCounts(nil)) == nil`; `next(DecorShop.crateCounts({ items = {{ id = 5, count = 1 }, { id = "X", count = -1 }, { id = "Y", count = 0 / 0 }} })) == nil`.

Expected headless count: 1580/1580.

51c(4) ruling: accept as is. The step checks the server prompt (`shopPrompts` +1); no grant without a receipt; a pause would break the unattended runner. Manual step 5 covers the dialog.

Studio re-test (smoke run plus; `decorCrate` DecorSnowGlobe 999):
1. Decor crate panel: the cell reads "Giant Snow Globe".
2. Decor shop: the Snow Globe Robux cell shows "Own: 999"; a premium id with crate 0 shows "".
3. Place from the crate: place-bar title "Giant Snow Globe"; after placing, the pick-up prompt object text "Giant Snow Globe"; layout mode with it selected shows the same title.
4. Same checks for one more id (DecorToyTrain → "Toy Train Loop").
5. Manual: Buy on a ready premium cell with crate < 999 → Roblox dialog appears → Cancel → crate and `owned` unchanged, no toast.
