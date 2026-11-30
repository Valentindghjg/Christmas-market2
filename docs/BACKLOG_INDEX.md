# Backlog index (CM2-BLIDX)
One row per open task in `docs/CLAUDE_BACKLOG.md`, in pick order; full entry: `grep -n "<ID>" docs/CLAUDE_BACKLOG.md`. Index rule: backlog "How to work".
Status: `ready` deps done · `wip` work in the tree · `parallel` another session · `deps` waits for Depends · `pc` waits for the PC entry · `readings` ticked by the task in Depends · `owner` needs owner OK · `later` after launch, after Gate C.
Updated: 2026-11-30 (planner, owner decision "kid-simple UI": launch item 0f CM2-KID1..3 after the ONB1 commit, ahead of ONB2+); reviewer: CM2-ONB1 and CM2-KID1 done, KID2 ready. Reviewer 2026-11-30: CM2-KID2 committed (open for (g) readings), OFFERPOP and KID3 ready, KID2a filed.

| # | ID | Tier | Status | Depends | PC | Title |
|---|---|---|---|---|---|---|
| 1 | CM2-KID2 | M | readings | KID1 | — | 0f HUD, rail (Shop, Quests, events), status sign; Lot Manager and settings at the HQ computer (Amendment 2); committed, ticked when the queued (g) Studio checks pass (batch) |
| 2 | CM2-OFFERPOP | M | ready | KID2 | — | Rotating Robux offer popup every 5 min for 20 s, garland style (owner 2026-11-30; PROVISIONAL kid-safe defaults) |
| 3 | CM2-KID3 | M | ready | KID2 | — | 0f Panels and text diet |
| 4 | CM2-KID2a | S | deps | KID3 | — | Save picker title fits its plaque |
| 5 | CM2-ONB2 | M | deps | KID3 | — | Aerial camera from join, spawn at the own lot |
| 6 | CM2-ONB3 | L | deps | ONB2 | — | Hands-on first session |
| 7 | CM2-ONB3B | M | deps | ONB3 | — | Ground trail and big first sale |
| 8 | CM2-ONB6 | L | deps | ONB3B | — | Welcome gift for ad joiners |
| 9 | CM2-RC8 | S | deps | 0f and 0e tasks done by 2026-12-03 | — | Release candidate before the ad |
| 10 | CM2-ONB4 | L | deps | RC8 | — | Next goal in the HUD and an early unlock |
| 11 | CM2-ONB5 | M | deps | ONB4 | — | Return hooks |
| 12 | CM2-ONB7 | M | deps | ONB5 | — | Other players visible |
| 13 | CM2-49T | S | pc | PC-12 | PC-12 | Record the owner's phone time for line 14 |
| 14 | CM2-49 | M | readings | 49T | PC-12 | 14 Short guided tutorial |
| 15 | CM2-SUPP | S | pc | PC-14, 18a2, 18a3 | PC-14 | 18a4 Phone and locale readings of the CM2-SUPC batch |
| 16 | CM2-SUP | L | readings | SUPP | PC-14 | 18a Supplier order panel |
| 17 | CM2-SUPC | S | readings | SUPP | PC-14 | 18a1 Queued client readings |
| 18 | CM2-A1 | L | readings | SUPP | PC-14 | 19 Advent calendar |
| 19 | CM2-45 | L | readings | SUPP | PC-14 | 20 Event framework and 1st Advent event |
| 20 | CM2-43 | S | readings | SUPP | PC-14 | 22 English-only strings and accessibility |
| 21 | CM2-UI3H | M | pc | PC-15, 22a3c | PC-15 | 22a3d Phone HUD at most 20 % of the screen |
| 22 | CM2-UI3 | M | readings | UI3H | PC-15 | 22a3 Compact phone layouts |
| 23 | CM2-UIP | S | pc | PC-14, UI3H | PC-14 | 22a4 Phone and tablet readings of CM2-UI |
| 24 | CM2-UI | M | readings | UIP | PC-14 | 22a Final UI redesign |
| 25 | CM2-VIBE4 | plans | readings | UIP | PC-14 | Full UI redesign (merged; Studio and phone readings) |
| 26 | CM2-G18 | L | ready | CM2-40 | — | 21 Audio: HQ radio, effects, volume |
| 27 | CM2-13D | MODEL | ready | CM2-13, 13W | — | Desk setup for the HQ computer in every tier |
| 28 | CM2-44 | MODEL | ready | 12W, 13W, 14W | — | Art pass and removal of all Codex/CC0 models |
| 29 | CM2-ARTREF | MODEL | pc | PC-1 | PC-1 | Look check of the art against the reference screenshots |
| 30 | CM2-35 | M | ready | CM2-N2 | — | 26 Analytics and appeal |
| 31 | CM2-32/33 | L | deps | CM2-35 | — | 27 Decor catalog, layout mode and stock zones |
| 32 | CM2-G9c | L | ready | G9a, G9b | — | 27a Lot Manager at the HQ computer |
| 33 | CM2-G9d | L | ready | G9a, G9b | — | 27b HQ unlock content (+ MODEL) |
| 34 | CM2-45b | M | deps | CM2-45 | — | 28 2nd Advent event content |
| 35 | CM2-28 | M | deps | CM2-35 | — | 29 Balance pass and anti-exploit economy tests |
| 36 | CM2-45c | M | deps | 45b | — | 30 3rd and 4th Advent event content |
| 37 | CM2-50 | S | deps | all before | — | 31 Final integration and regression |
| 38 | CM2-SPLIT-a | M | later | CM2-50a | — | 25a Split Localization and WorldService |
| 39 | CM2-SPLIT-b | M | later | SPLIT-a | — | 25b Split main.server, CustomerNpcService, StudioTestService |
| 40 | CM2-SPLIT-c | L | later | SPLIT-b | — | 25c Split CompanyStateService, BusinessState, tests |
| 41 | CM2-SPLIT-d | M | later | SPLIT-c | — | 25d Split the other Luau files over 800 lines |
| 42 | CM2-SLIM11 | L | later | launch | — | Protocol actions no code sends |
| 43 | CM2-UI-TPL | M | later | SPLIT-c | — | 22b Swarve UI pack add-on (template repo only) |
| 44 | CM2-R4 | S | later | Roblox definitions in CI | — | 32 Strict Luau types for `src/shared` |
| 45 | CM2-GAMEPAD | M | later | — | — | 33 Gamepad support |
| 46 | CM2-LANG | M | later | — | — | 34 In-game language switch |
| 47 | CM2-XSERVER | L | later | — | — | 35 Cross-server teammate matchmaking |
| 48 | CM2-G17 | S | owner | owner OK (paid) | — | 36 Season pass design |
| 49 | CM2-ROLLS | L | owner | owner decision | — | 37 Paid random rolls |
| 50 | CM2-47D1 | L | later | CM2-50 | — | 37a Confirm gamepass ownership before granting |
| 51 | CM2-LOC13 | S | later | launch, B5.5 | — | 37b Remaining auto-translation languages |
| 52 | CM2-TRAFFIC | L | owner | owner OK to schedule | — | 37c Customer cars on the village road |
| 53 | CM2-NPCSNAP | L | later | CM2-RC4 | — | 37d Customer snaps at the queue corner |
| 54 | CM2-V2-SPT | L | later | CM2-SUP, G9d | — | 38 Robux special trees orderable |
| 55 | CM2-V2-PDC | L | later | CM2-32/33 | — | 39 Premium decor works (+ MODEL) |
| 56 | CM2-V2-MOVE | M | later | CM2-G14 | — | 40 Move a display tree |
| 57 | CM2-V2-GIFT | L | owner | CM2-46, gift products | — | 44 Gift button in the shop |
| 58 | CM2-V2-QSKIP | M | later | CM2-G11 | — | 45 Skip a quest for 5 Robux |
| 59 | CM2-KID2b | L | later | KID2 | — | Server gate: supplier actions only at the lot computer (not in the launch order) |

Cut lines: RC8 takes what is done by Thu 2026-12-03 (aim: ONB1, KID1, KID2, KID3, ONB2, ONB3, ONB3B, ONB6); 1st Advent cut (applied): 49T, SUPP, UI3H, UIP as post-launch updates.
Studio-Test ausstehend: CM2-VIBE1, CM2-RC4 residual, CM2-UICLIP, CM2-SUP, CM2-TUTHOOK, CM2-A1, CM2-45, CM2-GATEW, CM2-14W, CM2-VIBE5, CM2-43, CM2-UI1, CM2-UI3M, CM2-UI3D, CM2-RAILSKIN, CM2-UIPOLISH, CM2-KID2.
Recurring: CM2-SLIM before the first row when its due rule fires (backlog "Recurring task").
