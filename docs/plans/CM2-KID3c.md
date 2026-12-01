# CM2-KID3c — Save, team, finder and teleport texts

Written by: `planner` (Opus 5.5, medium), 2026-12-01, after the reviewer finding on the uncommitted diff. Implemented by: `implementer`. Playtested by: `playtester` (batched). Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The save, team, friend-finder and teleport texts read at a glance, and the finder start hint still says what the button really does.

## Source of truth
- Backlog entry CM2-KID3c (acceptance a-c); split from CM2-KID3 (`docs/plans/CM2-KID3.md`, word-limit check and classes).
- Server behaviour of the finder start button: `SaveSlotService:_finderStart` in `src/server/Services/SaveSlotCrossServer.lua` (about line 260): it lists the player's active save only if `_listableActive` holds (owned, healthy, **co-op**, free seat); otherwise it creates a new co-op save (`SAVES.FinderDefaultSize` = "Duo" or the chosen size), plays it (switches the player into it) and lists it.

## Implementer tier
Tier: S. Reason: client strings and their word-limit test only; no server, save, money or remote change.

## Skill checks
- roblox-localization: player text only through keys in `src/shared/Localization.lua`; en and de change together; no text in client scripts.
- roblox-gui: the finder footer label `StartHint` (`TeammateFinder.client.lua` line 120, size 13) must not overflow at phone 666x374; shorter text only.
- collaboration-mode: Rojo is the source of truth; no Studio-only edits.

## Already implemented (uncommitted working tree, reviewer accepted)
| File | State |
|---|---|
| `src/shared/Localization.lua` | save, team, finder and teleport texts shortened in en and de |
| `tests/studio/Cases/Localization_Test.lua` | `save`, `team`, `finder`, `teleport` removed from `DEFERRED`; their keys sorted into `HINT_KEYS` (6 words) and `LABEL_KEYS` (3 words) |
| `tests/studio/Cases/PricingView_Test.lua` | line 49 expects "Too many requests. Please wait." |

`lune run tools/check.luau` PASS 965/965 on that state. The reviewer accepted everything except `finderStartHint`. Planner judgement: agreed. The other finder texts (`finderOwnListing` "Your save is listed.", `finderHint`, `finderStart`) still match the server, and losing "Players on this server can join it." is acceptable because `finderHint` already says players join.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/Localization.lua` | Change | `finderStartHint` en and de (step 1) |

No test file changes: `finderStartHint` stays in `HINT_KEYS` (6 words) and in the 6-word hint list of the older test (line 297), and no test asserts its exact text.

## Steps
1. In `Localization.Strings.en` set
   `finderStartHint = "Lists your team or starts one.",`
   and in `Localization.Strings.de` set
   `finderStartHint = "Listet dein Team oder startet eins.",`
   Both are 6 words by `words()`. Reasons:
   - "team" carries "co-op": the HUD button `teamButton` ("My team" / "Mein Team") opens the co-op save, and a solo save has no team (`teamNoCode`). So "Lists your team" is true only for a co-op save, which matches `_listableActive`.
   - "or starts one" covers the other path: a new co-op save, played right away.
   - "Lists" / "Listet" matches the follow-up text `finderOwnListing` ("Your save is listed.").
   - Rejected: the reviewer's "Lists your save, or starts a new one." (8 words) and "Zeigt deinen Spielstand oder startet einen neuen." (7 words). Both are over the 6-word hint class, and "your save" wrongly suggests a solo save would be listed. Moving the key to the 8-word class is not needed.
2. Do not change anything else in the diff.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `Localization_Test.lua` | "keeps panel texts within the kid-simple limits (CM2-KID3)" (existing) | the new `finderStartHint` is ≤ 6 words in en and de |
| `Localization_Test.lua` | existing finder key test (line 257) | the key exists in en and de |

Expected count is unchanged: 965/965.

## Playtest (Studio, via playtester; batched per `cm2-task` step 3)
1. Open the save picker, the team panel (co-op save), the teammate finder and a teleport join at desktop and phone 666x374 → no text clipped or overflowing; `probe ""` reports 0 problems.
2. In the finder footer, read the `StartHint` label → "Lists your team or starts one." fits on its line.

## Acceptance
- `lune run tools/check.luau` PASS (stylua, selene, headless 965/965, rojo build).
- Backlog (a) and (b) are met by the working-tree diff plus step 1; (c) goes into the queue "Studio-Test ausstehend".
- Save, lock, finder and teleport behaviour unchanged (no server file touched).

## Out of scope
- `plotPicker` and `lotTap` texts (CM2-SPAWN), and the Lot Manager texts (CM2-UIREF-LM).
- Any change to `_finderStart` behaviour or the finder size picker.
