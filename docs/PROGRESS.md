# Progress log

Older entries: one file per task or day in [archive/](archive/) named `PROGRESS_<first date>_to_<last date>[_<task ID>].md`, from 2026-11-19. Find an ID with `grep -rn <ID> docs/archive/`; read them only when a task needs that history.
Archive pointer lines of 2026-11-25 to 2026-12-04 (one per archived entry): [archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md](archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md) (CM2-SLIM run 19).
Entries of 2026-12-04 (CM2-SLIM run 19 to CM2-EVENTART Phase B, 7 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md](archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md) (CM2-SLIM run 21).
Entries of 2026-12-05 (CM2-RECEIPTCAP to CM2-TUT5/CHECKOUTCARRY, 17 entries, verbatim): [archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md](archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md) (reviewer, size rule 20 KB).
Entries of 2026-12-05 and 2026-12-04 from the CM2-RECEIPTCAP/DECORECON-b era and older (verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md)
Entries of 2026-12-04 and 2026-12-05 from CM2-GAMEPAD to the CM2-GAMEPAD merge (verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_SHOPAPPEAL-a-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_SHOPAPPEAL-a-move.md)

## 2026-12-05 CM2-SHOPAPPEAL-a committed on wip/CM2-SHOPAPPEAL-a (reviewer, tier L, Studio deferred; not merged to main)
- Branch `wip/CM2-SHOPAPPEAL-a` @ 70639fe9 from `main` e1c215b8; plan `docs/plans/CM2-SHOPAPPEAL-a.md` incl. Amendment 1. Merges after SAVETOLERANT (merge `main` in first; conflict list in the plan).
- `lune run tools/check.luau --fix`: PASS stylua, selene, rojo, tests 1672/1672 (1651 + 21 new test functions; the plan's 22 counted the extended OfferRotation config test).
- Reviewed: Shop.OfferAsk/OfferAnswer validated (exact keys, trigger and answer sets), own limiter 6/10 s, the client never names a product, server picks among MonetizationService:offerable (same checks as Shop.Prompt), one offer per 240 s across all sources, 60 s after a purchase; no grant, receipt or save change; texts only as Localization keys; analytics in pcall.
- Plan clarification: hq level < 1 counts as 1. Residual: "shopSetBoost at cap -> Busy pick nil" not in step 110 (headless covers the pick).
- Studio: deferred (batch): step 110 + smoke + real-click M1-M5 (desktop and phone) on the build merged after SAVETOLERANT, queued in "Studio-Test ausstehend". Not run.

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

## 2026-12-05 CM2-SHOPAPPEAL-b committed on wip/CM2-SHOPAPPEAL-b (reviewer, tier M, Studio pending; not merged to main)
- Branch from `wip/CM2-SHOPAPPEAL-a` 028fe8a8; plan `docs/plans/CM2-SHOPAPPEAL-b.md` with Amendments 1-2 (tree text with brackets, buy error takes the From line on phones, "+" tap area clamped on screen).
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1688/1688 (-a 1672 + 16).
- Reviewed: SessionStatsService read only (poll of `valueProbe`, no save, money or inventory write); `Shop.Catalog` `stats` = five numbers of the caller's own active save, validated by `ShopValue.clean` on the client; no new product or grant; six keys en + de in KID3 `TOAST_KEYS`; art keys with today's look as fallback; D-pad right shortcut blocked by held window, selection, text box and a bound mode (stocking).
- Studio: deferred (batch), step 111 plus the real-click list and smoke on the build merged with -a and `main`. Not run.

## 2026-12-05 CM2-SHOPAPPEAL-c committed on wip/CM2-SHOPAPPEAL-c (reviewer, tier L, Studio pending; not merged to main)
- Branch from `wip/CM2-SHOPAPPEAL-b` e97ba052, code commit b297c169; plan `docs/plans/CM2-SHOPAPPEAL-c.md` (one clarification line: the first announce is sent at once, so 6 waiting + the sent one; the test sets up one sent toast first).
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1702/1702 (-b 1688 + 14).
- Reviewed: `onGranted` only after `ledger:finish` in `_process` with `options == nil` (not on Done, Other/Applied, any NotProcessedYet, Studio hooks); pass only when not owned before; pcall around the hook, decisions unchanged; toastable = PremiumDecor, SpecialTrees, Event, Passes (no cash, boosts, VipGuest, Starter); broadcast = DisplayName (<= 32 bytes) + product key; gap 20 s, queue 5, age 120 s; `SocialToast` remote drains client sends; `socialToastPreview` Studio only, grants nothing; four keys en + de in KID3; art keys with today's look as fallback; no grant, product or schema change.
- Studio: deferred (batch), step 112 plus the two-client real-click checks on the build merged with -a, -b and `main`. Not run.
