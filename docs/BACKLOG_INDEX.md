# Backlog index (CM2-BLIDX)
One row per open task in `docs/CLAUDE_BACKLOG.md`, in pick order; full entry: `grep -n "<ID>" docs/CLAUDE_BACKLOG.md`. Index rule: backlog "How to work".
Status: `ready` deps done · `wip` work in the tree · `parallel` another session · `deps` waits for Depends · `pc` waits for the PC entry · `readings` ticked by the task in Depends · `owner` needs owner OK · `later` after launch, after Gate C.
Updated: 2026-12-02 (planner-high: CM2-35 split, row 41 replaced by CM2-35a (L, ready, plan), 35b (M, deps 35a, LMTABS) and 35c (L, deps 35a, 35b, DECO3), CM2-32/33 depends 35c, CM2-28 depends 35a and 35c, rows renumbered 1..72, queue line unchanged; earlier: reviewer: CM2-UISCAN ticked, row removed, rows renumbered 1..70, queue line unchanged; earlier: planner (hasseln): PC-24 filed, row 37 PC → PC-24, rows 37a CM2-UISCAN (ready) and 37b CM2-G18S (pc, PC-24) added; earlier: reviewer: CM2-G18 code committed, not ticked, row 37 annotated, queue line extended; earlier: planner (hasseln blocker): PC-23 filed, row 1 CM2-ONB3 status `pc` PC-23 (only (d) Studio full run open); earlier reviewer: CM2-ONB3 code committed, not ticked, row 1 annotated, queue line extended, CM2-NET1 now schema 26; earlier reviewer: CM2-BROWSE ticked, row removed, rows renumbered, no queue change; earlier: CM2-SLIM run 12: no row change; reviewer: CM2-PRICEFIT ticked, row removed, rows renumbered 1..70, queue line extended; earlier: reviewer: CM2-UIREF-ICONS3 ticked, row replaced by the filed CM2-PRICEFIT (row 1), queue line extended; earlier: reviewer: CM2-UIREF-ICONS2 ticked, row removed, rows renumbered 1..71, queue line extended; earlier: reviewer: CM2-UIREF-ICONSb ticked, row removed, rows renumbered 1..72, queue line extended; earlier: reviewer: CM2-UIREF-ICONS ticked, row replaced by ICONSb, ICONS2, ICONS3 (rows 1..3), rows renumbered 1..73, queue line extended; earlier: reviewer: CM2-SAVESTAT ticked, row removed, rows renumbered 1..71, queue line extended; earlier: reviewer: CM2-UIREF-HUD ticked, row removed, rows renumbered 1..72, UIREF-ICONS ready, queue line extended; earlier: reviewer: CM2-UIOPEN ticked, row removed, rows renumbered 1..73, queue line unchanged (LMb and LMc stay for the desktop-layout readings); earlier: reviewer: CM2-UIREF-LMc ticked, row removed, rows renumbered 1..74, queue line extended; earlier: reviewer: CM2-KAWN ticked, row removed, rows renumbered 1..75; earlier: reviewer: CM2-UIREF-LMb ticked, row removed, rows CM2-UIOPEN (S, ready, Studio hook to open the Lot Manager) and CM2-UIREF-LMc (S, ready, remaining Supplier text keys) added after CM2-KAWN, UIREF-HUD ready, rows renumbered 1..76, queue line extended; earlier: reviewer: CM2-HQART1 ticked, row removed, rows renumbered 1..75, queue line extended, all four HQ models done, only CM2-HQFX (after RC9) remains of 0i; earlier: reviewer: CM2-HQART2 ticked, row removed, rows renumbered 1..76, CM2-HQART1 ready, queue line extended; earlier: reviewer: CM2-HQART3 ticked, row removed, CM2-HQART2 ready, row CM2-KAWN (S, ready) added, rows 1..77, queue line extended; earlier: reviewer: CM2-HQART4 ticked, row removed, rows renumbered 1..77, CM2-HQART3 ready, queue line extended; earlier: reviewer: CM2-UIREF-LM ticked, row removed, rows CM2-UIREF-LMb (ready) and CM2-LMTABS (after RC9) added, rows renumbered 1..78, UIREF-HUD depends UIREF-LMb, queue line extended; earlier: reviewer: CM2-PLAQUE ticked, row removed, rows renumbered 1..77, queue line extended; earlier: reviewer: CM2-HQART0 ticked, row removed, rows renumbered 1..78, CM2-HQART4 ready; earlier: reviewer: CM2-SPAWNc ticked, row removed, rows renumbered 1..79, queue line unchanged (CM2-SPAWNb stays for J7 phone only); earlier: planner: owner decision "HQ art upgrade": rows CM2-HQART0 (S, ready, code lane, tools only) after SPAWNc, CM2-HQART4/3/2/1 (MODEL, art lane, in that order) after it, CM2-HQFX (M) after RC9; CM2-RADIO2 merged into HQART1..4, row removed; rows renumbered; earlier: reviewer: CM2-SPAWNbF and CM2-SPAWNbT ticked, rows removed, rows renumbered 1..75, queue line unchanged (CM2-SPAWNb trimmed to the open-panel SavePanelUI probe and J7 phone); earlier: CM2-SPAWNbT run 1 FAILed, entry stays open; queue entries CM2-13D and CM2-VIBE5 trimmed (desktop steps passed), queue line unchanged; planner-high (SPAWNbT FAILs): row CM2-SPAWNbF (L, ready) first, plan `docs/archive/plans/CM2-SPAWNbF.md`; CM2-SPAWNbT waits for it (re-run), RC8 also gates on it; rows renumbered 1..77; planner (hasseln): PC-21 done, CM2-SPAWNbT ready, first; planner (hasseln blocker): PC-21 filed; rows CM2-SPAWNbT (S, pc PC-21) and CM2-SPAWNc (M, ready) first, both hard deps of CM2-RC8; rows renumbered 1..76; reviewer: CM2-SPAWNb ticked (code; Studio not run), row removed, rows renumbered 1..74, UIREF-LM, SAVESTAT and ONB3 ready, queue line extended; reviewer: CM2-SPAWNa step 81 passed, removed from "Studio-Test ausstehend" (the queue line below did not list it); reviewer: CM2-SPAWNa ticked, row removed, rows renumbered 1..75, CM2-SPAWNb ready (planner notes in its entry), CM2-SPAWNa queue line added, CM2-13D queue line extended; planner-high: CM2-SPAWN split, rows CM2-SPAWNa (L, ready) and CM2-SPAWNb (M, deps SPAWNa, KID3c), UIREF-LM and ONB3 now depend on SPAWNb; row CM2-SAVESTAT after UIREF-HUD (L, deps SPAWNb); rows renumbered 1..77; planner (Studio reading): row CM2-PLAQUE after CM2-SPAWN (window titles overflow their plaque, L, ready), CM2-KID2a row removed (merged into PLAQUE), rows renumbered 1..75; reviewer: CM2-KID3b ticked, row removed, rows renumbered 1..75, queue line extended; planner: CM2-44 tier MODEL → S (code lane, plan `docs/plans/CM2-44.md`), PC-20 filed (owner saves the place after P1); CM2-SPAWN ready (KID3 done); reviewer: CM2-KID3 ticked, row removed, rows renumbered 1..76, KID3b and KID3c ready, queue line extended; reviewer: CM2-13D ticked, row removed, rows renumbered 1..77, queue line extended; planner: CM2-KID3 scope cut, rows CM2-KID3b and KID3c after KID3; PC-18 done, UIREF-ICONS row extended (cut, clean and wire the owner images and v2 skins), tier M, PC column cleared; rows renumbered 1..78; earlier: reviewer: CM2-OFFERPOP ticked, row removed, rows renumbered 1..76; O6 phone reading queued; CM2-SLIM run 9: rows rebuilt, plain integers 1..77, DECO2a/b/c and DECO4a/b one row each; planner: PC-19 done, owner approved the UI v3 HTML mockup `docs/ui-mockup/` (DECISION_LOG "UI v3 HTML mockup approved"); SPAWN, UIREF-LM, UIREF-HUD drop PC-19 and wait for their deps; earlier 2026-11-30: planner, PC-19 Figma design approval blocked SPAWN, UIREF-LM, UIREF-HUD; planner, owner decision "kid-simple UI": launch item 0f CM2-KID1..3 after the ONB1 commit, ahead of ONB2+); reviewer: CM2-ONB1 and CM2-KID1 done, KID2 ready. Reviewer 2026-11-30: CM2-KID2 committed (open for (g) readings), OFFERPOP and KID3 ready, KID2a filed; CM2-KID2 ticked (queued (g) checks PASS). Planner 2026-11-30: owner decision "tree netting machine", launch item 0g rows CM2-NET1..4 and CM2-RC9 after RC8 (planner cut, ahead of ONB4). Planner 2026-11-30: owner decision "20 decorations" + hot chocolate machine, launch item 0h rows CM2-DECO1..4 and CM2-COCOA1 after RC9; CM2-BROWSE (owner addendum 2) after KID2a, picked right after KID3. Owner addendum 3: CM2-STORM after ONB6 (aims at RC8), CM2-PEDS after NET4 (into RC9). Planner 2026-11-30: owner decision "HQ radio", rows CM2-RADIO1/RADIO2 after DECO4b. Planner 2026-11-30: owner decisions "join flow" and "UI structure follows the reference": rows CM2-SPAWN, UIREF-LM, UIREF-HUD, UIREF-ICONS after KID3 (before KID2a and BROWSE); ONB2 row removed (merged into SPAWN).

| # | ID | Tier | Status | Depends | PC | Title |
|---|---|---|---|---|---|---|
| 1 | CM2-ONB3 | L | pc | SPAWNb, PC-23 | PC-23 | Hands-on first session (code done on `main` 796745a, only (d) Studio full run open) |
| 2 | CM2-ONB3B | M | deps | ONB3 | — | Ground trail and big first sale |
| 3 | CM2-ONB6 | L | deps | ONB3B | — | Welcome gift for ad joiners |
| 4 | CM2-STORM | L | deps | ONB6 (pick order) | — | Snowstorm every 10 min, sales pay 2x (owner addendum 3; aims at RC8, else first in RC9) |
| 5 | CM2-RC8 | S | deps | 0f and 0e tasks done by 2026-12-03 | — | Release candidate before the ad |
| 6 | CM2-NET1 | L | deps | RC8 | — | 0g Manual netting machine and the net-before-car flow |
| 7 | CM2-NET2 | MODEL | deps | NET1 | — | 0g Netting machine models |
| 8 | CM2-NET3 | L | deps | NET1 | — | 0g Netter employee |
| 9 | CM2-NET4 | L | deps | NET2, NET3 | — | 0g Electric netting machine at HQ 2 (expensive, sale bonus) |
| 10 | CM2-PEDS | M | deps | NET4 (pick order) | — | 0g Passers-by on the village sidewalks (owner addendum 3) |
| 11 | CM2-RC9 | S | deps | NET1, NET2 (NET3, NET4 if done by 2026-12-05) | — | Release with the netting machine before the 2nd Advent |
| 12 | CM2-LMTABS | M | deps | UIREF-LMb | — | Catalog and Analytics tiles in the Lot Manager (after RC9, not in RC8) |
| 13 | CM2-HQFX | M | deps | RC9 (pick order) | — | 0i Chimney smoke and warm interior light at the HQs (world wiring) |
| 14 | CM2-DECO1 | L | deps | RC9 | — | 0h Cash decor shop and purchase (9 new items) |
| 15 | CM2-DECO3 | L | deps | DECO1, NET1 | — | 0h Place decor from the crate (schema 26) |
| 16 | CM2-DECO2a/2b/2c | MODEL | deps | DECO3 | — | 0h Models for the 9 new decorations in three batches: Gift Pile, Snowy Bench, Firewood Stack; Ice-Skate Sign, Santa Mailbox, Lantern Row; String-Light Arch, Carousel Horse, Christmas Pyramid (each batch waits for the one before) |
| 17 | CM2-COCOA1 | L | deps | DECO3 | — | 0h Hot chocolate vending machine (schema 27) |
| 18 | CM2-DECO2d | MODEL | deps | COCOA1 | — | 0h Hot chocolate vending machine model |
| 19 | CM2-DECO4a/4b | MODEL | deps | DECO3 | — | 0h Models for the 11 existing decorations: 6 Advent (4a), then 5 Candlelight (4b) |
| 20 | CM2-RADIO1 | L | deps | DECO4b (pick order) | — | 0h HQ radio picks the music (4 tracks or Off, per player, saved) |
| 21 | CM2-ONB4 | L | deps | RC8 | — | Next goal in the HUD and an early unlock |
| 22 | CM2-ONB5 | M | deps | ONB4 | — | Return hooks |
| 23 | CM2-ONB7 | M | deps | ONB5 | — | Other players visible |
| 24 | CM2-49T | S | pc | PC-12 | PC-12 | Record the owner's phone time for line 14 |
| 25 | CM2-49 | M | readings | 49T | PC-12 | 14 Short guided tutorial |
| 26 | CM2-SUPP | S | pc | PC-14, 18a2, 18a3 | PC-14 | 18a4 Phone and locale readings of the CM2-SUPC batch |
| 27 | CM2-SUP | L | readings | SUPP | PC-14 | 18a Supplier order panel |
| 28 | CM2-SUPC | S | readings | SUPP | PC-14 | 18a1 Queued client readings |
| 29 | CM2-A1 | L | readings | SUPP | PC-14 | 19 Advent calendar |
| 30 | CM2-45 | L | readings | SUPP | PC-14 | 20 Event framework and 1st Advent event |
| 31 | CM2-43 | S | readings | SUPP | PC-14 | 22 English-only strings and accessibility |
| 32 | CM2-UI3H | M | pc | PC-15, 22a3c | PC-15 | 22a3d Phone HUD at most 20 % of the screen |
| 33 | CM2-UI3 | M | readings | UI3H | PC-15 | 22a3 Compact phone layouts |
| 34 | CM2-UIP | S | pc | PC-14, UI3H | PC-14 | 22a4 Phone and tablet readings of CM2-UI |
| 35 | CM2-UI | M | readings | UIP | PC-14 | 22a Final UI redesign |
| 36 | CM2-VIBE4 | plans | readings | UIP | PC-14 | Full UI redesign (merged; Studio and phone readings) |
| 37 | CM2-G18 | L | pc | CM2-40 | PC-24 | 21 Audio: effects, volume (radio moved to RADIO1); code done on `main` 2a540a8, SoundIds empty, ticked by G18S |
| 38 | CM2-G18S | S | pc | PC-24, G18 code | PC-24 | 21b Effect sound IDs from the owner's pick, G18 Studio steps |
| 39 | CM2-44 | S | ready | 12W, 13W, 14W | PC-20 (P1 persistence only) | Removal of all Codex/CC0 models, code lane (plan `docs/plans/CM2-44.md`) |
| 40 | CM2-ARTREF | MODEL | pc | PC-1 | PC-1 | Look check of the art against the reference screenshots |
| 41 | CM2-35a | L | ready | CM2-N2 | — | 26a Lot appeal and server sales stats (plan `docs/plans/CM2-35a.md`; next free schema number; not started before RC8 is published — it bumps the save schema and changes price acceptance, and Gate C's target start is 2026-12-06 (launch order); dispatcher held it 2026-12-02) |
| 42 | CM2-35b | M | deps | 35a, LMTABS | — | 26b Analytics tab (fills the LMTABS tile) |
| 43 | CM2-35c | L | deps | 35a, 35b, DECO3 | — | 26c Decor appeal, sightseers and tips |
| 44 | CM2-32/33 | L | deps | CM2-35c | — | 27 Decor catalog, layout mode and stock zones |
| 45 | CM2-G9c | L | ready | G9a, G9b | — | 27a Lot Manager at the HQ computer |
| 46 | CM2-G9d | L | ready | G9a, G9b | — | 27b HQ unlock content (+ MODEL) |
| 47 | CM2-45b | M | deps | CM2-45 | — | 28 2nd Advent event content |
| 48 | CM2-28 | M | deps | CM2-35a, CM2-35c | — | 29 Balance pass and anti-exploit economy tests |
| 49 | CM2-45c | M | deps | 45b | — | 30 3rd and 4th Advent event content |
| 50 | CM2-50 | S | deps | all before | — | 31 Final integration and regression |
| 51 | CM2-SPLIT-a | M | later | CM2-50a | — | 25a Split Localization and WorldService |
| 52 | CM2-SPLIT-b | M | later | SPLIT-a | — | 25b Split main.server, CustomerNpcService, StudioTestService |
| 53 | CM2-SPLIT-c | L | later | SPLIT-b | — | 25c Split CompanyStateService, BusinessState, tests |
| 54 | CM2-SPLIT-d | M | later | SPLIT-c | — | 25d Split the other Luau files over 800 lines |
| 55 | CM2-SLIM11 | L | later | launch | — | Protocol actions no code sends |
| 56 | CM2-UI-TPL | M | later | SPLIT-c | — | 22b Swarve UI pack add-on (template repo only) |
| 57 | CM2-R4 | S | later | Roblox definitions in CI | — | 32 Strict Luau types for `src/shared` |
| 58 | CM2-GAMEPAD | M | later | — | — | 33 Gamepad support |
| 59 | CM2-LANG | M | later | — | — | 34 In-game language switch |
| 60 | CM2-XSERVER | L | later | — | — | 35 Cross-server teammate matchmaking |
| 61 | CM2-G17 | S | owner | owner OK (paid) | — | 36 Season pass design |
| 62 | CM2-ROLLS | L | owner | owner decision | — | 37 Paid random rolls |
| 63 | CM2-47D1 | L | later | CM2-50 | — | 37a Confirm gamepass ownership before granting |
| 64 | CM2-LOC13 | S | later | launch, B5.5 | — | 37b Remaining auto-translation languages |
| 65 | CM2-TRAFFIC | L | owner | owner OK to schedule | — | 37c Customer cars on the village road |
| 66 | CM2-NPCSNAP | L | later | CM2-RC4 | — | 37d Customer snaps at the queue corner |
| 67 | CM2-V2-SPT | L | later | CM2-SUP, G9d | — | 38 Robux special trees orderable |
| 68 | CM2-V2-PDC | L | later | CM2-32/33 | — | 39 Premium decor works (+ MODEL) |
| 69 | CM2-V2-MOVE | M | later | CM2-G14 | — | 40 Move a display tree |
| 70 | CM2-V2-GIFT | L | owner | CM2-46, gift products | — | 44 Gift button in the shop |
| 71 | CM2-V2-QSKIP | M | later | CM2-G11 | — | 45 Skip a quest for 5 Robux |
| 72 | CM2-KID2b | L | later | KID2 | — | Server gate: supplier actions only at the lot computer (not in the launch order) |

Cut lines: RC9 (target 2026-12-05) takes NET1 + NET2 at least, NET3/NET4/PEDS if done; RC8 takes what is done by Thu 2026-12-03 (aim: ONB1, KID1, KID2, KID3, BROWSE, ONB2, ONB3, ONB3B, ONB6, STORM); 1st Advent cut (applied): 49T, SUPP, UI3H, UIP as post-launch updates.
Studio-Test ausstehend: CM2-ONB3, CM2-G18, CM2-VIBE1, CM2-RC4 residual, CM2-UICLIP, CM2-SUP, CM2-TUTHOOK, CM2-A1, CM2-45, CM2-GATEW, CM2-14W, CM2-VIBE5, CM2-43, CM2-UI1, CM2-UI3M, CM2-UI3D, CM2-RAILSKIN, CM2-UIPOLISH, CM2-OFFERPOP, CM2-13D, CM2-KID3, CM2-KID3b, CM2-KID3c, CM2-SPAWNb, CM2-PLAQUE, CM2-UIREF-LM, CM2-UIREF-LMb, CM2-UIREF-LMc, CM2-UIREF-HUD, CM2-SAVESTAT, CM2-UIREF-ICONS, CM2-UIREF-ICONSb, CM2-UIREF-ICONS2, CM2-UIREF-ICONS3, CM2-PRICEFIT, CM2-HQART4, CM2-HQART3, CM2-HQART2, CM2-HQART1.
Recurring: CM2-SLIM before the first row when its due rule fires (backlog "Recurring task").
