# Progress log

Older entries: one file per task or day in [archive/](archive/) named `PROGRESS_<first date>_to_<last date>[_<task ID>].md`, from 2026-11-19. Find an ID with `grep -rn <ID> docs/archive/`; read them only when a task needs that history.
Archive pointer lines of 2026-11-25 to 2026-12-04 (one per archived entry): [archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md](archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md) (CM2-SLIM run 19).
Entries of 2026-12-04 (CM2-SLIM run 19 to CM2-EVENTART Phase B, 7 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md](archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md) (CM2-SLIM run 21).
Entries of 2026-12-04 to 2026-12-05 (CM2-EVENTROBUX committed to CM2-32/33b merged with G9d-b, 18 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-05_SAVETOL-A2.md](archive/PROGRESS_2026-12-04_to_2026-12-05_SAVETOL-A2.md) (CM2-SAVETOLERANT Amendment 2).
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

## 2026-12-05 CM2-SAVETOLERANT Amendment 2: deep compare and merge of 32/33b (reviewer, `wip/CM2-SAVETOLERANT`; plan `docs/plans/CM2-SAVETOLERANT.md`; not merged to main)
- Step 106 part 4 (7a82f14): local `deepSame` (type check, union of keys, first differing path) replaces the json string compare; reviewed against the amendment, no defect; Studio-only, headless count unchanged.
- Merge (f43c238): `origin/wip/CM2-32-33b` c62c559 (G9d-b 40270ad, `main` cddb98c) merged; conflicts only in BACKLOG_INDEX, CLAUDE_BACKLOG, DECISION_LOG, PROGRESS (both sides kept; the two backlog entries of the task joined in 38d, 51 rows = 51 open entries); no code conflict. The older PROGRESS entries moved to `docs/archive/PROGRESS_2026-12-04_to_2026-12-05_SAVETOL-A2.md` (bc68c03).
- Check at the merged head: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1700/1700 (1688 + 12, as planned).
- Studio: deferred (batch); queued: smoke + step `106 SAVE_TOLERANT` on this merged head (code at f43c238).
