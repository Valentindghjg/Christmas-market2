# CM2-G9d — HQ unlock content (RC10 slice G9d-a: HQ 2 species; split below)

Written by `planner-high`; implemented by `implementer-opus` (part A) and `modeler` (part M); playtest `playtester`; review/commit `reviewer` (skill `cm2-task`). Lane 2 worktree: headless checks only, Studio steps go to the batch.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Split (freeze Sun 2026-12-06 ~12:00 CET)
The full ticket (12 species with 36 tier-A tree models, 2nd/3rd checkout station with own queues, Cashier per station, counter art, HQ 3/4 content) does not fit the freeze. This plan settles slice **G9d-a**; the rest moves after the ad and gets its own plans (`planner-high`):

| Slice | Content | When | Tier |
|---|---|---|---|
| **G9d-a** (this plan, part A) | Species gating by HQ level (generic), the 4 HQ 2 species orderable, prices by the 5x rule, NewSpecies unlock active at HQ 2 | RC10 | L |
| **G9d-M** (this plan, part M) | 12 tree models Trees/{BalsamFir,NorwaySpruce,EasternWhitePine,ConcolorFir}/{S,M,L} | RC10, art lane, parallel to A | MODEL |
| G9d-b | 2nd/3rd checkout station: per-station queue in `CustomerNpcService`, station prompts and `checkout(companyId, plotId, station)`, Cashier per station (after CM2-STAFF2), counter props at new `Checkout_2/3` attachments on HQ 2–4 art (own MODEL part), CheckoutStations unlock active | after the ad, lane 1, full playtest | L + MODEL |
| G9d-c | HQ 3/4 species (Serbian Spruce, Nordmann Fir, Korean Fir, Spanish Fir; Golden Spruce, Blue Ice Cypress, Weeping Blue Atlas Cedar, Giant Noble Fir): 8 config entries + 24 models (cypress/cedar need new shapes); gating from A needs no code | after the ad | S + MODEL |

CM2-32/33b depends on G9d-b (stations), not on G9d-a. The backlog line 27b should be split this way by the orchestrator (not by this plan).

## Goal
After buying the Timber Pavilion (HQ 2) the player sees and orders four new species at the supplier, prices them, displays and sells them; customers also want them. At HQ 1 they are invisible and the server refuses them.

## Source of truth
REFERENCE_GAME_LIVE_TEST §4.1 "Locked species by HQ tier" (OBSERVED names and order), §4.3 (5x rule, OBSERVED); PRODUCT_SPEC "Tree species" (real species names, reference order); GAME_DESIGN "HQ" bullet; DECISION_LOG G9a "Deferred (G9c, G9d)"; backlog 27b.

## Implementer tier
Part A: Tier L. Reason: changes the purchase path (server refusal in `placeCart`, money/inventory). Part M: Tier MODEL (quality tier A: trees for sale).

## Rulings (PROVISIONAL gameplay; record in DECISION_LOG, step 10)
| # | Ruling |
|---|---|
| D1 | Each `GameConfig.Trees` entry gets `requiredHqLevel` (starters 1, the four new 2). One generic gate: `GameConfig.speciesUnlocked`. |
| D2 | `SpeciesOrder` = the 4 starters then BalsamFir, NorwaySpruce, EasternWhitePine, ConcolorFir (reference order). Supplier stock rolls for all 8 (locked ones are never shown or orderable). |
| D3 | Wholesale S/M/L (PROVISIONAL, ≈0.75/1/1.46 of M like Douglas): BalsamFir Common 34/45/66; NorwaySpruce Uncommon 36/48/70; EasternWhitePine Uncommon 38/51/74; ConcolorFir Rare 42/56/81. Typical M = 5 x M wholesale: 225/240/255/280. |
| D4 | Locked species are hidden (supplier cards, pricing cards, catalog cells), not shown greyed; the Land tab's HQ 2 line "4 new tree species" tells the player. |
| D5 | Server refusal: `placeCart` → `SpeciesLocked` before any change (also blocks the Lot Manager; `recommend` never proposes locked species). Setting a price for a locked species stays allowed (no money). |
| D6 | Customer preference cycle = starters (old order) then the unlocked new species; at HQ 1 every profile is unchanged. |
| D7 | `NewSpecies` unlock is active when the config holds ≥ `newSpecies` species for that HQ level (HQ 2 yes; HQ 3/4 stay "coming soon" until G9d-c). |
| D8 | No schema bump (stays 29): prices and supplier stock of new species are backfilled on every load. Old (pre-G9d) servers fail closed on a save holding a new species in a bay/placement; shut them down on release (normal RC step). |
| D9 | No species icons yet: the existing `"tree"` fallback is used; icons are a later owner image task. |

## Skill checks
- security/networking: client sends only species/size/qty; gate and prices from `GameConfig` on the server; refusal changes nothing (cash, stock, bays, revision).
- idempotency: unchanged `order:<requestId>` dedupe; `SpeciesLocked` checked after normalize and before `DuplicateOrder`.
- data: no new persisted field; backfill only fills missing/corrupt keys; `validate` unchanged.
- game-design: new species cost more and earn more (5x); balance pass CM2-28 reviews D3.
- gui: hidden cards leave no gaps (layout counts only visible cards); no new layout; strings via Localization keys.
- luau: `--!strict` kept; new helpers typed.
- modeling (part M): tier A budgets as the starters, `TreeBase` at origin, collider `COL_Tree`, previews, modeler self-review.

## Files (part A)
| File | Change | Overlap |
|---|---|---|
| `src/shared/GameConfig.lua` | Trees entries, SpeciesOrder, 3 helpers | STAFF2 edits Employees/Staff/HQ tiers (other lines) |
| `src/shared/BusinessState.lua` | `SpeciesLocked` in `placeCart`; `backfillSupplierStock` | none |
| `src/shared/Progression.lua` | NewSpecies `active` | none known |
| `src/shared/CustomerProfile.lua`, `src/server/Services/CustomerSimulationService.lua` | hqLevel-aware cycle | none |
| `src/server/Services/SupplierStockService.lua` | `recommend` unlocked only | none |
| `src/server/Services/PricingService.lua` | `summary` unlocked only | none |
| `src/shared/LotStatsView.lua` | catalog unlocked only | none |
| `src/client/LotManagerTabs/SupplierTab.lua` | hide locked cards; error key | none |
| `src/shared/Localization.lua` | 2 keys (en + de) | 32/33a adds keys (merge, other lines) |
| tests (below), `tests/studio/Playtest/Steps/Supplier.lua`, `Steps/Trees.lua` | | |
| docs: GAME_DESIGN HQ bullet, DECISION_LOG | | |

## Steps (part A)
1. **GameConfig.** Add `requiredHqLevel = 1` to the 4 starters. Add 4 entries after BlueSpruce, each `{ displayName, rarity, requiredHqLevel = 2, evidence = GameConfig.Evidence.Provisional, wholesale = {Small, Medium, Large} }` with D3 values; display names "Balsam Fir", "Norway Spruce", "Eastern White Pine", "Concolor Fir"; comment `-- CM2-G9d: names and order OBSERVED (REFERENCE_GAME_LIVE_TEST §4.1 HQ 2); wholesale PROVISIONAL`. `SpeciesOrder` per D2 (update its comment: "starters, then the HQ 2 species"). Helpers after `wholesaleFor`:
   - `GameConfig.speciesUnlocked(speciesId: unknown, hqLevel: number): boolean` — tree exists and `(tree.requiredHqLevel or 1) <= hqLevel`.
   - `GameConfig.unlockedSpecies(hqLevel: number): { string }` — `SpeciesOrder` filtered by the above.
   - `GameConfig.speciesAtHqLevel(hqLevel: number): { string }` — `SpeciesOrder` with `(requiredHqLevel or 1) == hqLevel`.
2. **BusinessState.placeCart**: after the `InvalidTime` check, `local hq = Progression.hqLevel(state)`; for each cart line, `if not GameConfig.speciesUnlocked(line.speciesId, hq) then return false, "SpeciesLocked" end`.
3. **BusinessState** `local function backfillSupplierStock(state)`: if `state.supplier` and `state.supplier.stock` are tables, for every `speciesId` in `GameConfig.Trees` and size in `SizeIds`, a missing key gets `GameConfig.Supplier.BaseStock[size]`. Call it right after both `backfillMediumPrices(state)` calls in `migrate`.
4. **Progression.unlocks** (HQ branch): NewSpecies entry `active = #GameConfig.speciesAtHqLevel(target) >= tier.newSpecies`; update the function comment (new species active per configured level; counters still with G9d-b).
5. **CustomerProfile.create(customerNumber: number, hqLevel: number?)**: list = the existing 4-entry list, then `GameConfig.speciesAtHqLevel(level)` for level 2..(hqLevel or 1) appended in order; indices use `#list`. `CustomerSimulationService.beginVisit` passes `Progression.hqLevel(state)` (add require of `Progression` from Shared).
6. **SupplierStockService.recommend**: iterate `GameConfig.unlockedSpecies(Progression.hqLevel(state))` in both loops (lines, anyStock); `refreshIfDue` keeps all species.
7. **PricingService.summary**: iterate `GameConfig.unlockedSpecies(Progression.hqLevel(state))`.
8. **LotStatsView.catalog**: level = `summary.progression.hq.level` if a number, else 1; iterate `GameConfig.unlockedSpecies(level)`.
9. **SupplierTab**: in `renderView`, `local progression = summaryPart("progression")`, level = `progression.hq.level` when a number, else 1; `local unlocked = GameConfig.unlockedSpecies(level)`; card visible = `if buy then table.find(unlocked, card.speciesId) ~= nil else cardHasSellable(card)` (keep the existing else-branch reset). `ERROR_KEYS.SpeciesLocked = "supplierSpeciesLocked"`.
10. **Localization** en/de: `landUnlockNewSpecies = "%d new tree species"` / `"%d neue Baumarten"` (next to `landUnlockNewSpeciesSoon`); `supplierSpeciesLocked = "Upgrade your HQ to order this tree."` / `"Baue dein HQ aus, um diesen Baum zu bestellen."` (next to `supplierOutOfStock`).
11. **Docs**: GAME_DESIGN HQ bullet: "the new tree types and the extra checkout stations come with CM2-G9d" → HQ 2's four species (names, D3 prices) are live (G9d-a); HQ 3/4 species (G9d-c) and extra stations (G9d-b) show "coming soon". DECISION_LOG: entry "CM2-G9d-a" with D1–D9 (one line each).

## Tests (headless)
Adjust (no count change): `GameConfig_Test` "lists the four starter species…" → 8 in D2 order, tree count 8, name "lists the species in supplier order"; `SupplierCatalog_Test` `#list` 24, add `list[13]` BalsamFir Small 34; `UiTheme_Test` "batch 2 icon maps" iterate `GameConfig.unlockedSpecies(1)` (count 4); `DemandSimulation_Test` "full assortment" iterate `GameConfig.unlockedSpecies(1)`; `LandView_Test` add row `{ {id="NewSpecies", value=4, active=true}, "landUnlockNewSpecies", 4 }` and the key to the key list. Any other existing failure caused by this plan: stop and report.

| Test case file | New test | Asserts |
|---|---|---|
| GameConfig_Test | HQ 2 species follow the 5x rule | each new species: requiredHqLevel 2, wholesale per D3, `typicalMediumFor` = 5 x M; starters requiredHqLevel 1 |
| GameConfig_Test | species gate helpers | `unlockedSpecies(1)` = 4 starters, `(2)` = 8 in order; `speciesAtHqLevel(2)` = 4 new; `speciesUnlocked("BalsamFir",1)` false, `(…,2)` true; unknown id false |
| BusinessState_Test | locked species refused | HQ 1, cash 1000: placeCart BalsamFir Medium 1 → `SpeciesLocked`; cash, supplier stock, pendingOrders, revision unchanged; mixed cart (Douglas + Balsam) also refused |
| BusinessState_Test | HQ 2 species orderable | `progression.hqLevel = 2`: same cart ok, cash −45; stock −1 |
| BusinessState_Test | load backfills new species | schema-29 record without BalsamFir price/stock keys → migrate: price 225, stock key = BaseStock, schemaVersion 29, validate true |
| SupplierStockService_Test | recommend skips locked | HQ 1 with only BalsamFir in stock → no lines, reason `OutOfStock`; HQ 2 → BalsamFir lines |
| PricingService_Test | summary lists unlocked | HQ 1: 4 species; HQ 2: 8, entry 5 BalsamFir typicalMedium 225 |
| Progression_Test | NewSpecies active by config | `unlocks("HQ",2)` NewSpecies value 4 active true; HQ 3 and 4 active false |
| CustomerProfile_Test | HQ 2 widens the cycle | `create(n)` and `create(n,1)` equal for n 1..12; `create(5,2).preferredSpeciesId` = BalsamFir, `create(8,2)` = ConcolorFir |
| LotStatsView_Test | catalog hides locked | progression hq level 1: 4 cells; 2: 8 cells, cell 5 id BalsamFir |

Expected: baseline of the worktree base + 10 (main 846575f: 1355 → 1365).

## Playtest (Studio, via playtester; batch; needs part M on main)
Note for the queue: this task touches purchases, so by the batching rule its steps lead the next batch and must pass before the freeze for RC10.
New step `99 HQ_SPECIES` in `Steps/Supplier.lua` (deps `{ "03" }`, full mode, shadow S; body in pcall, cleanup always, then rethrow; header comment like step 70):
1. Save S's `hqLevel` and cash; `pauseCustomers true`; `emptyBays(S.userId)`; `setProgression {hqLevel=1, cash=2000}`; `supplierRestock`.
2. `Supplier.PlaceOrder {lines={{speciesId="BalsamFir",sizeId="Medium",quantity=2}}}` → `SpeciesLocked`; cash 2000; `GetSummary.pricing.species` has 4 entries.
3. `setProgression {hqLevel=2}`; summary `progression.hq.level` 2, pricing 8 entries, `supplier.recommended.lines` may name only unlocked species.
4. Same order → ok, cost 90, cash 1910; `advance(DELIVERY_WAIT)`; a bay holds BalsamFir Medium 2.
5. Place one BalsamFir from the bay (existing place helper of step 70/71) → display model `TreeArtMode` "Art", `TreeArtPath` "Trees/BalsamFir/Medium", label shows "Balsam Fir".
6. Cleanup: `emptyBays`, remove the placed tree (sell back), `setProgression` with the saved hqLevel and cash, `pauseCustomers false`.
Step 64 `TREE_ART` (`Steps/Trees.lua`): `SPECIES` adds the 4 new ids (header "12 sale trees" → 24, "14 each" → 26).
Manual (playtester screenshot): Lot Manager → Tree Supplier at HQ 1 shows 4 cards, at HQ 2 8 cards with no gap; Land tab HQ 2 line "4 new tree species" without "(coming soon)".

## Part M — tree models (modeler, tier MODEL, quality A; may land before part A)
- In `assets/art/source/Trees/tree_common.py` add 4 `SPECIES` entries (tiers 8/9/10 like the starters, `r` factor form):
  - BalsamFir: needle `NeedleLushBalsam`, r 0.80, t 0.10, taper 0.80, hf 0.34, p 9, inner 0.84, droop 0.04, snow 0.35, leader 0.12, accent None, seed 707 (narrow, dense, dark).
  - NorwaySpruce: `NeedleLushNorway`, r 1.0, t 0.10, taper 0.78, hf 0.34, p 10, inner 0.86, droop 0.14, snow 0.27, leader 0.10, seed 808 (hanging tips).
  - EasternWhitePine: `NeedleLushPine`, r 1.05, t 0.16, taper 0.70, hf 0.30, p 7, inner 0.66, droop 0.06, snow 0.30, leader 0.08, seed 909 (soft, open).
  - ConcolorFir: `NeedleLushConcolor`, r 0.95, t 0.12, taper 0.76, hf 0.32, p 8, inner 0.78, droop −0.03, snow 0.40, leader 0.10, accent "frost", seed 1010 (silvery).
- `src/shared/ArtPalette.lua`, after the NeedleLush keys (SmoothPlastic): NeedleLushBalsam {34,100,62} / Shade {20,70,44}; NeedleLushNorway {40,118,58} / {24,84,42}; NeedleLushPine {70,130,84} / {46,96,60}; NeedleLushConcolor {120,160,150} / {84,122,116}. Update the docstring line "4 starter species" → 8.
- 12 dirs `assets/art/source/Trees/<Species>/<Size>/` with `build.py` (copy of BlueSpruce's, species swapped), `asset.json` (tier A, version 1, maxTriangles S 800 / M 1000 / L 1200, maxMeshParts 7), `model.blend`; rbxm under `assets/art/rbxm/Trees/<Species>/<Size>.rbxm`; previews `assets/art/previews/Trees/<Species>/<Size>.png`; upload as CM2-VIBE5 did.
- Same heights, radii, origin, `ATT_TreeBase`, `COL_Tree` as `MODEL_INTEGRATION` "Tree art (CM2-12)"; the four new species must read as four distinct silhouettes/colours next to the starters in one preview line-up (self-review evidence).
- `docs/MODEL_INTEGRATION.md` "Tree art (CM2-12)" path list: add the four species.
- Headless check: `lune run tools/check.luau` and the art pipeline check pass; no Luau logic change.

## Acceptance
- `lune run tools/check.luau`: `CHECK PASS stylua=ok selene=ok tests=<base+10>/<base+10> rojo=ok`; ui_scan 0.
- Supplier rows/orders only at the required HQ level; server prices by the 5x rule; a refused order changes nothing; sales unchanged and idempotent; NewSpecies unlock active at HQ 2; schema stays 29.
- Studio (batch): step 99 and step 64 PASS; full run at the end of the hasseln run.
- Part M: models pass the modeler self-review and budgets.

## Out of scope
Checkout stations (G9d-b), HQ 3/4 species (G9d-c), species icons (D9), locked-species teaser cards, CM2-32/33b, balance retune (CM2-28).

## Amendment 1 (2026-12-03, after part A steps 1-11: 1365/1373, 8 failures)
Implementer decisions accepted: private `backfillSupplierStock` (0 stays 0, only nil keys filled; no rejoin restock since sales never delete supplier keys), `speciesCycle`, `unlocked` computed once in `recommend` (same order as `sortedSpecies`), nil-safe HQ level reads in LotStatsView/SupplierTab. Resume with these fixes, then the 10 new tests.

| # | Test / issue | Decision |
|---|---|---|
| A1 | GameConfig_Test "holds the observed wholesale…" | Loop over `GameConfig.unlockedSpecies(1)` (observed values stay starters only; D3 is pinned by the new 5x test). |
| A2 | "marks rarity and evidence of the starter species" | Observed loop over `unlockedSpecies(1)`; add loop over `speciesAtHqLevel(2)`: `evidence == Evidence.Provisional`. |
| A3 | "takes observed typical prices over the 5x rule" | `expected = {140,160,184,210,225,240,255,280}` over `SpeciesOrder`. |
| A4 | KID3 (de error > 8 words) | de `supplierSpeciesLocked = "Baue zuerst dein HQ aus."` (5 words); en stays (7 words). |
| A5 | SupplierStockService summary wholesale | No code change: the wholesale table is static and small (24 numbers), the client already hides locked cards, and keeping it complete avoids a level-dependent payload. Test: count 24, add `expect.equal(wholesale["BalsamFir:Medium"], 45)`. |
| A6 | "an existing save gains Douglas Fir supplier stock at the next refresh" | Rewrite, renamed "an existing save gains Douglas Fir supplier stock at load (CM2-G9d backfill)": same setup plus `state.supplier.stock["FrasierFir:Small"] = 0` before migrate. After migrate: each `DouglasFir:<size>` = `GameConfig.Supplier.BaseStock[size]`; `FrasierFir:Small` still 0; bays/prices asserts as now; `placeOrder(migrated, "douglas_after", "DouglasFir", "Small", 1, 100)` ok, cost 21, cash 979. Drop the early-refusal and `refreshIfDue` part. |
| A7 | TreeArt_Test "uses art for every role…" | `expect.equal(checked, 5 * 24)` (120 confirmed: 8 species x 3 sizes x 5 roles). |
| A8 | PLACEBAR title clipping | Real issue: the bar host caps the plaque at 264 px at narrow desktop sizes, so widening is impossible. Ruling D10: short names for the placement title. `GameConfig.SpeciesShortNames = { EasternWhitePine = "White Pine" }` (after `Trees`, comment `-- CM2-G9d D10: placement bar title, fits the 264 px plaque`); helper after `speciesAtHqLevel`: `GameConfig.speciesShortName(speciesId: unknown): string` = short name, else `Trees[id].displayName`, else `""`. `StockingMode.client.lua` `speciesName` returns `GameConfig.speciesShortName(speciesId)`. Test: `longest` over `GameConfig.speciesShortName(id)` for `SpeciesOrder` (en "Placing Norway Spruce" = 254 px fits; English-only launch, de not asserted as before). |

Docs: DECISION_LOG CM2-G9d-a entry gets D10 (one line). GAME_DESIGN unchanged.

New tests unchanged (10). Expected: `tests=1383/1383` (1373 + 10). Any further failure: stop and report.

## Amendment 2 (2026-12-03, Studio playtest: step 99 HQ_SPECIES FAIL `Stock.Place failed: BayChanged`, customers left unpaused)
Root cause (test defect, server correct): `ctx.placeOne` (`Support/Base.lua` 675) sends `stockPayload` (661), whose `speciesId` is hard-coded `SPECIES = "DouglasFir"`. The bay holds BalsamFir (step (4) check passed), so `PlacementService.stockFromBay` line 99 (`bay.speciesId ~= speciesId` → `BayChanged`) refuses correctly. The bay index from `placed.data.bays[1]` is not the problem. Second defect: the plan's Playtest bullet 6 said `pauseCustomers false`; the runner requires customers to stay paused from 02 until 23 CLEANUP (CM2-LEAK22). No `src/` change.

Fix steps, all in `tests/studio/Playtest/Steps/Supplier.lua`:
| # | Change |
|---|---|
| B1 | Add locals next to the others: `local freeSlot = ctx.freeSlot`, `local stockPayload = ctx.stockPayload`. Keep `placeOne` (step 70 uses it). |
| B2 | Step 99 (5): replace `placeOne(S.userId, bayIndex)` with: re-read the bay on a fresh `snap(S.userId).bays` (first `bay` with `speciesId == "BalsamFir"` and `counts.Medium >= 1`, as step 97's `bayWith` does; `check` it is found, message `"no BalsamFir bay before placing"`); `local slot = freeSlot(S.userId)`; `check(slot ~= nil, "no free stocking slot for BalsamFir")`; `local payload = stockPayload(<that bay.index>, slot.x, slot.z, 1)`; `payload.speciesId = "BalsamFir"`; `actOk(S.userId, "Stock.Place", payload)`. Step (4)'s `bayIndex` check stays. |
| B3 | Before `call("pauseCustomers", true)` (line ~232): `local paused = call("customersPaused") == true`. Replace the final `call("pauseCustomers", false)` with `pcall(call, "pauseCustomers", paused)` (as DecorPlace 586/588); it runs on every exit path because the body and cleanup are both in pcall. |
| B4 | Step 99 header comment: "customers stay paused (state before the step restored)". |

Playtest bullets 5 and 6 above are superseded by B2 and B3.

`[ART] MissingArtAsset Trees/FrostcrownFir/Small` during step 64: expected, no follow-up. Step 64 (e) (`Steps/Trees.lua` 331-334) attaches a Small FrostcrownFir on purpose to test the primitive fallback; specials ship only `Large`.

Supplier tab UI check (bullet "Manual") is drivable headlessly, desktop only (PC-22: UI readings work, world screenshots stay black). Playtester, after step 99 passes, in Play mode: server `execute_luau` `setProgression {userId = <the real player's UserId>, hqLevel = 1}` (save the old level first); client `execute_luau` `Players.LocalPlayer.StudioUiHook:Invoke("openmanager", "Supplier")`, then count visible descendants of `PlayerGui.ChristmasMarketUI` whose name starts with `Card_` (expect 4: starters only); repeat at `hqLevel = 2` (expect 8, in `GameConfig.SpeciesOrder`; `probe "ChristmasMarketUI"` reports 0 clipped texts); `screen_capture` of the open tab as evidence; then restore the saved level. Land tab line: `Invoke("openmanager", "Land")` and read the HQ 2 line text. If `openmanager` returns `NoSave`/`NoLot`, report BLOCKED with that code.

Tier for this amendment: S (`implementer`): test-step only, no money/inventory/purchase code changes. Headless: `lune run tools/check.luau` stays at the Amendment 1 count. Studio: rerun smoke + `{"99"}`.
