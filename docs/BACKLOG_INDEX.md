# Backlog index (CM2-BLIDX)
One row per open task in `docs/CLAUDE_BACKLOG.md`, in pick order; full entry: `grep -n "<ID>" docs/CLAUDE_BACKLOG.md docs/BACKLOG_LATER.md` (since CM2-SLIM run 13, 2026-12-02, the entries of tasks then planned after CM2-RC9 (now CM2-RC10) live in `docs/BACKLOG_LATER.md`; their stub line with tier and Depends stays in the backlog, so the row count still equals `grep -c '\[ \] \*\*' docs/CLAUDE_BACKLOG.md`). Index rule: backlog "How to work".
Status: `ready` deps done · `wip` work in the tree · `parallel` another session · `deps` waits for Depends · `pc` waits for the PC entry · `readings` ticked by the task in Depends · `owner` needs owner OK · `later` after launch, after Gate C.
Updated: 2026-12-02 (planner, owner decision "one release before the ad", DECISION_LOG; rebuilt from the backlog: 67 rows, 66 after CM2-ONB4 was ticked 2026-12-03; ad Sun 2026-12-06 21:00 CET to Thu 2026-12-10 08:59 CET; one release CM2-RC10 at the code freeze Sun 2026-12-06 ~12:00 CET, publish by ~17:00 CET; RC8 publish (PC-30) and RC9 dropped; pick order by impact on ad players: ONB6WIN → NET1 → ONB4 → ONB5 → ONB7 → DECO1 → DECO3 → NET3 → NET4 → the rest). Earlier updates of this line: git history of this file.

| # | ID | Tier | Status | Depends | PC | Title |
|---|---|---|---|---|---|---|
| 1 | CM2-NET2 | MODEL | deps | NET4 (models done 2026-12-02; NET1 wired the manual machine and `Props/TreeNet` 2026-12-02; the electric machine and racks come with NET4) | — | 0g Netting machine models |
| 2 | CM2-ONB5 | M | ready | — (ONB4 done 2026-12-03) | — | Return hooks |
| 3 | CM2-ONB7 | M | deps | ONB5 | — | Other players visible |
| 4 | CM2-DECO1 | L | ready | — (was RC9; pick order after ONB7) | — | 0h Cash decor shop and purchase (9 new items; no item sold live without its model) |
| 5 | CM2-DECO3 | L | deps | DECO1, NET1 | — | 0h Place decor from the crate (schema 27) |
| 6 | CM2-NET3 | L | ready | NET1 (done) | — | 0g Netter employee |
| 7 | CM2-NET4 | L | deps | NET2, NET3 | — | 0g Electric netting machine at HQ 2 (expensive, sale bonus) |
| 8 | CM2-STORMWIND | S | pc | PC-28, STORM (done) | PC-28 | Wind loop for the snowstorm: set `GameConfig.Storm.WindSoundId` to the owner's pick (in RC10 if done by the freeze) |
| 9 | CM2-G18S | S | pc | PC-24, G18 code | PC-24 | 21b Effect sound IDs from the owner's pick (in RC10 if done by the freeze; its Studio steps run in the batch after it) |
| 10 | CM2-G18 | L | readings | G18S | PC-24 | 21 Audio: effects, volume (radio moved to RADIO1); code on `main` 2a540a8, SoundIds empty, ticked by G18S |
| 11 | CM2-PEDS | M | deps | NET4 (pick order) | — | 0g Passers-by on the village sidewalks (owner addendum 3) |
| 12 | CM2-DECO2a/2b/2c | MODEL | deps | DECO1 envelopes (all 9 models done 2026-12-03; Studio look check in DECO3's playtest) | — | 0h Models for the 9 new decorations in three batches: Gift Pile, Snowy Bench, Firewood Stack; Ice-Skate Sign, Santa Mailbox, Lantern Row; String-Light Arch, Carousel Horse, Christmas Pyramid (each batch waits for the one before) |
| 13 | CM2-DECO4a/4b | MODEL | deps | DECO3 (4a and 4b models done 2026-12-03; Studio look check in DECO3's playtest) | — | 0h Models for the 11 existing decorations: 6 Advent (4a), 5 Candlelight (4b); all done, open until the look check |
| 14 | CM2-COCOA1 | L | deps | DECO3 | — | 0h Hot chocolate vending machine (schema 28) |
| 15 | CM2-DECO2d | MODEL | deps | COCOA1 | — | 0h Hot chocolate vending machine model |
| 16 | CM2-DECO4c | MODEL | deps | DECO3 (Frost models done 2026-12-03; Studio look check in DECO3's playtest) | — | 0h Models for the 5 Frost decorations of the 2nd Advent pack (dropped if PC-29 is "no"); done, open until the look check |
| 17 | CM2-RADIO1 | L | deps | DECO4b (pick order) | — | 0h HQ radio picks the music (4 tracks or Off, per player, saved) |
| 18 | CM2-LMTABS | M | deps | UIREF-LMb | — | Catalog and Analytics tiles in the Lot Manager |
| 19 | CM2-HQFX | M | deps | pick order (was RC9) | — | 0i Chimney smoke and warm interior light at the HQs (world wiring) |
| 20 | CM2-49T | S | pc | PC-12 | PC-12 | Record the owner's phone time for line 14 (docs only) |
| 21 | CM2-49 | M | readings | 49T | PC-12 | 14 Short guided tutorial |
| 22 | CM2-SUPP | S | pc | PC-14, 18a2, 18a3 | PC-14 | 18a4 Phone and locale readings of the CM2-SUPC batch (plus the queue's phone steps) |
| 23 | CM2-SUP | L | readings | SUPP | PC-14 | 18a Supplier order panel |
| 24 | CM2-SUPC | S | readings | SUPP | PC-14 | 18a1 Queued client readings |
| 25 | CM2-A1 | L | readings | SUPP | PC-14 | 19 Advent calendar |
| 26 | CM2-45 | L | readings | SUPP | PC-14 | 20 Event framework and 1st Advent event |
| 27 | CM2-43 | S | readings | SUPP | PC-14 | 22 English-only strings and accessibility |
| 28 | CM2-UIP | S | pc | PC-14, UIHALF (done) | PC-14 | 22a4 Phone and tablet readings of CM2-UI |
| 29 | CM2-UI3 | M | readings | UIP (phone readings; code done 2026-12-02 by UIHALF) | — | 22a3 Compact phone layouts (22a3d done, readings queued) |
| 30 | CM2-UI | M | readings | UIP | PC-14 | 22a Final UI redesign |
| 31 | CM2-VIBE4 | plans | readings | UIP | PC-14 | Full UI redesign (merged; Studio and phone readings) |
| 32 | CM2-44 | S | ready | 12W, 13W, 14W | PC-20 (during its run, P1 persistence only) | Removal of all Codex/CC0 models, code lane (plan `docs/plans/CM2-44.md`; Gate C) |
| 33 | CM2-ARTREF | MODEL | pc | PC-1 | PC-1 | Look check of the art against the reference screenshots |
| 34 | CM2-35a | L | ready | CM2-N2 (RC8 hold lifted 2026-12-02) | — | 26a Lot appeal and server sales stats (plan `docs/plans/CM2-35a.md`; next free schema number, 29 on; Gate C) |
| 35 | CM2-35b | M | deps | 35a, LMTABS | — | 26b Analytics tab (fills the LMTABS tile) |
| 36 | CM2-35c | L | deps | 35a, 35b, DECO3 | — | 26c Decor appeal, sightseers and tips |
| 37 | CM2-32/33 | L | deps | CM2-35c | — | 27 Decor catalog, layout mode and stock zones |
| 38 | CM2-G9c | L | ready | G9a, G9b | — | 27a Lot Manager at the HQ computer |
| 39 | CM2-G9d | L | ready | G9a, G9b | — | 27b HQ unlock content (+ MODEL) |
| 40 | CM2-28 | M | deps | CM2-35a, CM2-35c | — | 29 Balance pass and anti-exploit economy tests |
| 41 | CM2-45c | M | ready | 45b (done) | — | 30 3rd and 4th Advent event content |
| 42 | CM2-50 | S | deps | all before | — | 31 Final integration and regression |
| 43 | CM2-RC10 | S | deps | ONB6WIN; time: starts at the code freeze Sun 2026-12-06 ~12:00 CET ahead of any row | — | Release before the ad (replaces RC8 publish and RC9; publish by ~17:00 CET; PC entry with live checks) |
| 44 | CM2-SPLIT-a | M | later | CM2-50a | — | 25a Split Localization and WorldService |
| 45 | CM2-SPLIT-b | M | later | SPLIT-a | — | 25b Split main.server, CustomerNpcService, StudioTestService |
| 46 | CM2-SPLIT-c | L | later | SPLIT-b | — | 25c Split CompanyStateService, BusinessState, tests |
| 47 | CM2-SPLIT-d | M | later | SPLIT-c | — | 25d Split the other Luau files over 800 lines |
| 48 | CM2-SLIM11 | L | later | launch | — | Protocol actions no code sends |
| 49 | CM2-UI-TPL | M | later | SPLIT-c | — | 22b Swarve UI pack add-on (template repo only) |
| 50 | CM2-R4 | S | later | Roblox definitions in CI | — | 32 Strict Luau types for `src/shared` |
| 51 | CM2-GAMEPAD | M | later | — | — | 33 Gamepad support |
| 52 | CM2-LANG | M | later | — | — | 34 In-game language switch |
| 53 | CM2-XSERVER | L | later | — | — | 35 Cross-server teammate matchmaking |
| 54 | CM2-G17 | S | owner | owner OK (paid) | — | 36 Season pass design |
| 55 | CM2-ROLLS | L | owner | owner decision | — | 37 Paid random rolls |
| 56 | CM2-47D1 | L | later | CM2-50 | — | 37a Confirm gamepass ownership before granting |
| 57 | CM2-LOC13 | S | later | launch, B5.5 | — | 37b Remaining auto-translation languages |
| 58 | CM2-TRAFFIC | L | owner | owner OK to schedule | — | 37c Customer cars on the village road |
| 59 | CM2-NPCSNAP | L | later | CM2-RC4 | — | 37d Customer snaps at the queue corner |
| 60 | CM2-V2-SPT | L | later | CM2-SUP, G9d | — | 38 Robux special trees orderable |
| 61 | CM2-V2-PDC | L | later | CM2-32/33 | — | 39 Premium decor works (+ MODEL) |
| 62 | CM2-V2-MOVE | M | later | CM2-G14 | — | 40 Move a display tree |
| 63 | CM2-V2-GIFT | L | owner | CM2-46, gift products | — | 44 Gift button in the shop |
| 64 | CM2-V2-QSKIP | M | later | CM2-G11 | — | 45 Skip a quest for 5 Robux |
| 65 | CM2-KID2b | L | later | KID2 | — | Server gate: supplier actions only at the lot computer (not in the launch order) |
Cut lines (owner 2026-12-02, DECISION_LOG "one release before the ad"): RC8 (tested cut `0d9c006`) and RC9 are dropped. **CM2-RC10** cut = code freeze Sun 2026-12-06 ~12:00 CET: hasseln stops picking and runs row 44 whatever row is next; ONB6WIN is mandatory; every row done and green by then is in it (December scope target: every row up to CM2-50 except `later` and `owner` rows); the rest ships after the ad (from Thu 2026-12-10 09:00 CET; 45c before 2026-12-13). No Part placeholder live (NET1 only with the NET2 art, a decoration only with its model). Parallel code sessions only with disjoint files and distinct schema numbers (NET1 26, DECO3 27, COCOA1 28, next free 29). 1st Advent cut (applied): 49T, SUPP, UI3H, UIP as post-launch updates.
Studio-Test ausstehend (CM2-NET1 look screenshots, CM2-ADVART, CM2-ADVTILE and CM2-PLACEICONS readings and the CM2-45b screenshot queued; CM2-SKINRETRY removed 2026-12-02 (background retry 136/136 in the RC8 release check); desktop batch ran 2026-12-02, viewport 1564x730, smoke 13/13; many desktop readings need a studio hook for "bay with delivered trees" and window-size emulation; PC-22 resolved 2026-12-02; world screenshots BLOCKED, `screen_capture` renders the 3D world black; phone steps with SUPP after PC-14; G18 after G18S): CM2-DECO2a (look check in DECO3's playtest), CM2-DECO2b (look check in DECO3's playtest), CM2-DECO2c (look check in DECO3's playtest), CM2-DECO4a (look check in DECO3's playtest), CM2-DECO4b (look check in DECO3's playtest), CM2-DECO4c (look check in DECO3's playtest), CM2-ADVART (all Studio readings), CM2-ADVTILE (all Studio readings), CM2-PLACEICONS (all Studio readings), CM2-45b (shop screenshot), CM2-ONB4 (card screenshot BLOCKED, phone with PC-14), CM2-UIFIX1 (R3 remainder on screen; values PASS with panels hidden in the RC8 run), CM2-LMSTYLE-0 (phone only), CM2-LMSTYLE-a (phone only), CM2-LMSTYLE-b (phone only), CM2-LMSTYLE-c (phone only), CM2-UIHALF (phone and 1024x710 left), CM2-PLACEBAR, CM2-UICENTER, CM2-LMFIX, CM2-PCMENU (desktop PASS via CM2-UIFIX1, phone left), CM2-STORM (steps 3-5 and 86 PASS 2026-12-02, visual readings open), CM2-ONB6 (phone toast), CM2-NOLAYOUT (prompt open, key L), CM2-G18, CM2-VIBE1, CM2-RC4 residual, CM2-UICLIP, CM2-SUP, CM2-TUTHOOK, CM2-A1, CM2-45, CM2-GATEW, CM2-14W, CM2-VIBE5, CM2-43, CM2-UI1, CM2-UI3M, CM2-UI3D, CM2-RAILSKIN, CM2-UIPOLISH, CM2-OFFERPOP, CM2-13D, CM2-KID3, CM2-KID3b, CM2-KID3c, CM2-SPAWNb, CM2-PLAQUE, CM2-UIREF-LM, CM2-UIREF-LMb, CM2-UIREF-LMc, CM2-UIREF-HUD, CM2-SAVESTAT, CM2-UIREF-ICONS, CM2-UIREF-ICONSb, CM2-UIREF-ICONS2, CM2-UIREF-ICONS3, CM2-HQART4, CM2-HQART3, CM2-HQART2, CM2-HQART1.
Recurring: CM2-SLIM before the first row when its due rule fires (backlog "Recurring task"); CM2-SLIM run 15 done 2026-12-02; the next run starts with row 2 CM2-ONB5; PC-gated rows run as soon as their PC entry is resolved.
