# CM2-AUDITFIX1d — Kid words: HUD, world and stocking

Written by: `planner-high` (Opus 5.5, medium). Implemented by: the agent for the tier below. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
HUD, world and stocking texts use words a child knows: Stars, Lot, Crate, Build, delivery spot, Put back.

## Source of truth
`docs/audit/CM2-AUDIT1.md` AU-05, AU-10, AU-11, AU-12, AU-13, AU-14, AU-29, AU-30, AU-33, AU-35 (A-05, A-11, A-12, A-13, A-14, A-15, A-16, A-29, A-30, A-32, A-35, C-05, C-13). Planner rulings there: verb "Stock" stays; the decor action tile is "Crate" (action-tile test: at most 6 characters), the rail keeps "Decor". Runs after CM2-AUDITFIX1c.

## Implementer tier
Tier: S. Reason: Localization values only, plus updating test literals.

## Skill checks
- localization: player text only via keys; en and de both within the `Localization_Test` limits; every `%` specifier kept in order unless a row says otherwise.
- gui: the new labels fit their boxes (action tile at most 6 characters, phone pills); owner look-check below.

## Files
| File | Change |
|---|---|
| `src/shared/Localization.lua` | en and de values below |
| `src/shared/LocalizationWinter.lua` | Winter rule below |
| `tests/studio/Cases/*` | Only literals that assert an old text become the new text |

## Data and config
| Key | en | de |
|---|---|---|
| `layoutTile` | Build | Bauen |
| `layoutTitle` | Build mode | Baumodus |
| `layoutPick` | Tap something to move it | Tippe etwas zum Bewegen an |
| `layoutHintClick` | Click something to move it, then Done. | Klick etwas zum Bewegen, dann Fertig. |
| `layoutHintTap` | Tap something to move it, then Done. | Tippe etwas zum Bewegen, dann Fertig. |
| `decorateTile` | Crate | Kiste |
| `welcomeGiftToast` | Gift snowman: open Crate! | Geschenk-Schneemann: öffne die Kiste! |
| `starterBoostToast` | Double cash for 30 minutes! | Doppeltes Geld für 30 Minuten! |
| `reputation` | Stars | Sterne |
| `hudReputationTitle` | Stars | Sterne |
| `boardReputation` | Most stars | Meiste Sterne |
| `landRowReputation` | Stars: %d of %d | Sterne: %d von %d |
| `landErrorReputation` | Not enough stars. | Nicht genug Sterne. |
| `dailyClaimedReputation` | Daily reward: %d stars! | Tagesbelohnung: %d Sterne! |
| `adventGotReputation` | Door %d: %d stars! | Tür %d: %d Sterne! |
| `questRewardBoth` | Reward: $%s and %d stars | Belohnung: $%s und %d Sterne |
| `shopHeroContents` | $%s + %s stars | $%s + %s Sterne |
| `shopPerkPassReputationX2` | x2 stars | x2 Sterne |
| `noFreeBay` | Delivery spots full. Stock trees first. | Lieferplätze voll. Erst Bäume aufstellen. |
| `stockNoBay` | No free spot. Stock trees first. | Kein Platz frei. Erst Bäume aufstellen. |
| `bayFree` | Free spot | Freier Platz |
| `returnStockEmpty` | No trees left: order more | Keine Bäume mehr: nachbestellen |
| `notEnoughBays` | Room for %d tree kinds only. | Nur Platz für %d Baumarten. |
| `supplierStockingHint` | Trees wait at Deliveries. Stock them! | Bäume warten bei Lieferung. Aufstellen! |
| `hudSaveStatus` | %s · Lot %s | %s · Platz %s |
| `hudSharedSaveStatus` | Shared lot from %s · Lot %s | Geteilter Platz von %s · Platz %s |
| `hudSharedSaveStatusUnknown` | Shared lot · Lot %s | Geteilter Platz · Platz %s |
| `saveErrorPlotTaken` | Someone took this lot. Pick another. | Jemand hat diesen Platz. Wähl einen anderen. |
| `stockingRowOn` | Row: on | Reihe: an |
| `stockingRowOff` | Row: off | Reihe: aus |
| `stockingStoreOn` | Put back: on | Zurücklegen: an |
| `stockingStoreOff` | Put back: off | Zurücklegen: aus |
| `stockingStoreAction` | Put back | Zurücklegen |
| `hudYourLot` | Lot | Platz |
| `notEnoughTrees` | Not enough free trees to sell | Nicht genug freie Bäume zum Verkaufen |
| `treeReserved` | PICKED | GEWÄHLT |

**Winter rule:** every key above that has an override in `LocalizationWinter.en` gets the new en text with "trees" → "items" and "tree" → "item" (today: `noFreeBay`, `stockNoBay`, `returnStockEmpty`, `supplierStockingHint`, `stockingStoreAction`, `notEnoughTrees`). `LocalizationWinter.de` overrides of these keys get the new de text with "Bäume" → "Waren" and "Baum" → "Ware".

## Steps
1. Change the values above; keep each key's comment and add `-- CM2-AUDITFIX1d`.
2. Apply the Winter rule.
3. Run `lune run tools/check.luau`; where a test fails only because it asserts an old literal of a key above, change that literal to the new text. Any other failure (a word limit, a character limit, a specifier or a structural rule): stop and report.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `Localization_Test.lua` | (existing) limits, action tile ≤ 6 characters, en/de parity | Green |
| `LocalizationWinter_Test.lua` | (existing) | Green |

## Playtest (Studio, via playtester)
No runner step (text only); the combined run's smoke covers it. Owner look-checks on "CM2 Phone 666x374": the action tiles read "Build" and "Crate" without clipping; the lot pill shows "Lot" with its state; the ★ pill shows "Stars".

## Acceptance
- Checks: `lune run tools/check.luau` green, test count unchanged.
- No en text in `Localization.lua` still says "Reputation" outside `shopName*`/`shopDesc*` keys, "bay" in the keys above, or "Plot".

## Out of scope
`shopDesc*` texts (AU-22, owner), Lot Manager words (1e), shop/save words (1f).

## Amendment 1 (base chat 2026-12-07, binding)
- `layoutTile`/`layoutTitle` become "Build"/"Build mode" (de "Bauen"/"Baumodus"), not "Move": layout mode already has a Move button (`layoutMove`). "Build" is unused in `Localization.lua`, `LocalizationWinter.lua` and client UI text (planner grep 2026-12-07). The table above is already updated.
- Reason for the DECISION_LOG: OBSERVED names changed deliberately for kid understanding (base chat).

## Amendment 2 (planner-high 2026-12-07: Winter test)
New Winter override (option a; `LocalizationWinter.en` / `.de`): `notEnoughBays` en "Room for %d item kinds only.", de "Nur Platz für %d Warenarten.". Allowed test literal updates (this plan's keys only): Localization_Test "supplier size line" (ft → feet), PricingView_Test (2 cases), LotStatsView_Test (3 cases), Localization_Test "rebirth keys", and the `starterBoostToast` comment in `tests/studio/Playtest/Steps/StarterBoost.lua`.
