# Progress log

Older entries: one file per task or day in [archive/](archive/) named `PROGRESS_<first date>_to_<last date>[_<task ID>].md`, from 2026-11-19. Find an ID with `grep -rn <ID> docs/archive/`; read them only when a task needs that history.
Archive pointer lines of 2026-11-25 to 2026-12-04 (one per archived entry): [archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md](archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md) (CM2-SLIM run 19).
Entries of 2026-12-04 (CM2-SLIM run 19 to CM2-EVENTART Phase B, 7 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md](archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md) (CM2-SLIM run 21).
Entries of 2026-12-04 to 2026-12-05 (CM2-EVENTROBUX committed to CM2-32/33b merged with G9d-b, 14 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-05_SAVETOL-A2.md](archive/PROGRESS_2026-12-04_to_2026-12-05_SAVETOL-A2.md) (CM2-SAVETOLERANT Amendment 2).
Entries of 2026-12-05 (CM2-RECEIPTCAP to CM2-TUT5/CHECKOUTCARRY, 17 entries, verbatim): [archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md](archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md) (reviewer, size rule 20 KB).
Entries of 2026-12-05 and 2026-12-04 from the CM2-RECEIPTCAP/DECORECON-b era and older (verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md)
Entries of 2026-12-04 and 2026-12-05 from CM2-GAMEPAD to the CM2-GAMEPAD merge (verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_SHOPAPPEAL-a-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_SHOPAPPEAL-a-move.md)
Entries of 2026-12-04 and 2026-12-05 from CM2-GAMEPAD (12-05 review) and older (16 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_FULLFIX-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_FULLFIX-move.md)
Entries of 2026-12-05 from the 32/33b merge into REBIRTH, SHOPAPPEAL-a, the RC10 batch, G9d-b, FULLFIX, ROBUXID, EVENTROBUX-m, SPT-MERGE and SAVETOLERANT (14 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-05_to_2026-12-05_REBIRTH-move.md](archive/PROGRESS_2026-12-05_to_2026-12-05_REBIRTH-move.md)
Archived 2026-12-04 to 2026-12-05 (SEASON2-a, PLACEBAR-CLOSE, DECORECON-a, SLIM run 19, CM2-50 and older of that window): [archive/PROGRESS_2026-12-04_to_2026-12-05_RC10-window.md](archive/PROGRESS_2026-12-04_to_2026-12-05_RC10-window.md).
Entries of 2026-12-05 (CM2-SHOPAPPEAL-a to CM2-SAVETOLERANT Amendment 2, 12 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-05_to_2026-12-05_SHOPAPPEAL-b-A3move.md](archive/PROGRESS_2026-12-05_to_2026-12-05_SHOPAPPEAL-b-A3move.md)
Entries of 2026-12-05 (CM2-SEASON2-m2 to CM2-SHOPART15 Phase B, 18 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-05_to_2026-12-05_SEASON2-merge-move.md](archive/PROGRESS_2026-12-05_to_2026-12-05_SEASON2-merge-move.md)

## 2026-12-06 CM2-POLISH Amendment 2: RC10 fixes F1-F6 (reviewer, tier M, client only; plan docs/plans/CM2-POLISH.md Amendment 2)
- F1 MarketSeason.current reads the ReplicatedStorage attribute on each call (no cache; call sites are per-event or per-refresh, a GetAttribute is cheap); F2 live Event Robux row shows Buy and only opens Shop > Event (no prompt, no purchase); F3 cash-locked Supplier +/Max, suggested order, decor Buy and Hire show the Get cash button via UiKit.noteShortfall (no server or validation change); F4 phone tutorial bar at the bottom while the computer menu is open; F5 DecorBadge outline marked KitTextOutline; F6 WelcomeWaitSeconds 20 -> 120 (only lengthens the wait for a free screen, blocks no other pop-up).
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1829/1829 (as planned, +3). No server, save, money or remote change; no new player text.
- Own decisions of the implementer (noteCashLock helper, reordered recommended lookup, CashShort attribute on the button, setLow, tile box coordinates, entry type check, test names) are minor details.
- Studio: not run (deferred, queued as "CM2-POLISH Amendment 2" S1-S8, smoke first). Pushed to wip/CM2-RC10-FINAL and wip/CM2-POLISH-A2.

## 2026-12-05 CM2-RC10-FULLFIX3: fixes for the RC10-FINAL full-run findings (reviewer, tier M, harness only; plan docs/plans/CM2-RC10-FULLFIX3.md)
- Triage of the full run on 087c346f: 106 `SaveActionBusy` then NoActiveSave cascade = real harness bug (hook `editAndReplay` played without a busy retry; also on main), fixed by `playRetry` (5 x 1 s, only on `SaveActionBusy`); the 106 re-run `held missing: decor` = leftover inject (inject now drops `unknownHeld`, 106 cleanup re-plays Playtest A); 108 left customers unpaused (now restores the pause state); 107 `paid 210, expected 105` and 109 `NoParking` = test-state leaks (clean slate first, 107 checks exactly one sale and no live Cash Rush, the failure text names sales, CashX2, storm); 92b "placed 25" = stale PASS text (real count now); 37 NPC_WALK = known flake, unchanged; forced-Winter Firewood ghost art = expected (PC-51/52, `WinterEnabled` false).
- Only `src/` change: `StudioTestService.lua` (Studio-only hook). No game code, schema, money or remote change. Steps: SaveTolerant, Season, Rebirth, DecorPlace; docs: TEST_PLAN, CLAUDE_BACKLOG, BACKLOG_INDEX.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1826/1826 (unchanged, as planned).
- Review: the hook and step bodies cannot run outside Studio; read in the diff only (`playRetry` retries only on `SaveActionBusy`, 5 times).
- Studio: not run. Studio pending: smoke then a clean full run on this head (expect `fail=0`; 37 one snap = known flake only if `only 37` passes 3/3), then 109 alone, 108, `only 51c 105 112`.

## 2026-12-05 Merges into wip/CM2-RC10-FINAL: POLISH Amendment 1 and SHOPART17B-gen (reviewer, merges only)
- `wip/CM2-POLISH` b2890d7e merged (0aa798fc) and `wip/CM2-SHOPART17B-gen` ee63f2fd merged (15298f30); doc conflicts only (BACKLOG_INDEX, CLAUDE_BACKLOG, PROGRESS), both sides kept, index 52 rows = 52 open entries.
- Check on the merged head: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1826/1826 (1825 + 1); `ui_assets.luau check` ok (152 required pieces).
- Studio: not run. Studio target for part 2 is the head of `wip/CM2-RC10-FINAL` (this entry's commit or later): the POLISH phone checks incl. the Layout + Decor tile art, D1-D10, the 4 new product cards (Toy Train, Snow Maker, Father Christmas, Photo Corner), forced Winter on the phone.

## 2026-12-05 CM2-POLISH Amendment 1: Decor action tile shows the wreath art (reviewer; `wip/CM2-POLISH`)
- Owner finding: the bottom Decor tile showed no ChatGPT picture. Fix: `DecorCratePanel.lua` DecorateTile icon `"decor"` -> `"decorate"` (maps to `art_tile_decorate`); no `ArtIcons.decor` entry, so the header band, cell fallback, `DecorPlaceMode` header and `AdventReveal` keep the tinted icon (diff: one source line).
- Tests: headless block "Decor action tile shows the wreath art (CM2-POLISH A1)", `UiTheme_Test` iconPieces asserts (Studio case, not run).
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1758/1758 (plan expected 1758).
- Studio: deferred (batch): Layout + Decor tiles show their own art on desktop 1920x1080 and phone 666x374, labels on one line, header bands keep the tinted icon; queued in "Studio-Test ausstehend" (CM2-POLISH Part 1).

## 2026-12-05 PC-56 done: 4 product pictures uploaded (reviewer, docs)
- Owner ran the upload ("Die Bilder-Uploads sind fertig."); diff checked: only `assets/ui/uploads.json`, +4 entries with `decalId` and `imageId` for `art_product_DecorToyTrain`, `_DecorSnowMaker`, `_DecorFatherChristmas`, `_DecorPhotoCorner`. No code changed, no check re-run; Studio: not run. CM2-SHOPART17B: 4 of 11 uploaded; next `generate` + UiAssets check for those 4 (small wip step, Studio look check), the other 7 pictures still from the owner. Backlog, index and PC-56 Erledigt updated.

## 2026-12-05 CM2-SHOPART17B partial cut, 4 of 11 pictures (reviewer, tier S, art/tooling/docs only, committed to main)
- Cut from the owner files toy_train_loop, snow_maker, father_christmas, christmas_photo_corner: `product_DecorToyTrain`, `product_DecorSnowMaker`, `product_DecorFatherChristmas`, `product_DecorPhotoCorner` (512x512, transparent, one motif each, no text; viewed); `cut_raw.py` +4 SOURCES and +4 fit LAYOUTS rows, `manifest.json` +4 entries; existing PNGs byte-identical; keys match `GameConfig.PremiumDecor`.
- Checks: `ui_assets.luau check` ok (152 required); `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1755/1755 (reviewer re-run). Studio: not run (no code or wiring change).
- PC-56 filed (upload of the 4 pictures, same command as PC-55); backlog 38h2 stays open: remaining 7 (VillageExpress, TreeFrostcrown, TreeHollyberry, 3 EventTrees, EventDecorPack) not yet delivered; `generate` and the UiAssets check follow the upload. Index row 5 updated.



## 2026-12-05 CM2-SHOPAPPEAL-c Amendment 1 committed on wip/CM2-SHOPAPPEAL-c (reviewer, tier L, Studio pending; not on main)
- Fixes the intermittent silent "Place it now" (Studio at 55079984): the card auto-hid after 6 s, so a late click hit nothing; now `showSeconds` 10, hover on card or button holds it up to 10 s more (`holdMaxSeconds`, re-check every 0.5 s, token-guarded).
- `SocialToast.placeChoice` returns Place only with an itemId, a crate with room and an item with count > 0; the listener refreshes the summary at most once (`refreshed` true can never return Refresh, and `context.refresh` does not fire the listener), then places or opens the crate; the server still checks Decor.Place. A missing item never places. Catalog case is not a bug (the modal closes the tray, hint shows).
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1754/1754 (1753 + "place choice").
- Studio: deferred (batch), queued: C2 x5 real clicks right after a grant plus the Catalog case within 2 s, on this head with the pending a+b+c and SHOPART15 items. Not run.

## 2026-12-05 CM2-SHOPAPPEAL-b Amendment 4 and CM2-SHOPAPPEAL-c Amendment 2 committed on wip/CM2-SHOPAPPEAL-c (reviewer, tier M look fixes, Studio pending; not on main)
- Fixes the Studio findings at 45afbe02: the 4 PremiumDecor pictures hidden by the "+10% customers" badge (badge now in the empty perk row via `ShopView.decorBadgeRow`, card heights unchanged); the stray "x" next to the red X on the celebration close (`UiKit.glyphClose`, glyph rule extracted to `applyGlyphOnly`, `cornerClose` phone branch behaves as before).
- Phone toast over "Free bay": ruled a 3D world label, no layout change; `UiTheme_Test` "social toast row" now uses real sizes plus top bar and asserts the toast never covers the "+".
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1755/1755 (1754 + "decor badge in the perk row").
- Studio: deferred (batch), queued with the a+b+c run: product pictures visible with the badge below the name, celebration close only the red X, phone toast clear of `Hud` and `CashPlus`. Not run.

## 2026-12-05 Merge origin/main bc7421c9 into wip/CM2-REBIRTH (CM2-REBIRTH, tier L, schema 33; reviewer, merge commit faccbc5d)
- Only doc conflicts (BACKLOG_INDEX, CLAUDE_BACKLOG, PROGRESS); code and art merged cleanly; steps 104-107 and 110-112 present, REBIRTH is step 107.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1788/1788; ui_assets check ok (implementer).
- Studio: not run on this head. Needed before the merge to `main`: smoke + step 107 incl. 1a/3b + a full run (backlog Launch order (7), index row 6).

## 2026-12-05 CM2-SEASON2-a on wip/CM2-SEASON2 after the REBIRTH merge (reviewer, tier L, Studio pending; not on main)
- Merge commit a0f1d042 (`wip/CM2-REBIRTH` fbaf3f14 = main 3b349d2c + SHOPAPPEAL a-c + REBIRTH schema 33); conflicts kept both sides (GameConfig, StockingMode, WorldLabels). Fixes: MarketGoods_Test counts non-special slots, MarketSeason_Test "schema stays 33", winter `supplierSpecialLocked` text, season step 109 (SEASON2-c 108), winter pictures Batches 18-20.
- Plan step 2 done: `MarketGoods.ghostTemplate` used by StockingMode. Amendment 2 reviewed: `MarketGoods.ghostScale` (good by `GoodsScale`, tree as before), ghost pool keyed by season, +1 test `ghostScale matches the placed good`; no schema, remote or money change.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1808/1808 (plan 1807 + 1).
- Studio: deferred (batch), the chain's final gate: step 109 alone, smoke, full run incl. 106/107, manual ghost check (queue in the backlog). Not run.

## 2026-12-05 CM2-SEASON2-c on wip/CM2-SEASON2 (reviewer, tier L, Studio pending; not on main)
- Winter decor (4 ids with a `season` field, `DecorShop.inSeason`/`seasonItems`, season filter in `isOnSale` before the Studio gate force, so `Decor.Buy` refuses off-season ids as `UnknownItem`; owned and crate items, premium decor and placement are untouched), 3 New Year events (Advent4 ends 2026-12-26, `robuxItems = {}`, no paid product), Advent tile hidden in Winter, winter toast once, radio list switch with an empty `WinterTrackIds`, picture wiring with fallback. `WinterEnabled` stays false, schema stays 33, no new remote.
- Reviewed: Final Accept c7 has tests (13 crate ids, `SaveTolerance.hold` keeps winter crate and placements), REBIRTH test returns winter decor to the crate; countdown values checked by hand (Dec 23 12:00 to Dec 26 00:00 = 216000 s, Dec 20 to Dec 26 = 518400 s; design S9 sets `1798243200`).
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1820/1820 (plan 1820).
- Studio: deferred (batch): 109 alone, then smoke + 108, then the full run (SEASON2's final gate) plus the manual forced-Winter phone check. Not run.


## 2026-12-05 Merge wip/CM2-REBIRTH 5fa3763b into wip/CM2-SEASON2 (CM2-SEASON2-a, tier L, schema 33; reviewer, merge commit 6c7c1baf)
- 5fa3763b = main bc7421c9 (SHOPAPPEAL a-c, SHOPART15) + REBIRTH Amendment 2 + RC10-FULLFIX2 9637e24b. Only doc conflicts (BACKLOG_INDEX, CLAUDE_BACKLOG, PROGRESS), kept both sides; code, art and Events.lua (FULLFIX2 step 72 plus SEASON2 72c/72d and AFTER_EVENTS) merged cleanly.
- Steps 104-112 unique (104 CHECKOUT_STATIONS ... 109 SEASON_FLIP, 110-112 SHOPAPPEAL); `SCHEMA_VERSION` 33. Index: SEASON2-c2 stays row 15, 52 rows.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1823/1823 (1820 SEASON2-c + 3 from REBIRTH 1788 vs 1785; main's SHOPAPPEAL tests were already in fbaf3f14); `ui_assets.luau check` ok (152 pieces).
- Studio: not run on this head (deferred, the chain's final gate): 109 alone, smoke, full run incl. 106/107/108, then the SEASON2-c forced-Winter phone check and the ghost check.
- PROGRESS was 28 KB after the merge: 18 older entries moved to the archive (8a4c4a1b).
## 2026-12-05 CM2-POLISH Part 1 committed on wip/CM2-POLISH (reviewer, tier M, Studio pending; not on main, merges after REBIRTH and SEASON2)
- c3f4af0e from main bc7421c9: (a) phone Shop list full width (`Dialogs.Shop.compactFooterHeight` 0, `dialogLayout` 0-footer phone rule, `UiKit.cornerClose(button, true)` red X corner close on phones); (b) Starter contents line keeps 96 px clear of the ribbon on phones; (c) the "Decor" tile label (de "Deko"), GAME_DESIGN l.96.
- Reviewed: only the Shop matches the new rule (the other dialogs have a footer height > 0 or no footer); `decorateTile` is used only for the tile.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1757/1757 (1755 + 2 new, 1 edited).
- Studio: deferred (batch), queued: playtest steps 1-4 and then the Part 2 D1-D10 playthrough. Not run.

## 2026-12-05 Merge wip/CM2-POLISH c8551e0c into wip/CM2-RC10-FINAL (CM2-POLISH; reviewer, merge only, no feature edits)
- `wip/CM2-RC10-FINAL` = `wip/CM2-SEASON2` e37fda2c (main bc7421c9 + REBIRTH Amendment 2, schema 33, + FULLFIX2 + SEASON2-a/-c) + POLISH Part 1. Only doc conflicts (BACKLOG_INDEX, PROGRESS), kept both sides; UiTheme.lua, Localization.lua and their tests merged automatically.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1825/1825 (1823 + 2 from POLISH); `ui_assets.luau check` ok (152 pieces).
- Studio: not run. This branch is the single Studio target for REBIRTH + SEASON2 + POLISH, in this order: (1) smoke (cleanup of leftovers); (2) full run (release gate, schema 33); (3) 109 alone, then 108; (4) repeat `only 51c 105 112`; (5) POLISH phone checks + Part 2 playthrough D1-D10; (6) SEASON2 manual forced-Winter phone check.

## 2026-12-05 CM2-SHOPART17B-gen committed on wip/CM2-SHOPART17B-gen (reviewer, tier S, Studio pending; not on main)
- `ui_assets generate` wired 4 product pictures in `UiAssets.lua` (DecorToyTrain, DecorSnowMaker, DecorFatherChristmas, DecorPhotoCorner); ids match the `imageId` entries in `assets/ui/uploads.json`; `UiAssets_Test` "Batch 15-17 keys" extended with the 4 keys.
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1755/1755; `ui_assets check` PASS (152, per the implementer).
- Studio: deferred (batch), queued: the 4 decor shop cards show their pictures on desktop and phone, plus smoke. Not run.

## 2026-12-06 CM2-RC10-FULLFIX3 Amendment 1: full-run result and RC10 gate ruling (planner docs, no code)
- Full run on wip/CM2-RC10-FINAL 82252827: `SUMMARY mode=full steps=127 pass=126 fail=1`; only `FAIL 109 SEASON_FLIP | visit failed: NoParking`. `smoke + only 109` PASS (sale $70 both seasons, 3 goods labelled). Expected `[ART] MissingArtAsset Goods/FirewoodBundle` (Winter art not uploaded).
- Order leak (test state, not a game bug): Netting `electricCleanup` (steps 94/94b) leaves R at parkingTier 1; 109's Christmas sale fills the only space, so the Winter visit correctly gets NoParking. Fix deferred as CM2-109PARK (backlog 48c3, index row 15a, green before SEASON2-c2, before 2026-12-26).
- Winter-off evidence (existing, no new test): GameConfig WinterEnabled false, MarketSeason_Test "config ships Winter off" and "active waits for readiness", main.server.lua:144 ready gate, force only in Studio.
- Base-chat gate ruling: 126/127 accepted if 109 passes alone, Winter verifiably off, console otherwise clean, and POLISH Amendment 2 (F1-F6) passes S1-S8 plus a smoke run on the final SHA; no further full run before RC10. Headless count unchanged (1829/1829, not re-run, docs only). Studio: not run in this commit.

## 2026-12-06 RC10-FINAL chain merged to main (reviewer: REBIRTH, SEASON2-a/-c, POLISH, RC10-FULLFIX2/3, SHOPART17B-gen)
- `wip/CM2-RC10-FINAL` f490485b merged into `main` 43502199 as 40a2d116 (--no-ff, no conflicts). Schema 33; `WinterEnabled` false.
- Checks on the merge: `check.luau --fix` PASS tests 1829/1829; `ui_assets check` ok (152 pieces); `art.luau verify release.rbxlx` 159 integrated, 20 pending, 0 failed.
- Studio (8438eca1): full run at 82252827 `SUMMARY mode=full steps=127 pass=126 fail=1`, the only fail 109 SEASON_FLIP NoParking (full-run order leak; 109 PASS alone; console clean); accepted by the base chat as the RC10 gate with conditions (a)-(d), follow-up CM2-109PARK open (green before SEASON2-c2).
- S1-S8 at 99268efc all PASS (smoke 13/13); f490485b over it is docs only. Earlier on the chain: REBIRTH 107 PASS incl. the migration to schema 33, POLISH Part 1 phone checks and the 4 product cards PASS, 51c/105/112 repeat PASS.
- Visual notes from S1-S8 added to CM2-POLISH-2: "Get cash" icon overlaps its label, phone computer tray close shows no X, OfferState stays "Shown" after X, low contrast of "Let's go!", "Place order" looks active with cash short.
- Ticked: REBIRTH, SEASON2-a, SEASON2-c, POLISH, RC10-FULLFIX2/3; merge chain DONE. Open: SEASON2-c2, 109PARK, POLISH-2, SHOPART17B (7 pictures), UISTYLEAUDIT, CM2-RC10.

## 2026-12-06 CM2-POLISH Amendment 3 committed on wip/CM2-POLISH-A3 (reviewer, tier S, client only; not on main)
- Fixes: G1 Get cash label (`applyGetCashArt`: 44 px left inset, 6 px right, text centred, art position set on every call, `PaddingRight` reset in the nil branch); G3 phone tray close gets `UiKit.setIcon(trayClose, "close", "left")`. 2 source checks in the run.luau POLISH A2 block. No server, save or purchase path change.
- Check: `check.luau --fix` PASS stylua ok, selene ok, tests 1829/1829, rojo ok (plan expects 1829).
- Studio: not run (quick check pending before the fast-forward merge to `main`): Q1 Get cash render (art right edge <= text left edge, TextFits, desktop + phone), Q2 phone tray close shows a red X and closes, Q3 smoke. Queued in "Studio-Test ausstehend".
- Backlog: row 54c CM2-POLISH-2 gets items (16) OfferState stays "Shown" after the X (`hide()` sets `setState("Closed")`), (17) "Let's go!" contrast, (18) restore Left alignment in the Get cash nil branch (edge case); (14)'s Get cash and tray close notes are fixed here.
