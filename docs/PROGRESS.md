# Progress log

Older entries: one file per task or day in [archive/](archive/) named `PROGRESS_<first date>_to_<last date>[_<task ID>].md`, from 2026-11-19. Find an ID with `grep -rn <ID> docs/archive/`; read them only when a task needs that history.
Archive pointer lines of 2026-11-25 to 2026-12-04 (one per archived entry): [archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md](archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md) (CM2-SLIM run 19).
Entries of 2026-12-04 (CM2-SLIM run 19 to CM2-EVENTART Phase B, 7 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md](archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md) (CM2-SLIM run 21).
Entries of 2026-12-05 (CM2-RECEIPTCAP to CM2-TUT5/CHECKOUTCARRY, 17 entries, verbatim): [archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md](archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md) (reviewer, size rule 20 KB).
Entries of 2026-12-05 and 2026-12-04 from the CM2-RECEIPTCAP/DECORECON-b era and older (verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md)
Entries of 2026-12-04 and 2026-12-05 from CM2-GAMEPAD (12-05 review) and older (16 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_FULLFIX-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_FULLFIX-move.md)

## 2026-12-05 CM2-G9d-b, CM2-32/33b and CM2-RC10-FULLFIX merged to `main` (reviewer, merge chain steps 5+6)
- Merge of `wip/CM2-32-33b` (2821d221; contains G9d-b schema 31, 32/33b schema 32, FULLFIX) into `main` 3927193d, `--no-ff`; doc conflicts (BACKLOG_INDEX, CLAUDE_BACKLOG) resolved keeping main's SHOPAPPEAL/freeze text; index 57 rows = 57 open `[ ] **` entries
- `lune run tools/check.luau --fix` on the merge: PASS stylua, selene, rojo, tests 1689/1689 (expected 1689)
- Studio at c62c559: smoke, 104 CHECKOUT_STATIONS PASS, 105 HQ_MOVE PASS, hand checks 4b/5b PASS (pickup tree follows the HQ, also after rejoin), 6 PASS except the radio click (BLOCKED, no rendering); "Playtest A" save migrated to schema 32 with crate, bays and staff intact; full run 111/120, the 9 failures stale expectations or test setup, no game bug
- Studio at 7a852a4 (clean reopen): the 9 + 104/105 in full mode 25/26 PASS (21 ART_ASSETS 0 duplicates), HQ hint hand check PASS, radio click PASS with rendering; only 102 failed (HandsFull from CheckoutCarry)
- Studio at 2821d221 (Amendment 1): 102 PASS, smoke 13/13 (the plan's 15/15 was a miscount), 0 UiKit updateSlice re-entrancy warnings, shop and festive window skins unchanged (0 bad SliceScale)
- `main` is schema 32; the RC10 rollback base is schema 32 (base-chat ruling). Post-ad candidate, no new row: per-station pickup spots for stations 2/3 (the HQ frame is handled by 32/33b A2)

## 2026-12-05 CM2-RC10-FULLFIX Amendment 1 committed on wip/CM2-32-33b (reviewer, tier S; plan `docs/plans/CM2-RC10-FULLFIX.md`; not on `main`)
- Studio re-run at 7a852a4: 25/26, only step 102 failed (`Stock.Place failed: HandsFull`): test setup, (b)'s counter sale puts the VIP tree in R's hands (CheckoutCarry); fix `ctx.releaseHeld()` before `placeTree()` in Shop.lua (d); the game is right
- Console: 343x "Maximum event re-entrancy depth exceeded for Object.AbsoluteSizeChanged ... updateSlice" is older than this branch (UiKit identical on main since VIBE4c/4d); fix: `sliceBusy` guard in UiKit `updateSlice` (nested call returns; the outer call still writes the final `SliceScale` from its own, already settled read; no save, money or remote change)
- `lune run tools/check.luau --fix`: PASS stylua, selene, rojo, tests 1689/1689 (plan figure; 1688 + the A1 block)
- Studio: deferred (batch): `runPlaytest {mode="full", only={"102"}}`, console check for zero updateSlice warnings, skins look unchanged; in "Studio-Test ausstehend". Not run.

## 2026-12-05 CM2-RC10-FULLFIX committed on wip/CM2-32-33b (reviewer, tier S; plan `docs/plans/CM2-RC10-FULLFIX.md`; not on `main`)
- Fixes the 9 full-run failures of 2026-12-05 at c62c559 (111/120): stale step expectations (48 Cashier2/3 roles, 97 schema constant, 61 checkout counter lights, 92b 34 decor ids, 72c/72d new pack prices), order-bound 101/102 (Douglas stock, tree before the unpaid VIP), step 21 is a Rojo resync issue (no code change)
- Code: the only src change is the HQ layout hint (`LayoutView.hintKey` 4th argument, `LayoutMode` passes `isHq`, key `layoutHintHq` en/de); no save, money or remote change
- `lune run tools/check.luau --fix`: PASS stylua, selene, rojo, tests 1688/1688 (as planned)
- Own decisions of the implementer (step 61 logic in `syncStations`, comment placement) are minor details; no re-plan
- Studio: deferred (batch): clean resync, `runPlaytest {mode="full", only={"21","48","61","72c","72d","92b","97","101","102","104","105"}}` and the HQ hint by hand are in "Studio-Test ausstehend"; needed before the G9d-b + 32/33b main merge
- Housekeeping: PROGRESS entries over 20 KB moved to `docs/archive/PROGRESS_2026-12-04_to_2026-12-05_FULLFIX-move.md` (99a67a9)
Entries of 2026-12-04 and 2026-12-05 (CM2-GAMEPAD to the GAMEPAD merge, 9 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_ROBUXID-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_ROBUXID-move.md)

## 2026-12-05 CM2-ROBUXID part B committed on wip/CM2-ROBUXID (reviewer, tier S, Studio pending; not merged to main)
- Merge aed4d9a1 of `wip/CM2-EVENTROBUX-m` (9 event tree models, uploaded under PC-54, d8d6c30; `art.luau verify` 159 integrated, 0 pending, 0 failed). Conflicts resolved: tree_common.py docstring, MODEL_INTEGRATION, PROGRESS; ArtPalette merged cleanly.
- Part B: `CREATED_IDS` gains EventTreeCandlelight 3740077239, EventTreeStarlight 3740077353, EventTreeSnowberry 3740077450 (owner confirmation of all 6 products in DECISION_LOG, part A). Tests ShopConfig/ShopView (no Soon tab, PremiumDecor last with 9 items)/OfferRotation/CompanyEvents (row.ready true); steps 53 (28 live, 0 ComingSoon), 51s, 51e adjusted; RELEASE_CHECKLIST. No schema change.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1651/1651.
- Studio: deferred, must PASS before `main`: smoke, 53, 51s, 51e, 64, GetProductInfo for all 6 IDs (149/149/199/199/199/29), shop tabs fit; after 32/33b is on `main` (test save is schema 32). Not run.

## 2026-12-05 CM2-ROBUXID part A committed on wip/CM2-ROBUXID (reviewer, tier S, Studio pending; not merged to main)
- Branch `wip/CM2-ROBUXID` from `main` cddb98c, code commit bd1a6f9; plan `docs/plans/CM2-ROBUXID.md`. Owner confirmation ("Ja, einbauen", "Nach dem Reset") recorded verbatim in DECISION_LOG.
- Part A: `CREATED_IDS` gains TreeFrostcrown 3740076988, TreeHollyberry 3740077120, EventDecorPack 3740077550; the 3 event tree IDs are absent from `src` and `tests` (git grep), they wait for part B (CM2-EVENTROBUX-m after PC-54). No schema change.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1651/1651 (plan count). Steps 53 and 51e adjusted: 25 live / 3 ComingSoon, the pack is checked as Buy and never prompted.
- Studio: deferred, must PASS before `main` (purchases go live): smoke, 53, 51s, 51e, GetProductInfo 149/149/29 for the 3 IDs, shop tabs fit. Not run.
- Backlog: 38c stays open (part A wip, part B waits on PC-54); index row 51 and the queue line updated. PROGRESS entries older than the latest five moved to `archive/PROGRESS_2026-12-04_to_2026-12-05_ROBUXID-move.md` (9258974).

## 2026-12-05 CM2-EVENTROBUX-m nine event tree models built (modeler, `wip/CM2-EVENTROBUX-m` from origin/main 09b950f; tier MODEL, quality A; not committed)
- Models: `Trees/{CandlelightFir,StarlightSpruce,SnowberryPine}/{Small,Medium,Large}` with `build.py`, `asset.json` (version 1, 1600/7, upload fields null), `model.blend`, previews. `CM2_KIT_OK` tris/MeshParts: Candlelight 1054/1124/1194 (7), Starlight 1184/1282/1380 (7), Snowberry 1106/1160/1214 (6). Envelope H 6.24/8.32/10.4, max radius <= R x 1.04, inside the `COL_Tree` box; `ATT_TreeBase` (0,0,0); Neon only `LightWarm` (flames, sparkles); static.
- `tree_common.py`: `SPECIAL_SIZES` (byte-identical to `wip/CM2-V2-SPT`, which is not on main), `_star`, `_clusters`, accents `candles`/`stars`/`pearls`. Regression: FrostcrownFir/HollyberrySpruce Large rebuilt before and after, same `CM2_KIT_OK` counts (1158/7, 1542/6) and identical vertex hash. `ArtPalette.lua`: 7 keys in the block `-- Event trees (CM2-EVENTROBUX-m)`.
- Review rounds: 3 (Candlelight, Starlight; Snowberry passed round 1). Deviations from the plan: candle 0.09/0.44, flame 0.075/0.22, star 0.52/0.14, sparkle 0.09, `ACCENT_COUNTS` (3,3,3,2,2,2,1) for readability; new `STAR_LIFT` 0.22 x size (plan 0.5 left the lower star points 0.03 above the tier); `asset.json` carries the null `upload` block the validator needs.
- Floating check (Blender, loose-part connectivity, 0.01 gap): 0 floating accents; the top snow band of Candlelight sits `SNOW_LIFT` 0.06 above its tier, as on the uploaded FrostcrownFir Large.
- Headless: `rojo build release.project.json` + `art.luau verify` 137 integrated, 9 pending (the nine new paths), 0 failed, exit 0; `lune run tools/check.luau` CHECK PASS, tests 1603/1603. Upload, build and normalize not run: upload pending PC-54 (owner). Studio: not run (none planned before upload).

## 2026-12-05 CM2-SPT-MERGE: V2-SPT, FIRSMALL-B and EVENTROBUX merged to `main` with Robux IDs 0 (reviewer, tier L)
- Merge 915eadf of `wip/CM2-SPT-EVENT` @ 85e6b33 (already contains `main` 0cd2e50) into `main`, no conflicts. `lune run tools/check.luau --fix` on the merge: PASS stylua, selene, rojo, tests 1651/1651. `git grep` for the 6 unconfirmed product IDs (3740076988 ... 3740077550) in `src` and `tests`: empty, so TreeFrostcrown, TreeHollyberry, the 3 event trees and EventDecorPack have ID 0, `ready` false ("Coming soon"); live sale waits on the owner's direct confirmation (CM2-ROBUXID).
- Studio at 79e2c75: 51, 51r, 51c, 52 PASS and the manual 51e DecorFull path PASS (NotProcessedYet, toast, retry grants); 51s was intermittent there, then 6b760d4 moved its sale window to the per-lot-tree count.
- Studio run A at 85e6b33 ("Playtest A"): smoke 17/17 PASS; 53 "22 live (Buy/Owned), 6 ComingSoon, prompts refused, absent buyer NotProcessedYet, 0 prompts"; 51s "FrostcrownFir locked, ComingSoon, granted once (+149), ordered -80, sold 1740 x2 on visit 1 of 2"; 51e "EventTreeStarlight ComingSoon, unlocked once (+199, typical 2090), pack +3 x5 once, kept after rejoin"; 64 "display 54, pickup 54, roof 54, carried 54, npc 54 art; fallback primitive ok; forest fallback 0".
- Studio run B (fresh Play): smoke 14/14 PASS; 51s PASS "sold 1740 x2 on visit 1 of 2". Server VM reading: the 6 unconfirmed products id 0, ready=false. No console errors.
- Not checked: the "Coming soon" labels were not screenshotted (added to the RC10 live check). CM2-EVENTROBUX-m (PC-54) and CM2-ROBUXID stay open.
- Docs: CM2-V2-SPT, CM2-FIRSMALL-B, CM2-EVENTROBUX ticked, merge chain steps (2) and (3) marked DONE, index rows 5-7 removed (51 rows).

## 2026-12-05 CM2-SPT-MERGE: Robux IDs 0 and the 51s window committed, `main` merged into `wip/CM2-SPT-EVENT` (reviewer, tier L; not yet on `main`)
- Commit 6b760d4 (plan, ShopConfig: TreeFrostcrown/TreeHollyberry ID 0, tests ShopConfig/ShopView/OfferRotation/MonetizationService, step 53 expects 22 live / 6 ComingSoon, step 51s window = R's `placementCount` after placing the special, docs). Review: the real IDs 3740076988/3740077120 appear only in docs (CM2-ROBUXID entry, RELEASE_CHECKLIST, PROGRESS history), `git grep` in `src` and `tests` is empty; `ready` follows `id > 0`, so the 6 unconfirmed products are never prompted. The reviewer corrected the stale TEST_PLAN 51s wording (window, 22/6).
- Check at 6b760d4: PASS stylua, selene, rojo, tests 1642/1642. Merge of `origin/main` (0cd2e50, GAMEPAD merged; docs conflicts only, backlog and index re-based on main with entries 38c/38d and rows 28/54 kept, index 54 rows = 54 open entries): `lune run tools/check.luau --fix` PASS tests 1651/1651 (1642 + 9 GAMEPAD); `art.luau verify release.rbxlx` 150 integrated, 0 pending, 0 failed.
- Studio: not run. Pending before the merge to `main`: run A `{smoke, only = 53, 51s, 51e, 64}` and run B (fresh Play) `{smoke, only = 51s}`, both must PASS (plan CM2-SPT-MERGE, steps 11-12); the ticks follow after the merge (step 13).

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

