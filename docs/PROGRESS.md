# Progress log

Older entries: one file per task or day in [archive/](archive/) named `PROGRESS_<first date>_to_<last date>[_<task ID>].md`, from 2026-11-19. Find an ID with `grep -rn <ID> docs/archive/`; read them only when a task needs that history.
Archive pointer lines of 2026-11-25 to 2026-12-04 (one per archived entry): [archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md](archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md) (CM2-SLIM run 19).
Entries of 2026-12-04 (CM2-SLIM run 19 to CM2-EVENTART Phase B, 7 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md](archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md) (CM2-SLIM run 21).
Entries of 2026-12-05 (CM2-RECEIPTCAP to CM2-TUT5/CHECKOUTCARRY, 17 entries, verbatim): [archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md](archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md) (reviewer, size rule 20 KB).
Entries of 2026-12-05 and 2026-12-04 from the CM2-RECEIPTCAP/DECORECON-b era and older (verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md)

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

## 2026-12-05 CM2-GAMEPAD: origin/main (cf7f9e3) merged into `wip/CM2-GAMEPAD`, Amendment 2 Studio re-test PASS (reviewer, wip branch; not on `main`)
- Merge: no code conflicts (DecorPlaceMode, LayoutMode, Localization auto-merged with both sides: `DecorShop.nameKey` plus the gamepad aim and reticle, LayoutTile hidden plus `onModeChanged`); docs: main's structure plus the branch's GAMEPAD status.
- `lune run tools/check.luau --fix`: CHECK PASS stylua ok, selene ok, tests 1622/1622 (1612 + main's 10), rojo ok.
- Studio (Amendment 2 re-test at bde1975, 1564x730, before the merge): 4/4 PASS. GP2b: Lot Manager open, `tiles` lands on DecorateTile, held LotManager, `back` gives held nil. Quests: TilesHint visible, RailHint hidden. Hint position: TilesHint left 750, bottom 586 (= tile top 590 - 4); the plan's 712 was LayoutTile, hidden on a gamepad, so the first visible tile is DecorateTile at 750 (expectation corrected in the plan); RailHint unchanged (left 18, bottom 180). LayoutTile visible with `force off`, hidden with `force on`, visible again.
- Smoke BLOCKED at bde1975: that build lacked DECORECON-b while the runner's save "Playtest A" holds DecorSnowGlobe. The smoke run on the merged build is still queued, before the merge to `main`.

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


## 2026-12-04 CM2-GAMEPAD reviewed and committed (reviewer, branch `wip/CM2-GAMEPAD`, not merged before RC10; plan `docs/plans/CM2-GAMEPAD.md`, tier M)
- New: `GamepadFocus` (shared rules and key maps), `GamepadNav` (client focus, B/D-pad, mode bindings, centre reticle, hints), 9 new headless tests; changed: UiKit, UiController, StockingMode, BreakAreaMode, DecorPlaceMode, LayoutMode, PlotPicker, 2 Localization keys. Client-only: no remote, save, money or server change.
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1528/1528 (1519 + 9; run by the reviewer in the worktree).
- Own decisions accepted (minor detail, local helpers and wiring inside the plan's files): `padKey` with an `(Enum.KeyCode :: any)` cast, `GamepadBar` also on LayoutMode, opt-out re-checked at each refocus, public `isGamepad()`, tray owner only when no window is open, `bindMode` sinks all states while nothing is selected, B on non-modal windows only clears the selection, key-name test patterns in the headless runner. The hint positions add `GetGuiInset()`; this needs a Studio look.
- Studio: not run (wip branch, Rojo blocked); GP1-GP4 queued in "Studio-Test ausstehend". Backlog status line and index row 23 set to `wip`; task not ticked.
- Proposed follow-up CM2-GAMEPAD2 (not filed): gamepad cursor for layout mode (the Layout tile is hidden on a gamepad until then).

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

## 2026-12-05 CM2-GAMEPAD merged to main (reviewer, main; merge chain step 4)
- Merge (no fast-forward, no conflicts): `wip/CM2-GAMEPAD` @ 203beb8 (69169eb, Amendment 2 bde1975, `main` cf7f9e3 already merged in); no schema change, client-only.
- Check after the merge: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1622/1622.
- Studio PASS at 203beb8 (1564x730): smoke 13/13 ("Playtest A" loads, no MigrationFailed), GP2b (Lot Manager tiles land on DecorateTile, back leaves held nil), LayoutTile hidden with force on and visible with force off, mouse decor placing (ghost follows, hover rule holds), place-bar title "Giant Snow Globe", no console errors. Earlier PASS: GP1, GP2, GP3, GP3b, DECORPLACE/BARPATH mouse checks at 69169eb; Amendment 2 items 1-4 at bde1975.
- Note: one cleanup call (hook `key Q` to close the placing session) was blocked by the permission classifier; stopping Play ended the client state. The Studio save "Playtest A" crate DecorSnowGlobe is now 1 (test data only).
- Studio not run: the 1920x1080 readings and the real controller (R2, L1, B, D-pad at the Lot Manager's bottom edge) stay in the RC10 live check (8).
- Backlog: CM2-GAMEPAD ticked, merge chain step (4) DONE, queue entries removed; index row 9 removed, rows renumbered (52 rows).

## 2026-12-05 CM2-SAVETOLERANT reviewed and committed on wip/CM2-SAVETOLERANT (reviewer; plan `docs/plans/CM2-SAVETOLERANT.md` with Amendment 1, tier L; base wip/CM2-32-33b acff610, not merged to main)
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1662/1662 (plan: 1650 + 12); no existing expectation changed.
- Code: `SaveTolerance.hold/restore/isValid` wired into `BusinessState.migrate` (hold before the chain for schemas 29-31, restore then hold in the current-schema branch) and `validate`; unknown entries move by reference into the optional `unknownHeld` (no schema bump, stays 32); a higher schema is still `UnsupportedSchema` with no write; no runtime code reads `unknownHeld`; the hook `saveTolerance` exists only in `StudioTestService`.
- Review: no defect, no plan change; own decisions accepted (minor details). Risk noted: step 106 part 4 compares `JSONEncode` strings, key order could give a false FAIL; fallback deep compare.
- Studio: not run (deferred, queued: smoke + step 106 after the main merge of G9d-b/32-33b and after bringing `main` and 32/33b into the branch).
- Backlog: entry 27c2 and index row 12 (wip), rows renumbered; queue entry added.
