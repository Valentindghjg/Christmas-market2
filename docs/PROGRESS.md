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
Entries of 2026-12-05 to 2026-12-06 (CM2-POLISH Amendment 2 to CM2-SHOPART17B partial cut, 13 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-05_to_2026-12-06_POLISHA3-move.md](archive/PROGRESS_2026-12-05_to_2026-12-06_POLISHA3-move.md).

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

## 2026-12-06 CM2-POLISH Amendment 3 merged to main (reviewer, tier S, Studio PASS)
- `wip/CM2-POLISH-A3` aee105a0 fast-forwarded onto `main` (was 74f09a4c). `check.luau --fix` PASS stylua ok, selene ok, tests 1829/1829, rojo ok.
- Studio (8438eca1) at aee105a0: Q3 smoke `SUMMARY mode=smoke steps=13 pass=13 fail=0`; Q1 Get cash (cash=50, locked Supplier "+") desktop 1920x1080 art right edge 927 <= text left 950.5, TextFits true; phone 666x374 300 <= 323.5, TextFits true, screenshots taken; Q2 phone tray close shows a red X and a real tap closes the tray; console clean.
- Backlog: queue entry and index clause removed, Amendment 3 ticked in row 38i; CM2-POLISH-2 (54c) item (19): on desktop the Get cash button sits over the right end of the "Sell back · 25%" toggle in the supplier tab.

## 2026-12-06 CM2-RC10-FIX4 committed on wip/CM2-RC10-FIX4 (reviewer, tier S; Studio pending)
- Step 03 SOAK: R's counter sale now loads the sold tree at once (`servePlayerOrders()` after `served`) and `stockAndPlace` releases the held tree first, so `Stock.Place` no longer answers `HandsFull`. The game code was correct. Real players are not silent on HandsFull: `StockingMode` maps it to the existing `handsFull` text ("Your hands are full").
- Get cash: `UiTheme.getCashBox(m, modal)`; no window as before, Lot Manager docks it in the header left of the cash pill (nil without room), any other window hides it; OfferPopup passes `UiKit.heldModal()` and re-places on `onModalsChanged`. Clicking Get cash itself still runs `requestShop("Cash")`; nothing else changed.
- Base-chat ruling: RC10 keeps the safe option, no Get cash while the decor shop (or any non-Lot-Manager window) is open; this partly reverts POLISH A2 F3c for the decor shop. CM2-POLISH-2 item (20): Get cash in the decor shop header (own layout check), first post-ad update.
- Check: `check.luau --fix` PASS stylua ok, selene ok, tests 1830/1830 (plan expects 1830), rojo ok.
- Studio: not run. Queued in "Studio-Test ausstehend": smoke; soak mode="soak" minutes=10 fail=0; desktop 1920x1080 + phone 666x374 real clicks (Sell back toggles incl. GUI 910,162; Get cash in the Lot Manager header opens Cash; decor shop: no Get cash over the window, HUD "+" reachable if the HUD is shown). Branch pushed, not on `main` until Studio passes.

## 2026-12-06 CM2-RC10-FIX4 merged to main (reviewer, tier S, Studio PASS at 21e4582c, Studio 8438eca1)
- `main` fast-forwarded 5d920349 -> 21e4582c. Check: `check.luau --fix` PASS stylua, selene, rojo, tests 1830/1830.
- Studio smoke `steps=13 pass=13 fail=0`; soak 10 min `steps=8 pass=8 fail=0 seconds=691` (step 03 served 18, no HandsFull).
- Desktop 1919x1080: Get cash at 1349,67 left of the cash pill, no overlap with Sell back 683,137; real click at 910,162 -> ModeSell, Shop closed; Get cash -> Shop Cash.
- Phone: Get cash 315,14, Sell back 248,72 clear; a tap toggles; Get cash -> Cash.
- Decor shop: Get cash hidden while open (the HUD is hidden over the decor shop, so the HUD "+" is unreachable there; kept as is per the base-chat ruling, POLISH-2 item (20)); after close within 6 s it shows under the toast row. Console clean. Queue entry removed.
