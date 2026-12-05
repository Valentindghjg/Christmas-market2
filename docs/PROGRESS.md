# Progress log

Older entries: one file per task or day in [archive/](archive/) named `PROGRESS_<first date>_to_<last date>[_<task ID>].md`, from 2026-11-19. Find an ID with `grep -rn <ID> docs/archive/`; read them only when a task needs that history.
Archive pointer lines of 2026-11-25 to 2026-12-04 (one per archived entry): [archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md](archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md) (CM2-SLIM run 19).
Entries of 2026-12-04 (CM2-SLIM run 19 to CM2-EVENTART Phase B, 7 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md](archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md) (CM2-SLIM run 21).
Entries of 2026-12-05 (CM2-RECEIPTCAP to CM2-TUT5/CHECKOUTCARRY, 17 entries, verbatim): [archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md](archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md) (reviewer, size rule 20 KB).

## 2026-12-05 CM2-G9d-b: origin/main (cf7f9e3) merged into `wip/CM2-G9d-b` (reviewer, wip branch; merge chain step 5; schema 31; not on `main`)
- Conflicts resolved in CustomerNpcService, main.server, NpcPath and their tests: `checkout(companyId, plotId, station, carrierUserId)` keeps the station check first, then main's carry; both NpcPath geometries (counterBox per station plus counterIndex/Spot/Approach/Gap) kept.
- Tests adapted: CustomerCheckout_Test carry calls now `checkout(A, PLOT_1, nil, carrier)`; Tutorial_Test checks `BusinessState.SCHEMA_VERSION`; BusinessState_Test "schema 31" covers the 29 to 31 migration (skips 30 per D4).
- Duplicate archive file PROGRESS_..._COMMBOOST-VIPLOOK removed (identical to main's COMMBOOST67-VIPLOOK).
- Checks: `lune run tools/check.luau --fix` PASS (stylua, selene, tests 1629/1629, rojo). Studio: not run for the merge.
- Open follow-up for the planner (no backlog task filed): uncarried-tree waiting spots exist only beside counter 1, so with full hands at station 2 or 3 the tree waits at counter 1. Post-RC10 candidate: per-station pickup spots.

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

## 2026-12-05 CM2-DECORPLACE, CM2-PLACEGHOST and CM2-LAYOUT5 merged to main on hook evidence (reviewer, main; base-chat ruling, owner delegation 2026-12-05)
- Merges (no fast-forward, pushed): DECORPLACE 7be5c30 as 7d3da0e, PLACEGHOST 458375d as 9f0d0ea, LAYOUT5 0129752 as 40dc691. One conflict, at the LAYOUT5 merge: `docs/TEST_PLAN.md` (both sides kept) and `docs/plans/CM2-LAYOUT5.md` (branch version with Amendments 1 and 2). Backlog and index keep main's slimmed state.
- Check after each merge: `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1586/1586, 1590/1590, 1599/1599 (1577 + 8 DECORPLACE + 1 A2 + 4 PLACEGHOST + 9 LAYOUT5). `git diff origin/test/batch4 -- src tests` empty (main equals batch4 7bd0b5d except docs).
- Studio (hooks only, monitor off, earlier runs): batch3 846c561 DECORPLACE A1/A2 and PLACEGHOST logic and art PASS, runner 22/22; run d974984 DECORPLACE 9 PASS, bar hover FAIL fixed by A2 (logic verified, real hover pending); batch4 7bd0b5d runner 25/25, LAYOUT5 A2 PASS. BLOCKED: LAYOUT5 save-picker case (no hook). Not run: real clicks, touch, screenshots, phone 844x390.
- Studio: deferred (batch) as "Render/real-click batch on main" in "Studio-Test ausstehend" (LAYOUT5 real taps first); unchecked at Sun 2026-12-06 11:00 goes to the RC10 live check (8). Backlog: the three tasks ticked, index rows 1-3 removed (51 rows). DECISION_LOG: base-chat ruling.

## 2026-12-05 CM2-SLIM run 22 reviewed and committed (reviewer, main; tier S, standing plan `docs/plans/CM2-SLIM.md`; docs only)
- Review: only `docs/CLAUDE_BACKLOG.md` changed, plus the new archive `docs/archive/BACKLOG_DONE_2026-12-04_to_2026-12-05_SLIM22.md`; a line comparison of all 19 removed lines against the archive found 0 missing. "Für den Owner am PC" is byte-identical, the 54 open stubs, the open Studio items, Launch order and CM2-RC10 (49 mentions) are unchanged.
- Check: tests=1577/1577 as reported for the run (docs only, no code changed); open tasks 54 = index rows 54.
- Sizes: backlog 80,691 to 77,931 bytes. Studio: not run (docs only).


## 2026-12-05 CM2-DECORECON-m, -b and -ID merged to main (reviewer, main; merge chain step 1; owner confirmed the 9 products in the dispatcher chat: "Die 9 Deko-Produkte sind ok, einbauen.")
- Merge (no fast-forward, no conflicts): `wip/CM2-DECORECON-b` @ 89e1fbc (models, code, A2 full-crate refusal, A3 UI fixes, the 9 IDs in `CREATED_IDS`); schema unchanged.
- Check after the merge: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1613/1613.
- Studio PASS at 58a5bc2: receipt path (grant once, replay no-op, full crate NotProcessedYet with toast, retry grants once), `GetProductInfo` of the 9, placing with the uploaded meshes, runner 20/20. A3 re-test PASS at 89e1fbc: smoke 13/13, crate names "Giant Snow Globe" x999 / "Toy Train Loop" x1 with no raw keys in 137 labels, shop "Own: 999"/"Own: 1", place bar, pick-up text and layout header localized, no [ChristmasMarket2] errors.
- Studio SKIPPED: step 5 (manual purchase dialog cancel, needs a real click), moved to the RC10 live check (8) together with the owner's live test purchase (PC-44).
- Backlog: DECORECON-m, -b, -ID ticked, PC-44 done, queue entries removed; index rows 5-7 removed, rows renumbered (52 rows), KITBALL `ready`.

## 2026-12-04 CM2-G9d-b reviewed and committed on wip/CM2-G9d-b (reviewer; plan `docs/plans/CM2-G9d-b.md` with Amendment 1, tier L; not merged into main before RC10)
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1548/1548 (1532 on main 08b3e61 + 16 new).
- Code: checkout stations 2 and 3 with own queues, shortest open queue per customer (D6), Cashier2 and Cashier3 at $1,200 each (hire whitelist and `requiredHqTier` validated server-side, one debit), station re-validated in `checkoutAt` (integer 1..3) and in `checkout`; interval limit unchanged. Schema 31, migration 29 to 31 once and idempotent, trees and break area out of the new keep-clear boxes, decor to its crate, full crate to a free spot (A2). NpcPath obstacles follow the built stations (A3).
- Review: no defect, no plan change. Own decisions (CounterClearance 1.5 in the keep-clear test, station checked first in checkout, private helpers, method `_pickStation`, FrostIgloo x -36.5, HQ 1 route test z 14 inclusive plus HQ 4 contrast) accepted.
- Studio: not run (wip branch); step 104 CHECKOUT_STATIONS queued after RC10 plus `runPlaytest {mode = "full"}` after the merge onto main.
- Backlog: G9d-b status wip (entry and index row, no row removed), CM2-32/33b takes schema 32; queue entry added.

## 2026-12-04 CM2-32/33b reviewed and committed on wip/CM2-32-33b (reviewer; plan `docs/plans/CM2-32-33b.md` with Amendment 1, tier L; stacked on wip/CM2-G9d-b, not merged before RC10)
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1566/1566 (18 new on the G9d-b branch); spots V0, V270, V90 pass with no HqUnreachable.
- Code: schema 32 with a 31 to 32 migration (default HQ frame; second migrate is a no-op, `validate` refuses a bad `hqPlacement`), new member-only action `Hq.Move` (exact keys, grid and yaw checked, all checks before the first change, busy guard `HqBusy`, generic idempotency and rate limit of `handle`), `HqFrame`, `HqMove`, `CompanyHqMove`, world, NPC and staff follow the frame, layout-mode client with preview.
- Review: no defect, no plan change; no money path touched. Own decisions A1-A8 confirmed in Amendment 1 (H11: load-time decor checks use the saved HQ spot).
- Studio: not run (wip branch, stacked on wip/CM2-G9d-b); step 105 and full run after RC10 and the G9d-b merge.
- Backlog: 32/33b status wip (entry, index row, queue entry); nothing ticked. PROGRESS: the CM2-BUS entry archived.

## 2026-12-05 CM2-32/33b merged with G9d-b and Amendment 2 reviewed on wip/CM2-32-33b (reviewer; plan `docs/plans/CM2-32-33b.md` Amendment 2, tier L; not merged to main)
- Merge: `wip/CM2-G9d-b` 40270ad (contains main cf7f9e3) merged in 7890b2f, both sides kept in code conflicts, DecorPlaceMode HQ ghost and LayoutMode HQ select on LAYOUT5's select-first bar; schema chain 29 to 31 to 32 intact.
- Amendment 2 (rulings H12-H16) in a72806a: HQ and counters selectable (Own "hq") and glowing, counter pickup spot/approach/gap and `Staff.orderApproach` follow the HQ frame, pickup tree `HqSpot` rebuild plus resync after a move, HqMove checks every counter approach.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1650/1650 (plan: 1647 + 3); HqMove "valid" still passes.
- Review: no defect, no plan change; own decisions (loadsOldestOnce hq arg, private glow loops, HqSpot stamped on all pickup trees) accepted. Fix by reviewer: stale LayoutMode header comment (HQ stays fixed) updated to H10/H12.
- Studio: not run (wip branch). Queued before the merge to main, after G9d-b: step 105 plus 4b/5b/6 by hand through StudioTestHook/StudioUiHook (no runner code), then a full run.

## 2026-12-05 CM2-SAVETOLERANT reviewed and committed on wip/CM2-SAVETOLERANT (reviewer; plan `docs/plans/CM2-SAVETOLERANT.md` with Amendment 1, tier L; base wip/CM2-32-33b acff610, not merged to main)
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1662/1662 (plan: 1650 + 12); no existing expectation changed.
- Code: `SaveTolerance.hold/restore/isValid` wired into `BusinessState.migrate` (hold before the chain for schemas 29-31, restore then hold in the current-schema branch) and `validate`; unknown entries move by reference into the optional `unknownHeld` (no schema bump, stays 32); a higher schema is still `UnsupportedSchema` with no write; no runtime code reads `unknownHeld`; the hook `saveTolerance` exists only in `StudioTestService`.
- Review: no defect, no plan change; own decisions accepted (minor details). Risk noted: step 106 part 4 compares `JSONEncode` strings, key order could give a false FAIL; fallback deep compare.
- Studio: not run (deferred, queued: smoke + step 106 after the main merge of G9d-b/32-33b and after bringing `main` and 32/33b into the branch).
- Backlog: entry 27c2 and index row 12 (wip), rows renumbered; queue entry added.
