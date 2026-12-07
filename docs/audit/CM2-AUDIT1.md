# CM2-AUDIT1: merged audit list (parts A and C; part B pending)

Merged by the tier L planner, 2026-12-07, from `docs/audit/CM2-AUDIT1-A.md` (35 rows) and `docs/audit/CM2-AUDIT1-C.md` (20 rows). Code base: `main` 37e212de (live e913c6cd plus test tooling). Each source row keeps its full evidence in its part file; this list gives the merged item, the fix that is now decided and its status.

**Priorities:** P1 bug, P2 understanding, P3 findability, P4 gap. **Status:** `now` = in the first fix batch CM2-AUDITFIX1 (feature freeze: bug, look and understanding fixes only, no schema bump before 2026-12-10, player text only via Localization keys within the `Localization_Test` limits for en and de); `later` = backlog entry after the ad; `owner` = needs a Product Owner action or decision.

**Binding base-chat rulings (2026-12-07):** C-09 (VIP first offer after 300 s; at "Done" one popup at a time: completion text, goal, boost toast, then daily rewards), C-10 (community pop-up after 4 min play time, after the tutorial, only when no other window or toast is open, once per session; replaces the 12-min addendum), C-07 (one-time Settings hint now, rail move later), C-16c (free 2nd parking space later), C-01 (goal tap opens the Lot Manager on the right tab with the buy button highlighted), C-02 (permanent goal line with the same tap, no overlap at 666x374), C-03 ("Stock your new trees!" after the tutorial), C-14 and C-05/A-11 renames.

**Planner rulings in this merge:** the stocking verb stays "Stock" (matches the ruled C-03 text "Stock your new trees!" and the world prompt "Stock %s"), so A-06 and A-15 use "Stock", not "Place"; the decor action tile becomes "Crate" (the action-tile test allows at most 6 characters, so "My decor" does not fit) and the rail button keeps "Decor"; OBSERVED tab labels Land, Employees, Analytics and Layout are renamed for kid understanding (base chat already ruled Land); the OBSERVED staff role name "Lot Manager" and the OWNER DECIDED workshop "Coming soon" card are not changed without the owner.

## List

| ID | Prio | Source | Where | Evidence (summary) | Fix | Tier | Status |
|---|---|---|---|---|---|---|---|
| AU-01 | P1 | A-01 | `TutorialHint.lua` Checkout row; `BusinessState.holdsFirstCustomer` | After Place then "Return tree", no lot tree is left; the first customer is held, the hint says "Go to the counter!" forever | Checkout with no unreserved lot tree and bay trees: Stock row with the bay arrow | M | now (1b) |
| AU-02 | P1 | A-02 | `TutorialHint.lua` Stock row | Starter trees sold back before the first Place: "Your trees are coming!" with nothing coming | No bay trees and nothing arriving: the Order rows (computer arrow) | S | now (1b) |
| AU-03 | P1 | A-03 | `QuestPanel.lua:382`, `AdventPanel.lua:445`, `UiKit.railAlert` | Phone rail tile text box 46x15 px; "Quests (3)" wraps and clips | Compact: plain label, count in the `RailAlert` circle | S | now (1c) |
| AU-04 | P1 | A-04 | `PlotPicker.lua:495`, `plotPickerHint` | First screen shows "← → or A/D" on touch and gamepad | Hint key by `PreferredInput` (touch, gamepad, keyboard) | S | now (1c) |
| AU-05 | P1 | A-05, A-30 | `layoutTile`, `layoutTitle`, action tile 44 px | "Layout" is a design word and near the tile edge on phones | "Move" / "Move things" | S | now (1d) |
| AU-06 | P2 | A-06, A-08 | tutorial keys | "Tap ..." on every device; "Go to the counter!" while standing there | Device-neutral texts; "Wait at the counter!" | S | now (1b) |
| AU-07 | P2 | A-07 | `TutorialHint.pick` held LotManager on Order | Arrow, no sentence in the old 69 % drop window | Bar text "Add trees, then order!" | S | now (1b) |
| AU-08 | P2 | A-09 | `WorldLabels.showToast` | Every toast hides after 2.8 s | Duration clamp(2 + 0.35 x words, 3, 5.5) s | S | now (1a) |
| AU-09 | P2 | A-10 | `LocalizationWinter` | Winter tutorial names the net machine; "Hold Wrap it!" | Winter overrides for `tutorialNet`, `tutorialNetHold` | S | now (1b) |
| AU-10 | P2 | A-11, C-05, A-12 | `decorButton`, `decorateTile`, `welcomeGiftToast` | Two buttons named "Decor"; the gift sits in the crate, not on the lot | Tile "Crate", rail stays "Decor"; toast "Gift snowman: open Crate!" | S | now (1d) |
| AU-11 | P2 | A-13 | `starterBoostToast` | "x2" and "min" | "Double cash for 30 minutes!" | S | now (1d) |
| AU-12 | P2 | A-14 | 10 reputation keys | Hard word, phone pill drops the title | "Stars" everywhere (not `shopDesc*`, see AU-22) | S | now (1d) |
| AU-13 | P2 | A-15 | bay keys | "Bay", "stock trees out" | "Delivery spot" words, verb "Stock" kept | S | now (1d) |
| AU-14 | P2 | A-16 | save status keys | "Plot" and "Lot" for one place | "Lot" everywhere | S | now (1d) |
| AU-15 | P2 | A-17 | pricing keys, `PricingView` | wholesale, margin, profit, % | Plain texts; `pricingSizes` 3 args | S | now (1e) |
| AU-16 | P2 | A-18 | stats keys, `analytics` | revenue, avg, sightseers | Plain texts; tab "Stats" | S | now (1e) |
| AU-17 | P2 | A-19 | HQ lock keys, `hudGoalHqLevel` | Building names plus "(HQ 2)" | "Needs HQ level N."; goal "Make your HQ bigger" | S | now (1e) |
| AU-18 | P2 | A-20, C-14 | `employees`, `land`, `landUnlockEmployeeCapacity` | Goal says helper, tab says Employees; parking and HQ under "Land" | Tabs "Helpers" and "Upgrades"; "Room for %d helpers" | S | now (1e) |
| AU-19 | P2 | A-20 (role) | `staffLotManager` vs the Lot Manager window | Staff role and window share a name | Rename the role ("Tree Buyer") or the window; the role name is OBSERVED | S | owner |
| AU-20 | P2 | A-21 | supplier keys | ETA, In Transit, restock, ft, unreserved | Plain texts, Winter overrides alongside | S | now (1e) |
| AU-21 | P2 | A-31 | Land keys | expansion, tier, studs, requirement | Plain texts | S | now (1e) |
| AU-22 | P2 | A-23 | `shopDesc*` | 13-17 words, "reputation", "Stacks with" | Short texts; must match the Creator Hub, owner edits both in one release | S | owner |
| AU-23 | P2 | A-22 | shop value keys | "≈", "×", cash per Robux | Plain value lines | S | now (1f) |
| AU-24 | P2 | A-24 | `stormActive` | "$" as a word | "Snowstorm! %dx cash · %s" | S | now (1f) |
| AU-25 | P2 | A-25 | `rebirthAsk` | Does not say what is lost | "Lot, cash and land reset. Money x%s forever." | S | now (1f) |
| AU-26 | P2 | A-26 | receipt wait keys | "rejoin" | "next visit" | S | now (1f) |
| AU-27 | P2 | A-27 | `vipPaidStays` | Unclear | "This guest paid. Shops first!" | S | now (1f) |
| AU-28 | P2 | A-28 | save size keys | Duos, Trios, Co-op | "2 players", "Team of %d" | S | now (1f) |
| AU-29 | P2 | A-29 | stocking toggle keys | State not in the text, "Return" | "Row: on/off", "Put back: on/off" | S | now (1d) |
| AU-30 | P2 | A-32 | `hudYourLot` | Phone pill drops "Your lot" | "Lot" | S | now (1d) |
| AU-31 | P2 | A-33, C-17 | `LandTab` workshop card, "Soon" lines | Elf Workshop "Coming soon" card (OWNER DECIDED, PRODUCT_SPEC HQ tiers) | Hide the card until it ships: owner decision; building it: later CM2-WORKSHOP | S / L | owner (hide), later (build) |
| AU-32 | P2 | A-34 | cross-server keys | server, listing, teleport | Plain texts | S | now (1f) |
| AU-33 | P2 | A-35 | `notEnoughTrees`, `treeReserved` | "unreserved", "RESERVED" | "free trees", "PICKED" | S | now (1d) |
| AU-34 | P2 | C-09 | `Tutorial.client`, `QuestPanel` auto-open, `StarterBoostService` toast, `VipGuest.FirstDelaySeconds = 20` | Within 30 s of Done: done text, daily panel, boost toast, Robux VIP, goal pop | VIP 300 s; at Done one at a time: done text, goal, boost toast, then daily, offers, community | M | now (1a) |
| AU-35 | P2 | C-13 | `layoutPick`, `layoutHintClick/Tap` | Says "decoration" but HQ and break area move too | "something" | S | now (1d) |
| AU-36 | P2 | C-03 | `Tutorial.client` after Done | Ordered trees wait in the bays, no restock nudge | Coach hint "Stock your new trees!" with the bay arrow | M | now (1b) |
| AU-37 | P3 | C-01 | `UiController` goal tap | Goal "Add a parking spot" has no route | Tap opens the Lot Manager on Upgrades/Helpers with the button highlighted | M | now (1c) |
| AU-38 | P3 | C-02 | `GoalPop`, `UiController` | Goal card pops 6 s once, then no goal in the HUD | Permanent goal line, same tap | S | now (1c) |
| AU-39 | P3 | C-06 | `DecorCratePanel.lua:105` | Empty crate is a dead end | "Buy decor" button to the decor shop | S | now (1c) |
| AU-40 | P3 | C-07 | HQ computer > Settings | Saves, team, finder, sound two levels deep | One-time toast after goal 3; rail move later (CM2-SETTINGSRAIL) | S | now (hint) (1c), later (rail) |
| AU-41 | P3 | C-10 | `CommunityBoost.PopupAfterSeconds = 12 * 60` | Average session 6.3 min | 4 min, after the tutorial, no window or toast open, once per session | S | now (1a) |
| AU-42 | P3 | C-08 | Lot Manager tile | No dot when an upgrade is affordable | Dot on the tray tile and tab | M | later (CM2-LMDOT) |
| AU-43 | P3 | C-11 | `ReturnHooks` | Welcome-back card omits Cash Rush time left | One line "x2 Cash: %d min left" | S | later (CM2-RETURNBOOST) |
| AU-44 | P3 | C-12 | `LandTab` rebirth | No notice at HQ 4 | One-time toast | S | later (CM2-REBIRTHTOAST) |
| AU-45 | P3 | C-19 | `WorldService` computer | No world label for the computer | Small "Computer" billboard | S | later (CM2-COMPUTERLABEL) |
| AU-46 | P4 | C-04 | `GameConfig.Goals.Ladder` | Ladder ends at "Sell 150 trees" | 7 more config rows (PROVISIONAL rewards) | S | later (CM2-GOALLADDER2) |
| AU-47 | P4 | C-15 | `OnboardingFunnel` | Minutes 4-10 not tracked | Funnel steps goal 1, goal 2, restock | S | later (CM2-FUNNEL2) |
| AU-48 | P4 | C-16b | `BoostChips` | x2 ends at minute 30 without notice | Toast when Cash Rush ends | S | later (CM2-BOOSTENDTOAST) |
| AU-49 | P4 | C-16c | `GameConfig` parking | One space at start | Free 2nd parking space (balancing) | S | later (CM2-PARKFREE2) |
| AU-50 | P4 | C-18 | `CompanyStaff.lua:94-96` | Dead "Standby" branch and string | Remove or comment | S | later (CM2-STANDBYCLEAN) |
| AU-51 | P4 | C-20 | `DecorShop` prices | All decor locked in the first 30 min | "$X more" chip, with CM2-OFFER-SHORTFALL | M | later (CM2-DECORSAVEUP) |
| — | — | C-16a | — | Covered by AU-37 | — | — | merged |

## Counts
51 items from 55 source rows (A-08 into AU-06, A-30 into AU-05, C-05 and A-12 into AU-10, C-14 into AU-18, C-17 into AU-31, C-16a into AU-37; A-20 split into AU-18 and AU-19, C-16 into AU-48 and AU-49).
- By priority: P1 5 · P2 31 · P3 9 · P4 6.
- By status: now 38 (AU-40 counts as now for its hint) · later 10 (plus the rail half of AU-40 and the build half of AU-31) · owner 3 (AU-19, AU-22, AU-31 hide).

## Fix batch CM2-AUDITFIX1 (status `now`)
One batch branch `wip/CM2-AUDITFIX1` from `main`; plans run strictly in this order, never two at once (several touch `Localization.lua`, `UiKit.lua` or `Tutorial.client.lua`); one combined Studio run at the end (runner steps 120-126 plus smoke and steps 90, 118, 119, 119b).

| Plan | Tier | Items |
|---|---|---|
| `docs/plans/CM2-AUDITFIX1a.md` popup order after the tutorial | M | AU-08, AU-34, AU-41 |
| `docs/plans/CM2-AUDITFIX1b.md` tutorial hints and the stock coach | M | AU-01, AU-02, AU-06, AU-07, AU-09, AU-36 |
| `docs/plans/CM2-AUDITFIX1c.md` HUD, goal line and goal route | M | AU-03, AU-04, AU-37, AU-38, AU-39, AU-40 (hint) |
| `docs/plans/CM2-AUDITFIX1d.md` wording: HUD, world and stocking | S | AU-05, AU-10, AU-11, AU-12, AU-13, AU-14, AU-29, AU-30, AU-33, AU-35 |
| `docs/plans/CM2-AUDITFIX1e.md` wording: Lot Manager | S | AU-15, AU-16, AU-17, AU-18, AU-20, AU-21 |
| `docs/plans/CM2-AUDITFIX1f.md` wording: shop, saves, other | S | AU-23, AU-24, AU-25, AU-26, AU-27, AU-28, AU-32 |

## B (Studio walkthrough)
Placeholder: part B (Studio walkthrough) is still running; its findings are appended here and merged into the list above by the planner.
