# Backlog index (CM2-BLIDX)
One row per open task in `docs/CLAUDE_BACKLOG.md`, in pick order; full entry: `grep -n "<ID>" docs/CLAUDE_BACKLOG.md docs/BACKLOG_LATER.md` (since CM2-SLIM run 13, 2026-12-02, the entries of tasks that start after CM2-RC9 live in `docs/BACKLOG_LATER.md`; their stub line with tier and Depends stays in the backlog, so the row count still equals `grep -c '\[ \] \*\*' docs/CLAUDE_BACKLOG.md`). Index rule: backlog "How to work".
Status: `ready` deps done · `wip` work in the tree · `parallel` another session · `deps` waits for Depends · `pc` waits for the PC entry · `readings` ticked by the task in Depends · `owner` needs owner OK · `later` after launch, after Gate C.
Updated: 2026-12-02 (planner, hasseln: owner release plan 2026-12-02 (DECISION_LOG "release plan"): rows CM2-RC8FIX1 (`ready`, L) before CM2-RC8 and CM2-SKINRETRY right after it; RC9 order SKINRETRY → 45b (mandatory for RC9, its CM2-45 dependency counts as met) → NET1 → NET2 → STORMWIND, PLACEICONS, ADVTILE, ADVART, NET3, NET4, PEDS as time allows → RC9; LMSTYLE-0/a/b/c desktop parts off the queue line; 73 rows; before that reviewer, CM2-LMSTYLE-c committed `9bb8bd6`, 71 rows). Earlier updates of this line: git history of this file.

| # | ID | Tier | Status | Depends | PC | Title |
|---|---|---|---|---|---|---|
| 1 | CM2-G18S | S | pc | PC-24, G18 code | PC-24 | 21b Effect sound IDs from the owner's pick (not in RC8, owner 2026-12-02; its Studio steps run in the batch after it) |
| 2 | CM2-G18 | L | readings | G18S | PC-24 | 21 Audio: effects, volume (radio moved to RADIO1); code on `main` 2a540a8, SoundIds empty, ticked by G18S |
| 3 | CM2-49T | S | pc | PC-12 | PC-12 | Record the owner's phone time for line 14 (right after the Studio batch) |
| 4 | CM2-49 | M | readings | 49T | PC-12 | 14 Short guided tutorial |
| 5 | CM2-SUPP | S | pc | PC-14, 18a2, 18a3 | PC-14 | 18a4 Phone and locale readings of the CM2-SUPC batch (plus the queue's phone steps) |
| 6 | CM2-SUP | L | readings | SUPP | PC-14 | 18a Supplier order panel |
| 7 | CM2-SUPC | S | readings | SUPP | PC-14 | 18a1 Queued client readings |
| 8 | CM2-A1 | L | readings | SUPP | PC-14 | 19 Advent calendar |
| 9 | CM2-45 | L | readings | SUPP | PC-14 | 20 Event framework and 1st Advent event |
| 10 | CM2-43 | S | readings | SUPP | PC-14 | 22 English-only strings and accessibility |
| 11 | CM2-RC8FIX1 | L | ready | — | — | Fix the RC8 soak FAIL `03b HQ2_MIRROR` (HQ2 ComputerSpot differs between plots; plan `docs/plans/CM2-RC8FIX1.md`, planner-high) |
| 12 | CM2-RC8 | S | deps | RC8FIX1; ONB3, Studio batch, UIFIX1, ONB3B, UIHALF, PLACEBAR, STORM, UICENTER, LMFIX, PCMENU, ONB6, NOLAYOUT, LMSTYLE-0/a/b/c (all done; not G18S, owner 2026-12-02) | — | Release candidate before the ad (publish before Fri 2026-12-04 21:00 CET; Studio run 2026-12-02: full 88/88 PASS, soak 7/8 FAIL → RC8FIX1) |
| 13 | CM2-SKINRETRY | M | deps | RC8 (pick order; no code dependency) | — | Skins keep retrying in the background and swap in the art; investigate `rbxassetid://203785492` (owner 2026-12-02; first in the RC9 order, in RC8 only if RC8 is not cut yet) |
| 14 | CM2-45b | M | deps | CM2-45 (met by its code, owner 2026-12-02); SKINRETRY (pick order) | — | 28 2nd Advent event content for 2026-12-06 (mandatory for RC9, owner 2026-12-02) |
| 15 | CM2-NET1 | L | deps | RC8; 45b (pick order) | — | 0g Manual netting machine and the net-before-car flow |
| 16 | CM2-NET2 | MODEL | deps | NET1 | — | 0g Netting machine models |
| 17 | CM2-STORMWIND | S | pc | PC-28, STORM (done) | PC-28 | Wind loop for the snowstorm: set `GameConfig.Storm.WindSoundId` to the owner's pick (in RC9 if PC-28 is resolved in time; Studio check in the batch) |
| 18 | CM2-PLACEICONS | M | ready | PLACEBAR (done) | — | Illustrated placement-bar icons, `UI_ICON_BRIEF.md` Batch 4 (owner 2026-12-02; no RC8 blocker) |
| 19 | CM2-ADVTILE | M | deps | PCMENU, PLACEICONS (pick order); PC-26 resolved | — | Batch 5 art: Advent and Event tiles, computer menu tiles, snow caps (no RC8 blocker; before RC8 only if time remains) |
| 20 | CM2-ADVART | M | deps | ADVTILE; PC-26 resolved | — | Advent calendar visual upgrade: illustrated board, door art per state, wreath header (no RC8 blocker) |
| 21 | CM2-NET3 | L | deps | NET1 | — | 0g Netter employee |
| 22 | CM2-NET4 | L | deps | NET2, NET3 | — | 0g Electric netting machine at HQ 2 (expensive, sale bonus) |
| 23 | CM2-PEDS | M | deps | NET4 (pick order) | — | 0g Passers-by on the village sidewalks (owner addendum 3) |
| 24 | CM2-RC9 | S | deps | 45b, NET1, NET2 (the rest if done by Sat 2026-12-05 evening) | — | Release before the 2nd Advent (publish before Sun 2026-12-06; 45b mandatory, netting machine) |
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
| 49 | CM2-28 | M | deps | CM2-35a, CM2-35c | — | 29 Balance pass and anti-exploit economy tests |
| 50 | CM2-45c | M | deps | 45b | — | 30 3rd and 4th Advent event content |
| 51 | CM2-50 | S | deps | all before | — | 31 Final integration and regression |
| 52 | CM2-SPLIT-a | M | later | CM2-50a | — | 25a Split Localization and WorldService |
| 53 | CM2-SPLIT-b | M | later | SPLIT-a | — | 25b Split main.server, CustomerNpcService, StudioTestService |
| 54 | CM2-SPLIT-c | L | later | SPLIT-b | — | 25c Split CompanyStateService, BusinessState, tests |
| 55 | CM2-SPLIT-d | M | later | SPLIT-c | — | 25d Split the other Luau files over 800 lines |
| 56 | CM2-SLIM11 | L | later | launch | — | Protocol actions no code sends |
| 57 | CM2-UI-TPL | M | later | SPLIT-c | — | 22b Swarve UI pack add-on (template repo only) |
| 58 | CM2-R4 | S | later | Roblox definitions in CI | — | 32 Strict Luau types for `src/shared` |
| 59 | CM2-GAMEPAD | M | later | — | — | 33 Gamepad support |
| 60 | CM2-LANG | M | later | — | — | 34 In-game language switch |
| 61 | CM2-XSERVER | L | later | — | — | 35 Cross-server teammate matchmaking |
| 62 | CM2-G17 | S | owner | owner OK (paid) | — | 36 Season pass design |
| 63 | CM2-ROLLS | L | owner | owner decision | — | 37 Paid random rolls |
| 64 | CM2-47D1 | L | later | CM2-50 | — | 37a Confirm gamepass ownership before granting |
| 65 | CM2-LOC13 | S | later | launch, B5.5 | — | 37b Remaining auto-translation languages |
| 66 | CM2-TRAFFIC | L | owner | owner OK to schedule | — | 37c Customer cars on the village road |
| 67 | CM2-NPCSNAP | L | later | CM2-RC4 | — | 37d Customer snaps at the queue corner |
| 68 | CM2-V2-SPT | L | later | CM2-SUP, G9d | — | 38 Robux special trees orderable |
| 69 | CM2-V2-PDC | L | later | CM2-32/33 | — | 39 Premium decor works (+ MODEL) |
| 70 | CM2-V2-MOVE | M | later | CM2-G14 | — | 40 Move a display tree |
| 71 | CM2-V2-GIFT | L | owner | CM2-46, gift products | — | 44 Gift button in the shop |
| 72 | CM2-V2-QSKIP | M | later | CM2-G11 | — | 45 Skip a quest for 5 Robux |
| 73 | CM2-KID2b | L | later | KID2 | — | Server gate: supplier actions only at the lot computer (not in the launch order) |

Cut lines (owner release plan 2026-12-02): RC8 (cut Thu 2026-12-03, publish before Fri 2026-12-04 21:00 CET) takes everything done through LMSTYLE-c (0f incl. BROWSE, ONB1, ONB3, ONB3B, UIHALF, PLACEBAR, STORM, UICENTER, LMFIX, PCMENU, ONB6, NOLAYOUT, UIFIX1, LMSTYLE-0/a/b/c) plus RC8FIX1, which must pass first; SKINRETRY only if done before the cut. RC9 (cut Sat 2026-12-05 evening, publish before Sun 2026-12-06) must take 45b, NET1 and NET2; SKINRETRY, STORMWIND, PLACEICONS, ADVTILE, ADVART, NET3, NET4 and PEDS if done by then, else the next update. December scope by Sun 2026-12-13: every row up to CM2-50 (incl. 45c for 12-13) except `later` and `owner` rows. 1st Advent cut (applied): 49T, SUPP, UI3H, UIP as post-launch updates.
Studio-Test ausstehend (desktop batch ran 2026-12-02, viewport 1564x730, smoke 13/13; many desktop readings need a studio hook for "bay with delivered trees" and window-size emulation; PC-22 resolved 2026-12-02; world screenshots BLOCKED, `screen_capture` renders the 3D world black; phone steps with SUPP after PC-14; G18 after G18S): CM2-UIFIX1 (R3 remainder on screen; values PASS with panels hidden in the RC8 run), CM2-LMSTYLE-0 (phone only), CM2-LMSTYLE-a (phone only), CM2-LMSTYLE-b (phone only), CM2-LMSTYLE-c (phone only), CM2-UIHALF (phone and 1024x710 left), CM2-PLACEBAR, CM2-UICENTER, CM2-LMFIX, CM2-PCMENU (desktop PASS via CM2-UIFIX1, phone left), CM2-STORM (steps 3-5 and 86 PASS 2026-12-02, visual readings open), CM2-ONB6 (phone toast), CM2-NOLAYOUT (prompt open, key L), CM2-G18, CM2-VIBE1, CM2-RC4 residual, CM2-UICLIP, CM2-SUP, CM2-TUTHOOK, CM2-A1, CM2-45, CM2-GATEW, CM2-14W, CM2-VIBE5, CM2-43, CM2-UI1, CM2-UI3M, CM2-UI3D, CM2-RAILSKIN, CM2-UIPOLISH, CM2-OFFERPOP, CM2-13D, CM2-KID3, CM2-KID3b, CM2-KID3c, CM2-SPAWNb, CM2-PLAQUE, CM2-UIREF-LM, CM2-UIREF-LMb, CM2-UIREF-LMc, CM2-UIREF-HUD, CM2-SAVESTAT, CM2-UIREF-ICONS, CM2-UIREF-ICONSb, CM2-UIREF-ICONS2, CM2-UIREF-ICONS3, CM2-HQART4, CM2-HQART3, CM2-HQART2, CM2-HQART1.
Recurring: CM2-SLIM before the first row when its due rule fires (backlog "Recurring task"); CM2-SLIM run 13 done 2026-12-02; the next run starts with row 11 CM2-RC8FIX1 → row 12 CM2-RC8 → row 13 CM2-SKINRETRY → row 14 CM2-45b; PC-gated rows run as soon as their PC entry is resolved.
