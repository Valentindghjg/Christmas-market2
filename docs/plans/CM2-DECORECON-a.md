# CM2-DECORECON-a — Cash decor price ladder and "+X% customers" on every decor card

Written by: `planner-high` (Opus 5.5, medium). Implemented by: the agent for the tier below. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The 9 cash decorations cost much more ($2,000 to $90,000), each brings a fixed share of extra customers that grows with the price, and every decor card shows that share big ("+15% customers" with a customer icon).

## Source of truth
- Owner wish 2026-12-04 ~18:30 (DECISION_LOG "CM2-DECORECON", filed with this plan): decor clearly more expensive; half for cash, half for Robux; dearer = more customers; the effect written on the card. This part is the cash half; the Robux half is `docs/plans/CM2-DECORECON-b.md`.
- GAME_DESIGN §4 "Decor appeal (CM2-35c)" and "Decor shop (CM2-DECO1)"; `docs/plans/CM2-35c.md` R2, R3, R5; CM2-45c R2 (event pack = about half the shop value).
- Balance evidence: headless `[ECON]` 2026-12-04: cash/h HQ 1 3,590, HQ 2 9,837, HQ 3 18,189, HQ 4 29,900.
- RC10 rule: ships in RC10 only if done, headless green and Studio PASS before the freeze Sun 2026-12-06 ~12:00 CET; else the work stays on `wip/CM2-DECORECON-a` and ships with the first post-ad update (no runtime switch; nothing half-merged).

## Implementer tier
Tier: M. Reason: config plus the pure appeal module, two client panels and tests across several files; no save schema, purchase code, remote or validation change (prices are config read by the unchanged `Decor.Buy`).

## Skill checks
- game-design: every source needs a sink; the ladder is monotonic (price and customers rise together, strictly).
- gui: the badge sits inside the cell (no layout shift); phone compact cells 120 px: text scales down, never clips; no colour-only meaning (number plus word).
- security: the badge is display only; the server keeps prices (`GameConfig`), the client never sends a price (step 91 (e) stays).
- localization: player text only through keys in `src/shared/Localization.lua` (en and de tables).
- luau: `--!strict`, `DecorAppeal` stays pure (no new requires besides those it has).

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | `DecorShop.Items` prices, `DecorAppeal` keys |
| `src/shared/EventConfig.lua` | Change | FairPack and ChristmasEvePack prices |
| `src/shared/DecorAppeal.lua` | Change | top-N points, 1 point = 1 % customers, `customerPercent` |
| `src/client/DecorBadge.lua` | New | the "+X% customers" badge |
| `src/client/DecorShopPanel.lua`, `src/client/DecorCratePanel.lua` | Change | attach the badge in `buildCell` |
| `src/shared/Localization.lua` | Change | 1 key, en and de |
| `tests/studio/Cases/DecorAppeal_Test.lua`, `DecorShop_Test.lua`, `EventCalendar_Test.lua`, `CompanyDecorVisit_Test.lua`, `SightseerVisit_Test.lua` | Change | new values, new tests |
| `tests/studio/Playtest/Steps/Decor.lua` (step 91), `Sightseers.lua` (step 100) | Change | new prices and percents |
| `docs/GAME_DESIGN.md` §4/§11 decor lines, `docs/TEST_PLAN.md` steps 91 and 100 | Change | numbers |

## Data and config
All PROVISIONAL (owner wish 2026-12-04; numbers planner-high).

`GameConfig.DecorShop.Items` prices (ids, order and sizes unchanged):
| id | old | new price | customers (points) |
|---|---|---|---|
| MarketGiftPile | 250 | 2000 | 2 |
| MarketSnowyBench | 400 | 3500 | 3 |
| MarketFirewoodStack | 600 | 6000 | 4 |
| MarketSkateSign | 900 | 10000 | 5 |
| MarketSantaMailbox | 1400 | 15000 | 6 |
| MarketLanternRow | 2000 | 25000 | 8 |
| MarketLightArch | 3000 | 40000 | 10 |
| MarketCarouselHorse | 4500 | 60000 | 12 |
| MarketChristmasPyramid | 7500 | 90000 | 15 |

`GameConfig.DecorAppeal` (others unchanged):
- `Cap = 80` (was 60): at most +80 % customers from decor.
- `PointsDivisor = 40` (was 12), `MinPoints = 1`, `MaxPoints = 3` (was 10): the volume formula now only serves the free Advent/event decor, which gives 1 to 3.
- `Overrides` = the 9 Market ids with the points column above.
- Remove `MaxExtraStopping`; add `CustomerPercentPerPoint = 1` and `CountedItems = 10` (only the 10 strongest placed items count).
- Comment line above the table: `-- CM2-DECORECON-a: 1 point = 1 % more customers; the 10 strongest placed items count, capped at Cap.`

Resulting free decor points (volume / 40, rounded, 1..3): AdventWreath 1, AdventStarLantern 2, AdventCandyLamp 1, AdventSnowman 1, AdventGingerbreadHut 3, AdventReindeerSleigh 3; CandleArch 1, CandleLanternPost 1, CandleWreathStand 1, CandleMiniFir 1, CandleStarSled 2; FrostSnowflakeArch 2, FrostIceLantern 1, FrostIgloo 2, FrostPolarBear 1, FrostCrystalFir 2.

`EventConfig`: Advent3 `FairPack` price 5000 → 55000; Advent4 `ChristmasEvePack` 8500 → 110000 (CM2-45c R2: about half of the new shop value, 109,500 and 215,000). Comments keep "PROVISIONAL (CM2-45c R2)".

Save schema: unchanged (29). Owned decor stays; nothing refunded or migrated.

## Steps
1. `GameConfig`: the deltas above.
2. `EventConfig`: the two prices.
3. `DecorAppeal.lua`:
   - `points(state)`: collect `itemPoints(entry.itemId)` of every `isEntry` entry, `table.sort` descending, sum the first `CountedItems`.
   - `percent` unchanged (`min(100, floor(points × 100 / Cap))`); sightseers and tips keep using it.
   - `extraStopping(state) = math.min(points(state), Cap) * CustomerPercentPerPoint / 100`.
   - New `DecorAppeal.customerPercent(id: unknown): number`: the CocoaMachine → `math.floor(GameConfig.CocoaMachine.ArrivalBoost * 100 + 0.5)` (10); else `itemPoints(id) * CustomerPercentPerPoint`. Update the header comment (CM2-DECORECON-a).
4. `src/client/DecorBadge.lua` (`--!strict`), `DecorBadge.attach(cell: Frame, id: string): TextLabel?`:
   - `pct = DecorAppeal.customerPercent(id)`; `pct <= 0` → return nil, create nothing; an existing child `CustomersBadge` is reused (text updated).
   - `UiKit.label(cell, "CustomersBadge", UiKit.localizedFormat("decorCustomersBadge", pct), UiTheme.TextSize.Chip)`; Position `UDim2.fromOffset(6, 6)`, Size `UDim2.new(1, -12, 0, 26)`, `BackgroundTransparency = 0`, `BackgroundColor3 = UiKit.Colors.Valid`, `TextColor3 = UiKit.Colors.Snow`, `TextScaled = true` with a `UITextSizeConstraint` (Max 16, Min 10), `UICorner` 8 px, `ZIndex` = cell `ZIndex + 3`; `UiKit.setIcon(label, "team", "left")`.
5. `DecorShopPanel.buildCell` and `DecorCratePanel.buildCell`: call `DecorBadge.attach(cell, id)` as the last line before the cell is parented (shop: also for the Cocoa cell, "+10% customers").
6. Localization: en `decorCustomersBadge = "+%d%% customers"`, de `decorCustomersBadge = "+%d%% Kunden"` (next to the other decor keys).
7. Tests and playtest steps as below; docs lines (GAME_DESIGN decor appeal paragraph: new formula, Cap 80, top 10, 1 point = 1 %; decor shop line: "$2,000 Gift Pile to $90,000 Christmas Pyramid"; event packs $55,000 and $110,000; TEST_PLAN lines of 91 and 100).

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| DecorAppeal_Test | item points | GiftPile 2, SantaMailbox 6, LightArch 10, Pyramid 15, AdventWreath 1, AdventSnowman 1, AdventReindeerSleigh 3, CocoaMachine 0, unknown and nil 0 |
| DecorAppeal_Test | percent / boosts and tip | `stateAt(p)` with LightArch × (p × 8 / 100): 0, 4, 8 items → percent 0, 50, 100; `extraStopping` 0, 0.40, 0.80; tip values from `tipFor` unchanged |
| DecorAppeal_Test | view | one LightArch placed → percent 12, `extraStoppingPercent` 10, `cap` 80 |
| DecorAppeal_Test | only the strongest 10 count (new) | 12 GiftPiles → points 20; 10 Pyramids + 1 GiftPile → points 150, percent 100, `extraStopping` 0.80 |
| DecorAppeal_Test | customer percent (new) | Pyramid 15, GiftPile 2, AdventWreath 1, CocoaMachine 10, unknown 0 |
| DecorShop_Test | catalog matches the decision | `PRICES = {2000, 3500, 6000, 10000, 15000, 25000, 40000, 60000, 90000}` |
| DecorShop_Test | ladder rises (new) | in `DecorShop.Items` order both price and `DecorAppeal.itemPoints` strictly increase |
| EventCalendar_Test | packs | FairPack 55000, ChristmasEvePack 110000 |
| CompanyDecorVisit_Test, SightseerVisit_Test | existing | expected percents/boosts recomputed from the new config (same cases, same strictness) |

Expected count: today's total plus 3 new tests, all passing.

## Playtest (Studio, via playtester)
Studio now (prices are money). Smoke run plus:
1. Step 91 with new values: (c) cash 1999 → GiftPile `InsufficientFunds`, cash 1999; (d) cash 100000 → GiftPile bought (cash 98000), replay `DuplicateRequest`, Pyramid bought (cash 8000); (f) after flush and rejoin cash 8000, both crate counts kept. Update the step header comment.
2. Step 100 with new values: one LightArch → percent 12, extra 10; tip exactly `tipFor(12)`.
3. Visual (screenshot): open the decor shop: each of the 9 cells and the Cocoa cell shows a green badge, Gift Pile "+2% customers", Christmas Pyramid "+15% customers", Cocoa "+10% customers"; prices $2,000 … $90,000. Open the Decorate crate with an AdventSnowman: badge "+1% customers". Phone emulator (compact 120 px cells): badge text readable, not clipped.

## Acceptance
- `lune run tools/check.luau` green (stylua, selene, headless, rojo build).
- Steps 91, 100 PASS; badges seen as in playtest 3.
- Owned decor kept; save schema 29 unchanged; `Decor.Buy` code untouched.

## Out of scope
Robux decor, products and the Robux section (CM2-DECORECON-b); new models; tips and sightseer formulas; the Analytics tab layout (its "Extra customers" row already shows the new total); refunds or price compensation.

## Amendment 1 (2026-12-04): badge vs. "Limited" pill, out-of-list changes
Cause: the crate's `LimitedTag` (CM2-ADVRULES) sits at (4,4), 20 px high; the badge at (6,6) with a higher ZIndex covered it on Advent items.
Decision: the pill stays top-left (unchanged, it belongs to the picture's corner); the badge moves to the **bottom edge of the picture**, full width. Both are inside the picture area, so the layout never shifts.

| Item | AnchorPoint | Position | Size | ZIndex |
|---|---|---|---|---|
| `LimitedTag` (crate only) | unchanged (0,0) | unchanged `fromOffset(4, 4)` | unchanged, 20 px high, auto width | unchanged |
| `CustomersBadge` (shop and crate) | `Vector2.new(0, 1)` | `UDim2.new(0, 6, UiTheme.DecorShopGrid.pictureShare, -4)` | unchanged `UDim2.new(1, -12, 0, 26)` | unchanged `cell.ZIndex + 3` |

Check (pictureShare 0.5): desktop cell 168 px → picture 0-84, pill 4-24, badge 54-80; phone compact 120 px → picture 0-60, pill 4-24, badge 30-56. Gap of at least 6 px in both; badge never enters the Body (name, price, button). Colour, text size (Max 16, Min 10), corner and icon unchanged.

Steps for the implementer:
1. `src/client/DecorBadge.lua`, inside `attach` where the label is created: set `label.AnchorPoint = Vector2.new(0, 1)` and `label.Position = UDim2.new(0, 6, UiTheme.DecorShopGrid.pictureShare, -4)` (replaces `fromOffset(6, 6)`). Update the header comment: "sits at the bottom of the picture, below the Limited pill". No other file changes for the layout; `DecorCratePanel` and `DecorShopPanel` keep their current code.
2. Playtest step 3 adds: crate with an AdventSnowman shows both the red "Limited" pill (top-left) and the green "+1% customers" badge (picture bottom), not overlapping, on desktop and in the phone emulator.
3. Run `lune run tools/check.luau`.

Accepted changes outside the file list (no revert):
- `CompanyDecor_Test`, `CompanyEvents_Test`, `AnalyticsService_Test`: accepted, because only expected values follow the new config (same cases, same strictness; the plan's rule for CompanyDecorVisit/SightseerVisit applies to them too). The reviewer checks that no case or assertion was removed or loosened.
- TEST_PLAN count lines: accepted (docs must match the real test count).
- Step 100 tip: accepted as long as the step asserts the tip against `DecorAppeal.tipFor(12)` (the +6 is that value, not a separate hard-coded constant). If the step hard-codes 6, change it to compare with `tipFor(12)`.

## Verification (2026-12-05, reviewer; Studio place 92354134900807, playtester, combined run on `test/predeploy-0105` = DECORECON-a + PRICES on `main`)
- `SUMMARY mode=smoke steps=17 pass=17 fail=0 skip=0 seconds=99 result=PASS` (02a, 02, 03, 04, 05, 07, 08, 09, 13, 19, 41, 53, 91, 92, 100, 22, 23). Step 100: "12% after place and move; ... tip +$6 once". Step 53: "0 prompts".
- Badge, desktop, decor crate: PASS. Little Snowman (AdventSnowman) shows the red "Limited" pill top-left and the green "+1% customers" at the picture bottom, no overlap. Door Wreath, Gift Pile +2 %, Christmas Pyramid +15 % read.
- BLOCKED: decor shop cells (shop panel not reachable from the HUD in the test, ComputerTray hidden) and phone 120 px cells (no device emulation). Both go to the CM2-RC10 live check (8) as owner checks; the shop cells use the same `DecorBadge` module as the crate.
- Headless `lune run tools/check.luau` on `main` after merging this branch and `wip/CM2-PRICES`: PASS, tests 1548/1548.
