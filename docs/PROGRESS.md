# Progress log

Older entries: one file per task or day in [archive/](archive/) named `PROGRESS_<first date>_to_<last date>[_<task ID>].md`, from 2026-11-19. Find an ID with `grep -rn <ID> docs/archive/`; read them only when a task needs that history.
Archive pointer lines of 2026-11-25 to 2026-12-04 (one per archived entry): [archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md](archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md) (CM2-SLIM run 19).
Entries of 2026-12-04 (CM2-SLIM run 19 to CM2-EVENTART Phase B, 7 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md](archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md) (CM2-SLIM run 21).
Entries of 2026-12-05 (CM2-RECEIPTCAP to CM2-TUT5/CHECKOUTCARRY, 17 entries, verbatim): [archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md](archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md) (reviewer, size rule 20 KB).
Entries of 2026-12-05 and 2026-12-04 from the CM2-RECEIPTCAP/DECORECON-b era and older (verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md)

## 2026-12-05 CM2-EVENTROBUX committed on wip/CM2-EVENTROBUX (reviewer, tier L, Studio pending; not merged to main)
- Three event trees (CandlelightFir, StarlightSpruce, SnowberryPine, special species, 199 R$) and `EventDecorPack` (29 R$, 5 Candle ids x3 into the crate, refused whole as `DecorFull` over 999) per plan: `Purchases.fits`/`apply`/`decorSetOf`, `MonetizationService._prompt` check. All four IDs stay 0 ("Coming soon"); no schema bump (save 29, ledger 1); no product created.
- Base: `wip/CM2-DECORECON-b` merged into the V2-SPT line (merge commit 4768bfc); extra test-file edits (SupplierCatalog, SupplierStockService, TreeArt, ShopView) are count fixes for 21 species only.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1640/1640 (merge baseline 1628 + 12).
- Studio: deferred (batch), steps 51e, 51c, 51s, 52, 53; needed before any merge to `main`. Not run.
- Open: tree models (CM2-EVENTROBUX-m) and the IDs (CM2-EVENTROBUX-ID, owner confirmation) before the trees go live; V2-SPT tree IDs and event products are not owner-confirmed for `main`.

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

## 2026-12-05 CM2-DECORECON-b Amendment 3 fixes the Studio FAILs (reviewer, `wip/CM2-DECORECON-b`; tier L, post-ad, not on `main`)
- A3 fixes the two Studio FAILs at 58a5bc2: the decor shop "Own" count read the missing `summary.decorInventory` (now `DecorShop.crateCounts(summary.decorCrate)`), and four client sites built a raw `decorName<id>` key for premium ids (now `DecorShop.nameKey`: crate panel, place bar, layout mode, world prompt).
- Review: diff matches the amendment (no server change, schema 29); AdventPanel/AdventReveal unchanged on purpose (advent ids only).
- `lune run tools/check.luau --fix`: CHECK PASS stylua ok, selene ok, tests 1613/1613 (baseline 1611 + 2 new DecorShop tests; the plan's 1580 was counted before the main merge), rojo ok.
- Studio: not run; the A3 re-test (plan "Studio re-test": crate panel name, shop "Own: 999", place bar/prompt/layout title, DecorToyTrain, manual Buy-cancel) is pending.

## 2026-12-05 CM2-DECORECON-b: origin/main (09b950f) merged into `wip/CM2-DECORECON-b`, owner confirmation recorded (reviewer, wip branch; not on `main`)
- Owner confirmation for the 9 products, directly in the dispatcher chat (verbatim): "Die 9 Deko-Produkte sind ok, einbauen." (DECISION_LOG 2026-12-05).
- Conflicts: docs (index, backlog, PROGRESS) and the receipt path. Receipt gates unified: `Purchases.fits` also returns "DecorFull" (the separate `Purchases.refusal` is gone); `grantPurchase` has one refusal path; `onRefused(userId, companyId, product, errorCode)` toasts `shopReceiptWaitBoost`, `shopReceiptWaitVip` or `shopDecorFullPending` (also in WorldLabels `ERROR_TOAST_KEYS`); Shop step 53 stays 22 live / 6 ComingSoon.
- `lune run tools/check.luau --fix`: CHECK PASS stylua ok, selene ok, tests 1611/1611 (main 1603 + the branch's 8 new tests), rojo ok. Studio: not run (queued for the merge into `main`: 51c, 51, 51r, 53, 91, 100, GetProductInfo of the 9 IDs).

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

## 2026-12-05 CM2-DECORECON-m, -b and -ID merged to main (reviewer, main; merge chain step 1; owner confirmed the 9 products in the dispatcher chat: "Die 9 Deko-Produkte sind ok, einbauen.")
- Merge (no fast-forward, no conflicts): `wip/CM2-DECORECON-b` @ 89e1fbc (models, code, A2 full-crate refusal, A3 UI fixes, the 9 IDs in `CREATED_IDS`); schema unchanged.
- Check after the merge: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1613/1613.
- Studio PASS at 58a5bc2: receipt path (grant once, replay no-op, full crate NotProcessedYet with toast, retry grants once), `GetProductInfo` of the 9, placing with the uploaded meshes, runner 20/20. A3 re-test PASS at 89e1fbc: smoke 13/13, crate names "Giant Snow Globe" x999 / "Toy Train Loop" x1 with no raw keys in 137 labels, shop "Own: 999"/"Own: 1", place bar, pick-up text and layout header localized, no [ChristmasMarket2] errors.
- Studio SKIPPED: step 5 (manual purchase dialog cancel, needs a real click), moved to the RC10 live check (8) together with the owner's live test purchase (PC-44).
- Backlog: DECORECON-m, -b, -ID ticked, PC-44 done, queue entries removed; index rows 5-7 removed, rows renumbered (52 rows), KITBALL `ready`.
