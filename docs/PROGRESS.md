# Progress log

Older entries: one file per task or day in [archive/](archive/) named `PROGRESS_<first date>_to_<last date>[_<task ID>].md`, from 2026-11-19. Find an ID with `grep -rn <ID> docs/archive/`; read them only when a task needs that history.
Archive pointer lines of 2026-11-25 to 2026-12-04 (one per archived entry): [archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md](archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md) (CM2-SLIM run 19).
Entries of 2026-12-04 (CM2-SLIM run 19 to CM2-EVENTART Phase B, 7 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md](archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md) (CM2-SLIM run 21).

## 2026-12-05 CM2-V2-SPT-ID committed on wip/CM2-V2-SPT (reviewer, tier S, Studio pending; not merged to main)
- TreeFrostcrown 3740076988 and TreeHollyberry 3740077120 entered in `ShopConfig.CREATED_IDS` (checked byte-exact); no other product, no other src change; tests, step 53 (15 live, 13 ComingSoon), step 51s probe (EventTreeCandlelight), RELEASE_CHECKLIST and TEST_PLAN follow.
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1616/1616.
- Studio: deferred (batch), with CM2-V2-SPT (steps 51s, 51r, 52, 53, 64). Not run.
- Enabling on main waits for the owner's direct confirmation of the 6 products; branch only.

## 2026-12-05 CM2-V2-SPT committed on wip/CM2-V2-SPT (reviewer, tier L, Studio pending; not merged to main)
- Branch = wip/CM2-FIRSMALL-B d68bd33 + origin/main cff8bb7 (merge commit 4b15ded, then the implementation). Plan docs/plans/CM2-V2-SPT.md with Amendment 1.
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1616/1616 (plan figure after Amendment 1).
- Reviewed: per-player ledger unlock only (`unlocks[productKey]`), save records receipt and owned +1, SCHEMA_VERSION 29 and LEDGER_VERSION 1 unchanged, receipt order unchanged, IDs 0 stay "Coming soon" (`ready = id > 0`), `placeCart` re-checks (SpecialLocked), specials excluded from recommend, customer cycle and Lot Manager, texts per A1, R1-R6 PROVISIONAL in DECISION_LOG, Studio hooks only in StudioTestService (plus ForTest helpers).
- Studio: deferred (batch): steps 51s, 51r, 52, 53, 64 with FIRSMALL-B in "Studio-Test ausstehend" (RC10 merge chain wip branches). Not run.
- No product created or enabled; IDs follow with CM2-V2-SPT-ID after the owner's direct OK.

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

## 2026-12-04 CM2-FIRSMALL-B source reviewed and committed (reviewer, branch `wip/CM2-FIRSMALL-B`, not merged; plan `docs/plans/CM2-FIRSMALL-B.md`, tier MODEL, art lane, offline only)
- Models (modeler): `Trees/{FrostcrownFir,HollyberrySpruce}/{Small,Medium}`, `tree_common.py` per-size special classes (H/R 6.24/2.02 and 8.32/2.66, tiers 8/9); Large inputs unchanged. Tris/MeshParts: FF Small 950/7, FF Medium 1054/7, HS Small 1370/6, HS Medium 1456/6 (limit 1600/7), all `CM2_KIT_OK`.
- Provenance: original, cm2 kit (`tree_common.py`), 2026-12-04, source only, upload pending (owner batch after the freeze). `asset.json` version 1, upload null; no `.rbxm`, `src` or `tests` change.
- Checks: `art.luau verify` 137 integrated, 4 pending, 0 failed (modeler); `tools/check.luau` PASS, tests=1519/1519 (reviewer, branch from aad3814); modeler self-review PASS.
- Studio: not needed (model source only); upload L1 pending after the freeze.
- Task not ticked: open L1 (owner upload of 4 models after the freeze, then verify 141 integrated), L2 (merge with CM2-V2-SPT, step 64 still PASS).

## 2026-12-05 CM2-FIRSMALL-B L1 done, PC-42 uploaded by the owner (reviewer, branch `wip/CM2-FIRSMALL-B`, not merged)
- Upload: 4 models, version 2, `.rbxm` plus `upload` blocks committed (FrostcrownFir Small 131738623911380, Medium 100305465728785; HollyberrySpruce Small 88239438910010, Medium 95287043361188); IDs recorded in `docs/MODEL_INTEGRATION.md`.
- Checks: `art.luau verify release.rbxlx` 141 integrated, 0 pending, 0 failed; `tools/check.luau` PASS, tests=1519/1519.
- Studio: not run (no Studio; the models only matter once V2-SPT puts the specials on sale).
- Open: L2 (merge with CM2-V2-SPT, step 64 PASS). Backlog and index updated on this branch; the `main` PC-42 entry is removed at the merge. PROGRESS archive step (over 20 KB) left to the merge to avoid a conflict with `main`.
