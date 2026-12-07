# CM2-AUDITFIX1e — Kid words: Lot Manager

Written by `planner-high`; implementer per tier; `reviewer` commits (skill `cm2-task`).
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Lot Manager tabs Upgrades, Helpers and Stats; plain pricing, stats, supplier, lock and upgrade texts.

## Source of truth
`docs/audit/CM2-AUDIT1.md` AU-15, AU-16, AU-17, AU-18, AU-20, AU-21 (A-17, A-18, A-19, A-20 tab part, A-21, A-31, C-14); base-chat ruling "Land" → "Upgrades". The staff role name "Lot Manager" stays (OBSERVED, AU-19 owner). Runs after CM2-AUDITFIX1d.

## Implementer tier
Tier: S. Reason: Localization values plus two argument lists in `PricingView`.

## Skill checks
- localization: en and de within the `Localization_Test` limits (`lmStats*` = label, at most 3 words); specifiers kept in order except the three `PricingView` rows.

## Files
| File | Change |
|---|---|
| `src/shared/Localization.lua` | en and de values below |
| `src/shared/LocalizationWinter.lua` | Winter rule (as in CM2-AUDITFIX1d) |
| `src/shared/PricingView.lua` | Arguments of `pricingRule`, `pricingMargin`, `pricingSizes` |
| `tests/studio/Cases/*` | Only literals that assert an old text or the old arguments |

## Data and config
| Key | en | de |
|---|---|---|
| `land` | Upgrades | Ausbau |
| `employees` | Helpers | Helfer |
| `analytics` | Stats | Zahlen |
| `landUnlockEmployeeCapacity` | Room for %d helpers | Platz für %d Helfer |
| `staffLockedHq2` | Needs HQ level 2. | Braucht HQ-Stufe 2. |
| `staffLocked` | Needs HQ level 4. | Braucht HQ-Stufe 4. |
| `landWorkshopLocked` | Needs HQ level 4 and a Manager. | Braucht HQ-Stufe 4 und einen Manager. |
| `hudGoalHqLevel` | Make your HQ bigger | Mach dein HQ größer |
| `pricingRule` | Set the medium price. Others follow. | Stell den mittleren Preis ein. Der Rest folgt. |
| `pricingAutoHint` | Auto picks a fair price. | Auto wählt einen fairen Preis. |
| `pricingWholesaleTypical` | Costs you $%d. Usual price $%d. | Kostet dich $%d. Üblicher Preis $%d. |
| `pricingMargin` | You earn $%d per medium tree. | Du verdienst $%d pro mittlerem Baum. |
| `pricingSizes` | Small $%d, medium $%d, large $%d | Klein $%d, mittel $%d, groß $%d |
| `pricingErrorInvalid` | Price too high or too low. | Preis zu hoch oder zu niedrig. |
| `pricingSentimentBargain` | Cheap! Shoppers grab these trees fast. | Billig! Kunden schnappen sich die Bäume schnell. |
| `lmStatsRevenue` | Money earned | Verdientes Geld |
| `lmStatsDaily` | Money per day | Geld pro Tag |
| `lmStatsSpent` | Spent on trees | Für Bäume ausgegeben |
| `lmStatsAvgPrice` | Price today | Preis heute |
| `lmStatsPerDay` | Sold per day | Verkauft pro Tag |
| `lmStatsWalkedOut` | Left unhappy | Unzufrieden gegangen |
| `lmAppealTitle` | Lot look | Platz-Look |
| `lmAppealHint` | Full lot, many kinds: +%d%% price | Voller Platz, viele Sorten: +%d%% Preis |
| `lmDecorSightseers` | Visitors today | Besucher heute |
| `cartInfo` | Spots %d/%d · Room %d/%d · Here in %d:%02d | Plätze %d/%d · Raum %d/%d · Da in %d:%02d |
| `recentOrderPreparing` | %d trees · $%d · Packing · %d:%02d | %d Bäume · $%d · Wird gepackt · %d:%02d |
| `recentOrderInTransit` | %d trees · $%d · On the way | %d Bäume · $%d · Unterwegs |
| `supplierRefresh` | New trees in %d:%02d | Neue Bäume in %d:%02d |
| `supplierOutOfStock` | Sold out. New trees soon. | Ausverkauft. Bald neue Bäume. |
| `supplierSizeLine` | %s · %d–%d feet | %s · %d–%d Fuß |
| `sellBackHint` | You get %d%% back. Picked trees stay. | Du bekommst %d%% zurück. Gewählte Bäume bleiben. |
| `landLotTitle` | Bigger lot | Größerer Platz |
| `landNextLot` | Next: size %d · %s for %s | Nächste: Größe %d · %s für %s |
| `landRowLotExpansion` | Lot size: %d of %d | Platzgröße: %d von %d |
| `landParkingStatus` | Parking level %d of %d · %d spots | Parkstufe %d von %d · %d Plätze |
| `landParkingStatusOne` | Parking level %d of %d · 1 spot | Parkstufe %d von %d · 1 Platz |
| `landNextParking` | Next: level %d with %d spots for %s | Nächste: Stufe %d mit %d Plätzen für %s |
| `landRowParkingTier` | Parking level: %d of %d | Parkstufe: %d von %d |
| `landUnlockDisplaySpace` | %d studs more tree room behind HQ | %d Studs mehr Baumplatz hinter dem HQ |
| `landUnlockDeliveryStorage` | +%d trees in storage | +%d Bäume im Lager |
| `landRowUnknown` | Needs %s | Braucht %s |
| `landNotReady` | Not ready yet | Noch nicht bereit |
| `landErrorRequirements` | Not ready yet. Check what is missing. | Noch nicht bereit. Schau, was fehlt. |
| `landLotStatus` | %s (%d/%d) · holds %d trees | %s (%d/%d) · fasst %d Bäume |

**Winter rule:** as in CM2-AUDITFIX1d (today's overrides among these keys: `pricingMargin`, `pricingRule`, `pricingSentimentBargain`, `recentOrderPreparing`, `recentOrderInTransit`, `sellBackHint`, `supplierOutOfStock`).

## Steps
1. Change the values above (comment `-- CM2-AUDITFIX1e`); apply the Winter rule.
2. `PricingView.lua`: `pricingRule` is formatted with no arguments; `pricingMargin` with `entry.marginMedium` only; `pricingSizes` with `small.price, medium.price, large.price`. 
3. Run the checks; update only literals asserting an old text or old `PricingView` output; any other failure: stop and report.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `Localization_Test.lua`, `LocalizationWinter_Test.lua` | (existing) incl. the supplier size line | Green |
| `PricingView_Test.lua` | sizes line | "Small $X, medium $Y, large $Z" from the three prices |

## Playtest (Studio, via playtester)
No runner step (smoke in the combined run). Owner look-check on "CM2 Phone 666x374": tabs and Pricing lines fit.

## Acceptance
- Checks green, test count unchanged.
- None of the keys above still says wholesale, margin, profit, revenue, ETA, In Transit, tier, expansion or requirement.

## Out of scope
The `land` icon. (Role rename and workshop card: Amendment 1.)

## Amendment 1 (base chat 2026-12-07, binding: AU-19, AU-31)
Tier stays S (texts plus a visibility filter, no server change).

**AU-19 staff role "Manager"** (the window keeps the owner's name "Lot Manager"; `lotManager*` and `tutorialOrder` keys unchanged):

| Key | en | de |
|---|---|---|
| `staffLotManager` | Manager | Manager |
| `landRowLotManager` | A hired Manager | Ein eingestellter Manager |
| `landUnlockLotManager` | You can hire the Manager | Du kannst den Manager einstellen |
| `landUnlockElfWorkshopSoon` | Elf Workshop with a Manager (soon) | Elfenwerkstatt mit Manager (kommt bald) |

`landWorkshopLocked` in the table above already says "a Manager". `staffLotManagerRole` and its Winter override do not name the role and stay. No Winter override names the role (checked). Key names, the role id `LotManager` and card `Staff_LotManager` stay.

**AU-31 hide the Elf Workshop while it does not exist:**
1. `src/shared/LandView.lua`: `LandView.ShowWorkshop = false` (comment: base chat 2026-12-07, until CM2-WORKSHOP ships) and `LandView.hiddenUnlock(unlock: any): boolean` = `not LandView.ShowWorkshop and tostring(unlock.id) == "ElfWorkshop"`.
2. `src/client/LotManagerTabs/LandTab.lua`: where unlock lines are built with `LandView.unlockLine`, skip unlocks with `LandView.hiddenUnlock(unlock)`; the workshop branch (`data.workshop`) runs only when `LandView.ShowWorkshop` is true, else `workshop.parts.frame.Visible = false` and no summary line.
3. `tests/studio/Cases/LandView_Test.lua`: `hiddenUnlock` true for `{ id = "ElfWorkshop" }`, false for other ids; flipping `ShowWorkshop` to true (restore after) makes it false.
4. Playtest: owner look-check (phone 666x374): the Upgrades tab at HQ 4 shows no workshop card and no "Elf Workshop" line. Combined-run step 124 still finds `Land_HQ`.

## Amendment 2 (planner-high 2026-12-07: Winter test)
New Winter overrides (option a; en / de):

| Key | Winter en | Winter de |
|---|---|---|
| `lmStatsSpent` | Spent on items | Für Waren ausgegeben |
| `supplierRefresh` | New items in %d:%02d | Neue Waren in %d:%02d |
| `landUnlockDisplaySpace` | %d studs more item room behind HQ | %d Studs mehr Warenplatz hinter dem HQ |
| `landUnlockDeliveryStorage` | +%d items in storage | +%d Waren im Lager |
| `landLotStatus` | %s (%d/%d) · holds %d items | %s (%d/%d) · fasst %d Waren |

Test literal updates allowed as listed in CM2-AUDITFIX1d Amendment 2.
