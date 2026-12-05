# Progress log

Older entries: one file per task or day in [archive/](archive/) named `PROGRESS_<first date>_to_<last date>[_<task ID>].md`, from 2026-11-19. Find an ID with `grep -rn <ID> docs/archive/`; read them only when a task needs that history.
Archive pointer lines of 2026-11-25 to 2026-12-04 (one per archived entry): [archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md](archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md) (CM2-SLIM run 19).
Entries of 2026-12-04 (CM2-SLIM run 19 to CM2-EVENTART Phase B, 7 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md](archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md) (CM2-SLIM run 21).

## 2026-12-05 CM2-GAMEPAD Amendment 2 reviewed (reviewer, branch `wip/CM2-GAMEPAD`, not on `main`; plan `docs/plans/CM2-GAMEPAD.md`)
- Fixes the Studio failures at 69169eb (client only, no remote, save or money change): B1/B2 a selection inside a light panel no longer blocks Tiles or TilesHint (`selectedInLight`, `selectionInLight()`); B3 edge jump of D-pad down after GUI navigation consumed it (settle 0.1 s); B4 `UiKit.actionTilesRect` anchors TilesHint on the visible tiles; B5 `GamepadNav.onModeChanged` drives the LayoutTile.
- Own decisions accepted as minor (task.spawn listeners, local names, key read before the processed check: no other binding changes, the key was only moved up).
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests=1612/1612 (plan expects 1612); 4 asserts in `GamepadFocus_Test`, 2 needles in `run.luau`.
- Studio: not run (wip branch); re-test of GP2b, Quests hint, hint position, LayoutTile plus smoke queued before the merge; 1920x1080 and real-controller checks moved to the RC10 live check (8).

## 2026-12-05 CM2-GAMEPAD merged with main and Amendment 2026-12-05 reviewed (reviewer, branch `wip/CM2-GAMEPAD`, not on `main`; plan `docs/plans/CM2-GAMEPAD.md`)
- `main` 09b950f merged into the branch (conflicts in StockingMode: gamepad aim via `PlaceGhost.lotHit(plot, GamepadNav.aimRay(), false)`, mouse path and PLACEGHOST hold kept; docs: main's side plus the branch entries); check after the merge PASS 1612/1612.
- Amendment (client only, no remote, save or money change): A1 DecorPlaceMode centre reticle with a gamepad aim branch; A2 BreakAreaMode skips `mouseOverGui` on a gamepad; A3 `ShortcutState.heldLight`, tiles reachable and TilesHint shown under a light panel; 2 assertions in `GamepadFocus_Test`, one `run.luau` needle. Own decisions (local `held`, a comment, line splits) accepted as minor.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests=1612/1612 (plan expects 1612).
- Studio: not run (wip branch); GP1, GP2, GP2b, GP3, GP3b, hints, GP4 queued in "Studio-Test ausstehend", needed before the merge to `main`.

## 2026-12-05 CM2-LAYOUT5 A3 and CM2-DECORPLACE A3 merged to main (reviewer, main; fast-forward `fix/layout5-a3` 9893bbc, pushed; branch kept on origin)
- Check after the merge: `lune run tools/check.luau` PASS stylua, selene, rojo, tests=1601/1601 (1599 + 2 A3 tests).
- Studio (re-test at 9893bbc, real mouse, run by the playtester): smoke + 92c 16/16 PASS. LAYOUT5 (c) real click on own decor with the player next to it: selected, pickKind Own, prompts off, no prompt in the way; (d) stand/radio click Fixed, layout stays open, no RadioPanel; expansion pad Ground; exit restores the prompts (RadioSpot works); Quests/Shop panels end at y 578 above the tile top 590, real tile click opens layout; Advent/Quests not clipped. DECORPLACE: crate-click guard PASS, real Place! click (lastConfirm button) placed at the held spot, ground clicks near the radio and on snow correct.
- FAIL: the real mouse from a green lot spot to the Place! button crosses red lot ground (LotGround/Board/fence strip), so the ghost ends red and Place! is disabled; filed as CM2-DECORPLACE-BARPATH (S). Also filed CM2-OFFERFIX (S, offer popup world click and clipped "From the shop" row), both before GAMEPAD.
- Not verified: the glow pulse looks faint on screen (values 0.23-0.72 read) and the phone touch: kept as RC10 live check (8) items; PLACEGHOST real-click items stay queued.
- Docs: A3 items marked PASS in "Studio-Test ausstehend"; index rows 5-6 added, rows renumbered, 56 rows.

## 2026-12-05 CM2-LAYOUT5 A3 + CM2-DECORPLACE A3 real-click and render fix (reviewer, branch fix/layout5-a3)
- Code reviewed against both amendments and the A3 test ruling: prompts held off only while Layout or DecorPlace holds a key (all exit sites release), pad counts as lot ground (fence, parking, HQ stay Fixed), `typeof` fix with `IsA("InputObject")`, ghost hover aims on lot ground only, light dialogs end above the tile row (LotManager excluded), glow 0.2/0.75/0 outline.
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1601/1601 (1599 + 2 A3 tests), after merging origin/main cff8bb7 (docs only).
- Studio: not run (no Studio in this run); the Studio steps of both A3 amendments stay in the render/real-click batch.

## 2026-12-05 CM2-DECORPLACE, CM2-PLACEGHOST and CM2-LAYOUT5 merged to main on hook evidence (reviewer, main; base-chat ruling, owner delegation 2026-12-05)
- Merges (no fast-forward, pushed): DECORPLACE 7be5c30 as 7d3da0e, PLACEGHOST 458375d as 9f0d0ea, LAYOUT5 0129752 as 40dc691. One conflict, at the LAYOUT5 merge: `docs/TEST_PLAN.md` (both sides kept) and `docs/plans/CM2-LAYOUT5.md` (branch version with Amendments 1 and 2). Backlog and index keep main's slimmed state.
- Check after each merge: `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1586/1586, 1590/1590, 1599/1599 (1577 + 8 DECORPLACE + 1 A2 + 4 PLACEGHOST + 9 LAYOUT5). `git diff origin/test/batch4 -- src tests` empty (main equals batch4 7bd0b5d except docs).
- Studio (hooks only, monitor off, earlier runs): batch3 846c561 DECORPLACE A1/A2 and PLACEGHOST logic and art PASS, runner 22/22; run d974984 DECORPLACE 9 PASS, bar hover FAIL fixed by A2 (logic verified, real hover pending); batch4 7bd0b5d runner 25/25, LAYOUT5 A2 PASS. BLOCKED: LAYOUT5 save-picker case (no hook). Not run: real clicks, touch, screenshots, phone 844x390.
- Studio: deferred (batch) as "Render/real-click batch on main" in "Studio-Test ausstehend" (LAYOUT5 real taps first); unchecked at Sun 2026-12-06 11:00 goes to the RC10 live check (8). Backlog: the three tasks ticked, index rows 1-3 removed (51 rows). DECISION_LOG: base-chat ruling.

## 2026-12-05 CM2-SLIM run 22 reviewed and committed (reviewer, main; tier S, standing plan `docs/plans/CM2-SLIM.md`; docs only)
- Review: only `docs/CLAUDE_BACKLOG.md` changed, plus the new archive `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05_SLIM22.md`; a line comparison of all 19 removed lines against the archive found 0 missing. "Für den Owner am PC" is byte-identical, the 54 open stubs, the open Studio items, Launch order and CM2-RC10 (49 mentions) are unchanged.
- Check: tests=1577/1577 as reported for the run (docs only, no code changed); open tasks 54 = index rows 54.
- Sizes: backlog 80,691 to 77,931 bytes. Studio: not run (docs only).

## 2026-12-05 CM2-RECEIPTCAP merged to main (reviewer, tier L, Studio PASS)
- Merge of `wip/CM2-RECEIPTCAP` (6cb2e3b, based on 7e1058c, trivial merge). `lune run tools/check.luau` on `main`: CHECK PASS (stylua, selene, rojo ok), tests 1577/1577.
- Studio (playtester, wip @ 6cb2e3b, hooks only): `SUMMARY mode=smoke steps=19 pass=19 fail=0 result=PASS` (02a, 03, 51, 51r, 52, 53, 102, 102r). Cash Rush 21600 + receipt = 23395 granted; at 57600 `NotProcessedYet` with boost, revision, cash and receipts unchanged, ledger pending, toast `shopReceiptWaitBoost` once; after `shopClearBoosts` the replay is granted once, a second replay is a no-op. VIP 20 -> `NotProcessedYet` + toast, 19 -> 20, replay no-op. 2 concurrent receipts both granted (VIP and boost). Cash packs, StarterPack, BoostRested unchanged; rejoin keeps 57600; `shopSetBoost` 57601 refused with BadArgument.
- BLOCKED: the red toast badge look (no rendering): in the RC10 live check (8). Roll-forward only (older build clamps boosts over 21600 s on load): noted in RC10 (f) and RELEASE_CHECKLIST B6b.

## 2026-12-05 CM2-RECEIPTCAP committed on wip/CM2-RECEIPTCAP (reviewer, tier L, Studio pending; not merged to main)
- Base `origin/main` 7e1058c. `lune run tools/check.luau`: CHECK PASS (stylua, selene, rojo ok), tests 1577/1577 (1570 + 7 as planned).
- Reviewed: `Purchases.fits` runs after `hasReceipt` and before any write; a refused receipt writes nothing (no save, no revision, ledger stays pending, `NotProcessedYet`, toast via `onRefused`). `apply` has no `math.min` left; BoostCashX2 grants in full up to `BoostHardCapSeconds` 57600 (validator and `normalize` bound; an old save <= 21600 loads); VIP refuses at 20 pending, +1 below; `grantReward` never lowers a paid boost. Cash, StarterPack, BoostRested and idempotency unchanged; schema 29; Studio hooks only in `StudioTestService`; toasts 7 and 6 words (en/de), error style in `WorldLabels`.
- Studio: not run (no Studio in this review). Queued in "Studio-Test ausstehend": smoke plus 51, 51r, 52, 53, 102, 102r before the merge.

## 2026-12-04 CM2-GAMEPAD reviewed and committed (reviewer, branch `wip/CM2-GAMEPAD`, not merged before RC10; plan `docs/plans/CM2-GAMEPAD.md`, tier M)
- New: `GamepadFocus` (shared rules and key maps), `GamepadNav` (client focus, B/D-pad, mode bindings, centre reticle, hints), 9 new headless tests; changed: UiKit, UiController, StockingMode, BreakAreaMode, DecorPlaceMode, LayoutMode, PlotPicker, 2 Localization keys. Client-only: no remote, save, money or server change.
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1528/1528 (1519 + 9; run by the reviewer in the worktree).
- Own decisions accepted (minor detail, local helpers and wiring inside the plan's files): `padKey` with an `(Enum.KeyCode :: any)` cast, `GamepadBar` also on LayoutMode, opt-out re-checked at each refocus, public `isGamepad()`, tray owner only when no window is open, `bindMode` sinks all states while nothing is selected, B on non-modal windows only clears the selection, key-name test patterns in the headless runner. The hint positions add `GetGuiInset()`; this needs a Studio look.
- Studio: not run (wip branch, Rojo blocked); GP1-GP4 queued in "Studio-Test ausstehend". Backlog status line and index row 23 set to `wip`; task not ticked.
- Proposed follow-up CM2-GAMEPAD2 (not filed): gamepad cursor for layout mode (the Layout tile is hidden on a gamepad until then).

## 2026-12-05 CM2-PLACEBAR-CLOSE and CM2-STORMPLUS committed, CM2-DECORBADGE Studio batch PASS (reviewer, main; all tier S)
- Commits on `main`: CM2-PLACEBAR-CLOSE 7e40d70 (client bar auto-close plus `Stocking.shouldAutoClose`), CM2-STORMPLUS in the next commit (storm values and `stormSnowRate`: q 1-3 light, 0 and 4-6 mid 160, 7+ 300). `lune run tools/check.luau`: PASS, tests 1551/1551 with both, and PLACEBAR-CLOSE alone.
- Studio (place 92354134900807, playtester, both changes synced): `SUMMARY mode=smoke steps=19 pass=19 fail=0 result=PASS` (smoke + 36/86/91/92/100).
- PLACEBAR-CLOSE: 2 trees, place 1 -> bar stays, "1 trees waiting"; place the last -> bar gone 0.83 s after the count hit 0, camera Custom, no ghost, no stale "This bay is empty now."; Row places the last 3 -> closes; Store works at a bay with 1 tree. "Empty bay shows the bar": N/A (an empty bay loses `SpeciesId` and its StockBay prompt is disabled, existing behaviour). Follow-up candidate: "1 trees waiting" is a plural on 1 (pre-existing).
- STORMPLUS: emitter rate follows `stormSnowRate` (160 at Automatic; 300 at quality 7+ BLOCKED, the tool cannot set it); `StormWind` in Effects at Volume 0.55, muted by effects volume 0; storm Density 0.57 (cap 0.6), Haze 4.2; after the end 0.25/1.2/0.02 restored. UNRESOLVED: the visual look (haze, flakes) is not visible in the screenshots; goes to the RC10 live check (8) as an owner look check with the phone frame time.
- CM2-DECORBADGE (73fb418) Studio batch PASS: desktop 10/10 gold pills with pulse; crate 6 Limited cells, 0 overlaps; phone 844x390 23 badges, 0 clipped, 0 overlaps (cosmetic: at 120 px cells the text wraps to 2 lines and "customers" touches the plate edge).
- Full run: not run (RC10's).

## 2026-12-05 CM2-DECORECON-a and CM2-PRICES merged to main and ticked (reviewer; DECORECON-a tier M, PRICES tier S)
- Merges on `main`: `wip/CM2-DECORECON-a` (87e94fd), `wip/CM2-PRICES` (9be89a7), clean; `lune run tools/check.luau` on `main`: PASS, tests 1548/1548.
- Studio (place 92354134900807, combined run on `test/predeploy-0105`, faster mode): `SUMMARY mode=smoke steps=17 pass=17 fail=0 skip=0 result=PASS` incl. 53 ("0 prompts"), 91, 100 ("12% after place and move; tip +$6 once"). Crate badge PASS (AdventSnowman: Limited pill top-left, "+1% customers" at the picture bottom, no overlap; Gift Pile +2 %, Pyramid +15 %).
- BLOCKED: decor shop cells (shop panel unreachable from the HUD) and phone 120 px cells (no emulation); to the RC10 live check (8).
- CM2-PRICES: client `ShopConfig` 49/19/79/199/499/699/9, Hot Cider 5, "6x" correct. The cards show the live Marketplace price (still 29/99/249/599/1499/10 until the Hub prices change at the RC10 publish): owner check after the Hub change, not a FAIL; Starter showed "Owned", its 49 not read.
- Full run: not run (owner speed decision, the one full run is CM2-RC10's).

## 2026-12-05 CM2-VIPID merged to main, CM2-PRICES committed on wip (reviewer; both tier S)
- CM2-VIPID: `wip/CM2-VIPID` (8552dff) merged to `main`; `lune run tools/check.luau` on `main`: PASS, tests 1545/1545. PC-45 resolved (Rojo live).
- Studio (place 92354134900807, playtester): combined run of 102, 37 and 22 `SUMMARY mode=smoke steps=15 pass=15 fail=0 result=PASS`, 102 `x1 vip=700 art=Art walk=5.2`; 22 and 37 PASS singly; full run aborted at the owner's request after step 101 with every step PASS up to it (01 1531/1531, 37, 53 with 0 prompts, 102), no FAIL; step 103 not seen (datamodel unreachable during the abort). Test-isolation note: step 102 alone failed once with `vipSpawn failed: NoStock`. Full regression: CM2-RC10 run (watch step 103).
- CM2-PRICES: committed on `wip/CM2-PRICES` (042d0d5), 7 prices 49/19/79/199/499/699/9, tests and RELEASE_CHECKLIST table updated; `bonusPercent` nil/nil/3/7/103, `bestValueKey` CashMountain, `starterMultiple` 6 covered by tests; check PASS, tests 1545/1545. Studio: not run (smoke, step 53 and the shop cards 49/19/79/199/499/699/9 and "6x" open); not ticked, not on `main`.

## 2026-12-05 CM2-SLIM run 20 reviewed and committed (reviewer, main; tier S, standing plan `docs/plans/CM2-SLIM.md`; docs only)
- Review: only `docs/CLAUDE_BACKLOG.md` and `docs/DECISION_LOG.md` changed, plus 2 new archives; a line comparison of all removed lines against the archives found 0 missing (114 decision log, 5 backlog); no owner entry moved, the 18 moved entries are engineering and planner rulings of 2026-12-03 with a pointer section left behind.
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests=1548/1548; open tasks 47 = index rows 47.
- Sizes: backlog 80,741 to ~73.3 KB, decision log 89,204 to 71,288 bytes (still over the 60 KB budget; the 2026-12-03 owner entries, ~33 KB, can move once the planner rules them superseded). Read text per task 150,243 to 142,698 bytes. Studio: not run (docs only).

## 2026-12-05 CM2-DECORBADGE reviewed and committed (reviewer, main; tier S, plan `docs/plans/CM2-DECORBADGE.md`; client UI only)
- Review: diff touches only `src/shared/UiTheme.lua` (`DecorBadge`, `decorBadgeSkin`), `src/client/DecorBadge.lua` (glow, gold plate with outline and gradient, outlined text, pulse off under reduced motion, tween cancelled on `Destroying`) and 2 tests in `UiTheme_Test.lua`; no new string, no server, save, money or remote change. Implementer's own decisions (helper names `addCorner` and `applySkin`, `BorderSizePixel` 0, parent after children, no tween at all under reduced motion) are minor details.
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests=1550/1550 (plan: 1548 + 2); `ui_assets` check ok. Known, outside the plan: `tests/tools/ui_assets.luau` "art pieces are required" expects 138 pieces vs 152 in the manifest (not touched).
- Studio: deferred (batch); steps 1-3 (desktop shop cells, crate vs Limited pill by `AbsolutePosition`, phone 844x390 text fit) are in "Studio-Test ausstehend"; task not ticked, index row 2 stays `wip`. RC10 live check (8) DECORECON-a item now says "gold" badge.

## 2026-12-05 CM2-TUT5 and CM2-CHECKOUTCARRY merged to main (reviewer, main; plans `docs/plans/CM2-TUT5.md` and `docs/plans/CM2-CHECKOUTCARRY.md`, tier L each)
- Merges, no conflicts: `wip/CM2-TUT5` 3452403 as c124120, `wip/CM2-CHECKOUTCARRY` efe33e3 as 34cc030; both pushed to `origin/main` one after the other.
- Checks: `lune run tools/check.luau` PASS after each merge: stylua, selene, rojo, tests=1562/1562 after TUT5 (1551 + 11), tests=1570/1570 after CHECKOUTCARRY (+ 8).
- Studio (batch2 on `test/batch2` @ 6246794 = main + DECORPLACE + LAYOUT5 + TUT5 + CHECKOUTCARRY, playtester, 2026-12-05 ~04:00-05:00 CET): runner smoke 32/32 PASS. No frames rendered (client RenderStepped 0/s; `screen_capture` and `user_mouse_input` timed out), so hooks only, no screenshots, no real clicks.
- CHECKOUTCARRY steps 1-4 PASS (41b: tree in hand at load +$0, full hands put the tree at the counter spot, hold; fresh-save checkout by hook; switch-off run 16/16). Screenshot BLOCKED.
- TUT5 runners 54, 55, 80, 85, 90 PASS (54 also with the carry switch off); fresh-save run by hook PASS (Order with arrow on the computer, goal card hidden, then to Done "You did it! Great job!"); skip, mid-tutorial resume and bus held until Done PASS. BLOCKED: <= 3:00 timing, phone, screenshots.
- Flake: step 41 failed once in a separate setup pass ("visit:281 not CheckingOut within 15 s (Queued)"), passed in 4 other runs. Observation: the goal card stayed hidden 12 s after Done until `goalcard settle` (missing frames or a real bug): owner check in the RC10 live check (8) and a re-check in the next rendering batch.
- Backlog: both tasks ticked, index rows 4-5 removed (54 rows); residuals in "Studio-Test ausstehend"; PC-12 and 49T now time the TUT5 tutorial. DECORPLACE and LAYOUT5 are not merged yet (only on `test/batch2`).

## 2026-12-05 CM2-SLIM run 21 reviewed and committed (reviewer, main; tier S, standing plan `docs/plans/CM2-SLIM.md` with Amendment 1; docs only)
- Review: only `docs/CLAUDE_BACKLOG.md` changed plus 2 new archives (`BACKLOG_DONE_2026-12-04_to_2026-12-05_SLIM21.md`, `BACKLOG_OPEN_2026-12-05_SLIM21.md`, the latter binding for the DECORPLACE, LAYOUT5 and PLACEGHOST stubs). All 59 removed lines were found verbatim in the two archives; "Für den Owner am PC", the open PC entries, CM2-RC10 and Launch order item 3 are unchanged. No DECISION_LOG entry moved (no 2026-12-03 owner entry wholly superseded).
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests=1570/1570; open tasks 54 = index rows 54. Studio: not run (docs only).
- Sizes: backlog 97,774 to 79,547 B; decision log 82,397 B unchanged (over the 60 KB budget, ruling recorded); PROGRESS 19,982 to 9,566 B (7 entries of 2026-12-04 moved to `archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md`). Read text per task (CLAUDE.md 8,062 + backlog + constant 61,440 log tail) 167,276 to 149,049 B.

## 2026-12-05 CM2-DECORPLACE-BARPATH and CM2-OFFERFIX committed (reviewer, main; tier S, no plan, backlog entries; Studio-tested by the caller)
- Commits: 0d20a49 (BARPATH: DecorPlaceMode hover rule, pure helper `PlacePointer.hoverMoves`, tests; the helper file is outside the entry's file list, needed for a headless test, accepted), 16b47dd (OFFERFIX: `ModalCoordinator.outsideAction` closes "Offer", popup without garland). No schema, money, inventory or remote change.
- Check each alone: BARPATH PASS stylua, selene, rojo, tests=1602/1602; OFFERFIX (on the parent of 0d20a49) PASS tests=1602/1602; both together PASS tests=1603/1603.
- Studio (real mouse, 2026-12-05): smoke 13/13 PASS. BARPATH PASS: a sweep across the red keep-clear strip onto Place! keeps valid true, placeActive true; a real Place! click confirms ("button") at the held green spot; a real click on red moves the ghost, shows the reason and disables Place!; green to green moves; a held red follows the hover. OFFERFIX PASS: a 30 px drag keeps the popup; a real world click hides it and the ActionTiles return; "From the shop" row unclipped (TextFits true); tiles hidden while open.
- Observation (minor follow-up, not a task): OfferState stays "Shown" after `hide()` (no state is set); look at it when OfferPopup is next touched.
- Backlog: both ticked, index rows 5-6 removed (54 rows), merge chain step (0b) done; the PLACEGHOST and glow/phone items stay queued.
