# Progress log

Older entries: one file per task or day in [archive/](archive/) named `PROGRESS_<first date>_to_<last date>[_<task ID>].md`, from 2026-11-19. Find an ID with `grep -rn <ID> docs/archive/`; read them only when a task needs that history.
Archive pointer lines of 2026-11-25 to 2026-12-04 (one per archived entry): [archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md](archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md) (CM2-SLIM run 19).

## 2026-12-05 CM2-SEASON2-b2a Winter goods 9-12 built (modeler, wip/CM2-SEASON2; tier MODEL, quality A, post-ad, not committed)
- New: `assets/art/source/Goods/{WinterJacket,Toboggan,SkiSet,Snowboard}/{build.py,asset.json,model.blend}`, 12 previews in `assets/art/previews/Goods/`; MODEL_INTEGRATION "Goods art (CM2-SEASON2-b1)" b2a lines. ArtPalette untouched; no Neon.
- `CM2_KIT_OK` (final, with the ribbon): WinterJacket 880 tris / 8 MP, Toboggan 680 / 7, SkiSet 1064 / 8, Snowboard 844 / 7 (without the ribbon 688 / 488 / 872 / 652); Toboggan above the 600 floor without its fallback. All inside the plan envelopes, max horizontal radius 1.19 / 1.67 / 1.82 / 1.48 (limit 2.6); `TreeBase` at the origin, one `COL_Body` each, `WrapOverlay__WrapRibbon` in each export report; export PASS for all four; island read-back: 0 floating parts.
- Render rounds: 2 each. WinterJacket: pocket zips turned onto the body faces (they hung in front of the 8-sided body); all four: ribbon bands sized to embed 0.01 (read-back showed 0.01-0.03 slits or bare touching). README checklist 1-7 PASS on the final renders.
- `rojo build release.project.json` + `art.luau verify release.rbxlx`: 137 integrated, 12 pending (goods 1-12, BLOCKED until the PC upload), 0 failed; `lune run tools/check.luau`: CHECK PASS, tests 1591/1591 (unchanged). Studio: not run (plan: none before the upload).

## 2026-12-05 CM2-SEASON2-b1b Winter goods 5-8 built (modeler, wip/CM2-SEASON2; tier MODEL, quality A, post-ad, not committed)
- New: `assets/art/source/Goods/{KnitMittens,SnowBoots,IceSkates,Snowshoes}/{build.py,asset.json,model.blend}`, 12 previews in `assets/art/previews/Goods/`; MODEL_INTEGRATION "Goods art (CM2-SEASON2-b1)" b1b lines.
- `CM2_KIT_OK` (final, with the ribbon): KnitMittens 1268 tris / 8 MP, SnowBoots 1000 / 8, IceSkates 1164 / 8, Snowshoes 876 / 6 (without the ribbon 1076 / 808 / 972 / 684). All inside the plan envelopes, max horizontal radius 1.95 / 2.05 / 1.66 / 1.42 (limit 2.6); `TreeBase` at the origin, one `COL_Body` each, `WrapOverlay__WrapRibbon` in each export report; export PASS for all four; island read-back: 0 floating parts.
- Render rounds: KnitMittens 1, SnowBoots 1, IceSkates 1, Snowshoes 2 (read-back gaps: post cap 0.16 high at z 4.775, shoes at y 0.30 / 0.20 so they lean on the post and each other). README checklist 1-7 PASS on the final renders.
- `rojo build release.project.json` + `art.luau verify release.rbxlx`: 137 integrated, 8 pending (all eight goods, BLOCKED until the PC upload), 0 failed; `lune run tools/check.luau`: CHECK PASS, tests 1591/1591 (unchanged). Studio: not run (plan: none before the upload).

## 2026-12-05 CM2-SEASON2-b1a Winter goods 1-4 built (modeler, wip/CM2-SEASON2; tier MODEL, quality A, post-ad, not committed)
- New: `assets/art/source/Goods/{FirewoodBundle,WoolScarf,SnowShovel,WoodenSled}/{build.py,asset.json,model.blend}`, 12 previews in `assets/art/previews/Goods/`; `ArtPalette` keys `WoolBlue`, `WrapRibbon`; MODEL_INTEGRATION "Goods art (CM2-SEASON2-b1)".
- `CM2_KIT_OK` (final, with the ribbon): FirewoodBundle 1232 tris / 7 MP, WoolScarf 1160 / 8, SnowShovel 1104 / 7, WoodenSled 860 / 6 (without the ribbon 1040 / 968 / 912 / 668). All inside the plan envelopes, max horizontal radius 2.30 / 1.54 / 1.75 / 1.68 (limit 2.6); `TreeBase` at the origin, one `COL_Body` each; export PASS for all four.
- Render rounds: FirewoodBundle 2 (7-sided logs left gaps to the base and between rows: r 0.42 circumradius, ends 0.33), WoolScarf 2 (green strip slit: 0.40 wide), SnowShovel 1, WoodenSled 2 (slats-to-rails slit: rails y 0.04). README checklist 1-7 PASS on the final renders; no floating parts.
- `rojo build release.project.json` + `art.luau verify release.rbxlx`: 137 integrated, 4 pending (the new goods, BLOCKED until the PC upload), 0 failed; `lune run tools/check.luau`: CHECK PASS, tests 1591/1591 (unchanged). Studio: not run (plan: none before the upload).

## 2026-12-05 CM2-SEASON2-a committed on wip/CM2-SEASON2 (reviewer; tier L, post-ad, not merged)
- Plan steps 1-9 done: `MarketSeason`, `MarketGoods`, `LocalizationWinter` (new), call-site swaps, season publisher in `main.server` (os.time, force only through the Studio hook `marketSeason`), step 106 SEASON_FLIP registered.
- `lune run tools/check.luau`: CHECK PASS (stylua, selene, rojo ok), headless tests 1591/1591 (plan: 1570 + 21).
- Review: `WinterEnabled = false`, Windows[2] = 1798243200, schema stays 29, no remote or saved field, `Protocol.lua` untouched; with the season Christmas every swapped call site returns today's values (WorldService, StockingMode, NetLook guards, labels, icons, PricingView, LotStatsView).
- Studio: not run (deferred to the batch after the merge; queued in "Studio-Test ausstehend", step 106).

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

## 2026-12-04 CM2-SLIM run 19 reviewed and committed (reviewer, main; tier S, docs only, standing plan `docs/plans/CM2-SLIM.md`, done by the planner)
- Sizes: `CLAUDE_BACKLOG.md` 100,192 -> 79,019 bytes, `PROGRESS.md` 26,120 -> 9,076, `BACKLOG_LATER.md` 59,183 -> 64,462 (appended post-ad row text), `DECISION_LOG.md` unchanged at 89,204 (the archive-window rule kept every entry; it can lose about 21 KB from 2026-12-05). New archives: `BACKLOG_DONE_2026-12-04_SLIM19.md`, `PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md` (77 pointer lines, moved verbatim).
- Checks: docs only (no src, tests, tools, assets); every removed line over 60 characters of the three files found verbatim in an archive, `BACKLOG_LATER.md` or the new text (the 77 pointer lines in the new pointer file); open `[ ] **` set unchanged, 51 entries = 51 index rows; sections "Für den Owner am PC" (11 PC entries), "Studio-Test ausstehend", Launch order, CM2-RC10 and the must-haves EVENTART, VIPID, PRICES, DECORECON-a still read in full; sample IDs (CM2-NPCSNAP, CM2-V2-PDC, PC-33, CM2-UIREF-LM, CM2-BREAKART2) still found by `grep -rl docs`. `tools/check.luau` not run (no code change).
- Studio: not applicable (docs only).

## 2026-12-04 CM2-50 full Studio regression at 89a8a04 (reviewer, main; docs only; src and tests identical to 08b3e61)
- Studio a854a9ef, real Rojo sync verified: `SUMMARY mode=full steps=111 pass=110 fail=1 skip=0 seconds=2683`. Steps 101 (`arrive=14.4 min=10.50`), 102 (`x1 vip=2100 walk=5.4`) and 103 (`alight=41.8 sale=25.6 board=41.6`) PASS: the bus fix (0230398, 89a8a04) holds in the full run; the previous full run at 8ffc1e2 was 110/111 with 103 as the only FAIL.
- Only FAIL: `37 NPC_WALK | visit:3 snapped 1 time(s): visit:3 WalkingToCar@(15.1,32.7)->(17.0,33.0)`. Step 37 solo at 08b3e61: 3 runs of `only {"37"}` all PASS (14/14 each; 134 s, 139 s, 165 s), 0/3 snaps. So the snap is the known flake (CM2-NPCSNAP, `later`), second sighting in a full run (first: 781fdde, (14.8,32.7)->(17.0,33.0)); ruling (base chat, owner): CM2-NPCSNAP is not pulled before the freeze.
- Console: `[ChristmasMarket2] decor tip hook failed for personal:42: ... CompanyDecorVisit_Test:227: hook broke` is intentional: the unit case installs a throwing `setDecorTipHandler` and expects the tip still credited (`tests/studio/Cases/CompanyDecorVisit_Test.lua`, `error("hook broke")`). Also the known Studio-only `[UiSkins] ... TimedOut` line and the expected SessionLocked line in step 28.
- CM2-50 not ticked (the acceptance names the release commit): status 110/111, only the known step 37 flake (0/3 solo); CM2-RC10 repeats the full run on the release commit at the freeze.

## 2026-12-04 CM2-SLIM run 18 reviewed and committed (reviewer, main; tier S, docs only, standing plan `docs/plans/CM2-SLIM.md`)
- Sizes: `CLAUDE_BACKLOG.md` 153,239 -> 79,008 bytes, `DECISION_LOG.md` 90,441 -> 74,966, `BACKLOG_LATER.md` 47,736 (appended: BREAKART2, FIRSMALL-B, GROUPXFER). New archives: `BACKLOG_DONE_2026-12-04_SLIM18.md`, `DECISION_LOG_2026-12-02.md`, `DECISION_LOG_2026-12-02_owner.md`.
- Checks: `git diff --stat` docs only (no src, tests, tools, assets); all 129 backlog and 59 decision-log removed lines over 60 characters found verbatim in an archive or BACKLOG_LATER; all 268 CM2-/PC- IDs of the old files still found by `grep -rn docs/`; open `[ ] **` set identical, 39 entries = 39 index rows. `tools/check.luau` CHECK PASS, tests=1532/1532.
- Own decision accepted: the owner's Hub steps in the "Für dich am PC" header point to `RELEASE_CHECKLIST.md` B7, which lists all four (delete API key, archive duplicate, devices, under-16 access).
- Next SLIM run: `BACKLOG_LATER.md` at 47.7 KB is a candidate. Studio: not applicable (docs only).

## 2026-12-04 CM2-LAYOUTFIX reviewed and committed (reviewer, main; plan `docs/plans/CM2-LAYOUTFIX.md` with Amendments 1-3, tier L)
- Cause: `UiKit.ensureRail` set `ActionTiles.Interactable = false`, which disabled the Layout and Decorate tiles for real clicks (the `press` hook bypassed it). F1 removes it; F2 removes the L key and the bar's Q (owner decision d); F4' Studio probe (`lastPress`, `guiAt`, `tileClicks`, `doneClicks`, `restoredType`). F3 and F5 dropped (Amendments 2-3).
- Own decisions accepted: private `lastGuiAt` and `tileClicks`, probe records game-processed presses too, label "press carry" kept, `actions` table type `(input: InputObject?) -> ()`.
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1533/1533 (re-run by the reviewer).
- Studio (real clicks at GUI coordinates, Amendment 2): 92c hold 16/16 and smoke 13/13 PASS; tile click opens layout (Overhead), Done closes (Idle, Custom, `moveOff` false, zoom unchanged); decor click then press-drag PASS; walking after Done, empty click and Decorate tile PASS; 10 open/close cycles clean. R1 (tile, Done: `tileClicks` 1, `doneClicks` 1, Custom), R2 (death while open) and R3 (`layout settle`) PASS. No `[ChristmasMarket2]` errors.
- Not run, per Amendment 3: plan steps 4-5 (Cocoa Machine real click, display tree and netting machine; code unchanged), step 2 L key (headless needles cover it), phone; in the RC10 live check (8) via "Studio-Test ausstehend". The first Scriptable readings after Done were a Studio MCP tool artifact (plan Amendment 3), not a code defect.
- Backlog: CM2-LAYOUTFIX ticked, index row 1 removed (rows renumbered, 39). PROGRESS archived first (CM2-G17 entry).

## 2026-12-04 CM2-ANALYTICSBARS reviewed and committed (reviewer, main; tier S, no plan, backlog entry)
- Review: client chart only (`AnalyticsCharts.lua`) plus the pure layout in `LotStatsView.lua` (outside the entry's file hint, but it computes the bar boxes); no schema, money, inventory or remote change; no new strings; own decisions (pixel values, UiKit colours, parameter rename) are minor.
- Change: new pure `LotStatsView.barSlot` (fixed slot of W/count, bar 0.6 slot capped 56 px / 36 compact, zero stub 4 / 3 px), 2 px baseline in `chartsLayout`, rounded bars with gradient, today (last bar) gold, others pine, value on top.
- Check: `lune run tools/check.luau` PASS, stylua, selene, rojo ok, tests=1534/1534 (new test: 3 slots incl. a zero day, heights scaled, baseline, width cap).
- Studio: deferred (batch), queued in "Studio-Test ausstehend"; runs with the next CM2-NETSELF playtest; phone 844x390 in the RC10 phone check (8). Not run: no Studio readings, no ui_scan (needs Studio).
- Backlog: CM2-ANALYTICSBARS ticked, index row 4 removed (rows renumbered, 49). PROGRESS archived first (CM2-BREAKART2 entry).

## 2026-12-04 CM2-ADVREVEAL reviewed and committed (reviewer, main; plan `docs/plans/CM2-ADVREVEAL.md`, tier M)
- Review: only the 5 plan files changed (UiTheme, Localization, AdventReveal, AdventPanel, UiTheme_Test) plus the plan; client only, no server, remote, save or schema change; the legacy path stays behind `kidStyle = false`; FX pieces `Active = false`, `close()` clears FX and cancels tweens; own decisions are minor. Fixed the stale header comment of AdventReveal.lua.
- Check: `lune run tools/check.luau` PASS, stylua, selene, rojo ok, tests=1536/1536 (1534 + 2 as planned).
- Studio (playtester, desktop 1564x730, smoke 13/13, no [ChristmasMarket2] errors): `advreveal 1` rolls to "+$500!", fx 24 then 0 by 1.35 s; doors 2, 4 ("x2 CASH!" with badge, coins), 5, 6 ("MEGA GIFT!", 2 extras) PASS; tap closes (fx 0); 3 quick opens leave 0 FX; `adventrow 4` and `adventrow 1` PASS, row inside the footer clear of Close. Phone 844x390: not run, in the RC10 phone check (8).
- Studio CM2-ANALYTICSBARS (same batch, PASS): 7 days evenly spaced with gold today and baseline; Today one centred 56 px bar; All time 15 slots with first and last label; reopening keeps 314 children. Not seen: the zero-day stub with "0" (no zero day in the save; headless test covers it) and the phone view, both moved to the RC10 live check (8).
- Backlog: CM2-ADVREVEAL ticked, index row 3 removed (rows renumbered, 48); ANALYTICSBARS queue entry replaced by its residual. PROGRESS archived first (CM2-VIP entry).

## 2026-12-04 CM2-NETSELF reviewed and committed (reviewer, main; plan `docs/plans/CM2-NETSELF.md` with Amendment A1, tier L, code 37ca152)
- Review: only the plan's files plus the DECISION_LOG rulings (R1-R5, A1); switch `Netting.SelfNetElectric` (off = today); server validation unchanged except the staff guard and `netMethod` by machine; no schema change, no new remote; the Netter and Lot Worker keep the rack path. Diagnosis step D has no separate record; the A1 probe proved the cause.
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests=1543/1543 (full tree; plan baseline +4).
- Studio run 1 (before A1): full 112/112 PASS (94b by hook), P3 switch off PASS; real hold FAILED: client `NetTree.Enabled` false. Cause (A1): weak-keyed `netPrompts` in `WorldLabels.client.lua`, prompts GC-dropped (a NET1 bug, likely the owner's complaint); fixed with a strong, pruned registry.
- Studio run 2 (after A1): smoke 13/13; P1 (94, 94b) PASS "manual and electric self-net ok, bonus $17, Netter loaded #3121 via the rack"; P2 probe at ready + 20 s: NetProbeReason ok, NetProbeEnabled true, Tracked 6, Untracked 0, client `NetTree.Enabled` true.
- BLOCKED: the real-input hold (the prompt frame stayed at 0,0, the camera moved, the screen capture showed no 3D view, one 2.6 s E keyDown did nothing; the tool's key input did not reach the game before either). Inconclusive, not a game FAIL; P3 not rerun after A1 (server code unchanged). NOT claimed: a real hold passed.
- The owner is asked to try netting by real hold himself in Studio (manual and electric machine); residual filed in CM2-RC10 live check (8).
- Backlog: CM2-NETSELF ticked, index row 2 removed (rows renumbered, 47). PROGRESS archived first (CM2-BUS A1 entry, 8f4ff1c).

## 2026-12-04 CM2-EVENTART Phase B reviewed and committed (reviewer, main; plan `docs/plans/CM2-EVENTART.md`, tier M; Phase A cut dd06b59)
- Review: only the plan's files (UiAssets, UiTheme, UiKit `HeaderIcon` override, EventShopPanel, CommunityPopup, WorldLabels toast) plus `uploads.json` (owner's PC-43, 6 `imageId`); client only, no remote, save or text change; every branch falls back to today's look. Own decisions (private helper names, UiAssets_Test art count 55 -> 59, x offset 0 without art, `message.key` to showToast, `VipBadge.Image = ""` while hidden) are minor.
- Checks, run with the 4 CM2-VIPID paths stashed (restored byte-identical): `lune run tools/check.luau` PASS stylua, selene, rojo, tests=1543/1543 (1540 + 3); `ui_assets.luau check` ok, 152 pieces.
- Studio run 1 (B1-B5, desktop 1564x730): header Advent1-4 `HeaderIcon` eventadvent1-4 with each art; pack row Picture 52x52 at (0,0), Name/Info at x=60; community pop-up Picture 56x56 left of Body, TextFits true; captures clean; no [UiSkins] failure.
- Studio run 2 (B6): `vipArrived` toast shows VipBadge (art_vip_guest, a top hat; the cane is not visible at toast size), sage and error badges hidden; a non-VIP toast brings the sage badge back; an error toast shows ErrorBadge. Toasts were injected via `Remotes.Notify`: client rendering tested, not the natural trigger.
- Full Studio run with CM2-VIPID also in the tree: 109/112 PASS; failures 102 VIP_GUEST, 37 NPC_WALK, 22 LEAK_CHECK (a leftover VipWaiting customer), all traced to the VIPID change (not in this commit; it goes back to planning). Before VIPID the full run was 112/112.
- Not run: phone 844x390 and the natural `vipArrived` toast, both in the CM2-RC10 live check (8) residual. The garland over the community pop-up title predates Phase B.
- Backlog: CM2-EVENTART ticked, PC-43 moved to Erledigt, index row 1 removed (rows renumbered, 50).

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
