# CM2-AUDIT1: merged audit list (parts A and C; part B pending)

Merged by the tier L planner, 2026-12-07, from `docs/audit/CM2-AUDIT1-A.md` (35 rows) and `docs/audit/CM2-AUDIT1-C.md` (20 rows). Code base: `main` 37e212de (live e913c6cd plus test tooling). Each source row keeps its full evidence in its part file; this list gives the merged item, the fix that is now decided and its status.

**Priorities:** P1 bug, P2 understanding, P3 findability, P4 gap. **Status:** `now` = in the first fix batch CM2-AUDITFIX1 (feature freeze: bug, look and understanding fixes only, no schema bump before 2026-12-10, player text only via Localization keys within the `Localization_Test` limits for en and de); `later` = backlog entry after the ad; `owner` = needs a Product Owner action or decision.

**Binding base-chat rulings (2026-12-07):** C-09 (VIP first offer after 300 s; at "Done" one popup at a time: completion text, goal, boost toast, then daily rewards), C-10 (community pop-up after 4 min play time, after the tutorial, only when no other window or toast is open, once per session; replaces the 12-min addendum), C-07 (one-time Settings hint now, rail move later), C-16c (free 2nd parking space later), C-01 (goal tap opens the Lot Manager on the right tab with the buy button highlighted), C-02 (permanent goal line with the same tap, no overlap at 666x374), C-03 ("Stock your new trees!" after the tutorial), C-14 and C-05/A-11 renames.

**Planner rulings in this merge:** the stocking verb stays "Stock" (matches the ruled C-03 text "Stock your new trees!" and the world prompt "Stock %s"), so A-06 and A-15 use "Stock", not "Place"; the decor action tile becomes "Crate" and the rail keeps "Decor" (base chat OK). **Base chat 2026-12-07 (binding):** Employees → Helpers, Analytics → Stats, Reputation → Stars OK (OBSERVED names changed deliberately for kid understanding); Layout → "Build" (not "Move"; "Build" is unused elsewhere); staff role → "Manager" (window stays "Lot Manager"); the Elf Workshop card is hidden while it does not exist; shorter shop descriptions OK (Creator Hub paste: PC-63).

## List

| ID | Prio | Source | Where | Evidence (summary) | Fix | Tier | Status |
|---|---|---|---|---|---|---|---|
| AU-01 | P1 | A-01 | `TutorialHint.lua` Checkout row; `BusinessState.holdsFirstCustomer` | After Place then "Return tree", no lot tree is left; the first customer is held, the hint says "Go to the counter!" forever | Checkout with no unreserved lot tree and bay trees: Stock row with the bay arrow | M | now (1b) |
| AU-02 | P1 | A-02 | `TutorialHint.lua` Stock row | Starter trees sold back before the first Place: "Your trees are coming!" with nothing coming | No bay trees and nothing arriving: the Order rows (computer arrow) | S | now (1b) |
| AU-03 | P1 | A-03 | `QuestPanel.lua:382`, `AdventPanel.lua:445`, `UiKit.railAlert` | Phone rail tile text box 46x15 px; "Quests (3)" wraps and clips | Compact: plain label, count in the `RailAlert` circle | S | now (1c) |
| AU-04 | P1 | A-04 | `PlotPicker.lua:495`, `plotPickerHint` | First screen shows "← → or A/D" on touch and gamepad | Hint key by `PreferredInput` (touch, gamepad, keyboard) | S | now (1c) |
| AU-05 | P1 | A-05, A-30 | `layoutTile`, `layoutTitle`, action tile 44 px | "Layout" is a design word and near the tile edge on phones | "Build" / "Build mode" (base chat: not "Move", layout mode has a Move button) | S | now (1d) |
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
| AU-19 | P2 | A-20 (role) | `staffLotManager` vs the Lot Manager window | Staff role and window share a name | Base chat: the role becomes "Manager", the window stays "Lot Manager" | S | now (1e A1) |
| AU-20 | P2 | A-21 | supplier keys | ETA, In Transit, restock, ft, unreserved | Plain texts, Winter overrides alongside | S | now (1e) |
| AU-21 | P2 | A-31 | Land keys | expansion, tier, studs, requirement | Plain texts | S | now (1e) |
| AU-22 | P2 | A-23 | `shopDesc*` | 13-17 words, "reputation", "Stacks with" | Short texts in game now (1f A1); owner pastes them into the Creator Hub (PC-63) | S | now (1f A1) + owner (PC-63) |
| AU-23 | P2 | A-22 | shop value keys | "≈", "×", cash per Robux | Plain value lines | S | now (1f) |
| AU-24 | P2 | A-24 | `stormActive` | "$" as a word | "Snowstorm! %dx cash · %s" | S | now (1f) |
| AU-25 | P2 | A-25 | `rebirthAsk` | Does not say what is lost | "Lot, cash and land reset. Money x%s forever." | S | now (1f) |
| AU-26 | P2 | A-26 | receipt wait keys | "rejoin" | "next visit" | S | now (1f) |
| AU-27 | P2 | A-27 | `vipPaidStays` | Unclear | "This guest paid. Shops first!" | S | now (1f) |
| AU-28 | P2 | A-28 | save size keys | Duos, Trios, Co-op | "2 players", "Team of %d" | S | now (1f) |
| AU-29 | P2 | A-29 | stocking toggle keys | State not in the text, "Return" | "Row: on/off", "Put back: on/off" | S | now (1d) |
| AU-30 | P2 | A-32 | `hudYourLot` | Phone pill drops "Your lot" | "Lot" | S | now (1d) |
| AU-31 | P2 | A-33, C-17 | `LandTab` workshop card, "Soon" lines | Elf Workshop "Coming soon" card (OWNER DECIDED, PRODUCT_SPEC HQ tiers) | Base chat: hide the card and the "Soon" line until it ships (1e A1); build: later CM2-WORKSHOP | S / L | now (hide, 1e A1), later (build) |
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
Part B adds AU-52 to AU-72 (21 rows from B-01 to B-24: B-01+B-02 and B-04+B-05+B-19 merged; B-15 duplicates AU-37/38, B-08 rides on AU-13/AU-36). Part B by status: now 11 (AU-52 to AU-57, AU-60c, AU-61, AU-64, AU-67, AU-72) · later 10 rows (AU-58, 59, 60b, 62, 63, 65, 66, 68, 69, 70) plus the halves of AU-52 and AU-57 · owner check 1 (AU-54) · closed 1 (AU-71).
Parts A and C:
51 items from 55 source rows (A-08 into AU-06, A-30 into AU-05, C-05 and A-12 into AU-10, C-14 into AU-18, C-17 into AU-31, C-16a into AU-37; A-20 split into AU-18 and AU-19, C-16 into AU-48 and AU-49).
- By priority: P1 5 · P2 31 · P3 9 · P4 6.
- By status (after the base-chat rulings 2026-12-07): now 41 (AU-40 counts as now for its hint; AU-19, AU-22, AU-31 hide moved to now) · later 10 (plus the rail half of AU-40 and the build half of AU-31) · owner 0 (AU-22 keeps the owner's Creator Hub paste, PC-63).

## Fix batch CM2-AUDITFIX1 (status `now`)
One batch branch `wip/CM2-AUDITFIX1` from `main`; plans run strictly in this order, never two at once (several touch `Localization.lua`, `UiKit.lua` or `Tutorial.client.lua`); one combined Studio run at the end (runner steps 120-128 plus smoke and steps 90, 118, 119, 119b).

| Plan | Tier | Items |
|---|---|---|
| `docs/plans/CM2-AUDITFIX1a.md` popup order after the tutorial | M | AU-08, AU-34, AU-41 |
| `docs/plans/CM2-AUDITFIX1b.md` tutorial hints and the stock coach | M | AU-01, AU-02, AU-06, AU-07, AU-09, AU-36 |
| `docs/plans/CM2-AUDITFIX1c.md` HUD, goal line and goal route | M | AU-03, AU-04, AU-37, AU-38, AU-39, AU-40 (hint) |
| `docs/plans/CM2-AUDITFIX1d.md` wording: HUD, world and stocking | S | AU-05, AU-10, AU-11, AU-12, AU-13, AU-14, AU-29, AU-30, AU-33, AU-35 |
| `docs/plans/CM2-AUDITFIX1e.md` wording: Lot Manager (+ Amendment 1: role "Manager", workshop hidden) | S | AU-15, AU-16, AU-17, AU-18, AU-19, AU-20, AU-21, AU-31 hide |
| `docs/plans/CM2-AUDITFIX1f.md` wording: shop, saves, other (+ Amendment 1: shop descriptions) | S | AU-22, AU-23, AU-24, AU-25, AU-26, AU-27, AU-28, AU-32 |
| `docs/plans/CM2-AUDITFIX1g.md` walkthrough fixes and checks | M | AU-52 to AU-57, AU-64 (1b A1: AU-60c; 1c A1: AU-72) |

## B (Studio walkthrough)
Source: Studio walkthrough 2026-12-07 at the hidden 602x721 portrait viewport (compact: width < `UiTheme.CompactWidth` 720), account owns all 4 passes; findings B-01 to B-24 as relayed by the coordinator. Merged with A/C where they overlap.

| ID | Prio | Source | Where | Evidence (summary) | Fix | Tier | Status |
|---|---|---|---|---|---|---|---|
| AU-52 | P2 | B-07 | `StockingMode.start` pointer 8 studs ahead of the player | The default ghost spot at the bays is a KeepClear zone; 5 of 7 tries refused | Start on the nearest valid spot (`Stocking.nearestValid`); marking keep-clear zones: later CM2-KEEPCLEARMARK | M | now (1g) |
| AU-53 | P1 | B-22 | save list summaries (`SaveSlotService.flushSummaries`, `SummaryWriteSeconds = 300`) | "Playtest A" list cash rose $29,541 → $35,193 while not active | Verdict below; proof step 127 | M | now (1g check) |
| AU-54 | P1? | B-03 | computer tray tiles, Come-back card buttons | Real clicks did nothing late in the session; `press` hook worked | Verdict below; hook `clickblockers`; owner manual check | S | now (1g hook) + owner check |
| AU-55 | P2 | B-10 | `QuestPanel.setButton` | Unfinished quests show an active-looking "Claim" with an hourglass | Disabled look, "Not yet" | S | now (1g) |
| AU-56 | P3 | B-17 | `QuestPanel.checkAutoOpen` | Quests auto-open on every join and save switch | Only when the daily reward is claimable, once per session | S | now (1g) |
| AU-57 | P3 | B-18 | `LandView.rowLine`; panel chrome | "Lot expansion: 6 of 5"; close button contrast, cut titles, blank maxed cards, cut staff text | Clamp met rows (1g); the look items: later CM2-UILOOK2 | S | now (clamp), later (look) |
| AU-58 | P1 | B-01, B-02 | `UiTheme.dialogLayout` compact branch; save picker, Team/Finder chips | At 602x721 the compact dialog is 421 px (0.7 x width) with a 185 px list column (`COMPACT_FOOTER_MIN` 200): labels 11 px, "Da", cut words, Play "✓ P" | Portrait/narrow layout (stack list and footer): later CM2-PORTRAITUI; at 666x374 the list column is 230 px: owner look-check now (1g), a cut there becomes a `now` amendment | M | later + owner look-check |
| AU-59 | P2 | B-04, B-05, B-19 | in-game save picker | Rename scrolls to top; "+ New save" makes "Tree Lot 1127" off-screen with no name step; no Day/cash/rating | later CM2-SAVEPICKER2 | M | later |
| AU-60 | P2 | B-06 | tutorial bar | (a) no text while docked in placement; (b) Lot Manager arrow covers "Clear"; (c) "Check out" shown 53 studs away | (a) by design (the stocking bar shows its own hint); (b) later CM2-ARROWCLEAR; (c) "Go to the counter!" when far (1b A1) | S | now (c), later (b) |
| AU-61 | P2 | B-08 | Suggested-order button after the tutorial order | "Error: All bays are full. Stock trees out first." | Merged: AU-13 text (1d) and the stock coach AU-36 (1b) | S | now (merged) |
| AU-62 | P2 | B-09 | customers "NoConversion" | 6 of 9 left on day 1 with no reason shown | Show why customers leave | M | later CM2-WALKOUTREASON |
| AU-63 | P2 | B-11 | Catalog "in stock", Analytics sold/avg/revenue | "0 in stock" vs "Trees on lot 4"; 73 x $139 ≠ $25,975 unexplained (multipliers) | Clarify stock words and revenue line | S | later CM2-STATSCLARITY |
| AU-64 | P2 | B-12 | `teamNoCode` above "Invite friends" | Contradiction on Solo saves | "Solo save: friends can visit, not join." | S | now (1g) |
| AU-65 | P2 | B-13 | Layout mode camera and bar | Camera on parking/street, labels wrap at 59 px, rail covers the lot | Camera frames the lot; bar labels fit | M | later CM2-LAYOUTCAM |
| AU-66 | P2 | B-14 | Rebirth "Start Again" card | Does not say what you gain | Gain line on the card (with AU-25 text) | S | later CM2-REBIRTHCARD |
| AU-67 | P3 | B-15 | goal card | Hides after 7 s, click does nothing | Duplicate of AU-37/AU-38 (C-01/C-02) | — | now (merged, 1c) |
| AU-68 | P3 | B-16 | Lot Manager tabs (compact), size markers, countdown chip | Icon-only tabs, unexplained icons | Labels or a legend | S | later CM2-TABLABELS |
| AU-69 | P3 | B-20 | HUD clock | "Day 1 · 0:50" after midnight at 931 s | Check whether the day turns at dawn by design; fix or document | S | later CM2-CLOCKDAY |
| AU-70 | P4 | B-21 | Studio UI probe | Misses 11 px and negative-width labels | Probe flags tiny/negative boxes | S | later CM2-UIPROBE |
| AU-71 | — | B-23 | `BreakAreaMode.trace`, `DecorPlaceMode.trace`, `DecorCratePanel:300` | `[DECOR]`/`[BREAK]` prints | No change: every print is inside `RunService:IsStudio()`, never live | — | closed |
| AU-72 | P2 | B-24 | `UiController` goal state | Goal card keeps the previous save's text after a switch (hidden today, visible with the permanent line) | Clear the goal state on a save switch (1c A1) | S | now (1c A1) |

**B-22 verdict (AU-53): no code path found that earns money for a save that is not loaded; most likely a stale list summary.** Earning (customers, staff, day cycle) runs only on a loaded company session; leaving the last member unloads it (`SaveSlotService:_leaveActive` → `_unloadShared`), and PRODUCT_SPEC "Day/night" says "no offline progress". The save list shows `entry.summary` from the profile, which `flushSummaries` writes at most every `SummaryWriteSeconds = 300` while a save runs and once more (final) when it is left. A list read shortly after playing "Playtest A" can show its older summary ($29,541) and later the final one ($35,193): the cash rose while the save was active, not after. Exception to rule out: a Duo/Trio/Quad save keeps running while another member plays it (PRODUCT_SPEC "Saves and multiplayer"), and Studio runner shadow users can play the test saves. Step 127 proves it (save not loaded, stored cash unchanged over 180 s); a FAIL is a P1 money bug and stops the merge.

**B-03 verdict (AU-54): no confirmed code cause.** Candidates: dialog panels set `Active = true` (`AdventPanel`, `DecorCratePanel`, `DecorShopPanel`, `EventShopPanel`, `CommunityPopup`, `Music`, `JoinPad`, `LotManager`, `TabLayout`, layout/decor/break-area bars), so one left `Visible` but faded or off its box would eat clicks with `gameProcessed = true`; `CelebrateUI.Pieces` and `FirstSaleBurst` are `Active = false` and do not. No `Modal = true` exists in `src/client`. Hook `clickblockers` (1g) lists what sits under a point; the owner checks with a real mouse (1g playtest 4). A blocker found becomes a P1 fix.
