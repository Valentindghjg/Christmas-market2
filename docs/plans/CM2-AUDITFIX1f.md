# CM2-AUDITFIX1f — Kid words: shop, saves and other

Written by: `planner-high` (Opus 5.5, medium). Implemented by: the agent for the tier below. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Shop value lines, the storm banner, the restart question, receipt waits, the VIP note and the save screens use plain words.

## Source of truth
`docs/audit/CM2-AUDIT1.md` AU-23, AU-24, AU-25, AU-26, AU-27, AU-28, AU-32 (A-22, A-24, A-25, A-26, A-27, A-28, A-34). `shopName*` are not touched; four `shopDesc*` texts change in Amendment 1 (AU-22). Runs after CM2-AUDITFIX1e.

## Implementer tier
Tier: S. Reason: Localization values only.

## Skill checks
- localization: en and de within the `Localization_Test` limits; specifiers kept in order (`shopValueTree` drops its `%d`, en and de alike; the caller's extra argument is ignored); offer texts keep the no-urgency rule.

## Files
| File | Change |
|---|---|
| `src/shared/Localization.lua` | en and de values below |
| `tests/studio/Cases/*` | Only literals that assert an old text |

## Data and config
| Key | en | de |
|---|---|---|
| `shopHeroValue` | %dx more cash than the %s | %dx mehr Geld als das %s |
| `shopValueTree` | Sells for about $%s | Bringt etwa $%s |
| `shopValueMinutes` | About %d minutes of sales | Etwa %d Minuten Verkauf |
| `shopValueHours` | About %d hours of sales | Etwa %d Stunden Verkauf |
| `shopPerkPassCashX2` | Double cash from every sale | Doppeltes Geld bei jedem Verkauf |
| `stormActive` | Snowstorm! %dx cash · %s | Schneesturm! %dx Geld · %s |
| `rebirthAsk` | Lot, cash and upgrades reset. Money x%s forever. | Platz, Geld und Ausbau weg. Geld x%s für immer. |
| `shopReceiptWaitBoost` | Cash Rush full! Rest comes next visit. | Cash Rush voll! Rest kommt beim nächsten Besuch. |
| `shopReceiptWaitVip` | VIP line full! Guest comes next visit. | VIP-Reihe voll! Gast kommt beim nächsten Besuch. |
| `shopDecorFullPending` | Crate full! Item comes next visit. | Kiste voll! Kommt beim nächsten Besuch. |
| `vipPaidStays` | This guest paid. Shops first! | Gast bezahlt. Kauft zuerst! |
| `savePanelTabDuo` / `Trio` / `Quad` | 2 players / 3 players / 4 players | 2 Spieler / 3 Spieler / 4 Spieler |
| `saveSizeDuo` / `Trio` / `Quad` | 2 players / 3 players / 4 players | 2 Spieler / 3 Spieler / 4 Spieler |
| `saveRowCoopOwner` | Team of %d. You own it. | Team aus %d. Gehört dir. |
| `saveRowCoopMember` | Team of %d. Shared. | Team aus %d. Geteilt. |
| `joinCodePlaceholder` | Invite code (5 numbers) | Einladungscode (5 Ziffern) |
| `saveErrorElsewhere` | Played in another world. Tap Join. | Woanders gespielt. Tippe auf Beitreten. |
| `saveErrorTeleportUnavailable` | Can't switch worlds here. | Welt wechseln geht hier nicht. |
| `saveErrorListingGone` | That player stopped looking. | Der Spieler sucht nicht mehr. |
| `saveErrorOwnListing` | That's your own team. | Das ist dein eigenes Team. |
| `finderOwnListing` | Your team is shown. | Dein Team wird gezeigt. |
| `teleportJoining` | Going to your save… | Gehe zu deinem Spielstand… |

## Steps
1. Change the values above (comment `-- CM2-AUDITFIX1f`).
2. Run `lune run tools/check.luau`; update only literals that assert an old text of these keys (for example the shop value tests); any other failure: stop and report.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `Localization_Test.lua` | (existing) limits, offer no-urgency, co-op and finder keys | Green |
| `ShopValue`/`Shop*` tests | (existing) | Green with the new literals |

## Playtest (Studio, via playtester)
No runner step; smoke in the combined run. Owner look-check on "CM2 Phone 666x374": the save panel tabs "2 players" … "4 players" fit; a shop card value line fits.

## Acceptance
- Checks green, test count unchanged.
- None of the keys above still says ≈, ×, rejoin, Co-op, Duo, Trio, Quad, server, listing or teleport.

## Out of scope
The Creator Hub edit itself (owner, PC-63), `orderUnavailable` (stays).

## Amendment 1 (base chat 2026-12-07, binding: AU-22)
Shorter shop descriptions apply in game at once; the owner pastes the same texts into the Creator Hub when he publishes (PC-63 in `docs/CLAUDE_BACKLOG.md`). en and de get the same English text (as today; `shopDesc*` is exempt from the word limits).

| Key | Product | New text (en and de) |
|---|---|---|
| `shopDescStarterPack` | Tree Lot Starter Kit | $20,000 and 750 stars for this save. One per player. |
| `shopDescPassReputationX2` | Shining Star | Every customer review gives double stars. |
| `shopDescBoostCashX2` | Cash Rush | Double cash from tree sales for 30 minutes. |
| `shopDescPassVip` | Evergreen VIP | Customers pay up to 15% more and are happier. Plus a VIP chat tag. |

Step: change the values (comment `-- CM2-AUDITFIX1f A1, Creator Hub PC-63`); update only test literals of these keys. Acceptance: the four texts equal the PC-63 table word for word.

## Amendment 2 (planner-high 2026-12-07: de word limit)
de `rebirthAsk` = "Platz, Geld, Ausbau weg. Geld x%s für immer." (8 words). Test literal updates allowed as listed in CM2-AUDITFIX1d Amendment 2.
