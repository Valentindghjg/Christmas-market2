# Backlog index (CM2-BLIDX)
One row per open task in `docs/CLAUDE_BACKLOG.md`, in pick order; full entry: `grep -n "<ID>" docs/CLAUDE_BACKLOG.md docs/BACKLOG_LATER.md` (since CM2-SLIM run 13, 2026-12-02, the entries of tasks that start after CM2-RC9 live in `docs/BACKLOG_LATER.md`; their stub line with tier and Depends stays in the backlog, so the row count still equals `grep -c '\[ \] \*\*' docs/CLAUDE_BACKLOG.md`). Index rule: backlog "How to work".
Status: `ready` deps done · `wip` work in the tree · `parallel` another session · `deps` waits for Depends · `pc` waits for the PC entry · `readings` ticked by the task in Depends · `owner` needs owner OK · `later` after launch, after Gate C.
Updated: 2026-12-02 (reviewer, CM2-STORM committed `9ce4bd4`, Studio steps queued: ticked, row 12 removed, rows renumbered, 74 rows; before that planner, hasseln: PC-27 filed (CM2-ONB6 welcome-gift trigger, owner decision), row CM2-ONB6 now `owner`, row CM2-STORM now `ready` before RC8; before that planner, owner UI feedback: rows CM2-UICENTER, CM2-LMFIX, CM2-PCMENU before CM2-RC8 and CM2-ADVTILE, CM2-ADVART (PC-26) after CM2-PLACEICONS added, rows renumbered, 75 rows; before that reviewer, CM2-PLACEBAR committed `02546e0`, Studio steps queued: ticked, row 11 removed, rows renumbered, 70 rows; row CM2-PLACEICONS now `ready`; before that planner, hasseln refresh: PC-25 resolved (`icon_sheet_4.png` present), row CM2-PLACEICONS now `deps` on PLACEBAR only; before that reviewer, CM2-UIHALF committed, code accepted, Studio readings queued: UIHALF and UI3H (22a3d) ticked, rows removed, rows renumbered, 71 rows; CM2-UI3 row now waits for the phone readings; before that reviewer, CM2-ONB3B committed, Studio steps 1-4 PASS with 2b and the Cash sound queued: ticked, row 11 removed, rows renumbered, 73 rows; before that planner, owner feedback "HUD at half size": rows CM2-UIHALF and CM2-PLACEBAR added after ONB3B, CM2-PLACEICONS after RC8; PC-15 resolved, CM2-UI3H merged into UIHALF (`readings`)). Earlier updates of this line: git history of this file.

| # | ID | Tier | Status | Depends | PC | Title |
|---|---|---|---|---|---|---|
| 1 | CM2-G18S | S | pc | PC-24, G18 code | PC-24 | 21b Effect sound IDs from the owner's pick (its Studio steps run in the batch after it) |
| 2 | CM2-G18 | L | readings | G18S | PC-24 | 21 Audio: effects, volume (radio moved to RADIO1); code on `main` 2a540a8, SoundIds empty, ticked by G18S |
| 3 | CM2-49T | S | pc | PC-12 | PC-12 | Record the owner's phone time for line 14 (right after the Studio batch) |
| 4 | CM2-49 | M | readings | 49T | PC-12 | 14 Short guided tutorial |
| 5 | CM2-SUPP | S | pc | PC-14, 18a2, 18a3 | PC-14 | 18a4 Phone and locale readings of the CM2-SUPC batch (plus the queue's phone steps) |
| 6 | CM2-SUP | L | readings | SUPP | PC-14 | 18a Supplier order panel |
| 7 | CM2-SUPC | S | readings | SUPP | PC-14 | 18a1 Queued client readings |
| 8 | CM2-A1 | L | readings | SUPP | PC-14 | 19 Advent calendar |
| 9 | CM2-45 | L | readings | SUPP | PC-14 | 20 Event framework and 1st Advent event |
| 10 | CM2-43 | S | readings | SUPP | PC-14 | 22 English-only strings and accessibility |
| 11 | CM2-ONB6 | L | owner | ONB3B (done); PC-27 | PC-27 | Welcome gift for ad joiners |
| 12 | CM2-UICENTER | M | deps | STORM (done) | — | Windows centred on both axes, tile column centred on the left, pills in the top-right corner (owner 2026-12-02; aims at RC8) |
| 13 | CM2-LMFIX | M | deps | UICENTER | — | Lot Manager cash pill, tab label weight, "loading..." line, clipped first card (owner 2026-12-02; aims at RC8) |
| 14 | CM2-PCMENU | M | deps | LMFIX (pick order) | — | Lot computer menu as a big centred Lot Manager-style panel, today's glyphs (owner 2026-12-02; aims at RC8) |
| 15 | CM2-RC8 | S | deps | ONB3 (done), G18S, Studio batch; ONB3B (done), UIHALF (done), PLACEBAR (done), ONB6, STORM (done), UICENTER, LMFIX, PCMENU if done by 2026-12-03 | — | Release candidate before the ad (publish before Fri 2026-12-04 21:00 CET) |
| 16 | CM2-PLACEICONS | M | ready | PLACEBAR (done) | — | Illustrated placement-bar icons, `UI_ICON_BRIEF.md` Batch 4 (owner 2026-12-02; no RC8 blocker) |
| 17 | CM2-ADVTILE | M | pc | PC-26, PCMENU, PLACEICONS (pick order) | PC-26 | Batch 5 art: Advent and Event tiles, computer menu tiles, snow caps (no RC8 blocker) |
| 18 | CM2-ADVART | M | pc | PC-26, ADVTILE | PC-26 | Advent calendar visual upgrade: illustrated board, door art per state, wreath header |
| 19 | CM2-NET1 | L | deps | RC8 | — | 0g Manual netting machine and the net-before-car flow |
| 20 | CM2-NET2 | MODEL | deps | NET1 | — | 0g Netting machine models |
| 21 | CM2-NET3 | L | deps | NET1 | — | 0g Netter employee |
| 22 | CM2-NET4 | L | deps | NET2, NET3 | — | 0g Electric netting machine at HQ 2 (expensive, sale bonus) |
| 23 | CM2-PEDS | M | deps | NET4 (pick order) | — | 0g Passers-by on the village sidewalks (owner addendum 3) |
| 24 | CM2-RC9 | S | deps | NET1, NET2 (NET3, NET4 if done by 2026-12-05) | — | Release with the netting machine before the 2nd Advent |
| 25 | CM2-UI3 | M | readings | UIP (phone readings; code done 2026-12-02 by UIHALF) | — | 22a3 Compact phone layouts (22a3d done, readings queued) |
| 26 | CM2-UIP | S | pc | PC-14, UIHALF (done) | PC-14 | 22a4 Phone and tablet readings of CM2-UI |
| 27 | CM2-UI | M | readings | UIP | PC-14 | 22a Final UI redesign |
| 28 | CM2-VIBE4 | plans | readings | UIP | PC-14 | Full UI redesign (merged; Studio and phone readings) |
| 29 | CM2-LMTABS | M | deps | UIREF-LMb | — | Catalog and Analytics tiles in the Lot Manager (after RC9, not in RC8) |
| 30 | CM2-HQFX | M | deps | RC9 (pick order) | — | 0i Chimney smoke and warm interior light at the HQs (world wiring) |
| 31 | CM2-DECO1 | L | deps | RC9 | — | 0h Cash decor shop and purchase (9 new items) |
| 32 | CM2-DECO3 | L | deps | DECO1, NET1 | — | 0h Place decor from the crate (schema 27) |
| 33 | CM2-DECO2a/2b/2c | MODEL | deps | DECO3 | — | 0h Models for the 9 new decorations in three batches: Gift Pile, Snowy Bench, Firewood Stack; Ice-Skate Sign, Santa Mailbox, Lantern Row; String-Light Arch, Carousel Horse, Christmas Pyramid (each batch waits for the one before) |
| 34 | CM2-COCOA1 | L | deps | DECO3 | — | 0h Hot chocolate vending machine (schema 28) |
| 35 | CM2-DECO2d | MODEL | deps | COCOA1 | — | 0h Hot chocolate vending machine model |
| 36 | CM2-DECO4a/4b | MODEL | deps | DECO3 | — | 0h Models for the 11 existing decorations: 6 Advent (4a), then 5 Candlelight (4b) |
| 37 | CM2-RADIO1 | L | deps | DECO4b (pick order) | — | 0h HQ radio picks the music (4 tracks or Off, per player, saved) |
| 38 | CM2-ONB4 | L | deps | RC8 | — | Next goal in the HUD and an early unlock |
| 39 | CM2-ONB5 | M | deps | ONB4 | — | Return hooks |
| 40 | CM2-ONB7 | M | deps | ONB5 | — | Other players visible |
| 41 | CM2-44 | S | ready | 12W, 13W, 14W | PC-20 (during its run, P1 persistence only) | Removal of all Codex/CC0 models, code lane (plan `docs/plans/CM2-44.md`; Gate C) |
| 42 | CM2-ARTREF | MODEL | pc | PC-1 | PC-1 | Look check of the art against the reference screenshots |
| 43 | CM2-35a | L | deps | CM2-N2; RC8 published (dispatcher hold) | — | 26a Lot appeal and server sales stats (plan `docs/plans/CM2-35a.md`; next free schema number; not started before RC8 is published — it bumps the save schema and changes price acceptance; Gate C target start 2026-12-06) |
| 44 | CM2-35b | M | deps | 35a, LMTABS | — | 26b Analytics tab (fills the LMTABS tile) |
| 45 | CM2-35c | L | deps | 35a, 35b, DECO3 | — | 26c Decor appeal, sightseers and tips |
| 46 | CM2-32/33 | L | deps | CM2-35c | — | 27 Decor catalog, layout mode and stock zones |
| 47 | CM2-G9c | L | ready | G9a, G9b | — | 27a Lot Manager at the HQ computer |
| 48 | CM2-G9d | L | ready | G9a, G9b | — | 27b HQ unlock content (+ MODEL) |
| 49 | CM2-45b | M | deps | CM2-45 | — | 28 2nd Advent event content |
| 50 | CM2-28 | M | deps | CM2-35a, CM2-35c | — | 29 Balance pass and anti-exploit economy tests |
| 51 | CM2-45c | M | deps | 45b | — | 30 3rd and 4th Advent event content |
| 52 | CM2-50 | S | deps | all before | — | 31 Final integration and regression |
| 53 | CM2-SPLIT-a | M | later | CM2-50a | — | 25a Split Localization and WorldService |
| 54 | CM2-SPLIT-b | M | later | SPLIT-a | — | 25b Split main.server, CustomerNpcService, StudioTestService |
| 55 | CM2-SPLIT-c | L | later | SPLIT-b | — | 25c Split CompanyStateService, BusinessState, tests |
| 56 | CM2-SPLIT-d | M | later | SPLIT-c | — | 25d Split the other Luau files over 800 lines |
| 57 | CM2-SLIM11 | L | later | launch | — | Protocol actions no code sends |
| 58 | CM2-UI-TPL | M | later | SPLIT-c | — | 22b Swarve UI pack add-on (template repo only) |
| 59 | CM2-R4 | S | later | Roblox definitions in CI | — | 32 Strict Luau types for `src/shared` |
| 60 | CM2-GAMEPAD | M | later | — | — | 33 Gamepad support |
| 61 | CM2-LANG | M | later | — | — | 34 In-game language switch |
| 62 | CM2-XSERVER | L | later | — | — | 35 Cross-server teammate matchmaking |
| 63 | CM2-G17 | S | owner | owner OK (paid) | — | 36 Season pass design |
| 64 | CM2-ROLLS | L | owner | owner decision | — | 37 Paid random rolls |
| 65 | CM2-47D1 | L | later | CM2-50 | — | 37a Confirm gamepass ownership before granting |
| 66 | CM2-LOC13 | S | later | launch, B5.5 | — | 37b Remaining auto-translation languages |
| 67 | CM2-TRAFFIC | L | owner | owner OK to schedule | — | 37c Customer cars on the village road |
| 68 | CM2-NPCSNAP | L | later | CM2-RC4 | — | 37d Customer snaps at the queue corner |
| 69 | CM2-V2-SPT | L | later | CM2-SUP, G9d | — | 38 Robux special trees orderable |
| 70 | CM2-V2-PDC | L | later | CM2-32/33 | — | 39 Premium decor works (+ MODEL) |
| 71 | CM2-V2-MOVE | M | later | CM2-G14 | — | 40 Move a display tree |
| 72 | CM2-V2-GIFT | L | owner | CM2-46, gift products | — | 44 Gift button in the shop |
| 73 | CM2-V2-QSKIP | M | later | CM2-G11 | — | 45 Skip a quest for 5 Robux |
| 74 | CM2-KID2b | L | later | KID2 | — | Server gate: supplier actions only at the lot computer (not in the launch order) |

Cut lines: RC8 (cut Thu 2026-12-03, publish before Fri 2026-12-04 21:00 CET) takes the done 0f (incl. BROWSE), ONB1, ONB3 (done), G18S, and ONB3B (done), UIHALF (done), PLACEBAR (done), ONB6, STORM if done; UICENTER, LMFIX and PCMENU (owner 2026-12-02) if done by then; PLACEICONS, ADVTILE and ADVART (PC-26) ship in the first release after they are done; RC9 (target 2026-12-05, publish before Sun 2026-12-06) takes NET1 + NET2 at least, NET3/NET4/PEDS if done; 1st Advent cut (applied): 49T, SUPP, UI3H, UIP as post-launch updates.
Studio-Test ausstehend (next run: one batch right after G18S; desktop needs PC-22, phone steps with SUPP after PC-14): CM2-UIHALF, CM2-PLACEBAR, CM2-STORM (must run before RC8), CM2-G18, CM2-VIBE1, CM2-RC4 residual, CM2-UICLIP, CM2-SUP, CM2-TUTHOOK, CM2-A1, CM2-45, CM2-GATEW, CM2-14W, CM2-VIBE5, CM2-43, CM2-UI1, CM2-UI3M, CM2-UI3D, CM2-RAILSKIN, CM2-UIPOLISH, CM2-OFFERPOP, CM2-13D, CM2-KID3, CM2-KID3b, CM2-KID3c, CM2-SPAWNb, CM2-PLAQUE, CM2-UIREF-LM, CM2-UIREF-LMb, CM2-UIREF-LMc, CM2-UIREF-HUD, CM2-SAVESTAT, CM2-UIREF-ICONS, CM2-UIREF-ICONSb, CM2-UIREF-ICONS2, CM2-UIREF-ICONS3, CM2-PRICEFIT, CM2-HQART4, CM2-HQART3, CM2-HQART2, CM2-HQART1.
Recurring: CM2-SLIM before the first row when its due rule fires (backlog "Recurring task"); CM2-SLIM run 13 done 2026-12-02; CM2-ONB3 done 2026-12-02; the next run starts with row 1 CM2-G18S (PC-24).
