# CM2-ROBUXID — Enter the confirmed Robux product IDs

## Goal
Part A: Frostcrown Fir, Hollyberry Spruce and the Advent Decor Crate become buyable. Part B (after PC-54): the 3 event trees become buyable too.

## Source of truth
Backlog 38c; DECISION_LOG 2026-12-05 "CM2-ROBUXID: owner confirms the 6 Robux products" (owner confirmation, scope ruling); CM2-EVENTROBUX E2, E4, E6; CM2-SPT-MERGE. Timing (owner): "Nach dem Reset".

## Implementer tier
Tier: S. Reason: config ID values plus test and doc expectations only; the grant, receipt and prompt paths are unchanged (Studio PASS at 85e6b33). Studio test before `main` because purchases go live.

## Skill checks
- monetization: value only from the server receipt path; no prompt for a product whose `id <= 0 or not ready` (unchanged, keep).
- tooling: CI gates on the parsed count (`tests=N/N`), not on exit codes.
- collaboration-mode: purchases are high risk; the owner confirmation is recorded verbatim (DECISION_LOG).

## Data and config (IDs byte-exact)
| Key | ID | Part |
|---|---|---|
| TreeFrostcrown | 3740076988 | A |
| TreeHollyberry | 3740077120 | A |
| EventDecorPack | 3740077550 | A (ruling: grants the uploaded Candle decor, no fallback) |
| EventTreeCandlelight | 3740077239 | B |
| EventTreeStarlight | 3740077353 | B |
| EventTreeSnowberry | 3740077450 | B |
No schema change. `ready` already follows `id > 0` for SpecialTrees and Event.

## Part A steps
1. `src/shared/ShopConfig.lua` `CREATED_IDS`: replace the comment line `-- TreeFrostcrown, TreeHollyberry and the event products: ID 0 ...` with `TreeFrostcrown = 3740076988, -- CM2-ROBUXID (owner 2026-12-05)`, `TreeHollyberry = 3740077120,`, `EventDecorPack = 3740077550,` and `-- The 3 event trees: ID 0 until CM2-EVENTROBUX-m (PC-54) is on main (CM2-ROBUXID part B).`
2. `tests/studio/Cases/ShopConfig_Test.lua`: same 3 lines in `IDS` (after VipGuest); ready rule: `index <= 12 or product.key == "VipGuest" or product.category == "PremiumDecor" or product.category == "SpecialTrees" or product.key == "EventDecorPack"`.
3. `MonetizationService_Test.lua` `configWithIds`: reset condition adds `or copy.category == "Event"`; comment: test copies of SpecialTrees, Event and PremiumDecor start not ready, tests opt in.
4. `ShopView_Test.lua`: tabs `"Starter,Passes,Cash,Boosts,SpecialTrees,Event,PremiumDecor,Soon"`; `#soon` 3, `soon[1].key` `"EventTreeCandlelight"`; comment: 3 event trees ID 0 until part B.
5. `OfferRotation_Test.lua` expected: after `"BoostRested"` insert `"TreeFrostcrown"`, `"TreeHollyberry"`, `"EventDecorPack"` (comment `-- CM2-ROBUXID`).
6. `tests/studio/Playtest/Steps/Shop.lua`:
   - header: "exist for 24 products" -> 25; step 53 text: 25 with an ID `Buy`/`Owned`, the other 3 `ComingSoon` (the 3 event trees until CM2-ROBUXID part B); 51e (a) text as below.
   - `guardStep`: `live == 25 and soon == 3`, message "expected 25 and 3", return `"25 live (Buy/Owned), 3 ComingSoon, ..."`. Probe stays `EventTreeCandlelight`.
   - 51s: `PROBE_KEY` unchanged; comment "keeps ID 0 until CM2-ROBUXID part B".
   - 51e (a): prompt only `EVENT_TREE_KEY` -> `ComingSoon`; then `call("shopAction", { userId = R.userId, action = "Shop.Catalog", payload = {} })`, the `EventDecorPack` entry has state `"Buy"` (check message `"EventDecorPack is <state>, expected Buy"`); `shopPrompts` unchanged. Comment above `EVENT_TREE_KEY`: "the tree is Coming soon while its ID is 0; the pack is live (CM2-ROBUXID)". Never prompt the pack (real purchase dialog).
7. `docs/RELEASE_CHECKLIST.md` rows: TreeFrostcrown, TreeHollyberry, EventDecorPack -> `ja, ID <id> (CM2-ROBUXID)`; the 3 event trees -> `angelegt, ID <id>; im Code mit CM2-EVENTROBUX-m nach PC-54 (CM2-ROBUXID Teil B)`.

## Part B steps (only once CM2-EVENTROBUX-m is merged to `main`, after PC-54; same branch rules)
1. `CREATED_IDS` and `ShopConfig_Test` `IDS`: add the 3 event tree lines; drop the part B comment. Ready rule: replace the EventDecorPack clause with `product.category == "Event"`.
2. `ShopView_Test`: tabs without `,Soon`; `#soon` 0; drop the `soon[1]` line.
3. `OfferRotation_Test`: insert `EventTreeCandlelight`, `EventTreeStarlight`, `EventTreeSnowberry` between `TreeHollyberry` and `EventDecorPack`.
4. `CompanyEvents_Test` ("summarizes the event"): `row.ready` true.
5. `Shop.lua`: header 28; 53 `live == 28 and soon == 0` and drop its ComingSoon prompt probe; 51s drop (b) and `PROBE_KEY`; 51e (a) becomes the catalog check that the tree and the pack are `Buy`. ComingSoon stays covered headless (MonetizationService_Test "validates Shop.Prompt", "event prompts").
6. `RELEASE_CHECKLIST` event tree rows -> `ja, ID <id> (CM2-ROBUXID)`.

## Tests (headless)
No new test; changed assertions only (steps above). Expected count: base count unchanged (1651/1651 at cddb98c).

## Playtest (Studio, via playtester)
Part A: smoke, then `53`, `51s`, `51e`. No real purchase; no step prompts a product with an ID.
1. 53: 28 products, 25 live, 3 ComingSoon, 0 prompts.
2. 51s: Candlelight probe ComingSoon, Frostcrown granted once, ordered, sold.
3. 51e: Starlight prompt ComingSoon, catalog EventDecorPack `Buy`, pack +3 x5 once, kept after rejoin.
4. Command bar (server): `MarketplaceService:GetProductInfo(id, Enum.InfoType.Product)` for 3740076988, 3740077120, 3740077550: `PriceInRobux` 149, 149, 29; names Frostcrown Fir, Hollyberry Spruce, Advent Decor Crate. Mismatch: FAIL to the owner, no code change.
5. Open the shop as R: tabs Special trees and Event visible, all tabs fit, no overlap (screenshot).
Part B: smoke, `53` (28/0), `51e`, `51s`, `64`, GetProductInfo of the 3 event tree IDs (199 each).

## Acceptance
- `lune run tools/check.luau` green, count as above.
- Part A: only TreeFrostcrown, TreeHollyberry, EventDecorPack change state; no other product changes; Studio steps PASS.
- Part B: the 3 event trees live, 28/0, Studio PASS.
- 38c stays open after part A ("part B waits on PC-54").

## Out of scope
Prices, grants, strings, models, schema; event-only sale (E2); real purchases (PC-10).
