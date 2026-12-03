# Backlog index (CM2-BLIDX)
One row per open task in `docs/CLAUDE_BACKLOG.md`, in pick order; full entry: `grep -n "<ID>" docs/CLAUDE_BACKLOG.md docs/BACKLOG_LATER.md` (since CM2-SLIM run 13, 2026-12-02, the entries of tasks then planned after CM2-RC9 (now CM2-RC10) live in `docs/BACKLOG_LATER.md`; their stub line with tier and Depends stays in the backlog, so the row count still equals `grep -c '\[ \] \*\*' docs/CLAUDE_BACKLOG.md`). Index rule: backlog "How to work".
Status: `ready` deps done · `wip` work in the tree · `parallel` another session · `deps` waits for Depends · `pc` waits for the PC entry · `readings` ticked by the task in Depends · `owner` needs owner OK · `later` after launch, after Gate C.
Updated: 2026-12-03 (planner: PC-24 and PC-28 done (owner: agents pick the sound IDs, DECISION_LOG), STORMWIND and G18S now `ready`, PC column cleared, no row added or removed; planner: PC-20 done (place saved, version 481; reopen check in CM2-RC10 (a1)), no row change; reviewer: CM2-44 ticked, row removed, rows renumbered 1..N; earlier: CM2-SLIM run 17, no row change; CM2-HQFX ticked, row removed, rows renumbered 1..N; CM2-LMTABS ticked, row removed, all rows renumbered 1..N consecutively (duplicate and missing numbers fixed); CM2-RADIO1 ticked, row removed; earlier planner: owner real-phone reading of the live RC7 ticked SUPP, SUP, SUPC, A1, 45; UIP narrowed to the tablet; CM2-43 and UI3 wait for RC10 live check (8); earlier: 2026-12-02 planner, owner decision "one release before the ad", DECISION_LOG; rebuilt from the backlog: 67 rows, 55 after CM2-45c (done 2026-12-03), CM2-ONB4, CM2-ONB5, CM2-ONB7, CM2-DECO1, CM2-DECO3, CM2-NET3 (done 2026-12-03; CM2-BREAKART2 filed), CM2-NET4, CM2-NET2, CM2-COCOA1 and CM2-DECO2d (done 2026-12-03) and the models DECO2a-c, DECO4a-c were ticked 2026-12-03; ad Sun 2026-12-06 21:00 CET to Thu 2026-12-10 08:59 CET; one release CM2-RC10 at the code freeze Sun 2026-12-06 ~12:00 CET, publish by ~17:00 CET; RC8 publish (PC-30) and RC9 dropped; pick order by impact on ad players: ONB6WIN → NET1 → ONB4 → ONB5 → ONB7 → DECO1 → DECO3 → NET3 → NET4 → the rest). Earlier updates of this line: git history of this file.

| # | ID | Tier | Status | Depends | PC | Title |
|---|---|---|---|---|---|---|
| 1 | CM2-STORMWIND | S | ready | STORM (done) |  | Wind loop for the snowstorm: agents search a licensed loop (5–240 s) and set `GameConfig.Storm.WindSoundId`; none found = ships without (in RC10 if done by the freeze; first pick after the CM2-35a in progress) |
| 2 | CM2-G18S | S | ready | G18 code |  | 21b Effect sound IDs picked by the agents (Cash, Error, Notice; PlaybackRegion slice allowed; in RC10 if done by the freeze; its Studio steps run in the batch after it) |
| 3 | CM2-G18 | L | readings | G18S |  | 21 Audio: effects, volume (radio moved to RADIO1); code on `main` 2a540a8, SoundIds empty, ticked by G18S |
| 4 | CM2-49T | S | pc | PC-12 | PC-12 | Record the owner's phone time for line 14 (docs only) |
| 5 | CM2-49 | M | readings | 49T | PC-12 | 14 Short guided tutorial |
| 6 | CM2-43 | S | readings | RC10 live check (8) (German locale, owner phone) | — | 22 English-only strings and accessibility |
| 7 | CM2-UIP | S | pc | PC-14 (tablet), UIHALF (done) | PC-14 | 22a4 Tablet readings of CM2-UI (phone part PASS 2026-12-03, owner real phone) |
| 8 | CM2-UI3 | M | readings | RC10 live check (8) (UIHALF phone readings; code done 2026-12-02 by UIHALF) | — | 22a3 Compact phone layouts (22a3d done, readings in RC10) |
| 9 | CM2-UI | M | readings | UIP, UI3 | PC-14 | 22a Final UI redesign |
| 10 | CM2-VIBE4 | plans | readings | UIP | PC-14 | Full UI redesign (merged; Studio and tablet readings) |
| 11 | CM2-ARTREF | MODEL | pc | PC-1 | PC-1 | Look check of the art against the reference screenshots |
| 12 | CM2-35a | L | ready | CM2-N2 (RC8 hold lifted 2026-12-02) | — | 26a Lot appeal and server sales stats (plan `docs/plans/CM2-35a.md`; next free schema number, 29 on; Gate C) |
| 13 | CM2-35b | M | deps | 35a, LMTABS | — | 26b Analytics tab (fills the LMTABS tile) |
| 14 | CM2-35c | L | deps | 35a, 35b, DECO3 (done) | — | 26c Decor appeal, sightseers and tips |
| 15 | CM2-32/33 | L | deps | CM2-35c | — | 27 Decor catalog, layout mode and stock zones |
| 16 | CM2-G9c | L | ready | G9a, G9b | — | 27a Lot Manager at the HQ computer |
| 17 | CM2-G9d | L | ready | G9a, G9b | — | 27b HQ unlock content (+ MODEL) |
| 18 | CM2-28 | M | deps | CM2-35a, CM2-35c | — | 29 Balance pass and anti-exploit economy tests |
| 19 | CM2-50 | S | deps | all before | — | 31 Final integration and regression |
| 20 | CM2-RC10 | S | deps | ONB6WIN; time: starts at the code freeze Sun 2026-12-06 ~12:00 CET ahead of any row | — | Release before the ad (replaces RC8 publish and RC9; publish by ~17:00 CET; PC entry with live checks) |
| 21 | CM2-BREAKART2 | MODEL | ready | RC10 (after the release; no blocker) | — | 4th seat (stool or log) at RestPoints[4] in `Props/BreakCampfire` so the Netter sits |
| 22 | CM2-SPLIT-a | M | later | CM2-50a | — | 25a Split Localization and WorldService |
| 23 | CM2-SPLIT-b | M | later | SPLIT-a | — | 25b Split main.server, CustomerNpcService, StudioTestService |
| 24 | CM2-SPLIT-c | L | later | SPLIT-b | — | 25c Split CompanyStateService, BusinessState, tests |
| 25 | CM2-SPLIT-d | M | later | SPLIT-c | — | 25d Split the other Luau files over 800 lines |
| 26 | CM2-SLIM11 | L | later | launch | — | Protocol actions no code sends |
| 27 | CM2-UI-TPL | M | later | SPLIT-c | — | 22b Swarve UI pack add-on (template repo only) |
| 28 | CM2-R4 | S | later | Roblox definitions in CI | — | 32 Strict Luau types for `src/shared` |
| 29 | CM2-GAMEPAD | M | later | — | — | 33 Gamepad support |
| 30 | CM2-LANG | M | later | — | — | 34 In-game language switch |
| 31 | CM2-XSERVER | L | later | — | — | 35 Cross-server teammate matchmaking |
| 32 | CM2-G17 | S | owner | owner OK (paid) | — | 36 Season pass design |
| 33 | CM2-ROLLS | L | owner | owner decision | — | 37 Paid random rolls |
| 34 | CM2-47D1 | L | later | CM2-50 | — | 37a Confirm gamepass ownership before granting |
| 35 | CM2-LOC13 | S | later | launch, B5.5 | — | 37b Remaining auto-translation languages |
| 36 | CM2-TRAFFIC | L | owner | owner OK to schedule | — | 37c Customer cars on the village road |
| 37 | CM2-NPCSNAP | L | later | CM2-RC4 | — | 37d Customer snaps at the queue corner |
| 38 | CM2-V2-SPT | L | later | CM2-SUP, G9d | — | 38 Robux special trees orderable |
| 39 | CM2-V2-PDC | L | later | CM2-32/33 | — | 39 Premium decor works (+ MODEL) |
| 40 | CM2-V2-MOVE | M | later | CM2-G14 | — | 40 Move a display tree |
| 41 | CM2-V2-GIFT | L | owner | CM2-46, gift products | — | 44 Gift button in the shop |
| 42 | CM2-V2-QSKIP | M | later | CM2-G11 | — | 45 Skip a quest for 5 Robux |
| 43 | CM2-KID2b | L | later | KID2 | — | Server gate: supplier actions only at the lot computer (not in the launch order) |
Cut lines (owner 2026-12-02, DECISION_LOG "one release before the ad"): RC8 (tested cut `0d9c006`) and RC9 are dropped. **CM2-RC10** cut = code freeze Sun 2026-12-06 ~12:00 CET: hasseln stops picking and runs row 22 whatever row is next; ONB6WIN is mandatory; every row done and green by then is in it (December scope target: every row up to CM2-50 except `later` and `owner` rows); the rest ships after the ad (from Thu 2026-12-10 09:00 CET; 45c before 2026-12-13). No Part placeholder live (NET1 only with the NET2 art, a decoration only with its model). Parallel code sessions only with disjoint files and distinct schema numbers (NET1 26, DECO3 27, COCOA1 28, next free 29). 1st Advent cut (applied): 49T, SUPP, UI3H, UIP as post-launch updates.
Studio-Test ausstehend (CM2-HQFX FPS on/off and screenshots queued, CM2-LMTABS screenshots and phone queued, CM2-RADIO1 "RC10 live" by-ear and two-client checks queued, CM2-PEDS quality counts, screenshot and phone queued, CM2-45c panel screenshots queued, CM2-NET4 Land card, look and phone queued, CM2-NET3 Netter client card and phone queued, CM2-DECO3 crate UI with the mouse and phone queued, CM2-DECO1 open-panel UI checks, screenshot and phone queued, CM2-ONB7 screenshots and phone probe queued, CM2-ONB5 Studio readings queued, CM2-NET1 look screenshots, CM2-ADVART, CM2-ADVTILE and CM2-PLACEICONS readings and the CM2-45b screenshot queued; CM2-SKINRETRY removed 2026-12-02 (background retry 136/136 in the RC8 release check); desktop batch ran 2026-12-02, viewport 1564x730, smoke 13/13; many desktop readings need a studio hook for "bay with delivered trees" and window-size emulation; PC-22 resolved 2026-12-02; world screenshots BLOCKED, `screen_capture` renders the 3D world black; phone steps in the CM2-RC10 owner phone check (8); G18 after G18S): CM2-ADVART (all Studio readings), CM2-ADVTILE (all Studio readings), CM2-PLACEICONS (all Studio readings), CM2-45b (shop screenshot), CM2-45c (two shop screenshots), CM2-ONB4 (card screenshot BLOCKED, phone in RC10 check (8)), CM2-UIFIX1 (R3 remainder on screen; values PASS with panels hidden in the RC8 run), CM2-LMSTYLE-0 (phone only), CM2-LMSTYLE-a (phone only), CM2-LMSTYLE-b (phone only), CM2-LMSTYLE-c (phone only), CM2-UIHALF (phone and 1024x710 left), CM2-PLACEBAR, CM2-UICENTER, CM2-LMFIX, CM2-PCMENU (desktop PASS via CM2-UIFIX1, phone left), CM2-STORM (steps 3-5 and 86 PASS 2026-12-02, visual readings open), CM2-ONB6 (phone toast), CM2-NOLAYOUT (prompt open, key L), CM2-G18, CM2-VIBE1, CM2-RC4 residual, CM2-UICLIP, CM2-TUTHOOK (desktop, from SUPP (c)), CM2-14W (6-plot facing), CM2-VIBE5, CM2-43 (RC10 check (8)), CM2-UI1 (tablet), CM2-RAILSKIN, CM2-UIPOLISH, CM2-OFFERPOP, CM2-13D, CM2-KID3, CM2-KID3b, CM2-KID3c, CM2-SPAWNb, CM2-PLAQUE, CM2-UIREF-LM, CM2-UIREF-LMb, CM2-UIREF-LMc, CM2-UIREF-HUD, CM2-SAVESTAT, CM2-UIREF-ICONS, CM2-UIREF-ICONSb, CM2-UIREF-ICONS2, CM2-UIREF-ICONS3, CM2-HQART4, CM2-HQART3, CM2-HQART2, CM2-HQART1.
Recurring: CM2-SLIM before the first row when its due rule fires (backlog "Recurring task"); CM2-SLIM run 15 done 2026-12-02; the next run starts with the first `ready` row (rows 1-2 ready since 2026-12-03, agents pick the sounds; row 3 is ticked by row 2; CM2-35a, row 12, is in progress and finishes first); PC-gated rows run as soon as their PC entry is resolved.
